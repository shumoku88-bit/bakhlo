(* Typing on a Japanese keyboard often gives "１，２００" or "５００×２".
   Amounts and days read those spellings as their plain forms. *)

let familiar =
  [ "０", "0"; "１", "1"; "２", "2"; "３", "3"; "４", "4";
    "５", "5"; "６", "6"; "７", "7"; "８", "8"; "９", "9";
    "，", ","; "．", "."; "＋", "+"; "－", "-"; "＊", "*"; "／", "/";
    "×", "*"; "÷", "/"; "（", "("; "）", ")"; "　", " " ]
[@@ocamlformat "disable"]

(* Every full-width spelling starts with a byte above 127, so ASCII text, as
   every date in the book is, is already plain and is returned as it is. *)
let plain text =
  if String.for_all (fun c -> Char.code c < 128) text then text
  else
    let out = Buffer.create (String.length text) in
    let at i (wide, _) =
      i + String.length wide <= String.length text && String.sub text i (String.length wide) = wide
    in
    let rec go i =
      if i < String.length text then
        match List.find_opt (at i) familiar with
        | Some (wide, narrow) ->
            Buffer.add_string out narrow;
            go (i + String.length wide)
        | None ->
            Buffer.add_char out text.[i];
            go (i + 1)
    in
    go 0;
    Buffer.contents out
