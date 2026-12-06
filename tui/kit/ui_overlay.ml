type frame = {
  origin_x : int;
  origin_y : int;
  pane_width : int;
  pane_height : int;
  rows : (Ui_render.style * string) list;
  cursor : (int * int) option;
}

let modal_width ~body:(body_w, _) = min 64 (max 8 (body_w - 4))

let centered ~width_of ~screen:(width, height) ~body:(body_w, body_h) ~pane_width ~caret rows =
  if body_w < 8 || body_h < 3 then None
  else
    let pane_height = List.length rows in
    let origin_x = max 0 ((width - pane_width) / 2) in
    let origin_y = max 0 ((body_h - pane_height) / 2) in
    let cursor =
      match caret with
      | `None -> None
      | `Free | `Bounded -> (
          match Ui_render.cursor_in_rows ~width_of ~width:pane_width rows with
          | Some (col, row) ->
              let c = origin_x + col and r = origin_y + row in
              if caret = `Bounded && not (c < width && r < height) then None else Some (c, r)
          | None -> None)
    in
    Some { origin_x; origin_y; pane_width; pane_height; rows; cursor }

(* The form's rows in a focused frame no taller than the body, centered like any pane. *)
let form ~width_of ~screen ~body:((_, body_h) as body) ?pane_width form =
  let pane_width = Option.value pane_width ~default:(modal_width ~body) in
  let form_rows =
    Ui_form.render_rows
      ~width:(max 0 (pane_width - 6))
      ~height:(Ui_panel.capacity ~height:body_h ~heading:false)
      ~width_of form
  in
  let height = min body_h (max 5 (List.length form_rows + 2)) in
  Ui_panel.frame_rows ~width_of ~width:pane_width ~height ~focused:true ~title:(Ui_form.title form)
    form_rows
  |> centered ~width_of ~screen ~body ~pane_width ~caret:`Free

let form_fits ~width_of ~body:((_, body_h) as body) form =
  let pane_w = modal_width ~body in
  let rows = Ui_form.render_rows ~width:(max 0 (pane_w - 6)) ~height:max_int ~width_of form in
  pane_w >= 48 && List.length rows <= Ui_panel.capacity ~height:body_h ~heading:false
