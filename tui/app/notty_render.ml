(* Notty painting of the Shell: styled rows to Notty images. Pure; the terminal
   loop is Notty_terminal. *)
module A = Notty.A
module I = Notty.I
module C = Shell_state
module R = Shell_view
module P = Ui_preferences

(* Notty refuses control characters and malformed UTF-8. User text is shown, not
   dropped: a tab as \t, ESC as \027, a broken byte as U+FFFD. *)
let escape_control = function
  | 8 -> "\\b"
  | 9 -> "\\t"
  | 10 -> "\\n"
  | 13 -> "\\r"
  | code -> Printf.sprintf "\\%03d" code

let printable text =
  let buffer = Buffer.create (String.length text) in
  Uutf.String.fold_utf_8
    (fun () _ -> function
      | `Uchar c ->
          let code = Uchar.to_int c in
          if code < 32 || (code >= 127 && code < 160) then
            Buffer.add_string buffer (escape_control code)
          else Uutf.Buffer.add_utf_8 buffer c
      | `Malformed _ -> Uutf.Buffer.add_utf_8 buffer Uutf.u_rep)
    () text;
  Buffer.contents buffer

let text ?(attr = A.empty) s = I.string attr (printable s)
let width_of s = I.width (text s)

let fit width height image =
  let image =
    I.crop ~r:(max 0 (I.width image - width)) ~b:(max 0 (I.height image - height)) image
  in
  I.pad ~r:(max 0 (width - I.width image)) ~b:(max 0 (height - I.height image)) image

let sixteen =
  A.
    [|
      black; red; green; yellow; blue; magenta; cyan; white;
      lightblack; lightred; lightgreen; lightyellow; lightblue; lightmagenta; lightcyan; lightwhite;
    |]
[@@ocamlformat "disable"]

(* The 256 indexed colours: 16 named, then a 6x6x6 cube (16 + 36r + 6g + b), then 24 grays. *)
let xterm index =
  if index < 16 then sixteen.(index)
  else if index >= 232 then A.gray (index - 232)
  else
    let cube = index - 16 in
    A.rgb ~r:(cube / 36) ~g:(cube / 6 mod 6) ~b:(cube mod 6)

let color (c : P.color) = xterm c.index
let ( ++ ) = A.( ++ )
let fg c = A.fg (color c)
let bg c = A.bg (color c)
let bold = A.st A.bold
let active = A.(fg cyan ++ st reverse ++ st bold)

(* The chart series colours: the terminal's own ANSI slots in the Terminal
   theme, the theme's indexed palette otherwise. User choices (2026-10-24):
   cyan reads close to blue, so it is the last slot, and red stands out too
   much, so the third is yellow as in LOAM; the three default Trend series are
   blue, magenta and yellow. No green, which would pair with cyan. The Bakhlo
   themes keep their tuned indexed colours. A further series stays in the plain
   foreground and keeps its marker glyph, so the chart still reads in
   monochrome. *)
let terminal_series = [ A.blue; A.magenta; A.yellow; A.cyan ]

let series_attributes theme index =
  match P.palette theme with
  | None -> (
      match List.nth_opt terminal_series index with Some color -> A.fg color | None -> A.empty)
  | Some palette -> (
      match List.nth_opt (Array.to_list palette.P.series) index with
      | Some color -> fg color
      | None -> fg palette.foreground ++ bg palette.background)

