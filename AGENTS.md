# Instructions for the next pit

`pit` means an AI coding assistant. Read README and `docs/HANDOFF.md` (current
state) first, then the nearest implementation/interface and the relevant parts of
`docs/SEMANTIC_CONTRACT.md`. Other docs are on-demand references, not a reading
list or a backlog. This file holds rules and user decisions only: put status in
HANDOFF, what comes next in `tasks/todo.md`, what changed and why in the commit message
and what ran with its result in `docs/VERIFICATION.md`, never here.

## Principles (user decision: 2026-10-20)

- Bakhlo is in daily use since the 2026-10-21 cutover. Code may still change freely and
  obsolete paths are deleted, but a book or config format change needs an explicit,
  user-approved migration of `../bakhlo-data` (no silent rewrite on load).
- LOAM is a behavioral reference, not a source of bugs, unsafe behavior or poor UX
  to reproduce. Keep an intentional safer or more correct difference when justified;
  document and test the difference instead of silently calling it parity.
- Before adding a mechanism, check, document or safety layer, ask what can be removed
  instead. Do not grow a protocol, format or doc to work around an earlier choice.
- User decision (2026-10-27): Bakhlo should read like a program a woodworker made by
  hand with care. Fit parts by their types instead of glue helpers; name things for
  what the household means (not an earlier design); finish the parts nobody sees
  (tests, tools, file names); prefer removing to adding; one owner per rule.
- User decision (2026-12-05): plain but carefully made, and not asserting itself, like
  folk craft (民藝). Cute (small, gentle names, speaks through examples) and beautiful
  (consistent shapes, each thing said once, nothing extra) at once. Do not play dumb, but
  use cleverness delicately: it removes something (repetition, cases) and, once
  understood, looks obvious rather than impressive. `household/amount.ml` (rewritten
  that day) shows it.
- User decision (2026-12-06): a shared part is a small question (`too_small`, `unread`,
  `date`); each caller writes the order of its checks and their words top to bottom. A
  helper with many labelled arguments, or a result type made up for it, reads as heavy.
- User decision (2026-12-05): where the plain form is slower, speed wins. Time a rewrite
  against the version before it at about 109,500 entries (or the size the screen really
  meets); slower beyond the noise (about 5%) means the faster form, with a short comment
  saying what was given up and pointing to `docs/VERIFICATION.md` for the numbers. First
  look for a form that is both plain and fast.
- User decision (2026-11-03): move toward literate programming in small readable
  pieces, using `household/amount.ml` as the first style example. Lead with concrete
  examples and the reasons for the design; keep examples executable in tests.
  Prefer useful names/layout over comments that merely paraphrase the code.
- Measure before optimizing; state the result as numbers, not adjectives.
- Report outcomes faithfully: code connected, synthetic tests, latest-data check,
  human/IME acceptance and P7/power-loss are separate claims.

## Development loop (user decision: 2026-10-18)

- Single maintainer: commit/push small, reviewed, tested slices directly to `main`.
  No branch/PR for ordinary changes; isolate only large/risky/parallel experiments.
  Never force-push or overwrite/commit another worker's uncommitted edits.
- At the start of a pass, inspect remote HEAD, pending edits and `tasks/todo.md`. The
  per-screen LOAM ledgers and the cutover checklist left with the 2026-11-09 removal
  and stay out (in Git up to `6453e14`).
- Choose one bounded slice, read its owner and dependencies, preserve existing
  features, add narrow regression checks, run `./tools/check` (it includes the bk
  command and synthetic TUI checks), review the exact diff, push. User decision (2026-11-09, from qemacs):
  the commit message says what changed and why (a subject, then one bullet per change);
  `docs/VERIFICATION.md` records only what ran and its result, not the change again;
  `tasks/todo.md` loses the item in the commit that finishes it.
  If something could not run, record **not executed**; never fabricate success,
  infer a missing balance or weaken Preview/save refusal.
- After pushing, inspect the CI run for the **matching commit SHA**
  (`core.yml`: build, samples, bk command and TUI tests, the Linux PTY lane).
  Synthetic green ≠ physical-terminal,
  IME or P7 acceptance. Investigate failures.
- Parallel AI work: agree file/function ownership first; shared Shell/API changes are
  serialized.

