(** The flow an editor session shares: a form, then a Preview read to the end, then
    Publish; a refusal or Esc comes back to the form with its notice. The session
    keeps its own target, actions, sizes and words. *)

type t = { form : Ui_form.t; preview : bool; scroll : int }

val create : Ui_form.t -> t
val text : t -> string -> string
val with_notice : t -> string -> t

val edit : t -> t
(** Back to the form: focus on its first field, notice cleared. *)

val review :
  dimensions:int * int -> width_of:(string -> int) -> string list -> t -> t * Ui_panel.window
(** The Preview's window over [rows] wrapped to the pane, with the scroll kept inside it. *)

val review_key : Ui_input.input -> bool
(** j/k, the arrows Up/Down, PgUp/PgDn and Home/End: keys that scroll the Preview. *)

val scroll : Ui_panel.window -> Ui_input.input -> t -> t

val submit_date : blocked:bool -> stopped:string -> t -> Ui_input.input -> [ `Cancel | `Flow of t ]
(** A key on the form, whose text field ["date"] is the day. Submitting opens the
    Preview with the day written canonically, or keeps the form with [stopped]
    when writes are stopped, or with a request for a real date. *)

val ready :
  blocked:bool ->
  stopped:string ->
  smallest:int * int ->
  ?tall:int ->
  enlarge:string ->
  unread:string ->
  dimensions:int * int ->
  Ui_panel.window ->
  (unit, string) result
(** Whether Enter may publish, or the notice saying why not: writes stopped, a pane
    narrower or lower than [smallest] (or lower than [tall] when the Preview
    scrolls), or a Preview not read to the end. *)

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
