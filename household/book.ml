(* The household book in memory: an admitted book.txt (Book_txt.book) and, for the
   screens, its TXs as entries. Every change is one Book_txt change, admitted by the
   specification's rules after Bakhlo's own write policies: Loci offered for new
   entries, open plans only, a Merchant set once. Balances come from the totals the
   admitted book keeps. Pure. *)
module T = Bakhlo_book_txt.Book_txt
module Smap = Map.Make (String)
module Imap = Map.Make (Int)

let ( let* ) = Result.bind
let check ok why = if ok then Ok () else Error why

(* The first refusal, or every answer in order. List.map, left at the first
   refusal by an exception that never leaves here: a plain recursion, or a list
   gathered in reverse, loaded the book slower (docs/VERIFICATION.md, 2026-12-05). *)
exception Stop of string

let all f xs =
  let answer x = match f x with Ok y -> y | Error why -> raise_notrace (Stop why) in
  try Ok (List.map answer xs) with Stop why -> Error why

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

(* book.txt names an exchange by its two Measures; an entry names its two legs by
   key. The source is the only negative Effect of the first Measure, the
   destination the only positive one of the second, and a leg without a key of
   its own takes a fixed one, which the next save writes out:

     EFFECT  bank      jpy  -16300  x-from    source, x-from
     EFFECT  cash-usd  usd   10000            destination, exchange-destination

   The destination is read first, so it is the one a refusal names. *)
let legs (tx : T.tx) (source, destination) =
  let only sign m =
    match
      List.filter (fun (p : T.posting) -> p.measure = m && Z.sign p.amount = sign) tx.effects
    with
    | [ p ] -> Ok p
    | _ -> Error "exchange-ambiguous"
  in
  let named fallback (p : T.posting) =
    match p.key with
    | Some key -> Ok (p, key)
    | None ->
        let taken = List.exists (fun (o : T.posting) -> o.key = Some fallback) tx.effects in
        let* () = check (not taken) "exchange-key-taken" in
        Ok (p, fallback)
  in
  let* destination = Result.bind (only 1 destination) (named exchange_destination) in
  let* source = Result.bind (only (-1) source) (named exchange_source) in
  Ok (source, destination)

let disposition_of = function T.Merchant s -> Merchant s | T.Nonmerchant -> Nonmerchant
let merchant_of = function Merchant s -> T.Merchant s | Nonmerchant -> T.Nonmerchant

let entry_of (tx : T.tx) =
  let* legs =
    match tx.exchange with
    | None -> Ok None
    | Some measures -> Result.map Option.some (legs tx measures)
  in
  let name (p : posting) =
    match legs with
    | Some ((source, s), _) when p == source -> { p with key = Some s }
    | Some (_, (destination, d)) when p == destination -> { p with key = Some d }
    | _ -> p
  in
  (* Always a fresh list, made next to its entry: sharing the TX's list loaded
     faster but slowed every later walk over the entries (docs/VERIFICATION.md,
     2026-12-05). *)
  let effects = List.map name tx.effects in
  Ok
    {
      id = tx.id;
      day = tx.day;
      memo = tx.memo;
      effects;
      reversal_of = tx.reversal_of;
      exchange = Option.map (fun ((_, s), (_, d)) -> (s, d)) legs;
      original_amount = tx.original;
      merchant = Option.map disposition_of tx.merchant;
    }

(* The TX of an entry, which must read back as that same entry: an exchange whose
   legs are not the only negative and positive Effects of their Measures refuses
   instead of saving a book that would not load. *)
let tx_of (e : entry) =
  let measure_of key =
    match List.filter (fun (p : posting) -> p.key = Some key) e.effects with
    | [ p ] -> Ok p.measure
    | _ -> Error "exchange-key"
  in
  let* exchange =
    match e.exchange with
    | None -> Ok None
    | Some (s, d) ->
        let* source = measure_of s in
        let* destination = measure_of d in
        Ok (Some (source, destination))
  in
  let tx : T.tx =
    {
      id = e.id;
      day = e.day;
      memo = (match e.memo with Some "" -> None | m -> m);
      effects = e.effects;
      reversal_of = e.reversal_of;
      original = e.original_amount;
      merchant = Option.map merchant_of e.merchant;
      exchange;
    }
  in
  let* back = entry_of tx in
  let* () = check (back = e) "entry-not-representable" in
  Ok tx

