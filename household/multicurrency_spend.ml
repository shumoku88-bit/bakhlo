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

(* What one family of entries (ordinary or exchange) spent, and its rows
   without a role, newest first while gathering. *)
type family = { mutable spent : Z.t M.t; mutable unknown : unresolved_effect list }

let by_day (a : Book.entry) (b : Book.entry) =
  match String.compare a.day b.day with 0 -> String.compare a.id b.id | order -> order

let compute book ~start:start_day ~stop:end_exclusive =
  let* () = check (Day.is_valid start_day) Bad_start in
  let* () = check (Day.is_valid end_exclusive) Bad_end in
  let* () = check (start_day < end_exclusive) Empty_window in
  let role = Book.role_of book in
  let ordinary = { spent = M.empty; unknown = [] }
  and exchange = { spent = M.empty; unknown = [] } in
  let exchanges = ref [] and counted = ref M.empty and witnesses = ref [] in
  (* One walk over the window, each entry's rows read once. Gathering each
     family in its own walk read more simply but was slower: the walks kept
     the whole window alive (docs/VERIFICATION.md, 2026-12-05). *)
  let visit (e : Book.entry) =
    let family = if e.exchange = None then ordinary else exchange in
    let spent_something = ref false and unknown = ref false in
    let row (p : Book.posting) =
      match role p.locus with
      | Some Expense ->
          family.spent <- add family.spent p.measure p.amount;
          if Z.sign p.amount > 0 then spent_something := true
      | None when Z.sign p.amount <> 0 ->
          family.unknown <- { event = e.id; date = e.day; posting = p } :: family.unknown;
          unknown := true
      | _ -> ()
    in
    List.iter row e.effects;
    if e.exchange <> None then exchanges := occurrence e :: !exchanges;
    (* An original amount counts for an ordinary entry that spent something;
       otherwise it is kept, with the reason it was not counted. *)
    let original (measure, quanta) =
      let keep reason =
        witnesses :=
          ({ event = e.id; date = e.day; measure; quanta; reason } : original_witness) :: !witnesses
      in
      if e.exchange <> None then keep Exchange_event
      else if !spent_something then counted := add !counted measure quanta
      else if !unknown then keep Unresolved_roles
      else keep No_positive_expense
    in
    Option.iter original e.original_amount
  in
  Book.entries book
  |> List.filter (fun (e : Book.entry) -> start_day <= e.day && e.day < end_exclusive)
  |> List.stable_sort by_day |> List.iter visit;
  let witnesses = List.rev !witnesses in
  let unresolved (w : original_witness) = w.reason = Unresolved_roles in
  Ok
    {
      start_day;
      end_exclusive;
      ordinary_expense = totals ordinary.spent;
      original_expense = totals !counted;
      exchange_expense = totals exchange.spent;
      exchanges = List.rev !exchanges;
      unresolved_ordinary = List.rev ordinary.unknown;
      unresolved_exchange = List.rev exchange.unknown;
      unresolved_original = List.filter unresolved witnesses;
      uncounted_original = List.filter (fun w -> not (unresolved w)) witnesses;
    }
