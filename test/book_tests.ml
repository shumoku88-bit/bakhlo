open Base
module B = Bakhlo_household.Book
module T = Bakhlo_book_txt.Book_txt

let get = function Ok x -> x | Error why -> failwith why
let text_of = B.print

(* What a save and a cold load give: the book read back from its book.txt. *)
let cold book = get (B.read (text_of book))

let fixture =
  "BOOK\t1\n\
   MEASURE\tjpy\t0\n\
   MEASURE\teur\t2\n\
   LOCUS\twallet\t財布\t現金\n\
   LOCUS\tfood\tfood\t\n\
   LOCUS\tbank\tbank\t\n\
   PLAN\tplanned\t2026-10-10\tjpy\n\
   CHANGE\twallet\t-200\n\
   CHANGE\tfood\t200\n\
   ENDPLAN\n\
   ZERO-ORIGIN\tfood\tjpy\n\
   ANCHOR\t-\n\
   ASSERT\twallet\tjpy\t1000\n\
   ENDANCHOR\n\
   END\n"

let posting locus measure n key : B.posting = { locus; measure; amount = Z.of_int n; key }

(* Spending [n] yen on food from the wallet. *)
let entry id n : B.entry =
  {
    id;
    day = "2026-10-03";
    memo = Some "食費";
    effects = [ posting "wallet" "jpy" (-n) None; posting "food" "jpy" n None ];
    reversal_of = None;
    exchange = None;
    original_amount = None;
    merchant = None;
  }

let quantity book locus measure =
  match B.quantity book ~locus ~measure with Some q -> Z.to_string q.amount | None -> "unknown"

(* A change that should be refused, and why it was; a success says so. *)
let refused name result =
  Stdio.printf "%s: %s\n" name (match result with Ok _ -> "unexpected success" | Error why -> why)

let%expect_test "daily replacement and plan payment use current entries, preserving support" =
  let base = get (B.read fixture) in
  let added = get (B.put_entry base ~replace:false (entry "e" 100) ~plan:None) in
  let edited =
    get (B.put_entry added ~replace:true { (entry "e" 150) with day = "2026-09-01" } ~plan:None)
  in
  let paid = get (B.put_entry edited ~replace:false (entry "payment" 200) ~plan:(Some "planned")) in
  let cold = cold paid in
  Stdio.printf "wallet: loaded %s, spent 100 %s, corrected to 150 %s, paid 200 (cold) %s\n"
    (quantity base "wallet" "jpy") (quantity added "wallet" "jpy") (quantity edited "wallet" "jpy")
    (quantity cold "wallet" "jpy");
  Stdio.printf "entries: %d; bank: %s; wallet eur: %s\n"
    (List.length (B.entries cold))
    (quantity cold "bank" "jpy") (quantity cold "wallet" "eur");
  let p = List.hd_exn (B.plans cold) in
  Stdio.printf "plan due %s paid by %s\n" p.day (Option.value_exn p.paid_by);
  [%expect
    {|
    wallet: loaded 1000, spent 100 900, corrected to 150 850, paid 200 (cold) 650
    entries: 2; bank: unknown; wallet eur: unknown
    plan due 2026-10-10 paid by payment
    |}]

