(** Days, written YYYY-MM-DD, from 0001-01-01 to 9999-12-31. No clock. *)

val normalize : string -> (string, string) result
(** A typed date, written the book's way: ["2026/12/5"] and ["２０２６．１２．５"]
    are ["2026-12-05"]. Not a real day is ["invalid-date"]. *)

val is_valid : string -> bool
(** Already written the book's way, and a real day. *)

val is_leap_year : int -> bool
val days_in_month : year:int -> month:int -> int

val parts : string -> (int * int * int, string) result
(** ["2026/12/5"] is [(2026, 12, 5)]. *)

val index : string -> (int, string) result
(** Days counted from 0001-01-01, which is [0]. *)

val weekday : string -> (int, string) result
(** Monday is [0], Sunday is [6]. *)

val shift_days : string -> int -> (string, string) result
(** [shift_days "2026-12-31" 1] is ["2027-01-01"]. *)

val shift_months : string -> int -> (string, string) result
(** The day stops at the month's end: [shift_months "2026-01-31" 1] is ["2026-02-28"]. *)

val shift_years : string -> int -> (string, string) result
(** [shift_years "2024-02-29" 1] is ["2025-02-28"]. *)
