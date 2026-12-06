(* Observe Quantities: exact observed quantities added row by row and
   published together as one reconciliation group. The draft keeps the bytes
   it started from; a changed or uncertain generation stops writes. *)
module B = Bakhlo_household.Book
module Form = Ui_form

let tr = Ui_text.tr

type draft = {
  rows : (string * string * Z.t) list;
  base : string;
  pending : string * string * string; (* locus, measure, amount being typed *)
  uncertain : bool;
}

type editor = Quantity of Form.t | Preview of Form.t
type t = { editor : editor option; draft : draft option }

let config_files = []
let closed = { editor = None; draft = None }
let create () = closed
let modal t = Option.is_some t.editor
let form t = match t.editor with None -> None | Some (Quantity f | Preview f) -> Some f

let with_form form t =
  match t.editor with
  | None -> t
  | Some (Quantity _) -> { t with editor = Some (Quantity form) }
  | Some (Preview _) -> { t with editor = Some (Preview form) }

let config_token s = s <> "" && String.for_all (fun c -> Char.code c > 32 && Char.code c <> 127) s

(* "  1. wallet  50,000 jpy" *)
let row_lines (env : Screen.env) rows =
  List.mapi
    (fun i (locus, measure, q) ->
      Printf.sprintf "  %d. %s  %s %s" (i + 1) locus (B.format env.book measure q) measure)
    rows

let quantity_form ?(locus = "") ?measure ?current_amount ?(rows = []) (env : Screen.env) =
  let measure =
    match (measure, B.measures env.book) with
    | Some m, _ | None, (m, _) :: _ -> m
    | None, [] -> "jpy"
  in
  let example_locus =
    match (locus, B.approved_loci env.book) with
    | "", Some (first :: _) -> first
    | "", _ -> "wallet"
    | locus, _ -> locus
  in
  Form.create ~id:"observe_quantity" ~title:"Observe Quantities"
    ~summary:
      ([
         "Record newly verified balance for an account (Locus).";
         "Existing observations for other loci remain preserved.";
       ]
      @ (if rows = [] then [ "  (no observations added yet)" ] else row_lines env rows)
      @ [ "Enter on amount adds a row; Preview reviews all rows without writing." ])
    ~fields:
      [
        Form.text_field ~id:"locus" ~label:"Locus" ~value:locus
          ~placeholder:("e.g. " ^ example_locus) ();
        Form.text_field ~id:"measure" ~label:"Measure" ~value:measure ();
        Form.text_field ~id:"amount" ~label:"Observed amount"
          ~placeholder:("e.g. " ^ Option.value current_amount ~default:"50000")
          ();
        Form.buttons_field ~id:"action"
          ~buttons:
            [
              { Form.label = "Add"; is_cancel = false };
              { Form.label = "Preview"; is_cancel = false };
              { Form.label = "Cancel"; is_cancel = true };
            ]
          ();
      ]
    ()

let preview_form (env : Screen.env) rows =
  Form.create ~id:"observe_preview" ~title:"Observe / Preview"
    ~summary:
      ([
         "New reconciliation group:";
         "All rows describe quantities observed together at this boundary.";
         "Unmentioned prior observations are preserved; re-observed move here.";
         "The shared publisher derives the Event root cut.";
       ]
      @ (if rows = [] then [ "  (none)" ] else row_lines env rows)
      @ [ "Tab select  Enter confirm  e edit  Esc cancel" ])
    ~fields:
      [
        (* [Edit] is selected first: Enter on an unreviewed Preview must not
           publish. [Publish] needs an explicit selection. *)
        Form.buttons_field ~id:"action" ~selected:1
          ~buttons:
            [
              { Form.label = "Publish"; is_cancel = false };
              { Form.label = "Edit"; is_cancel = true };
              { Form.label = "Cancel"; is_cancel = true };
            ]
          ();
      ]
    ()

(* Entry points: Home/Calendar [o] and Commands open an empty draft; Balances
   opens one for its selected coordinate with the amount field focused. *)
let open_editor ?locus ?measure ?amount (env : Screen.env) _t =
  let form = quantity_form ?locus ?measure ?current_amount:amount env in
  let form =
    if Option.is_some locus then Form.set_focused form (Form.find_field_index form "amount")
    else form
  in
  {
    editor = Some (Quantity form);
    draft =
      Some { rows = []; base = env.revision; pending = ("", env.measure, ""); uncertain = false };
  }

(* Back from Preview to the rows, with the half-typed row as it was. *)
let edit (env : Screen.env) t =
  match t.draft with
  | None -> { t with editor = None }
  | Some draft ->
      let locus, measure, amount = draft.pending in
      let form = quantity_form ~locus ~measure ~rows:draft.rows env in
      { t with editor = Some (Quantity (Form.set_text form "amount" amount)) }

let submit_quantity (env : Screen.env) t submitted =
  let refused why =
    ({ t with editor = Some (Quantity (Form.set_notice submitted why)) }, Screen.Stay)
  in
  let text id = Option.value ~default:"" (Form.get_text submitted id) in
  let preview =
    Form.focused submitted = Form.find_field_index submitted "action"
    && Form.get_button submitted "action" = Some 1
  in
  match t.draft with
  | None -> refused "Observation session expired. Cancel and reopen."
  | Some draft when preview ->
      if draft.rows = [] then refused "Add at least one observed quantity before Preview."
      else
        ( {
            editor = Some (Preview (preview_form env draft.rows));
            draft = Some { draft with pending = (text "locus", text "measure", text "amount") };
          },
          Screen.Stay )
  | Some draft -> (
      let locus = String.trim (text "locus") in
      let measure = String.lowercase_ascii (String.trim (text "measure")) in
      if not (config_token locus && config_token measure) then
        refused "Enter single-line Locus and Measure tokens."
      else
        match B.parse_signed_amount env.book ~measure (String.trim (text "amount")) with
        | Error why ->
            refused
              (Amount_refusal.say ~book:env.book ~measure ~field:"Observed amount" ~signed:true why)
        | Ok quantity ->
            let rows = draft.rows @ [ (locus, measure, quantity) ] in
            ( {
                editor = Some (Quantity (quantity_form ~measure ~rows env));
                draft = Some { draft with rows; pending = ("", measure, "") };
              },
              Screen.Stay ))

