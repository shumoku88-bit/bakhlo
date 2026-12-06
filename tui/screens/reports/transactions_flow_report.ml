(* Transactions Flow Report: incidence matrix of activity per coordinate, sorted by gross volume. *)
module B = Bakhlo_household.Book
module IncExp = Income_expense_report
module TF = Bakhlo_household.Transactions_flow
module O = Ui_render

type row_activity = TF.row = {
  locus : string;
  measure : string;
  increase : Z.t;
  decrease : Z.t;
  net : Z.t;
  gross : Z.t;
  moves : TF.move list;
}

type report = { period : IncExp.period; rows : row_activity list }

type t = {
  preset : IncExp.period_preset;
  period_offset : int;
  selected_row : int;
  detail_focused : bool;
  detail_scroll : int;
}

let initial () =
  {
    preset = IncExp.Month;
    period_offset = 0;
    selected_row = 0;
    detail_focused = false;
    detail_scroll = 0;
  }

let compute_report ~book ~(period : IncExp.period) =
  { period; rows = TF.compute book ~start:period.start_day ~stop:period.end_exclusive }

(* A coordinate as the reader knows it: "食費/jpy", or "food/jpy" without a label. *)
let coordinate_name ~book (r : row_activity) =
  let label = B.label book r.locus in
  (if label <> "" && label <> r.locus then label else r.locus) ^ "/" ^ r.measure

let money ~book (r : row_activity) z = Book_display.format_money book r.measure z
let signed ~book r z = (if Z.sign z > 0 then "+" else "") ^ money ~book r z

let render_summary_lines ~width ~width_of ~book ~report ~selected_row =
  let pad_w = max 0 (width - 4) in
  let header =
    [
      (O.Heading, Printf.sprintf "Transactions Flow  [%s]" report.period.label);
      ( O.Chrome,
        Printf.sprintf "Window: %s .. %s (exclusive)" report.period.start_day
          report.period.end_exclusive );
      ( O.Plain,
        Printf.sprintf "%d active coordinate(s); zero cells omitted. Sorted by gross volume."
          (List.length report.rows) );
      (O.Plain, "");
    ]
  in
  if report.rows = [] then header @ [ (O.Chrome, "  (no transaction activity in this window)") ]
  else
    let col_coord = max 14 (min 24 (pad_w * 30 / 100)) in
    let col_num = max 9 (min 13 ((pad_w - col_coord - 10) / 4)) in
    let col_ev = max 6 (pad_w - col_coord - (col_num * 4) - 4) in
    (* "> 食費/jpy   -1,200   1,200   +0   -1,200   3": the marker, then the columns. *)
    let line marker name net gross increase decrease events =
      marker ^ O.pad ~width_of col_coord name ^ " "
      ^ String.concat " "
          (List.map (O.pad_left ~width_of col_num) [ net; gross; increase; decrease ])
      ^ " "
      ^ O.pad_left ~width_of col_ev events
    in
    let row index (r : row_activity) =
      let chosen = index = selected_row in
      ( (if chosen then O.Active else O.Plain),
        line
          (if chosen then "> " else "  ")
          (coordinate_name ~book r) (signed ~book r r.net) (money ~book r r.gross)
          ("+" ^ money ~book r r.increase)
          (money ~book r r.decrease)
          (string_of_int (List.length r.moves)) )
    in
    header
    @ [
        (O.Chrome, line "  " "Coordinate" "Net" "Gross" "+In" "-Out" "Events");
        (O.Chrome, O.rule ~width_of pad_w);
      ]
    @ List.mapi row report.rows

let render_detail_lines ~book ~report ~selected_row =
  match List.nth_opt report.rows selected_row with
  | None ->
      [
        (O.Heading, "Transactions Flow Overview");
        (O.Plain, "Select an active coordinate from the table to view its transactions.");
        (O.Chrome, "");
        (O.Plain, "Keys & Navigation:");
        (O.Plain, "  1-5: Period presets (Month, Cycle, Prev Cycle, Year, All Time)");
        (O.Plain, "  [ / ]: Shift period back / forward");
        (O.Plain, "  j / k: Select coordinate row");
        (O.Plain, "  Tab: Toggle table / details");
        (O.Plain, "  p: Print preview");
        (O.Plain, "  Esc / q: Return to Home");
      ]
  | Some r ->
      let label = B.label book r.locus in
      let locus_name =
        if label <> "" && label <> r.locus then Printf.sprintf "%s [%s]" label r.locus else r.locus
      in
      let move (m : TF.move) =
        let memo =
          match B.find_entry book m.id with Some e -> Option.value ~default:"" e.memo | None -> ""
        in
        let desc = if memo = "" then "[" ^ m.id ^ "]" else memo ^ "  [" ^ m.id ^ "]" in
        ( O.Plain,
          Printf.sprintf "  %s  %14s  %s" m.day (signed ~book r m.amount ^ " " ^ r.measure) desc )
      in
      [
        (O.Heading, "Coordinate Flow Details");
        (O.Active, Printf.sprintf "Locus: %s   Measure: %s" locus_name r.measure);
        ( O.Plain,
          Printf.sprintf "Period: %s (%s .. %s)" report.period.label report.period.start_day
            report.period.end_exclusive );
        (O.Chrome, "");
        (O.Plain, Printf.sprintf "Net Activity:   %s %s" (signed ~book r r.net) r.measure);
        (O.Plain, Printf.sprintf "Gross Volume:   %s %s" (money ~book r r.gross) r.measure);
        (O.Plain, Printf.sprintf "Total Inflows:  +%s %s" (money ~book r r.increase) r.measure);
        (O.Plain, Printf.sprintf "Total Outflows: %s %s" (money ~book r r.decrease) r.measure);
        (O.Plain, Printf.sprintf "Total Events:   %d transactions" (List.length r.moves));
        (O.Chrome, "");
        (O.Heading, "Contributing Transactions:");
      ]
      @ List.map move r.moves

(* The print pads by bytes, as a printer's fixed columns do. *)
let print_summary ~book ~(report : report) =
  let row (r : row_activity) =
    Printf.sprintf "  %-24s %12s %12s %12s %12s %6d" (coordinate_name ~book r)
      (signed ~book r r.net ^ " " ^ r.measure)
      (money ~book r r.gross ^ " " ^ r.measure)
      ("+" ^ money ~book r r.increase)
      (money ~book r r.decrease) (List.length r.moves)
  in
  [
    Printf.sprintf "Transactions Flow Report - %s" report.period.label;
    Printf.sprintf "Window: %s through %s (exclusive)" report.period.start_day
      report.period.end_exclusive;
    Printf.sprintf "Active Coordinates: %d" (List.length report.rows);
    String.make 80 '=';
    "  Coordinate                 Net         Gross          +In         -Out  Events";
    String.make 80 '-';
  ]
  @ List.map row report.rows
