(* Stock and flow: why the watched balances changed between two days.

   For each chosen (Locus, Measure) the window gives a start balance, what came
   in and went out, and the end balance:

     bank  start 300000  in +10000  out -96300  net -86300  end 213700

   A balance is only known where the book can prove it. Bakhlo reconstructs it on
   one of three routes: zero-origin (history starts at nothing), bounded history
   (a known count from a day on), or an opening entry (exact from its own day).
   Before that, the start is unknown, never zero, and the row stays in the
   report. A Locus with no route is listed with the reason, never used to refuse
   the whole report. An opening entry sets balances rather than moving money, so
   it is left out of the flows, and a window that contains it has an unknown net.
   Pinned in test/reports ([STOCK-FLOW]). *)

type missing_support = Empty_cell | No_support | History_refused of string

let missing_code = function
  | Empty_cell -> "empty-cell"
  | No_support -> "no-support"
  | History_refused code -> code

let missing_message = function
  | Empty_cell -> "invalid coordinate token"
  | No_support -> "no zero-origin, bounded, opening or observation support"
  | History_refused "history-support-missing" -> "no zero-origin or bounded history"
  | History_refused "history-support-conflict" -> "zero-origin and bounded history overlap"
  | History_refused "history-bounded-anchor-missing" ->
      "bounded history needs an exact current quantity"
  | History_refused other -> other

