(* Liquidity: CONDITIONAL selected-balance path under one explicit assumption.
   Unlike Daily Pace this keeps future conditional inflows and refuses overdue
   selected changes; it never claims a forecast path or a known low-water mark. *)
module L = Bakhlo_household.Liquidity
module O = Ui_render

let display_point_rows = 12

let render_lines ~book (snapshot : L.snapshot) =
  let measure = snapshot.measure in
  (* "-1,200 jpy"; a signed one reads "+3,000". *)
  let money n = Book_display.format_money book measure n ^ " " ^ measure in
  let signed n = (if Z.sign n > 0 then "+" else "") ^ Book_display.format_money book measure n in
  let header =
    [
      (O.Heading, "CONDITIONAL selected-balance outlook");
      (O.Plain, "As of: " ^ snapshot.as_of);
      ( O.Plain,
        Printf.sprintf "Assumption: no additional Scheduled items through %s"
          snapshot.assumed_complete_through );
      (O.Plain, "Current selected balance: " ^ money snapshot.current_selected);
      (O.Chrome, "Selection is replaceable; this is not canonical liquidity.");
      ( O.Chrome,
        "Numbers are conditional on the explicit assumption; nothing is stored or evidence." );
      (O.Chrome, "Same-day changes are netted; no intraday ordering is claimed.");
      (O.Plain, "");
    ]
  in
  let point (point : L.point) =
    ( O.Plain,
      Printf.sprintf "%s  Scheduled %s  -> %s" point.date (signed point.scheduled_change)
        (money point.balance) )
  in
  let omitted = List.length snapshot.points - display_point_rows in
  let path =
    match snapshot.points with
    | [] -> [ (O.Plain, "No selected Scheduled changes fall within the assumption date.") ]
    | points ->
        List.map point (List.take display_point_rows points)
        @
        if omitted <= 0 then []
        else
          [
            ( O.Plain,
              Printf.sprintf "… %d later change point(s) omitted; totals include all points."
                omitted );
          ]
  in
  let totals =
    [
      (O.Plain, "");
      (O.Heading, "Conditional balance at horizon: " ^ money (L.final_at_horizon snapshot));
      (O.Heading, "Conditional day-boundary low-water: " ^ money (L.low_water snapshot));
    ]
  in
  header @ path @ totals
