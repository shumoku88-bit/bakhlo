(* The flow an editor session shares: form, Preview read to the end, Publish. *)
module Day = Bakhlo_household.Day
module O = Ui_render
module Form = Ui_form
module Panel = Ui_panel

type t = { form : Form.t; preview : bool; scroll : int }

let create form = { form; preview = false; scroll = 0 }
let text t id = Option.value ~default:"" (Form.get_text t.form id)
let with_notice t notice = { t with form = Form.set_notice t.form notice }
let edit t = { preview = false; scroll = 0; form = Form.set_focused (Form.set_notice t.form "") 0 }

let viewport ~dimensions:(width, height) ~width_of rows t =
  let rows = List.concat_map (O.wrap_text ~width_of (max 1 (width - 6))) rows in
  (rows, Panel.preview_window ~height ~count:(List.length rows) ~scroll:t.scroll ())

let review ~dimensions ~width_of rows t =
  let _, view = viewport ~dimensions ~width_of rows t in
  ({ t with scroll = view.start }, view)

let review_key = function
  | `Key ((`Arrow (`Up | `Down) | `ASCII ('j' | 'k') | `Page _ | `Home | `End), []) -> true
  | _ -> false

let scroll view input t = { t with scroll = Panel.review_scroll view input }

let submit_date ~blocked ~stopped t input =
  match Form.handle_input t.form input with
  | Form.Cancel -> `Cancel
  | Form.Updated form -> `Flow { t with form }
  | Form.Submit form -> (
      let t = { t with form } in
      if blocked then `Flow (with_notice t stopped)
      else
        match Day.normalize (text t "date") with
        | Ok day when Day.is_valid day ->
            `Flow
              {
                preview = true;
                scroll = 0;
                form = Form.set_notice (Form.set_text form "date" day) "";
              }
        | _ -> `Flow (with_notice t "Enter a real Gregorian date."))

let ready ~blocked ~stopped ~smallest:(least_w, least_h) ?(tall = 0) ~enlarge ~unread
    ~dimensions:(width, height) (view : Panel.window) =
  if blocked then Error stopped
  else if
    width < least_w || height < least_h || view.capacity = 0 || (height < tall && view.last > 0)
  then Error enlarge
  else if view.start < view.last then Error unread
  else Ok ()

let screen ~dimensions:((width, height) as dimensions) ~width_of ~title ~action rows t =
  (if not t.preview then Form.render_panel ~width_of ~width ~height t.form
   else
     let rows, view = viewport ~dimensions ~width_of rows t in
     Panel.preview ~width_of ~width ~height ~title ~scroll:view.start ~notice:(Form.notice t.form)
       ~action rows)
  |> List.filteri (fun i _ -> i < max 0 height)
  |> List.map (fun (style, text) -> (style, O.pad ~width_of width text))