type support =
  | Zero_origin
  | Bounded of string  (** Bounded history start. *)
  | Before_start of string  (** Bounded start lies after the window start. *)
  | Opening of string  (** Opening entry dated here: the balance is exact from then. *)
  | Opening_after of string  (** The window ends before the opening entry. *)
  | Opening_on of string  (** Opening entry is dated on the window's first day. *)
  | Opening_inside of string  (** The window contains the opening entry. *)
  | Observation_undated  (** An exact confirmation with no dated boundary. *)
  | Unsupported of missing_support

type coordinate_activity = {
  locus : string;
  support : support;
  start_balance : Z.t option;
  increases : Z.t;
  decreases : Z.t;
  net_change : Z.t option;  (** End minus start; unknown when a boundary is. *)
  end_balance : Z.t option;
  current_balance : Z.t option;
}

type snapshot = {
  start_day : string;
  end_exclusive : string;
  measure : string;
  reconstructed_start : Z.t;  (** Sum of the known starts only. *)
  reconstructed_end : Z.t;  (** Sum of the known ends only. *)
  unknown_starts : int;
  increases_across_events : Z.t;
  decreases_across_events : Z.t;
  net_change : Z.t option;
      (** The tracked motion. Unknown when an opening entry was left out of the
      flows: Start and End still carry it, so the motion is not the sum of the
      in-window flows. *)
  current_tracked : Z.t;  (** Sum of the known current quantities. *)
  coordinates : coordinate_activity list;
  liabilities : coordinate_activity list;
  unsupported : (string * missing_support) list;
  excluded_openings : (string * string) list;
      (** The id and the day of each opening entry left out of the flows. *)
}

let code_of_refusal code =
  match String.index_opt code ':' with Some index -> String.sub code 0 index | None -> code

let day_before day =
  match Day.shift_days day (-1) with Ok previous -> Some previous | Error _ -> None

let coordinate_of ~measure locus : (Book.coordinate, missing_support) result =
  if locus = "" || measure = "" then Error Empty_cell else Ok { locus; measure }

(* The balance at the end of a day, through the shared support rule. With no
   day (the window starts on 0001-01-01) no history reaches back that far. *)
let balance_at ~book ~measure ~coordinate ~day =
  match day with
  | None -> Error "history-precedes-bounded-start"
  | Some day ->
      Result.map_error code_of_refusal
        (Book.pool_at_end_of_day book ~measure ~pool:[ coordinate ] ~day)

(* An opening entry fixes the coordinate from its own date: the recorded Effects
   from there on are then exact, exactly like a bounded start. *)
let opening_day ~book ~(coordinate : Book.coordinate) =
  match List.assoc_opt (coordinate.locus, coordinate.measure) (Book.openings book) with
  | None -> None
  | Some tx -> Option.map (fun (entry : Book.entry) -> entry.day) (Book.find_entry book tx)

(* An observation is exact from an undated confirmation: no per-day boundary can
   be derived from the stored group, so it never back-fills a window start. *)
let observation_exact ~book ~(coordinate : Book.coordinate) =
  match Book.quantity book ~locus:coordinate.locus ~measure:coordinate.measure with
  | Some { support = Book.T.Counted _; _ } -> true
  | _ -> false

type refusal = Bad_day | Empty_window | No_selection | Mixed_measures | Duplicate_selection

let code = function
  | Bad_day -> "bad-day"
  | Empty_window -> "empty-window"
  | No_selection -> "no-selection"
  | Mixed_measures -> "mixed-measures"
  | Duplicate_selection -> "duplicate-selection"

let message = function
  | Bad_day -> "Stock–Flow endpoints must be real YYYY-MM-DD calendar dates."
  | Empty_window -> "Stock–Flow start must be earlier than end."
  | No_selection -> "Stock–Flow requires a nonempty configured coordinate selection."
  | Mixed_measures -> "Stock–Flow selected balances span multiple measures."
  | Duplicate_selection -> "Stock–Flow selected coordinates contain duplicates."

let ( let* ) = Result.bind
let check ok refusal = if ok then Ok () else Error refusal
let known = function Ok value -> Some value | Error _ -> None

let total pick rows =
  List.fold_left (fun t row -> match pick row with Some v -> Z.add t v | None -> t) Z.zero rows

(* What one entry did to each pooled Locus: the net of its rows there. *)
let nets ~measure ~pooled (entry : Book.entry) =
  let add nets (p : Book.posting) =
    if p.measure <> measure || not (pooled p.locus) then nets
    else
      let before = Option.value ~default:Z.zero (List.assoc_opt p.locus nets) in
      (p.locus, Z.add before p.amount) :: List.remove_assoc p.locus nets
  in
  List.fold_left add [] entry.effects

let compute book ~measure ~tracked_coords ~liability_coords ~start ~stop =
  let* () = check (Day.is_valid start && Day.is_valid stop) Bad_day in
  let* () = check (start < stop) Empty_window in
  let* () = check (tracked_coords <> []) No_selection in
  let* () = check (List.for_all (fun (_, m) -> m = measure) tracked_coords) Mixed_measures in
  let* () =
    check
      (List.length (List.sort_uniq compare tracked_coords) = List.length tracked_coords)
      Duplicate_selection
  in
  (* The tracked cells, then the liabilities, each once, in this Measure. *)
  let pool =
    List.fold_left
      (fun pool ((_, m) as cell) ->
        if m <> measure || List.mem cell pool then pool else cell :: pool)
      []
      (tracked_coords @ liability_coords)
    |> List.rev
  in
  let pooled locus = List.mem_assoc locus pool in
  (* Every opening entry sets balances, so the whole entry is never a flow of
     the window that contains it: neither the opening coordinate's row nor its
     counterpart's. Only openings of this Measure count. *)
  let openings = Hashtbl.create 8 in
  List.iter
    (fun ((_, m), tx) -> if m = measure then Hashtbl.replace openings tx ())
    (Book.openings book);
  (* One walk over the book: each pooled Locus's dated nets (to reconstruct a
     boundary from today's balance), its flows inside the window, and the
     opening entries the window leaves out. *)
  let dated = Hashtbl.create 16 and flows = Hashtbl.create 16 in
  let excluded = ref [] and touched_by_excluded = Hashtbl.create 4 in
  let walk (entry : Book.entry) =
    let nets = nets ~measure ~pooled entry in
    let push (locus, q) =
      Hashtbl.replace dated locus
        ((entry.day, q) :: Option.value ~default:[] (Hashtbl.find_opt dated locus))
    in
    let flow (locus, q) =
      let ins, outs = Option.value ~default:(Z.zero, Z.zero) (Hashtbl.find_opt flows locus) in
      Hashtbl.replace flows locus (Z.add ins (Z.max Z.zero q), Z.add outs (Z.min Z.zero q))
    in
    List.iter push nets;
    if start <= entry.day && entry.day < stop then
      if not (Hashtbl.mem openings entry.id) then List.iter flow nets
      else if nets <> [] then begin
        excluded := (entry.id, entry.day) :: !excluded;
        List.iter (fun (locus, _) -> Hashtbl.replace touched_by_excluded locus ()) nets
      end
  in
  List.iter walk (Book.entries book);
  let recorded_on_or_after locus day =
    total
      (fun (d, q) -> if d >= day then Some q else None)
      (Option.value ~default:[] (Hashtbl.find_opt dated locus))
  in
  let current locus =
    Option.map (fun (q : Book.T.quantity) -> q.amount) (Book.quantity book ~locus ~measure)
  in
  let start_day = day_before start and end_day = day_before stop in
  (* Each Locus's support and its two boundary balances, each known or not. *)
  let classify locus =
    match coordinate_of ~measure locus with
    | Error why -> (Unsupported why, None, None)
    | Ok coordinate -> (
        let at day = balance_at ~book ~measure ~coordinate ~day in
        match
          ( Book.has_zero_origin book ~locus ~measure,
            Book.bounded_history_start book ~locus ~measure )
        with
        | true, Some _ ->
            (* Book refuses this pair on read (support-overlap), so it is kept
               only as a named code, never guessed. *)
            (Unsupported (History_refused "history-support-conflict"), None, None)
        | true, None ->
            (* No Effect can precede the first calendar day, so a window that
               starts before all history starts at exactly zero. *)
            let start =
              match start_day with None -> Some Z.zero | Some _ -> known (at start_day)
            in
            (Zero_origin, start, known (at end_day))
        | false, Some first_day -> (
            match at start_day with
            | Error "history-precedes-bounded-start" ->
                (Before_start first_day, None, known (at end_day))
            | Error code -> (Unsupported (History_refused code), None, None)
            | Ok value -> (Bounded first_day, Some value, known (at end_day)))
        | false, None -> (
            match opening_day ~book ~coordinate with
            | Some opening ->
                (* The balance at a boundary is today's exact quantity minus the
                   recorded Effects dated on or after it, exact only after the
                   opening entry's own day. *)
                let boundary day =
                  match current locus with
                  | Some q when day > opening -> Some (Z.sub q (recorded_on_or_after locus day))
                  | _ -> None
                in
                let support =
                  if start > opening then Opening opening
                  else if start = opening then Opening_on opening
                  else if opening < stop then Opening_inside opening
                  else Opening_after opening
                in
                (support, boundary start, boundary stop)
            | None when observation_exact ~book ~coordinate -> (Observation_undated, None, None)
            | None -> (Unsupported No_support, None, None)))
  in
  (* Net is the motion between the two boundaries: unknown when either is, or
     when an excluded opening entry still sits in both. *)
  let activity (locus, _) =
    let support, start_balance, end_balance = classify locus in
    let increases, decreases =
      Option.value ~default:(Z.zero, Z.zero) (Hashtbl.find_opt flows locus)
    in
    let net_change =
      match (start_balance, end_balance) with
      | Some a, Some b when not (Hashtbl.mem touched_by_excluded locus) -> Some (Z.sub b a)
      | _ -> None
    in
    {
      locus;
      support;
      start_balance;
      increases;
      decreases;
      net_change;
      end_balance;
      current_balance = current locus;
    }
  in
  let coordinates = List.map activity pool in
  let reason (c : coordinate_activity) =
    match c.support with Unsupported why -> Some why | _ -> None
  in
  let supported = List.filter (fun c -> reason c = None) coordinates in
  let increases = total (fun c -> Some c.increases) supported
  and decreases = total (fun c -> Some c.decreases) supported in
  Ok
    {
      start_day = start;
      end_exclusive = stop;
      measure;
      reconstructed_start = total (fun c -> c.start_balance) supported;
      reconstructed_end = total (fun c -> c.end_balance) supported;
      unknown_starts = List.length (List.filter (fun c -> c.start_balance = None) supported);
      increases_across_events = increases;
      decreases_across_events = decreases;
      (* Unknown when an opening entry was left out of the flows: Start and End
         still carry it. *)
      net_change = (if !excluded = [] then Some (Z.add increases decreases) else None);
      current_tracked = total (fun c -> c.current_balance) supported;
      coordinates = supported;
      liabilities = List.filter (fun c -> List.mem_assoc c.locus liability_coords) coordinates;
      unsupported =
        List.filter_map (fun c -> Option.map (fun why -> (c.locus, why)) (reason c)) coordinates;
      excluded_openings = List.sort compare !excluded;
    }
