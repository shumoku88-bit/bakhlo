(* Settlements file: lookup, strict load and checked atomic save under the writer lock. *)
open Settlement_data

let file_path ?config_home base_path =
  match config_home with
  | Some dir -> Filename.concat dir "settlements.tsv"
  | None -> Filename.concat (Filename.dirname base_path) "settlements.tsv"

let load_file path =
  Book_file.attempt (fun () ->
      if Book_file.exists path then of_string (Book_file.read path) else Ok empty)

let serialize_row r =
  let opt_str = Option.value ~default:"" in
  String.concat "\t"
    [
      r.id;
      opt_str r.label;
      r.debtor;
      r.creditor;
      r.measure;
      Z.to_string r.committed;
      Z.to_string r.settled;
      Z.to_string r.extinguished;
      r.source_event;
      r.source_effect;
      opt_str r.effective_on;
    ]

(* Replace the file only if it still holds [expected], and only with bytes that
   read back as [t]. *)
let save_file path ~expected t =
  let ( let* ) = Result.bind in
  let content =
    "# settlements.tsv - household commitment trial\n"
    ^ String.concat "" (List.map (fun r -> serialize_row r ^ "\n") t.rows)
  in
  Book_file.attempt (fun () ->
      Book_file.with_writer path (fun () ->
          let* current = load_file path in
          if current <> expected then Error "Settlements changed on disk. Reload before retrying."
          else
            let* decoded = of_string content in
            if decoded <> t then Error "Settlement serialization would change evidence."
            else (
              Book_file.write_atomic path content;
              Ok ())))
