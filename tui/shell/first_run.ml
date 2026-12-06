(* First run: when the book cannot be opened, make a new empty one elsewhere
   after a review; the unreadable file is never touched. *)
module O = Ui_render
module Form = Ui_form
module F = Book_file

type details = { destination : string; measure : string; scale : int }
type phase = Editing of Form.t | Reviewing of Form.t * Form.t * details
type state = { phase : phase }
type action = Continue of state | Cancel | Create of details

let editing_form ~destination ~read_error =
  Form.create ~id:"first_run" ~title:"Start a new household"
    ~summary:
      [
        "The selected book could not be opened.";
        "Choose a new file and configure the first Measure.";
        "The source file will not be changed.";
        "";
        "Read failure: " ^ read_error;
      ]
    ~fields:
      [
        Form.text_field ~id:"destination" ~label:"New book file" ~value:destination ();
        Form.text_field ~id:"measure" ~label:"First Measure" ();
        Form.text_field ~id:"scale" ~label:"Decimal scale (0–9)" ();
        Form.action_buttons ~confirm:"Review" ~cancel:"Cancel" ();
      ]
    ()

(* A missing book is offered as the new file; one that exists but cannot be read
   is never offered, so it cannot be replaced by mistake. *)
let initial ~source_path ~read_error =
  let destination =
    match F.exists source_path with
    | false -> source_path
    | true | (exception Unix.Unix_error _) -> ""
  in
  { phase = Editing (editing_form ~destination ~read_error) }

(* Invalid UTF-8, or a control that reorders or hides what the path shows. *)
let hides_text path =
  Uutf.String.fold_utf_8
    (fun hidden _ -> function
      | `Uchar c ->
          let n = Uchar.to_int c in
          hidden || n = 0x61c || n = 0x200e || n = 0x200f
          || (n >= 0x202a && n <= 0x202e)
          || (n >= 0x2066 && n <= 0x2069)
      | `Malformed _ -> true)
    false path

(* The new file goes in a directory that exists, under a name nothing has. *)
let unused destination =
  match (Unix.stat (Filename.dirname destination)).Unix.st_kind with
  | exception Unix.Unix_error _ -> Error "The destination parent is unavailable."
  | Unix.S_DIR -> (
      match F.exists destination with
      | false -> Ok ()
      | true -> Error "That file already exists; choose an unused destination."
      | exception Unix.Unix_error _ -> Error "The destination parent is unavailable.")
  | _ -> Error "The destination parent must be an existing directory."

let validate form =
  let text id = Option.value ~default:"" (Form.get_text form id) in
  let destination = text "destination" in
  let measure = String.trim (text "measure") in
  let scale =
    match String.trim (text "scale") with
    | "" -> None
    | digits when String.for_all (fun c -> c >= '0' && c <= '9') digits ->
        Option.bind (int_of_string_opt digits) (fun n -> if n <= 9 then Some n else None)
    | _ -> None
  in
  if String.trim destination = "" then Error "Enter a new book file path."
  else if
    String.length destination > 240
    || String.exists (fun c -> Char.code c < 32 || Char.code c = 127) destination
  then Error "Book file path must be one printable line of at most 240 bytes."
  else if hides_text destination then
    Error "Book file path contains invalid UTF-8 or bidirectional controls."
  else if measure = "" then Error "Enter a valid Measure token."
  else
    match scale with
    | None -> Error "Enter a decimal scale from 0 to 9."
    | Some scale -> Result.map (fun () -> { destination; measure; scale }) (unused destination)

let review_form details =
  Form.create ~id:"first_run_review" ~title:"Review new household"
    ~summary:
      [
        "New book file: " ^ details.destination;
        Printf.sprintf "First Measure: %s (scale %d)" details.measure details.scale;
        "No Loci, Actuals, Scheduled plans, balances or observations will be created.";
        "No history or opening evidence will be invented.";
      ]
    ~fields:[ Form.action_buttons ~confirm:"Create empty book" ~cancel:"Edit" () ]
    ()

let handle state input =
  match state.phase with
  | Editing form -> (
      match Form.handle_input form input with
      | Form.Cancel -> Cancel
      | Form.Updated form -> Continue { phase = Editing form }
      | Form.Submit form -> (
          match Form.get_selected_button form with
          | Some button when button.Form.is_cancel -> Cancel
          | _ -> (
              match validate form with
              | Error why -> Continue { phase = Editing (Form.set_notice form why) }
              | Ok details -> Continue { phase = Reviewing (review_form details, form, details) })))
  | Reviewing (form, editing, details) -> (
      match Form.handle_input form input with
      | Form.Cancel -> Continue { phase = Editing editing }
      | Form.Updated form -> Continue { phase = Reviewing (form, editing, details) }
      | Form.Submit form -> (
          match Form.get_selected_button form with
          | Some button when button.Form.is_cancel -> Continue { phase = Editing editing }
          | _ -> Create details))

let ready_to_create ~dimensions:(width, height) ~width_of state =
  match state.phase with
  | Editing _ -> false
  | Reviewing (form, _, _) ->
      if width < 48 || height < 12 then false
      else
        let body = Form.render_rows ~width:(width - 4) ~height:1000 ~width_of form in
        List.length body + 4 <= height

let refuse_confirmation state =
  match state.phase with
  | Editing _ -> state
  | Reviewing (form, editing, details) ->
      {
        phase =
          Reviewing
            ( Form.set_notice form
                "Enlarge the terminal to review the complete destination and confirm.",
              editing,
              details );
      }

let screen ~dimensions:(width, height) ~width_of state =
  if width < 48 || height < 12 then
    ( [
        O.panel_border ~width:(max 0 width) ~width_of "First run";
        O.panel_line ~width:(max 0 width) ~width_of O.Status "Resize or Esc.";
        O.panel_bottom ~width:(max 0 width) ~width_of ();
      ]
      |> List.take (max 0 height),
      None )
  else
    let form = match state.phase with Editing form | Reviewing (form, _, _) -> form in
    let inner_width = width - 4 and inner_height = height - 4 in
    let body = Form.render_rows ~width:inner_width ~height:inner_height ~width_of form in
    let rows =
      [ O.panel_border ~width ~width_of "First run" ]
      @ List.map
          (fun (style, text) ->
            let style =
              match style with O.Input column -> O.Input (column + 2) | other -> other
            in
            O.panel_line ~width ~width_of style text)
          body
      @ [ O.panel_bottom ~width ~width_of () ]
    in
    let cursor =
      match O.cursor_in_rows ~width_of ~width rows with
      | Some (x, y) when x < width && y < height -> Some (x, y)
      | _ -> None
    in
    (List.take height rows, cursor)
