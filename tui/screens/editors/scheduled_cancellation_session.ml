(* Cancellation captures its review evidence; the existing writer rechecks lifecycle and base. *)
module B = Bakhlo_household.Book
module O = Ui_render
module Form = Ui_form
module Flow = Edit_flow

type t = {
  book : B.t;
  target : B.plan;
  base_revision : string;
  flow : Flow.t;
  cancel_selected : bool;  (** The Preview's choice; Keep until changed. *)
}

type outcome = Updated of t | Closed | Publish of string * string * string

let create ~book ~base_revision ~day (target : B.plan) =
  let form =
    Form.create ~id:"cancel_plan" ~title:"Scheduled / Cancel / Date"
      ~summary:[ "Target: " ^ O.visible target.id; "Due: " ^ target.day ]
      ~fields:
        [
          Form.text_field ~id:"date" ~label:"Cancel on" ~value:day ();
          Form.action_buttons ~confirm:"Preview cancellation" ~cancel:"Keep" ();
        ]
      ()
  in
  { book; target; base_revision; flow = Flow.create form; cancel_selected = false }

let base_revision t = t.base_revision
let day t = Flow.text t.flow "date"
let is_preview t = t.flow.preview
let with_publish_error t = { t with cancel_selected = false }
let edit t = { t with flow = Flow.edit t.flow; cancel_selected = false }
let notice t text = Updated { t with flow = Flow.with_notice t.flow text }
let stopped = "Writes stopped; cancellation retained."

let dimensions (width, height) =
  if width >= 76 && height >= 19 then (min 72 (width - 4), min 24 (height - 2))
  else (max 0 width, max 0 height)

let review_rows t =
  [ "Cancel on: " ^ day t; "Retirement keeps history; no deletion."; "" ]
  @ Book_detail.plan_lines t.book t.target

(* The date typed: a real one opens the Preview, on Keep. *)
let submitted ~blocked t =
  if blocked then notice t stopped
  else
    match Flow.date (day t) with
    | Some day ->
        let flow = Flow.open_preview (Flow.with_text t.flow "date" day) in
        Updated { t with flow; cancel_selected = false }
    | None -> notice t "Enter a real Gregorian date."

let handle ~blocked ~dimensions ~width_of t input =
  let flow, view = Flow.review ~dimensions ~width_of (review_rows t) t.flow in
  let t = { t with flow } in
  match input with
  | `Key ((`Escape | `ASCII 'q' | `ASCII 'Q'), []) -> Closed
  | _ when not (is_preview t) -> (
      match Form.handle_input flow.form input with
      | Form.Cancel -> Closed
      | Form.Updated form -> Updated { t with flow = { flow with form } }
      | Form.Submit form -> submitted ~blocked { t with flow = { flow with form } })
  | `Key (`ASCII ('e' | 'E'), []) -> Updated (edit t)
  | `Key ((`Tab | `Arrow `Left | `Arrow `Right), []) | `Key (`Tab, [ `Shift ]) ->
      Updated { t with cancel_selected = not t.cancel_selected }
  | _ when Flow.review_key input -> Updated { t with flow = Flow.scroll view input flow }
  | `Key (`Enter, []) when not t.cancel_selected -> Closed
  | `Key (`Enter, []) ->
      if blocked then notice t stopped
      else if Flow.too_small ~least:(46, 14) ~tall:16 dimensions view then
        notice t "Enlarge terminal to review the Scheduled effects."
      else if Flow.unread view then notice t "Review to the end before cancelling."
      else Publish (t.target.id, day t, t.base_revision)
  | _ -> Updated t

let footer t =
  if is_preview t then
    [
      "Tab/Left/Right select  Enter confirm  Esc/q keep"; "j/k PgUp/Dn Home/End review  e edit date";
    ]
  else [ "Enter preview  Tab action  Esc/q keep"; "No Scheduled change before confirmation" ]

let screen ~dimensions ~width_of t =
  let action =
    if t.cancel_selected then " [Cancel Scheduled]  Keep" else " Cancel Scheduled  [Keep]"
  in
  Flow.screen ~dimensions ~width_of ~title:"Scheduled / Cancel / Preview" ~action (review_rows t)
    t.flow
