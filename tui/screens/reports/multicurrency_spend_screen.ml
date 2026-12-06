(* Multicurrency Spend: an explicit Actual-only window. Calendar Month, named
   boundary presets and explicit Custom dates stay independent sources; a named
   source never silently falls back. Nothing is queried before Run. *)
module Day = Bakhlo_household.Day
module O = Ui_render
module P = Report_period
module Frame = Report_frame
module Report = Multicurrency_spend_report

type kind = Calendar_month | Named of string | Custom
type focus = Start | End_field | Run

type t = {
  kind : kind;
  start_day : string;
  end_day : string;
  focus : focus;
  scroll : int;
  answer : (Bakhlo_household.Multicurrency_spend.snapshot, string) result option;
  notice : string;
  presets : (string * string list) list;
  presets_error : string; (* "" when presets are available (including none) *)
  initialized : bool;
  pending : string option; (* focus day awaiting environment resolution *)
}

let preset_file = "boundary-presets.tsv"
let config_files = [ preset_file ]
let run_prompt = "Run the window query; nothing is scanned or sorted before you run."

let create () =
  {
    kind = Calendar_month;
    start_day = "";
    end_day = "";
    focus = Run;
    scroll = 0;
    answer = None;
    notice = "";
    presets = [];
    presets_error = "";
    initialized = false;
    pending = None;
  }

let parse_presets text =
  Result.map_error
    (fun _ -> "Malformed boundary-presets.tsv; named presets are unavailable.")
    (Bakhlo_household.Period.parse text)

let load_presets (env : Screen.env) =
  match env.config preset_file with
  | Error why -> ([], "Named presets unavailable: " ^ why)
  | Ok None -> ([], "")
  | Ok (Some text) -> (
      match parse_presets text with Ok presets -> (presets, "") | Error why -> ([], why))

let windows dates =
  let rec pairs = function a :: (b :: _ as rest) -> (a, b) :: pairs rest | _ -> [] in
  pairs dates

let named_window presets name day =
  match List.assoc_opt name presets with
  | None -> None
  | Some dates -> List.find_opt (fun (a, b) -> a <= day && day < b) (windows dates)

let member_window presets name start_day end_day =
  match List.assoc_opt name presets with
  | None -> false
  | Some dates -> List.mem (start_day, end_day) (windows dates)

let month_window day =
  if not (Day.is_valid day) then None
  else
    match Day.parts day with
    | Error _ -> None
    | Ok (year, month, _) -> (
        let start_day = Printf.sprintf "%04d-%02d-01" year month in
        match Day.shift_months start_day 1 with
        | Ok end_day -> Some (start_day, end_day)
        | Error _ -> None)

let source_label t =
  match t.kind with Calendar_month -> "Calendar Month" | Named name -> name | Custom -> "Custom"

let refresh (env : Screen.env) t =
  let presets, presets_error = load_presets env in
  { t with presets; presets_error }

let revalidate t =
  match t.kind with
  | Named name
    when t.presets_error <> "" || not (member_window t.presets name t.start_day t.end_day) ->
      {
        t with
        kind = Custom;
        notice =
          Printf.sprintf
            "Preset %s no longer provides this window; the dates are retained as Custom." name;
      }
  | Calendar_month | Named _ | Custom -> t

let invalidate t = { t with answer = None; notice = ""; scroll = 0 }
let no_month = "Selected day is not a canonical real date; enter dates explicitly."

let enter env ~focus_day t =
  let t = refresh env t in
  if t.initialized then
    let t = revalidate t in
    { t with answer = None; pending = None; scroll = 0 }
  else
    let t = { t with initialized = true; pending = None; answer = None; scroll = 0 } in
    match month_window focus_day with
    | Some (start_day, end_day) ->
        { t with kind = Calendar_month; start_day; end_day; focus = Run; notice = "" }
    | None ->
        {
          t with
          focus = Run;
          notice = "The focused day is not a canonical real date; enter Start and End explicitly.";
        }

let resolve (env : Screen.env) t =
  match t.pending with
  | None -> t
  | Some focus_day -> enter env ~focus_day { t with pending = None }

let resume ~focus_day t =
  {
    t with
    pending = Some focus_day;
    answer = None;
    scroll = 0;
    focus = (if t.initialized then t.focus else Run);
  }

let window t = (t.start_day, t.end_day)

let result t =
  match t.answer with
  | Some answer -> answer
  | None -> Error (if t.notice = "" then run_prompt else t.notice)

let modal _ = false
let saved _env _geometry _result t = (t, Screen.Stay)

let reloaded env t =
  let t = refresh env t in
  let t = revalidate t in
  ({ t with answer = None; pending = None; scroll = 0 }, Screen.Stay)

let book_changed ~before:_ ~after:_ t = ({ t with answer = None; notice = ""; scroll = 0 }, "")

