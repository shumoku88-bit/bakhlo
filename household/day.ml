(* Days: the household's dates, written YYYY-MM-DD.

     "2026/12/5"          ->  "2026-12-05"
     "２０２６．１２．５" ->  "2026-12-05"
     "2026-02-29"         ->  refused, 2026 is not a leap year

   Days run from 0001-01-01 to 9999-12-31 in the Gregorian calendar, drawn
   back before 1582 as well. There is no clock here: today comes from the caller. *)

let ( let* ) = Result.bind
let outside = "Date is outside 0001–9999."
let is_leap_year y = y mod 400 = 0 || (y mod 4 = 0 && y mod 100 <> 0)

let days_in_month ~year ~month =
  match month with
  | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
  | 4 | 6 | 9 | 11 -> 30
  | 2 -> if is_leap_year year then 29 else 28
  | _ -> 0

let print (y, m, d) = Printf.sprintf "%04d-%02d-%02d" y m d

(* A four-digit year, then a month and a day of one or two digits, with the
   same "-", "/" or "." between them. "2026-12/5" mixes two and is refused. *)
let read text =
  let text = Fullwidth.plain text in
  let digits s = String.for_all (fun c -> '0' <= c && c <= '9') s in
  let short s = String.length s = 1 || String.length s = 2 in
  let separator = List.find_opt (String.contains text) [ '-'; '/'; '.' ] in
  match Option.map (fun c -> String.split_on_char c text) separator with
  | Some [ y; m; d ]
    when String.length y = 4 && short m && short d && List.for_all digits [ y; m; d ] ->
      let y, m, d = (int_of_string y, int_of_string m, int_of_string d) in
      if y >= 1 && m >= 1 && m <= 12 && d >= 1 && d <= days_in_month ~year:y ~month:m then
        Some (y, m, d)
      else None
  | _ -> None

let normalize text = Option.to_result ~none:"invalid-date" (Option.map print (read text))
let parts text = Option.to_result ~none:"Enter a real Gregorian date." (read text)
let is_valid day = Bakhlo_book_txt.Book_txt.valid_date day

(* Counting days: 0001-01-01 is day 0, and it was a Monday. *)
let index text =
  let* y, m, d = parts text in
  let before = [| 0; 0; 31; 59; 90; 120; 151; 181; 212; 243; 273; 304; 334 |] in
  let leap_day = if m > 2 && is_leap_year y then 1 else 0 in
  let p = y - 1 in
  Ok ((p * 365) + (p / 4) - (p / 100) + (p / 400) + before.(m) + leap_day + d - 1)

let weekday text = Result.map (fun i -> i mod 7) (index text)

(* Moving by days walks the calendar one day at a time. *)
let tomorrow (y, m, d) =
  if d < days_in_month ~year:y ~month:m then (y, m, d + 1)
  else if m < 12 then (y, m + 1, 1)
  else (y + 1, 1, 1)

let yesterday (y, m, d) =
  if d > 1 then (y, m, d - 1)
  else if m > 1 then (y, m - 1, days_in_month ~year:y ~month:(m - 1))
  else (y - 1, 12, 31)

let shift_days text n =
  let rec walk day n =
    if n > 0 then walk (tomorrow day) (n - 1)
    else if n < 0 then walk (yesterday day) (n + 1)
    else day
  in
  match read text with
  | None -> Error "invalid-date"
  | Some day ->
      let ((y, _, _) as day) = walk day n in
      if y >= 1 && y <= 9999 then Ok (print day) else Error "date-out-of-range"

(* Moving by months or years keeps the day, but not past the month's end:
   one month after 2026-01-31 is 2026-02-28. *)
let fit y m d =
  if y < 1 || y > 9999 then Error outside
  else Ok (print (y, m, min d (days_in_month ~year:y ~month:m)))

let shift_months text n =
  let* y, m, d = parts text in
  let months = ((y - 1) * 12) + (m - 1) + n in
  if months < 0 then Error outside else fit ((months / 12) + 1) ((months mod 12) + 1) d

let shift_years text n =
  let* y, m, d = parts text in
  fit (y + n) m d
