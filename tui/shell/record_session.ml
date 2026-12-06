(* English-first Record editor. Drafts and preview navigation are local state;
   only an explicit selected Publish action requests the existing publisher. *)
module B = Bakhlo_household.Book
module A = Draft
module R = Bakhlo_household.Record
module O = Ui_render

let tr = Ui_text.tr

type original_field = Original_measure | Original_amount
type original_editor = { measure : string; amount : string; field : original_field }
type row = R.form_row = { key : string option; locus : string; amount : string }
type review_action = Publish_action | Edit_action | Cancel_action

let next_review_action = function
  | Publish_action -> Edit_action
  | Edit_action -> Cancel_action
  | Cancel_action -> Publish_action

let previous_review_action = function
  | Publish_action -> Cancel_action
  | Edit_action -> Publish_action
  | Cancel_action -> Edit_action

let review_action_index = function Publish_action -> 0 | Edit_action -> 1 | Cancel_action -> 2

type review = { payload : A.payload; base_revision : string; action : review_action; scroll : int }

(* Where the Record is, one at a time: LOAM's quick capture in front of a new
   Record, the full form, the original-amount editor over it, the confirmation
   before admitting the suspense Locus, or the Preview. *)
type phase =
  | Quick of Quick_capture.t
  | Form
  | Original of original_editor
  | Enabling
  | Review of review

type t = {
  mode : A.mode;
  day : string;
  description : string;
  measure : string;
  initial_day : string;
  initial_measure : string;
  rows : row list;
  focus : int;
  cursor : int option;
  candidate : int;
  notice : string;
  phase : phase;
  paste : (string * bool) option;  (** A bracketed paste in progress, in any phase. *)
  original_amount : (string * Z.t) option;
}

type outcome =
  | Updated of t
  | Closed of t
  | Publish of A.payload * string * t
  | Enable_unresolved of t

let mode t = t.mode
let with_notice t notice = { t with notice }

let with_roles roles t =
  match t.phase with
  | Quick q -> { t with phase = Quick (Quick_capture.with_roles roles q) }
  | _ -> t

(* Continue from a quick-capture line in the full Record form. *)
let of_quick (p : Quick_capture.prefill) t =
  {
    t with
    phase = Form;
    day = p.day;
    description = p.description;
    rows = List.map (fun (locus, amount) -> { key = None; locus; amount }) p.rows;
    focus = p.focus;
    cursor = None;
    candidate = 0;
    notice = "";
  }

let is_plan t = match t.mode with A.Plan_new | A.Plan_edit _ -> true | A.Actual _ -> false
let in_quick_capture t = match t.phase with Quick _ -> true | _ -> false

let has_draft t =
  (match t.phase with Quick q -> Quick_capture.text q <> "" | _ -> false)
  ||
  match t.mode with
  | A.Actual (R.Edit _) | A.Actual (R.Pay _) | A.Plan_edit _ -> true
  | A.Actual R.New | A.Plan_new ->
      t.day <> t.initial_day || t.measure <> t.initial_measure || t.description <> ""
      || t.original_amount <> None
      || List.exists (fun (r : row) -> r.amount <> "" || r.locus <> "") t.rows

let empty_row = { key = None; locus = ""; amount = "" }

let blank ~mode ~focus ~phase ~day ~measure =
  {
    mode;
    day;
    description = "";
    measure;
    initial_day = day;
    initial_measure = measure;
    rows = [ empty_row; empty_row ];
    focus;
    cursor = None;
    candidate = 0;
    notice = "";
    phase;
    paste = None;
    original_amount = None;
  }

let create ~book ~day ~measure () =
  blank ~mode:(A.Actual R.New) ~focus:1 ~day ~measure
    ~phase:(Quick (Quick_capture.initial ~book ~day ~measure ~roles:[]))

let create_plan ~book:_ ~day ~measure () = blank ~mode:A.Plan_new ~focus:0 ~phase:Form ~day ~measure

let rows_of_draft (draft : R.t) =
  List.map
    (fun (r : R.row) ->
      { key = r.key; locus = r.locus; amount = (if r.negative then "-" else "") ^ r.amount })
    draft.rows

let of_edit ~book entry =
  match A.open_edit ~book entry with
  | Error why -> Error why
  | Ok draft ->
      let t =
        blank ~mode:(A.Actual (R.Edit entry)) ~focus:1 ~phase:Form ~day:entry.day
          ~measure:draft.measure
      in
      Ok
        {
          t with
          description = Option.value ~default:"" entry.memo;
          rows = rows_of_draft draft;
          original_amount = entry.original_amount;
        }

let of_edit_plan ~book (plan : B.plan) =
  match A.open_plan ~book plan with
  | Error why -> Error why
  | Ok draft ->
      let t =
        blank ~mode:(A.Plan_edit plan) ~focus:0 ~phase:Form ~day:plan.day ~measure:plan.measure
      in
      Ok { t with rows = rows_of_draft draft }

let of_plan ?day ~book (plan : B.plan) =
  match A.open_plan ~book plan with
  | Error why -> Error why
  | Ok draft ->
      let day = Option.value ~default:plan.day day in
      let t =
        blank ~mode:(A.Actual (R.Pay plan.id)) ~focus:1 ~phase:Form ~day ~measure:plan.measure
      in
      Ok { t with rows = rows_of_draft draft }

(* Focus order: 0 date, 1 description, 2 Measure, then Locus and amount for each
   posting, then the actions Preview, Add row, Drop row and Cancel from [action_start]. *)
let action_start t = 3 + (2 * List.length t.rows)

