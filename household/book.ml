(* The household book in memory: an admitted book.txt (Book_txt.book) and, for the
   screens, its TXs as entries. Every change is one Book_txt change, admitted by the
   specification's rules after Bakhlo's own write policies: Loci offered for new
   entries, open plans only, a Merchant set once. Balances come from the totals the
   admitted book keeps. Pure. *)
module T = Bakhlo_book_txt.Book_txt
module Smap = Map.Make (String)
module Imap = Map.Make (Int)

exception Refused of string

let require p why = if not p then raise (Refused why)
let get why = function Ok x -> x | Error _ -> raise (Refused why)
let protect f = try Ok (f ()) with Refused why -> Error why
let nonempty why s = require (s <> "") why
let valid_date day = require (T.valid_date day) "invalid-date"

(* Whom the household regards as supplying what an entry acquired: a party, or
   explicitly nobody. An entry without one is unclassified. *)
type disposition = Merchant of string | Nonmerchant
type posting = T.posting = { locus : string; measure : string; amount : Z.t; key : string option }
type coordinate = { locus : string; measure : string }

type entry = {
  id : string;
  day : string;
  memo : string option;
  effects : posting list;
  reversal_of : string option;
  exchange : (string * string) option;
  original_amount : (string * Z.t) option;
  merchant : disposition option;
}

type plan = {
  id : string;
  day : string;
  measure : string;
  changes : (string * Z.t) list;
  paid_by : string option;
  cancelled_on : string option;
}

type t = {
  txt : T.book;
  ordered : entry Imap.t; (* TX position -> its entry *)
  position : int Smap.t; (* entry ID -> TX position *)
  cached : entry list Lazy.t; (* recorded order *)
}

(* ---- entries <-> TXs ---- *)

let exchange_source = "exchange-source"
let exchange_destination = "exchange-destination"

(* An exchange names the only negative Effect of its source Measure and the only
   positive one of its destination Measure, by their keys; an unkeyed one gets a fixed
   key, which the next save writes out. *)
let entry_of (tx : T.tx) : entry =
  let only sign m =
    match
      List.filter (fun (e : T.posting) -> e.measure = m && Z.sign e.amount = sign) tx.effects
    with
    | [ e ] -> e
    | _ -> raise (Refused "exchange-ambiguous")
  in
  let named =
    match tx.exchange with
    | None -> []
    | Some (x, y) ->
        let pick e fallback =
          match e.T.key with
          | Some k -> (e, k)
          | None ->
              if List.exists (fun (o : T.posting) -> o.key = Some fallback) tx.effects then
                raise (Refused "exchange-key-taken");
              (e, fallback)
        in
        [ pick (only (-1) x) exchange_source; pick (only 1 y) exchange_destination ]
  in
  (* An exchange leg without its own key is named by the key the exchange gives it. *)
  let posting (e : T.posting) =
    match List.find_opt (fun (k, _) -> k == e) named with
    | Some (_, name) -> { e with key = Some name }
    | None -> e
  in
  {
    id = tx.id;
    day = tx.day;
    memo = tx.memo;
    effects = List.map posting tx.effects;
    reversal_of = tx.reversal_of;
    exchange = (match named with [ (_, a); (_, b) ] -> Some (a, b) | _ -> None);
    original_amount = tx.original;
    merchant =
      Option.map (function T.Merchant s -> Merchant s | T.Nonmerchant -> Nonmerchant) tx.merchant;
  }

let tx_of_entry (e : entry) : T.tx =
  let measure_of k =
    match List.filter (fun (p : posting) -> p.key = Some k) e.effects with
    | [ p ] -> p.measure
    | _ -> raise (Refused "exchange-key")
  in
  {
    id = e.id;
    day = e.day;
    memo = (match e.memo with Some "" -> None | m -> m);
    effects = e.effects;
    reversal_of = e.reversal_of;
    original = e.original_amount;
    merchant =
      Option.map (function Merchant p -> T.Merchant p | Nonmerchant -> T.Nonmerchant) e.merchant;
    exchange = Option.map (fun (s, d) -> (measure_of s, measure_of d)) e.exchange;
  }

