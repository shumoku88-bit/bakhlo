(** The flow an editor session shares: a form, then a Preview read to the end, then
    Publish; a refusal or Esc comes back to the form with its notice. The session
    keeps its own target, actions, sizes and words, and asks the questions below in
    its own order. *)

type t = { form : Ui_form.t; preview : bool; scroll : int }

val create : Ui_form.t -> t
val text : t -> string -> string
val with_text : t -> string -> string -> t
val with_notice : t -> string -> t

val edit : t -> t
(** Back to the form: focus on its first field, notice cleared. *)

val open_preview : t -> t
(** The Preview from its top, notice cleared. *)

val pane : least:int * int -> most:int * int -> int * int -> int * int
(** A pane at most [most], inside a margin, once the body is at least [least];
    otherwise the whole body. *)

val date : string -> string option
(** A real Gregorian date, written canonically. *)

val review :
  dimensions:int * int -> width_of:(string -> int) -> string list -> t -> t * Ui_panel.window
(** The Preview's window over [rows] wrapped to the pane, with the scroll kept inside it. *)

val review_key : Ui_input.input -> bool
(** j/k, the arrows Up/Down, PgUp/PgDn and Home/End: keys that scroll the Preview. *)

val scroll : Ui_panel.window -> Ui_input.input -> t -> t

val too_small : least:int * int -> ?tall:int -> int * int -> Ui_panel.window -> bool
(** The pane is narrower or lower than [least], shows no Preview row, or is lower
    than [tall] while the Preview scrolls. *)

val unread : Ui_panel.window -> bool
(** The Preview has not been read to its end. *)

val screen :
  dimensions:int * int ->
  width_of:(string -> int) ->
  title:string ->
  action:string ->
  string list ->
  t ->
  (Ui_render.style * string) list
(** The form, or the Preview of [rows] under [title] with the [action] row; padded to
    the pane. *)
