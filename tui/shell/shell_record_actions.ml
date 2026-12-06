(* Record actions a route owner requests with an explicit Entry/Plan target:
   each opens the matching editor or Record, or explains the refusal. *)
open Shell_state

(* Nothing opens while writes are stopped, and a retained draft is resumed or
   discarded first: [retained] says so for this action. *)
let first state retained open_ =
  if state.blocked then state
  else if has_record_draft state then { state with message = retained }
  else open_ ()

let show_record state = function
  | Ok record -> { state with record = Some record; record_visible = true; message = "" }
  | Error why -> { state with message = why }

let show_editor state session = { (open_editor state session) with message = "" }

let edit_target state target =
  first state (tr "A draft is retained. Resume or discard it before editing.") (fun () ->
      match target with
      | Some (Screen.Entry entry) -> show_record state (S.of_edit ~book:state.session.book entry)
      | Some (Screen.Plan plan) -> show_record state (S.of_edit_plan ~book:state.session.book plan)
      | None -> { state with message = tr "Select an Actual or Scheduled occurrence to edit." })

let correct_date_target state target =
  first state (tr "A draft is retained. Resume or discard it before changing a date.") (fun () ->
      match target with
      | Some (Screen.Entry entry) ->
          show_editor state
            (Record_editors.Date_correction
               (Date.create ~base_revision:state.session.revision entry))
      | _ -> { state with message = tr "Select an Actual entry to change its date." })

let cancel_plan_target state target =
  first state
    (tr "A draft is retained. Resume or discard it before cancelling a Scheduled occurrence.")
    (fun () ->
      match target with
      | Some (Screen.Plan plan) ->
          if plan.paid_by <> None then
            { state with message = tr "This Scheduled occurrence is already completed." }
          else if plan.cancelled_on <> None then
            { state with message = tr "This Scheduled occurrence is already cancelled." }
          else
            show_editor state
              (Record_editors.Scheduled_cancel
                 (Cancel.create ~book:state.session.book ~base_revision:state.session.revision
                    ~day:(Clock.today ()) plan))
      | _ -> { state with message = tr "Select an open Scheduled occurrence to cancel." })

let batch_plan_target state target =
  first state (tr "A draft is retained. Resume or discard it before batch editing.") (fun () ->
      match target with
      | Some (Screen.Plan plan) -> (
          match
            Bulk.create ~book:state.session.book ~base_revision:state.session.revision
              ~from_day:plan.day plan
          with
          | Ok editor -> show_editor state (Record_editors.Scheduled_bulk editor)
          | Error message -> { state with message })
      | _ ->
          {
            state with
            message = tr "Select an open Scheduled occurrence for batch amount editing.";
          })

let extend_plan_target ?cadence_months state target =
  first state (tr "A draft is retained. Resume or discard it before generating plans.") (fun () ->
      match target with
      | Some (Screen.Plan plan) -> (
          match
            Gen.create ?cadence_months
              ?observed_at:(Option.map (fun _ -> Clock.today ()) cadence_months)
              ~book:state.session.book ~base_revision:state.session.revision ~source:plan ()
          with
          | Ok editor -> show_editor state (Record_editors.Scheduled_generate editor)
          | Error message -> { state with message })
      | _ -> { state with message = tr "Select an open Scheduled occurrence to generate." })

let reverse_entry_target state target =
  first state (tr "A draft is retained. Resume or discard it before reversing.") (fun () ->
      match target with
      | Some (Screen.Entry entry) ->
          if entry.reversal_of <> None then
            { state with message = tr "This entry is already a Reversal; it cannot be reversed." }
          else if
            List.exists
              (fun (e : B.entry) -> e.reversal_of = Some entry.id)
              (B.entries state.session.book)
          then { state with message = tr "This entry has already been reversed." }
          else
            show_editor state
              (Record_editors.Reversal
                 (Rev.create ~book:state.session.book ~base_revision:state.session.revision
                    ~day:(Clock.today ()) entry))
      | _ -> { state with message = tr "Select an Actual entry to reverse." })

let classify_merchant_target state target =
  first state (tr "A draft is retained. Resume or discard it before classifying.") (fun () ->
      match target with
      | Some (Screen.Entry { merchant = Some B.Nonmerchant; _ }) ->
          { state with message = "Merchant already classified: Nonmerchant." }
      | Some (Screen.Entry { merchant = Some (B.Merchant party); _ }) ->
          { state with message = "Merchant already classified: Merchant " ^ party ^ "." }
      | Some (Screen.Entry entry) ->
          show_editor state
            (Record_editors.Event_merchant
               (Merchant.create ~base_revision:state.session.revision entry))
      | _ -> { state with message = tr "Select an Actual entry to classify Merchant." })

let pay_target state target =
  first state (tr "A draft is retained. Resume or discard it before completing Scheduled.")
    (fun () ->
      match target with
      | Some (Screen.Plan plan) ->
          show_record state (S.of_plan ~day:(Clock.today ()) ~book:state.session.book plan)
      | Some (Screen.Entry _) | None ->
          { state with message = tr "Select a Scheduled occurrence to complete." })