(* The TX of an entry, which must read back as that same entry: book.txt names an
   exchange by its Measures, so an exchange whose legs are not the only negative and
   positive Effects of those Measures refuses instead of saving a book that would not
   load. *)
let tx_of e =
  let tx = tx_of_entry e in
  if entry_of tx <> e then raise (Refused "entry-not-representable");
  tx

let plan_of (p : plan) : T.plan =
  {
    id = p.id;
    day = p.day;
    measure = p.measure;
    changes = p.changes;
    ending =
      (match (p.paid_by, p.cancelled_on) with
      | Some tx, _ -> Some (T.Paid_by tx)
      | None, Some day -> Some (T.Cancelled day)
      | None, None -> None);
  }

let plan_back (p : T.plan) : plan =
  {
    id = p.id;
    day = p.day;
    measure = p.measure;
    changes = p.changes;
    paid_by = (match p.ending with Some (T.Paid_by tx) -> Some tx | _ -> None);
    cancelled_on = (match p.ending with Some (T.Cancelled d) -> Some d | _ -> None);
  }

(* ---- the book ---- *)

let make txt =
  let entries = List.map entry_of (T.value txt).txs in
  let ordered, position, _ =
    List.fold_left
      (fun (o, p, i) (e : entry) -> (Imap.add i e o, Smap.add e.id i p, i + 1))
      (Imap.empty, Smap.empty, 0) entries
  in
  { txt; ordered; position; cached = lazy entries }

let of_txt txt = protect (fun () -> make txt)
let txt t = t.txt

let read text =
  match T.read text with
  | Error e -> Error (Printf.sprintf "%s at line %d" (T.code_name e.code) e.line)
  | Ok txt -> of_txt txt

let print t = T.print t.txt
let value t = T.value t.txt

let empty ~measure ~scale =
  protect (fun () ->
      nonempty "invalid-measure" measure;
      require (scale >= 0 && scale <= 9) "invalid-scale";
      match T.read (Printf.sprintf "BOOK\t1\nMEASURE\t%s\t%d\nEND\n" measure scale) with
      | Ok b -> make b
      | Error _ -> raise (Refused "invalid-measure"))

let entries t = Lazy.force t.cached
let entries_rev t = List.rev (entries t)
let entry_count t = T.tx_count t.txt
let find_entry t id = Option.map (fun i -> Imap.find i t.ordered) (Smap.find_opt id t.position)
let mem_entry t id = Smap.mem id t.position
let plans t = List.map plan_back (value t).plans
let plan_is_open (p : plan) = p.paid_by = None && p.cancelled_on = None
let open_plans t = List.filter plan_is_open (plans t)
let measures t = (value t).measures

let offered t =
  List.filter_map (fun (l : T.locus) -> if l.hidden then None else Some l.id) (value t).loci

let approved_loci t = Some (offered t)
let locus_row t id = List.find_opt (fun (l : T.locus) -> l.id = id) (value t).loci
let label t id = match locus_row t id with Some l -> l.label | None -> id
let help t id = match locus_row t id with Some l -> l.help | None -> ""
let quantity t ~locus ~measure = T.quantity t.txt ~locus ~measure
let has_zero_origin t ~locus ~measure = List.mem (locus, measure) (value t).zero_origins
let openings t = (value t).openings
let bounded_history_start t ~locus ~measure = List.assoc_opt (locus, measure) (value t).history_from

let scale t m =
  get "unknown-measure"
    (match List.assoc_opt m (measures t) with Some n -> Ok n | None -> Error ())

let format t m n = Amount.format ~decimals:(scale t m) n

let parse_amount t ~measure:m text =
  match protect (fun () -> scale t m) with
  | Error _ as error -> error
  | Ok decimals -> Amount.parse_positive ~decimals text

let parse_signed_amount t ~measure:m text =
  (* Empty input refuses before Measure lookup, as it does in the signed editor. *)
  if String.trim text = "" then Error "empty-amount"
  else
    match protect (fun () -> scale t m) with
    | Error _ as error -> error
    | Ok decimals -> Amount.parse_signed ~decimals text