let%expect_test "daily identical entry facts need independent observation cuts" =
  let base = get (B.read fixture) in
  let unreflected = get (B.put_entry base ~replace:false (entry "e" 100) ~plan:None) in
  let unreflected = cold unreflected in
  let reflected =
    get
    @@ B.read
         (String.substr_replace_all (text_of unreflected) ~pattern:"ANCHOR\t-\n"
            ~with_:"ANCHOR\te\n")
  in
  let unsupported_base =
    get
    @@ B.read
         (String.substr_replace_all fixture
            ~pattern:"ANCHOR\t-\nASSERT\twallet\tjpy\t1000\nENDANCHOR\n" ~with_:"")
  in
  let unsupported = get (B.put_entry unsupported_base ~replace:false (entry "e" 100) ~plan:None) in
  (* The entries alone are equal; only the books' counts differ. *)
  Stdio.printf "same entries: %b\n"
    (Poly.equal (B.entries unreflected) (B.entries reflected)
    && Poly.equal (B.entries unreflected) (B.entries unsupported));
  Stdio.printf "wallet: counted before e %s, counted after e %s\n"
    (quantity unreflected "wallet" "jpy")
    (quantity reflected "wallet" "jpy");
  Stdio.printf "missing support: %s\n" (quantity unsupported "wallet" "jpy");
  [%expect
    {|
    same entries: true
    wallet: counted before e 900, counted after e 1000
    missing support: unknown
    |}]

let%expect_test "daily identical actual facts do not infer scheduled completion" =
  let base = get (B.read fixture) in
  let actual = entry "payment" 200 in
  let unlinked = get (B.put_entry base ~replace:false actual ~plan:None) in
  let completed = get (B.put_entry base ~replace:false actual ~plan:(Some "planned")) in
  let unlinked = cold unlinked in
  let completed = cold completed in
  Stdio.printf "same entries: %b\n" (Poly.equal (B.entries unlinked) (B.entries completed));
  Stdio.printf "wallet: not linked %s, paying the plan %s\n"
    (quantity unlinked "wallet" "jpy")
    (quantity completed "wallet" "jpy");
  Stdio.printf "open plans: not linked %d, paying the plan %d\n"
    (List.length (B.open_plans unlinked))
    (List.length (B.open_plans completed));
  [%expect
    {|
    same entries: true
    wallet: not linked 800, paying the plan 800
    open plans: not linked 1, paying the plan 0
    |}]

let%expect_test "daily data preserves explicit exchange and exact foreign quantities" =
  let base = get (B.read fixture) in
  let e : B.entry =
    {
      id = "fx";
      day = "2026-10-03";
      memo = None;
      reversal_of = None;
      original_amount = None;
      merchant = None;
      effects =
        [ posting "wallet" "jpy" (-100) (Some "from"); posting "wallet" "eur" 70 (Some "to") ];
      exchange = Some ("from", "to");
    }
  in
  let book = get (B.put_entry base ~replace:false e ~plan:None) in
  let cold = cold book in
  Stdio.printf "wallet: jpy %s, eur %s\n" (quantity cold "wallet" "jpy")
    (quantity cold "wallet" "eur");
  [%expect {| wallet: jpy 900, eur unknown |}]

let%expect_test "a book.txt round trip keeps every support family, huge amounts and memo bytes" =
  let huge = "1234567890123456789012345678901234567890" in
  let text =
    "BOOK\t1\n\
     MEASURE\tjpy\t0\n\
     MEASURE\teur\t2\n\
     LOCUS\twallet\twallet\t\n\
     LOCUS\tfood\tfood\t\n\
     LOCUS\tbank\tbank\t\n\
     TX\tseed\t2026-10-03\tDESC\tseed\n\
     EFFECT\twallet\tjpy\t100\tw\n\
     EFFECT\tfood\tjpy\t-100\n\
     ENDTX\n\
     ZERO-ORIGIN\tfood\tjpy\n\
     OPENING\twallet\tjpy\tseed\n\
     ANCHOR\t-\n\
     ASSERT\tbank\teur\t" ^ huge ^ "\nENDANCHOR\nEND\n"
  in
  let base = get (B.read text) in
  let memo = "引用\"\\\t\n\000\194\133" in
  let row = List.hd_exn (B.entries base) in
  let updated = get (B.put_entry base ~replace:true { row with memo = Some memo } ~plan:None) in
  let planned : B.plan =
    {
      id = "metadata-plan";
      day = "2026-10-10";
      measure = "jpy";
      changes = [ ("wallet", Z.of_int (-10)); ("food", Z.of_int 10) ];
      paid_by = None;
      cancelled_on = None;
    }
  in
  let updated = get (B.put_plan updated ~replace:false planned) in
  let updated = get (B.cancel_plan updated ~id:planned.id ~day:"2026-10-04") in
  let bytes = text_of updated in
  let cold = get (B.read bytes) in
  Stdio.printf "wallet %s (opening), food %s (zero origin), bank jpy %s, wallet eur %s\n"
    (quantity cold "wallet" "jpy") (quantity cold "food" "jpy") (quantity cold "bank" "jpy")
    (quantity cold "wallet" "eur");
  Stdio.printf "huge count exact: %b; same bytes again: %b; memo bytes kept: %b\n"
    (String.equal (quantity cold "bank" "eur") huge)
    (String.equal bytes (text_of cold))
    (Option.equal String.equal (List.hd_exn (B.entries cold)).memo (Some memo));
  [%expect
    {|
    wallet 100 (opening), food -100 (zero origin), bank jpy unknown, wallet eur unknown
    huge count exact: true; same bytes again: true; memo bytes kept: true
    |}]

let%expect_test "daily syntax and unknown fields cannot disappear" =
  let base = get (B.read fixture) in
  Stdio.printf "unknown line refused: %b; no END refused: %b\n"
    (Result.is_error (T.of_string (fixture ^ "UNKNOWN\tline\n")))
    (Result.is_error (T.of_string "BOOK\t1\n"));
  let vocabulary = get (B.add_locus base "日用品") in
  Stdio.printf "new Locus: %s, not zero\n" (quantity vocabulary "日用品" "jpy");
  [%expect
    {|
    unknown line refused: true; no END refused: true
    new Locus: unknown, not zero
    |}]

let plan id : B.plan =
  {
    id;
    day = "2026-10-10";
    measure = "jpy";
    changes = [ ("wallet", Z.of_int (-200)); ("food", Z.of_int 200) ];
    paid_by = None;
    cancelled_on = None;
  }

let%expect_test "canonical daily reflected correction preserves root cut, not old quantity or date"
    =
  let base = get (B.read fixture) in
  let original = get (B.put_entry base ~replace:false (entry "e" 100) ~plan:None) in
  let reflected =
    get
    @@ B.read
         (String.substr_replace_all (text_of original) ~pattern:"ANCHOR\t-\n" ~with_:"ANCHOR\te\n")
  in
  let corrected book =
    cold
      (get
         (B.put_entry book ~replace:true
            { (entry "e" 6) with day = "1900-01-01"; memo = Some "corrected" }
            ~plan:None))
  in
  let unreflected = corrected original and reflected = corrected reflected in
  let fresh = cold (get (B.put_entry reflected ~replace:false (entry "fresh" 20) ~plan:None)) in
  Stdio.printf "wallet: old=%s; corrected unreflected=%s, reflected=%s, fresh=%s\n"
    (quantity original "wallet" "jpy")
    (quantity unreflected "wallet" "jpy")
    (quantity reflected "wallet" "jpy")
    (quantity fresh "wallet" "jpy");
  let selected = Option.value_exn (B.find_entry fresh "e") in
  Stdio.printf "current identity/date: %s %s; rows=%d; food=%s; bank=%s\n" selected.id selected.day
    (B.entry_count fresh) (quantity fresh "food" "jpy") (quantity fresh "bank" "jpy");
  let text = text_of fresh in
  let reflected_row = "ANCHOR\te\n" in
  if not (String.is_substring text ~substring:reflected_row) then failwith "missing cut fixture";
  Stdio.printf "bad cuts refuse: missing=%b, duplicate=%b; original snapshot unchanged=%b\n"
    (Result.is_error
       (T.of_string
          (String.substr_replace_all text ~pattern:reflected_row ~with_:"ANCHOR\tmissing\n")))
    (Result.is_error
       (T.of_string
          (String.substr_replace_all text ~pattern:reflected_row ~with_:"ANCHOR\te\nALSO\te\n")))
    (String.equal "2026-10-03" (Option.value_exn (B.find_entry original "e")).day);
  [%expect
    {|
    wallet: old=900; corrected unreflected=994, reflected=1000, fresh=980
    current identity/date: e 1900-01-01; rows=2; food=26; bank=unknown
    bad cuts refuse: missing=true, duplicate=true; original snapshot unchanged=true
    |}]

let%expect_test
    "canonical daily refund correction refuses broken inversion without losing actual refund" =
  let base = get (B.read fixture) in
  let original = get (B.put_entry base ~replace:false (entry "e" 10) ~plan:None) in
  let refund = { (entry "refund" (-10)) with reversal_of = Some "e" } in
  let reversed = cold (get (B.put_entry original ~replace:false refund ~plan:None)) in
  let before = text_of reversed in
  let dated =
    cold
      (get
         (B.put_entry reversed ~replace:true
            { (entry "e" 10) with day = "1900-01-01"; memo = Some "corrected date" }
            ~plan:None))
  in
  refused "target no longer inverted" (B.put_entry reversed ~replace:true (entry "e" 6) ~plan:None);
  refused "refund no longer inverse"
    (B.put_entry reversed ~replace:true
       { refund with effects = (entry "refund" (-6)).effects }
       ~plan:None);
  Stdio.printf "date-only correction admits: %s; target=%s; rows=%d; wallet=%s\n"
    (Option.value_exn (B.find_entry dated "e")).day
    (Option.value_exn (Option.value_exn (B.find_entry dated "refund")).reversal_of)
    (B.entry_count dated) (quantity dated "wallet" "jpy");
  Stdio.printf "refused source unchanged=%b; bank=%s\n"
    (String.equal before (text_of reversed))
    (quantity dated "bank" "jpy");
  [%expect
    {|
    target no longer inverted: entry-admission:reversal-not-inverse
    refund no longer inverse: entry-admission:reversal-not-inverse
    date-only correction admits: 1900-01-01; target=e; rows=2; wallet=1000
    refused source unchanged=true; bank=unknown
    |}]

let%expect_test "plans create, replace and cancel without physical activity or lost rows" =
  let base = get (B.read fixture) in
  let added = get (B.put_plan base ~replace:false (plan "other")) in
  let changed : B.plan =
    {
      (plan "other") with
      day = "2026-11-01";
      changes =
        [
          ("wallet", Z.of_int (-300));
          ("food", Z.of_int 100);
          ("food", Z.of_int 50);
          ("bank", Z.of_int 150);
        ];
    }
  in
  let replaced = cold (get (B.put_plan added ~replace:true changed)) in
  let cancelled = cold (get (B.cancel_plan replaced ~id:"other" ~day:"2026-10-04")) in
  List.iter
    [ ("loaded", base); ("added", added); ("replaced", replaced); ("cancelled", cancelled) ]
    ~f:(fun (name, book) ->
      Stdio.printf "%s: plans %d, open %d, wallet %s, bank %s\n" name
        (List.length (B.plans book))
        (List.length (B.open_plans book))
        (quantity book "wallet" "jpy") (quantity book "bank" "jpy"));
  List.iter (B.plans cancelled) ~f:(fun p ->
      Stdio.printf "%s: due %s, %d changes, open %b, cancelled %s\n" p.id p.day
        (List.length p.changes) (B.plan_is_open p)
        (Option.value p.cancelled_on ~default:"-"));
  Stdio.printf "changes kept: %b; entries: %d; loaded book unchanged: %b\n"
    (Poly.equal (List.last_exn (B.plans cancelled)).changes changed.changes)
    (List.length (B.entries cancelled))
    (String.equal (text_of base) fixture);
  [%expect
    {|
    loaded: plans 1, open 1, wallet 1000, bank unknown
    added: plans 2, open 2, wallet 1000, bank unknown
    replaced: plans 2, open 2, wallet 1000, bank unknown
    cancelled: plans 2, open 1, wallet 1000, bank unknown
    planned: due 2026-10-10, 2 changes, open true, cancelled -
    other: due 2026-11-01, 4 changes, open false, cancelled 2026-10-04
    changes kept: true; entries: 0; loaded book unchanged: true
    |}]

let%expect_test "plan payment stays atomic, terminal plans cannot change or reopen" =
  let base = get (B.read fixture) in
  let other = get (B.put_plan base ~replace:false (plan "other")) in
  let paid =
    cold (get (B.put_entry other ~replace:false (entry "payment" 180) ~plan:(Some "planned")))
  in
  let edited = cold (get (B.put_entry paid ~replace:true (entry "payment" 190) ~plan:None)) in
  let cancelled = cold (get (B.cancel_plan edited ~id:"other" ~day:"2026-10-04")) in
  Stdio.printf "wallet: paid 180 %s, payment corrected to 190 %s; paid by %s; open plans %d\n"
    (quantity paid "wallet" "jpy") (quantity edited "wallet" "jpy")
    (Option.value_exn (List.hd_exn (B.plans cancelled)).paid_by)
    (List.length (B.open_plans cancelled));
  refused "edit paid" (B.put_plan cancelled ~replace:true (plan "planned"));
  refused "cancel paid" (B.cancel_plan cancelled ~id:"planned" ~day:"2026-10-04");
  refused "pay twice"
    (B.put_entry cancelled ~replace:false (entry "again" 200) ~plan:(Some "planned"));
  refused "edit cancelled" (B.put_plan cancelled ~replace:true (plan "other"));
  refused "cancel twice" (B.cancel_plan cancelled ~id:"other" ~day:"2026-10-05");
  refused "pay cancelled"
    (B.put_entry cancelled ~replace:false (entry "again" 200) ~plan:(Some "other"));
  refused "reuse cancelled ID" (B.put_plan cancelled ~replace:false (plan "other"));
  Stdio.printf "after the refusals: entries %d, wallet %s\n"
    (List.length (B.entries cancelled))
    (quantity cancelled "wallet" "jpy");
  [%expect
    {|
    wallet: paid 180 820, payment corrected to 190 810; paid by payment; open plans 0
    edit paid: plan-already-paid
    cancel paid: plan-already-paid
    pay twice: plan-already-paid
    edit cancelled: plan-cancelled
    cancel twice: plan-cancelled
    pay cancelled: plan-cancelled
    reuse cancelled ID: duplicate-plan
    after the refusals: entries 1, wallet 810
    |}]

let%expect_test "plan writes reject unsupported drafts without modifying the base" =
  let base = get (B.read fixture) in
  let before = text_of base in
  let put p = B.put_plan base ~replace:false p in
  refused "duplicate" (put (plan "planned"));
  refused "missing edit" (B.put_plan base ~replace:true (plan "missing"));
  refused "empty ID" (put (plan ""));
  refused "invalid date" (put { (plan "new") with day = "2026-02-30" });
  refused "unknown currency" (put { (plan "new") with measure = "usd" });
  refused "unapproved"
    (put { (plan "new") with changes = [ ("missing", Z.of_int (-1)); ("food", Z.one) ] });
  refused "empty" (put { (plan "new") with changes = [] });
  refused "zero" (put { (plan "new") with changes = [ ("wallet", Z.zero); ("food", Z.zero) ] });
  refused "unbalanced"
    (put { (plan "new") with changes = [ ("wallet", Z.of_int (-2)); ("food", Z.one) ] });
  refused "payment injection" (put { (plan "new") with paid_by = Some "missing" });
  refused "cancellation injection" (put { (plan "new") with cancelled_on = Some "2026-10-04" });
  refused "missing cancel" (B.cancel_plan base ~id:"missing" ~day:"2026-10-04");
  refused "invalid cancel date" (B.cancel_plan base ~id:"planned" ~day:"2026-02-30");
  let historical =
    get
    @@ B.read
         (fixture
         |> String.substr_replace_first ~pattern:"LOCUS\twallet\t財布\t現金\n"
              ~with_:"LOCUS\twallet\t財布\t現金\tHIDDEN\n"
         |> String.substr_replace_first ~pattern:"LOCUS\tfood\tfood\t\n"
              ~with_:"LOCUS\tfood\tfood\t\tHIDDEN\n")
  in
  Stdio.printf "cancel historical: %b\n"
    (Result.is_ok (B.cancel_plan historical ~id:"planned" ~day:"2026-10-04"));
  Stdio.printf "unchanged: %b\n" (String.equal before (text_of base));
  [%expect
    {|
    duplicate: duplicate-plan
    missing edit: unknown-plan
    empty ID: invalid-plan-id
    invalid date: invalid-date
    unknown currency: measure-scale-not-supplied
    unapproved: locus-unapproved
    empty: invalid-plan-movement
    zero: invalid-plan-movement
    unbalanced: invalid-plan-movement
    payment injection: plan-terminal-not-input
    cancellation injection: plan-terminal-not-input
    missing cancel: unknown-plan
    invalid cancel date: invalid-date
    cancel historical: true
    unchanged: true
    |}]

let%expect_test "a huge foreign plan amount survives the book.txt round trip exactly" =
  let base = get (B.read fixture) in
  let huge = Z.of_string "1234567890123456789012345678901234567890" in
  let foreign =
    { (plan "foreign") with measure = "eur"; changes = [ ("wallet", Z.neg huge); ("food", huge) ] }
  in
  let book = cold (get (B.put_plan base ~replace:false foreign)) in
  Stdio.printf "exact: %b\n"
    (Z.equal (snd (List.last_exn (List.last_exn (B.plans book)).changes)) huge);
  [%expect {| exact: true |}]

let pace_coordinate locus measure : B.coordinate = { locus; measure }

let pace book ?(measure = "jpy") ?(loci = [ "wallet" ]) ?(observed_at = "2026-10-07")
    ?(end_exclusive = "2026-10-14") () =
  B.daily_pace book ~measure
    ~pool:(List.map loci ~f:(fun locus -> pace_coordinate locus measure))
    ~observed_at ~end_exclusive

(* "loaded: days 7, pool 1000, protected 200, free 800, pace 114": the terms of
   the answer, after the state it is for. *)
let print_pace name (answer : B.daily_pace) =
  Stdio.printf "%s: days %d, pool %s, protected %s, free %s, pace %s\n" name answer.remaining_days
    (Z.to_string answer.eligible_pool)
    (Z.to_string answer.automatic_deductions)
    (Z.to_string answer.available_through_end)
    (Z.to_string answer.daily_pace_quanta)

let%expect_test
    "daily pace nets each open occurrence, protects overdue and excludes inflows and boundary" =
  let text =
    String.substr_replace_all fixture ~pattern:"ASSERT\twallet\tjpy\t1000\n"
      ~with_:"ASSERT\twallet\tjpy\t30000\nASSERT\tbank\tjpy\t0\n"
  in
  let base = get (B.read text) in
  let base =
    get
      (B.put_plan base ~replace:true
         {
           (plan "planned") with
           changes = [ ("wallet", Z.of_int (-5000)); ("food", Z.of_int 5000) ];
         })
  in
  let add book id day measure changes =
    get
      (B.put_plan book ~replace:false
         {
           (plan id) with
           day;
           measure;
           changes = List.map changes ~f:(fun (locus, n) -> (locus, Z.of_int n));
         })
  in
  let book = add base "overdue" "2026-10-01" "jpy" [ ("wallet", -4000); ("food", 4000) ] in
  let book = add book "internal" "2026-10-08" "jpy" [ ("wallet", -10000); ("bank", 10000) ] in
  let book = add book "income" "2026-10-08" "jpy" [ ("wallet", 9000); ("food", -9000) ] in
  let book = add book "net-zero" "2026-10-08" "jpy" [ ("wallet", -123); ("wallet", 123) ] in
  let book = add book "at-end" "2026-10-14" "jpy" [ ("wallet", -10000); ("food", 10000) ] in
  let book = add book "after-end" "2026-10-15" "jpy" [ ("wallet", -10000); ("food", 10000) ] in
  let book = add book "foreign" "2026-10-08" "eur" [ ("wallet", -10000); ("food", 10000) ] in
  let book = add book "cancelled" "2026-10-08" "jpy" [ ("wallet", -10000); ("food", 10000) ] in
  let book = cold (get (B.cancel_plan book ~id:"cancelled" ~day:"2026-10-07")) in
  let before = text_of book in
  let answer = get (pace book ~loci:[ "wallet"; "bank" ] ()) in
  print_pace "wallet and bank" answer;
  List.iter answer.pool_balances ~f:(fun (coordinate, n) ->
      Stdio.printf "%s=%s\n" coordinate.locus (Z.to_string n));
  List.iter answer.plan_deductions ~f:(fun (id, n) -> Stdio.printf "%s=%s\n" id (Z.to_string n));
  print_pace "wallet only" (get (pace book ()));
  let permuted = get (pace book ~loci:[ "bank"; "wallet" ] ()) in
  Stdio.printf "pool order independent: %b, no mutation: %b\n"
    (Z.equal answer.daily_pace_quanta permuted.daily_pace_quanta)
    (String.equal before (text_of book));
  [%expect
    {|
    wallet and bank: days 7, pool 30000, protected 9000, free 21000, pace 3000
    wallet=30000
    bank=0
    planned=5000
    overdue=4000
    wallet only: days 7, pool 30000, protected 19000, free 11000, pace 1571
    pool order independent: true, no mutation: true
    |}]

let%expect_test
    "daily pace follows current plan edits, cancellations, payment edits and actual refunds" =
  let base = get (B.read fixture) in
  print_pace "loaded" (get (pace base ()));
  let changed =
    get
      (B.put_plan base ~replace:true
         {
           (plan "planned") with
           changes = [ ("wallet", Z.of_int (-300)); ("food", Z.of_int 100); ("food", Z.of_int 200) ];
         })
  in
  print_pace "plan split" (get (pace (cold changed) ()));
  let cancelled = get (B.cancel_plan changed ~id:"planned" ~day:"2026-10-07") in
  print_pace "plan cancelled" (get (pace (cold cancelled) ()));
  let paid =
    get (B.put_entry changed ~replace:false (entry "payment" 300) ~plan:(Some "planned"))
  in
  print_pace "plan paid" (get (pace (cold paid) ()));
  let edited =
    get
      (B.put_entry paid ~replace:true { (entry "payment" 350) with day = "2026-10-06" } ~plan:None)
  in
  print_pace "payment corrected" (get (pace (cold edited) ()));
  let refund =
    {
      (entry "refund" 350) with
      effects = [ posting "wallet" "jpy" 350 None; posting "food" "jpy" (-350) None ];
      reversal_of = Some "payment";
    }
  in
  let refunded = get (B.put_entry edited ~replace:false refund ~plan:None) in
  print_pace "payment refunded" (get (pace (cold refunded) ()));
  Stdio.printf "payment still linked: %s\n"
    (Option.value_exn (List.hd_exn (B.plans refunded)).paid_by);
  let mixed =
    get
      (B.put_plan base ~replace:true
         {
           (plan "planned") with
           changes =
             [ ("wallet", Z.of_int (-300)); ("wallet", Z.of_int 100); ("food", Z.of_int 200) ];
         })
  in
  print_pace "plan nets inside the pool" (get (pace mixed ()));
  [%expect
    {|
    loaded: days 7, pool 1000, protected 200, free 800, pace 114
    plan split: days 7, pool 1000, protected 300, free 700, pace 100
    plan cancelled: days 7, pool 1000, protected 0, free 1000, pace 142
    plan paid: days 7, pool 700, protected 0, free 700, pace 100
    payment corrected: days 7, pool 650, protected 0, free 650, pace 92
    payment refunded: days 7, pool 1000, protected 0, free 1000, pace 142
    payment still linked: payment
    plan nets inside the pool: days 7, pool 1000, protected 200, free 800, pace 114
    |}]

let%expect_test "daily pace never substitutes a partial balance or uses mixed duplicate coordinates"
    =
  let base = get (B.read fixture) in
  refused "partial pool" (pace base ~loci:[ "wallet"; "bank" ] ());
  refused "foreign unsupported" (pace base ~measure:"eur" ());
  refused "duplicate" (pace base ~loci:[ "wallet"; "wallet" ] ());
  refused "unknown measure" (pace base ~measure:"usd" ());
  refused "mixed"
    (B.daily_pace base ~measure:"jpy"
       ~pool:[ pace_coordinate "wallet" "jpy"; pace_coordinate "wallet" "eur" ]
       ~observed_at:"2026-10-07" ~end_exclusive:"2026-10-14");
  print_pace "empty pool" (get (pace base ~loci:[] ()));
  let missing_locus = get (B.add_locus base "new") in
  refused "catalog is not zero" (pace missing_locus ~loci:[ "new" ] ());
  [%expect
    {|
    partial pool: daily-pace-balance-support-unknown:bank:jpy
    foreign unsupported: daily-pace-balance-support-unknown:wallet:eur
    duplicate: daily-pace-duplicate-coordinate
    unknown measure: unknown-measure
    mixed: daily-pace-pool-measure-mismatch
    empty pool: days 7, pool 0, protected 0, free 0, pace 0
    catalog is not zero: daily-pace-balance-support-unknown:new:jpy
    |}]

let%expect_test
    "daily pace uses calendar days including leap centuries and refuses invalid horizons" =
  let base = get (B.read fixture) in
  List.iter
    [
      ("2026-12-31", "2027-01-01");
      ("2024-02-28", "2024-03-01");
      ("1900-02-28", "1900-03-01");
      ("2000-02-28", "2000-03-01");
      ("2100-02-28", "2100-03-01");
      ("2026-10-01", "2026-11-01");
      ("0001-01-01", "0401-01-01");
      ("0001-01-01", "9999-12-31");
    ]
    ~f:(fun (observed_at, end_exclusive) ->
      Stdio.printf "%s..%s: %d\n" observed_at end_exclusive
        (get (pace base ~observed_at ~end_exclusive ())).remaining_days);
  List.iter
    [
      ("same", "2026-10-07", "2026-10-07");
      ("reversed", "2026-10-07", "2026-10-06");
      ("impossible", "2026-02-30", "2026-03-01");
      ("not leap", "1900-02-29", "1900-03-01");
      ("bad end", "2026-10-07", "2026-13-01");
      ("year zero", "0000-01-01", "0001-01-01");
      ("no trim", "2026-10-07 ", "2026-10-14");
      ("bad spelling", "2026-1-01", "2026-10-14");
    ]
    ~f:(fun (name, observed_at, end_exclusive) ->
      Stdio.printf "%s: %s\n" name
        (match pace base ~observed_at ~end_exclusive () with
        | Ok _ -> "unexpected success"
        | Error why -> why));
  [%expect
    {|2026-12-31..2027-01-01: 1
2024-02-28..2024-03-01: 2
1900-02-28..1900-03-01: 1
2000-02-28..2000-03-01: 2
2100-02-28..2100-03-01: 1
2026-10-01..2026-11-01: 31
0001-01-01..0401-01-01: 146097
0001-01-01..9999-12-31: 3652058
same: daily-pace-non-positive-horizon
reversed: daily-pace-non-positive-horizon
impossible: invalid-date
not leap: invalid-date
bad end: invalid-date
year zero: invalid-date
no trim: invalid-date
bad spelling: invalid-date|}]

let%expect_test
    "daily pace keeps huge foreign quanta and floors rather than hides negative deficits" =
  let huge = "1234567890123456789012345678901234567890" in
  let text =
    String.substr_replace_all fixture ~pattern:"ASSERT\twallet\tjpy\t1000\n"
      ~with_:("ASSERT\twallet\tjpy\t1000\nASSERT\twallet\teur\t" ^ huge ^ "\n")
  in
  let base = get (B.read text) in
  let foreign =
    {
      (plan "foreign") with
      day = "2026-10-08";
      measure = "eur";
      changes = [ ("wallet", Z.of_int (-500)); ("food", Z.of_int 500) ];
    }
  in
  let book = cold (get (B.put_plan base ~replace:false foreign)) in
  let answer = get (pace book ~measure:"eur" ~end_exclusive:"2026-10-10" ()) in
  print_pace "huge eur" answer;
  Stdio.printf "formatted: %s eur/day\n" (B.format book "eur" answer.daily_pace_quanta);
  let deficit =
    get
      (B.put_plan base ~replace:true
         {
           (plan "planned") with
           changes = [ ("wallet", Z.of_int (-1001)); ("food", Z.of_int 1001) ];
         })
  in
  print_pace "deficit" (get (pace deficit ()));
  let negative =
    get
    @@ B.read
         (String.substr_replace_all fixture ~pattern:"ASSERT\twallet\tjpy\t1000\n"
            ~with_:"ASSERT\twallet\tjpy\t-1000\n")
  in
  print_pace "negative wallet" (get (pace negative ()));
  [%expect
    {|
    huge eur: days 3, pool 1234567890123456789012345678901234567890, protected 500, free 1234567890123456789012345678901234567390, pace 411522630041152263004115226300411522463
    formatted: 4115226300411522630041152263004115224.63 eur/day
    deficit: days 7, pool 1000, protected 1001, free -1, pace -1
    negative wallet: days 7, pool -1000, protected 200, free -1200, pace -172
    |}]

let%expect_test "observe_quantities updates current balance and persists across roundtrip" =
  let base = get (B.read fixture) in
  Stdio.printf "initial wallet: %s\n" (quantity base "wallet" "jpy");
  let obs1 = get (B.observe_quantities base [ ("wallet", "jpy", Z.of_int 5000) ]) in
  Stdio.printf "after obs1: %s\n" (quantity obs1 "wallet" "jpy");
  let obs2 = get (B.observe_quantities obs1 [ ("bank", "jpy", Z.of_int 120000) ]) in
  Stdio.printf "after obs2 (wallet, bank): %s, %s\n" (quantity obs2 "wallet" "jpy")
    (quantity obs2 "bank" "jpy");
  let re_obs = get (B.observe_quantities obs2 [ ("wallet", "jpy", Z.of_int 4200) ]) in
  Stdio.printf "after re_obs (wallet, bank): %s, %s\n" (quantity re_obs "wallet" "jpy")
    (quantity re_obs "bank" "jpy");
  let cold_book = cold re_obs in
  Stdio.printf "cold after re_obs (wallet, bank): %s, %s\n"
    (quantity cold_book "wallet" "jpy")
    (quantity cold_book "bank" "jpy");
  refused "unapproved" (B.observe_quantities base [ ("unapproved_locus", "jpy", Z.of_int 100) ]);
  refused "unknown measure" (B.observe_quantities base [ ("wallet", "unknown", Z.of_int 100) ]);
  refused "zero origin collision" (B.observe_quantities base [ ("food", "jpy", Z.of_int 100) ]);
  [%expect
    {|
    initial wallet: 1000
    after obs1: 5000
    after obs2 (wallet, bank): 5000, 120000
    after re_obs (wallet, bank): 4200, 120000
    cold after re_obs (wallet, bank): 4200, 120000
    unapproved: locus-not-approved
    unknown measure: measure-scale-not-supplied
    zero origin collision: support-admission
    |}]

let%expect_test "observation after an incremental record reflects that record once" =
  let base = get (B.read fixture) in
  let spent = get (B.put_entry base ~replace:false (entry "after_obs" 100) ~plan:None) in
  Stdio.printf "after spend: %s\n" (quantity spent "wallet" "jpy");
  let observed = get (B.observe_quantities spent [ ("wallet", "jpy", Z.of_int 900) ]) in
  let cold = cold observed in
  Stdio.printf "observed: %s, cold: %s\n"
    (quantity observed "wallet" "jpy")
    (quantity cold "wallet" "jpy");
  [%expect {|
    after spend: 900
    observed: 900, cold: 900
    |}]

let%expect_test "set_locus_label validates, updates labels and preserves across roundtrip" =
  let base = get (B.read fixture) in
  Stdio.printf "initial label wallet: %s, help: %s\n" (B.label base "wallet") (B.help base "wallet");
  let updated =
    get
      (B.set_locus_label base ~id:"wallet" ~label:"Personal Wallet" ~help:"Primary cash wallet" ())
  in
  Stdio.printf "after set_locus_label: %s, help: %s\n" (B.label updated "wallet")
    (B.help updated "wallet");
  let cold = cold updated in
  Stdio.printf "cold after roundtrip: %s, help: %s\n" (B.label cold "wallet") (B.help cold "wallet");
  let updated2 = get (B.set_locus_label updated ~id:"wallet" ~label:"Cash Wallet" ()) in
  Stdio.printf "after label only update: %s, help: %s\n" (B.label updated2 "wallet")
    (B.help updated2 "wallet");
  refused "unapproved" (B.set_locus_label base ~id:"nonexistent" ~label:"Test" ());
  refused "empty label" (B.set_locus_label base ~id:"wallet" ~label:"   " ());
  refused "control char" (B.set_locus_label base ~id:"wallet" ~label:"Wallet\n1" ());
  [%expect
    {|
    initial label wallet: 財布, help: 現金
    after set_locus_label: Personal Wallet, help: Primary cash wallet
    cold after roundtrip: Personal Wallet, help: Primary cash wallet
    after label only update: Cash Wallet, help: Primary cash wallet
    unapproved: locus-not-approved
    empty label: invalid-label
    control char: invalid-label
    |}]

let%expect_test
    "original amount retains positive facts across the codec without inferring rates or support" =
  let base = get (B.read fixture) in
  let e =
    {
      (entry "orig_tx" 1200) with
      memo = Some "Paris coffee";
      original_amount = Some ("eur", Z.of_int 750);
    }
  in
  let book = get (B.put_entry base ~replace:false e ~plan:None) in
  let stored = Option.value_exn (B.find_entry book "orig_tx") in
  Stdio.printf "found orig: %s %s\n"
    (fst (Option.value_exn stored.original_amount))
    (Z.to_string (snd (Option.value_exn stored.original_amount)));
  let mono_bytes = text_of book in
  Stdio.printf "book.txt has orig: %b\n"
    (String.is_substring mono_bytes ~substring:"ORIGINAL\teur\t750\n");
  let cold_mono = get (B.read mono_bytes) in
  let cold_stored = Option.value_exn (B.find_entry cold_mono "orig_tx") in
  Stdio.printf "cold mono match: %b\n"
    (Option.equal
       (fun (m1, q1) (m2, q2) -> String.equal m1 m2 && Z.equal q1 q2)
       stored.original_amount cold_stored.original_amount);
  (* The balances and their support are not touched. *)
  Stdio.printf "wallet jpy: %s, food jpy: %s\n" (quantity book "wallet" "jpy")
    (quantity book "food" "jpy");
  Stdio.printf "wallet eur unchanged: %s\n" (quantity book "wallet" "eur");
  (* A refund keeps its target's original amount and has none of its own. *)
  let refund =
    {
      (entry "orig_refund" (-1200)) with
      day = "2026-10-04";
      memo = Some "Refund";
      reversal_of = Some "orig_tx";
    }
  in
  let rev_book = get (B.put_entry book ~replace:false refund ~plan:None) in
  let target_in_rev = Option.value_exn (B.find_entry rev_book "orig_tx") in
  let rev_in_rev = Option.value_exn (B.find_entry rev_book "orig_refund") in
  Stdio.printf "rev target orig: %b, rev entry orig: %b\n"
    (Option.is_some target_in_rev.original_amount)
    (Option.is_some rev_in_rev.original_amount);
  let refusal text = match T.of_string text with Error e -> T.code_name e.code | Ok _ -> "ok" in
  let bad_unreg_txt =
    String.substr_replace_first mono_bytes ~pattern:"ORIGINAL\teur\t750\n"
      ~with_:"ORIGINAL\tusd\t100\n"
  in
  Stdio.printf "unregistered measure book.txt refused: %s\n" (refusal bad_unreg_txt);
  (* An original amount in a Measure of scale 0 (yen) prints without decimals. *)
  let scale0_entry : B.entry =
    { e with id = "scale0_tx"; original_amount = Some ("jpy", Z.of_int 5000) }
  in
  let scale0_book = get (B.put_entry base ~replace:false scale0_entry ~plan:None) in
  let scale0_stored = Option.value_exn (B.find_entry scale0_book "scale0_tx") in
  Stdio.printf "scale 0 stored: %s %s\n"
    (fst (Option.value_exn scale0_stored.original_amount))
    (B.format scale0_book
       (fst (Option.value_exn scale0_stored.original_amount))
       (snd (Option.value_exn scale0_stored.original_amount)));
  let scale0_cold = cold scale0_book in
  Stdio.printf "scale 0 roundtrip: %b\n" (Option.is_some (B.find_entry scale0_cold "scale0_tx"));
  [%expect
    {|
    found orig: eur 750
    book.txt has orig: true
    cold mono match: true
    wallet jpy: -200, food jpy: 1200
    wallet eur unchanged: unknown
    rev target orig: true, rev entry orig: false
    unregistered measure book.txt refused: unknown-measure
    scale 0 stored: jpy 5000
    scale 0 roundtrip: true
  |}]

let%expect_test "event merchant classification LOAM-compatible end-to-end semantics" =
  let base = get (B.read fixture) in
  let e1 = { (entry "e_merch" 1200) with memo = Some "Lunch at cafe" } in
  let e2 = { (entry "e_nonmerch" 500) with memo = Some "Peer transfer" } in
  let book = get (B.put_entry base ~replace:false e1 ~plan:None) in
  let book = get (B.put_entry book ~replace:false e2 ~plan:None) in
  let classified_shop =
    get (B.classify_merchant book ~id:"e_merch" ~disposition:(B.Merchant "coffee-shop"))
  in
  let entry_shop = Option.value_exn (B.find_entry classified_shop "e_merch") in
  let classified_both =
    get (B.classify_merchant classified_shop ~id:"e_nonmerch" ~disposition:B.Nonmerchant)
  in
  let entry_nonmerch = Option.value_exn (B.find_entry classified_both "e_nonmerch") in
  let mono_bytes = text_of classified_both in
  Stdio.printf "book.txt has merchant party: %b\n"
    (String.is_substring mono_bytes ~substring:"MERCHANT\tcoffee-shop\n");
  Stdio.printf "book.txt has nonmerchant: %b\n"
    (String.is_substring mono_bytes ~substring:"NONMERCHANT\n");
  let cold_mono = get (B.read mono_bytes) in
  let cold_e1 = Option.value_exn (B.find_entry cold_mono "e_merch") in
  let cold_e2 = Option.value_exn (B.find_entry cold_mono "e_nonmerch") in
  Stdio.printf "cold mono e1 match: %b; cold mono e2 match: %b\n"
    (Poly.equal cold_e1.merchant entry_shop.merchant)
    (Poly.equal cold_e2.merchant entry_nonmerch.merchant);
  (* A shop is a description: balances and Daily Pace do not move. *)
  Stdio.printf "wallet jpy before: %s, after: %s\n" (quantity book "wallet" "jpy")
    (quantity classified_both "wallet" "jpy");
  let pace_before =
    B.daily_pace book ~measure:"jpy"
      ~pool:[ pace_coordinate "wallet" "jpy" ]
      ~observed_at:"2026-10-03" ~end_exclusive:"2026-10-05"
  in
  let pace_after =
    B.daily_pace classified_both ~measure:"jpy"
      ~pool:[ pace_coordinate "wallet" "jpy" ]
      ~observed_at:"2026-10-03" ~end_exclusive:"2026-10-05"
  in
  Stdio.printf "pace equal: %b\n"
    (Z.equal (get pace_before).daily_pace_quanta (get pace_after).daily_pace_quanta);
  [%expect
    {|
    book.txt has merchant party: true
    book.txt has nonmerchant: true
    cold mono e1 match: true; cold mono e2 match: true
    wallet jpy before: -700, after: -700
    pace equal: true
  |}]

let%expect_test "bounded history support restates past pools and survives book.txt" =
  let base = get (B.read fixture) in
  let dated id day n = { (entry id n) with day } in
  let book = get (B.put_entry base ~replace:false (dated "a" "2026-10-03" 100) ~plan:None) in
  let book = get (B.put_entry book ~replace:false (dated "b" "2026-10-05" 50) ~plan:None) in
  let show = function Ok n -> Z.to_string n | Error why -> "error:" ^ why in
  let at book loci day =
    show
      (B.pool_at_end_of_day book ~measure:"jpy"
         ~pool:(List.map loci ~f:(fun locus -> pace_coordinate locus "jpy"))
         ~day)
  in
  Stdio.printf "unsupported wallet: %s\n" (at book [ "wallet" ] "2026-10-04");
  Stdio.printf "zero-origin food: %s %s\n" (at book [ "food" ] "2026-10-02")
    (at book [ "food" ] "2026-10-03");
  let bounded = get (B.with_bounded_history book [ ("wallet", "jpy", "2026-10-04") ]) in
  Stdio.printf "start: %s\n"
    (Option.value ~default:"none" (B.bounded_history_start bounded ~locus:"wallet" ~measure:"jpy"));
  List.iter [ "2026-10-02"; "2026-10-03"; "2026-10-04"; "2026-10-05"; "2026-10-06" ] ~f:(fun day ->
      Stdio.printf "wallet %s: %s\n" day (at bounded [ "wallet" ] day));
  Stdio.printf "wallet+food 2026-10-04: %s; with bank: %s\n"
    (at bounded [ "wallet"; "food" ] "2026-10-04")
    (at bounded [ "wallet"; "bank" ] "2026-10-04");
  (* Many days at once, unordered and with a refused date, answer as one day each. *)
  let days = [ "2026-10-06"; "2026-10-02"; "2026-02-30"; "2026-10-04"; "2026-10-03" ] in
  List.iter
    [ [ "wallet"; "food" ]; [ "food" ]; [ "wallet"; "bank" ] ]
    ~f:(fun loci ->
      let pool = List.map loci ~f:(fun locus -> pace_coordinate locus "jpy") in
      Stdio.printf "%s batched as single: %b\n" (String.concat ~sep:"+" loci)
        (List.equal
           (fun a b -> String.equal (show a) (show b))
           (B.pools_at_end_of_days bounded ~measure:"jpy" ~pool ~days)
           (List.map days ~f:(fun day -> B.pool_at_end_of_day bounded ~measure:"jpy" ~pool ~day))));
  let printed = text_of bounded in
  let cold = get (B.read printed) in
  Stdio.printf "HISTORY-FROM line: %b; stable: %b; cold wallet 2026-10-04: %s\n"
    (String.is_substring printed ~substring:"HISTORY-FROM\twallet\tjpy\t2026-10-04\n")
    (String.equal (text_of cold) printed)
    (at cold [ "wallet" ] "2026-10-04");
  let cleared = get (B.with_bounded_history bounded []) in
  Stdio.printf "cleared has none: %b\n"
    (not (String.is_substring (text_of cleared) ~substring:"HISTORY-FROM"));
  let refusal rows =
    match B.with_bounded_history book rows with Ok _ -> "ok" | Error why -> why
  in
  (* book.txt needs a count wherever a history starts, and a count never shares a
     coordinate with zero-origin support. *)
  Stdio.printf "with zero-origin: %s; without a count: %s\n"
    (refusal [ ("food", "jpy", "2026-10-01") ])
    (refusal [ ("bank", "jpy", "2026-10-01") ]);
  Stdio.printf "duplicate: %s; date: %s; measure: %s\n"
    (refusal [ ("wallet", "jpy", "2026-10-04"); ("wallet", "jpy", "2026-10-05") ])
    (refusal [ ("wallet", "jpy", "2026-02-30") ])
    (refusal [ ("wallet", "usd", "2026-10-04") ]);
  [%expect
    {|
    unsupported wallet: error:history-support-missing:wallet:jpy
    zero-origin food: 0 100
    start: 2026-10-04
    wallet 2026-10-02: error:history-precedes-bounded-start:wallet:jpy
    wallet 2026-10-03: 900
    wallet 2026-10-04: 900
    wallet 2026-10-05: 850
    wallet 2026-10-06: 850
    wallet+food 2026-10-04: 1000; with bank: error:history-support-missing:bank:jpy
    wallet+food batched as single: true
    food batched as single: true
    wallet+bank batched as single: true
    HISTORY-FROM line: true; stable: true; cold wallet 2026-10-04: 900
    cleared has none: true
    with zero-origin: support-admission; without a count: support-admission
    duplicate: duplicate-bounded-history-coordinate; date: invalid-date; measure: measure-scale-not-supplied
    |}]
