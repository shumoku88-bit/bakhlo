(* Spending in every currency, never converted.

   A household that spends yen and dollars wants to see both without a rate that
   it never recorded. So each Measure keeps its own exact sum, and three families
   stay apart: ordinary EXPENSE (entries that are not exchanges), EXPENSE inside an
   exchange (a fee, say), and the original amounts the household noted on an
   entry (a card charge in yen for a 10.00 dollar purchase). An original amount
   counts only for a non-exchange entry with a positive EXPENSE effect; any other
   is kept as a witness with the reason it was not counted, so nothing is dropped
   or guessed. A Locus without a role is never classified. Pinned in test/reports
   ([MULTICURRENCY]). *)

type total = { measure : string; quanta : Z.t }

type exchange_occurrence = {
  event : string;
  date : string;
  description : string option;
  source : Book.posting;
  destination : Book.posting;
  extra_effects : Book.posting list;
}

type unresolved_effect = { event : string; date : string; posting : Book.posting }
type original_reason = Unresolved_roles | Exchange_event | No_positive_expense

type original_witness = {
  event : string;
  date : string;
  measure : string;
  quanta : Z.t;
  reason : original_reason;
}

type snapshot = {
  start_day : string;
  end_exclusive : string;
  ordinary_expense : total list;
  original_expense : total list;
  exchange_expense : total list;
  exchanges : exchange_occurrence list;
  unresolved_ordinary : unresolved_effect list;
  unresolved_exchange : unresolved_effect list;
  unresolved_original : original_witness list;
  uncounted_original : original_witness list;
}

type refusal = Bad_start | Bad_end | Empty_window

let code = function
  | Bad_start -> "bad-start"
  | Bad_end -> "bad-end"
  | Empty_window -> "empty-window"

let message = function
  | Bad_start -> "Multicurrency Spend requires a real canonical Start date (YYYY-MM-DD)."
  | Bad_end -> "The exclusive End date must be a real YYYY-MM-DD calendar date."
  | Empty_window -> "The exclusive End date must be after the Start date."

let ( let* ) = Result.bind
let check ok refusal = if ok then Ok () else Error refusal

(* A Locus's role; the first one listed counts. *)
let role_of book =
  let roles = Hashtbl.create 16 in
  List.iter
    (fun (locus, role) -> if not (Hashtbl.mem roles locus) then Hashtbl.add roles locus role)
    (Book.roles book);
  Hashtbl.find_opt roles

(* Sums per Measure: [add] one amount, then [totals] in Measure order. *)
module M = Map.Make (String)

let add map measure quanta =
  M.update measure (fun sum -> Some (Z.add quanta (Option.value ~default:Z.zero sum))) map

let totals map = List.map (fun (measure, quanta) -> { measure; quanta }) (M.bindings map)

(* Both legs of an exchange, by the keys the entry names. Book names both legs
   of every admitted exchange (Book.entry_of_tx), so a missing one is a bug. *)
let occurrence (e : Book.entry) =
  let source_key, destination_key = Option.get e.exchange in
  let keyed key (p : Book.posting) = p.key = Some key in
  match
    (List.find_opt (keyed source_key) e.effects, List.find_opt (keyed destination_key) e.effects)
  with
  | Some source, Some destination ->
      let extra p = not (keyed source_key p || keyed destination_key p) in
      {
        event = e.id;
        date = e.day;
        description = e.memo;
        source;
        destination;
        extra_effects = List.filter extra e.effects;
      }
  | _ -> invalid_arg ("Multicurrency_spend: exchange leg missing in " ^ e.id)

let by_day (a : Book.entry) (b : Book.entry) =
  match String.compare a.day b.day with 0 -> String.compare a.id b.id | order -> order

let compute book ~start:start_day ~stop:end_exclusive =
  let* () = check (Day.is_valid start_day) Bad_start in
  let* () = check (Day.is_valid end_exclusive) Bad_end in
  let* () = check (start_day < end_exclusive) Empty_window in
  let role = role_of book in
  let expense (p : Book.posting) = role p.locus = Some Book.T.Expense in
  let unknown (p : Book.posting) = role p.locus = None && Z.sign p.amount <> 0 in
  let entries =
    Book.entries book
    |> List.filter (fun (e : Book.entry) -> start_day <= e.day && e.day < end_exclusive)
    |> List.stable_sort by_day
  in
  let exchanges, ordinary = List.partition (fun (e : Book.entry) -> e.exchange <> None) entries in
  let spent entries =
    let add_expense map (p : Book.posting) =
      if expense p then add map p.measure p.amount else map
    in
    totals
      (List.fold_left
         (fun map (e : Book.entry) -> List.fold_left add_expense map e.effects)
         M.empty entries)
  in
  let unresolved entries =
    List.concat_map
      (fun (e : Book.entry) ->
        List.filter_map
          (fun p -> if unknown p then Some { event = e.id; date = e.day; posting = p } else None)
          e.effects)
      entries
  in
  (* An original amount counts for an ordinary entry that spent something;
     otherwise it is kept, with the reason it was not counted. *)
  let not_counted (e : Book.entry) =
    if e.exchange <> None then Some Exchange_event
    else if List.exists (fun (p : Book.posting) -> expense p && Z.sign p.amount > 0) e.effects then
      None
    else if List.exists unknown e.effects then Some Unresolved_roles
    else Some No_positive_expense
  in
  let originals =
    List.filter_map
      (fun (e : Book.entry) ->
        Option.map (fun (measure, quanta) -> (e, measure, quanta, not_counted e)) e.original_amount)
      entries
  in
  let counted =
    List.filter_map (fun (_, m, q, why) -> if why = None then Some (m, q) else None) originals
  in
  let witnesses keep =
    List.filter_map
      (fun ((e : Book.entry), measure, quanta, why) ->
        match why with
        | Some reason when keep reason ->
            Some ({ event = e.id; date = e.day; measure; quanta; reason } : original_witness)
        | _ -> None)
      originals
  in
  Ok
    {
      start_day;
      end_exclusive;
      ordinary_expense = spent ordinary;
      original_expense = totals (List.fold_left (fun map (m, q) -> add map m q) M.empty counted);
      exchange_expense = spent exchanges;
      exchanges = List.map occurrence exchanges;
      unresolved_ordinary = unresolved ordinary;
      unresolved_exchange = unresolved exchanges;
      unresolved_original = witnesses (( = ) Unresolved_roles);
      uncounted_original = witnesses (( <> ) Unresolved_roles);
    }
