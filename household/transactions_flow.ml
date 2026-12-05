(* What moved through each place in a window.

   Every (Locus, Measure) an entry touched gets one row: what came in, what
   went out, the difference, the whole traffic, and the effects behind them.
   A wallet topped up by 10000 and spent down by 2000 reads

     wallet  jpy  in 10000  out -2000  net 8000  gross 12000  2 effects

   The busiest place (largest gross) comes first; ties go by Locus, then
   Measure. Every Locus is shown, whatever its role. The answers are in
   test/reports ([TRANSACTIONS-FLOW]). *)

type move = { day : string; id : string; amount : Z.t }

type row = {
  locus : string;
  measure : string;
  increase : Z.t;
  decrease : Z.t;
  net : Z.t;
  gross : Z.t;
  moves : move list;
}

let row (locus, measure) moves =
  let sum part = List.fold_left (fun total m -> Z.add total (part m.amount)) Z.zero moves in
  let increase = sum (Z.max Z.zero) and decrease = sum (Z.min Z.zero) in
  {
    locus;
    measure;
    increase;
    decrease;
    net = Z.add increase decrease;
    gross = Z.sub increase decrease;
    moves;
  }

let busiest_first a b =
  match Z.compare b.gross a.gross with
  | 0 -> compare (a.locus, a.measure) (b.locus, b.measure)
  | c -> c

let compute book ~start ~stop =
  let places = Hashtbl.create 16 in
  let add (e : Book.entry) (p : Book.posting) =
    let key = (p.locus, p.measure) in
    let earlier = Option.value ~default:[] (Hashtbl.find_opt places key) in
    Hashtbl.replace places key ({ day = e.day; id = e.id; amount = p.amount } :: earlier)
  in
  List.iter
    (fun (e : Book.entry) -> if start <= e.day && e.day < stop then List.iter (add e) e.effects)
    (Book.entries book);
  (* Each list was built newest first; turned around, it is in recorded order. *)
  let rows = Hashtbl.fold (fun place moves rows -> row place (List.rev moves) :: rows) places [] in
  List.sort busiest_first rows
