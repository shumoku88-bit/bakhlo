(* Finding records, the way hledger queries do, kept small.

     bk find food 2026-10          food in October 2026
     bk find ランチ amt:>1000       a memo or account with ランチ, a row over 1,000
     bk find acct:bank 2026..      the bank from 2026 on

   Every term must match. A plain word matches when one of the record's Loci
   (its display name or ID) or its memo contains it, ignoring ASCII case;
   [acct:] and [memo:] keep to one of the two. A period is a year, a month, a
   day or a range [A..B] between their starts (B excluded, either end may be
   left open), alone or after [date:]. [amt:] compares the size of each row's
   amount in its Measure's units: [amt:1200], a range [amt:1000..] or [amt:..500]
   (end excluded, no shell quoting needed), or [amt:>1000] and the like; one row
   must meet the whole condition. *)

type compare = Eq | Gt | Ge | Lt | Le

type term =
  | Word of string
  | Locus of string
  | Memo of string
  | Days of { from : string option; until : string option }
  | Size of (compare * string) list  (** All must hold for one row. *)

type t = term list

let is_digits s = s <> "" && String.for_all (fun c -> '0' <= c && c <= '9') s
let tail i s = String.sub s i (String.length s - i)

let contains ~part text =
  let part = String.lowercase_ascii part and text = String.lowercase_ascii text in
  let n = String.length part in
  let rec at i = i + n <= String.length text && (String.sub text i n = part || at (i + 1)) in
  n = 0 || at 0

(* A year, a month or a day, as its first day and the first day after it:
   2026-10 is from 2026-10-01 until 2026-11-01. The year 9999 has no after. *)
let span text =
  let starting first shift =
    if Day.is_valid first then Some (first, Result.to_option (shift first 1)) else None
  in
  match String.split_on_char '-' text with
  | [ y ] when String.length y = 4 && is_digits y -> starting (y ^ "-01-01") Day.shift_years
  | [ y; m ] when String.length y = 4 && String.length m = 2 && is_digits y && is_digits m ->
      starting (text ^ "-01") Day.shift_months
  | [ _; _; _ ] -> starting text Day.shift_days
  | _ -> None

(* "A..B" as (A, B), at the first ".."; [None] without one. *)
let range text =
  let rec at i =
    if i + 1 >= String.length text then None
    else if text.[i] = '.' && text.[i + 1] = '.' then Some (String.sub text 0 i, tail (i + 2) text)
    else at (i + 1)
  in
  at 0

let period text =
  match range text with
  | None -> Option.map (fun (from, until) -> Days { from = Some from; until }) (span text)
  | Some ("", "") -> None
  | Some (a, b) -> (
      let start = function
        | "" -> Some None
        | s -> Option.map (fun (first, _) -> Some first) (span s)
      in
      match (start a, start b) with
      | Some from, Some until -> Some (Days { from; until })
      | _ -> None)

let operators = [ (">=", Ge); ("<=", Le); (">", Gt); ("<", Lt) ]

let size text =
  let bound op = function "" -> [] | s -> [ (op, s) ] in
  match range text with
  | Some ("", "") -> None
  | Some (a, b) -> Some (Size (bound Ge a @ bound Lt b))
  | None -> (
      let op, rest =
        match List.find_opt (fun (sign, _) -> String.starts_with ~prefix:sign text) operators with
        | Some (sign, op) -> (op, tail (String.length sign) text)
        | None -> (Eq, text)
      in
      match rest with "" -> None | rest -> Some (Size [ (op, rest) ]))

(* Digits, dashes and dots starting with a year: meant as a period, so a wrong one is
   refused rather than searched for as a word. *)
let looks_like_period word =
  String.length word >= 4
  && is_digits (String.sub word 0 4)
  && String.for_all (fun c -> ('0' <= c && c <= '9') || c = '-' || c = '.') word
  || String.starts_with ~prefix:".." word

let field term =
  match String.index_opt term ':' with
  | Some i -> Some (String.sub term 0 i, tail (i + 1) term)
  | None -> None

let term word =
  match field word with
  | Some ("acct", text) when text <> "" -> Ok (Locus text)
  | Some (("memo" | "desc"), text) when text <> "" -> Ok (Memo text)
  | Some ("date", text) -> Option.to_result ~none:("bad-date:" ^ text) (period text)
  | Some ("amt", text) -> Option.to_result ~none:("bad-amount:" ^ text) (size text)
  | Some (("acct" | "memo" | "desc"), _) -> Error ("empty-term:" ^ word)
  | Some (name, _) when name <> "" && String.for_all (fun c -> 'a' <= c && c <= 'z') name ->
      Error ("unknown-field:" ^ name)
  | _ when looks_like_period word -> Option.to_result ~none:("bad-date:" ^ word) (period word)
  | _ -> Ok (Word word)

(* With more than one bad term, the last one is reported. *)
let parse words =
  List.fold_right
    (fun word terms ->
      match (terms, term word) with
      | Error _, _ -> terms
      | Ok _, Error why -> Error why
      | Ok terms, Ok term -> Ok (term :: terms))
    words (Ok [])

let in_names book (e : Book.entry) w =
  List.exists
    (fun (p : Book.posting) ->
      contains ~part:w p.locus || contains ~part:w (Book.label book p.locus))
    e.effects

let in_memo (e : Book.entry) w = match e.memo with Some m -> contains ~part:w m | None -> false
let meets c = function Eq -> c = 0 | Gt -> c > 0 | Ge -> c >= 0 | Lt -> c < 0 | Le -> c <= 0

let fits book (e : Book.entry) = function
  | Word w -> in_names book e w || in_memo e w
  | Locus w -> in_names book e w
  | Memo w -> in_memo e w
  | Days { from; until } -> (
      (match from with Some f -> e.day >= f | None -> true)
      && match until with Some u -> e.day < u | None -> true)
  | Size conditions ->
      let holds (p : Book.posting) (op, text) =
        match Book.parse_amount book ~measure:p.measure text with
        | Ok q -> meets (Z.compare (Z.abs p.amount) q) op
        | Error _ -> false
      in
      List.exists (fun p -> List.for_all (holds p) conditions) e.effects

let matches book query e = List.for_all (fits book e) query
let find book query = List.filter (matches book query) (Book.entries book)

let days text =
  match period text with Some (Days { from; until }) -> Some (from, until) | _ -> None