## Latest-data checks (user decision: 2026-10-19)

- User decision (2026-11-09): comparing with LOAM is no longer needed (the side-by-side
  workflow is in Git up to `dafc35c`).
- `./tools/household-copy refresh` copies `../bakhlo-data/book.txt` and `config/` into a
  new generation under `scratch/household-copy` (read only; a household changed while
  copying is refused and the previous CURRENT stays). Every view's before and after on
  a synthetic year is `cli/test/views.expected` (user decision 2026-11-09, as FFmpeg
  diffs its outputs against a reference); run the affected bk commands (`./ui`) on a
  household copy before and after only when real data can show what the synthetic
  year cannot (plain `./ui` opens the screens on the copy). Read-only flows only
  unless the user explicitly asks for writes; verify
  the household's bytes are unchanged afterwards.
- Then close only the AI's processes and run `./tools/household-copy clean-copies` (keeps
  the selected generation). Never fall back to originals or an old copy.
- Keep private inputs and results in ignored scratch; record only build identity,
  freshness, flows, non-private findings and limits. If copying or a binary is
  unavailable, record **latest-data check not executed**.
- This workflow authorizes no scheduler or automatic sync.

## Product

- User decision (2026-11-11): after daily use with `bk` commands alone, the household
  wants the full-screen TUI back. Plain `bk` opens the screens again (`tui/`, restored
  from `a346668`, where the 2026-11-08 decision had removed it); the `bk` line commands
  stay, in the same program. LOAM stays the behavioral reference
  for what can be recorded and seen (recording/editing, plans, balances, Daily Pace,
  reports), not for appearance. Commands ask one line at a time, show a Preview before
  every save, name things by display name (IDs are internal), align tables by display
  width and word refusals in one place. Universally useful defaults known from hledger
  (queries by account, period, memo and amount; a register with running balances; period
  columns) are welcome, implemented in Bakhlo with nothing depending on hledger.
  Budget allocation/transfer/consumption/routing and the Budget Window wait until
  actually needed — no speculative budget code. Fava and
  hledger export are out of scope (other output/diagnostics are not, without a
  separate decision). Internal structures need not match LOAM; observable results and
  safety behavior must. The cutover was done on 2026-10-21.
- Today's spending guide is Daily Pace (`bk pace`, and the Daily Pace screen). The
  commands are described in `cli/README.md`, the screens in `tui/README.md`; English
  first. User decision (2026-11-09): commands complete with Tab in bash
  (`tools/bk-completion.bash`; an fzf picker on plain `bk` was tried and removed the
  same day).
- Reports (user decision 2026-10-22): improve on LOAM rather than copy it, keeping
  what LOAM did well (I&E summary with Scheduled split, period compare). User decision
  (2026-12-10): the Trend / Locus report is removed (unused); Daily Pace keeps its trend.
  Order reports by what the household's data shows matters; default to the configured
  cycle. A Locus with bounded history must still be reported (unknown only before its
  start), never refuse the whole report.
- Exact quantities, distinct currencies, unknown versus zero, real refunds and
  cancellations matter. Never guess facts, round amounts, trim identities or skip
  unsupported input. Preserve payment-plan links and stable IDs.
- Order work by what the household uses; a LOAM feature the household never uses is
  dropped only by the user's decision. Do not infer missing operations from memo/sign/amount, or treat
  retained rows as UI usage frequency.

## Storage (user decision: 2026-10-20)

User decision (2026-10-24): the household book is the line-based `book.txt` shared with LOAM
(`docs/COMMON_FORMAT.ja.md`), with the accounting roles and Attention as its sections, rewritten
whole on every save with a save target of ≤100 ms. A change to its format needs an explicit,
user-approved migration of `../bakhlo-data` (Principles).

- One book file, `book.txt`: every save writes a temporary file, sends it to the drive, keeps the current
  file as `.prev`, renames and flushes the directory (`Book_file.publish`). No append log,
  Records, annual files or SQLite; long-term history is Git's job. The session keeps the
  in-memory book, whose state is the admitted book.txt (`Book` over
  `Book_txt.book`): a save checks and prints only what it changes. `Book_txt.change`
  must admit exactly what reading the whole printed file admits, and `Book_txt.quantity`
  must equal the specification's balance (`test/book_txt_tests.ml`). An
  S-expression book is refused, never converted on load (the one-time migration tool,
  `tools/book-txt`, is in Git history up to `6a22ba6`).
