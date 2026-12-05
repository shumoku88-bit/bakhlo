(** Plans in series: the open plans of one Measure that move money between the
    same Loci the same way, whatever their amounts. Nothing about it is stored. *)

type shape = { negative : string list; positive : string list }
(** Who pays and who receives: sorted Loci, each listed once. *)

val shape : Book.plan -> shape

val series_of : Book.t -> Book.plan -> (Book.plan list, string) result
(** The series of an open plan, by day then ID; ["source-not-open"] when the plan
    is paid, cancelled or not in the book. *)

val series : Book.t -> Book.plan list list
(** Every open plan in its series; series by their first day, plans by day then ID. *)

val simple_amount : Book.plan -> Z.t option
(** The amount of a plan with one payer and one receiver; [None] for a split plan. *)

val change_amount : Book.plan list -> amount:Z.t -> (Book.plan list, string) result
(** The plans that get the new [amount], signs kept. ["split-plan:<id>"] refuses a
    split plan, and ["unchanged"] a series already at that amount. *)

type slot = Dated of string | Missing of { year : int; month : int; day : int }

val slot : anchor:string -> every_months:int -> int -> slot option
(** The [k]-th plan after [anchor], on the anchor's day of the month.
    [slot ~anchor:"2026-01-31" ~every_months:1 1] is [Missing] (no February 31st);
    [None] outside 0001–9999 or for an anchor that is not a real day. *)
