(* Notty terminal loop: the Shell driven by Notty_unix, painted by Notty_render. *)
module Term = Notty_unix.Term
module C = Shell_state
module H = Shell_input
module R = Shell_view
module F = Book_file
module P = Ui_preferences
module N = Notty_render

(* What the terminal shows: its size, each row as the bytes that drew it, the cursor. *)
type shown = { size : int * int; rows : string array; cursor : (int * int) option }

(* Only the rows that differ from the screen are sent, as a full-screen editor does:
   Notty would redraw every row for each key (8-9 KB at 174x43), and the terminal
   then redraws every line. A frame is wrapped in synchronized output (DEC mode
   2026), which a terminal shows only once complete and one without the mode
   ignores. With Notty's dumb capability (TERM unset, empty or dumb) the frame goes
   through Notty whole, as before. *)
let ansi = match Sys.getenv_opt "TERM" with None | Some ("" | "dumb") -> false | Some _ -> true
let write text = ignore (Unix.write_substring Unix.stdout text 0 (String.length text))

let rows_of (width, height) image =
  Array.init height (fun y ->
      let row = Buffer.create 256 in
      Notty.Render.to_buffer row Notty.Cap.ansi (0, y) (width, 1) image;
      Buffer.contents row)

(* The bytes that bring the screen [before] to [rows] at [size]: each changed row,
   placed at its start. All rows after a resize or before the first frame. *)
let changed_rows ~before size rows =
  let frame = Buffer.create 16384 in
  Array.iteri
    (fun y row ->
      match before with
      | Some before when before.size = size && before.rows.(y) = row -> ()
      | _ -> Printf.bprintf frame "\027[%d;1H%s" (y + 1) row)
    rows;
  Buffer.contents frame

let show term ~before (size, image, cursor) =
  if not ansi then (
    Term.image term image;
    Term.cursor term cursor;
    None)
  else
    let rows = rows_of size image in
    let frame = changed_rows ~before size rows in
    let moved = match before with Some before -> before.cursor <> cursor | None -> true in
    if frame <> "" || moved then (
      write "\027[?2026h\027[?25l";
      Fun.protect
        ~finally:(fun () -> write "\027[?2026l")
        (fun () ->
          write frame;
          Term.cursor term cursor));
    Some { size; rows; cursor }

(* stty on the terminal, its output, or [None] when it cannot run or refuses. *)
let stty args =
  match Unix.pipe ~cloexec:true () with
  | exception Unix.Unix_error _ -> None
  | output, input -> (
      let quiet = Unix.openfile "/dev/null" [ Unix.O_WRONLY; Unix.O_CLOEXEC ] 0 in
      let started =
        Fun.protect
          ~finally:(fun () ->
            Unix.close input;
            Unix.close quiet)
          (fun () ->
            try
              Some
                (Unix.create_process "/bin/stty"
                   (Array.of_list ("stty" :: args))
                   Unix.stdin input quiet)
            with Unix.Unix_error _ -> None)
      in
      let text = In_channel.input_all (Unix.in_channel_of_descr output) in
      Unix.close output;
      match started with
      | None -> None
      | Some pid -> (
          match Unix.waitpid [] pid with _, Unix.WEXITED 0 -> Some (String.trim text) | _ -> None))

(* macOS gives Ctrl-O to the terminal driver (VDISCARD) while IEXTEN is on, which
   Notty leaves set, so the Record's Ctrl-O would never arrive. The session unsets
   it and afterwards restores the exact previous settings. Without a terminal or
   stty nothing changes. *)
let with_ctrl_o f =
  match if Unix.isatty Unix.stdin then stty [ "-g" ] else None with
  | None -> f ()
  | Some saved ->
      ignore (stty [ "discard"; "undef" ]);
      Fun.protect ~finally:(fun () -> ignore (stty [ saved ])) f

(* One terminal session: paint, wait for an event, let [step] decide. Every event
   reads the current terminal size, so a resize and a key never use stale geometry.
   A key that changes nothing sends nothing; a resize redraws every row. *)
let terminal_loop ~paint ~step initial =
  with_ctrl_o @@ fun () ->
  let term = Term.create ~dispose:true ~mouse:false ~bpaste:true () in
  let shown = ref None in
  let rec loop state =
    let dimensions = Term.size term in
    let image, cursor = paint dimensions state in
    shown := show term ~before:!shown (dimensions, image, cursor);
    match Term.event term with
    | `End -> state
    | `Resize _ ->
        shown := None;
        loop state
    | #Notty.Unescape.event as event -> (
        match step (Term.size term) state (N.input_of_event event) with
        | Some next -> loop next
        | None -> state)
  in
  Fun.protect
    ~finally:(fun () -> Term.release term)
    (fun () ->
      (* Keys queued during launch must not reach Home and navigate away from it. *)
      if Unix.isatty Unix.stdin then Unix.tcflush Unix.stdin Unix.TCIFLUSH;
      loop initial)

let run_shell session =
  ignore
    (terminal_loop
       ~paint:(fun dimensions state ->
         (N.render dimensions state, R.cursor_position ~width_of:N.width_of dimensions state))
       ~step:(fun dimensions state input -> H.handle ~dimensions ~width_of:N.width_of state input)
       (C.initial session))

let interactive () = Unix.isatty Unix.stdin && Unix.isatty Unix.stdout

(* A refusal or file error as the first-run screen shows it: "Permission denied". *)
let tried f =
  try Ok (f ()) with
  | F.Refused why | Sys_error why -> Error why
  | Unix.Unix_error (error, _, _) -> Error (Unix.error_message error)

(* The first-run screen: a new book, or [None] when it was cancelled or refused. *)
let start_first_run path read_error =
  F.require (interactive ()) "interactive-tty-required";
  let created = ref None in
  let step dimensions state input =
    match First_run.handle state input with
    | First_run.Continue next -> Some next
    | First_run.Cancel -> None
    | First_run.Create _ when not (First_run.ready_to_create ~dimensions ~width_of:N.width_of state)
      ->
        Some (First_run.refuse_confirmation state)
    | First_run.Create { destination; measure; scale } ->
        created := Some (tried (fun () -> F.create_empty ~path:destination ~measure ~scale));
        None
  in
  ignore
    (terminal_loop
       ~paint:(fun (width, height) state ->
         let rows, cursor =
           First_run.screen ~dimensions:(width, height) ~width_of:N.width_of state
         in
         (N.lines P.Terminal rows |> N.fit width height, cursor))
       ~step
       (First_run.initial ~source_path:path ~read_error));
  match !created with
  | None -> None
  | Some (Ok session) -> Some session
  | Some (Error why) ->
      prerr_endline
        ("First-run creation refused: " ^ why ^ ". Inspect the destination; no retry was attempted.");
      None

let run path =
  match tried (fun () -> F.load path) with
  | Ok session ->
      F.require (interactive ()) "interactive-tty-required";
      run_shell session
  | Error why -> Option.iter run_shell (start_first_run path why)