let plan_of (p : plan) : T.plan =
  let ending =
    match (p.paid_by, p.cancelled_on) with
    | Some tx, _ -> Some (T.Paid_by tx)
    | None, Some day -> Some (T.Cancelled day)
    | None, None -> None
  in
  { id = p.id; day = p.day; measure = p.measure; changes = p.changes; ending }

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

let of_txt txt =
  let* entries = all entry_of (T.value txt).txs in
  let index (ordered, position, i) (e : entry) =
    (Imap.add i e ordered, Smap.add e.id i position, i + 1)
  in
  let ordered, position, _ = List.fold_left index (Imap.empty, Smap.empty, 0) entries in
  Ok { txt; ordered; position; cached = lazy entries }

let txt t = t.txt

let read text =
  match T.read text with
  | Error e -> Error (Printf.sprintf "%s at line %d" (T.code_name e.code) e.line)
  | Ok txt -> of_txt txt

let print t = T.print t.txt
let value t = T.value t.txt

let empty ~measure ~scale =
  let* () = check (measure <> "") "invalid-measure" in
  let* () = check (0 <= scale && scale <= 9) "invalid-scale" in
  match T.read (Printf.sprintf "BOOK\t1\nMEASURE\t%s\t%d\nEND\n" measure scale) with
  | Ok txt -> of_txt txt
  | Error _ -> Error "invalid-measure"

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

(* ---- amounts ---- *)

let decimals t m = Option.to_result ~none:"unknown-measure" (List.assoc_opt m (measures t))

