(* Income and expense of a window.

   A household asks two things of a month: how much came in and went out, and
   how much of what went out was already promised. Only the accounting roles
   decide what counts. An INCOME Locus earns when its effect is negative (the
   money came from it), so its amount is turned around:

     salary  -300000  ->  income 300000
     food      +1200  ->  expense 1200
     food       -300  ->  expense -300   (a return lowers the expense)

   ASSET, LIABILITY and EQUITY are where money sits, not what it earned or cost,
   so they are left out. A Locus without a role is never guessed; its effect is
   kept as unresolved instead. An expense paid for a plan, or a refund of such a
   payment, is the plan's ([Book.settles_plan]); the rest is other spending. The
   answers are in test/reports ([INCOME-EXPENSE]). *)

type line = { locus : string; amount : Z.t }

type summary = {
  measure : string;
  income : line list;
  expense : line list;
  total_income : Z.t;
  total_expense : Z.t;
  scheduled : Z.t;
  other : Z.t;
  net : Z.t;
}

type unresolved = { day : string; locus : string; measure : string; amount : Z.t }
type t = { summaries : summary list; unresolved : unresolved list }

(* A Locus's role; the first one listed counts. *)
let role_of book =
  let roles = Hashtbl.create 16 in
  List.iter
    (fun (locus, role) -> if not (Hashtbl.mem roles locus) then Hashtbl.add roles locus role)
    (Book.roles book);
  Hashtbl.find_opt roles

(* Sums by name: adding food 1200, rent 80000 and food 300 leaves food 1500 and
   rent 80000, which [sorted] gives back in name order. *)
let add table name amount =
  Hashtbl.replace table name
    (Z.add amount (Option.value ~default:Z.zero (Hashtbl.find_opt table name)))

let sorted table =
  List.sort
    (fun (a, _) (b, _) -> String.compare a b)
    (Hashtbl.fold (fun k v acc -> (k, v) :: acc) table [])

let lines table = List.map (fun (locus, amount) -> { locus; amount }) (sorted table)
let total lines = List.fold_left (fun t (l : line) -> Z.add t l.amount) Z.zero lines

let compute book ~start ~stop =
  let role = role_of book and settles_plan = Book.settles_plan book in
  let entries =
    List.filter (fun (e : Book.entry) -> start <= e.day && e.day < stop) (Book.entries book)
  in
  let summary measure =
    let income = Hashtbl.create 16 and expense = Hashtbl.create 16 in
    let scheduled = ref Z.zero and unresolved = ref [] in
    let count (e : Book.entry) (p : Book.posting) =
      match role p.locus with
      | Some Income -> add income p.locus (Z.neg p.amount)
      | Some Expense ->
          add expense p.locus p.amount;
          if settles_plan e then scheduled := Z.add !scheduled p.amount
      | Some (Asset | Liability | Equity) -> ()
      | None ->
          unresolved := { day = e.day; locus = p.locus; measure; amount = p.amount } :: !unresolved
    in
    List.iter
      (fun (e : Book.entry) ->
        List.iter (fun (p : Book.posting) -> if p.measure = measure then count e p) e.effects)
      entries;
    let income = lines income and expense = lines expense in
    let total_income = total income and total_expense = total expense in
    ( {
        measure;
        income;
        expense;
        total_income;
        total_expense;
        scheduled = !scheduled;
        other = Z.sub total_expense !scheduled;
        net = Z.sub total_income total_expense;
      },
      List.rev !unresolved )
  in
  let measures = List.sort_uniq String.compare (List.map fst (Book.measures book)) in
  let each = List.map summary measures in
  { summaries = List.map fst each; unresolved = List.concat_map snd each }

(* The Actual list asks a smaller question of any rows it shows (a day under a
   filter, a whole window): how much EXPENSE they hold per Measure, and whether
   some effect has no role, so that the sum may be short. *)
type spending = { totals : (string * Z.t) list; partial : bool }

let spending book =
  let role = role_of book in
  fun entries ->
    let totals = Hashtbl.create 4 and partial = ref false in
    let count (p : Book.posting) =
      match role p.locus with
      | Some Expense -> add totals p.measure p.amount
      | Some (Income | Asset | Liability | Equity) -> ()
      | None -> partial := true
    in
    List.iter (fun (e : Book.entry) -> List.iter count e.effects) entries;
    { totals = sorted totals; partial = !partial }
