(* The settings files beside the book (daily-pace.tsv, boundary-presets.tsv,
   balance-view.tsv, scheduled-coverage.tsv): in config/ when that holds the file,
   else beside the book. A file is replaced only if it still holds what was read. *)
module F = Book_file

(* Whether something has this name; any error but "no such file" goes to the caller. *)
let exists path =
  match Unix.lstat path with _ -> true | exception Unix.Unix_error (Unix.ENOENT, _, _) -> false

(* A name config/ holds, even one that cannot be looked at, is the one used. *)
let path ~book_path name =
  let dir = Filename.dirname book_path in
  let nested = Filename.concat (Filename.concat dir "config") name in
  if try exists nested with Unix.Unix_error _ -> true then nested else Filename.concat dir name

(* A file error as a refusal: "Permission denied (open config/daily-pace.tsv)". *)
let attempt f =
  try f () with
  | F.Refused why | Sys_error why -> Error why
  | Unix.Unix_error (err, fn, arg) ->
      Error (Printf.sprintf "%s (%s %s)" (Unix.error_message err) fn arg)

let read ~book_path name =
  let path = path ~book_path name in
  attempt (fun () -> Ok (if exists path then Some (F.read path) else None))

let write ~book_path name ~expected content =
  let file = path ~book_path name in
  attempt (fun () ->
      F.with_writer file (fun () ->
          match read ~book_path name with
          | Error why -> Error why
          | Ok current when current <> expected -> Error "The file changed meanwhile; run it again."
          | Ok _ ->
              F.write_atomic file content;
              Ok ()))
