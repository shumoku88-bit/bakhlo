(* Stock-Flow Report: single-measure tracked balance motion over explicit
   boundaries. A coordinate is reconstructed on one of the supported routes:
   zero-origin, bounded history, or an opening entry (exact from the opening
   entry's own day). An observation is exact only at its confirmation, so it
   never yields a window boundary. Never a fabricated zero; unsupported
   coordinates are listed, not used to refuse the whole report. *)
module B = Bakhlo_household.Book
module SF = Bakhlo_household.Stock_flow
module IncExp = Income_expense_report
module O = Ui_render

type t = { preset : IncExp.period_preset; period_offset : int }

(* The configured cycle is the default Stock–Flow window. *)
let initial () = { preset = IncExp.Cycle; period_offset = 0 }

(* Amounts as the table reads them: "1,200", "+300", "—" when unknown; with the
   Measure, "1,200 jpy". *)
let money ~book m z = Book_display.format_money book m z
let signed ~book m z = (if Z.sign z > 0 then "+" else "") ^ money ~book m z
let known ~book m = function Some z -> money ~book m z | None -> "—"
let known_signed ~book m = function Some z -> signed ~book m z | None -> "—"
let unsigned_val ~book m z = money ~book m z ^ " " ^ m
let signed_val ~book m z = signed ~book m z ^ " " ^ m
let net_val ~book m = function Some z -> signed_val ~book m z | None -> "—"

let coordinate_label ~book ~measure (c : SF.coordinate_activity) =
  let label = B.label book c.locus in
  (if label <> "" && label <> c.locus then label else c.locus) ^ "/" ^ measure

let support_note (c : SF.coordinate_activity) =
  match c.support with
  | SF.Before_start start_day ->
      Some (Printf.sprintf "start unknown; bounded history starts %s" start_day)
  | Opening day -> Some (Printf.sprintf "start known from the opening entry dated %s" day)
  | Opening_after day ->
      Some
        (Printf.sprintf "start and end unknown; the window ends before the opening entry dated %s"
           day)
  | Opening_on day ->
      Some
        (Printf.sprintf
           "start unknown; the window starts on the opening entry dated %s, whose whole entry is \
            not a flow"
           day)
  | Opening_inside day ->
      Some
        (Printf.sprintf
           "start unknown; the window contains the opening entry dated %s, whose whole entry is \
            not a flow"
           day)
  | Observation_undated ->
      Some
        "start unknown; the confirmation is exact, but the balance before it is not derivable, so \
         the window boundaries stay unknown"
  | Zero_origin | Bounded _ | Unsupported _ -> None

(* A coordinate's five cells: Start, +In, -Out, End and Net. *)
let cells ~book ~net m (c : SF.coordinate_activity) =
  [
    known ~book m c.start_balance;
    "+" ^ money ~book m c.increases;
    money ~book m c.decreases;
    known ~book m c.end_balance;
    net c.net_change;
  ]

(* The notes under the table, each said once for the screen and the print. *)
let opening_notes (report : SF.snapshot) =
  List.map
    (fun (id, day) ->
      Printf.sprintf
        "  The opening entry %s dated %s is left out of the in-window flows on both sides." id day)
    report.excluded_openings
  @
  if report.excluded_openings = [] then []
  else [ "  Start and End include those entries; +In and -Out do not." ]

let support_notes ~book (report : SF.snapshot) =
  List.filter_map
    (fun (c : SF.coordinate_activity) ->
      Option.map
        (fun note ->
          Printf.sprintf "  %s: %s" (coordinate_label ~book ~measure:report.measure c) note)
        (support_note c))
    report.coordinates

let unsupported_notes (report : SF.snapshot) =
  List.map
    (fun (locus, reason) ->
      Printf.sprintf "  %s/%s: %s" locus report.measure (SF.missing_message reason))
    report.unsupported

let footnote_lines ~book (report : SF.snapshot) =
  (if report.unknown_starts > 0 then
     [
       Printf.sprintf "  The start total excludes %d coordinate(s) whose start is unknown."
         report.unknown_starts;
       "  The end total still adds every known end.";
     ]
   else [])
  @ opening_notes report @ support_notes ~book report
  @
  match unsupported_notes report with
  | [] -> []
  | notes -> "  Unsupported coordinates (not reconstructed):" :: notes

(* Liabilities keep their remaining end balance, so debt payoff shows from window
   to window; an unknown end falls back to the quantity now. *)
let liability_lines ~book m (rows : SF.coordinate_activity list) =
  let sum = List.fold_left Z.add Z.zero in
  let now (c : SF.coordinate_activity) =
    match c.end_balance with Some _ -> None | None -> c.current_balance
  in
  let known_start = List.filter_map (fun (c : SF.coordinate_activity) -> c.start_balance) rows in
  let known_end = List.filter_map (fun (c : SF.coordinate_activity) -> c.end_balance) rows in
  let known_now = List.filter_map now rows in
  let line name start increases decreases stop =
    Printf.sprintf "    %-22s %10s %10s %10s %10s" name start
      ("+" ^ money ~book m increases)
      (money ~book m decreases) stop
  in
  let row (c : SF.coordinate_activity) =
    let now = match now c with Some z -> "  now " ^ money ~book m z | None -> "" in
    let support = match support_note c with Some note -> "  (" ^ note ^ ")" | None -> "" in
    ( O.Plain,
      line
        (coordinate_label ~book ~measure:m c)
        (known ~book m c.start_balance) c.increases c.decreases (known ~book m c.end_balance)
      ^ now ^ support )
  in
  let total =
    line
      (if known_end = [] && known_now <> [] then "Debt remaining (now)" else "Debt remaining")
      (if known_start = [] then "—" else signed ~book m (sum known_start))
      (sum (List.map (fun (c : SF.coordinate_activity) -> c.increases) rows))
      (sum (List.map (fun (c : SF.coordinate_activity) -> c.decreases) rows))
      (if known_end = [] && known_now = [] then "—"
       else signed ~book m (sum (known_end @ known_now)))
  in
  if rows = [] then []
  else
    ( O.Chrome,
      if known_end <> [] then "  Liabilities (start / +In / -Out / end)"
      else "  Liabilities (end unknown; current quantity only)" )
    :: List.map row rows
    @ [ (O.Plain, total); (O.Plain, "") ]

let render_summary_lines ~width ~width_of ~book ~(period : IncExp.period) ~(report : SF.snapshot) =
  let pad_w = max 0 (width - 4) in
  let m = report.measure in
  let col_name = max 14 (min 26 (pad_w * 25 / 100)) in
  let col_num = max 9 (min 12 ((pad_w - col_name - 8) / 5)) in
  let line name cells =
    "  " ^ O.pad ~width_of col_name name
    ^ String.concat "" (List.map (fun cell -> " " ^ O.pad_left ~width_of col_num cell) cells)
  in
  let figure style label value = (style, Printf.sprintf "  %-36s %16s" label value) in
  let blank = (O.Plain, "") in
  let rule = (O.Chrome, O.rule ~width_of pad_w) in
  let total =
    [
      money ~book m report.reconstructed_start;
      "+" ^ money ~book m report.increases_across_events;
      money ~book m report.decreases_across_events;
      money ~book m report.reconstructed_end;
      known_signed ~book m report.net_change;
    ]
  in
  [
    (O.Heading, Printf.sprintf "Stock–Flow  [%s • %s]" period.label m);
    (O.Chrome, Printf.sprintf "Window: %s .. %s (exclusive)" period.start_day period.end_exclusive);
    (O.Plain, "Why did the tracked balance change between two boundaries?");
    blank;
    figure O.Plain "Reconstructed at start:" (unsigned_val ~book m report.reconstructed_start);
    figure O.Plain "Reconstructed at end:" (unsigned_val ~book m report.reconstructed_end);
    blank;
    figure O.Plain "Tracked increases across Events:"
      (signed_val ~book m report.increases_across_events);
    figure O.Plain "Tracked decreases across Events:"
      (signed_val ~book m report.decreases_across_events);
    figure O.Active "Net change in tracked balance:" (net_val ~book m report.net_change);
    blank;
    figure O.Chrome "Current tracked balance now:" (unsigned_val ~book m report.current_tracked);
    blank;
    (O.Chrome, line "Coordinate" [ "Start"; "+In"; "-Out"; "End"; "Net" ]);
    rule;
  ]
  @ List.map
      (fun c ->
        ( O.Plain,
          line (coordinate_label ~book ~measure:m c) (cells ~book ~net:(known_signed ~book m) m c)
        ))
      report.coordinates
  @ [ rule; (O.Heading, line ("Total (" ^ m ^ ")") total); blank ]
  @ liability_lines ~book m report.liabilities
  @ List.map (fun text -> (O.Chrome, text)) (footnote_lines ~book report)

(* The print pads by bytes, as a printer's fixed columns do. *)
let print_summary ~book ~(period : IncExp.period) ~(report : SF.snapshot) =
  let m = report.measure in
  let line name cells =
    Printf.sprintf "  %-22s" name
    ^ String.concat "" (List.map (fun cell -> Printf.sprintf " %12s" cell) cells)
  in
  let figure label value = Printf.sprintf "  %-34s%16s" label value in
  [
    Printf.sprintf "Stock–Flow Report - %s (%s)" period.label m;
    Printf.sprintf "Window: %s through %s (exclusive)" period.start_day period.end_exclusive;
    String.make 80 '=';
    figure "Reconstructed at start:" (unsigned_val ~book m report.reconstructed_start);
    figure "Reconstructed at end:" (unsigned_val ~book m report.reconstructed_end);
    figure "Tracked increases across Events:" (signed_val ~book m report.increases_across_events);
    figure "Tracked decreases across Events:" (signed_val ~book m report.decreases_across_events);
    figure "Net change in tracked balance:" (net_val ~book m report.net_change);
    figure "Current tracked balance now:" (unsigned_val ~book m report.current_tracked);
    String.make 80 '-';
    line "Coordinate" [ "Start"; "+In"; "-Out"; "End"; "Net" ];
    String.make 80 '-';
  ]
  @ List.map
      (fun c -> line (coordinate_label ~book ~measure:m c) (cells ~book ~net:(net_val ~book m) m c))
      report.coordinates
  @ opening_notes report @ support_notes ~book report @ unsupported_notes report
  @ [ String.make 80 '=' ]
