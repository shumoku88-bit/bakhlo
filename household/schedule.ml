(* Plans in series.

   Rent paid from the bank every month is one series; the same rent paid once
   from the wallet is another. A series is the open plans of one Measure that
   move money between the same Loci the same way, whatever their amounts.
   Nothing about it is stored.

   A series is useful twice: when the rent goes up, every plan gets the new
   amount at once; and when the coming months are filled in, each new plan
   keeps the day of the month. *)

type shape = { negative : string list; positive : string list }

let shape (p : Book.plan) =
  let side sign =
    List.sort_uniq String.compare
      (List.filter_map (fun (locus, q) -> if Z.sign q = sign then Some locus else None) p.changes)
  in
  { negative = side (-1); positive = side 1 }

let same (a : Book.plan) (b : Book.plan) = a.measure = b.measure && shape a = shape b

(* By day, then by id. String.compare twice, not [compare] on the pairs: that
   read more simply but was slower (docs/VERIFICATION.md, 2026-12-05). *)
let by_day (a : Book.plan) (b : Book.plan) =
  match String.compare a.day b.day with 0 -> String.compare a.id b.id | order -> order

let series_of book source =
  let plans = Book.open_plans book in
  if List.mem source plans then Ok (List.stable_sort by_day (List.filter (same source) plans))
  else Error "source-not-open"

let series book =
  let rec group = function
    | [] -> []
    | p :: rest ->
        let mine, others = List.partition (same p) rest in
        (p :: mine) :: group others
  in
  group (List.stable_sort by_day (Book.open_plans book))

(* A new price fits a plan with one payer and one receiver. A split plan is
   refused: how to share the new price among its rows is not guessed. *)
let simple_amount (p : Book.plan) =
  match p.changes with
  | [ (a, x); (b, y) ] when a <> b && Z.sign x * Z.sign y < 0 -> Some (Z.max x y)
  | _ -> None

let with_amount amount (p : Book.plan) =
  let signed q = if Z.sign q < 0 then Z.neg amount else amount in
  { p with changes = List.map (fun (locus, q) -> (locus, signed q)) p.changes }

let change_amount plans ~amount =
  match List.find_opt (fun p -> simple_amount p = None) plans with
  | Some p -> Error ("split-plan:" ^ p.id)
  | None -> (
      match List.filter (fun p -> simple_amount p <> Some amount) plans with
      | [] -> Error "unchanged"
      | plans -> Ok (List.map (with_amount amount) plans))

(* Filling in the coming months. Monthly from 2026-01-31, the next is 2026-02-31,
   which does not exist: it is Missing, left for the household to date, never
   moved to another day. The one after is 2026-03-31 again. *)
type slot = Dated of string | Missing of { year : int; month : int; day : int }

let slot ~anchor ~every_months k =
  match Day.parts anchor with
  | Error _ -> None
  | Ok (year, month, day) ->
      let months = (year * 12) + (month - 1) + (k * every_months) in
      let year = months / 12 and month = (months mod 12) + 1 in
      if year < 1 || year > 9999 then None
      else if day > Day.days_in_month ~year ~month then Some (Missing { year; month; day })
      else Some (Dated (Printf.sprintf "%04d-%02d-%02d" year month day))
