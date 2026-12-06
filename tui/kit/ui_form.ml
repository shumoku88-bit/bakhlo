(* Pure modal form component for Bakhlo TUI dialogs and workflows. *)

type button = { label : string; is_cancel : bool }

type field_kind =
  | Text of { value : string; placeholder : string }
  | Choice of { options : string list; selected : int }
  | Buttons of { buttons : button list; selected : int }

type field = { id : string; label : string; kind : field_kind }

type t = {
  id : string;
  payload : string;
  title : string;
  summary : string list;
  fields : field list;
  focused : int;
  cursor : int option;  (** In the focused text field; [None] is its end. *)
  notice : string;
}

type event = Updated of t | Submit of t | Cancel

(* The [i]th of [xs], if there is one. *)
let nth xs i = if i < 0 then None else List.nth_opt xs i

(* The position of the field [fid] in [fields]; their count when absent. *)
let index_of fid fields =
  let rec find i = function
    | [] -> i
    | (f : field) :: _ when f.id = fid -> i
    | _ :: rest -> find (i + 1) rest
  in
  find 0 fields

(* One step around a ring of [count] choices. *)
let cycle ~count i delta = (i + delta + count) mod count
let id t = t.id
let payload t = t.payload
let title t = t.title
let notice t = t.notice
let set_notice t notice = { t with notice }
let focused t = t.focused

let set_focused t idx =
  let count = List.length t.fields in
  if count = 0 then { t with focused = 0; cursor = None }
  else { t with focused = max 0 (min (count - 1) idx); cursor = None }

let get_field t fid = List.find_opt (fun (f : field) -> f.id = fid) t.fields

let update_field t fid fn =
  let fields =
    List.map (fun (f : field) -> if f.id = fid then { f with kind = fn f.kind } else f) t.fields
  in
  { t with fields }

let get_text t fid =
  match get_field t fid with Some { kind = Text { value; _ }; _ } -> Some value | _ -> None

let set_text t fid new_val =
  update_field t fid (function Text t -> Text { t with value = new_val } | other -> other)

let get_choice t fid =
  match get_field t fid with
  | Some { kind = Choice { selected; _ }; _ } -> Some selected
  | _ -> None

let get_choice_value t fid =
  match get_field t fid with
  | Some { kind = Choice { options; selected }; _ } -> nth options selected
  | _ -> None

let set_choice t fid sel =
  update_field t fid (function
    | Choice c ->
        Choice { c with selected = Ui_panel.clamp_index ~count:(List.length c.options) sel }
    | other -> other)

let get_button t fid =
  match get_field t fid with
  | Some { kind = Buttons { selected; _ }; _ } -> Some selected
  | _ -> None

let get_selected_button t =
  match List.find_opt (fun f -> match f.kind with Buttons _ -> true | _ -> false) t.fields with
  | Some { kind = Buttons { buttons; selected }; _ } -> nth buttons selected
  | _ -> None

let text_field ~id ~label ?(value = "") ?(placeholder = "") () =
  { id; label; kind = Text { value; placeholder } }

let choice_field ~id ~label ~options ?(selected = 0) () =
  let selected = Ui_panel.clamp_index ~count:(List.length options) selected in
  { id; label; kind = Choice { options; selected } }

let buttons_field ~id ~buttons ?(selected = 0) () =
  let selected = Ui_panel.clamp_index ~count:(List.length buttons) selected in
  { id; label = ""; kind = Buttons { buttons; selected } }

let action_buttons ?(id = "action") ?(confirm = "Confirm") ?(cancel = "Cancel") () =
  buttons_field ~id
    ~buttons:[ { label = confirm; is_cancel = false }; { label = cancel; is_cancel = true } ]
    ()

let create ~id ?(payload = "") ~title ?(summary = []) ?(fields = []) ?(notice = "") () =
  { id; payload; title; summary; fields; focused = 0; cursor = None; notice }

let focused_field t = nth t.fields t.focused

let is_focused_on_text t =
  match focused_field t with Some { kind = Text _; _ } -> true | _ -> false

let is_last_editable_field t index =
  let rec check i = function
    | [] -> true
    | { kind = Text _; _ } :: _ when i > index -> false
    | { kind = Choice _; _ } :: _ when i > index -> false
    | _ :: rest -> check (i + 1) rest
  in
  check 0 t.fields

let primary_button t =
  let rec find = function
    | [] -> None
    | { kind = Buttons { buttons; selected }; _ } :: _ -> (
        match nth buttons selected with Some b -> Some b | None -> nth buttons 0)
    | _ :: rest -> find rest
  in
  find t.fields

let find_field_index t fid = index_of fid t.fields

