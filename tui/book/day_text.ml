let month_day day = if String.length day > 5 then String.sub day 5 (String.length day - 5) else day

let weekday day =
  match Bakhlo_household.Day.weekday day with
  | Ok i -> [| "Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat"; "Sun" |].(i)
  | Error _ -> ""
