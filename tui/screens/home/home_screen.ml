open Ui_render

let tr = Ui_text.tr

let bonsai =
  [
    "               .:;;;:.";
    "          .:;;;;;::;;;;:.";
    "       .:;;;:. '\\|/ '::;'";
    "   .:;;;;;;:..  |";
    "    '::;;::'\\   /";
    "            \\_/";
    "            / \\";
    "      .----/---\\----.";
    "       \\___________/";
  ]

let entrances =
  [ ("r", "Record"); ("s", "Scheduled"); ("a", "Actual"); ("b", "Balances"); ("d", "Daily Pace") ]

(* The tree, the name, today and the entrances, a third of the way down. Each part
   drops to its short form as the terminal shrinks. *)
let lines ~width ~height ~width_of ~today =
  let height = max 0 height in
  let blank = (Plain, "") in
  let row style text =
    let pad = max 0 ((width - width_of text) / 2) in
    (style, clip_text ~width_of (max 0 width) (String.make pad ' ' ^ text))
  in
  let tree =
    if width >= 32 && height >= 20 then
      List.mapi (fun i line -> row (if i >= 7 then Chrome else Bonsai) line) bonsai @ [ blank ]
    else []
  in
  let date = if height >= 13 then [ blank; row Status today; blank ] else [ row Status today ] in
  let menu =
    if height >= 8 then
      List.map
        (fun (key, label) -> row Entrance (Printf.sprintf "  %s   %-14s" key (tr label)))
        entrances
    else
      List.map (row Entrance)
        [ "r Record     s Scheduled"; "a Actual     b Balances"; "d Daily Pace" ]
  in
  let body = tree @ [ row Heading "bakhlo" ] @ date @ menu in
  let top = max 0 ((height - List.length body) / 3) in
  List.init height (fun i ->
      if i < top then blank else Option.value (List.nth_opt body (i - top)) ~default:blank)

type t = unit

let create () = ()

let handle (_ : Screen.env) (_ : Screen.geometry) t input =
  ( t,
    match Ui_input.key_ignoring_case input with
    | Some ((`Escape | `ASCII 'q'), []) -> Screen.Quit
    | Some ((`Enter | `ASCII 'a'), []) -> Screen.Open_route Screen.Actual
    | Some (`ASCII 's', []) -> Screen.Open_route Screen.Scheduled
    | Some (`ASCII 'b', []) -> Screen.Open_route Screen.Balances
    | Some (`ASCII 'd', []) -> Screen.Open_route Screen.Daily_pace
    | Some (`ASCII 'i', []) -> Screen.Open_route Screen.Attention
    | Some (`ASCII 'o', []) -> Screen.Open_observe
    | Some (`ASCII ('r' | 'n'), []) -> Screen.New_record
    | _ -> Screen.Ignored )

let view (env : Screen.env) (geometry : Screen.geometry) () =
  let width, height = geometry.body in
  let badge = Attention_data.badge (Attention_data.summarize ~today:env.today env.attention) in
  {
    Screen.title = tr "Home";
    subtitle = Screen.Default;
    rows = lazy (lines ~width ~height ~width_of:geometry.width_of ~today:env.today);
    footer = [ " [Enter] actual   [i] attention" ^ badge; " [Space] commands   [q] quit" ];
    overlay = None;
    cursor = None;
  }