let handle_input t (input : Ui_input.input) : event =
  let count = List.length t.fields in
  let move_focus delta =
    if count = 0 then Updated t
    else Updated { t with focused = cycle ~count t.focused delta; cursor = None }
  in
  let primary () =
    match primary_button t with Some (b : button) when b.is_cancel -> Cancel | _ -> Submit t
  in
  (* Enter on the last editable field acts as the primary button; elsewhere it advances. *)
  let enter () = if is_last_editable_field t t.focused then primary () else move_focus 1 in
  match input with
  | `Key (`Escape, []) -> Cancel
  | `Key (`ASCII ('q' | 'Q'), []) when not (is_focused_on_text t) -> Cancel
  | `Key (`Enter, [ `Ctrl ]) -> primary ()
  | `Key (`Tab, [ `Shift ]) -> move_focus (-1)
  | `Key (`Tab, []) -> move_focus 1
  | _ -> (
      match focused_field t with
      | None -> ( match input with `Key (`Enter, []) -> Submit t | _ -> Updated t)
      | Some (field : field) -> (
          (* Left and right go round a choice or the buttons. *)
          let step delta =
            match field.kind with
            | Choice { options; selected } when options <> [] ->
                Updated (set_choice t field.id (cycle ~count:(List.length options) selected delta))
            | Buttons { buttons; selected } when buttons <> [] ->
                let selected = cycle ~count:(List.length buttons) selected delta in
                Updated
                  (update_field t field.id (function
                    | Buttons b -> Buttons { b with selected }
                    | other -> other))
            | _ -> Updated t
          in
          match (field.kind, input) with
          | _, `Key (`Arrow `Up, []) -> move_focus (-1)
          | _, `Key (`Arrow `Down, []) -> move_focus 1
          | (Text _ | Choice _), `Key (`Enter, []) -> enter ()
          | Buttons { buttons; selected }, `Key (`Enter, []) -> (
              match nth buttons selected with
              | Some { is_cancel = true; _ } -> Cancel
              | _ -> Submit t)
          | Text { value; _ }, `Key (key, []) -> (
              (* Every input box edits its line alike (Line_edit.edit). *)
              match Line_edit.edit ~value ~cursor:t.cursor key with
              | Some (updated, cursor) ->
                  let notice = if updated = value then t.notice else "" in
                  Updated (set_text { t with notice; cursor } field.id updated)
              | None -> Updated t)
          | (Choice _ | Buttons _), `Key ((`Arrow `Left | `ASCII 'h'), []) -> step (-1)
          | (Choice _ | Buttons _), `Key ((`Arrow `Right | `ASCII 'l'), [])
          | Choice _, `Key (`ASCII ' ', []) ->
              step 1
          | _ -> Updated t))

let render_rows ~width ~height ~width_of t =
  let module O = Ui_render in
  let width = max 0 width and height = max 0 height in
  let plain text = (O.Plain, O.clip_text ~width_of width text) in
  let summary = List.concat_map (O.wrap_text ~width_of width) t.summary in
  let summary = List.map plain (if summary = [] then [] else summary @ [ "" ]) in
  let render_field (f : field) =
    let focused = find_field_index t f.id = t.focused in
    let prompt = if f.label = "" then "" else f.label ^ ": " in
    match f.kind with
    | Text { value; _ } when focused ->
        let prompt = O.clip_text ~width_of (max 0 (width - 1)) prompt in
        let inset = width_of prompt in
        let text, caret =
          O.input_text ~width_of ~width:(width - inset) ~cursor:t.cursor ~caret:"|" value
        in
        (Option.fold ~none:O.Plain ~some:(fun col -> O.Input (inset + col)) caret, prompt ^ text)
    | Text { value; placeholder } ->
        plain (prompt ^ if value = "" && placeholder <> "" then "(" ^ placeholder ^ ")" else value)
    | Choice { options; selected } ->
        let value = Option.value ~default:"" (nth options selected) in
        ( (if focused then O.Active else O.Plain),
          O.clip_text ~width_of width
            (prompt ^ if focused then "< " ^ value ^ " >" else "  " ^ value) )
    | Buttons { buttons; selected } ->
        let text =
          List.mapi
            (fun i (b : button) -> (if i = selected then "> " else "  ") ^ "[" ^ b.label ^ "]")
            buttons
          |> String.concat "    "
        in
        ((if focused then O.Active else O.Plain), O.clip_text ~width_of width text)
  in
  let fields, buttons =
    List.partition (fun f -> match f.kind with Buttons _ -> false | _ -> true) t.fields
  in
  let notice = if t.notice = "" then [ "" ] else O.wrap_text ~width_of width t.notice in
  let notice = List.map (fun text -> (O.Status, text)) notice in
  let rows =
    summary @ List.map render_field fields @ notice
    @ if buttons = [] then [] else plain "" :: List.map render_field buttons
  in
  let focus =
    match focused_field t with
    | None -> 0
    | Some field -> (
        match field.kind with
        | Buttons _ ->
            List.length summary + List.length fields + List.length notice + 1
            + index_of field.id buttons
        | _ -> List.length summary + index_of field.id fields)
  in
  let view =
    Ui_panel.window ~capacity:height ~count:(List.length rows) ~scroll:0 ~selected:(Some focus)
  in
  let shown = List.filteri (fun i _ -> i >= view.start && i - view.start < height) rows in
  List.mapi
    (fun i row ->
      if
        i + view.start <> focus
        && ((i = 0 && view.start > 0) || (i = height - 1 && view.start < view.last))
      then (O.Status, O.clip_text ~width_of width "… more")
      else row)
    shown

let render_panel ?status ~width_of ~width ~height t =
  let frame_height = match status with None -> height | Some _ -> max 0 (height - 1) in
  let panel =
    Ui_panel.frame_rows ~width_of ~width ~height:frame_height ~focused:true ~title:t.title
      (render_rows
         ~width:(max 0 (width - 6))
         ~height:(Ui_panel.capacity ~height:frame_height ~heading:false)
         ~width_of t)
  in
  match status with
  | None -> panel
  | Some notice -> panel @ [ (Ui_render.Status, Ui_render.clip_text ~width_of width notice) ]