type daily_pace = {
  measure : string;
  observed_at : string;
  end_exclusive : string;
  remaining_days : int;
  pool_balances : (coordinate * Z.t) list;
  plan_deductions : (string * Z.t) list;
  eligible_pool : Z.t;
  automatic_deductions : Z.t;
  available_through_end : Z.t;
  daily_pace_quanta : Z.t;
}

(* A book date as a day count (Day), refusing what book.txt would refuse. *)
let day_number text =
  valid_date text;
  Result.get_ok (Day.index text)

(* What a plan takes out of the pool: the net of its changes on the pool's Loci, when
   negative. A move between two pool Loci nets to zero and a planned inflow takes
   nothing, so neither is protected. *)
let pool_drain ~pool (p : plan) =
  let in_pool locus = List.exists (fun (c : coordinate) -> c.locus = locus) pool in
  let net =
    List.fold_left
      (fun total (locus, n) -> if in_pool locus then Z.add total n else total)
      Z.zero p.changes
  in
  Z.neg (Z.min Z.zero net)

(* The plans the guide sets money aside for, in book order: due before the end, not
   cancelled (a cancellation counts for every day, as current truth), still [owed],
   and draining the pool. *)
let protected_plans t ~measure ~pool ~end_exclusive ~owed =
  List.filter_map
    (fun (p : plan) ->
      if p.measure <> measure || p.day >= end_exclusive || p.cancelled_on <> None || not (owed p)
      then None
      else
        let drain = pool_drain ~pool p in
        if Z.sign drain > 0 then Some (p.id, drain) else None)
    (plans t)

let pool_balance t (c : coordinate) =
  match quantity t ~locus:c.locus ~measure:c.measure with Some q -> Some q.amount | None -> None

