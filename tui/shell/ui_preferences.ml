(* UI-only preferences. Never part of household data or accounting authority. *)

type theme = Terminal | Bakhlo_light | Bakhlo_dark

let all_themes = [ Terminal; Bakhlo_light; Bakhlo_dark ]

let theme_id = function
  | Terminal -> "terminal"
  | Bakhlo_light -> "bakhlo-light"
  | Bakhlo_dark -> "bakhlo-dark"

let theme_label = function
  | Terminal -> "Terminal (follow terminal colors)"
  | Bakhlo_light -> "Bakhlo Light (original)"
  | Bakhlo_dark -> "Bakhlo Dark (original)"

let theme_of_id = function
  | "terminal" -> Some Terminal
  | "bakhlo-light" -> Some Bakhlo_light
  | "bakhlo-dark" -> Some Bakhlo_dark
  | _ -> None

(* Use fixed xterm entries 16..255, not user-customizable ANSI colors 0..15.
   macOS Terminal supports these but not the 24-bit SGR used by the first draft.
   Keep canonical RGB here as well, for readable swatches and contrast checks. *)
type color = { index : int; r : int; g : int; b : int }

type palette = {
  foreground : color;
  background : color;
  accent : color;
  heading : color;
  status : color;
  panel_foreground : color;
  panel_background : color;
  selected_foreground : color;
  selected_background : color;
  series : color array;
      (** The chart series colours, in slot order. At most four distinct hues;
      a further series keeps the plain foreground and its marker glyph. *)
}

let xterm_color index =
  if index < 16 || index > 255 then invalid_arg "fixed-xterm-color-required";
  if index >= 232 then
    let channel = 8 + (10 * (index - 232)) in
    { index; r = channel; g = channel; b = channel }
  else
    let levels = [| 0; 95; 135; 175; 215; 255 |] in
    let cube = index - 16 in
    { index; r = levels.(cube / 36); g = levels.(cube / 6 mod 6); b = levels.(cube mod 6) }

let palette = function
  | Terminal -> None
  | Bakhlo_light ->
      Some
        {
          foreground = xterm_color 237;
          (* #3a3a3a *)
          background = xterm_color 255;
          (* #eeeeee *)
          accent = xterm_color 25;
          (* #005faf *)
          heading = xterm_color 242;
          (* #6c6c6c *)
          status = xterm_color 237;
          (* #3a3a3a *)
          panel_foreground = xterm_color 237;
          (* #3a3a3a *)
          panel_background = xterm_color 255;
          (* #eeeeee *)
          selected_foreground = xterm_color 231;
          (* #ffffff *)
          selected_background = xterm_color 25;
          (* #005faf *)
          series =
            [|
              xterm_color 25;
              (* #005faf blue *)
              xterm_color 90;
              (* #870087 magenta *)
              xterm_color 130;
              (* #af5f00 brown *)
              xterm_color 30;
              (* #008787 teal *)
            |];
        }
  | Bakhlo_dark ->
      Some
        {
          foreground = xterm_color 252;
          (* #d0d0d0 *)
          background = xterm_color 234;
          (* #1c1c1c *)
          accent = xterm_color 75;
          (* #5fafff *)
          heading = xterm_color 245;
          (* #8a8a8a *)
          status = xterm_color 252;
          (* #d0d0d0 *)
          panel_foreground = xterm_color 252;
          (* #d0d0d0 *)
          panel_background = xterm_color 234;
          (* #1c1c1c *)
          selected_foreground = xterm_color 231;
          (* #ffffff *)
          selected_background = xterm_color 25;
          (* #005faf *)
          series =
            [|
              xterm_color 75;
              (* #5fafff blue *)
              xterm_color 170;
              (* #d75fd7 magenta *)
              xterm_color 179;
              (* #d7af5f sand *)
              xterm_color 80;
              (* #5fd7d7 cyan *)
            |];
        }

(* $BAKHLO_CONFIG_HOME, else $XDG_CONFIG_HOME/bakhlo, else ~/.config/bakhlo; an
   empty variable counts as unset. *)
let home_from_environment ~bakhlo ~xdg ~home =
  let set = function Some "" | None -> None | path -> path in
  match (set bakhlo, set xdg, set home) with
  | Some path, _, _ -> Some path
  | None, Some path, _ -> Some (Filename.concat path "bakhlo")
  | None, None, Some path -> Some (Filename.concat (Filename.concat path ".config") "bakhlo")
  | None, None, None -> None

let configured_home explicit =
  match explicit with
  | Some path when path <> "" -> Some path
  | Some _ -> None
  | None ->
      home_from_environment
        ~bakhlo:(Sys.getenv_opt "BAKHLO_CONFIG_HOME")
        ~xdg:(Sys.getenv_opt "XDG_CONFIG_HOME")
        ~home:(Sys.getenv_opt "HOME")

let path ?config_home () =
  Option.map (fun home -> Filename.concat home "ui-theme") (configured_home config_home)

let load_theme ?config_home () =
  match path ?config_home () with
  | None -> Terminal
  | Some filename -> (
      try
        (* Bound malformed input and never block on a non-regular config file. *)
        let descriptor =
          Unix.openfile filename [ Unix.O_RDONLY; Unix.O_NONBLOCK; Unix.O_CLOEXEC ] 0
        in
        let channel = Unix.in_channel_of_descr descriptor in
        Fun.protect
          ~finally:(fun () -> close_in_noerr channel)
          (fun () ->
            let stat = Unix.fstat descriptor in
            if stat.st_kind <> Unix.S_REG || stat.st_size > 32 then Terminal
            else
              let text = really_input_string channel stat.st_size in
              let at_end =
                try
                  ignore (input_char channel);
                  false
                with End_of_file -> true
              in
              if not at_end then Terminal
              else
                match String.split_on_char '\n' text with
                | [ line ] | [ line; "" ] ->
                    Option.value ~default:Terminal (theme_of_id (String.trim line))
                | _ -> Terminal)
      with Unix.Unix_error _ | Sys_error _ | End_of_file -> Terminal)

let rec ensure_directory path =
  if path = "" || path = "." || path = Filename.dirname path || Sys.file_exists path then ()
  else (
    ensure_directory (Filename.dirname path);
    try Unix.mkdir path 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())

let save_theme ?config_home theme =
  match configured_home config_home with
  | None -> Error "ui-config-home-unavailable"
  | Some home -> (
      (* Written to a temporary file, synced, then renamed over ui-theme; a failure
         leaves no temporary file behind. *)
      let failed = Error "ui-theme-save-failed" in
      match
        ensure_directory home;
        Filename.open_temp_file ~mode:[ Open_binary ] ~perms:0o600 ~temp_dir:home "ui-theme-" ".tmp"
      with
      | exception (Unix.Unix_error _ | Sys_error _) -> failed
      | temp_path, channel -> (
          try
            (try
               output_string channel (theme_id theme ^ "\n");
               flush channel;
               Unix.fsync (Unix.descr_of_out_channel channel);
               close_out channel
             with exn ->
               close_out_noerr channel;
               raise exn);
            Unix.rename temp_path (Filename.concat home "ui-theme");
            Ok ()
          with Unix.Unix_error _ | Sys_error _ ->
            (try Unix.unlink temp_path with Unix.Unix_error _ -> ());
            failed))