let attributes theme style =
  match P.palette theme with
  | None -> (
      match style with
      | C.Plain | C.Bonsai | C.Entrance | C.Columns _ | C.Input _ -> A.empty
      | C.Active | C.Panel_active -> active
      | C.Focused_frame -> A.(fg cyan ++ st bold)
      | C.Heading | C.Status | C.Panel_heading -> bold
      | C.Panel | C.Chrome | C.Frame -> A.empty
      | C.Series index -> series_attributes theme index
      | C.Spans _ -> A.empty)
  | Some palette -> (
      match style with
      | C.Plain | C.Bonsai | C.Entrance | C.Columns _ | C.Input _ ->
          fg palette.foreground ++ bg palette.background
      | C.Active -> fg palette.selected_foreground ++ bg palette.selected_background ++ bold
      | C.Heading -> fg palette.foreground ++ bg palette.background ++ bold
      | C.Chrome | C.Frame -> fg palette.heading ++ bg palette.background
      | C.Focused_frame -> fg palette.accent ++ bg palette.panel_background
      | C.Status -> fg palette.status ++ bg palette.background ++ bold
      | C.Panel -> fg palette.panel_foreground ++ bg palette.panel_background
      | C.Panel_heading -> fg palette.panel_foreground ++ bg palette.panel_background ++ bold
      | C.Panel_active -> fg palette.selected_foreground ++ bg palette.selected_background ++ bold
      | C.Series index -> series_attributes theme index
      | C.Spans _ -> fg palette.foreground ++ bg palette.background)

(* An editor's border says what it will do: create, change or cancel. The ANSI
   slots follow the terminal's own light or dark palette. *)
let border_attributes theme intent =
  match theme with
  | P.Terminal -> (
      match intent with `Create -> A.fg A.cyan | `Change -> A.fg A.yellow | `Cancel -> A.fg A.red)
  | P.Bakhlo_light ->
      A.fg (xterm (match intent with `Create -> 31 | `Change -> 136 | `Cancel -> 131))
  | P.Bakhlo_dark ->
      A.fg (xterm (match intent with `Create -> 67 | `Change -> 179 | `Cancel -> 174))

(* "財布" -> ["財"; "布"] *)
let glyphs row =
  Uutf.String.fold_utf_8
    (fun xs _ -> function `Uchar c -> Ui_render.utf8 c :: xs | `Malformed _ -> xs)
    [] row
  |> List.rev

(* A Columns row split after its left pane's cells and the one cell between:
   [panes 4 "財布 x"] is ("財布", "x"). *)
let panes left_width row =
  let split = ref 0 and cells = ref 0 in
  Uutf.String.fold_utf_8
    (fun () offset -> function
      | `Uchar c when !cells < left_width ->
          let glyph = Ui_render.utf8 c in
          cells := !cells + width_of glyph;
          split := offset + String.length glyph
      | `Uchar _ | `Malformed _ -> ())
    () row;
  let right = min (String.length row) (!split + 1) in
  (String.sub row 0 !split, String.sub row right (String.length row - right))

(* Each glyph of a row with its attributes, left to right: a frame's edges in the
   border colour, the caret as Active, a bonsai leaf green, a Home entrance key
   cyan, every other cell in its row's style (or its span's). Borders are not part
   of the input highlight. No presentation glyph takes part in navigation,
   accounting or publication. *)
