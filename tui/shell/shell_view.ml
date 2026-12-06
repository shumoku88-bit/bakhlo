(* Workspace painting, overlay placement and terminal caret coordinates. *)
open Shell_state
open Shell_dispatch

let blank n = List.init (max 0 n) (fun _ -> (Plain, ""))

(* The rows above a pane's two bottom rows, and those two. *)
let split_nav height rows =
  let body = max 0 (height - 2) in
  (List.take body rows, List.drop body rows)

let footer ?(dimensions = (80, 24)) ?(width_of = String.length) state =
  match modal_screen_view ~dimensions ~width_of state with
  | Some view -> view.footer
  | None -> (
      match state.overlay with
      | Themes _ -> [ "j/k or Up/Down preview theme"; "Enter save  Esc/q cancel" ]
      | Modal_form form when Form.id form = "discard_record" ->
          [
            "Left/Right choose  Enter confirm  Esc keep";
            "Keep draft is the protective default; no book write";
          ]
      | Modal_form _ ->
          [ "Enter submit  Tab next field  Esc cancel"; "Arrow keys / space to choose options" ]
      | No_overlay | Commands _ -> (route_screen_view ~dimensions ~width_of state).footer)

(* Keep the quick modal whole, without covering household feedback. *)
let quick_surface ~dimensions ~width_of state =
  match state.record with
  | Some record when S.in_quick_capture record ->
      let surface = Quick_capture.surface dimensions in
      let canvas = canvas_dimensions (route_layout state) dimensions in
      let feedback = feedback_lines ~dimensions:canvas ~width_of state in
      let bottom = snd canvas - List.length feedback - 2 in
      if
        surface.framed
        && (List.for_all (fun (_, text) -> text = "") feedback || bottom >= surface.height)
      then Some { surface with top = min surface.top (max 0 (bottom - surface.height)) }
      else
        Some
          {
            Quick_capture.framed = false;
            width = fst canvas;
            height = max 0 (snd canvas - List.length feedback);
            top = 0;
            left = 0;
          }
  | _ -> None

let rec screen ?(width_of = String.length) ((_, height) as dimensions) state =
  match state.record with
  | Some record when state.record_visible -> record_screen ~width_of dimensions state record
  | None when state.record_visible -> blank height
  | _ -> route_screen ~width_of dimensions state

(* A framed quick modal is drawn as an overlay over the route; an unframed one,
   or a Record pane as large as the body, takes the screen with the feedback
   between its body and its two nav rows. *)
and record_screen ~width_of ((width, height) as dimensions) state record =
  let feedback = feedback_lines ~dimensions ~width_of state in
  match quick_surface ~dimensions ~width_of state with
  | Some surface when surface.framed ->
      screen ~width_of dimensions { state with record_visible = false }
  | Some surface ->
      let rows =
        S.screen ~book:state.session.book ~dimensions:(surface.width, surface.height) ~surface
          ~width_of record
      in
      let canvas = canvas_dimensions (route_layout state) dimensions in
      let body, nav = split_nav surface.height rows in
      body @ feedback_lines ~dimensions:canvas ~width_of state @ nav @ blank (height - snd canvas)
  | None ->
      let pane = record_dimensions ~dimensions ~width_of state in
      let rows = S.screen ~book:state.session.book ~dimensions:pane ~width_of record in
      let body, nav = split_nav (snd pane) rows in
      if pane = (width, max 0 (height - List.length feedback)) then body @ feedback @ nav
      else
        let parent = screen ~width_of dimensions { state with record_visible = false } in
        List.take (max 0 (height - 2)) parent
        @ List.map (fun (style, text) -> line ~width_of width style text) nav

and route_screen ~width_of dimensions state =
  let layout = route_layout state in
  let width, height = canvas_dimensions layout dimensions in
  let feedback = feedback_lines ~dimensions:(width, height) ~width_of state in
  let body_height = max 0 (height - List.length feedback - 2) in
  let view = route_screen_view ~dimensions ~width_of state in
  let draft = if has_record_draft state then "   Draft retained" else "" in
  let headers =
    if state.workspace.route = W.Home || layout = Screen.Workspace then []
    else
      line ~width_of width Heading (tr "Bakhlo" ^ "  /  " ^ view.Screen.title)
      ::
      (match view.subtitle with
      | Screen.Default -> [ line ~width_of width Chrome (state.workspace.focus_day ^ draft) ]
      | Screen.Text text -> [ line ~width_of width Chrome (text ^ draft) ]
      | Screen.Styled (style, text) -> [ line ~width_of width style text ]
      | Screen.Hidden -> [])
  in
  let body = List.take body_height (headers @ Lazy.force view.rows) in
  let rows =
    body
    @ blank (body_height - List.length body)
    @ feedback
    @ List.map (line ~width_of width Chrome) (footer ~dimensions ~width_of state)
  in
  match layout with Screen.Standard -> rows | Screen.Workspace -> rows @ blank 1

let commands_overlay_rows ~width_of ~width ~height (menu : M.t) =
  let body_height = if height >= 5 && width >= 8 then height - 2 else height in
  let path, description, back_label =
    match menu.page with
    | M.Root -> (" Home / Commands", " Choose a command group.", "Esc close")
    | M.Transactions -> (" Commands / Transactions", " Recording and exchange.", "Esc back")
    | M.Planning -> (" Commands / Plans and attention", " Scheduled household work.", "Esc back")
    | M.Analysis -> (" Commands / Reports and analysis", " Read household answers.", "Esc back")
    | M.Setup -> (" Commands / Household setup", " Explicit household evidence.", "Esc back")
  in
  let header =
    if body_height >= 9 then [ (Status, path); (Chrome, description); (Plain, "") ]
    else if body_height >= 3 then [ (Status, path) ]
    else []
  in
  let footer =
    if body_height >= 9 then
      [
        (Plain, ""); (Chrome, " ↑/↓ select  → group  ← back"); (Chrome, " Enter open  " ^ back_label);
      ]
    else if body_height >= 2 then [ (Chrome, " ↑↓/jk Enter  " ^ back_label) ]
    else []
  in
  (* The page of items keeps the selected one near its middle. *)
  let page_cap = max 1 (body_height - List.length header - List.length footer) in
  let items = List.map snd (M.items menu.page) in
  let start = min (max 0 (List.length items - page_cap)) (max 0 (menu.selected - (page_cap / 2))) in
  let item_lines =
    List.take page_cap (List.drop start items)
    |> List.mapi (fun i text ->
        if start + i = menu.selected then (Active, "  > " ^ text) else (Plain, "    " ^ text))
  in
  let content =
    header @ item_lines @ blank (page_cap - List.length item_lines) @ footer
    |> List.take (max 0 body_height)
    |> List.map (fun (style, text) -> O.panel_line ~width ~width_of style text)
  in
  let style = if width >= 54 && height >= 14 then Focused_frame else Frame in
  (O.panel_border ~width ~style ~width_of "Commands" :: content)
  @ [ O.panel_bottom ~width ~style ~width_of () ]

type overlay_frame = Ui_overlay.frame = {
  origin_x : int;
  origin_y : int;
  pane_width : int;
  pane_height : int;
  rows : (Ui_render.style * string) list;
  cursor : (int * int) option;
}

let resolve_overlay ~dimensions:((width, height) as dimensions) ~width_of state :
    overlay_frame option =
  let body_w, body_h = body_dimensions ~dimensions ~width_of state in
  if state.record_visible then
    Option.bind state.record (fun record ->
        match quick_surface ~dimensions ~width_of state with
        | Some surface when surface.framed ->
            let rows =
              S.screen ~book:state.session.book ~dimensions:(surface.width, surface.height) ~surface
                ~width_of record
            in
            let cursor =
              O.cursor_in_rows ~width_of ~width:surface.width rows
              |> Option.map (fun (col, row) -> (surface.left + col, surface.top + row))
            in
            Some
              {
                origin_x = surface.left;
                origin_y = surface.top;
                pane_width = surface.width;
                pane_height = List.length rows;
                rows;
                cursor;
              }
        | Some _ -> None
        | None ->
            (* A Record pane smaller than the body floats in its middle, below
               the two header rows when there is room. *)
            let ((pane_w, pane_h) as pane) = record_dimensions ~dimensions ~width_of state in
            if pane = (body_w, body_h + 2) then None
            else
              let rows =
                S.screen ~book:state.session.book ~dimensions:pane ~width_of record
                |> List.take (max 0 (pane_h - 2))
                |> List.map (fun (style, text) -> (style, O.pad ~width_of pane_w text))
              in
              let origin_x = max 0 ((width - pane_w) / 2) in
              let origin_y =
                if body_h - pane_h >= 2 then 2 + max 0 ((body_h - 2 - pane_h) / 2)
                else max 0 ((body_h - pane_h) / 2)
              in
              let cursor =
                Option.bind (O.cursor_in_rows ~width_of ~width:pane_w rows) (fun (caret, row) ->
                    let col = origin_x + caret and row = origin_y + row in
                    if col < width && row < height then Some (col, row) else None)
              in
              Some
                {
                  origin_x;
                  origin_y;
                  pane_width = pane_w;
                  pane_height = List.length rows;
                  rows;
                  cursor;
                })
  else
    match modal_screen_view ~dimensions ~width_of state with
    | Some view -> view.Screen.overlay
    | None when body_w < 8 || body_h < 3 -> None
    | None -> (
        match state.overlay with
        | Commands menu ->
            let can_float = body_w >= 60 && body_h >= 14 in
            let pane_w = min 54 (max 8 (body_w - 4)) in
            let available_h = if can_float then max 5 (body_h - 4) else body_h in
            let pane_h = min (List.length (M.items menu.page) + 8) available_h in
            let rows = commands_overlay_rows ~width_of ~width:pane_w ~height:pane_h menu in
            Some
              {
                origin_x = max 0 ((width - pane_w) / 2);
                origin_y = max 0 ((body_h - pane_h) / 2);
                pane_width = pane_w;
                pane_height = List.length rows;
                rows;
                cursor = None;
              }
        | Themes { selected; _ } ->
            let pane_w = min 54 (max 8 (body_w - 4)) in
            let items = List.map P.theme_label P.all_themes in
            let pane_h = min body_h (max 5 (List.length items + 2)) in
            Panel.frame ~width_of ~width:pane_w ~height:pane_h ~focused:true ~title:(tr "Theme")
              ~scroll:0 ~selected:(Some selected) items
            |> Ui_overlay.centered ~width_of ~screen:dimensions ~body:(body_w, body_h)
                 ~pane_width:pane_w ~caret:`None
        | Modal_form form ->
            Ui_overlay.form ~width_of ~screen:dimensions ~body:(body_w, body_h) form
        | No_overlay -> None)

let overlay_screen ~dimensions ~width_of state =
  Option.map (fun frame -> frame.rows) (resolve_overlay ~dimensions ~width_of state)

let overlay_position ~dimensions ~width_of state ~pane_width ~pane_height =
  match resolve_overlay ~dimensions ~width_of state with
  | Some frame -> (frame.origin_x, frame.origin_y)
  | None ->
      let width, height = body_dimensions ~dimensions ~width_of state in
      let top =
        if state.record_visible && height - pane_height >= 2 then
          2 + max 0 ((height - 2 - pane_height) / 2)
        else max 0 ((height - pane_height) / 2)
      in
      (max 0 ((width - pane_width) / 2), top)

let cursor_position ~width_of ((width, height) as dimensions) state : (int * int) option =
  match resolve_overlay ~dimensions ~width_of state with
  | Some frame -> frame.cursor
  | None ->
      if state.record_visible then
        Option.bind state.record (fun record ->
            match quick_surface ~dimensions ~width_of state with
            | Some surface ->
                (* Compact: the modal fills the area, so its cell is absolute. *)
                S.screen ~book:state.session.book ~dimensions:(surface.width, surface.height)
                  ~surface ~width_of record
                |> O.cursor_in_rows ~width_of ~width:surface.width
            | None ->
                let pane = record_dimensions ~dimensions ~width_of state in
                S.screen ~book:state.session.book ~dimensions:pane ~width_of record
                |> List.take (max 0 height)
                |> O.cursor_in_rows ~width_of ~width:(min width (fst pane)))
      else (route_screen_view ~dimensions ~width_of state).cursor