let query (env : Screen.env) t =
  let refuse why = ({ t with answer = None; notice = why; scroll = 0 }, Some why) in
  match t.kind with
  | Named _ when t.presets_error <> "" -> refuse t.presets_error
  | Named name when not (member_window t.presets name t.start_day t.end_day) ->
      refuse
        (Printf.sprintf
           "Preset %s has no window with these dates; edit the dates, press m, or switch source."
           name)
  | Calendar_month | Named _ | Custom -> (
      if not (Day.is_valid t.start_day && Day.is_valid t.end_day && t.start_day < t.end_day) then
        refuse "Enter canonical real Start and End dates, with Start earlier than End (exclusive)."
      else
        match
          Bakhlo_household.Multicurrency_spend.compute env.book ~start:t.start_day ~stop:t.end_day
        with
        | Ok snapshot -> ({ t with answer = Some (Ok snapshot); notice = ""; scroll = 0 }, None)
        | Error refusal ->
            let why = Bakhlo_household.Multicurrency_spend.message refusal in
            ({ t with answer = Some (Error why); notice = why; scroll = 0 }, Some why))

(* The window a source names for today, or why it names none. Custom keeps the
   typed dates. *)
let source_window (env : Screen.env) t = function
  | Calendar_month -> (month_window env.today, no_month)
  | Named name ->
      ( named_window t.presets name env.today,
        Printf.sprintf
          "Preset %s has no adjacent window containing %s; Run is blocked until the dates are \
           edited, m is pressed, or the source changes."
          name env.today )
  | Custom -> (Some (t.start_day, t.end_day), "")

let apply_source env kind t =
  let t = { t with kind; answer = None; scroll = 0 } in
  match source_window env t kind with
  | Some (start_day, end_day), _ -> { t with start_day; end_day; notice = "" }
  | None, why -> { t with notice = why }

let cycle_source (env : Screen.env) delta t =
  if t.presets_error <> "" then
    ({ t with answer = None; notice = t.presets_error }, Screen.Message t.presets_error)
  else
    let names = List.map fst t.presets in
    let count = 1 + List.length names in
    let current =
      match t.kind with
      | Calendar_month -> Some 0
      | Named name -> Option.map (fun index -> index + 1) (List.find_index (( = ) name) names)
      | Custom -> None
    in
    let index =
      match current with
      | Some index -> (index + delta + count) mod count
      | None -> if delta > 0 then 0 else count - 1
    in
    let kind = if index = 0 then Calendar_month else Named (List.nth names (index - 1)) in
    (apply_source env kind t, Screen.Stay)

let edit t value =
  {
    t with
    kind = Custom;
    start_day = (if t.focus = Start then value else t.start_day);
    end_day = (if t.focus = End_field then value else t.end_day);
    answer = None;
    notice = "";
    scroll = 0;
  }

let shift_month (env : Screen.env) delta t =
  let ( let* ) = Result.bind in
  let base =
    if Day.is_valid t.start_day then t.start_day
    else match month_window env.today with Some (start_day, _) -> start_day | None -> ""
  in
  let shifted =
    let* start_day = Day.shift_months base delta in
    let* end_day = Day.shift_months start_day 1 in
    Ok (start_day, end_day)
  in
  match shifted with
  | Error why -> ({ t with answer = None; notice = why }, Screen.Message why)
  | Ok (start_day, end_day) ->
      (invalidate { t with kind = Calendar_month; start_day; end_day }, Screen.Stay)

let capacity (geometry : Screen.geometry) =
  max 0 (snd geometry.content - if snd geometry.content < 6 then 3 else 4)

let body (env : Screen.env) (geometry : Screen.geometry) t =
  let width, _ = geometry.content in
  let width_of = geometry.width_of in
  let disclaimer =
    [
      (O.Chrome, "No exchange rate, conversion or home-currency total is inferred.");
      (O.Chrome, "Retained Actual entries only; not a Trip report and not Scheduled spending.");
    ]
    @ if t.presets_error = "" then [] else [ (O.Status, t.presets_error) ]
  in
  let status =
    match result t with
    | Ok snapshot -> Report.render_lines ~book:env.book snapshot
    | Error why when t.answer = None && t.notice = "" -> [ (O.Chrome, why) ]
    | Error why -> [ (O.Status, "Multicurrency Spend unavailable: " ^ why) ]
  in
  let rows = List.concat_map (Frame.wrapped ~width_of width) (disclaimer @ status) in
  let total = List.length rows + 1 in
  let cap = capacity geometry in
  let first = min total (t.scroll + 1) in
  let last = min total (t.scroll + cap) in
  let scroll_note =
    Frame.wrapped ~width_of width
      (O.Chrome, Printf.sprintf "Scroll %d..%d of %d (j/k, PgUp/PgDn)" first last total)
  in
  scroll_note @ rows

