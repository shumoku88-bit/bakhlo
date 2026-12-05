(* The Record form: what the household types for one record or plan, before
   Book decides whether it may be saved.

   A form has one Measure and rows of a Locus, a direction and an amount as
   typed. Rows keep their order and keys; a Movement of rice bought with cash
   reads

     jpy   food   +   1,280
           cash   -   1,280

   Nothing here admits a record a second way: Book.put_entry and Book.put_plan
   still decide. *)

type row = { key : string option; locus : string; negative : bool; amount : string }
type t = { measure : string; rows : row list }

let ( let* ) = Result.bind
let check ok error = if ok then Ok () else Error error
let optional text = if text = "" then None else Some text

(* The first refusal, or every answer. *)
let rec all f = function
  | [] -> Ok []
  | x :: rest ->
      let* y = f x in
      let* ys = all f rest in
      Ok (y :: ys)

(* Row refusals name their row: "row-2: amount-precision". *)
let numbered f rows =
  all
    (fun (n, row) -> Result.map_error (Printf.sprintf "row-%d: %s" n) (f row))
    (List.mapi (fun i row -> (i + 1, row)) rows)

let refunded book id =
  List.exists (fun (e : Book.entry) -> e.reversal_of = Some id) (Book.entries book)

(* Opening a form: each Effect as a direction and a magnitude in the Measure's
   decimals. *)
let rows_of book measure (effects : Book.posting list) =
  let row (p : Book.posting) =
    {
      key = p.key;
      locus = p.locus;
      negative = Z.sign p.amount < 0;
      amount = Book.format book measure (Z.abs p.amount);
    }
  in
  { measure; rows = List.map row effects }

(* An admitted book has no empty, zero or unbalanced Movement and no undeclared
   Measure, so only links and a second Measure keep an entry out of the form. *)
let open_edit ~book (e : Book.entry) =
  if e.exchange <> None || e.reversal_of <> None || refunded book e.id then Error "linked-entry"
  else
    match e.effects with
    | first :: _ when List.for_all (fun (p : Book.posting) -> p.measure = first.measure) e.effects
      ->
        Ok (rows_of book first.measure e.effects)
    | _ -> Error "single-measure-movement-required"

let open_plan ~book (plan : Book.plan) =
  if plan.paid_by <> None then Error "plan-already-paid"
  else if plan.cancelled_on <> None then Error "plan-cancelled"
  else
    let posting (locus, amount) = { Book.key = None; locus; measure = plan.measure; amount } in
    Ok (rows_of book plan.measure (List.map posting plan.changes))

(* Reading a form back: every amount first, then the Measure, then each Locus. *)
let effects book draft =
  let* () = check (draft.rows <> []) "posting-required" in
  let signed (row : row) =
    let* n = Book.parse_amount book ~measure:draft.measure row.amount in
    Ok (if row.negative then Z.neg n else n)
  in
  let* amounts = numbered signed draft.rows in
  let* () = check (draft.measure <> "") "empty-measure" in
  let posting ((row : row), amount) =
    let* () = check (row.locus <> "") "empty-locus" in
    Ok { Book.key = row.key; locus = row.locus; measure = draft.measure; amount }
  in
  numbered posting (List.combine draft.rows amounts)

type mode = New | Edit of Book.entry | Pay of string
type form_row = { key : string option; locus : string; amount : string }

let split_sign text =
  if String.starts_with ~prefix:"-" text || String.starts_with ~prefix:"+" text then
    (text.[0] = '-', String.sub text 1 (String.length text - 1))
  else (false, text)

(* While an entry is edited, a row keeps its key only as long as it keeps the
   Locus that key had. *)
let kept_key editing (row : form_row) =
  match (editing, row.key) with
  | Some (entry : Book.entry), Some key ->
      let same (p : Book.posting) = p.key = Some key && p.locus = row.locus in
      if List.exists same entry.effects then Some key else None
  | _, key -> key

let form ~editing ~measure (rows : form_row list) =
  let row (r : form_row) =
    let negative, amount = split_sign r.amount in
    { key = kept_key editing r; locus = r.locus; negative; amount }
  in
  { measure; rows = List.map row rows }

type transaction = { entry : Book.entry; replace : bool; plan : string option }
type content = { day : string; memo : string; draft : t; original_amount : (string * Z.t) option }

type error =
  | Day_format
  | Postings of string
  | Unbalanced
  | Original_measure
  | Admission of { reason : string; id : string }

