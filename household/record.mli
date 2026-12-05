(** Pure Record form rules. Rows retain order, multiplicity and keys; no clock,
    I/O or publisher. Book admission remains the authority on saving. *)

type row = { key : string option; locus : string; negative : bool; amount : string }
type t = { measure : string; rows : row list }

val open_edit : book:Book.t -> Book.entry -> (t, string) result
(** The form an entry opens with for correction. An admitted book has no empty,
    zero or unbalanced Movement, so the refusals are [linked-entry] (Exchange,
    Reversal, or a refunded entry) and [single-measure-movement-required]. *)

val open_plan : book:Book.t -> Book.plan -> (t, string) result
(** The form a plan opens with to be paid or edited: [plan-already-paid] or
    [plan-cancelled] otherwise. *)

(** What an Actual form does: a new entry, a correction of one, or the payment of a plan. *)
type mode = New | Edit of Book.entry | Pay of string

type form_row = { key : string option; locus : string; amount : string }

val split_sign : string -> bool * string

val form : editing:Book.entry option -> measure:string -> form_row list -> t
(** Leading ASCII signs are direction, not part of the expression. A posting of
    the [editing] entry keeps its key only while its Locus is unchanged. *)

type transaction = { entry : Book.entry; replace : bool; plan : string option }
type content = { day : string; memo : string; draft : t; original_amount : (string * Z.t) option }

type error =
  | Day_format
  | Postings of string
  | Unbalanced
  | Original_measure
  | Admission of { reason : string; id : string }

val code : error -> string

val build_transaction :
  new_id:(unit -> string) -> book:Book.t -> mode:mode -> content -> (transaction, error) result

val build_plan :
  new_id:(unit -> string) ->
  book:Book.t ->
  editing:Book.plan option ->
  day:string ->
  draft:t ->
  (Book.plan * bool, error) result

val refund :
  book:Book.t -> new_id:(unit -> string) -> id:string -> day:string -> (Book.entry, string) result
(** The refund of record [id] on [day]: every row negated, linked by [reversal_of],
    memo ["Refund: <memo>"] (or ["Refund"]). Refuses [unknown-entry], [already-refund]
    (a refund is not refunded) and [already-refunded]. Book admits or refuses it. *)

val exchange :
  new_id:(unit -> string) ->
  day:string ->
  memo:string ->
  from:string * string * Z.t ->
  into:string * string * Z.t ->
  (Book.entry, string) result
(** One exchange: [from] (Locus, Measure, amount) leaves, [into] arrives, keyed
    [exchange-source] and [exchange-destination]; an empty memo is none. Refuses
    [same-measure] and [non-positive-amount]; Book admits or refuses the record. *)