- Targets (user decision 2026-11-09, replacing the TUI-era ones): a save ≤100 ms including
  the durable flush and startup ≤100 ms at the household's size; review the storage when
  that is exceeded. At ~30 years (~110k entries) both are measured and recorded, and
  reviewed only when felt slow (then a disposable snapshot first for startup, lazy older
  years only if needed). Measure with `./tools/startup-probe`. User decision
  (2026-10-21): every household write flushes the drive cache before it is reported:
  the new file is ordered before its rename with `F_BARRIERFSYNC`, then the directory's
  `F_FULLFSYNC` (~21 ms here) flushes the cache (barrier: user decision 2026-11-09).
- Every `Book` mutation must agree with the cold reload of its book.txt: keep
  `test/book_cold_reload_tests.ml` green and extend it before adding a fast path. Its
  admission is `Book_txt.change` (the whole-file rules) after Bakhlo's write policies;
  no second admission engine, dummy Events or surrogate correction histories.
- Persistent post-save acknowledgement (P7) and power loss stay unqualified and
  separate from everyday work.

## Data and authority

- Cutover (user decision 2026-10-21): the operational household is `../bakhlo-data`
  (imported once by `./tools/import-loam`; see its `LOAM-RECORD.md`). The AI never
  writes it; only the user records. User decision (2026-12-03): no rule says only Bakhlo
  writes it; the user may record with any program they choose, today `bk` and, since
  2026-11-24 (user decision), bqn-book's Emacs screen (`../bqn-book`, the same book.txt
  in BQN). Every writer takes `book.txt.lock` and refuses a book changed since it was
  loaded, so one writes at a time and none loses another's record (bqn-book
  `tests/test_with_bk.sh`; uxn-kakeibo's exception, user decision 2026-12-04, is in
  `docs/SEMANTIC_CONTRACT.md` S1). AI
  checks use copies in ignored scratch. The user opens it with `./tools/household`,
  which on exit commits changes and pushes them to the private GitHub backup
  `shumoku88-bit/bakhlo-data` (user decision 2026-10-21); bqn-book does the same after
  each save (`bin/backup`). Never make that repository public. `../loam-data` is the frozen LOAM
  reference except for an explicit user-requested reflection of Bakhlo recording
  history (user decision: this conversation). For that request, AI may write the LOAM
  original through canonical LOAM commands/publishers, after preserving a recoverable
  backup and checking duplicates, corrections, reversals and payment-plan links.
  Never edit canonical `.loam` bytes directly or guess unsupported operations.
  `../bakhlo-data` remains the operational household; this permits no automatic synchronization
  or other recovery/write. Read-only copies and bounded retained-operation inventory
  remain approved. Keep private data and counts in ignored scratch only; never in fixtures,
  commits or public output. User decision (2026-10-20): no private household text
  (names, memos, identifiers, amounts) may enter this repository, its history or commit
  messages. `./tools/check` runs `./tools/privacy-scan` on changed files; run
  `--all` after broad doc edits. Never put private text in the scan's inputs or output.
  User decision (2026-10-21): scratch trials and captures are disposable (no rule keeps
  them); research, experiments and code off the daily-use path (Irmin, formal models, old CLI)
  live in Git history only.
- Ordinary tests use synthetic inputs. Do not build/modify the sibling Lean repository
  or copy its source without separate authorization.
- No new dependency, release or production adoption by implication.

## Development

- Prefer direct native OCaml and existing tests; no Python (use OCaml, shell or
  Expect). Add a tool or harness only for a concrete gap.
- Keep calculations pure and I/O explicit; keep inward dependencies, useful `.mli`
  boundaries, strict sequencing and fatal warnings 8/9/11. Never suppress errors to make
  an unsupported case pass. See `docs/LANGUAGE_AWARE_DESIGN_REVIEW.md` when relevant.
- Use `./tools/bootstrap`, `./tools/opam`, `./tools/check`; no global environment
  changes. Never commit environments, build output, scratch, credentials or private
  logs; scratch stays excluded from Dune and Git. For long output use `rtk git/gh`,
  `rtk test`, `rtk err` (`sqz` otherwise, not stacked).