(* Only for a Measure of the book; any other is a caller's bug. *)
let format t m n =
  match decimals t m with
  | Ok decimals -> Amount.format ~decimals n
  | Error _ -> invalid_arg ("Book.format: unknown Measure " ^ m)

let parse_amount t ~measure text =
  let* decimals = decimals t measure in
  Amount.parse_positive ~decimals text

(* Empty input refuses before the Measure is looked up, as in the signed editor. *)
let parse_signed_amount t ~measure text =
  if String.trim text = "" then Error "empty-amount"
  else
    let* decimals = decimals t measure in
    Amount.parse_signed ~decimals text

(* ---- the guide today ---- *)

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
  if T.valid_date text then Ok (Result.get_ok (Day.index text)) else Error "invalid-date"

(* A pool is one or more different cells, all in the guide's Measure. *)
let check_pool t ~measure ~pool ~prefix =
  let* () = check (List.mem_assoc measure (measures t)) "unknown-measure" in
  let* () =
    check
      (List.length (List.sort_uniq compare pool) = List.length pool)
      (prefix ^ "-duplicate-coordinate")
  in
  check
    (List.for_all (fun (c : coordinate) -> c.measure = measure) pool)
    (prefix ^ "-pool-measure-mismatch")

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
  let set_aside (p : plan) =
    if p.measure <> measure || p.day >= end_exclusive || p.cancelled_on <> None then Ok None
    else
      let* owed = owed p in
      let drain = pool_drain ~pool p in
      Ok (if owed && Z.sign drain > 0 then Some (p.id, drain) else None)
  in
  Result.map (List.filter_map Fun.id) (all set_aside (plans t))

let sum rows = List.fold_left (fun total (_, n) -> Z.add total n) Z.zero rows

let daily_pace t ~measure ~pool ~observed_at ~end_exclusive =
  let* first = day_number observed_at in
  let* last = day_number end_exclusive in
  let remaining_days = last - first in
  let* () = check (remaining_days > 0) "daily-pace-non-positive-horizon" in
  let* () = check_pool t ~measure ~pool ~prefix:"daily-pace" in
  let balance (c : coordinate) =
    match quantity t ~locus:c.locus ~measure:c.measure with
    | Some q -> Ok (c, q.amount)
    | None -> Error ("daily-pace-balance-support-unknown:" ^ c.locus ^ ":" ^ measure)
  in
  let* pool_balances = all balance pool in
  (* Today's balances already hold every recorded payment, so only open plans are
     still owed. *)
  let* plan_deductions =
    protected_plans t ~measure ~pool ~end_exclusive ~owed:(fun p -> Ok (p.paid_by = None))
  in
  let eligible_pool = sum pool_balances and automatic_deductions = sum plan_deductions in
  let available_through_end = Z.sub eligible_pool automatic_deductions in
  Ok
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
    }

(* ---- the pool on past days ---- *)

(* Per coordinate of [pool], from one pass: the total of its Effects and their sums by
   recorded day after [from], the earliest day asked about. *)
let day_sums t pool ~from =
  let tables = List.map (fun c -> (c, ref Z.zero, ref Smap.empty)) pool in
  let add day (p : posting) =
    let mine ((c : coordinate), _, _) = p.locus = c.locus && p.measure = c.measure in
    match List.find_opt mine tables with
    | None -> ()
    | Some (_, total, later) ->
        total := Z.add !total p.amount;
        if day > from then
          later :=
            Smap.update day (fun s -> Some (Z.add p.amount (Option.value ~default:Z.zero s))) !later
  in
  List.iter (fun (e : entry) -> List.iter (add e.day) e.effects) (entries t);
  List.map (fun (c, total, later) -> (c, (!total, !later))) tables

(* Two routes, per coordinate: zero-origin sums forward; a history start subtracts
   later Effects from the current count. book.txt gives a history start only to a
   counted coordinate, and a count never shares one with zero-origin or an opening. *)
let pool_at_end_of_day_from ~sums t ~measure ~pool ~day =
  let* last = day_number day in
  let* () = check_pool t ~measure ~pool ~prefix:"history" in
  let sums_of c = snd (List.find (fun (c', _) -> c = c') (Lazy.force sums)) in
  (* The Effects after [day] (never before [from]), walked back from the latest day. *)
  let after c =
    Seq.fold_left
      (fun total (_, q) -> Z.add total q)
      Z.zero
      (Seq.take_while (fun (d, _) -> d > day) (Smap.to_rev_seq (snd (sums_of c))))
  in
  let restate (c : coordinate) =
    let locus = c.locus in
    let label = locus ^ ":" ^ measure in
    match bounded_history_start t ~locus ~measure with
    | None ->
        let* () = check (has_zero_origin t ~locus ~measure) ("history-support-missing:" ^ label) in
        Ok (Z.sub (fst (sums_of c)) (after c))
    | Some start -> (
        let* first = day_number start in
        let* () = check (last + 1 >= first) ("history-precedes-bounded-start:" ^ label) in
        match quantity t ~locus ~measure with
        | Some { amount; support = T.Counted _ } -> Ok (Z.sub amount (after c))
        | Some _ | None -> Error ("history-bounded-anchor-missing:" ^ label))
  in
  let* amounts = all restate pool in
  Ok (List.fold_left Z.add Z.zero amounts)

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
  let pace (day, end_exclusive) restated =
    let* restated_pool = restated in
    let* first = day_number day in
    let* last = day_number end_exclusive in
    let remaining_days = last - first in
    let* () = check (remaining_days > 0) "daily-pace-non-positive-horizon" in
    let owed (p : plan) =
      match p.paid_by with
      | None -> Ok true
      | Some id -> (
          (* book.txt refuses a PAID-BY whose TX is gone. *)
          match find_entry t id with
          | Some paid -> Ok (paid.day > day)
          | None -> Error ("plan-payment-missing:" ^ id))
    in
    let* protected = protected_plans t ~measure ~pool ~end_exclusive ~owed in
    let available = Z.sub restated_pool (sum protected) in
    Ok
      {
        remaining_days;
        restated_pool;
        protected;
        available;
        pace = Z.ediv available (Z.of_int remaining_days);
      }
  in
  List.map2 pace days restated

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
  let scheduled = settles_plan t in
  let same_day =
    List.fold_left
      (fun set (e : entry) ->
        match Option.bind e.reversal_of (find_entry t) with
        | Some target when target.day = e.day -> Smap.add e.id () (Smap.add target.id () set)
        | Some _ | None -> set)
      Smap.empty (entries t)
  in
  let add day f days =
    Smap.update day (fun a -> Some (f (Option.value ~default:quiet_day a))) days
  in
  let release days (p : plan) =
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
    | Some _ | None -> days
  in
  let move days (e : entry) =
    let delta =
      List.fold_left
        (fun total (p : posting) -> if in_pool p then Z.add total p.amount else total)
        Z.zero e.effects
    in
    if Z.equal delta Z.zero || Smap.mem e.id same_day then days
    else
      let size = Z.abs delta in
      add e.day
        (fun a ->
          match (scheduled e, Z.sign delta < 0) with
          | true, true ->
              { a with scheduled_settled_outflow = Z.add a.scheduled_settled_outflow size }
          | true, false ->
              { a with scheduled_settled_inflow = Z.add a.scheduled_settled_inflow size }
          | false, true -> { a with discretionary_outflow = Z.add a.discretionary_outflow size }
          | false, false -> { a with discretionary_inflow = Z.add a.discretionary_inflow size })
        days
  in
  let released = List.fold_left release Smap.empty (plans t) in
  Smap.bindings (List.fold_left move released (entries t))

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

(* A TX refusal names its book.txt reason, as [entry-admission:<code>]. *)
let entry_refusal code =
  match refusal code with "entry-admission" -> "entry-admission:" ^ code | why -> why

let commit ?(refusal = refusal) t changes = Result.map_error refusal (T.change t.txt changes)
let with_txt t txt = { t with txt }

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

let known_measure t m = check (List.mem_assoc m (measures t)) "measure-scale-not-supplied"
let valid_date day = check (T.valid_date day) "invalid-date"

let approve_loci t loci =
  let ids = offered t in
  check (List.for_all (fun locus -> List.mem locus ids) loci) "locus-unapproved"

let find_plan t id =
  Option.to_result ~none:"unknown-plan" (List.find_opt (fun (p : plan) -> p.id = id) (plans t))

let require_open_plan (p : plan) =
  let* () = check (p.paid_by = None) "plan-already-paid" in
  check (p.cancelled_on = None) "plan-cancelled"

let merchant_classified = "merchant-classified"

(* An empty memo is no memo, as book.txt writes it, so a saved entry equals its reload. *)
let no_empty_memo (e : entry) = if e.memo = Some "" then { e with memo = None } else e

(* The entry's own fields, before the specification's rules: its identity, the
   Measures it names and its date. *)
let check_entry t (e : entry) =
  let* () = check (e.id <> "") "invalid-entry-id" in
  let* _ = all (fun (p : posting) -> known_measure t p.measure) e.effects in
  let* () = match e.original_amount with Some (m, _) -> known_measure t m | None -> Ok () in
  check (T.valid_date e.day) "entry-admission:bad-date"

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
  let e = no_empty_memo e in
  let* () = approve_entry_loci t ~replace e in
  let* () =
    check (mem_entry t e.id = replace) (if replace then "unknown-entry" else "duplicate-entry")
  in
  let* () =
    match find_entry t e.id with
    | Some { merchant = Some m; _ } when replace -> check (e.merchant = Some m) merchant_classified
    | _ -> Ok ()
  in
  let* paid =
    match plan with
    | None -> Ok []
    | Some id ->
        let* () = check (not replace) "cannot-attach-plan-on-edit" in
        let* p = find_plan t id in
        let* () = require_open_plan p in
        Ok [ T.Put_plan (plan_of { p with paid_by = Some e.id }) ]
  in
  let* () = check_entry t e in
  let* tx =
    Result.map_error
      (function
        | ("exchange-key" | "exchange-ambiguous") as code -> "entry-admission:" ^ code | why -> why)
      (tx_of e)
  in
  let* txt =
    commit ~refusal:entry_refusal t ((if replace then T.Replace_tx tx else T.Add_tx tx) :: paid)
  in
  Ok (with_entry t txt e ~replace)

(* Only the date changes; the Effects are not admitted again, so Loci no longer
   offered for new entries are kept. *)
let correct_entry_date t ~id ~day =
  let* () = check (id <> "") "invalid-entry-id" in
  let* () = valid_date day in
  let* old = Option.to_result ~none:"unknown-entry" (find_entry t id) in
  let e = { old with day } in
  let* tx = tx_of e in
  let* txt = commit ~refusal:entry_refusal t [ T.Replace_tx tx ] in
  Ok (with_entry t txt e ~replace:true)

(* One book.txt word: no space, tab or line break. *)
let valid_token s =
  s <> "" && not (String.exists (fun c -> c = ' ' || c = '\t' || c = '\n' || c = '\r') s)

let classify_merchant t ~id ~disposition =
  let* old = Option.to_result ~none:"merchant-unknown" (find_entry t id) in
  let* () = check (old.merchant = None) merchant_classified in
  let* () =
    match disposition with
    | Merchant p -> check (valid_token p) "merchant-token"
    | Nonmerchant -> Ok ()
  in
  let e = { old with merchant = Some disposition } in
  let* tx = tx_of e in
  let* txt = commit ~refusal:entry_refusal t [ T.Replace_tx tx ] in
  Ok (with_entry t txt e ~replace:true)

let put_plan t ~replace (p : plan) =
  let* () = check (plan_is_open p) "plan-terminal-not-input" in
  let exists = List.exists (fun (row : plan) -> row.id = p.id) (plans t) in
  let* () = check (exists = replace) (if replace then "unknown-plan" else "duplicate-plan") in
  let* () = if replace then Result.bind (find_plan t p.id) require_open_plan else Ok () in
  let* () = approve_loci t (List.map fst p.changes) in
  let* () = check (p.id <> "") "invalid-plan-id" in
  let* () = valid_date p.day in
  let* () = known_measure t p.measure in
  Result.map (with_txt t) (commit ~refusal:plan_refusal t [ T.Put_plan (plan_of p) ])

let cancel_plan t ~id ~day =
  let* p = find_plan t id in
  let* () = require_open_plan p in
  let* () = valid_date day in
  Result.map (with_txt t) (commit t [ T.Put_plan (plan_of { p with cancelled_on = Some day }) ])

(* A new Locus is offered for new entries, its label its ID until one is set; a hidden
   one is offered again. *)
let add_locus t id =
  let* () = check (id <> "") "invalid-locus" in
  let* () = check (not (List.mem id (offered t))) "duplicate-locus" in
  let loci = (value t).loci in
  let loci =
    if List.exists (fun (l : T.locus) -> l.id = id) loci then
      List.map (fun (l : T.locus) -> if l.id = id then { l with hidden = false } else l) loci
    else loci @ [ { T.id; label = id; help = ""; hidden = false } ]
  in
  Result.map (with_txt t) (commit t [ T.Set_loci loci ])

(* A label or help: 1 to 80 bytes, no control characters. A help left out or blank
   keeps the one there, or else repeats the label. *)
let set_locus_label t ~id ~label ?help () =
  let valid s =
    s <> ""
    && String.length s <= 80
    && String.for_all (fun c -> Char.code c >= 32 && Char.code c <> 127) s
  in
  let* () = check (id <> "") "invalid-locus" in
  let* () = check (List.mem id (offered t)) "locus-not-approved" in
  let label = String.trim label in
  let* () = check (valid label) "invalid-label" in
  let kept = match locus_row t id with Some l when l.help <> "" -> l.help | _ -> label in
  let help = match Option.map String.trim help with Some h when h <> "" -> h | _ -> kept in
  let* () = check (valid help) "invalid-label" in
  let loci =
    List.map (fun (l : T.locus) -> if l.id = id then { l with label; help } else l) (value t).loci
  in
  Result.map (with_txt t) (commit t [ T.Set_loci loci ])

let pool_candidates t ~measure =
  let group locus =
    match quantity t ~locus ~measure with
    | Some { support = T.Zero_origin; _ } -> Some 0
    | Some { support = T.Opening _; _ } -> Some 1
    | Some { support = T.Counted _; _ } -> Some 2
    | None -> None
  in
  let add seen locus = if List.mem locus seen then seen else locus :: seen in
  let in_entries =
    List.fold_left
      (fun seen (e : entry) ->
        List.fold_left
          (fun seen (p : posting) -> if p.measure = measure then add seen p.locus else seen)
          seen e.effects)
      [] (entries t)
  in
  List.rev (List.fold_left add in_entries (offered t))
  |> List.filter_map (fun locus -> Option.map (fun g -> (g, locus)) (group locus))
  |> List.stable_sort (fun (a, _) (b, _) -> Int.compare a b)
  |> List.map snd

let observation_refusal t ~locus ~measure =
  match quantity t ~locus ~measure with
  | Some { support = T.Zero_origin | T.Opening _; _ } -> Some "balance-from-records"
  | Some { support = T.Counted _; _ } | None -> None

(* Each (Locus, Measure) once. *)
let distinct rows why =
  let cells = List.map (fun (l, m, _) -> (l, m)) rows in
  check (List.length (List.sort_uniq compare cells) = List.length cells) why

(* One count of current quantities, reflecting every recorded TX: a new anchor at the
   last TX; older anchors lose the coordinates counted again, and are dropped when
   nothing is left. *)
let observe_quantities t rows =
  let row (l, m, _) =
    let* () = check (l <> "") "invalid-locus" in
    let* () = check (m <> "") "invalid-measure" in
    let* () = known_measure t m in
    check (List.mem l (offered t)) "locus-not-approved"
  in
  let* () = check (rows <> []) "empty-observations" in
  let* _ = all row rows in
  let* () = distinct rows "duplicate-coordinate" in
  let counted = List.map (fun (l, m, _) -> (l, m)) rows in
  let older =
    List.filter_map
      (fun (a : T.anchor) ->
        match List.filter (fun (c, _) -> not (List.mem c counted)) a.asserts with
        | [] -> None
        | asserts -> Some { a with asserts })
      (value t).anchors
  in
  let last = match List.rev (value t).txs with (tx : T.tx) :: _ -> Some tx.id | [] -> None in
  let fresh = { T.last; also = []; asserts = List.map (fun (l, m, q) -> ((l, m), q)) rows } in
  Result.map (with_txt t) (commit t [ T.Set_anchors (older @ [ fresh ]) ])

let with_bounded_history t rows =
  let row (l, m, day) =
    let* () = check (l <> "") "invalid-locus" in
    let* () = check (m <> "") "invalid-measure" in
    let* () = known_measure t m in
    valid_date day
  in
  let* _ = all row rows in
  let* () = distinct rows "duplicate-bounded-history-coordinate" in
  Result.map (with_txt t)
    (commit t [ T.Set_history (List.map (fun (l, m, day) -> ((l, m), day)) rows) ])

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

let role_refusal t locus =
  if locus = "suspense" then Some "suspense-no-role"
  else if List.mem_assoc locus (roles t) then Some "role-already-set"
  else None

let set_section t change =
  Result.map (with_txt t) (commit ~refusal:(( ^ ) "book-txt-") t [ change ])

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

let rec apply t = function
  | [] -> Ok t
  | change :: rest ->
      let* t = apply_one t change in
      apply t rest
