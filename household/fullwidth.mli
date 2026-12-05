(** Full-width text from the Japanese input method, made plain. *)

val plain : string -> string
(** ["１，２００"] is ["1,200"] and ["２０２６／１２／５"] is ["2026/12/5"].
    Any other text is kept as it is, so that a reader refuses it, not drops it. *)