let code = function
  | Day_format -> "day-format"
  | Postings why -> "postings:" ^ why
  | Unbalanced -> "unbalanced"
  | Original_measure -> "original-measure"
  | Admission { reason; _ } -> "admission:" ^ reason

let canonical_day day = Result.map_error (fun _ -> Day_format) (Day.normalize day)
let draft_effects ~book draft = Result.map_error (fun why -> Postings why) (effects book draft)

(* One Measure and nonzero rows are the form's own shape; only the sum can fail. *)
let balanced effects =
  check
    (Z.equal Z.zero (List.fold_left (fun s (p : Book.posting) -> Z.add s p.amount) Z.zero effects))
    Unbalanced

let build_transaction ~new_id ~book ~mode { day; memo = typed; draft; original_amount } =
  let* day = canonical_day day in
  let* effects = draft_effects ~book draft in
  let* () =
    match original_amount with
    | Some (m, _) -> check (List.mem_assoc m (Book.measures book)) Original_measure
    | None -> Ok ()
  in
  let* () = balanced effects in
  let entry, replace, plan =
    match mode with
    | Edit e ->
        (* An unchanged memo stays as it was, even an absent one. *)
        let memo = if Option.value ~default:"" e.memo = typed then e.memo else optional typed in
        ({ e with day; memo; effects }, true, None)
    | New | Pay _ -> (
        let fresh =
          {
            Book.id = new_id ();
            day;
            memo = optional typed;
            effects;
            reversal_of = None;
            exchange = None;
            original_amount;
            merchant = None;
          }
        in
        (fresh, false, match mode with Pay id -> Some id | New | Edit _ -> None))
  in
  match Book.put_entry book ~replace entry ~plan with
  | Ok _ -> Ok { entry; replace; plan }
  | Error reason -> Error (Admission { reason; id = entry.id })

let build_plan ~new_id ~book ~editing ~day ~draft =
  let* day = canonical_day day in
  let* effects = draft_effects ~book draft in
  let* () = balanced effects in
  let changes = List.map (fun (e : Book.posting) -> (e.locus, e.amount)) effects in
  let plan, replace =
    match editing with
    | Some (p : Book.plan) -> ({ p with day; measure = draft.measure; changes }, true)
    | None ->
        ( {
            Book.id = new_id ();
            day;
            measure = draft.measure;
            changes;
            paid_by = None;
            cancelled_on = None;
          },
          false )
  in
  match Book.put_plan book ~replace plan with
  | Ok _ -> Ok (plan, replace)
  | Error reason -> Error (Admission { reason; id = plan.id })

(* A refund adds a fact; it never erases the record. Every row of the original is
   negated in a new record linked to it ([REVERSAL-OF]); Book still decides whether
   that record is admissible. A refund is not refunded again, and a record is
   refunded once. *)
let refund ~book ~new_id ~id ~day =
  match Book.find_entry book id with
  | None -> Error "unknown-entry"
  | Some target when target.reversal_of <> None -> Error "already-refund"
  | Some _ when refunded book id -> Error "already-refunded"
  | Some target ->
      let negated (p : Book.posting) = { p with amount = Z.neg p.amount } in
      Ok
        {
          Book.id = new_id ();
          day;
          memo = Some (match target.memo with Some m -> "Refund: " ^ m | None -> "Refund");
          effects = List.map negated target.effects;
          reversal_of = Some id;
          exchange = None;
          original_amount = None;
          merchant = None;
        }

(* An exchange is one record of two rows in different Measures, linked by their
   keys: what left one account and what arrived in another. No rate is computed or
   stored; Book admits the pair. *)
let exchange ~new_id ~day ~memo ~from:(src_locus, src_measure, src)
    ~into:(dst_locus, dst_measure, dst) =
  if src_measure = dst_measure then Error "same-measure"
  else if Z.sign src <= 0 || Z.sign dst <= 0 then Error "non-positive-amount"
  else
    let leg key locus measure amount = { Book.key = Some key; locus; measure; amount } in
    Ok
      {
        Book.id = new_id ();
        day;
        memo = optional memo;
        effects =
          [
            leg "exchange-source" src_locus src_measure (Z.neg src);
            leg "exchange-destination" dst_locus dst_measure dst;
          ];
        reversal_of = None;
        exchange = Some ("exchange-source", "exchange-destination");
        original_amount = None;
        merchant = None;
      }