let submit_preview (env : Screen.env) (geometry : Screen.geometry) t submitted =
  let refused why = { t with editor = Some (Preview (Form.set_notice submitted why)) } in
  match t.draft with
  | None -> (refused "Observation session expired. Cancel and reopen.", Screen.Stay)
  | Some draft ->
      if env.blocked || draft.uncertain || draft.base <> env.revision then
        ( refused "Observation stopped. Cancel and reload to inspect; do not retry this image.",
          Screen.Stop_writes None )
      else if not (Ui_overlay.form_fits ~width_of:geometry.width_of ~body:geometry.body submitted)
      then
        (refused "Enlarge the terminal to review every observation before publishing.", Screen.Stay)
      else
        ( { t with editor = Some (Preview submitted) },
          Screen.Publish (Observe_quantities { rows = draft.rows; base = draft.base }) )

(* Tab walks six stops, the three fields and then each button, and wraps. *)
let tab form ~back =
  let action = Form.find_field_index form "action" in
  let stop =
    if Form.focused form = action then
      action + Option.value ~default:0 (Form.get_button form "action")
    else Form.focused form
  in
  let next = (stop + if back then 5 else 1) mod 6 in
  Form.update_field
    (Form.set_focused form (min action next))
    "action"
    (function
      | Form.Buttons buttons -> Form.Buttons { buttons with selected = max 0 (next - action) }
      | field -> field)

let handle (env : Screen.env) (geometry : Screen.geometry) t input =
  match t.editor with
  | None -> (t, Screen.Ignored)
  | Some editor -> (
      let form = match editor with Quantity form | Preview form -> form in
      let result =
        match (editor, input) with
        | Preview _, `Key (`ASCII ('e' | 'E'), []) -> Form.Cancel
        | Preview _, `Key (`Tab, []) -> Form.handle_input form (`Key (`Arrow `Right, []))
        | Preview _, `Key (`Tab, [ `Shift ]) -> Form.handle_input form (`Key (`Arrow `Left, []))
        | Quantity _, `Key (`Tab, []) -> Form.Updated (tab form ~back:false)
        | Quantity _, `Key (`Tab, [ `Shift ]) -> Form.Updated (tab form ~back:true)
        | _ -> Form.handle_input form input
      in
      (* In Preview, e and Enter on [Edit] go back to the rows; any other cancel closes. *)
      let edit_requested =
        input = `Key (`ASCII 'e', [])
        || input = `Key (`ASCII 'E', [])
        || (input = `Key (`Enter, []) && Form.get_button form "action" = Some 1)
      in
      match (result, editor) with
      | Form.Cancel, Preview _ when edit_requested -> (edit env t, Screen.Stay)
      | Form.Cancel, _ -> (closed, Screen.Stay)
      | Form.Updated form, _ -> (with_form form t, Screen.Stay)
      | Form.Submit submitted, Quantity _ -> submit_quantity env t submitted
      | Form.Submit submitted, Preview _ -> submit_preview env geometry t submitted)

let published _env _geometry outcome t =
  let notice t why = with_form (Form.set_notice (Option.get (form t)) why) t in
  match (outcome, t.editor, t.draft) with
  | _, None, _ -> (t, Screen.Stay)
  | Screen.Published, Some _, draft ->
      let count = match draft with Some d -> List.length d.rows | None -> 0 in
      (closed, Screen.Message (Printf.sprintf "Observed %d coordinates together." count))
  | Screen.Publish_refused why, Some _, _ -> (notice t why, Screen.Stay)
  | Screen.Publish_conflict, Some _, _ ->
      (notice t "File changed on disk. Draft retained; cancel and reload to inspect.", Screen.Stay)
  | Screen.Publish_stopped, Some _, draft ->
      let uncertain = Option.map (fun d -> { d with uncertain = true }) draft in
      ( notice { t with draft = uncertain }
          "Observation save uncertain. Do not retry; reload to inspect.",
        Screen.Stay )

let reloaded (env : Screen.env) t =
  match (t.editor, t.draft) with
  | Some _, Some draft when draft.uncertain || draft.base <> env.revision ->
      ( t,
        Screen.Stop_writes
          (Some
             "Observation generation changed or save is uncertain. Cancel and inspect; do not \
              retry.") )
  | _ -> (t, Screen.Stay)

let view _env (geometry : Screen.geometry) t =
  let overlay =
    Option.bind (form t)
      (Ui_overlay.form ~width_of:geometry.width_of ~screen:geometry.screen ~body:geometry.body)
  in
  {
    Screen.title = tr "Observe";
    subtitle = Default;
    rows = lazy [];
    footer =
      (match t.editor with
      | Some (Preview _) ->
          [
            "Enter = Edit (default)  Tab/Left/Right select  Esc cancel";
            "Publish needs an explicit selection; full image must fit; no partial save";
          ]
      | Some (Quantity _) | None ->
          [
            "Enter next/Add  Tab fields  Left/Right action";
            "Add observed rows together, then Preview; Esc cancels";
          ]);
    overlay;
    cursor = Option.bind overlay (fun frame -> frame.Ui_overlay.cursor);
  }