let daily_pace t ~measure ~pool ~observed_at ~end_exclusive =
  protect (fun () ->
      let first = day_number observed_at and last = day_number end_exclusive in
      let remaining_days = last - first in
      require (remaining_days > 0) "daily-pace-non-positive-horizon";
      ignore (scale t measure);
      require
        (List.length (List.sort_uniq compare pool) = List.length pool)
        "daily-pace-duplicate-coordinate";
      require
        (List.for_all (fun (c : coordinate) -> c.measure = measure) pool)
        "daily-pace-pool-measure-mismatch";
      let pool_balances =
        List.map
          (fun (c : coordinate) ->
            match pool_balance t c with
            | Some n -> (c, n)
            | None ->
                raise (Refused ("daily-pace-balance-support-unknown:" ^ c.locus ^ ":" ^ measure)))
          pool
      in
      (* Today's balances already hold every recorded payment, so only open plans
         are still owed. *)
      let plan_deductions =
        protected_plans t ~measure ~pool ~end_exclusive ~owed:(fun p -> p.paid_by = None)
      in
      let sum rows = List.fold_left (fun total (_, n) -> Z.add total n) Z.zero rows in
      let eligible_pool = sum pool_balances and automatic_deductions = sum plan_deductions in
      let available_through_end = Z.sub eligible_pool automatic_deductions in
      {
        measure;
        observed_at;
        end_exclusive;
        remaining_days;
        pool_balances;
        plan_deductions;
        eligible_pool;
        automatic_deductions;
        available_through_end;
        (* Positive divisor: Euclidean division floors negative deficits too,
           matching LOAM's integer-quanta guide, not truncation toward zero. *)
        daily_pace_quanta = Z.ediv available_through_end (Z.of_int remaining_days);
      })

(* Per coordinate of [pool], from one pass: the total of its Effects and their sums by
   recorded day after [from], the earliest day asked about. *)
let day_sums t pool ~from =
  let tables = List.map (fun c -> (c, ref Z.zero, ref Smap.empty)) pool in
  List.iter
    (fun (e : entry) ->
      List.iter
        (fun (eff : posting) ->
          match
            List.find_opt
              (fun ((c : coordinate), _, _) -> eff.locus = c.locus && eff.measure = c.measure)
              tables
          with
          | None -> ()
          | Some (_, total, later) ->
              let q = eff.amount in
              total := Z.add !total q;
              if e.day > from then
                later :=
                  Smap.update e.day
                    (fun s -> Some (Z.add q (Option.value ~default:Z.zero s)))
                    !later)
        e.effects)
    (entries t);
  List.map (fun (c, total, later) -> (c, (!total, !later))) tables

(* Two routes, per coordinate: zero-origin sums forward; a history start subtracts
   later Effects from the current count. book.txt gives a history start only to a
   counted coordinate, and a count never shares one with zero-origin or an opening. *)
let pool_at_end_of_day_from ~sums t ~measure ~pool ~day =
  protect (fun () ->
      let next_start = day_number day + 1 in
      ignore (scale t measure);
      require
        (List.length (List.sort_uniq compare pool) = List.length pool)
        "history-duplicate-coordinate";
      require
        (List.for_all (fun (c : coordinate) -> c.measure = measure) pool)
        "history-pool-measure-mismatch";
      let sums_of c = snd (List.find (fun (c', _) -> c = c') (Lazy.force sums)) in
      (* The Effects after [day] (never before [from]), walked back from the latest day. *)
      let after c =
        Seq.fold_left
          (fun total (_, q) -> Z.add total q)
          Z.zero
          (Seq.take_while (fun (d, _) -> d > day) (Smap.to_rev_seq (snd (sums_of c))))
      in
      let through c = Z.sub (fst (sums_of c)) (after c) in
      List.fold_left
        (fun total (c : coordinate) ->
          let locus = c.locus in
          let label = locus ^ ":" ^ measure in
          match bounded_history_start t ~locus ~measure with
          | None ->
              require (has_zero_origin t ~locus ~measure) ("history-support-missing:" ^ label);
              Z.add total (through c)
          | Some first ->
              require (next_start >= day_number first) ("history-precedes-bounded-start:" ^ label);
              let current =
                match quantity t ~locus ~measure with
                | Some { amount; support = T.Counted _ } -> amount
                | Some _ | None -> raise (Refused ("history-bounded-anchor-missing:" ^ label))
              in
              Z.add total (Z.sub current (after c)))
        Z.zero pool)

let pools_at_end_of_days t ~measure ~pool ~days =
  let from = List.fold_left min (match days with d :: _ -> d | [] -> "") days in
  let sums = lazy (day_sums t pool ~from) in
  List.map (fun day -> pool_at_end_of_day_from ~sums t ~measure ~pool ~day) days

let pool_at_end_of_day t ~measure ~pool ~day =
  List.hd (pools_at_end_of_days t ~measure ~pool ~days:[ day ])

(* ---- the guide on past days ---- *)

type past_pace = {
  remaining_days : int;
  restated_pool : Z.t;
  protected : (string * Z.t) list;
  available : Z.t;
  pace : Z.t;
}

(* A past day's pool holds only the payments made by its end, so a paid plan stays
   protected until the day it was paid. *)
let past_paces t ~measure ~pool ~days =
  let restated = pools_at_end_of_days t ~measure ~pool ~days:(List.map fst days) in
  List.map2
    (fun (day, end_exclusive) restated ->
      Result.bind restated (fun restated_pool ->
          protect (fun () ->
              let remaining_days = day_number end_exclusive - day_number day in
              require (remaining_days > 0) "daily-pace-non-positive-horizon";
              let owed (p : plan) =
                match p.paid_by with
                | None -> true
                | Some id -> (
                    (* book.txt refuses a PAID-BY whose TX is gone. *)
                    match find_entry t id with
                    | Some paid -> paid.day > day
                    | None -> raise (Refused ("plan-payment-missing:" ^ id)))
              in
              let protected = protected_plans t ~measure ~pool ~end_exclusive ~owed in
              let available =
                List.fold_left (fun total (_, n) -> Z.sub total n) restated_pool protected
              in
              {
                remaining_days;
                restated_pool;
                protected;
                available;
                pace = Z.ediv available (Z.of_int remaining_days);
              })))
    days restated

(* ---- what moved the pool on each day ---- *)

type day_activity = {
  discretionary_outflow : Z.t;
  discretionary_inflow : Z.t;
  scheduled_settled_outflow : Z.t;
  scheduled_settled_inflow : Z.t;
  scheduled_reserved_outflow : Z.t;
}

let quiet_day =
  {
    discretionary_outflow = Z.zero;
    discretionary_inflow = Z.zero;
    scheduled_settled_outflow = Z.zero;
    scheduled_settled_inflow = Z.zero;
    scheduled_reserved_outflow = Z.zero;
  }

(* An entry settles a plan when it pays one or reverses such a payment: a refund
   of a plan's payment belongs to the plan, as the payment did. *)
let settles_plan t =
  let paying =
    List.fold_left
      (fun set (p : plan) -> match p.paid_by with Some id -> Smap.add id () set | None -> set)
      Smap.empty (plans t)
  in
  fun (e : entry) ->
    Smap.mem e.id paying
    || match e.reversal_of with Some target -> Smap.mem target paying | None -> false

(* Each entry counts by its net effect on the pool, so a move inside the pool is
   quiet. An entry that settles a plan is Scheduled; the rest is discretionary. A
   reversal recorded on its target's day cancels it out of both days' activity.
   The paying day also shows the plan's protected drain being released. *)
let day_activities t ~measure ~pool =
  let in_pool (p : posting) =
    p.measure = measure && List.exists (fun (c : coordinate) -> c.locus = p.locus) pool
  in
  let entries = entries t in
  let ids = List.fold_left (fun set id -> Smap.add id () set) Smap.empty in
  let scheduled = settles_plan t in
  let same_day_pairs =
    ids
      (List.concat_map
         (fun (e : entry) ->
           match e.reversal_of with
           | Some target -> (
               match find_entry t target with
               | Some old when old.day = e.day -> [ e.id; target ]
               | Some _ | None -> [])
           | None -> [])
         entries)
  in
  let add day f days =
    Smap.update day (fun a -> Some (f (Option.value ~default:quiet_day a))) days
  in
  let reserved =
    List.fold_left
      (fun days (p : plan) ->
        match p.paid_by with
        | Some id when p.measure = measure -> (
            let drain = pool_drain ~pool p in
            match find_entry t id with
            | Some paid when Z.sign drain > 0 ->
                add paid.day
                  (fun a ->
                    { a with scheduled_reserved_outflow = Z.add a.scheduled_reserved_outflow drain })
                  days
            | Some _ | None -> days)
        | Some _ | None -> days)
      Smap.empty (plans t)
  in
  List.fold_left
    (fun days (e : entry) ->
      let delta =
        List.fold_left
          (fun total (p : posting) -> if in_pool p then Z.add total p.amount else total)
          Z.zero e.effects
      in
      if Z.equal delta Z.zero || Smap.mem e.id same_day_pairs then days
      else
        let out = Z.sign delta < 0 and size = Z.abs delta in
        add e.day
          (fun a ->
            match (scheduled e, out) with
            | true, true ->
                { a with scheduled_settled_outflow = Z.add a.scheduled_settled_outflow size }
            | true, false ->
                { a with scheduled_settled_inflow = Z.add a.scheduled_settled_inflow size }
            | false, true -> { a with discretionary_outflow = Z.add a.discretionary_outflow size }
            | false, false -> { a with discretionary_inflow = Z.add a.discretionary_inflow size })
          days)
    reserved entries
  |> Smap.bindings

(* ---- changes ---- *)

(* A Book_txt refusal as the reason the screens know: support lines refuse as
   "support-admission", everything about a TX as "entry-admission". *)
let refusal = function
  | "support-overlap" | "duplicate-support" | "history-unanchored" | "empty-anchor"
  | "also-redundant" | "duplicate-also" | "opening-missing-coordinate" ->
      "support-admission"
  | _ -> "entry-admission"

(* A plan's changes are one Movement; book.txt says how they are not one. *)
let plan_refusal = function
  | "no-effect" | "zero-amount" | "unbalanced" -> "invalid-plan-movement"
  | code -> refusal code

let commit ?(refusal = refusal) t changes =
  match T.change t.txt changes with Ok txt -> txt | Error code -> raise (Refused (refusal code))

(* The book after [txt] took [e] in at the end ([replace] false) or in its place. *)
let with_entry t txt (e : entry) ~replace =
  if replace then
    let i = Smap.find e.id t.position in
    let ordered = Imap.add i e t.ordered in
    { t with txt; ordered; cached = lazy (List.map snd (Imap.bindings ordered)) }
  else
    let i = entry_count t in
    let ordered = Imap.add i e t.ordered in
    let cached =
      if Lazy.is_val t.cached then lazy (Lazy.force t.cached @ [ e ])
      else lazy (List.map snd (Imap.bindings ordered))
    in
    { txt; ordered; position = Smap.add e.id i t.position; cached }

let known_measure t m = require (List.mem_assoc m (measures t)) "measure-scale-not-supplied"

let approve_loci t loci =
  let ids = offered t in
  List.iter (fun locus -> require (List.mem locus ids) "locus-unapproved") loci

let find_plan t id =
  match List.find_opt (fun (p : plan) -> p.id = id) (plans t) with
  | Some p -> p
  | None -> raise (Refused "unknown-plan")

let require_open_plan (p : plan) =
  require (p.paid_by = None) "plan-already-paid";
  require (p.cancelled_on = None) "plan-cancelled"

let merchant_classified = "merchant-classified"

(* A TX refusal names its book.txt reason, as [entry-admission:<code>]. *)
let entry_refusal code =
  match refusal code with "entry-admission" -> "entry-admission:" ^ code | why -> why

(* An empty memo is no memo, as book.txt writes it, so a saved entry equals its reload. *)
let no_empty_memo (e : entry) = if e.memo = Some "" then { e with memo = None } else e

(* The entry's own fields, before the specification's rules: its identity, date and
   the Measures it names. *)
let check_entry t (e : entry) =
  nonempty "invalid-entry-id" e.id;
  List.iter (fun (p : posting) -> known_measure t p.measure) e.effects;
  Option.iter (fun (m, _) -> known_measure t m) e.original_amount;
  require (T.valid_date e.day) "entry-admission:bad-date"

(* HIDDEN only keeps a Locus out of new money flows. A correction may keep the Loci
   its entry already had, and a refund may return money to the Loci of the entry it
   reverses; any other Locus must still be offered. *)
let approve_entry_loci t ~replace (e : entry) =
  let loci_of id =
    match find_entry t id with
    | Some old -> List.map (fun (p : posting) -> p.locus) old.effects
    | None -> []
  in
  let kept =
    (if replace then loci_of e.id else [])
    @ match e.reversal_of with Some id -> loci_of id | None -> []
  in
  approve_loci t
    (List.filter_map
       (fun (p : posting) -> if List.mem p.locus kept then None else Some p.locus)
       e.effects)

let put_entry t ~replace (e : entry) ~plan =
  protect (fun () ->
      let e = no_empty_memo e in
      approve_entry_loci t ~replace e;
      require (mem_entry t e.id = replace) (if replace then "unknown-entry" else "duplicate-entry");
      (if replace then
         match (Option.get (find_entry t e.id)).merchant with
         | Some m -> require (e.merchant = Some m) merchant_classified
         | None -> ());
      let paid =
        match plan with
        | None -> []
        | Some id ->
            require (not replace) "cannot-attach-plan-on-edit";
            let p = find_plan t id in
            require_open_plan p;
            [ T.Put_plan (plan_of { p with paid_by = Some e.id }) ]
      in
      check_entry t e;
      let tx =
        try tx_of e
        with Refused (("exchange-key" | "exchange-ambiguous") as code) ->
          raise (Refused ("entry-admission:" ^ code))
      in
      with_entry t
        (commit ~refusal:entry_refusal t
           ((if replace then T.Replace_tx tx else T.Add_tx tx) :: paid))
        e ~replace)

(* Only the date changes; the Effects are not admitted again, so Loci no longer
   offered for new entries are kept. *)
let correct_entry_date t ~id ~day =
  protect (fun () ->
      nonempty "invalid-entry-id" id;
      valid_date day;
      let old =
        match find_entry t id with Some e -> e | None -> raise (Refused "unknown-entry")
      in
      let e = { old with day } in
      with_entry t (commit ~refusal:entry_refusal t [ T.Replace_tx (tx_of e) ]) e ~replace:true)

let valid_token s =
  s <> "" && not (String.exists (fun c -> c = ' ' || c = '\t' || c = '\n' || c = '\r') s)

let classify_merchant t ~id ~disposition =
  protect (fun () ->
      let old =
        match find_entry t id with Some e -> e | None -> raise (Refused "merchant-unknown")
      in
      require (old.merchant = None) merchant_classified;
      (match disposition with
      | Merchant p -> require (valid_token p) "merchant-token"
      | Nonmerchant -> ());
      let e = { old with merchant = Some disposition } in
      with_entry t (commit ~refusal:entry_refusal t [ T.Replace_tx (tx_of e) ]) e ~replace:true)

let put_plan t ~replace (p : plan) =
  protect (fun () ->
      require (plan_is_open p) "plan-terminal-not-input";
      let exists = List.exists (fun (row : plan) -> row.id = p.id) (plans t) in
      require (exists = replace) (if replace then "unknown-plan" else "duplicate-plan");
      if replace then require_open_plan (find_plan t p.id);
      approve_loci t (List.map fst p.changes);
      require (p.id <> "") "invalid-plan-id";
      valid_date p.day;
      known_measure t p.measure;
      { t with txt = commit ~refusal:plan_refusal t [ T.Put_plan (plan_of p) ] })

let cancel_plan t ~id ~day =
  protect (fun () ->
      let p = find_plan t id in
      require_open_plan p;
      valid_date day;
      { t with txt = commit t [ T.Put_plan (plan_of { p with cancelled_on = Some day }) ] })

(* A new Locus is offered for new entries, its label its ID until one is set; a hidden
   one is offered again. *)
let add_locus t id =
  protect (fun () ->
      nonempty "invalid-locus" id;
      require (not (List.mem id (offered t))) "duplicate-locus";
      let loci = (value t).loci in
      let loci =
        if List.exists (fun (l : T.locus) -> l.id = id) loci then
          List.map (fun (l : T.locus) -> if l.id = id then { l with hidden = false } else l) loci
        else loci @ [ { T.id; label = id; help = ""; hidden = false } ]
      in
      { t with txt = commit t [ T.Set_loci loci ] })

let set_locus_label t ~id ~label ?help () =
  protect (fun () ->
      nonempty "invalid-locus" id;
      require (List.mem id (offered t)) "locus-not-approved";
      let valid_str s =
        s <> ""
        && String.length s <= 80
        && String.for_all (fun c -> Char.code c >= 32 && Char.code c <> 127) s
      in
      let label = String.trim label in
      require (valid_str label) "invalid-label";
      (* An empty retained help falls back like a missing one. *)
      let fallback = match locus_row t id with Some l when l.help <> "" -> l.help | _ -> label in
      let help =
        match help with
        | Some h ->
            let trimmed = String.trim h in
            if trimmed = "" then fallback else trimmed
        | None -> fallback
      in
      require (valid_str help) "invalid-label";
      let loci =
        List.map
          (fun (l : T.locus) -> if l.id = id then { l with label; help } else l)
          (value t).loci
      in
      { t with txt = commit t [ T.Set_loci loci ] })

(* One count of current quantities, reflecting every recorded TX: a new anchor at the
   last TX; older anchors lose the coordinates counted again, and are dropped when
   nothing is left. *)
let pool_candidates t ~measure =
  let group locus =
    match quantity t ~locus ~measure with
    | Some { support = T.Zero_origin; _ } -> Some 0
    | Some { support = T.Opening _; _ } -> Some 1
    | Some { support = T.Counted _; _ } -> Some 2
    | None -> None
  in
  let add acc l = if List.mem l acc then acc else l :: acc in
  let seen =
    List.fold_left
      (fun acc (e : entry) ->
        List.fold_left
          (fun acc (p : posting) -> if p.measure = measure then add acc p.locus else acc)
          acc e.effects)
      [] (entries t)
  in
  List.rev (List.fold_left add seen (offered t))
  |> List.filter_map (fun locus -> Option.map (fun g -> (g, locus)) (group locus))
  |> List.stable_sort (fun (a, _) (b, _) -> compare a b)
  |> List.map snd

let observation_refusal t ~locus ~measure =
  match quantity t ~locus ~measure with
  | Some { support = T.Zero_origin | T.Opening _; _ } -> Some "balance-from-records"
  | Some { support = T.Counted _; _ } | None -> None

let observe_quantities t rows =
  protect (fun () ->
      require (rows <> []) "empty-observations";
      List.iter
        (fun (l, m, _) ->
          nonempty "invalid-locus" l;
          nonempty "invalid-measure" m;
          known_measure t m;
          require (List.mem l (offered t)) "locus-not-approved")
        rows;
      let coords = List.map (fun (l, m, _) -> (l, m)) rows in
      require
        (List.length (List.sort_uniq compare coords) = List.length coords)
        "duplicate-coordinate";
      let older =
        List.filter_map
          (fun (a : T.anchor) ->
            match List.filter (fun (c, _) -> not (List.mem c coords)) a.asserts with
            | [] -> None
            | asserts -> Some { a with asserts })
          (value t).anchors
      in
      let last = match List.rev (value t).txs with (tx : T.tx) :: _ -> Some tx.id | [] -> None in
      let fresh = { T.last; also = []; asserts = List.map (fun (l, m, q) -> ((l, m), q)) rows } in
      { t with txt = commit t [ T.Set_anchors (older @ [ fresh ]) ] })

let with_bounded_history t rows =
  protect (fun () ->
      List.iter
        (fun (l, m, day) ->
          nonempty "invalid-locus" l;
          nonempty "invalid-measure" m;
          known_measure t m;
          valid_date day)
        rows;
      let coords = List.map (fun (l, m, _) -> (l, m)) rows in
      require
        (List.length (List.sort_uniq compare coords) = List.length coords)
        "duplicate-bounded-history-coordinate";
      { t with txt = commit t [ T.Set_history (List.map (fun (l, m, day) -> ((l, m), day)) rows) ] })

(* ---- the other sections of book.txt ---- *)

let roles t = (value t).roles

let role_of t =
  let table = Hashtbl.create 16 in
  let keep_first (locus, role) =
    if not (Hashtbl.mem table locus) then Hashtbl.add table locus role
  in
  List.iter keep_first (roles t);
  Hashtbl.find_opt table

let attention t = ((value t).items, (value t).closes)

let set_section t change =
  match T.change t.txt [ change ] with
  | Ok txt -> Ok { t with txt }
  | Error code -> Error ("book-txt-" ^ code)

let role_refusal t locus =
  if locus = "suspense" then Some "suspense-no-role"
  else if List.mem_assoc locus (roles t) then Some "role-already-set"
  else None

let set_roles t roles = set_section t (T.Set_roles roles)
let set_attention t ~items ~closes = set_section t (T.Set_attention (items, closes))

(* ---- publication ---- *)

type change =
  | Put_entry of { replace : bool; entry : entry; plan : string option }
  | Correct_entry_date of { id : string; day : string }
  | Put_plan of { replace : bool; plan : plan }
  | Cancel_plan of { id : string; day : string }
  | Observe of (string * string * Z.t) list
  | Add_locus of string
  | Set_locus_label of { id : string; label : string; help : string option }
  | Classify_merchant of { id : string; disposition : disposition }
  | Set_roles of (string * T.role) list
  | Set_attention of { items : T.item list; closes : T.close list }

let apply_one t = function
  | Put_entry { replace; entry; plan } -> put_entry t ~replace entry ~plan
  | Correct_entry_date { id; day } -> correct_entry_date t ~id ~day
  | Put_plan { replace; plan } -> put_plan t ~replace plan
  | Cancel_plan { id; day } -> cancel_plan t ~id ~day
  | Observe rows -> observe_quantities t rows
  | Add_locus id -> add_locus t id
  | Set_locus_label { id; label; help } -> set_locus_label t ~id ~label ?help ()
  | Classify_merchant { id; disposition } -> classify_merchant t ~id ~disposition
  | Set_roles roles -> set_roles t roles
  | Set_attention { items; closes } -> set_attention t ~items ~closes

let apply t changes =
  List.fold_left (fun t c -> Result.bind t (fun t -> apply_one t c)) (Ok t) changes
