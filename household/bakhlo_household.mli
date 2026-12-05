(** The household's modules, from the ground up. All are pure: no clock, file or
    screen. *)

module Day = Day
(** Days, written YYYY-MM-DD, and the arithmetic over them. *)

module Amount = Amount
(** Amounts as exact whole numbers of the smallest unit, typed and shown as decimals. *)

module Period = Period
(** Calendar spans and the cycles named in boundary-presets.tsv. *)

module Book = Book
(** The household book in memory: an admitted book.txt, its entries and plans, and
    every change to it. *)

module Record = Record
(** The Record form: one record or plan as typed, before Book decides. *)

module Schedule = Schedule
(** Plans in series: a new amount for all of them, the days of the coming ones. *)

module Query = Query
(** Finding records with hledger-like terms. *)

module Income_expense = Income_expense
(** Income and expense of a window by accounting role. *)

module Transactions_flow = Transactions_flow
(** What moved through each (Locus, Measure) in a window. *)

module Liquidity = Liquidity
(** Chosen balances through a named day, if no other plan comes. *)

module Multicurrency_spend = Multicurrency_spend
(** Spending per Measure in a window, never converted. *)

module Trend = Trend
(** Recorded flow per Locus over the cycle history. *)

module Stock_flow = Stock_flow
(** Why the watched balances changed between two days. *)
