(* Exchange: one direct exchange between two Measures as a single entry with a
   negative source and a positive destination Effect. No rate is inferred.
   The reviewed entry is published against the bytes it was reviewed from. *)
module B = Bakhlo_household.Book
module Day = Bakhlo_household.Day
module Form = Ui_form

let tr = Ui_text.tr

type review = {
  form : Form.t;
  editing : Form.t;
  transaction : Bakhlo_household.Record.transaction;
  base : string;
}

type editor = Editing of Form.t | Review of review
type t = { editor : editor option }

let config_files = []
let create () = { editor = None }
let modal t = Option.is_some t.editor

let form t =
  match t.editor with None -> None | Some (Editing form) | Some (Review { form; _ }) -> Some form

let with_form form t =
  match t.editor with
  | None -> t
  | Some (Editing _) -> { editor = Some (Editing form) }
  | Some (Review r) -> { editor = Some (Review { r with form }) }

(* The book's first Measure leaves and the one used last arrives, as `bk fx` offers. *)
let exchange_form ~book ~default_date =
  let source = match B.measures book with (m, _) :: _ -> m | [] -> "" in
  let destination = Book_display.recent_measure book ~except:[ source ] in
  Form.create ~id:"exchange" ~title:"Exchange / Record"
    ~summary:
      [
        "Record one direct exchange between two Measures.";
        "Amounts are entered as positive magnitudes.";
        "Source Effect is negative; Destination Effect is positive.";
        "No FX rate or valuation is inferred.";
      ]
    ~fields:
      [
        Form.text_field ~id:"date" ~label:"Date" ~value:default_date ();
        Form.text_field ~id:"memo" ~label:"Description" ~placeholder:"Optional description" ();
        Form.text_field ~id:"source_locus" ~label:"Source Locus" ~placeholder:"e.g. wallet_jpy" ();
        Form.text_field ~id:"source_measure" ~label:"Source Measure" ~value:source ();
        Form.text_field ~id:"source_amount" ~label:"Source amount"
          ~placeholder:"Positive amount (deducted)" ();
        Form.text_field ~id:"destination_locus" ~label:"Destination Locus"
          ~placeholder:"e.g. wallet_usd" ();
        Form.text_field ~id:"destination_measure" ~label:"Destination Measure" ~value:destination ();
        Form.text_field ~id:"destination_amount" ~label:"Destination amount"
          ~placeholder:"Positive amount (added)" ();
        Form.action_buttons ~confirm:"Preview Exchange" ~cancel:"Cancel" ();
      ]
    ()

let review_form ~day ~memo ~source ~destination =
  Form.create ~id:"review_exchange" ~title:"Exchange / Preview"
    ~summary:
      [
        "Date:               " ^ day;
        ("Description:        " ^ if memo = "" then "(none)" else memo);
        "Source Effect:      -" ^ source;
        "Destination Effect: +" ^ destination;
        "Exact observed quantities only; no FX rate is inferred.";
      ]
    ~fields:[ Form.action_buttons ~confirm:"Publish Exchange" ~cancel:"Edit" () ]
    ()

(* Commands entry: the editor opens over the current route on its day. *)
let open_editor ~book ~default_date _t =
  { editor = Some (Editing (exchange_form ~book ~default_date)) }

let ( let* ) = Result.bind

(* The checked exchange and its preview, or the notice that stops it, in the
   order the form reads. *)
let checked (env : Screen.env) form =
  let text id = String.trim (Option.value ~default:"" (Form.get_text form id)) in
  let token refusal text =
    if text = "" || String.exists (fun c -> String.contains " \t\n\r" c) text then Error refusal
    else Ok text
  in
  let amount measure field id =
    Result.map_error
      (Amount_refusal.say ~book:env.book ~measure ~field)
      (B.parse_amount env.book ~measure (text id))
  in
  let* day =
    Result.map_error (fun _ -> tr "Invalid date (YYYY-MM-DD).") (Day.normalize (text "date"))
  in
  let* src_locus =
    token (tr "Source Locus must be a nonempty single-line token.") (text "source_locus")
  in
  let* dst_locus =
    token (tr "Destination Locus must be a nonempty single-line token.") (text "destination_locus")
  in
  let* src_measure =
    token (tr "Source Measure must be a nonempty single-line token.") (text "source_measure")
  in
  let* dst_measure =
    token
      (tr "Destination Measure must be a nonempty single-line token.")
      (text "destination_measure")
  in
  let* src_quanta = amount src_measure "Source amount" "source_amount" in
  let* dst_quanta = amount dst_measure "Destination amount" "destination_amount" in
  let unapproved =
    match B.approved_loci env.book with
    | None -> []
    | Some ids -> List.filter (fun locus -> not (List.mem locus ids)) [ src_locus; dst_locus ]
  in
  let* () =
    if unapproved = [] then Ok ()
    else Error (Printf.sprintf "Locus '%s' is not admitted." (String.concat ", " unapproved))
  in
  let* entry =
    Result.map_error
      (fun _ -> tr "Source and destination Measures must differ.")
      (Bakhlo_household.Record.exchange ~new_id:env.new_id ~day ~memo:(text "memo")
         ~from:(src_locus, src_measure, src_quanta)
         ~into:(dst_locus, dst_measure, dst_quanta))
  in
  let side locus measure quanta =
    Printf.sprintf "%s %s at %s" (B.format env.book measure quanta) measure locus
  in
  Ok
    ( review_form ~day ~memo:(text "memo")
        ~source:(side src_locus src_measure src_quanta)
        ~destination:(side dst_locus dst_measure dst_quanta),
      entry )

let editing form = ({ editor = Some (Editing form) }, Screen.Stay)
let reviewing r form = ({ editor = Some (Review { r with form }) }, Screen.Stay)

let submit_editing (env : Screen.env) submitted =
  match checked env submitted with
  | Error notice -> editing (Form.set_notice submitted notice)
  | Ok (form, entry) ->
      let transaction = { Bakhlo_household.Record.entry; replace = false; plan = None } in
      ( { editor = Some (Review { form; editing = submitted; transaction; base = env.revision }) },
        Screen.Stay )

let handle (env : Screen.env) (geometry : Screen.geometry) t input =
  match t.editor with
  | None -> (t, Screen.Ignored)
  | Some (Editing form) -> (
      match Form.handle_input form input with
      | Form.Cancel -> ({ editor = None }, Screen.Stay)
      | Form.Updated form -> editing form
      | Form.Submit submitted -> submit_editing env submitted)
  | Some (Review r) -> (
      match Form.handle_input r.form input with
      | Form.Cancel -> editing r.editing
      | Form.Updated form -> reviewing r form
      | Form.Submit submitted ->
          if not (Ui_overlay.form_fits ~width_of:geometry.width_of ~body:geometry.body submitted)
          then
            reviewing r
              (Form.set_notice submitted
                 (tr "Enlarge the terminal to review the full exchange before publishing."))
          else
            ( { editor = Some (Review { r with form = submitted }) },
              Screen.Publish (Commit_transaction { transaction = r.transaction; base = r.base }) ))

let published _env _geometry outcome t =
  let notice why = (with_form (Form.set_notice (Option.get (form t)) why) t, Screen.Stay) in
  match (outcome, t.editor) with
  | _, None -> (t, Screen.Stay)
  | Screen.Publish_refused why, Some _ -> notice why
  | Screen.Publish_conflict, Some _ -> notice (tr "File changed on disk. Reload to inspect.")
  | (Screen.Published | Screen.Publish_stopped), Some _ -> ({ editor = None }, Screen.Stay)

let view _env (geometry : Screen.geometry) t =
  let overlay =
    Option.bind (form t)
      (Ui_overlay.form ~width_of:geometry.width_of ~screen:geometry.screen ~body:geometry.body)
  in
  {
    Screen.title = tr "Exchange";
    subtitle = Default;
    rows = lazy [];
    footer = [ "Enter submit  Tab next field  Esc cancel"; "Arrow keys / space to choose options" ];
    overlay;
    cursor = Option.bind overlay (fun frame -> frame.Ui_overlay.cursor);
  }
