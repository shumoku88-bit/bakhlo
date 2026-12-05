(** Amounts, as exact whole numbers of the smallest unit.

    The caller gives the scale ([decimals], 0 to 9), the decimal places of the
    smallest unit: at scale 2, [123] is 1.23. Nothing is rounded. A refusal is a
    short code such as ["invalid-amount"]; test/amounts lists them all. *)

val format : decimals:int -> Z.t -> string
(** At scale 2, [1250] prints as ["12.50"] and [-1] as ["-0.01"]. *)

val parse_positive : decimals:int -> string -> (Z.t, string) result
(** A payment: more than zero, and may be arithmetic.

    At scale 0, ["(500+300)/2"] is [400], and ["100/3"] is refused. At scale 2,
    ["1.000"] is refused but ["1.000+0"] is [100]: a number on its own keeps the
    places it was written with. Full-width text such as ["１，２００"] is read too. *)

val parse_signed : decimals:int -> string -> (Z.t, string) result
(** A balance that was seen: zero or negative too, never arithmetic.

    At scale 2, ["-1.23"] is [-123] and ["0"] is [0]. The sign is a plain [-] or
    [+]; plain spaces, tabs and newlines around the text are ignored. *)
