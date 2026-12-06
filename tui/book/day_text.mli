(** How a day reads on screen: ["2026-12-05"] as ["12-05"] or ["Sat"]. *)

val month_day : string -> string
(** ["2026-12-05"] is ["12-05"]; text of five bytes or fewer stays as written. *)

val weekday : string -> string
(** ["2026-12-05"] is ["Sat"]; [""] when the text is not a day. *)
