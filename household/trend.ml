(* Trend: how one Locus's recorded flow moves over time.

   The household picks up to five Loci of one Measure and asks how much moved
   through each per cycle, month or day. History starts at the first boundary of
   the household's own cycle preset (test/periods), so a chart never reaches back
   to a guess. A cycle or month point is its daily average, floored:

     food  2027-01-25 .. 2027-02-25   31 days   total 9300   value 300

   while a day point is that day's total. The window containing the observation
   day is partial. Refunds count with their own sign; nothing is read as a
   balance. Pinned in test/reports ([TREND], [TREND-DEFAULT]). *)

type grain = Cycle | Month | Day
type scope = All_history | Current_cycle | Current_month | Last_30_days
type coordinate = { locus : string; measure : string }

type point = {
  start_day : string;
  end_exclusive : string;
  observed_days : int;
  complete : bool;
  total : Z.t;
  value : Z.t;
}

type series = { coordinate : coordinate; label : string; points : point array }

type snapshot = {
  measure : string;
  observed_at : string;
  preset : string;
  scope_start : string;
  scope_end_exclusive : string;
  grain : grain;
  scope : scope;
  series : series array;
}

let ( let* ) = Result.bind

let days_between start_day end_exclusive =
  match (Day.index start_day, Day.index end_exclusive) with
  | Ok start, Ok stop when stop > start -> stop - start
  | _ -> invalid_arg "Trend: point window is not a real date range"

let canonical_date day =
  match Day.normalize day with Ok canonical -> canonical = day | Error _ -> false

type bounds = {
  preset : string;
  history_start : string;
  cycle_start : string;
  windows : (string * string) list;
}

type refusal =
  | Bad_observation_day
  | No_locus
  | No_measure
  | Too_many_loci
  | Unknown_measure of string
  | Empty_locus
  | Mixed_measures
  | Duplicate_locus of string
  | Period of Period.refusal

let code = function
  | Bad_observation_day -> "bad-observation-day"
  | No_locus -> "no-locus"
  | No_measure -> "no-measure"
  | Too_many_loci -> "too-many-loci"
  | Unknown_measure m -> "unknown-measure:" ^ m
  | Empty_locus -> "empty-locus"
  | Mixed_measures -> "mixed-measures"
  | Duplicate_locus l -> "duplicate-locus:" ^ l
  | Period why -> Period.code why

let message = function
  | Bad_observation_day -> "Observation day is not a real Gregorian date."
  | No_locus -> "Select at least one Locus."
  | No_measure -> "No Measure is selected."
  | Too_many_loci -> "At most five Loci can be compared."
  | Unknown_measure m -> "Measure is not configured in the book: " ^ m
  | Empty_locus -> "A selected Locus is empty."
  | Mixed_measures -> "Every selected Locus must use the same Measure."
  | Duplicate_locus l -> "Locus is selected twice: " ^ l
  | Period (No_cycle _) -> "No explicit boundary preset contains the observation day."
  | Period (Ambiguous _) ->
      "Multiple boundary presets contain the observation day; selection is ambiguous."
  | Period why -> Period.message why

let out_of_range = Period Period.Out_of_range

(* One explicit preset must own the observation day; its first boundary is the
   only history start, and every scope is clipped to it. *)
let configured_bounds ~observed_at ~text =
  match Result.bind (Period.read text) (Period.cycle ~day:observed_at) with
  | Error why -> Error (Period why)
  | Ok cycle ->
      Ok
        {
          preset = cycle.name;
          history_start = fst (List.hd cycle.windows);
          cycle_start = fst (List.nth cycle.windows cycle.index);
          windows = cycle.windows;
        }

let catalog book ~measure =
  let historical =
    List.concat_map
      (fun (entry : Book.entry) ->
        List.filter_map
          (fun (p : Book.posting) -> if p.measure = measure then Some p.locus else None)
          entry.effects)
      (Book.entries book)
  in
  let admitted = Option.value ~default:[] (Book.approved_loci book) in
  List.map (fun locus -> { locus; measure }) (List.sort_uniq String.compare (admitted @ historical))

let history_start ~observed_at ~boundary_presets_text =
  Result.map
    (fun (bounds : bounds) -> bounds.history_start)
    (configured_bounds ~observed_at ~text:boundary_presets_text)

