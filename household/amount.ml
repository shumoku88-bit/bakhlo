(* Amounts: the text the household types, as an exact whole number.

   The book counts money in the currency's smallest unit. The scale is how
   many decimal places that unit has:

     scale 0 (yen):   "1,200"        ->  1200
                      "(500+300)/2"  ->  400
                      "100/3"        ->  refused, not a whole yen
     scale 2 (cents): "12.5"         ->  1250
                      "1.000"        ->  refused, three places

   Nothing is rounded. Every rule here has an answer in test/amounts. *)

let ( let* ) = Result.bind
let ten_to n = Z.pow (Z.of_int 10) n

(* 1250 at scale 2 prints as 12.50, and -1 as -0.01. *)
let format ~decimals n =
  if decimals = 0 then Z.to_string n
  else
    let whole, fraction = Z.div_rem (Z.abs n) (ten_to decimals) in
    let fraction = Z.to_string fraction in
    let zeros = String.make (decimals - String.length fraction) '0' in
    let sign = if Z.sign n < 0 then "-" else "" in
    sign ^ Z.to_string whole ^ "." ^ zeros ^ fraction

(* Full-width text from the Japanese input method, such as "１，２００" or
   "５００×２", becomes plain. Other text stays, to be refused, not dropped. *)
let familiar =
  [ "０", "0"; "１", "1"; "２", "2"; "３", "3"; "４", "4";
    "５", "5"; "６", "6"; "７", "7"; "８", "8"; "９", "9";
    "，", ","; "．", "."; "＋", "+"; "－", "-"; "＊", "*"; "／", "/";
    "×", "*"; "÷", "/"; "（", "("; "）", ")"; "　", " " ]
[@@ocamlformat "disable"]

let plain text =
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

(* "1,234.50" is 1234.50, written with 2 places. Commas stand every three
   digits: "12,34" is refused, as it may be a typing mistake. *)
let is_digit c = '0' <= c && c <= '9'
let is_digits s = s <> "" && String.for_all is_digit s

let without_commas whole =
  match String.split_on_char ',' whole with
  | [ digits ] when is_digits digits -> Ok digits
  | first :: groups
    when String.length first <= 3
         && is_digits first
         && List.for_all (fun g -> String.length g = 3 && is_digits g) groups ->
      Ok (String.concat "" (first :: groups))
  | _ -> Error "invalid-amount"

let number text =
  let* whole, fraction =
    match String.split_on_char '.' text with
    | [ whole ] -> Ok (whole, "")
    | [ whole; fraction ] when is_digits fraction -> Ok (whole, fraction)
    | _ -> Error "invalid-amount"
  in
  let* whole = without_commas whole in
  let places = String.length fraction in
  Ok (Q.make (Z.of_string (whole ^ fraction)) (ten_to places), places)

(* A number on its own keeps the places it was written with:
   at scale 2, "12.5" is fine, but "1.000" says more than a cent can. *)
let written ~decimals text =
  let* n, places = number text in
  if places > decimals then Error "amount-precision" else Ok n

(* Arithmetic, for splitting a receipt: "(500+300)/2" is 400.
   On the way the numbers are exact fractions (Zarith's Q), so "(100/3)*3"
   is 100, and "1.000+0" is 100 at scale 2. Only the result must fit. *)
type token = Num of Q.t | Sym of char

let symbols = "+-*/()"

let tokens text =
  let len = String.length text in
  let is_numeral c = is_digit c || c = ',' || c = '.' in
  let rec stop j = if j < len && is_numeral text.[j] then stop (j + 1) else j in
  let rec go i found =
    if i = len then Ok (List.rev found)
    else
      match text.[i] with
      | ' ' -> go (i + 1) found
      | c when String.contains symbols c -> go (i + 1) (Sym c :: found)
      | c when is_numeral c ->
          let j = stop i in
          let* n, _ = number (String.sub text i (j - i)) in
          go j (Num n :: found)
      | _ -> Error "invalid-amount"
  in
  go 0 []

let apply op a b =
  match op with
  | '+' -> Ok (Q.add a b)
  | '-' -> Ok (Q.sub a b)
  | '*' -> Ok (Q.mul a b)
  | _ when Q.equal b Q.zero -> Error "division-by-zero"
  | _ -> Ok (Q.div a b)

(* "2+3*4" is 14: times and divide go first.
   "20/2/2" is 5: the same kind goes left to right. *)
let rec sum tokens = chain "+-" product tokens
and product tokens = chain "*/" factor tokens

and chain ops next tokens =
  let rec more left = function
    | Sym op :: rest when String.contains ops op ->
        let* right, rest = next rest in
        let* left = apply op left right in
        more left rest
    | rest -> Ok (left, rest)
  in
  let* left, rest = next tokens in
  more left rest

and factor = function
  | Num n :: rest -> Ok (n, rest)
  | Sym '(' :: rest -> (
      let* inside, rest = sum rest in
      match rest with Sym ')' :: rest -> Ok (inside, rest) | _ -> Error "invalid-amount")
  | _ -> Error "invalid-amount"

(* Parentheses read themselves again, so very long text is refused first.
   4096 bytes is far more than any receipt needs. *)
let calculate text =
  if String.length text > 4096 then Error "invalid-amount"
  else
    let* tokens = tokens text in
    let* value, rest = sum tokens in
    if rest = [] then Ok value else Error "invalid-amount"

let units ~decimals value =
  let n = Q.mul value (Q.of_bigint (ten_to decimals)) in
  if Z.equal (Q.den n) Z.one then Ok (Q.num n) else Error "indivisible-amount"

(* A payment is more than zero, and may be arithmetic. *)
let parse_positive ~decimals text =
  let text = plain text in
  let* value =
    if String.exists (fun c -> String.contains symbols c) text then calculate text
    else written ~decimals text
  in
  if Q.sign value <= 0 then Error "non-positive-amount" else units ~decimals value

(* A balance that was seen may be zero or negative, never arithmetic:
   "-1.23" is -123 at scale 2. Its sign is the plain "-" or "+". *)
let parse_signed ~decimals text =
  let read s = written ~decimals (plain s) in
  let after_sign s = String.sub s 1 (String.length s - 1) in
  let* value =
    match String.trim text with
    | "" -> Error "empty-amount"
    | s when s.[0] = '-' -> Result.map Q.neg (read (after_sign s))
    | s when s.[0] = '+' -> read (after_sign s)
    | s -> read s
  in
  units ~decimals value
