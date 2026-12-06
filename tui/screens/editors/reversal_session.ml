(* Local reversal review; only the existing publisher constructs the durable inverse. *)
module B = Bakhlo_household.Book
module Form = Ui_form
module Flow = Edit_flow

type t = {
  book : B.t;
  target : B.entry;
  base_revision : string;
  flow : Flow.t;
  action : int;  (** The Preview's choice: 0 Publish, 1 Edit, 2 Cancel. *)
}

type outcome = Updated of t | Closed | Publish of string * string * string

let create ~book ~base_revision ~day (target : B.entry) =
  let form =
    Form.create ~id:"reverse_entry" ~payload:target.id ~title:"Actual / Reverse / Date"
      ~summary:[ "Target: " ^ target.id; "Target date: " ^ target.day ]
      ~fields:
        [
          Form.text_field ~id:"date" ~label:"Reversal on" ~value:day ();
          Form.action_buttons ~confirm:"Preview reversal" ~cancel:"Keep Actual" ();
        ]
      ()
  in
  { book; target; base_revision; flow = Flow.create form; action = 0 }

let is_preview t = t.flow.preview
let base_revision t = t.base_revision
let day t = Flow.text t.flow "date"
let edit t = { t with flow = Flow.edit t.flow }
let with_publish_error = edit
let notice t text = Updated { t with flow = Flow.with_notice t.flow text }
let stopped = "Writes stopped; draft retained."

let dimensions (width, height) =
  if width >= 76 && height >= 19 then (min 72 (width - 4), min 24 (height - 2))
  else (max 0 width, max 0 height)

let posting t inverse (original : B.posting) =
  let quantity = if inverse then Z.neg original.amount else original.amount in
  original.locus ^ "  "
  ^ (if Z.sign quantity > 0 then "+" else "")
  ^ B.format t.book original.measure quantity
  ^ " " ^ original.measure

let review_rows t =
  [
    "Target: " ^ t.target.id;
    "Target date: " ^ t.target.day;
    "Description: " ^ Option.value ~default:"(no description)" t.target.memo;
    "Reversal date: " ^ day t;
    "Original retained; a new inverse Actual is added.";
    "";
    "Original postings:";
  ]
  @ List.map (posting t false) t.target.effects
  @ [ ""; "Inverse postings:" ]
  @ List.map (posting t true) t.target.effects

(* The date typed: a real one opens the Preview, on Publish. *)
let submitted ~blocked t =
  if blocked then notice t stopped
  else
    match Flow.date (day t) with
    | Some day ->
        let flow = Flow.open_preview (Flow.with_text t.flow "date" day) in
        Updated { t with flow; action = 0 }
    | None -> notice t "Enter a real Gregorian date."

let handle ~blocked ~dimensions ~width_of t input =
  let flow, view = Flow.review ~dimensions ~width_of (review_rows t) t.flow in
  let t = { t with flow } in
  match input with
  | `Key (`ASCII ('q' | 'Q'), []) -> Closed
  | `Key (`Escape, []) -> if is_preview t then Updated (edit t) else Closed
  | _ when not (is_preview t) -> (
      match Form.handle_input flow.form input with
      | Form.Cancel -> Closed
      | Form.Updated form -> Updated { t with flow = { flow with form } }
      | Form.Submit form -> submitted ~blocked { t with flow = { flow with form } })
  | `Key (`ASCII ('e' | 'E'), []) -> Updated (edit t)
  | `Key ((`Tab | `Arrow `Right), []) -> Updated { t with action = (t.action + 1) mod 3 }
  | `Key (`Tab, [ `Shift ]) | `Key (`Arrow `Left, []) ->
      Updated { t with action = (t.action + 2) mod 3 }
  | `Key (`ASCII ('u' | 'd'), [ `Ctrl ]) -> Updated { t with flow = Flow.scroll view input flow }
  | _ when Flow.review_key input -> Updated { t with flow = Flow.scroll view input flow }
  | `Key (`Enter, []) when t.action = 1 -> Updated (edit t)
  | `Key (`Enter, []) when t.action = 2 -> Closed
  | `Key (`Enter, []) ->
      if blocked then notice t stopped
      else if Flow.too_small ~least:(32, 12) ~tall:16 dimensions view then
        notice t "Enlarge terminal to review."
      else if Flow.unread view then notice t "Review to the end before Publish."
      else Publish (t.target.id, day t, t.base_revision)
  | _ -> Updated t

let footer t =
  if is_preview t then [ "j/k PgUp/Dn Home/End review"; "Enter action  Tab  Esc/e edit  q keep" ]
  else [ "Enter preview  Tab action  Esc/q keep"; "Only the reversal date is editable" ]

let screen ~dimensions ~width_of t =
  let action =
    [ "Publish"; "Edit"; "Cancel" ]
    |> List.mapi (fun i label -> if t.action = i then "[" ^ label ^ "]" else label)
    |> String.concat "  "
  in
  Flow.screen ~dimensions ~width_of ~title:"Actual / Reverse / Preview" ~action:(" " ^ action)
    (review_rows t) t.flow