(* The default series: the three Expense-role Loci with the most recorded
   entries in the shown history. Ties go to the larger recorded movement first,
   then to the token, so the choice is deterministic and derived from data.
   An entry counts once per Locus, with that Locus's first row. *)
let initial_series book ~measure ~start_day ~end_exclusive =
  let role = Book.role_of book in
  let counts = Hashtbl.create 16 in
  let count_entry (entry : Book.entry) =
    let seen = Hashtbl.create 4 in
    let count (p : Book.posting) =
      if p.measure = measure && role p.locus = Some Book.T.Expense && not (Hashtbl.mem seen p.locus)
      then begin
        Hashtbl.replace seen p.locus ();
        let entries, moved = Option.value ~default:(0, Z.zero) (Hashtbl.find_opt counts p.locus) in
        Hashtbl.replace counts p.locus (entries + 1, Z.add moved (Z.abs p.amount))
      end
    in
    if start_day <= entry.day && entry.day < end_exclusive then List.iter count entry.effects
  in
  List.iter count_entry (Book.entries book);
  let busiest (a, entries_a, moved_a) (b, entries_b, moved_b) =
    match compare entries_b entries_a with
    | 0 -> ( match Z.compare moved_b moved_a with 0 -> String.compare a b | c -> c)
    | c -> c
  in
  Hashtbl.fold (fun locus (entries, moved) acc -> (locus, entries, moved) :: acc) counts []
  |> List.sort busiest |> List.take 3
  |> List.map (fun (locus, _, _) -> { locus; measure })

let check ok refusal = if ok then Ok () else Error refusal

(* One to five different, named Loci of one Measure the book knows. *)
let validate_coordinates ~book ~(coordinates : coordinate list) =
  let* measure = match coordinates with [] -> Error No_locus | first :: _ -> Ok first.measure in
  let* () = check (measure <> "") No_measure in
  let* () = check (List.length coordinates <= 5) Too_many_loci in
  let* () = check (List.mem_assoc measure (Book.measures book)) (Unknown_measure measure) in
  let rec each seen = function
    | [] -> Ok measure
    | { locus; measure = m } :: rest ->
        let* () = check (locus <> "") Empty_locus in
        let* () = check (m = measure) Mixed_measures in
        let* () = check (not (List.mem locus seen)) (Duplicate_locus locus) in
        each (locus :: seen) rest
  in
  each [] coordinates

(* Running sums per day: the total of any window is two lookups. For days
   d1 < d2 < d3 with sums 5, 7 and 1, [running] is [0; 5; 12; 13], and the
   window [d2, d3) holds 12 - 5 = 7. *)
let rec first_not_before days key low high =
  if low >= high then low
  else
    let middle = (low + high) / 2 in
    if days.(middle) < key then first_not_before days key (middle + 1) high
    else first_not_before days key low middle

let window_total (days, running) start_day end_exclusive =
  let at day = running.(first_not_before days day 0 (Array.length days)) in
  Z.sub (at end_exclusive) (at start_day)

let running_sums dated =
  let dated = List.sort (fun (a, _) (b, _) -> String.compare a b) dated in
  let _, sums = List.fold_left_map (fun t (_, x) -> (Z.add t x, Z.add t x)) Z.zero dated in
  (Array.of_list (List.map fst dated), Array.of_list (Z.zero :: sums))

let project book ~observed_at ~boundary_presets_text ~grain ~scope ~coordinates =
  let calendar step = Result.map_error (fun _ -> out_of_range) step in
  let* () = check (canonical_date observed_at) Bad_observation_day in
  let* measure = validate_coordinates ~book ~coordinates in
  let* scope_end = calendar (Day.shift_days observed_at 1) in
  let effective_scope = match grain with Day -> scope | Cycle | Month -> All_history in
  let* bounds = configured_bounds ~observed_at ~text:boundary_presets_text in
  let* scope_start =
    match effective_scope with
    | All_history -> Ok bounds.history_start
    | Current_cycle -> Ok bounds.cycle_start
    | Current_month -> Ok (max (String.sub observed_at 0 8 ^ "01") bounds.history_start)
    | Last_30_days ->
        let* from = calendar (Day.shift_days observed_at (-29)) in
        Ok (max from bounds.history_start)
  in
  (* Natural windows (whole days, months or cycles), then each one clipped to
     the scope; a window left empty is dropped. *)
  let rec walk shift first found =
    if first >= scope_end then Ok (List.rev found)
    else
      let* next = calendar (shift first 1) in
      walk shift next ((first, next) :: found)
  in
  let* natural =
    match grain with
    | Day -> walk Day.shift_days scope_start []
    | Month -> walk Day.shift_months (String.sub scope_start 0 8 ^ "01") []
    | Cycle -> Ok bounds.windows
  in
  let clip (start, stop) =
    let start_day = max start scope_start and end_exclusive = min stop scope_end in
    if start_day < end_exclusive then Some (start_day, end_exclusive, start, stop) else None
  in
  let windows = List.filter_map clip natural in
  (* Each chosen Locus's recorded flow per day, in one walk over the book. One
     table per Locus: one table keyed by (Locus, day) read as simply but was
     slower (docs/VERIFICATION.md, 2026-12-05). *)
  let flow = Hashtbl.create 8 in
  List.iter (fun c -> Hashtbl.replace flow c.locus (Hashtbl.create 64)) coordinates;
  let add day (p : Book.posting) =
    match Hashtbl.find_opt flow p.locus with
    | Some days when p.measure = measure ->
        Hashtbl.replace days day
          (Z.add p.amount (Option.value ~default:Z.zero (Hashtbl.find_opt days day)))
    | _ -> ()
  in
  List.iter
    (fun (entry : Book.entry) ->
      if scope_start <= entry.day && entry.day < scope_end then
        List.iter (add entry.day) entry.effects)
    (Book.entries book);
  let sums_of locus =
    running_sums (Hashtbl.fold (fun day x acc -> (day, x) :: acc) (Hashtbl.find flow locus) [])
  in
  let point sums (start_day, end_exclusive, natural_start, natural_end) =
    let observed_days = days_between start_day end_exclusive in
    let total = window_total sums start_day end_exclusive in
    {
      start_day;
      end_exclusive;
      observed_days;
      total;
      value =
        (match grain with Day -> total | Month | Cycle -> Z.ediv total (Z.of_int observed_days));
      complete =
        start_day = natural_start && end_exclusive = natural_end
        && (grain <> Day || start_day < observed_at);
    }
  in
  let series coordinate =
    let sums = sums_of coordinate.locus in
    {
      coordinate;
      label = Book.label book coordinate.locus;
      points = Array.of_list (List.map (point sums) windows);
    }
  in
  Ok
    {
      measure;
      observed_at;
      preset = bounds.preset;
      scope_start;
      scope_end_exclusive = scope_end;
      grain;
      scope = effective_scope;
      series = Array.of_list (List.map series coordinates);
    }