let border_intent t =
  if
    match t.phase with
    | Review review -> review.action = Cancel_action
    | _ -> t.focus = action_start t + 3
  then `Cancel
  else
    match t.mode with
    | A.Actual R.New | A.Plan_new -> `Create
    | A.Actual (R.Edit _) | A.Actual (R.Pay _) | A.Plan_edit _ -> `Change

let surface_dimensions (width, height) =
  let width = max 0 width and height = max 0 height in
  if width >= 76 && height >= 20 then (min 76 (width - 8), min 24 (height - 3)) else (width, height)

let field_count t = action_start t + 4
let row_index t = max 0 ((t.focus - 3) / 2)
let is_locus t = t.focus >= 3 && t.focus < action_start t && (t.focus - 3) mod 2 = 0

(* LOAM Correction: Loci, amounts, signs and rows are editable; the date is kept
   (date-only changes use the dedicated [d] operation). *)
let date_kept t =
  match t.mode with
  | A.Actual (R.Edit _) -> true
  | A.Actual (R.New | R.Pay _) | A.Plan_new | A.Plan_edit _ -> false

let value t =
  if t.focus = 0 then t.day
  else if t.focus = 1 then t.description
  else if t.focus = 2 then t.measure
  else
    match List.nth_opt t.rows (row_index t) with
    | None -> ""
    | Some r -> if is_locus t then r.locus else r.amount

(* Clear the caret, candidate choice and notice after the field or its text changes. *)
let settle t = { t with cursor = None; candidate = 0; notice = "" }

let set_value t text =
  if t.focus = 0 then
    if date_kept t then
      with_notice t (tr "Correction keeps the date; use d on the Actual to change it.")
    else settle { t with day = text }
  else if t.focus = 1 then settle { t with description = text }
  else if t.focus = 2 then
    if List.for_all (fun row -> row.amount = "") t.rows then settle { t with measure = text }
    else with_notice t (tr "Measure is fixed after amounts are entered.")
  else if t.focus < action_start t then
    settle
      {
        t with
        rows =
          List.mapi
            (fun i row ->
              if i <> row_index t then row
              else if is_locus t then { row with locus = text }
              else { row with amount = text })
            t.rows;
      }
  else t

let move_focus t delta =
  let count = field_count t in
  let step f =
    let next = (f + delta + count) mod count in
    if (is_plan t && next = 1) || (date_kept t && next = 0) then (next + delta + count) mod count
    else next
  in
  settle { t with focus = step t.focus }

let candidates ~book t = if is_locus t then Book_display.locus_candidates book (value t) else []

let accept ~book t =
  let choices = candidates ~book t in
  match List.nth_opt choices (if choices = [] then 0 else t.candidate mod List.length choices) with
  | Some id -> move_focus (set_value t id) 1
  | None -> move_focus t 1

let add_row t =
  if List.length t.rows >= 6 then with_notice t (tr "This editor supports up to six posting rows.")
  else settle { t with rows = t.rows @ [ empty_row ]; focus = action_start t }

let drop_row t =
  if List.length t.rows <= 2 then with_notice t (tr "Keep at least two postings.")
  else
    let index = min (List.length t.rows - 1) (row_index t) in
    let rows = List.filteri (fun i _ -> i <> index) t.rows in
    settle { t with rows; focus = 3 + (2 * min index (List.length rows - 1)) }

let parse_row_amount ~book ~measure amount_str =
  let trimmed = String.trim amount_str in
  if trimmed = "" then Error "empty"
  else
    let negative, core = R.split_sign trimmed in
    match B.parse_amount book ~measure (String.trim core) with
    | Error why -> Error why
    | Ok quanta ->
        if Z.equal quanta Z.zero then Error "zero"
        else Ok (if negative then Z.neg quanta else quanta)

let format_signed ~book ~measure (amount : Z.t) =
  (if Z.sign amount > 0 then "+" else "") ^ B.format book measure amount

(* The amount that balances the Movement, offered on the focused empty amount.

   wallet -1200, food 800 and an empty amount on a third row offer 400.
   Nothing is filled until Enter on that field: the household sees the number
   first, and every other posting must already hold a valid amount, so the offer
   is arithmetic on what was typed, never a guess. *)
let remainder ~book t =
  if t.focus < 3 || t.focus >= action_start t || is_locus t then None
  else
    let index = row_index t in
    match List.nth_opt t.rows index with
    | Some row when String.trim row.amount = "" -> (
        let others = List.filteri (fun i _ -> i <> index) t.rows in
        let add sum row =
          match (sum, parse_row_amount ~book ~measure:t.measure row.amount) with
          | Some sum, Ok amount -> Some (Z.add sum amount)
          | _ -> None
        in
        match List.fold_left add (Some Z.zero) others with
        | Some sum when not (Z.equal sum Z.zero) -> Some (Z.neg sum)
        | _ -> None)
    | _ -> None

let remainder_hint ~book t =
  match (t.phase, t.notice) with
  | Form, "" -> (
      match remainder ~book t with
      | Some amount ->
          Ui_text.format_message "Remainder: %s   Enter fills" (B.format book t.measure amount)
      | None -> "")
  | _ -> t.notice

(* New postings put the focus on the first action, as after a remainder fill. *)
let with_rows t rows = settle { t with rows; focus = action_start { t with rows } }

(* Put what the postings leave unbalanced on the one suspense row, adding that row
   if there is none. Every row must already be complete; admitting suspense is
   confirmed first. *)
let fill_unresolved_remainder ~book t =
  let approved locus =
    match B.approved_loci book with None -> true | Some loci -> List.mem locus loci
  in
  let checked i row =
    let locus = String.trim row.locus in
    if locus = "" then
      Error (tr "Complete every current Locus before filling the unresolved remainder.")
    else if not (approved locus) then Error (tr "Every current posting must use an admitted Locus.")
    else
      match parse_row_amount ~book ~measure:t.measure row.amount with
      | Ok amount -> Ok amount
      | Error "zero" ->
          Error
            (tr "Complete every current nonzero amount before filling the unresolved remainder.")
      | Error _ ->
          Error
            (Ui_text.format_message
               "Posting %d amount '%s' is not a valid nonzero amount for unresolved remainder \
                assistance."
               (i + 1) row.amount)
  in
  if t.measure = "" then
    with_notice t (tr "Enter a valid Measure before filling the unresolved remainder.")
  else if not (approved "suspense") then { t with phase = Enabling; notice = "" }
  else
    let checks = List.mapi checked t.rows in
    match List.find_map (function Error why -> Some why | Ok _ -> None) checks with
    | Some why -> with_notice t why
    | None -> (
        let amounts = List.filter_map Result.to_option checks in
        let sum = List.fold_left Z.add Z.zero amounts in
        let is_suspense row = String.trim row.locus = "suspense" in
        let signed amount = format_signed ~book ~measure:t.measure amount in
        match List.find_index is_suspense t.rows with
        | _ when List.length (List.filter is_suspense t.rows) > 1 ->
            with_notice t (tr "Keep at most one unresolved posting before using this action.")
        | _ when Z.equal sum Z.zero ->
            with_notice t
              (tr "This Movement is already balanced; there is no unresolved remainder.")
        | None when List.length t.rows >= 6 ->
            with_notice t (tr "No row is available for the unresolved remainder.")
        | None ->
            with_rows t
              (t.rows @ [ { key = None; locus = "suspense"; amount = signed (Z.neg sum) } ])
        | Some at ->
            let adjusted = Z.sub (List.nth amounts at) sum in
            if Z.equal adjusted Z.zero then with_rows t (List.filteri (fun i _ -> i <> at) t.rows)
            else
              with_rows t
                (List.mapi
                   (fun i r -> if i = at then { r with amount = signed adjusted } else r)
                   t.rows))

let after_unresolved_enabled ~book t =
  let base = { t with phase = Form; notice = "" } in
  let filled = fill_unresolved_remainder ~book base in
  if filled.notice = "" then
    { filled with notice = tr "Unresolved recording enabled; remainder filled." }
  else { base with notice = tr "Unresolved recording enabled. " ^ filled.notice }

let unresolved_not_enabled t why =
  { t with phase = Form; notice = tr "Unresolved recording was not enabled: " ^ why }

let draft t =
  let editing =
    match t.mode with
    | A.Actual (R.Edit e) -> Some e
    | A.Actual _ | A.Plan_new | A.Plan_edit _ -> None
  in
  R.form ~editing ~measure:t.measure t.rows

let reviewing t payload ~base_revision =
  {
    t with
    phase = Review { payload; base_revision; action = Publish_action; scroll = 0 };
    notice = "";
    paste = None;
  }

let preview ~new_id ~book ~base_revision ~blocked t =
  let plan editing =
    match A.build_plan ~new_id ~book ~editing ~day:t.day ~draft:(draft t) with
    | Error error -> with_notice t error.A.message
    | Ok (plan, replace) -> reviewing t (A.Plan_tx { plan; replace }) ~base_revision
  in
  if blocked then with_notice t (tr "Writes are stopped; the draft is retained.")
  else
    match (t.mode, t.original_amount) with
    | A.Plan_new, _ -> plan None
    | A.Plan_edit p, _ -> plan (Some p)
    | A.Actual _, Some (m, _) when not (List.mem_assoc m (B.measures book)) ->
        with_notice t
          (Amount_refusal.say ~book ~measure:m ~field:"Original Measure" "unknown-measure")
    | A.Actual mode, original_amount -> (
        let content = { R.day = t.day; memo = t.description; draft = draft t; original_amount } in
        match A.build_transaction ~new_id ~book ~mode content with
        | Error error -> with_notice t error.A.message
        | Ok transaction -> reviewing t (A.Entry_tx transaction) ~base_revision)

(* Keep the edit's caret only if the field accepted the new text. *)
let edit_value t (updated, cursor) =
  let next = set_value t updated in
  if value next = updated then { next with cursor; candidate = 0 } else { next with candidate = 0 }

let insert t text =
  let updated, cursor = Line_edit.insert ~value:(value t) ~cursor:t.cursor text in
  edit_value t (updated, Some cursor)

(* The original-amount editor keeps its field choice separate from the draft's focus. *)
let original_value (ed : original_editor) =
  match ed.field with Original_measure -> ed.measure | Original_amount -> ed.amount

let edit_original t (ed : original_editor) (updated, cursor) =
  let ed =
    match ed.field with
    | Original_measure -> { ed with measure = updated }
    | Original_amount -> { ed with amount = updated }
  in
  { t with phase = Original ed; cursor; notice = "" }

let review_rows ~book review =
  match review.payload with
  | A.Entry_tx tx -> Book_detail.preview_rows book tx
  | A.Plan_tx { plan; replace } -> Book_detail.plan_preview_rows book ~replace plan

let notice_lines ~dimensions:(width, height) ~width_of t =
  let room = max 1 (width - 4) in
  let rows = if t.notice = "" then [ "" ] else O.wrap_text ~width_of room t.notice in
  let capacity = max 0 (height - 6) in
  if capacity = 0 then []
  else if List.length rows <= capacity then rows
  else
    List.take (capacity - 1) rows
    @ [ O.clip_text ~width_of room (tr "More feedback; enlarge terminal.") ]

let review_geometry ~book ~dimensions:(width, height) ~width_of t review =
  let feedback = List.length (notice_lines ~dimensions:(width, height) ~width_of t) in
  (* Same title, panel borders, gate, action and navigation rows as screen. *)
  let action_height = if height >= 7 then 1 else 0 in
  let gate_height = if height >= 14 then 2 else 0 in
  let available = max 0 (height - feedback - 5 - action_height - gate_height) in
  let lines =
    List.concat_map
      (fun (style, text) ->
        O.wrap_text ~width_of (max 1 (width - 4)) text |> List.map (fun part -> (style, part)))
      (review_rows ~book review)
  in
  let last = max 0 (List.length lines - available) in
  (available, lines, min last (max 0 review.scroll), last)

let scroll_review ~book ~dimensions ~width_of t delta endpoint =
  match t.phase with
  | Quick _ | Form | Original _ | Enabling -> t
  | Review review ->
      let capacity, _, scroll, last = review_geometry ~book ~dimensions ~width_of t review in
      let next =
        match endpoint with
        | Some false -> 0
        | Some true -> last
        | None ->
            scroll + if abs delta = 1 then delta else (if delta < 0 then -1 else 1) * max 1 capacity
      in
      { t with phase = Review { review with scroll = max 0 (min last next) } }

let safe_text text =
  Uutf.String.fold_utf_8
    (fun ok _ -> function `Uchar c -> ok && Line_edit.printable c | `Malformed _ -> false)
    true text

let is_date_char = function '0' .. '9' | '-' | '/' | '.' -> true | _ -> false

let rec handle ~new_id ~book ~base_revision ~blocked ~dimensions ~width_of t
    (input : Ui_input.input) =
  let update t = Updated t in
  match (input, t.paste) with
  | `Paste `Start, _ -> update { t with paste = Some ("", false) }
  | `Paste `End, Some (text, invalid) -> (
      let t = { t with paste = None } in
      if blocked then update t
      else if invalid || not (safe_text text) then
        update (with_notice t (tr "Paste refused: use one printable line; no control keys."))
      else
        match t.phase with
        | Quick q -> update { t with phase = Quick (Quick_capture.insert q text) }
        | Original ed ->
            let updated, cursor =
              Line_edit.insert ~value:(original_value ed) ~cursor:t.cursor text
            in
            update (edit_original t ed (updated, Some cursor))
        | Review _ | Enabling -> update t
        | Form ->
            if t.focus >= action_start t then update t
            else if t.focus = 0 && not (String.for_all is_date_char (String.trim text)) then
              update (with_notice t (tr "Invalid date format; enter YYYY-MM-DD."))
            else update (insert t text))
  | `Key (`ASCII c, []), Some (text, invalid) ->
      update
        {
          t with
          paste = Some (text ^ String.make 1 c, invalid || Char.code c < 32 || Char.code c = 127);
        }
  | `Key (`Uchar c, []), Some (text, invalid) ->
      update { t with paste = Some (text ^ O.utf8 c, invalid || not (Line_edit.printable c)) }
  | `Key _, Some (text, _) -> update { t with paste = Some (text, true) }
  | `Key (button, mods), None -> (
      (* Ctrl letters act the same in either case. *)
      let button =
        match (button, mods) with
        | `ASCII c, [ `Ctrl ] -> `ASCII (Char.lowercase_ascii c)
        | _ -> button
      in
      match t.phase with
      | Quick q -> (
          match (button, mods) with
          | `ASCII _, [ `Ctrl ] -> (
              (* Record's control keys continue in the full form, then act there. *)
              match Quick_capture.update ~book q (`Key (`Tab, [])) with
              | Quick_capture.Edit p ->
                  handle ~new_id ~book ~base_revision ~blocked ~dimensions ~width_of (of_quick p t)
                    input
              | _ -> update t)
          | _ -> (
              match Quick_capture.update ~book q input with
              | Quick_capture.Stay q -> update { t with phase = Quick q }
              | Quick_capture.Cancel -> Closed t
              | Quick_capture.Edit p -> update (of_quick p t)
              | Quick_capture.Preview p ->
                  update (preview ~new_id ~book ~base_revision ~blocked (of_quick p t))))
      (* Esc holds the draft from every other phase. *)
      | _ when (button, mods) = (`Escape, []) -> Closed { t with phase = Form; paste = None }
      | Enabling -> (
          match (button, mods) with
          | `Enter, [] -> if blocked then update t else Enable_unresolved t
          | (`ASCII ('e' | 'E') | `Backspace), [] -> update { t with phase = Form; notice = "" }
          | _ -> update t)
      | Review review -> (
          match (button, mods) with
          | `Tab, [] | `Arrow `Right, [] ->
              update
                { t with phase = Review { review with action = next_review_action review.action } }
          | `Tab, [ `Shift ] | `Arrow `Left, [] ->
              update
                {
                  t with
                  phase = Review { review with action = previous_review_action review.action };
                }
          | `Arrow `Up, [] | `ASCII 'k', [] ->
              update (scroll_review ~book ~dimensions ~width_of t (-1) None)
          | `Arrow `Down, [] | `ASCII 'j', [] ->
              update (scroll_review ~book ~dimensions ~width_of t 1 None)
          | `Page `Up, [] | `ASCII 'u', [ `Ctrl ] ->
              update (scroll_review ~book ~dimensions ~width_of t (-2) None)
          | `Page `Down, [] | `ASCII 'd', [ `Ctrl ] ->
              update (scroll_review ~book ~dimensions ~width_of t 2 None)
          | `Home, [] -> update (scroll_review ~book ~dimensions ~width_of t 0 (Some false))
          | `End, [] -> update (scroll_review ~book ~dimensions ~width_of t 0 (Some true))
          | `Enter, [] -> (
              match review.action with
              | Edit_action -> update { t with phase = Form; notice = "" }
              | Cancel_action -> Closed { t with phase = Form }
              | Publish_action when blocked ->
                  update (with_notice t (tr "Writes are stopped; the draft is retained."))
              | Publish_action ->
                  let width, height = dimensions in
                  let capacity, _, scroll, last =
                    review_geometry ~book ~dimensions ~width_of t review
                  in
                  if width < 32 || height < 12 || capacity < 1 then
                    update
                      (with_notice t
                         (tr "Not enough room to review publication; enlarge the terminal."))
                  else if height < 16 && last > 0 then
                    update
                      (with_notice t
                         (tr "Not enough room for the whole preview; enlarge the terminal."))
                  else if scroll < last then
                    update (with_notice t (tr "Review to the end before Publish."))
                  else Publish (review.payload, review.base_revision, t))
          | _ -> update t)
      | (Original _ | Form) when blocked -> update t
      | Original ed -> (
          match (button, mods) with
          | `Tab, [] | `Tab, [ `Shift ] ->
              update
                {
                  t with
                  phase =
                    Original
                      {
                        ed with
                        field =
                          (match ed.field with
                          | Original_measure -> Original_amount
                          | Original_amount -> Original_measure);
                      };
                  cursor = None;
                  notice = "";
                }
          | `ASCII 'd', [ `Ctrl ] ->
              update
                {
                  t with
                  original_amount = None;
                  phase = Form;
                  cursor = None;
                  notice = tr "Original amount cleared.";
                }
          | `ASCII 'o', [ `Ctrl ] -> update { t with phase = Form; cursor = None; notice = "" }
          | `Enter, [] -> (
              let trimmed_m = String.trim ed.measure in
              if trimmed_m = "" || (not (safe_text trimmed_m)) || String.contains trimmed_m ' ' then
                update (with_notice t (tr "Enter a nonempty single-line original Measure token."))
              else
                match List.assoc_opt trimmed_m (B.measures book) with
                | None ->
                    update
                      (with_notice t
                         (Amount_refusal.say ~book ~measure:trimmed_m ~field:"Original Measure"
                            "unknown-measure"))
                | Some _ -> (
                    if ed.field = Original_measure then
                      update
                        {
                          t with
                          phase = Original { ed with field = Original_amount };
                          cursor = None;
                          notice = "";
                        }
                    else
                      match B.parse_amount book ~measure:trimmed_m ed.amount with
                      | Error why ->
                          update
                            (with_notice t
                               (Amount_refusal.say ~book ~measure:trimmed_m ~field:"Original amount"
                                  why))
                      | Ok quanta ->
                          update
                            {
                              t with
                              original_amount = Some (trimmed_m, quanta);
                              phase = Form;
                              cursor = None;
                              notice = "";
                            }))
          | key, [] -> (
              let value = original_value ed in
              match Line_edit.edit ~value ~cursor:t.cursor key with
              | Some (updated, cursor) when updated = value -> update { t with cursor }
              | Some edit -> update (edit_original t ed edit)
              | None -> update t)
          | _ -> update t)
      | Form -> (
          match (button, mods) with
          | `ASCII 'o', [ `Ctrl ] -> (
              if is_plan t then update t
              else
                match t.mode with
                | A.Actual (R.Edit _) ->
                    update
                      (with_notice t
                         (tr "Original amount is not changed by the current Correction editor."))
                | A.Actual (R.Pay _) ->
                    update
                      (with_notice t
                         (tr
                            "Original amount is available from new Actual Record, not Scheduled \
                             completion."))
                | A.Actual R.New -> (
                    match t.original_amount with
                    | None ->
                        let measure = Book_display.recent_measure book ~except:[ t.measure ] in
                        let ed = { measure; amount = ""; field = Original_measure } in
                        update { t with phase = Original ed; cursor = None; notice = "" }
                    | Some (m, q) -> (
                        match List.assoc_opt m (B.measures book) with
                        | Some scale ->
                            let ed =
                              {
                                measure = m;
                                amount = Bakhlo_household.Amount.format ~decimals:scale q;
                                field = Original_measure;
                              }
                            in
                            update { t with phase = Original ed; cursor = None; notice = "" }
                        | None ->
                            update
                              (with_notice t
                                 (Amount_refusal.say ~book ~measure:m ~field:"Original Measure"
                                    "unknown-measure"))))
                | A.Plan_new | A.Plan_edit _ -> update t)
          | `Tab, [] -> update (move_focus t 1)
          | `Tab, [ `Shift ] -> update (move_focus t (-1))
          | `ASCII 'n', [ `Ctrl ] -> update (add_row t)
          | `ASCII 'd', [ `Ctrl ] -> update (drop_row t)
          | `ASCII 'u', [ `Ctrl ] -> update (fill_unresolved_remainder ~book t)
          | `ASCII 's', [ `Ctrl ] -> update (preview ~new_id ~book ~base_revision ~blocked t)
          | `Enter, [] -> (
              match remainder ~book t with
              | Some amount -> update (set_value t (B.format book t.measure amount))
              | None ->
                  if is_locus t then update (accept ~book t)
                  else if t.focus = action_start t || t.focus = action_start t - 1 then
                    update (preview ~new_id ~book ~base_revision ~blocked t)
                  else if t.focus = action_start t + 1 then update (add_row t)
                  else if t.focus = action_start t + 2 then drop_row t |> update
                  else if t.focus = action_start t + 3 then Closed t
                  else update (move_focus t 1))
          | (`Arrow `Up, [] | `Arrow `Down, []) when is_locus t ->
              let choices = candidates ~book t in
              let n = List.length choices in
              let delta = if button = `Arrow `Up then -1 else 1 in
              update { t with candidate = (if n = 0 then 0 else (t.candidate + delta + n) mod n) }
          | `Arrow `Right, [] when is_locus t -> update (accept ~book t)
          | key, [] when t.focus < action_start t -> (
              (* The date takes only date characters, at most ten of them. *)
              let date_refuses text =
                t.focus = 0
                && ((not (String.for_all is_date_char text))
                   || (String.length (value t) >= 10 && t.cursor = None))
              in
              match Line_edit.typed key with
              | Some text when date_refuses text -> update t
              | _ -> (
                  match Line_edit.edit ~value:(value t) ~cursor:t.cursor key with
                  | Some (updated, cursor) when updated = value t -> update { t with cursor }
                  | Some edit -> update (edit_value t edit)
                  | None -> update t))
          | _ -> update t))
  | `End, _ ->
      let phase = match t.phase with Review _ -> Form | phase -> phase in
      Closed { t with paste = None; phase }
  | `Resize _, _ | `Mouse _, _ | `Paste `End, None -> update t

let field_text ~width_of width active cursor label text =
  let label_width = min 13 (max 0 (width / 2)) in
  let room = max 0 (width - label_width) in
  let text, caret =
    if active then O.input_text ~width_of ~width:room ~cursor ~caret:"|" text
    else (O.clip_text ~width_of room (if text = "" then "_" else text), None)
  in
  ( O.pad ~width_of label_width (tr label ^ ":") ^ text,
    Option.map (fun cell -> label_width + cell) caret )

let action_line ~width_of width t =
  let selected, labels =
    match t.phase with
    | Review review -> (Some (review_action_index review.action), [ "Publish"; "Edit"; "Cancel" ])
    | Quick _ | Form | Original _ | Enabling ->
        ( (if t.focus >= action_start t then Some (t.focus - action_start t) else None),
          [ "Preview"; "Add row"; "Drop row"; "Cancel" ] )
  in
  let label index text = (if selected = Some index then "> " else "") ^ "[" ^ tr text ^ "]" in
  let full = String.concat "  " (List.mapi label labels) in
  if width_of full <= width then full
  else
    match selected with
    | Some index -> label index (List.nth labels index)
    | None -> tr "[Preview] … [Cancel]"

(* A row inside a Record panel: the borders touch the text, as in frame_rows ~inset:0. *)
let inner_line ~width_of ~width style text =
  (style, "│" ^ O.pad ~width_of (max 0 (width - 2)) text ^ "│")

(* A panel of rows inside a Record pane, its borders touching the text. *)
let panel ~width_of ~width ~style ?bottom title rows =
  (O.panel_border ~inset:0 ~width_of ~width ~style title :: rows)
  @ [ O.panel_bottom ~width_of ~width ~style ?title:bottom () ]

let blank_inner ~width_of ~width n =
  List.init (max 0 n) (fun _ -> inner_line ~width_of ~width O.Plain "")

(* An input field's style: its caret's cell inside the border, else [otherwise]. *)
let field_style caret otherwise = match caret with Some c -> O.Input (1 + c) | None -> otherwise

(* " ▲" when rows are hidden above the shown ones, " ▼" when below. *)
let more ~start ~shown ~total =
  (if start > 0 then " ▲" else "") ^ if start + shown < total then " ▼" else ""

(* Exactly [height] rows: cut, or padded with blank ones. *)
let fit ~width_of ~width height rows =
  List.take height rows
  @ List.init (max 0 (height - List.length rows)) (fun _ -> (O.Plain, O.pad ~width_of width ""))

(* LOAM quick capture: a bounded framed modal with the footer inside the frame.
   The frame's border shifts the caret one cell to the right. *)
let quick_modal ~book ~(surface : Quick_capture.surface) ~width_of q =
  if not surface.framed then
    Quick_capture.view ~book ~width_of ~width:surface.width ~height:surface.height q
  else
    Quick_capture.view ~book ~width_of
      ~width:(max 0 (surface.width - 2))
      ~height:(max 0 (surface.height - 2))
      q
    |> List.map (fun (style, text) ->
        let style = match style with O.Input cell -> O.Input (cell + 1) | style -> style in
        inner_line ~width_of ~width:surface.width style text)
    |> panel ~width_of ~width:surface.width ~style:O.Focused_frame (tr "Record")

let original_amount_screen ~dimensions:(width, height) ~width_of t (ed : original_editor) =
  let width = max 0 width and height = max 0 height in
  let raw style text = (style, O.pad ~width_of width text) in
  let feedback = List.map (raw O.Status) (notice_lines ~dimensions:(width, height) ~width_of t) in
  let navigation =
    [
      raw O.Chrome (tr "Tab/Shift-Tab focus   [Enter] next/attach");
      raw O.Chrome (tr "Ctrl-D clear   Ctrl-O return   [Esc] cancel");
    ]
  in
  let field which label value =
    let text, caret = field_text ~width_of (width - 2) (ed.field = which) t.cursor label value in
    inner_line ~width_of ~width (field_style caret O.Plain) text
  in
  let fields =
    panel ~width_of ~width ~style:O.Focused_frame (tr "Original amount")
      [ field Original_measure "Measure" ed.measure; field Original_amount "Amount" ed.amount ]
  in
  (* What the amount means, when a panel of at least one line fits under the fields. *)
  let meaning_h = max 0 (height - 1 - List.length navigation - List.length feedback - 4) in
  let meaning =
    if meaning_h < 3 then []
    else
      let lines =
        List.concat_map
          (O.wrap_text ~width_of (max 1 (width - 4)))
          [
            tr "Merchant/card amount; not another posting.";
            tr "No FX inference or Movement Measure change.";
            tr "Attach to draft; Publish later in Preview.";
          ]
        |> List.take (meaning_h - 2)
      in
      panel ~width_of ~width ~style:O.Frame (tr "Meaning")
        (List.map (inner_line ~width_of ~width O.Chrome) lines
        @ blank_inner ~width_of ~width (meaning_h - 2 - List.length lines))
  in
  fit ~width_of ~width height
    ((raw O.Heading (tr "Record / Original amount") :: fields) @ meaning @ feedback @ navigation)

(* LOAM unresolvedEnableView: one vocabulary admission, not a Movement. *)
let enabling_screen ~width_of ~width ~height t =
  let raw style text = (style, O.pad ~width_of width text) in
  let box title lines h =
    Ui_panel.frame_rows ~inset:0 ~width_of ~width ~height:h ~focused:true ~title lines
  in
  let footer =
    (if t.notice = "" then [ raw O.Plain "" ]
     else List.map (raw O.Status) (O.wrap_text ~width_of (max 1 width) t.notice))
    @ [
        raw O.Active "[Enable unresolved recording]";
        raw O.Chrome "[Enter] enable [e/E] return";
        raw O.Chrome "[Backspace] return [Esc] hold draft";
      ]
  in
  let meaning =
    List.concat_map
      (fun text ->
        List.map (fun l -> (O.Chrome, l)) (O.wrap_text ~width_of (max 1 (width - 2)) text))
      [
        "This does not record the Movement.";
        "No Measure change or category guessing.";
        "Return to draft; Preview before Publish.";
      ]
  in
  let available = max 0 (height - List.length footer - 1 - 3) in
  let body =
    raw O.Heading "Unresolved recording / Enable"
    :: box "Household vocabulary" [ (O.Plain, "Admit ordinary Locus: suspense.") ] 3
    @ if available >= 3 then box "Not a Movement publication" meaning available else []
  in
  fit ~width_of ~width (max 0 (height - List.length footer)) body @ footer

let title t ~previewing =
  match (previewing, t.mode) with
  | true, (A.Plan_new | A.Plan_edit _) -> tr "Scheduled / Preview"
  | true, A.Actual _ -> tr "Record / Preview"
  | false, A.Plan_new -> tr "Scheduled / Create"
  | false, A.Plan_edit _ -> tr "Scheduled / Edit"
  | false, A.Actual R.New -> tr "Record / Edit"
  | false, A.Actual (R.Edit _) -> tr "Correction / Edit"
  | false, A.Actual (R.Pay _) -> tr "Scheduled / Complete"

let navigation ~width t ~previewing =
  let original = if is_plan t then "" else "  C-o original" in
  match (previewing, width < 50) with
  | false, true ->
      [
        tr "Tab field  Enter next / Preview";
        tr ("C-n/d rows  C-u remainder" ^ original ^ "  Esc draft");
      ]
  | false, false ->
      [
        tr "Tab/Shift-Tab field  Enter next / Preview";
        tr ("C-n/d rows  C-u remainder" ^ original ^ "  Esc hold draft");
      ]
  | true, true -> [ tr "↑↓ review  PgUp/Dn  Home/End"; tr "Tab action  Enter choose  Esc hold" ]
  | true, false ->
      [ tr "↑↓ review  PgUp/Dn page  Home/End"; tr "Tab action  Enter choose  Esc hold draft" ]

let review_screen ~book ~width_of ~width ~height t review ~title ~navigation =
  let raw style text = (style, O.pad ~width_of width text) in
  let feedback = notice_lines ~dimensions:(width, height) ~width_of t in
  let gate =
    if height >= 14 then
      [
        raw O.Chrome (tr "Publication gate");
        raw O.Chrome ("  " ^ tr "recheck evidence + Locus admission");
      ]
    else []
  in
  let action = if height >= 7 then [ raw O.Heading (action_line ~width_of width t) ] else [] in
  let footer = List.map (raw O.Status) feedback @ gate @ action @ navigation in
  (* The title row and the panel's two borders take three rows. *)
  let capacity = max 3 (height - List.length footer - 1) - 2 in
  let shown_capacity, lines, scroll, _ =
    review_geometry ~book ~dimensions:(width, height) ~width_of t review
  in
  let shown_capacity = min capacity shown_capacity in
  let shown =
    List.take shown_capacity (List.drop scroll lines)
    |> List.map (fun (style, text) -> inner_line ~width_of ~width style text)
  in
  let total = List.length lines in
  let bottom =
    Printf.sprintf "%d/%d lines%s"
      (min total (scroll + shown_capacity))
      total
      (more ~start:scroll ~shown:shown_capacity ~total)
  in
  let movement =
    panel ~width_of ~width ~style:O.Focused_frame ~bottom (tr "Movement / signed postings")
      (shown @ blank_inner ~width_of ~width (capacity - List.length shown))
  in
  fit ~width_of ~width height ((raw O.Heading title :: movement) @ footer)

let movement_panel ~width_of ~width t =
  let field index label value =
    let text, caret = field_text ~width_of (width - 2) (t.focus = index) t.cursor label value in
    inner_line ~width_of ~width (field_style caret O.Plain) text
  in
  let description =
    if is_plan t then
      inner_line ~width_of ~width O.Plain
        (O.pad ~width_of (min 13 (max 0 ((width - 2) / 2))) (tr "Description" ^ ":")
        ^ " " ^ tr "(not applicable)")
    else field 1 "Description" t.description
  in
  panel ~width_of ~width
    ~style:(if t.focus < 3 then O.Focused_frame else O.Frame)
    (tr "Movement")
    [
      field 0 (if date_kept t then "Date (kept)" else "Date") t.day;
      description;
      field 2 "Measure" t.measure;
    ]

(* The rows around the focused posting, two fields each. *)
let postings_panel ~width_of ~width ~height t =
  let focused = t.focus >= 3 && t.focus < action_start t in
  let cap = max 1 (max 0 (height - 3) / 2) in
  let active = if focused then (t.focus - 3) / 2 else 0 in
  let count = List.length t.rows in
  let start = min (max 0 (count - cap)) (max 0 (active - cap + 1)) in
  let field index label value otherwise =
    let text, caret = field_text ~width_of (width - 2) (t.focus = index) t.cursor label value in
    inner_line ~width_of ~width (field_style caret otherwise) text
  in
  let rows =
    List.take cap (List.drop start t.rows)
    |> List.mapi (fun i row ->
        let n = start + i in
        [
          field (3 + (2 * n)) (Ui_text.format_message "Posting %d" (n + 1)) row.locus O.Plain;
          field (4 + (2 * n)) "Amount" row.amount (if row.amount = "" then O.Plain else O.Heading);
        ])
    |> List.concat
  in
  let context =
    inner_line ~width_of ~width O.Chrome
      (O.clip_text ~width_of (width - 2)
         (Ui_text.format_message "Signed %s · decimal scale per Measure" t.measure))
  in
  let bottom =
    Printf.sprintf "%d/%d rows%s"
      (min count (start + cap))
      count
      (more ~start ~shown:cap ~total:count)
  in
  panel ~width_of ~width
    ~style:(if focused then O.Focused_frame else O.Frame)
    ~bottom (tr "Postings")
    (rows @ blank_inner ~width_of ~width (height - 3 - List.length rows) @ [ context ])

(* The admitted Loci matching the focused Locus field, around the chosen one. *)
let candidates_panel ~book ~width_of ~width ~height t =
  let focused = is_locus t in
  let cap = max 0 (height - 4) in
  let choices = candidates ~book t in
  let count = List.length choices in
  let chosen = if count = 0 then 0 else t.candidate mod count in
  let start = min (max 0 (count - cap)) (max 0 (chosen - cap + 1)) in
  let line style text =
    inner_line ~width_of ~width style (O.clip_text ~width_of (width - 2) text)
  in
  let named id = match B.label book id with "" -> id | label -> id ^ "  " ^ label in
  let lines =
    if count = 0 then [ inner_line ~width_of ~width O.Chrome (tr "No matching Locus") ]
    else
      List.take cap (List.drop start choices)
      |> List.mapi (fun i id ->
          if focused && start + i = chosen then line O.Plain ("> " ^ named id)
          else line O.Chrome ("  " ^ named id))
  in
  let help =
    if not focused then tr "Focus a Locus field"
    else if count = 0 then tr "No matching Locus"
    else
      match B.label book (List.nth choices chosen) with
      | "" -> "↑/↓ choose · Enter accept"
      | label -> "↳ " ^ label
  in
  let bottom =
    if count = 0 then "0 candidates"
    else Printf.sprintf "%d/%d%s" (chosen + 1) count (more ~start ~shown:cap ~total:count)
  in
  panel ~width_of ~width
    ~style:(if focused then O.Focused_frame else O.Frame)
    ~bottom (tr "Locus candidates")
    (lines
    @ blank_inner ~width_of ~width (height - 4 - List.length lines)
    @ [ line O.Chrome help; inner_line ~width_of ~width O.Chrome (tr "Admitted Locus only") ])

(* Every field in one scrolled panel, for a narrow or short pane. *)
let fields_panel ~book ~width_of ~width ~capacity t =
  let field style index label value =
    let text, caret = field_text ~width_of (width - 2) (t.focus = index) t.cursor label value in
    inner_line ~width_of ~width (field_style caret (if value = "" then O.Plain else style)) text
  in
  let numbered =
    (if is_plan t then
       [ (0, field O.Plain 0 "Date" t.day); (2, field O.Plain 2 "Measure" t.measure) ]
     else
       [
         (0, field O.Plain 0 (if date_kept t then "Date (kept)" else "Date") t.day);
         (1, field O.Plain 1 "Description" t.description);
         (2, field O.Plain 2 "Measure" t.measure);
       ])
    @ List.concat
        (List.mapi
           (fun i row ->
             let locus = 3 + (2 * i) and amount = 4 + (2 * i) in
             [
               (locus, field O.Plain locus (Ui_text.format_message "Posting %d" (i + 1)) row.locus);
               (amount, field O.Heading amount "Amount" row.amount);
             ])
           t.rows)
  in
  let fields = List.map snd numbered in
  let total = List.length fields in
  (* With room, the last row says which Locus the focused field would take. *)
  let field_capacity = if capacity >= 3 then capacity - 1 else capacity in
  let selected =
    match List.find_index (fun (index, _) -> index = t.focus) numbered with
    | Some i -> i
    | None -> min (max 0 (total - 1)) t.focus
  in
  let start = max 0 (min (max 0 (total - field_capacity)) (selected - field_capacity + 1)) in
  let shown = List.take field_capacity (List.drop start fields) in
  let summary =
    let choices = candidates ~book t in
    if not (is_locus t) then tr "Locus: focus a Locus field"
    else if choices = [] then tr "Locus: no matching candidate"
    else
      let id = List.nth choices (t.candidate mod List.length choices) in
      "↑/↓ Enter: " ^ match B.label book id with "" -> id | label -> id ^ "  " ^ label
  in
  let content =
    if capacity >= 3 then
      shown @ [ inner_line ~width_of ~width O.Chrome (O.clip_text ~width_of (width - 2) summary) ]
    else shown
  in
  let bottom =
    Printf.sprintf "%d/%d fields%s"
      (min total (start + field_capacity))
      total
      (more ~start ~shown:field_capacity ~total)
  in
  panel ~width_of ~width ~style:O.Focused_frame ~bottom (tr "Fields")
    (content @ blank_inner ~width_of ~width (capacity - List.length content))

(* The Movement panel over postings and candidates side by side (wide) or
   stacked; the single Fields panel when they do not fit. *)
let form_screen ~book ~width_of ~width ~height t ~title ~navigation =
  let raw style text = (style, O.pad ~width_of width text) in
  let original =
    if is_plan t then []
    else
      let summary =
        match t.original_amount with
        | None -> tr "Original amount: (none)   Ctrl-O add"
        | Some (m, q) -> tr "Original amount: " ^ B.format book m q ^ " " ^ m ^ tr "   Ctrl-O edit"
      in
      let target =
        match t.mode with A.Actual (R.Edit e) -> "Target: " ^ O.visible e.B.id ^ "   " | _ -> ""
      in
      [ raw O.Chrome (target ^ summary) ]
  in
  let action = if height >= 7 then [ raw O.Heading (action_line ~width_of width t) ] else [] in
  let footer =
    List.map (raw O.Status) (notice_lines ~dimensions:(width, height) ~width_of t)
    @ original @ action @ navigation
  in
  let room = height - List.length footer - 1 in
  let pane_height = max 0 room - 5 in
  let wide = width >= 72 in
  let body =
    if wide && pane_height >= 7 then
      let left = width * 3 / 5 in
      let right = width - left - 1 in
      movement_panel ~width_of ~width t
      @ List.map2
          (fun (left_style, left_text) (right_style, right_text) ->
            ( O.Columns (left, left_style, right_style),
              O.pad ~width_of left left_text ^ " " ^ O.pad ~width_of right right_text ))
          (postings_panel ~width_of ~width:left ~height:pane_height t)
          (candidates_panel ~book ~width_of ~width:right ~height:pane_height t)
    else if (not wide) && pane_height >= 11 then
      movement_panel ~width_of ~width t
      @ postings_panel ~width_of ~width ~height:(pane_height - 6) t
      @ candidates_panel ~book ~width_of ~width ~height:6 t
    else fields_panel ~book ~width_of ~width ~capacity:(max 3 room - 2) t
  in
  fit ~width_of ~width height ((raw O.Heading title :: body) @ footer)

let screen ?surface ~book ~dimensions:(width, height) ~width_of t =
  let width = max 0 width and height = max 0 height in
  let t = { t with notice = remainder_hint ~book t } in
  let raw style text = (style, O.pad ~width_of width text) in
  let previewing = match t.phase with Review _ -> true | _ -> false in
  let title = title t ~previewing in
  let navigation = List.map (raw O.Chrome) (navigation ~width t ~previewing) in
  match t.phase with
  | Quick q ->
      (* The quick capture is one bounded modal; the Shell places it. *)
      quick_modal ~book
        ~surface:(Option.value ~default:(Quick_capture.surface (width, height)) surface)
        ~width_of q
  | Enabling -> enabling_screen ~width_of ~width ~height t
  | (Form | Original _ | Review _) when width < 4 || height < 4 ->
      fit ~width_of ~width height (raw O.Heading title :: navigation)
  | Review review -> review_screen ~book ~width_of ~width ~height t review ~title ~navigation
  | Original ed -> original_amount_screen ~dimensions:(width, height) ~width_of t ed
  | Form -> form_screen ~book ~width_of ~width ~height t ~title ~navigation