let painted ?border theme style row =
  let bonsai = style = C.Bonsai and entrance = style = C.Entrance in
  let caret = match style with C.Input caret -> caret | _ -> -1 in
  let edge =
    match border with
    | Some intent -> border_attributes theme intent
    | None -> attributes theme (if style = C.Focused_frame then C.Focused_frame else C.Frame)
  in
  let framed = String.starts_with ~prefix:"│" row && String.ends_with ~suffix:"│" row in
  let ruled = String.starts_with ~prefix:"╭" row || String.starts_with ~prefix:"╰" row in
  let last = width_of row - 1 in
  let on_edge cell glyph =
    (framed && (cell = 0 || cell = last))
    || (ruled && match glyph with "─" | "╭" | "╮" | "╰" | "╯" -> true | _ -> false)
  in
  (* A span's width is measured once per row, not once per cell. *)
  let style_at =
    match style with
    | C.Spans spans ->
        let styles =
          Array.of_list
            (List.concat_map
               (fun (style, text) -> List.init (width_of text) (fun _ -> style))
               spans)
        in
        fun cell -> if cell < Array.length styles then styles.(cell) else C.Plain
    | C.Frame | C.Focused_frame -> fun _ -> C.Chrome
    | C.Input _ | C.Bonsai | C.Entrance -> fun _ -> C.Plain
    | style -> fun _ -> style
  in
  let rec paint cell = function
    | ((":" | ";") as leaf) :: rest when bonsai -> (A.fg A.green, leaf) :: paint (cell + 1) rest
    | (("r" | "s" | "a" | "b" | "d") as key) :: " " :: rest
      when entrance && (cell = 0 || row.[cell - 1] = ' ') ->
        (A.(fg cyan ++ st bold), key) :: paint (cell + 1) (" " :: rest)
    | glyph :: rest ->
        let attr =
          if on_edge cell glyph then edge
          else if cell = caret then attributes theme C.Active
          else attributes theme (style_at cell)
        in
        (attr, glyph) :: paint (cell + width_of glyph) rest
    | [] -> []
  in
  paint 0 (glyphs row)

(* Neighbouring glyphs with the same attributes make one run. *)
let runs painted =
  List.fold_left
    (fun runs (attr, glyph) ->
      match runs with
      | (previous, content) :: rest when A.equal previous attr ->
          (previous, content ^ glyph) :: rest
      | _ -> (attr, glyph) :: runs)
    [] painted
  |> List.rev

(* Styled rows to an image. [base] is the colour every run starts from (the
   theme's page or panel colours), so a run's own attributes only add to it. *)
let rec line ?border ~base theme (style, row) =
  let text ?(attr = A.empty) s = text ~attr:A.(base ++ attr) s in
  match style with
  | C.Columns (left_width, left_style, right_style) ->
      let left, right = panes left_width row in
      I.hcat
        [
          line ?border ~base theme (left_style, left);
          text " ";
          line ?border ~base theme (right_style, right);
        ]
  | _ -> (
      match runs (painted ?border theme style row) with
      | [] -> text " " (* Empty content is still a physical terminal row. *)
      | runs -> I.hcat (List.map (fun (attr, s) -> text ~attr s) runs))

let lines ?border ?(base = A.empty) theme rows = I.vcat (List.map (line ?border ~base theme) rows)

(* Theme colours under every run, with a solid backdrop of the same colours. *)
let page_colors theme = Option.map (fun p -> fg p.P.foreground ++ bg p.background) (P.palette theme)

let panel_colors theme =
  Option.map (fun p -> fg p.P.panel_foreground ++ bg p.panel_background) (P.palette theme)

let backdrop colors image =
  match colors with
  | None -> image
  | Some attr -> I.(image </> char attr ' ' (width image) (height image))

let overlay_screen dimensions state = R.overlay_screen ~dimensions ~width_of state

let editor_border state =
  if state.C.record_visible then Option.map Record_session.border_intent state.C.record else None

let base_view ((width, height) as dimensions) theme state =
  let border = if overlay_screen dimensions state = None then editor_border state else None in
  let colors = page_colors theme in
  R.screen ~width_of dimensions state
  |> lines ?border ?base:colors theme |> fit width height |> backdrop colors

let overlay_view dimensions theme state =
  match R.resolve_overlay ~dimensions ~width_of state with
  | None -> None
  | Some frame ->
      let colors = panel_colors theme in
      let pane = lines ?border:(editor_border state) ?base:colors theme frame.rows in
      Some (I.pad ~l:frame.origin_x ~t:frame.origin_y (backdrop colors pane))

let render ((width, height) as dimensions) state =
  let base = base_view dimensions state.C.theme state in
  match overlay_view dimensions state.C.theme state with
  | None -> base
  | Some overlay -> fit width height I.(overlay </> base)

(* Notty's events already have the Shell's shape; resize is a repaint, not input. *)
let input_of_event : Notty.Unescape.event -> C.input = function
  | `Key key -> `Key key
  | `Paste marker -> `Paste marker
  | `Mouse _ -> `Mouse ()
