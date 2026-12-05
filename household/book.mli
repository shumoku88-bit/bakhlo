(** The household book in memory: an admitted book.txt ({!Bakhlo_book_txt.Book_txt.book})
    and, for the screens, its TXs as entries. Every change is one Book_txt change,
    admitted by the specification's rules after Bakhlo's own write policies: Loci
    offered for new entries, open plans only, a Merchant set once. Balances come from
    the totals the admitted book keeps. Pure: no file access. *)

module T = Bakhlo_book_txt.Book_txt

(** Whom the household regards as supplying what an entry acquired: a party, or
    explicitly nobody. An entry without one is unclassified. *)
type disposition = Merchant of string | Nonmerchant

type posting = T.posting = { locus : string; measure : string; amount : Z.t; key : string option }
(** One signed change in the Measure's smallest unit, exactly as book.txt holds it. *)

type coordinate = { locus : string; measure : string }
(** A balance cell: one Locus in one Measure. *)

type entry = {
  id : string;
  day : string;
  memo : string option;
  effects : posting list;
  reversal_of : string option;
  exchange : (string * string) option;  (** Source and destination Effect keys. *)
  original_amount : (string * Z.t) option;
  merchant : disposition option;
}

type plan = {
  id : string;
  day : string;
  measure : string;
  changes : (string * Z.t) list;
  paid_by : string option;
  cancelled_on : string option;
}
(** A retained explicit occurrence. Payment and cancellation are disjoint terminal
    facts; a cancelled plan is not deleted or reinterpreted as a payment. *)

type t

val of_txt : T.book -> (t, string) result
(** The book of an admitted book.txt. Refuses a TX that would not read back as the same
    entry (an exchange whose legs are not the only Effects of their sign in their
    Measures). *)

val txt : t -> T.book
(** Its book.txt; [T.print] gives the bytes to save. *)

val read : string -> (t, string) result
(** The book of a book.txt text; a refusal names the format code and line, or why
    {!of_txt} refuses. *)

val print : t -> string
(** Its book.txt bytes. *)

val empty : measure:string -> scale:int -> (t, string) result
(** One Measure with its scale and nothing else. *)

val entries : t -> entry list
(** Recorded order, oldest first. *)

val entries_rev : t -> entry list
val entry_count : t -> int
val find_entry : t -> string -> entry option
val mem_entry : t -> string -> bool

val plans : t -> plan list
(** All plans, paid and cancelled ones included, in stored order. *)

val plan_is_open : plan -> bool
val open_plans : t -> plan list
val measures : t -> (string * int) list

val approved_loci : t -> string list option
(** The Loci offered for new entries (not [HIDDEN]); always [Some]. *)

val label : t -> string -> string
val help : t -> string -> string

val quantity : t -> locus:string -> measure:string -> T.quantity option
(** The current balance and the support it rests on; [None] is unknown, never zero. *)

val has_zero_origin : t -> locus:string -> measure:string -> bool

val openings : t -> ((string * string) * string) list
(** Each opening: its (Locus, Measure) and opening TX. *)

val bounded_history_start : t -> locus:string -> measure:string -> string option
(** The [HISTORY-FROM] day: every change of this coordinate from that day on is a
    recorded TX. *)

val roles : t -> (string * T.role) list

val role_of : t -> string -> T.role option
(** A Locus's role, the first listed; [None] when it has none. Build it once per
    book and ask it often: [let role = role_of book in ... role locus]. *)

val role_refusal : t -> string -> string option
(** Why a Locus cannot take an accounting role now: [suspense-no-role] for the
    unresolved holding Locus, [role-already-set] when it has one (a role classifies
    derived views and is never replaced). [None] when it can. *)

val attention : t -> T.item list * T.close list

val format : t -> string -> Z.t -> string
(** An amount at its Measure's scale: with usd at scale 2, [format book "usd" 1250] is
    ["12.50"]. Only for a Measure of the book; any other is a caller's bug
    ([Invalid_argument]). *)

val parse_amount : t -> measure:string -> string -> (Z.t, string) result
(** Positive exact decimal or arithmetic input (+, -, *, /, parentheses) at the
    Measure's scale. No rounding. *)

val parse_signed_amount : t -> measure:string -> string -> (Z.t, string) result
(** Signed or zero exact decimal input at the Measure's scale. No rounding. *)

type daily_pace = {
  measure : string;
  observed_at : string;
  end_exclusive : string;
  remaining_days : int;
  pool_balances : (coordinate * Z.t) list;
  plan_deductions : (string * Z.t) list;
  eligible_pool : Z.t;
  automatic_deductions : Z.t;
  available_through_end : Z.t;
  daily_pace_quanta : Z.t;
}

val daily_pace :
  t ->
  measure:string ->
  pool:coordinate list ->
  observed_at:string ->
  end_exclusive:string ->
  (daily_pace, string) result
(** LOAM Home d's current balance-pool guide: (exact pool balances - open-plan net
    drains before the exclusive end) / days. An unknown balance at any selected
    coordinate refuses the whole answer; overdue open plans still count; internal
    transfers and planned inflows deduct zero; integer division floors negative
    deficits. Reads no clock. *)

val pool_at_end_of_day :
  t -> measure:string -> pool:coordinate list -> day:string -> (Z.t, string) result
(** The pool at the end of [day], restated from current truth: each coordinate needs
    zero-origin (forward sum) or a history start no later than the next day with a
    current count (count minus later Effects). Anything else refuses the whole answer. *)

val pools_at_end_of_days :
  t -> measure:string -> pool:coordinate list -> days:string list -> (Z.t, string) result list
(** {!pool_at_end_of_day} for each day, from one pass over the entries. *)

type past_pace = {
  remaining_days : int;
  restated_pool : Z.t;  (** {!pool_at_end_of_day}. *)
  protected : (string * Z.t) list;  (** Plan ID and the drain set aside, in book order. *)
  available : Z.t;
  pace : Z.t;  (** [available / remaining_days], floored. *)
}

val past_paces :
  t ->
  measure:string ->
  pool:coordinate list ->
  days:(string * string) list ->
  (past_pace, string) result list
(** The guide at the end of each (day, exclusive end), in the order asked, restated from current truth
    (test/scheduled, [PAST]). Like {!daily_pace}, it protects plans due before the end
    that drain the pool, overdue ones included; a cancelled plan is never protected,
    even before it was cancelled. Unlike today, a paid plan stays protected until the
    day of its payment, because the restated pool holds only payments made by then.
    Refuses with {!pool_at_end_of_day}'s reason or a non-positive horizon. *)

val settles_plan : t -> entry -> bool
(** Whether an entry pays a plan or reverses such a payment, so that a refund of a
    plan's payment counts with the plan (History's Scheduled activity, Income &
    Expense's Scheduled split; test/reports, [INCOME-EXPENSE]). Apply it to the book
    once and reuse the result for many entries. *)

type day_activity = {
  discretionary_outflow : Z.t;
  discretionary_inflow : Z.t;
  scheduled_settled_outflow : Z.t;  (** Paid for a plan, or a reversal of such a payment. *)
  scheduled_settled_inflow : Z.t;
  scheduled_reserved_outflow : Z.t;  (** Drains released by the plans paid that day. *)
}

val quiet_day : day_activity

val day_activities : t -> measure:string -> pool:coordinate list -> (string * day_activity) list
(** The days on which the pool moved, in day order (test/scheduled, [ACTIVITY]). Each
    entry counts by its net pool effect, so moves inside the pool are quiet; one that
    pays a plan or reverses such a payment is Scheduled, others discretionary; a
    reversal on its target's day cancels both out. Reads no clock. *)

(** {1 Changes}

    Each refuses with a reason and leaves the book as it was. *)

val put_entry : t -> replace:bool -> entry -> plan:string option -> (t, string) result
(** A new entry at the end, or the entry with this ID in its place. Its Loci must be
    offered for new entries, except the Loci a replaced entry already had or, for a
    reversal, the Loci of its target (HIDDEN does not block corrections or refunds);
    [plan] pays an open plan (new entries only); a classified Merchant cannot be
    replaced. An empty memo is no memo. TX admission refusals carry the book.txt
    code as [entry-admission:<code>], including malformed exchange keys. *)

val correct_entry_date : t -> id:string -> day:string -> (t, string) result
(** Only the date; a Locus no longer offered may stay. *)

val classify_merchant : t -> id:string -> disposition:disposition -> (t, string) result
(** First classification only: [merchant-unknown], [merchant-classified], or
    [merchant-token] for a name that is not one book.txt word. *)

val put_plan : t -> replace:bool -> plan -> (t, string) result
(** A new open plan, or an open one replaced. *)

val cancel_plan : t -> id:string -> day:string -> (t, string) result

val add_locus : t -> string -> (t, string) result
(** Offer a Locus for new entries: a new one labelled with its ID, or a hidden one again. *)

val set_locus_label : t -> id:string -> label:string -> ?help:string -> unit -> (t, string) result

val pool_candidates : t -> measure:string -> string list
(** The Loci Daily Pace may spend from in [measure]: those whose current balance is
    exact, grouped by what it rests on (zero origin, then an opening, then a count),
    each group in first appearance over the entries and then the offered Loci. *)

val observation_refusal : t -> locus:string -> measure:string -> string option
(** [balance-from-records] when the balance already rests on the records (zero origin
    or an opening): a seen balance cannot be added there, only compared, and a
    difference is recorded as an entry. [None] for an unknown or counted balance. *)

val observe_quantities : t -> (string * string * Z.t) list -> (t, string) result
(** One count of current quantities reflecting every recorded TX. Older counts keep
    the coordinates not counted again. Refuses a coordinate with zero-origin or opening
    support, an unknown Measure, a Locus not offered, or a repeated coordinate. *)

val with_bounded_history : t -> (string * string * string) list -> (t, string) result
(** Replace every history start with (Locus, Measure, day) rows; each needs a count. *)

val set_roles : t -> (string * T.role) list -> (t, string) result
(** Replace the accounting roles, in the order given. Refuses a Locus without a
    [LOCUS] line or a Locus given twice. *)

val set_attention : t -> items:T.item list -> closes:T.close list -> (t, string) result
(** Replace the Attention items and closes, in the order given. *)

(** {1 Publication} *)

(** The changes the Shell publishes, with every input they need (identities and dates
    included), so applying them is deterministic. Each is the change above of the same
    name. *)
type change =
  | Put_entry of { replace : bool; entry : entry; plan : string option }
  | Correct_entry_date of { id : string; day : string }
  | Put_plan of { replace : bool; plan : plan }
  | Cancel_plan of { id : string; day : string }
  | Observe of (string * string * Z.t) list
  | Add_locus of string
  | Set_locus_label of { id : string; label : string; help : string option }
  | Classify_merchant of { id : string; disposition : disposition }
  | Set_roles of (string * T.role) list
  | Set_attention of { items : T.item list; closes : T.close list }

val apply : t -> change list -> (t, string) result
(** All changes in order, or the first refusal; never a partial book. *)