(* Tab goes Start, End, Run and round; Shift-Tab is two steps of it. *)
let next = function Start -> End_field | End_field -> Run | Run -> Start

let handle env geometry t input =
  let t = resolve env t in
  let clear_feedback t = (t, Screen.Message "") in
  (* Scrolling is the reports' one model (Report_frame), g/G included. *)
  match Frame.scroll_move input with
  | Some move ->
      let count = List.length (body env geometry t) in
      let scroll = Frame.scrolled ~count ~capacity:(capacity geometry) t.scroll move in
      ({ t with scroll }, Screen.Stay)
  | None -> (
      match P.lowercase input with
      | Some ((`Escape | `ASCII 'q'), []) -> (t, Screen.Home)
      | Some (`ASCII ' ', []) -> (t, Screen.Commands)
      | Some (`Tab, []) -> clear_feedback { t with focus = next t.focus; scroll = 0 }
      | Some (`Tab, [ `Shift ]) -> clear_feedback { t with focus = next (next t.focus); scroll = 0 }
      | Some (`Enter, []) -> (
          match t.focus with
          | Start -> clear_feedback { t with focus = End_field; scroll = 0 }
          | End_field -> clear_feedback { t with focus = Run; scroll = 0 }
          | Run -> (
              let next, why = query env t in
              match why with None -> clear_feedback next | Some why -> (next, Screen.Message why)))
      | Some (`ASCII '[', []) -> cycle_source env (-1) t
      | Some (`ASCII ']', []) -> cycle_source env 1 t
      | Some (`ASCII 'm', []) -> (
          match month_window env.today with
          | Some (start_day, end_day) ->
              clear_feedback
                { (invalidate t) with kind = Calendar_month; start_day; end_day; focus = Run }
          | None -> ({ t with answer = None; notice = no_month }, Screen.Message no_month))
      | Some (`Arrow `Left, []) when t.kind = Calendar_month -> shift_month env (-1) t
      | Some (`Arrow `Right, []) when t.kind = Calendar_month -> shift_month env 1 t
      | _ when t.focus = Start || t.focus = End_field -> (
          let value = if t.focus = Start then t.start_day else t.end_day in
          match input with
          | `Key (key, []) -> (
              match Line_edit.at_end value key with
              | Some typed -> clear_feedback (edit t typed)
              | None -> (t, Screen.Ignored))
          | _ -> (t, Screen.Ignored))
      | _ -> (t, Screen.Ignored))

let view env (geometry : Screen.geometry) t =
  let t = resolve env t in
  let width, height = geometry.content in
  let width_of = geometry.width_of in
  let compact = height < 6 in
  let date_row label focus value =
    Frame.input_row ~width_of ~width ~focused:(t.focus = focus) label value
  in
  let start_row = date_row "Start (inclusive): " Start t.start_day in
  let end_row = date_row "End (exclusive): " End_field t.end_day in
  let run_row = ((if t.focus = Run then O.Active else O.Plain), "[Run]") in
  let fixed =
    (if compact then [] else [ (O.Chrome, "Window source: " ^ source_label t) ])
    @ [ start_row; end_row; run_row ]
  in
  let fixed =
    List.map (fun (style, text) -> (style, O.clip_text ~width_of (max 0 width) text)) fixed
  in
  let all = body env geometry t in
  let count = List.length all in
  let pane = Ui_panel.window ~capacity:(capacity geometry) ~count ~scroll:t.scroll ~selected:None in
  let visible = Ui_panel.shown ~start:pane.start ~capacity:pane.capacity all in
  let rows = List.take (max 0 height) (fixed @ visible) in
  (* The caret's row counts the source line above the dates. *)
  let cursor =
    let header = max 0 (snd geometry.body - snd geometry.content) in
    let above = if compact then 0 else 1 in
    match (t.focus, start_row, end_row) with
    | Start, (O.Input column, _), _ -> Some (column, header + above)
    | End_field, _, (O.Input column, _) -> Some (column, header + above + 1)
    | _ -> None
  in
  {
    Screen.title = "Reports / Multicurrency Spend";
    subtitle =
      Text
        (if compact then "Source: " ^ source_label t
         else "Read-only Actual lens; distinct Measures are never converted.");
    rows = lazy rows;
    footer =
      (if width >= 70 then
         [
           "Start/End date  Tab/Shift-Tab focus  Enter next/run  Backspace delete  [ ] source";
           "m selected month  j/k scroll  PgUp/Dn page  Home/End  Space Commands  q/Esc Home";
         ]
       else if width >= 48 then
         [
           "[ ] source  m month  Tab focus  Enter next/run  Bksp";
           "j/k PgUp/Dn Space Commands q/Esc Home";
         ]
       else [ "Tab Enter [ ] m  j/k"; "SPC menu  q/Esc" ])
      |> List.map (O.clip_text ~width_of (max 0 width));
    overlay = None;
    cursor;
  }
