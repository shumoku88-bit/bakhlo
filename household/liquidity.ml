(* A conditional outlook for the money the household has chosen to watch.

   Today's exact balances of the chosen (Locus, Measure) cells are added up, then
   every open plan that moves them is applied on its day, up to a day the household
   names: "assume nothing else is scheduled through 03-31". The path is only as good
   as that assumption, so it is never called a forecast. A plan already overdue is
   refused rather than moved, and a cell without a known balance is never read as
   zero. Unlike Daily Pace, incoming plans raise the path. Pinned in test/reports
   ([LIQUIDITY]). *)

type point = { date : string; scheduled_change : Z.t; balance : Z.t }

type snapshot = {
  as_of : string;
  assumed_complete_through : string;
  measure : string;
  current_selected : Z.t;
  points : point list;
}

type refusal =
  | Bad_today
  | Bad_horizon
  | Horizon_before_today
  | No_selection
  | Duplicate_selection
  | Mixed_measures
  | Unknown_balance of string * string
  | Overdue of { plan : string; due : string; today : string }

let code = function
  | Bad_today -> "bad-today"
  | Bad_horizon -> "bad-horizon"
  | Horizon_before_today -> "horizon-before-today"
  | No_selection -> "no-selection"
  | Duplicate_selection -> "duplicate-selection"
  | Mixed_measures -> "mixed-measures"
  | Unknown_balance (locus, _) -> "unknown-balance:" ^ locus
  | Overdue { plan; _ } -> "overdue:" ^ plan

let message = function
  | Bad_today -> "Liquidity requires a real canonical today date."
  | Bad_horizon -> "The assumed complete-through date must be a real YYYY-MM-DD calendar date."
  | Horizon_before_today ->
      "The assumed complete-through date is inclusive and cannot precede today."
  | No_selection -> "Liquidity requires a nonempty balance-view.tsv selection."
  | Duplicate_selection ->
      "Liquidity selection contains duplicate coordinates; no partial sum is used."
  | Mixed_measures -> "Liquidity selection spans multiple Measures; exactly one is required."
  | Unknown_balance (locus, measure) ->
      Printf.sprintf
        "Selected coordinate %s (%s) has no supported current quantity; Liquidity never infers \
         zero."
        locus measure
  | Overdue { plan; due; today } ->
      Printf.sprintf
        "Selected Scheduled plan %s is overdue (%s before today %s); Liquidity refuses to move or \
         settle it."
        plan due today

let ( let* ) = Result.bind
let check ok refusal = if ok then Ok () else Error refusal

(* The chosen cells added up today. A cell without a known balance refuses:
   it is never read as zero. *)
let current book ~measure coords =
  List.fold_left
    (fun total (locus, _) ->
      let* total = total in
      match Book.quantity book ~locus ~measure with
      | Some q -> Ok (Z.add total q.amount)
      | None -> Error (Unknown_balance (locus, measure)))
    (Ok Z.zero) coords

(* What a plan does to the chosen Loci: the net of its rows on them.
   String.equal, not List.mem: the polymorphic equality was slower
   (docs/VERIFICATION.md, 2026-12-05). *)
let net_on loci ~measure (plan : Book.plan) =
  if plan.measure <> measure then Z.zero
  else
    List.fold_left
      (fun net (locus, amount) ->
        if List.exists (String.equal locus) loci then Z.add net amount else net)
      Z.zero plan.changes

(* The open plans that move the chosen Loci, through the horizon, as (day, net).
   One already due before today refuses: it is not moved or settled here. *)
let coming plans ~net ~today ~horizon =
  List.fold_left
    (fun found (plan : Book.plan) ->
      let* found = found in
      let net = net plan in
      if Z.equal net Z.zero || plan.day > horizon then Ok found
      else if plan.day < today then Error (Overdue { plan = plan.id; due = plan.day; today })
      else Ok ((plan.day, net) :: found))
    (Ok []) plans

(* Plans on the same day become one point. The table is sized for every
   plan, so it never grows on the way. *)
let by_day dated =
  let days = Hashtbl.create (List.length dated) in
  let add (day, net) =
    Hashtbl.replace days day (Z.add net (Option.value ~default:Z.zero (Hashtbl.find_opt days day)))
  in
  List.iter add dated;
  List.sort
    (fun (a, _) (b, _) -> String.compare a b)
    (Hashtbl.fold (fun d n acc -> (d, n) :: acc) days [])

let compute book ~today ~coords ~assumed_complete_through:horizon =
  let* () = check (Day.is_valid today) Bad_today in
  let* () = check (Day.is_valid horizon) Bad_horizon in
  let* () = check (horizon >= today) Horizon_before_today in
  let* measure = match coords with [] -> Error No_selection | (_, m) :: _ -> Ok m in
  let* () =
    check (List.length (List.sort_uniq compare coords) = List.length coords) Duplicate_selection
  in
  let* () = check (List.for_all (fun (_, m) -> m = measure) coords) Mixed_measures in
  let* current_selected = current book ~measure coords in
  let net = net_on (List.map fst coords) ~measure in
  let* dated = coming (Book.open_plans book) ~net ~today ~horizon in
  let walk balance (date, scheduled_change) =
    let balance = Z.add balance scheduled_change in
    (balance, { date; scheduled_change; balance })
  in
  let _, points = List.fold_left_map walk current_selected (by_day dated) in
  Ok { as_of = today; assumed_complete_through = horizon; measure; current_selected; points }

let final_at_horizon s =
  match List.rev s.points with last :: _ -> last.balance | [] -> s.current_selected

let low_water s =
  List.fold_left (fun low (p : point) -> Z.min low p.balance) s.current_selected s.points
