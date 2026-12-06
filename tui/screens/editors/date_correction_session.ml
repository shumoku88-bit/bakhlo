(* Date-only editing keeps the captured Actual intact until the existing publisher accepts it. *)
module B = Bakhlo_household.Book
module O = Ui_render
module Form = Ui_form
module Flow = Edit_flow

type t = { target : B.entry; base_revision : string; flow : Flow.t }
type outcome = Updated of t | Closed | Publish of Bakhlo_household.Record.transaction * string

let create ~base_revision (target : B.entry) =
  let form =
    Form.create ~id:"actual_date" ~title:"Actual / Date / Edit"
      ~summary:[ "Current date: " ^ target.day; "Target Actual: " ^ O.visible target.id ]
      ~fields:
        [
          Form.text_field ~id:"date" ~label:"New date" ~value:target.day ();
          Form.action_buttons ~confirm:"Preview date change" ~cancel:"Keep Actual" ();
        ]
      ()
  in
  { target; base_revision; flow = Flow.create form }

let base_revision t = t.base_revision
let day t = Flow.text t.flow "date"
let is_preview t = t.flow.preview
let edit t = { t with flow = Flow.edit t.flow }
let stopped = "Writes stopped; date retained."

let dimensions (width, height) =
  if width >= 76 && height >= 18 then (min 72 (width - 4), min 16 (height - 2))
  else (max 0 width, max 0 height)

let review_rows t =
  [
    "Current date: " ^ t.target.day;
    "Proposed date: " ^ day t;
    "Target Actual: " ^ O.visible t.target.id;
    "Only the occurrence date changes.";
  ]

let handle ~blocked ~dimensions ~width_of t input =
  let flow, view = Flow.review ~dimensions ~width_of (review_rows t) t.flow in
  let t = { t with flow } in
  match input with
  | `Key (`ASCII ('q' | 'Q'), []) -> Closed
  | `Key (`Escape, []) -> if is_preview t then Updated (edit t) else Closed
  | _ when not (is_preview t) -> (
      match Flow.submit_date ~blocked ~stopped flow input with
      | `Cancel -> Closed
      | `Flow flow -> Updated { t with flow })
  | `Key (`ASCII ('e' | 'E'), []) -> Updated (edit t)
  | _ when Flow.review_key input -> Updated { t with flow = Flow.scroll view input flow }
  | `Key (`Enter, []) -> (
      match
        Flow.ready ~blocked ~stopped ~smallest:(46, 14)
          ~enlarge:"Enlarge terminal to review the date and target before Publish."
          ~unread:"Review to the end before Publish." ~dimensions view
      with
      | Error notice -> Updated { t with flow = Flow.with_notice flow notice }
      | Ok () ->
          Publish
            ( {
                Bakhlo_household.Record.entry = { t.target with day = day t };
                replace = true;
                plan = None;
              },
              t.base_revision ))
  | _ -> Updated t

let footer t =
  if is_preview t then
    [ "Enter publish date change  Esc/e edit  q cancel"; "j/k PgUp/Dn Home/End review" ]
  else [ "Enter preview  Tab action  Esc/q cancel"; "Only the occurrence date is editable" ]

let screen ~dimensions ~width_of t =
  Flow.screen ~dimensions ~width_of ~title:"Actual / Date / Preview"
    ~action:" [Publish date change]" (review_rows t) t.flow
