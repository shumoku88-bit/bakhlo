(* The settings files beside the book (daily-pace.tsv, boundary-presets.tsv,
   balance-view.tsv, scheduled-coverage.tsv): in config/ when that holds the file,
   else beside the book. A file is replaced only if it still holds what was read. *)
module F = Book_file

(* A name config/ holds, even one that cannot be looked at, is the one used. *)
let path ~book_path name =
  let dir = Filename.dirname book_path in
  let nested = Filename.concat (Filename.concat dir "config") name in
  if try F.exists nested with Unix.Unix_error _ -> true then nested else Filename.concat dir name

let read ~book_path name =
  let path = path ~book_path name in
  F.attempt (fun () -> Ok (if F.exists path then Some (F.read path) else None))

let write ~book_path name ~expected content =
  let file = path ~book_path name in
  F.attempt (fun () ->
      F.with_writer file (fun () ->
          match read ~book_path name with
          | Error why -> Error why
          | Ok current when current <> expected -> Error "The file changed meanwhile; run it again."
          | Ok _ ->
              F.write_atomic file content;
              Ok ()))
