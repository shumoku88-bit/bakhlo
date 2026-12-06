(* First run: the new-book form, its refusals, and the exclusive empty book. *)
open First_run
module B = Bakhlo_household.Book
module F = Book_file
module Form = Ui_form

let roundtrip_empty scale =
  match B.empty ~measure:"jpy" ~scale with
  | Error why -> failwith ("first-run-check: " ^ why)
  | Ok book -> (
      match B.read (B.print book) with
      | Ok book -> book
      | Error why -> failwith ("first-run-check: empty-book-roundtrip: " ^ why))

let self_check ~width_of () =
  let require ok why = if not ok then failwith ("first-run-check: " ^ why) in
  let get = function
    | Continue state -> state
    | Cancel -> failwith "first-run-check: unexpected cancel"
    | Create _ -> failwith "first-run-check: unexpected create"
  in
  let root = Filename.temp_file "bakhlo-first-run-check-" "" in
  Unix.unlink root;
  Unix.mkdir root 0o700;
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun name -> try Unix.unlink (Filename.concat root name) with _ -> ())
        [ "source"; "existing"; "new.txt" ];
      try Unix.rmdir root with _ -> ())
    (fun () ->
      let source = Filename.concat root "source" in
      let absent = initial ~source_path:source ~read_error:"missing" in
      (match absent.phase with
      | Editing form ->
          require (Form.get_text form "destination" = Some source) "missing-path-prefilled"
      | _ -> assert false);
      let source_bytes = "unreadable source bytes" in
      let oc = open_out_bin source in
      output_string oc source_bytes;
      close_out oc;
      let unreadable = initial ~source_path:source ~read_error:"invalid book" in
      (match unreadable.phase with
      | Editing form -> require (Form.get_text form "destination" = Some "") "unreadable-path-blank"
      | _ -> assert false);
      let book = roundtrip_empty 0 in
      require
        (B.measures book = [ ("jpy", 0) ]
        && B.entry_count book = 0
        && B.plans book = []
        && B.approved_loci book = Some [])
        "empty-book-shape";
      (match B.add_locus book "wallet" with
      | Ok added ->
          require (B.approved_loci added = Some [ "wallet" ]) "empty-book-can-admit-first-locus"
      | Error _ -> failwith "first-run-check: empty-book-cannot-admit-locus");
      require (Result.is_ok (B.empty ~measure:"jpy" ~scale:9)) "maximum-scale-admitted";
      require (Result.is_error (B.empty ~measure:"" ~scale:0)) "invalid-measure-refused";
      require (Result.is_error (B.empty ~measure:"jpy" ~scale:10)) "invalid-scale-refused";
      let form = match absent.phase with Editing form -> form | _ -> assert false in
      let form =
        Form.set_text form "destination" (Filename.concat root "new.txt") |> fun form ->
        Form.set_text form "measure" "jpy" |> fun form ->
        Form.set_text form "scale" "0" |> fun form ->
        Form.set_focused form (Form.find_field_index form "action")
      in
      let reviewed = get (handle { phase = Editing form } (`Key (`Enter, []))) in
      (match reviewed.phase with
      | Reviewing _ -> ()
      | _ -> failwith "first-run-check: not-reviewing");
      let review_form =
        match reviewed.phase with Reviewing (form, _, _) -> form | _ -> assert false
      in
      require
        (List.length (Form.render_rows ~width:76 ~height:20 ~width_of review_form) + 4 <= 24)
        "review-fits-standard-terminal";
      require
        (Sys.file_exists source
        && In_channel.with_open_bin source In_channel.input_all = source_bytes)
        "source-preserved";
      require (not (Sys.file_exists (Filename.concat root "new.txt"))) "review-did-not-write";
      require (not (ready_to_create ~dimensions:(32, 9) ~width_of reviewed)) "small-review-refused";
      require
        (ready_to_create ~dimensions:(80, 24) ~width_of reviewed)
        "standard-review-confirmable";
      let long_destination = Filename.concat root (String.make 100 'x') in
      let long_form = Form.set_text form "destination" long_destination in
      let long_reviewed = get (handle { phase = Editing long_form } (`Key (`Enter, []))) in
      require
        ((not (ready_to_create ~dimensions:(48, 14) ~width_of long_reviewed))
        && ready_to_create ~dimensions:(80, 24) ~width_of long_reviewed)
        "long-destination-must-fit-inside-frame";
      List.iter
        (fun name ->
          let misleading = Form.set_text form "destination" (Filename.concat root name) in
          match handle { phase = Editing misleading } (`Key (`Enter, [])) with
          | Continue { phase = Editing _ } -> ()
          | _ -> failwith "first-run-check: invisible-or-reordered-path-accepted")
        [ "abc\226\128\174txt"; "abc\255txt" ];
      let japanese = Form.set_text form "destination" (Filename.concat root "家計.txt") in
      (match handle { phase = Editing japanese } (`Key (`Enter, [])) with
      | Continue { phase = Reviewing _ } -> ()
      | _ -> failwith "first-run-check: valid-unicode-path-refused");
      (match handle (refuse_confirmation reviewed) (`Key (`Escape, [])) with
      | Continue { phase = Editing form } ->
          require
            (Form.get_text form "destination" = Some (Filename.concat root "new.txt")
            && Form.get_text form "measure" = Some "jpy"
            && Form.get_text form "scale" = Some "0")
            "review-escape-retains-input";
          require (not (Sys.file_exists (Filename.concat root "new.txt"))) "review-escape-no-write";
          require
            (match handle { phase = Editing form } (`Key (`Escape, [])) with
            | Cancel -> true
            | _ -> false)
            "editing-escape-cancels"
      | _ -> failwith "first-run-check: review-escape-did-not-edit");
      let selected_edit = get (handle reviewed (`Key (`Arrow `Right, []))) in
      (match handle selected_edit (`Key (`Enter, [])) with
      | Continue { phase = Editing _ } -> ()
      | _ -> failwith "first-run-check: edit-button-did-not-edit");
      require
        (match handle reviewed (`Key (`Enter, [])) with
        | Create { destination; measure = "jpy"; scale = 0 } ->
            destination = Filename.concat root "new.txt"
        | _ -> false)
        "second-enter-requests-create";
      let existing = Filename.concat root "existing" in
      let oc = open_out_bin existing in
      output_string oc "keep";
      close_out oc;
      let existing_form =
        Form.set_text form "destination" existing |> fun form ->
        Form.set_text form "measure" "jpy" |> fun form ->
        Form.set_text form "scale" "0" |> fun form ->
        Form.set_focused form (Form.find_field_index form "action")
      in
      (match handle { phase = Editing existing_form } (`Key (`Enter, [])) with
      | Continue { phase = Editing form; _ } ->
          require (String.length (Form.notice form) > 0) "existing-target-refused"
      | _ -> failwith "first-run-check: existing-target-transition");
      let created = F.create_empty ~path:(Filename.concat root "new.txt") ~measure:"jpy" ~scale:0 in
      require
        (F.read_revision created.F.path = created.F.revision
        && B.measures created.F.book = [ ("jpy", 0) ]
        && B.entry_count created.F.book = 0
        && B.approved_loci created.F.book = Some [])
        "exclusive-empty-book-cold-reopen";
      require
        (try
           ignore (F.create_empty ~path:existing ~measure:"jpy" ~scale:0);
           false
         with Unix.Unix_error (Unix.EEXIST, _, _) -> true)
        "exclusive-create-refuses-existing-file";
      require
        (In_channel.with_open_bin existing In_channel.input_all = "keep")
        "existing-target-preserved")
