(* One report frame shared by the report screens: a full-width body, one clamped
   scroll model with a position row, and a [?] help overlay. Formulas, key lists
   and principles never take a permanent pane. The frame is an immutable value:
   the handler and the renderer compute the same row count from the screen's pure
   row builder, so rendering never mutates state. *)

type t = { scroll : int }

let create = { scroll = 0 }

(* Content rows inside one framed panel: two borders and the position row. The
   handler and the body both use this one function. *)
let capacity (geometry : Screen.geometry) = max 0 (snd geometry.content - 2)
let last ~count ~capacity = max 0 (count - capacity)

type move = Line of int | Page of int | Top | Bottom

(* The one scroll model: j/k and arrows by line, page keys by page, Home/End and
   g/G by content. *)
let scroll_move = function
  | `Key ((`ASCII 'j' | `Arrow `Down), []) -> Some (Line 1)
  | `Key ((`ASCII 'k' | `Arrow `Up), []) -> Some (Line (-1))
  | `Key (`Page `Down, []) | `Key (`ASCII 'd', [ `Ctrl ]) -> Some (Page 1)
  | `Key (`Page `Up, []) | `Key (`ASCII 'u', [ `Ctrl ]) -> Some (Page (-1))
  | `Key ((`Home | `ASCII 'g'), []) -> Some Top
  | `Key ((`End | `ASCII 'G'), []) -> Some Bottom
  | _ -> None

(* The step for one move; a position left past the end by a resize moves from the end. *)
let scrolled ~count ~capacity position move =
  let last = last ~count ~capacity in
  match move with
  | Line delta -> Ui_panel.move ~last ~position delta
  | Page pages -> Ui_panel.move ~last ~position (pages * max 1 capacity)
  | Top -> 0
  | Bottom -> last

(* Consumes only the shared scroll keys. *)
let handle ~count ~capacity t input =
  Option.map (fun move -> { scroll = scrolled ~count ~capacity t.scroll move }) (scroll_move input)

(* "3–12 / 40": the rows shown of all of them. *)
let position ~count ~capacity t =
  let capacity = max 0 capacity in
  if count = 0 then "0 / 0"
  else
    let start = min t.scroll (last ~count ~capacity) in
    Printf.sprintf "%d–%d / %d" (start + 1) (min count (start + capacity)) count

(* Text wrapped to a width, every line in its style. *)
let wrapped ~width_of width (style, text) =
  List.map (fun line -> (style, line)) (Ui_render.wrap_text ~width_of (max 1 width) text)

(* A labelled line the reader types into; focused, it carries the caret:
   "Start (inclusive): 2026-12-0|". *)
let input_row ~width_of ~width ~focused label value =
  let room = max 0 (width - width_of label) in
  if not focused then (Ui_render.Plain, label ^ Ui_render.clip_text ~width_of room value)
  else
    let text, caret = Ui_render.input_text ~width_of ~width:room ~cursor:None ~caret:"|" value in
    match caret with
    | Some column -> (Ui_render.Input (width_of label + column), label ^ text)
    | None -> (Ui_render.Active, label ^ text)

(* A frame's rows start one cell in from its border. *)
let inset rows = List.map (fun (style, text) -> (style, " " ^ text)) rows

let footer =
  [
    "j/k line  PgUp/PgDn page  Home/End ends  g/G top/bottom  ? help";
    "1-5 period  [ / ] shift  p print  q/Esc Home";
  ]

let help_footer = [ "? / Esc close help"; "" ]

let help_form ~title lines =
  Ui_form.create ~id:"report_help" ~title:(Ui_text.tr title) ~summary:lines
    ~fields:
      [
        Ui_form.buttons_field ~id:"action"
          ~buttons:[ { Ui_form.label = "Close"; is_cancel = true } ]
          ();
      ]
    ()

let frame ?bottom_label ~(geometry : Screen.geometry) ~title rows =
  let width, height = geometry.content in
  Ui_panel.frame_rows ~inset:0 ?bottom_label ~width_of:geometry.width_of ~width ~height
    ~focused:true ~title (inset rows)

(* Body rows for the current scroll, with the shared position row. *)
let body ~geometry ~count ~title t rows =
  let capacity = capacity geometry in
  frame ~bottom_label:(position ~count ~capacity t) ~geometry ~title
    (Ui_panel.shown ~start:t.scroll ~capacity rows)

(* A single full-width framed block that is not scrollable (refusals). *)
let block ~geometry ~title rows = frame ~geometry ~title (List.take (capacity geometry) rows)

(* A report's body plan, shared by the renderer and the handler's row count:
   scrollable rows, or a fixed block (refusals). *)
type content =
  | Body of string * (Ui_render.style * string) list
  | Block of string * (Ui_render.style * string) list

let count = function Body (_, rows) -> List.length rows | Block _ -> 0

let rows ~geometry t = function
  | Block (title, rows) -> block ~geometry ~title rows
  | Body (title, rows) -> body ~geometry ~count:(List.length rows) ~title t rows
