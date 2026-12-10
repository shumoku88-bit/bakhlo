# Verification

Types, finite tests, models, proofs and operational evidence establish different things.
None automatically certifies handwritten OCaml, external premise truth or household use.
Ordinary qualification is macOS x86_64 and Ubuntu 24.04 x86_64 (CI) with the locked
toolchain. This file keeps the last week's entries (from 2026-11-02); entries from 2026-10-20 to
2026-10-31 are in Git at `5b48008:docs/VERIFICATION.md`, earlier ones (including the bounded
Solo5-SPT engine boot) at `90a5867:docs/VERIFICATION.md`.

From 2026-11-09 (user decision) an entry names its commit (or comes in it) and says what ran and its
result, keeping synthetic checks, CI, latest-data checks, physical terminal/IME,
human acceptance and P7/power loss apart. What changed and why is that commit's message.

## Remove the Trend / Locus report (2026-12-10)

- `./tools/check` and `./tools/format --check` passed (exit 0); `./tools/privacy-scan --all`
  found no match.
- The report samples now give 66 answers with 0 failures (102 before; the 36 Trend
  answers were removed with their samples).
- Not timed: the only code left on a used path that changed is the Daily Pace chart's
  value axis, which takes back its row prefix inline. No physical-terminal check.

## Finish tui/app (2026-12-08)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- Painting, old (`bc8f1b9`) against new on the same inputs, comparing the ANSI bytes:
  `printable` over every code point below U+30000 and 20,000 random strings with
  controls and broken UTF-8; the 256 indexed colours; the border of each theme and
  intent; random styled rows (every style, nested Columns, Spans, carets, frames,
  rules, Home entrance keys, bonsai leaves, wide and control characters; an exception
  counts as a result); `render` over every render case, theme and nine sizes, then
  random keys from each. Four seeds, 1,000,222 comparisons, 77,922 screens, 0
  differences. Planted bugs in the new painting, one at a time: 28 planted, 28 caught
  (2 to 10,989 differences, two by an exception).
- First run on a real PTY (100x30), old binary against new: cancel, create (then
  the Shell and Ctrl-Q), creation refused (the directory made read-only before the
  last Enter), an unreadable book and a malformed one; the read failure shown, the
  files left, the last lines and the exit code were the same. Planted bugs in the new
  first run: 3 planted, 3 caught (the malformed book was added for the third).
- Timing (every render case in three themes at 174x43 with its ANSI bytes, median of
  21 rounds, three runs): old 2.818 / 2.782 / 2.788 ms a screen, new 2.774 / 2.776 /
  2.766, old again 2.778 / 2.792 / 2.797: within the noise.

## Name Record's focus places and the return from Original amount (2026-12-07)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The Record of `833c6ee` and this one, driven directly as in the entry below: 1,500
  runs, 129,082 keys, 0 differences. Planted bugs in the changed lines, one at a
  time (Enter on the last amount, Add row and Drop row, the focus places moved by one,
  the original amount on Ctrl-D, Ctrl-O and Enter): 8 planted, 8 caught (14 to 181
  differences). Not timed: Enter now asks at most five questions of a focus number.

## Finish tui/shell/record_session.ml handle (2026-12-07)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old Record (`833c6ee`) and the new one were driven directly, side by side: 1,500
  runs, 129,082 keys (half of them every row filled, then Ctrl-U and a Preview scrolled
  with j, Page Down, Home and End, some with a date pasted with spaces around it; 661
  through the Enable screen, 25 published), half of the runs at one terminal size and
  half at a size changed every key; comparing the screen, the result, the draft and
  the border after every key, 0 differences. The whole Shell over the same files as in
  "Finish tui/shell": 1,200 runs, 283,450 keys (604 published, 11,140 steps with writes
  stopped), 0 differences.
- Planted bugs, one at a time, in the new handle (Record 600 runs; the Shell 80 when
  Record showed none): 35 planted, 34 caught (1 to 548 differences). Not caught, and
  no input shows it: a paste on Preview ignored by `>` instead of `>=` (inserting there
  changes nothing). Two showed 0 at first: Home in a Preview (the terminal size changed
  with every key, so the next size took the scroll back before it showed; caught once
  half the runs keep one size) and the date paste kept untrimmed (caught once a date
  with spaces around it is pasted on purpose).
- Timing at 109,500 entries (the reader's keys through the Shell, each with a paint,
  median of 21 rounds, old / new / old again, ms): Tab to the full form 4.7 / 4.9 / 4.9,
  a key in the form 4.6 / 4.6 / 4.6, Ctrl-S Preview 5.3 / 5.3 / 5.3, j in the Preview
  4.5 / 4.5 / 4.5, Tab in the Preview 4.8 / 4.7 / 4.7, to Actual 564 / 560 / 567: all
  within the noise. Typing in quick capture was left out: it is the same code before and
  after, and with this book's description used 36,500 times each key takes about 33 s
  (see `tasks/todo.md`).

## Finish tui/shell (2026-12-07)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old Shell (every module but Clock, Ui_workspace and Ui_commands, which did not
  change) and the new one were driven side by side over the same files, with entry ids
  from one counter on both sides: random books (two Measures, refunds, exchanges, original
  amounts, Merchant classifications, open, paid and cancelled plans, suspense sometimes
  admitted), boundary presets, balance-view.tsv and ui-theme missing, malformed or valid;
  random keys, typed Record lines, pastes, Ctrl-Q, and scripted ways to Actual,
  Scheduled, the reports, Balances (Measure switching), Settlements (a save), Manage
  Loci (an admission), Merchant on a classified entry, the theme chooser and a full
  Record with Ctrl-U; another writer changing the book, the book unreadable then
  readable, reloads with an editor open; at 25 terminal sizes, changed mid-run;
  comparing the screen, overlay, cursor, footer, message, writes-stopped, route and
  Record visibility after every key, and every file at the end. 1,200 runs, 277,608 keys
  (600 runs published, 12,040 steps with writes stopped), 0 differences.
- Driven directly, 0 differences each: Record and quick capture (3,000 runs, 230,242
  keys, half of them every row filled then Ctrl-U, 2 to 6 rows; 1,814 through the Enable
  screen); first run's validate, initial path and screen (3,000 forms, among them an
  unreadable destination); the settings home from the environment, the settings path
  with config/ missing, empty, holding the file or unreadable, a settings save
  expecting what the file no longer holds, theme save and load, and Settlements saves
  (3,000 runs, some labels the file cannot hold).
- Planted bugs, one at a time (80 Shell runs, the direct scenes 600 to 3,000): 52
  planted, 46 caught (1 to 408 differences). Not caught, and no input reaches them: the
  theme chooser's starting place (the current theme is always listed), the candidate mark
  outside a Locus field (there are no candidates there), a caret at the right edge (a
  pane never reaches it), Next and an unknown current Measure in Measure switching (no
  screen asks for Next; the current Measure is always one of the book's), and safe_text
  (a pasted unprintable character is refused one step earlier). Twenty-one more showed 0
  at first or did not run (five were written so they did not build, one did not apply);
  after they were rewritten and scenes added (Settlements, configuration and Locus saves,
  Merchant on a classified entry, the Enable screen at height 10, every row filled for Ctrl-U, a Locus named twice in quick
  capture, the files and first run driven directly) each was caught.
- A first full run showed 57 differences: the comparison was linked from the last planted
  bug, never rebuilt. Rebuilt from the source, the same runs showed none; the run above
  is from a fresh build.
- Timing at 109,500 entries (a reader's keys through the Shell, each with a paint, median
  of seven rounds; old against old in brackets): opening Record +1.6% (+19.6%), a key in
  quick capture −2.3% (+29%), to Actual −3.7% (−0.5%), j on Actual 0.0% (−1.5%), the
  rest under a millisecond: all within the noise. Before and after, once the typed text
  is a description used many times (36,500 entries here) each key takes about 33 s and
  Tab to the full form about 50 s: quick capture's templates group past entries pair by
  pair.

## Finish tui/screens/reports (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old report screens (Income & Expense with its compare picker, Transactions Flow,
  Stock–Flow, Liquidity, Multicurrency Spend, Trend / Locus, with the old frame and
  period) and the new ones were driven side by side: 300 runs per screen and seed over
  random books (two Measures, refunds that cancel an entry, exchanges with a fee,
  original amounts, open, paid and cancelled plans, some up to five months ahead,
  zero-origin, opening, counted and bounded-history support), boundary presets and
  balance-view.tsv missing, unreadable, malformed or valid, seven todays, the Measure
  switched, books and configuration changed mid-run, reloads and saves answered; 60
  steps each of random keys, typed dates and names, and scripted ways to the compare
  picker, the table, the detail, a Run, a source change, the annotation editor and the
  series picker, at random sizes (a sixth small); comparing request, view, modal and
  every query after every key. Three seeds, 595,857 keys, 0 differences.
- Two scenes driven directly, three seeds each: the Liquidity text over 60,000 results
  with more than twelve points (14,918) or a zero change (43,488), 0 differences; the
  Day window after a scope change over 6,000 runs (1,973 reached a sliding window at
  its start), 0 differences.
- Planted bugs, one at a time, 40 runs each (the direct scenes 3,000 and 300): 83
  planted, 75 caught (10 to 3,271 differences). Not caught, and no reader could see
  them: a label equal to its id, help and print preview never open together (two), the
  same window computed again, a month shift that cannot fail on a valid day, a name over
  32 characters that typing never makes, Income & Expense listing every Measure, a
  catalog holding every Locus. Seven more showed 0 at first (no way to a compared window
  the picker no longer lists, no refund cancelling an entry, a script drawn once per
  program, a difference hidden by the next key, too few future plans, two scenes too
  rare); after the driver was fixed each was caught.
- Timing at 109,500 entries (a reader's keys on each screen, then painting, median of
  nine rounds; old against old in brackets): Income & Expense +0.7% (−2.3%),
  Transactions Flow −0.1% (−0.6%), Stock–Flow +2.3% (+1.9%), Liquidity +0.5% (+0.4%),
  Multicurrency Spend −0.1% (−0.2%), Trend / Locus −4.1% (−1.0%): all within the
  noise. Transactions Flow takes about 1.2 s a key at this size, before and after.

## Merchant party id typed as in every input box (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- Two checks in the Event Merchant scenario: 食 then Backspace leaves the party id as
  it was (merch-backspace-whole-character), and Ctrl-a types nothing
  (merch-ctrl-types-nothing). On the previous code each fails on its own (the first
  run alone, then the second with the first removed): Backspace took one byte of 食
  and left two broken bytes, and Ctrl-a typed "a".
- The party id now also refuses control characters, as every input box does
  (Line_edit.typed); the 80-byte limit is unchanged.
- CI for `4fbd111` passed.

## Finish tui/screens/editors (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old Record editors (with all nine old sessions and the old Edit_flow) and the new
  ones were driven side by side through Record_editors: 6,000 runs per seed over random
  books (Actuals in two Measures, with and without a description, open plans of two
  and three postings, one plan with no later match), each opening one of the eight
  sessions on a random target and date (Bulk, Generation and new Scheduled also when
  their creation refuses, comparing the refusal), then 80 steps of random keys, typed
  words, scripted ways to a Preview or a publication, reloads at the same or another
  revision, writes stopped now and then, every publication answered with a random
  outcome and every Defer save with success or failure, at random sizes (a third
  small); comparing state, request, footer, overlay, caret, modal and the ids taken
  after every step (without sharing). Three seeds, 1,335,760 steps, 3,008
  publications, 261 Defer saves, 1,324 steps in a Bulk Preview and 346 in a new
  Scheduled Preview, 0 differences.
- Planted bugs, about 74,000 steps each: the pane two rows lower 3,683 differences; the
  party id capped at 8 bytes 539; the cadence one place off 463; the plan changes
  positive first 276; the amount field refusing commas 873; the stopped footer shown
  when not stopped 6,038; the continuation context one row shorter 15; Bulk Enter on
  Back closing 353 (after the drive was made to reach the Bulk Preview: at first it
  never did). Two need a small pane and were caught by driving the scene directly
  (the random drive never made it): Bulk keeping the candidates' scroll on Ctrl-Enter
  1 of 8 steps, the new Scheduled Preview's End one row short 1 of 41.
- Not timed: no session reads more of the book than before.
- CI for `97a025c` passed.

## Finish tui/screens/pace (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old Daily Pace screen (with its old trend, target, what-if, why and pool) and the
  new one were driven side by side: 1,500 runs per seed over random books (entries
  around the cycle, open plans, zero-origin support for most Loci), daily-pace.tsv and
  boundary-presets.tsv missing, unreadable, malformed, foreign or valid, four todays, the
  Measure switched, 60 steps each of random keys (every overlay, period, day, scroll,
  picker and form), pool and cycle editors opened from Commands, form fields set,
  scripted cycle-boundary saves and targets just above the current pace, saves that
  succeed (and change the captured file) or fail, comparing state, request, rows,
  footer, title, overlay, caret and every query of the interface after every step
  (without sharing). Three seeds, 270,000 steps, 3,033 saves (1,949 of cycle
  boundaries), 167,380 steps in an overlay, 99,881 with a pace, 0 differences.
- Planted bugs, 24,000 steps each: the Available note dropped 3,067 differences; the
  captured bytes one byte early 164; the what-if body one row short 1,026; the target
  following the first unreachable horizon 92; O.fill keeping one row too many 653; the
  protected occurrences in reverse order 91. At first the drive caught neither the
  captured bytes nor the target (0 differences: it made no cycle-boundary save and no
  partly reachable target), so the scripted steps were added and every seed rerun.
- On 109,500 entries, best of 5: the rows 55–60 and 55 ms; a day move under 1 ms
  before and after; j in the detail 107–113 and 53–56 ms (the samples are now made once).
- CI for `1779535` passed.

## Actual keeps its Locus across a publication (2026-12-06)

- moko asked for the fix of the issue noted under "Finish tui/screens/actual".
- `./tools/check` and `./tools/format --check` passed (exit 0).
- Two checks added to the Actual workspace checks: a Locus whose entries left the
  window resets to all Loci with "Selected Locus is no longer in scope; showing all
  loci." (the notice the Event notice used to replace), and a Locus that moved in the
  list because a new entry brought an earlier one stays selected. Both fail on the
  previous code (returned-locus-gone-says-so; returned-locus-moved-stays, where the
  selection moved from assets:cash to expenses:unfiled) and pass now.
- CI for `91e04a1` passed.

## Finish tui/screens/actual (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old Actual screen (with its old workspace and period picker) and the new one were
  driven side by side: 2,000 runs per seed over random books of up to 60 entries (two
  Measures, roles with and without EXPENSE, wide amounts, Japanese and long memos, days
  near and far from today), boundary-presets.tsv missing, unreadable, malformed or holding
  a cycle, three todays, the Measure switched, a retained draft, 60 steps each of random
  keys (every pane, sort, search with typed text, the period picker, window and year
  moves, record actions), focus-day entries, book changes, reloads and saves, comparing
  state, request, rows, footer, title, subtitle, overlay, caret, context and the
  workspace queries after every step (without sharing). Three seeds, 360,000 steps,
  30,872 record actions, 5,250 drills, 53,426 steps in the picker, 49,626 typing a
  search, 0 differences. The search line now types with Line_edit.typed, which refuses
  control scalars (U+0000–U+001F, U+007F–U+009F) the old line accepted; the drive types
  printable scalars only.
- Planted bugs, 30,000 steps each: one Actual row past the end 2,603 differences; the
  search ignoring the day 9; a reopened window keeping its list tops 284; Shift-X no
  longer reversing 416; the picker's period keys reversed 2,360.
- On 109,500 entries (a cycle window), best of 7: j 5.0–5.2 ms before and after, the
  rows 10.6–11.7 and 10.8–11.5 ms, a search key 10.8–10.9 ms. The picker's Today days
  by List.sort_uniq 16.6–17.4 ms against 22.7–23.4 ms with the Hashtbl; the ledger's
  bounds stay on String.compare (6.1–8.2 ms) because min/max takes 11.5–11.8 ms.
- Noted, not changed: after a publication the "Selected Locus is no longer in scope"
  notice cannot appear, because the Loci it searches come from the book before.
- CI for `24de182` passed.

## Finish tui/screens/scheduled (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old Scheduled screen (with its old Months) and the new one were driven side by side:
  3,000 runs per seed over random books of up to 40 open plans (one-to-one and split,
  shared shapes so series form, two Measures, wide amounts), scheduled-coverage.tsv
  missing, unreadable, malformed or holding rules on six cadences and undecided, stopped
  writes, 60 steps each of random keys in every view and pane, focus-day entries, created
  pace openings, book changes, reloads and queries, saves that succeed (and change the
  captured file) or fail, comparing state, request, rows, footer, title, subtitle,
  overlay, caret and every query of the interface after every step (without sharing).
  Three seeds, 540,000 steps (141,730 in the overview, 125,714 in Plan Detail, 88,760 in
  Months, 183,796 in List), 6,721 saves, 28,794 record actions, 211,288 steps in the pace
  chooser or search, 0 differences.
- Planted bugs, 36,000 steps each: the created-pace offset dropped 57 differences; a page
  of 7 rows 56; the ▲ mark from row 2 210; single_move with its Loci swapped 9,128.
- Not timed: the changes touch only open plans and coverage rows, not the entries.
- CI for `a90e66c` passed.

## Finish tui/screens/balances (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old Balances screen (with its old Balance_items) and the new one were driven side by
  side: 6,000 runs per seed over random books (Loci with and without zero-origin support,
  so exact and unsupported balances mix), random roles, three Measures, balance-view.tsv
  missing, valid or unreadable, stopped writes, 50 steps each of random keys (both views,
  both panes, the picker, its review, print preview, observe) and picker openings from
  Commands, saves that succeed (and change the captured file) or fail, comparing state,
  request, rows, footer, subtitle, overlay, caret and every query of the interface after
  every step (without sharing). Three seeds, 900,000 steps, 485 saves, 6,194 observe
  requests, 93,824 steps in print preview, 0 differences. A positive subtotal without its
  "+" gave 33,930 differences in 300,000; repeating an unchanged picker notice gave 3,837.
- The Accounting rows and their lines on 109,500 entries, best of 10: 0.03 and 0.05 ms,
  before and after.
- CI for `91c8f93` passed.

## Finish tui/screens/attention (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old and new Attention screens were driven side by side: 20,000 runs per seed over
  random books (up to 30 entries, some touching suspense, nets zero or not) and up to 8
  matters (no due, undetermined, past, today, future), 40 steps each of random keys, form
  text, Due choices (0 to 3), stopped writes, terminal sizes and saves that succeed or
  fail, comparing state, request, drawn rows, footer, overlay and caret after every step
  (without sharing). Three seeds, 2,400,000 steps, 16,920 saves (seed 1: 1,694 resolved,
  1,696 dropped, 1,085 added), 0 differences. The newest instead of the oldest suspense
  entry gave 234,373 differences in 800,000; the Due choices shifted by one gave 438.
- The suspense scan on 109,500 entries (one in 20 touching suspense), best of 15: 8.7 to
  10.1 ms, against 9.2 to 10.9 ms before; both give the same scan.
- Loci's merged line and page keys: the Loci comparison (seed 1, 800,000 steps) again
  gave 0 differences.
- CI for `4822861` passed.

## Finish tui/screens/loci (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old and new Manage Loci screens were driven side by side: 20,000 runs per seed over
  four books (approved Loci with labels, help and suspense; a short list; Loci without
  Measures; an empty book) with random roles, 40 steps each of random keys, form text, role
  choices (0 to 6), publish and save outcomes and terminal sizes, comparing state,
  request, drawn rows, footer, overlay and caret after every step (without sharing). Three
  seeds, 2,400,000 steps, 7,395 publications, 7,087 role saves, 48,733 steps in label
  review, 0 differences. The role choices in another order gave 74,227 differences in
  800,000; other words for "no measures" gave 144,123 (the first driver had no book with
  Loci but no Measures and missed it, so that book was added).
- Not timed: the same calls in the same order.
- CI for `f10fd52` passed.

## Settlements list cut by display width (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- New scenario check `settlement-long-description-cut-by-width` and
  `settlement-rows-stay-utf-8`: a 26-cell Japanese description is drawn as its first 20
  cells and "…", and every drawn row is valid UTF-8. With the old byte cut (19 bytes and
  "...") the first check fails.
- CI for `70750f9` passed.

## Finish tui/screens/settlements (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old and new Settlements screens were driven side by side: 20,000 sets of up to 12
  commitments per seed (settled, retracted, undeclared Measure, long and Japanese
  descriptions; one in 15 unreadable), 40 steps each of random keys, form contents and
  Action choices, stopped writes, terminal sizes, and saves that succeed or fail, comparing
  state, request, drawn rows, footer, overlay and caret after every step (without sharing).
  Three seeds, 2,400,000 steps, 4,687 saves (seed 1: 547 settled, 285 reduced, 339
  retracted, 49 added), 0 differences. Settle and Reduce swapped, and two spaces before the
  Measure, each gave differences (counts not kept: the driver was deleted before the
  rerun).
- Not timed: the same calls in the same order.
- CI for `29fc106` passed.

## Finish tui/screens/observe (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old and new Observe editors were driven side by side: 20,000 editors per seed (opened
  empty or on a Balances coordinate, three books), 40 steps each of random keys (Tab and
  Shift-Tab through the six stops, e/E, arrows, Enter, Escape, typing), field contents
  good and bad, publish outcomes, reloads, a changed revision and stopped writes, comparing
  state, request, footer, overlay and caret after every step. Compared without sharing:
  with it the bytes differed only where the new form reuses one string for a field
  and the draft. Three seeds, 2,400,000 steps, 4,478 in Preview, 282 publications, 829
  stops, 0 differences. Shift-Tab going back two stops gave 82,272 differences in 800,000;
  E no longer counting as Edit gave 389.
- Not timed: the same calls in the same order.
- CI for `e0b1675` passed.

## Finish tui/screens/exchange (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old and new Exchange editors were driven side by side: 30,000 opened editors per seed,
  fields filled at random (dates, Loci, Measures and amounts both good and bad, a third of
  them filled correctly), half starting on the buttons, then 25 steps of random keys,
  terminal sizes and publish outcomes, comparing the state, the request, footer, overlay
  and caret after every step. Three seeds, 2,250,000 steps, 52,604 in Preview, 13,037
  publications, 0 differences; every refusal (date, each token, each amount, unadmitted
  Locus, equal Measures, terminal too small, conflict) appeared. Checking Source Measure
  before Destination Locus gave 1,532 differences in 750,000; another word for an empty
  description gave 8,508.
- Not timed: a check on each submit, with the same calls.
- CI for `de737a6` passed.

## Finish tui/screens/day (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old and new Selected Day screens were driven side by side on random books (up to 40
  entries and 6 Scheduled plans over three days): 4,000 books × 60 steps of random keys
  (scrolling, panes, search typing, record actions), re-entries, reloads (blocked or not)
  and resizes, comparing the state, the request, the drawn rows, footer, overlay and caret
  after every step. Three seeds, 720,000 steps (about 30% with search open), 0 differences.
  A page one row longer gave 11,076 differences in 240,000; Escape keeping the search text
  gave 39,158.
- Not timed: the same calls in the same order.
- CI for `9393c61` passed.

## Finish tui/screens/home (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old and new Home rows were drawn side by side at every width -2 to 140 and height -2 to
  60, for four dates (ordinary, empty, fullwidth, too long to fit) and two width functions
  (bytes; ASCII one cell, others two): 72,072 screens, 0 differences. Placing the body half
  way down instead of a third gave 57,744 differences.
- At 120×40 the rows take 18–21 µs, against 35–38 µs before: each row is clipped once now.
- CI for `44045b6` passed.

## One scroll step in Report_frame (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- moko chose one step (`scrolled`) for every report. The old and new `Report_frame.handle`
  were asked 3,000,000 random keys, counts (0 to 79), heights (0 to 35) and positions (0 to
  119): 2,488,273 same, 503,167 different from a position past the end (now a step from the
  end), 8,560 different paging at height 0 (now one line), 0 other differences.
- Two new checks in `report_frame_checks` pin both cases; the old frame fails the first.
- CI for `a06abce` passed.

## Report help and scroll said once (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old pieces were copied beside the new ones and asked the same questions: the Liquidity
  and Multicurrency scroll step against `Report_frame.scrolled` on 2,000,000 random counts,
  capacities (-4 to 35) and positions (-5 to 114, so past the end too); Trend's help form
  and help keys against `Report_frame.help_form` and `Report_period.handle_help` on 100,000
  random key sequences, comparing open/closed and the drawn overlay (rows and caret) at
  random sizes after every key; the help footer at widths 0 to 200. 2,624,954 answers,
  0 differences. Paging by `capacity` without `max 1`, together with `?` no longer closing
  help, gave 80,990 differences.
- Trend's help form id is now `report_help` (was `trend_help`); nothing reads it for Trend.
- Not timed: the same calls, except that Home and g in Liquidity and Multicurrency now count
  the body rows like the other scroll keys.
- CI for `a0e2fe1` passed.

## One date check and one short date (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- Five local "already canonical and real" checks became `Day.is_valid`; on 3,000,000 random
  texts (half shaped YYYY-MM-DD, half pieced from digits, separators, fullwidth digits and
  junk) `Day.is_valid s` and `Day.normalize s = Ok s` agreed every time, and no normalized
  text failed `Day.is_valid`, so the re-checks after `normalize` in the Attention, Exchange,
  Scheduled and `Edit_flow` paths could never refuse and were removed.
- The old helpers (three `short_date`s, two weekday names, the five checks, `Edit_flow.date`)
  were copied beside `Day_text.month_day`, `Day_text.weekday`, `Day.is_valid` and the new
  `Edit_flow.date` and asked the same 2,000,000 random texts (790,185 real days):
  11,580,371 answers, 0 differences.
- Per call on 1,000 real days: the date check 860 ns before, 135 ns now (one parse instead of
  a parse, a print and a second check); the weekday name 280 ns both.
- CI for `93ca3bf` passed.

## Edit_flow asks small questions (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The date correction, Scheduled cancellation and reversal sessions, now writing their own
  checks in order, were driven beside their versions from before `Edit_flow` (`cbcde84^`
  and `9391ba8^`) with the same random keys as the two entries below: three seeds of
  20,000 rounds of all three, 1,959,416 answers, 10,362 publications, 0 differences.
  Making `too_small` refuse at exactly the tall height gave 532 differences in 654,580.
- Not timed again: the same computations as the version timed below, in the same order.
- Lines: the three sessions and `Edit_flow` 371 (372 before this change, 363 before
  `Edit_flow`).
- CI for `9391ba8` passed.

## Edit_flow in the reversal session (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- A throwaway executable drove the old (HEAD) and new reversal sessions with the same
  random keys (up to 40 per session, entries of 2 to 10 postings in one or two Measures,
  terminal sizes from 32×12 to 120×40, writes sometimes stopped, start days valid and not):
  outcome, Publish payload, Preview state, day, footer and screen after every key. Three
  seeds of 20,000 sessions: 1,354,987 answers, 836 publications, 0 differences. Keeping the
  previous action when the Preview reopens gave 1,378 differences in 449,198.
- 200,000 Preview keys with a screen after each (old against new, three runs): 65.87/62.80/
  62.69 s against 66.07/62.57/62.75 s.
- Lines: the session 137 → 100; the three sessions on `Edit_flow` 363 → 259, and with its 113
  lines 9 more than before.
- CI for `cbcde84` (with `52c7e88`) passed.

## Edit_flow on two editors, a trial (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- A throwaway executable held the old (HEAD) date correction and Scheduled cancellation
  sessions beside the new ones and drove both with the same random keys (up to 30 per
  session, terminal sizes from 40×10 to 120×40, writes sometimes stopped, start days valid
  and not): outcome, Publish payload, Preview state, day, footer and screen after every
  key. Three seeds of 20,000 sessions each: 2,539,187 answers, 0 differences. Making
  "read to the end" one row stricter gave 3,132 differences in 777,388.
- 200,000 Preview keys with a screen after each (old against new, three runs): 18.46/18.57/
  18.31 s against 18.32/18.53/18.28 s.
- Lines: the two sessions 226 → 159; `Edit_flow` adds 113 (62 + 51 in its `.mli`).
- CI for `52c7e88`: see the next entry.

## Finish tui/protocol (2026-12-06)

- Read `screen.ml` and `screen.mli`: types the Shell and the screens share, and three small
  functions; every constructor and field is used outside the layer. Nothing changed, so
  nothing to compare or time.
- CI for `4fd218c` passed.

## Finish tui/book (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- A throwaway executable held the old (HEAD) `Book_detail`, `Record_browser`, `Record_lines`
  and `Settlement_data` beside the new ones and compared them on random synthetic books
  (0 to 39 entries, split and two-Measure entries, plans open, paid and cancelled) and
  random settlement files (bad days, duplicates, CRLF, missing columns): every entry's and
  plan's detail and Preview rows, amounts, filtered and sorted lists, `sync`/`move`, table
  rows, and settle/reduce/retract/add. Three seeds of 3,000 books: 874,129 answers,
  0 differences. On an earlier generator (one seed, 274,310 answers), putting Scheduled
  before Actual on the same day gave 119 differences and reading the source effect from
  the wrong column gave 446.
- On a 109,500-entry synthetic book, building the unfiltered list and selecting by
  identity took 187–223 ms with the old code and 177–216 ms with the new (six runs each).
  An explicit row comparison in place of `compare` on (family, ID) was no faster, so the
  sort stays as it was.
- CI for `7568c19` passed.

## Finish tui/kit (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- One throwaway driver over the kit's `.mli` functions (`Line_edit`, `Ui_render` clipping,
  wrapping and input text, `Ui_panel.frame`/`frame_rows`, `Ui_form` rendering, six keys of
  `handle_input` per form and its getters, `Ui_overlay.form`/`form_fits`/`centered`) was built
  against the old (HEAD) and the new kit and run on three seeds: random text with malformed
  UTF-8 and control characters, forms with focus and selections out of range, 1,440,000
  answers, 0 differences. Dropping `+ count` from the new `cycle` gave 2,654 differences in
  480,000.
- Three runs each over 2,000 forms × 30 (old against new, ms): `visible` 38.5/38.5/38.5 against
  38.2/38.9/40.5, `handle_input` 3.4/3.6/3.4 against 3.5/3.8/3.3, `render_rows`
  1,080/1,106/1,047 against 1,084/1,079/1,060, `Ui_overlay.form` 2,029/2,054/2,026 against
  2,108/2,035/2,044.
- CI for `1996360` passed.

## Finish test/ and cli/test/ (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0). Only `test/` changed; every
  expect block checks what it checked before, now with each printed number named.
- 60 single-point mutants of household, book_txt, store and cli (comparisons, `Z.add`/`Z.sub`,
  `true`/`false`, `&&`/`||`, `+ 1`/`+ 2`, ...; 10 did not build) were run against the old and the
  new tests: the same 23 caught by `test/` (one by hanging), the same 20 by `cli/test/`, the
  same 16 by neither.
- The 10,000 books the round-trip generator makes with its fixed seed are the same bytes after
  the rewrite (one MD5 over all of them, old against new).
- `dune test --force test`, three runs each: old 5.36, 4.65, 4.60 s; new 4.70, 4.72, 4.69 s.
- CI for `d9903ba` passed.

## Finish cli/line_commands.ml (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0); `views.expected` unchanged.
- The old (HEAD) and new `cli/bakhlo.exe` held 3,800 conversations on copies of the views
  test's synthetic year and its settings files: every bk command, random answers (half
  of them leaning on Enter and y) and hand-written ones for each saving flow with one
  answer replaced at random. 347 of them changed the book or a settings file (every
  saving command did at least once). Printed text, exit codes, book.txt and the four
  settings files were the same after numbering new entry IDs in order: 0 differences.
  Writing "Enter 1-12." for "Enter 1 to 12." gave 2 differences in 600.
- On the startup probe's 109,500-entry book, once each (old against new, same output
  bytes): `bk last` 24.81 against 1.12 s, `bk reg wallet` 76.15 against 4.40 s, `bk reg
  wallet 2025..2030` 2.98 against 1.62 s (loading the book is about 1 s of each).
- CI for `710e7e9` passed.

## Finish cli/command_line, scheduled_coverage and pace (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- The old (HEAD) and new `cli/bakhlo.exe` and TUI binaries ran 19 argument lists on a copy
  of `examples/book.txt` (plain, help, an unknown command, `bal`, `find`, `last 3`, `pace
  if 500`, `plans`, `r` with no input, a missing book, `--commands`, `--check`, a refused
  `--restore-copy-from`, a bare `--book`; the TUI skipping the two that open the screens):
  the same output and exit codes (10 exit 0, 4 exit 1, 5 exit 2 on the cli).
- Throwaway programs compared the old and new code: `Scheduled_coverage` (`of_string`,
  `project`, `plans_for`, `rule_for`, `upsert`, `to_string`) on 40,000 random rule files
  and plan lists, 458,093 answers; `Pace.format_pace_error` on 11 reasons and
  `Pace.resolve_date` on 300,000 typed dates, 300,011 answers; 0 differences. Reversing
  the name order of coverage rows gave 11,830 differences; matching the month or the day
  instead of both gave 2,043.
- Timing, medians of 11 in three runs (old against new): coverage `project` with 10
  rules, 300 plans and 12 months 7.22, 7.43, 7.15 against 7.31, 7.42, 7.14 ms;
  `plans_for` for the 10 rules 183, 180, 177 against 174, 174, 169 us; `resolve_date`
  25 days ahead 28.2, 28.1, 28.3 against 28.4, 28.1, 28.4 us; `format_pace_error` 18 or
  19 against 10 or 11 ns.
- CI for `16b3145` passed.

## Finish the small cli/ files (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0); `config` (file I/O) and
  `amount_refusal` are covered there (the bk command checks and the amount refusal
  examples). `draft` only lost two identity helpers.
- A throwaway program compared the old and new `Balance_view_data` (`of_string`,
  `to_string`), `Book_display.month_name` and `Attention_data.summarize` and `badge` on
  200,000 random inputs each: 1,038,443 answers, 0 differences. Letting a space into a
  balance-view word gave 4,652 differences.
- Timing, medians of 11 (old against new): `month_name` on four inputs 126 against 46 ns;
  `summarize` on 50 items 1,150 against 1,169, 1,135 against 1,151, 1,131 against 1,160
  ns; `Balance_view_data.to_string` on 10 lines 1,074 against 852 ns. Two forms tried on
  the way were slower and not kept: `month_name` as a lookup in a list of pairs (602 ns)
  and `summarize` as three counts (1,509 ns). A `filter_map` `of_string` came out 5%
  slower in three runs (1,284 against 1,347 ns); the old one stays.
- CI for `59313d1` passed.

## Finish store/book_file.ml (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0), `book_file_tests` and the
  TUI save and recovery scenarios included.
- Nothing ran `--restore-copy-from`, so the old (HEAD) and new TUI binaries ran it and
  `--copy-from` from `examples/book.txt` to a fresh file (exit 0, bytes equal), onto an
  existing file and from a text that is not a book (both exit 1, no target written): the
  same messages and exits.
- Reading the startup probe's 11,488,628-byte book (`read`), medians of 15 runs of 20:
  2.389 against 2.358 ms and 2.383 against 2.383 ms (old against new).
- CI for `c9bc8a0` passed.

## Finish book_txt/book_txt.ml (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0); the 64 common-format
  samples and `book_txt_tests` pass.
- A throwaway program (not committed) ran the old and new Book_txt on 48,000 texts: random
  books, two in three of them broken at one to three places (fields replaced, often two
  on one line; lines deleted, doubled, swapped, blanked, given CR, a bad byte or a tab;
  other kinds of line; no final newline; text after END). It compared `of_string` (value,
  or reason and line), `to_string`, `balance`, `read`, `print`, `value`, `position`,
  `id_at` and `quantity`, and then 69,963 random `change` lists on the 12,672 books that
  read: 2,413,837 answers, 0 differences. Every reason code came up. Reading a TX's ID
  before its date (which decides the reason when a line has two faults) gave 12
  differences on the first 6,000 texts.
- Timing on the startup probe's 109,500-entry book, medians (ms, old against new):
  `read` 889.7 against 891.5 and `of_string` 676.3 against 669.6 (of seven); `print` 26.0
  against 24.7, `Set_anchors` 26.1 against 25.3 (of nine). A change adding one TX: 4.51
  against 5.11 (+13%) in the first run, then 4.82, 4.86, 4.91 against 4.78, 4.82, 5.13 in
  three more (-0.9%, -0.7%, +4.5%): noise.
- CI for `7b4c04e` (run 47534117140): the first attempt failed in the Linux PTY lane with
  only `FAIL: TUI exited with code 1` in the log (the script prints nothing else); the
  failed job run again passed. The second time after `f42232f`.

## Finish household/bakhlo_household.ml (2026-12-06)

- `./tools/check` and `./tools/format --check` passed (exit 0). Only the order of the
  module aliases and their comments changed; nothing to compare or time.
- CI for `d93f86d` passed.

## Finish household/book.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0), `book_cold_reload_tests`
  included.
- A throwaway program (not committed) ran the old and new Book, with the real Book_txt,
  Amount and Day, on 20,000 random book.txt texts or empty books (exchanges with and
  without keys, taken and ambiguous legs, reversals, plans paid and cancelled,
  zero-origin, openings, bounded history, anchors): 9,210 loaded, the rest refused alike.
  On those, 112,173 random changes (every `change`, `with_bounded_history`; 36,736
  accepted) and then every query (entries, plans, Loci, quantities, `format`,
  `parse_*`, `daily_pace`, `pools_at_end_of_days`, `past_paces`, `day_activities`,
  `settles_plan`, `pool_candidates`): 2,995,273 answers, 0 differences. The changes met 42
  different refusals, every one Book's own changes give among them. With the source leg read
  before the destination, the first 4,000 books found 61 differences.
- Timing on the startup probe's 109,500-entry book, medians (ms, old against new):
  reading the whole book.txt 1,040.8 against 1,033.2 (of seven); `of_txt` 127.4 against
  124.5, `past_paces` for 31 days 9.62 against 9.56, `pool_candidates` 6.92 against
  6.87 (of 15); `put_entry` 4.65 against 4.78, `pools_at_end_of_days` 8.35 against
  8.72, `day_activities` 26.1 against 26.3 (of nine). The old Book against itself moved
  up to 3% (`of_txt`) and 4.5% (`past_paces`). `daily_pace` stays 4–8% slower, 1.5
  against 1.6 µs a call (once per screen). Sharing each TX's Effects list made
  `past_paces` and `day_activities` 7–15% slower; gathering in reverse made `of_txt`
  4–7% slower; both were dropped.
- CI for `540f24a` and `5d8d577` passed.

## Speed back where the rewrites lost it (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0). Each file was compared
  again with its version before the rewrite, on the throwaway programs of its own entry
  below: 0 differences each (multicurrency_spend 20,000 books, trend 80,000 answers,
  liquidity 100,000 questions, schedule 629,763 checks, period 563,926 answers).
- Timings, old (before the rewrite) against new; medians, same machine:
  - `multicurrency_spend` (109,500 entries, of nine, interleaved): 188.1 and 204.2
    against 181.5 and 184.3 ms. Gathering each family in its own walk was the 266 ms;
    keeping every entry's rows in a list first was 270 ms. One walk now.
  - `trend` `project` (109,500 entries, of seven): by day 29.0 against 27.3 ms, by cycle
    27.5 against 24.2; `initial_series` 32.4 against 26.6. One table keyed by
    (Locus, day) was the 34.6 and 31.7.
  - `liquidity` (2,000 open plans, of 15, interleaved): 0.461 against 0.472 and 0.478
    ms per call (the committed rewrite: 0.583). `List.mem` and a day table that grew
    were the cost; a loop instead of the fold changed nothing and was not kept.
  - `schedule` (2,000 open plans, of 15): `series` 1.009 against 1.004 ms, `series_of`
    1.032 against 1.029 (the committed rewrite: 1.358 and 1.398, from `compare` on
    pairs).
  - `period` (120 boundaries, of 15): `windows` 1.1–1.2 against 1.1–1.2 µs (the
    committed rewrite: 1.6); `cycle` for 100 days 1.51 against 0.99 ms; `read`,
    `window` and `range` within 2%.
  - `record` (109,500 entries, of 15), not changed: `open_edit` and `refund` within 1%;
    `build_transaction` 2.3–2.8 against 2.7–3.0 µs with a stub `put_entry`. Book's
    `put_entry` takes about 6.2 ms at this size (the startup probe entry below), so
    the save as a whole stays within the noise.
- CI for `4fd4afe` and `d924d9a` passed.

## Finish household/stock_flow.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0); the `[STOCK-FLOW]` answers
  pass.
- A throwaway program (not committed) ran the old and new `compute` over a stub Book whose
  balances, zero-origin, bounded starts, opening entries and current quantities are drawn
  at random (with refusals among the balances), with the real Day: 40,000 questions
  (invalid, empty and 0001-01-01 windows, mixed and duplicate selections, empty Loci),
  6,043 of them reports, 0 differences. Every support (zero-origin, bounded, before the
  bounded start, the four opening cases, observation, unsupported) and an excluded
  opening entry came up.
- Timing, 109,500 entries, three tracked cells and one liability, median of nine: 72.3 ms
  (old) against 58.4 ms (new).
- CI for `c7901fd` and `94a5381` passed.

## Finish household/trend.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0); the `[TREND]` and
  `[TREND-DEFAULT]` answers pass.
- A throwaway program (not committed) ran the old and new Trend over a stub Book with the
  real Period and Day: 20,000 random books of up to 59 entries, for `catalog`,
  `initial_series`, `history_start` and `project` with every grain and scope, seven
  observation days (invalid and 9999-12-31 included), five preset texts (none, monthly
  cycles, an ambiguous pair, a bad one) and valid or invalid selections: 80,000 answers,
  5,998 of them charts, 0 differences.
- Timing on 109,500 entries, median of seven (ms, old against new): `project` by day over
  the whole history 29.6 against 34.6, by cycle 29.3 against 31.7; `initial_series` 32.2
  against 26.3.

## One role lookup in Book (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0). The two copies moved
  into `Book.role_of` unchanged (the first listed role counts, as `List.assoc_opt`).

## Finish household/multicurrency_spend.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0); the `[MULTICURRENCY]`
  answers pass.
- A throwaway program (not committed) ran the old and new `compute`, `code` and `message`
  over a stub Book: 20,000 random books of up to 39 entries (exchanges with and without a
  fee row, original amounts on ordinary and exchange entries, Loci without a role, one
  listed twice) and windows from six days, invalid ones included: 0 differences.
- Timing, 109,500 entries all inside a three-month window, median of nine: 216.2 ms (old)
  against 266.1 ms (new). The new one walks the entries once per family instead of once
  in all; a Map for roles and pattern matches instead of `=` did not change it (209.9
  against 269.7, 218.2 against 276.4 ms). Kept for readability; the household's book is
  about a hundredth of that size.
- CI for `4615f78`, `f6bf18f` and `1b3c346` passed.

## Finish household/record.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0); the `test/records` answers
  pass.
- A throwaway program (not committed) ran the old and new Record over a stub Book (amounts
  through Amount, `put_entry` and `put_plan` refusing one day): 60,000 random books and
  forms through `open_edit`, `open_plan`, `form` (keys kept or dropped while editing),
  `split_sign`, `build_transaction` in every mode (memo kept, cleared or changed; original
  amounts in known and unknown Measures), `build_plan`, `refund` and `exchange`: 509,677
  answers, 0 differences. Not timed: each runs once per thing the household records.
- CI for `efd7957` passed.

## Finish household/period.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0); the `test/periods` answers
  pass.
- A throwaway program (not committed) ran the old and new Period on 40,000 random
  boundary-presets.tsv texts (blank, comment, CRLF, duplicate and empty names, bad and
  unordered dates, 9999 and 0001 edges, or no file) through `read`, `code`, `message`,
  `windows`, `cycle`, `window_of`, `set_preset`, `print`, `window` for every span with
  offsets −4..4, `range` for every kind, `elapsed` and `same_age`: 563,926 answers,
  0 differences. Not timed: these run a few times per view, and the only new work is
  one list of date pairs per preset line.

## Finish household/liquidity.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- A throwaway program (not committed) ran the old and new `compute`, `code`, `message`,
  `final_at_horizon` and `low_water` over a stub Book: 100,000 random questions (four
  Loci, two Measures, some balances unknown, up to nine open plans, eight days for today
  and the horizon, invalid ones included, zero to three chosen cells): 8,291 gave a path,
  the rest a refusal; 0 differences. With 2,000 open plans, a year's path took 0.456 and
  0.461 ms per call (old) against 0.571 and 0.541 ms (new).

## Finish household/income_expense.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- A throwaway program (not committed) ran the old and new `compute` and `spending` over
  a stub Book: 5,000 synthetic books of up to 49 entries (eight Loci, some without a
  role, one listed twice; Measures missing, repeated or unused; a quarter settling a
  plan) with random windows and row subsets: 0 differences. On 109,500 entries (ms,
  two runs): one month 8.4, 9.6 (old) against 8.0, 8.0 (new); a year 61.0, 57.6
  against 43.8, 43.1; `spending` of every entry 17.0, 15.4 against 16.0, 16.0. A
  first version that built lists of effects took a year in 106.7 and 98.9 ms and was
  not kept.

## Finish household/query.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0); the 32 `test/queries`
  answers pass.
- CI for `537ae3a` passed. CI for `f42232f` ([run 47525099758](https://github.com/shumoku88-bit/bakhlo/actions/runs/47525099758)):
  build and tests passed; the Linux PTY lane failed on attempt 1 (`FAIL: TUI exited with
  code 1` after Ctrl-Q) and passed on attempt 2 (failed job rerun, same commit). The same
  PTY check on macOS passed 3 times of 3 at `f42232f`. Cause not found.
- A throwaway program (not committed) ran the old and new Query over a stub Book (labels,
  amounts through Amount, strict dates): 300 synthetic books of up to 79 entries, 200
  queries each of up to three terms drawn from 44 words (every field, bad fields,
  periods and ranges at the year 0001 and 9999 edges, size operators and ranges), and
  `days` of each word: 60,044 answers, 0 differences. On 109,500 entries, `food` took
  44.6 and 42.0 ms (old) against 39.0 and 35.3 ms (new); `2026-10 amt:>1000` 5.6 and
  5.5 ms against 5.8 and 5.3 ms.

## Finish household/transactions_flow.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- A throwaway program (not committed) ran the old and new `compute` over a stub Book:
  3,000 synthetic books of up to 59 entries (1–3 effects, four Loci, two Measures,
  amounts −1000..1000) and random windows: 0 differences in rows, totals, order or
  moves. On 109,500 synthetic entries, a one-year window took 78.7 and 81.0 ms (old)
  against 81.9 and 71.2 ms (new).
- CI for `8c9a9b0` and `29a088d` passed, the Linux PTY lane included
  ([run 47523986987](https://github.com/shumoku88-bit/bakhlo/actions/runs/47523986987),
  [run 47524245393](https://github.com/shumoku88-bit/bakhlo/actions/runs/47524245393)).

## ASCII text skips the full-width table (2026-12-05)

- A throwaway benchmark (not committed, this Intel Mac, 1,000,000 calls each) timed
  the code of `cfb23d8` (before the rewrites), `8c9a9b0` and this change, in ns per
  call: `Day.normalize` 837 / 5,373 / 767; `Day.index` 980 / 4,886 / 243;
  `Day.shift_days` +1 1,459 / 5,372 / 771; `Day.shift_months` +1 2,371 / 5,393 / 813;
  `Amount.parse_positive` `1,200` 372 / 2,573 / 630 and `(500+300)/2` 895 / 6,589 /
  1,314.
- `./tools/startup_probe.exe` at 109,500 synthetic entries (the same book.txt bytes),
  `cfb23d8` against this change with `8c9a9b0`'s Schedule: cold load 1,108 / 1,134 /
  1,107 ms against 1,109 / 1,096 / 1,109 ms; save 161 against 145 ms; put_entry
  6.7 against 6.2 ms (medians of 21). The slow `8c9a9b0` table was not run at this
  size.
- The Day and Amount comparison (400,000 and 200,000 inputs, as for `85a9c7e`) gave
  0 differences; `./tools/check` and `./tools/format --check` passed (exit 0).

## Finish household/schedule.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- A throwaway program (not committed) ran the old and new Schedule over a stub Book:
  20,000 synthetic books of up to 11 open plans (1–3 rows, amounts −3..3, two-row
  plans whose sides do not balance included) for `shape`, `simple_amount`, `series_of`
  (a plan not in the book included), `series` and `change_amount`, and 200,000
  `slot` questions (seven anchors, every 1–24 months, k −100..99): 629,763 answers,
  0 differences. The `slot` example in schedule.mli was run and gives Missing, then
  2026-03-31.

## Finish household/day.ml (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0); privacy-scan checked
  5 files with no match.
- A throwaway program (not committed) ran the old and new Day on 400,000 random
  date-like inputs (full-width, mixed or doubled separators, short and long parts,
  leap days, years 0000 and 9999, shifts of ±1,000 days, ±120,000 and ±15 months,
  ±10,000 years), five edge shifts and `index` of four days in every year
  0001–9999: `normalize`, `parts`, `index`, `weekday` and the three shifts gave the
  same answer every time (0 differences). The same run gave 0 differences for
  Amount through `Fullwidth` on 200,000 inputs.
- Each example in the new comments was run by hand and gives what it says.
- CI for `85a9c7e` passed, the Linux PTY lane included
  ([run 47523149796](https://github.com/shumoku88-bit/bakhlo/actions/runs/47523149796)).

## Finish household/amount.mli (2026-12-05)

- Comments only; the signatures are unchanged. `./tools/check` and
  `./tools/format --check` passed (exit 0). The new comments' examples are
  `test/amounts` answers, except two run by hand in a throwaway program: `format` at
  scale 2 gives `12.50` for 1250, and `parse_positive` at scale 0 gives 1200 for `１，２００`.
- CI for `b62d6c3` passed, the Linux PTY lane included
  ([run 47522528601](https://github.com/shumoku88-bit/bakhlo/actions/runs/47522528601)).

## Amount rewritten plainly (2026-12-05)

- `./tools/check` and `./tools/format --check` passed (exit 0); the 78 `test/amounts`
  answers and `amount_boundary_tests` pass unchanged; privacy-scan checked 1 file with
  no match.
- A throwaway program (not committed) ran the old and new `parse_positive` and
  `parse_signed` on 300,000 random inputs each (scales 0–3, mixed half/full-width,
  tabs, unknown bytes) and `format` on 30,005 values. 123 answers differed, all of one
  kind: text that divides by zero and also holds an unreadable character (`2/0x`,
  `2/0\t`) was refused as `division-by-zero` and is now `invalid-amount`. Both refuse.
- Latest-data check: not executed (no amount the household typed can tell more than
  the comparison).
- CI for `53255fd` passed, the Linux PTY lane included
  ([run 47520960175](https://github.com/shumoku88-bit/bakhlo/actions/runs/47520960175)).

## An empty preset name is refused (2026-12-05)

- The new `set.answers` sample (empty name, three dates) failed before the change
  (`want "REFUSED\tmalformed", got "REFUSED\tother-preset:pay"`: the first date had
  become the name) and passes after it (83 answers, 0 failures).
- `./tools/check` and `./tools/format --check` passed (exit 0); privacy-scan checked
  3 files with no match.
- Latest-data check: not executed (the household's presets have a name; the change
  only refuses an empty one).
- CI for `d7e52a6` passed, the Linux PTY lane included
  ([run 47366691007](https://github.com/shumoku88-bit/bakhlo/actions/runs/47366691007)).

## Any program may record the household (2026-12-03)

- Documentation only (S1 and AGENTS.md "Data and authority"); no code changed.
- `./tools/check` passed (exit 0); its privacy-scan checked the 2 changed files with
  no match.
- Latest-data check: not executed (no behavior changed).

## Completion choices are framed (2026-12-02)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `continuation-choices-framed` check. Run against the unframed screen, it failed
  (`self-check failed: continuation-choices-framed`), so the check runs.
- A throwaway renderer (not committed) drew the synthetic continuation prompt at
  120×30 before and after the change. Before, the choices were unframed text over the
  Scheduled list. After, they sit in a `╭─ Scheduled / Completion / Existing Plan ─╮` frame
  like Review. At 60×14 the compact frame keeps all three choices.
- CI for `fab8ea6` passed, the Linux PTY lane included
  ([run 46833019777](https://github.com/shumoku88-bit/bakhlo/actions/runs/46833019777)).
- Latest-data check: not executed (a layout-only change). Physical terminal: not
  executed by the AI; moko saw the unframed screen on 2026-12-02.

## Record offers the remainder on an empty amount (2026-12-01)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `remainder-offered`, `remainder-enter-fills`, `remainder-then-preview`,
  `remainder-keeps-sign` and `remainder-needs-every-other-amount` checks. Changing the
  expected text once made `remainder-offered` fail, so the checks run.
- CI for `36bedc7` passed, the Linux PTY lane included
  ([run 46594773407](https://github.com/shumoku88-bit/bakhlo/actions/runs/46594773407)).
- Latest-data check, physical terminal/IME and P7/power loss **not executed**.

## Daily Pace History shows each day's Change (2026-11-28)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `pace-history-first-day-change-unknown-not-zero`, `pace-history-change-beside-same-day-margin`,
  `pace-history-change-not-across-cycle` and `pace-history-change-goes-first-when-narrow`
  checks; `pace-history-canonical-table-text` updated for the new column.
- Latest-data check: tmux at 150×44 on a fresh household copy (`./ui`, `d`, `h`, read only;
  the household unchanged, copies cleaned). Every History row but the first showed a Change
  equal to its Pace minus the row above's, and the selected day's summary `change` matched
  its row.
- CI for `bf0fec8` passed, the Linux PTY lane included
  ([run 46098002938](https://github.com/shumoku88-bit/bakhlo/actions/runs/46098002938)).
- Physical terminal/IME and P7/power loss **not executed**.

## Every input box edits through Line_edit (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- tmux at 100×30 on a synthetic copy of `examples/book.txt` (deleted afterwards),
  binary before and after, the same keys: quick capture `lunch` ←← `Z`, the full
  form `ab` ← `X` Home `Y` End Backspace (`YaX`) and Shift-Tab `x/` Backspace.
  The three captures were byte-identical.
- CI for `ed09de8` passed, the Linux PTY lane included
  ([run 43436213034](https://github.com/shumoku88-bit/bakhlo/actions/runs/43436213034)).
- Human/IME acceptance (user report, 2026-11-13): after `ed09de8` the user recorded
  one Actual with a Japanese memo in WezTerm and reported no problem typing it or
  moving the cursor. Which screen was used was not stated; the saved record was
  seen on a read-only household copy.
- P7/power loss **not executed**.

## Form text fields have a cursor; one line-editing rule (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `line-edit-keys` and `form-text-has-a-cursor` checks; every existing form check
  still passes.
- tmux at 100×34 on a synthetic copy of `examples/book.txt` (deleted afterwards):
  in Exchange, Source Measure `jpy`, ←←, `x` showed `jx|py`.
- CI for `2bb72d7` passed, the Linux PTY lane included
  ([run 43435045343](https://github.com/shumoku88-bit/bakhlo/actions/runs/43435045343)).
- Physical terminal/IME and P7/power loss **not executed**.

## Record panels drawn with the shared panel border (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0).
- tmux captures on a synthetic copy of `examples/book.txt` (deleted afterwards),
  binary before and after, at 80×24, 120×40, 50×16 and 34×12: the quick capture,
  the full form, the Original amount editor and an empty-Save refusal were
  byte-identical (16 pairs).
- CI for `2f8bc5f` passed, the Linux PTY lane included
  ([run 43433637683](https://github.com/shumoku88-bit/bakhlo/actions/runs/43433637683)).
- Physical terminal/IME and P7/power loss **not executed**.

## Reports read period and scroll keys in one place (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), including the
  existing report scenario and frame checks and the new
  `tf-capital-g-selects-last-row` (fails on the previous code, where G was read as g).
- Liquidity and Multicurrency Spend gain g/G through the shared scroll model; no
  check reads their scroll yet.
- Latest-data check not executed: key handling only; the synthetic report checks
  drive every changed screen.
- CI for `2238f5d` passed, the Linux PTY lane included
  ([run 43432664782](https://github.com/shumoku88-bit/bakhlo/actions/runs/43432664782)).
- Physical terminal/IME and P7/power loss **not executed**.

## One daily-pace.tsv reader; bk pace pool refuses what it cannot read (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `pace-pool-file-reads-whole-or-not-at-all` examples and
  `bk-pace-pool-refuses-a-file-it-cannot-read` (a usd file is left byte-identical);
  the screen's foreign-Measure check expects the new sentence.
- Latest-data check: `./ui pace` on the selected household copy (read-only)
  answered from its three-line pool as before.
- CI for `1f6adc2` passed, the Linux PTY lane included
  ([run 43431731801](https://github.com/shumoku88-bit/bakhlo/actions/runs/43431731801)).
- Physical terminal/IME and P7/power loss **not executed**.

## Daily Pace screen answers through Pace (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0); the What-if and
  Target plan checks in `pace_integration_checks.ml` now run against `Pace`.
- Latest-data check on a throwaway copy of the household copy (deleted
  afterwards), the binary before and after the change: `bk pace`, `bk pace if 500`,
  `bk pace if +500` and an interactive `bk pace target` printed byte-identical
  output, and tmux captures (120×40) of the Daily Pace screen and its What-if with
  500 typed were identical. Outputs were compared, not recorded.
- CI for `498b570` passed, the Linux PTY lane included
  ([run 43430512944](https://github.com/shumoku88-bit/bakhlo/actions/runs/43430512944)).
- Physical terminal/IME and P7/power loss **not executed**.

## Amount refusals worded once (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `amount-refusals-name-the-field-and-the-limit` examples (every sentence in
  `cli/amount_refusal.ml`, produced from the core's own parsers) and
  `exchange-names-the-refused-amount`; the Record, original-amount and `bk r`
  checks now expect the new sentences.
- Latest-data check not executed: only refusal wording changed, and every
  refusal path that has a check runs on synthetic books. Settlements, Observe and
  bulk plan amounts have no wording check (Observe and bulk showed the bare code
  before).
- CI for `37e36c0` passed, the Linux PTY lane included
  ([run 43428077557](https://github.com/shumoku88-bit/bakhlo/actions/runs/43428077557)).
- Physical terminal/IME and P7/power loss **not executed**.

## Stock–Flow reads balance-view.tsv like every other reader (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `balance-view-reads-only-what-bakhlo-writes` examples and two more refused
  Stock–Flow files (a comment line, a blank line).
- Latest-data check: the selected household copy's `balance-view.tsv` has no
  comment or blank line, so its Stock–Flow selection reads the same before and
  after. Stock–Flow itself was not opened on the copy.
- CI for `dea3997` passed, the Linux PTY lane included
  ([run 43427389462](https://github.com/shumoku88-bit/bakhlo/actions/runs/43427389462)).
- Physical terminal/IME and P7/power loss **not executed**.

## Trend on the shared calendar, backspace and month names (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), including the Trend
  checks of short/long dates and day annotations, and the new
  `month-name-reads-two-digit-months-only` examples.
- Latest-data check not executed: no displayed text should change, and the
  synthetic Trend and Scheduled checks cover the changed paths.
- CI for `d9062f2` passed, the Linux PTY lane included
  ([run 43426066174](https://github.com/shumoku88-bit/bakhlo/actions/runs/43426066174)).
- Physical terminal/IME and P7/power loss **not executed**.

## TUI: unused draft wording removed, Stock–Flow uses the shared footer (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0). No check reads
  Stock–Flow's footer; the removed literal was byte-identical to `Report_frame.footer`
  (compared in the diff).
- Latest-data check not needed: no displayed text or behaviour changed.
- CI for `268cefb` passed, the Linux PTY lane included
  ([run 43425818760](https://github.com/shumoku88-bit/bakhlo/actions/runs/43425818760)).
- Physical terminal/IME and P7/power loss **not executed**.

## TUI Exchange and Record Ctrl-O: the same offered Measures (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `exchange-offers-measures`, `orig-integration-offers-other-measure` and
  `orig-amount-offers-other-measure` checks; the original-amount checks that typed a
  Measure into the empty field now clear the offered one first or take it with Enter.
- Latest-data check on a throwaway copy of the household copy (deleted afterwards),
  after one `bk fx` into ils: `bk` in tmux at 120×40 showed the Exchange form with
  `Source Measure: jpy` / `Destination Measure: ils`, and Record → Tab → Ctrl-O showed
  `Measure: ils|`. The copy was written; the household was not.
- CI for `f40cc97` passed, the Linux PTY lane included
  ([run 43421318573](https://github.com/shumoku88-bit/bakhlo/actions/runs/43421318573)).
- Physical terminal/IME and P7/power loss **not executed**.

## bk fx / original amount: the Measure used last is offered (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `bk-offers-the-measure-used-last` check; the existing `bk-fx-records-an-exchange`
  and `bk-r-adds-an-original-amount` still pass unchanged.
- Latest-data check on a throwaway copy of the household copy (deleted afterwards):
  after one exchange into ils, `bk fx` offered `Into Measure [ils]` and `bk r` → `o`
  offered `Original Measure [ils]`. The copy was written; the household was not.
- Before this change, a read-only travel rehearsal on a throwaway copy ran `bk fx`
  (jpy→ils twice), `bk r` in ils, `bk r` with an ils original amount, `bk check`
  of an ils wallet and the Multicurrency Spend screen (tmux, 140×42): all saved
  and displayed; the ils wallet balance stays unknown until a `bk check`.
- CI for `f3a2e80` passed, the Linux PTY lane included
  ([run 43420032923](https://github.com/shumoku88-bit/bakhlo/actions/runs/43420032923)).
- Physical terminal/IME and P7/power loss **not executed**.

## Daily Pace: average spent over the displayed days (2026-11-13)

- `./tools/check` and `./tools/format --check` passed (exit 0), with the new
  `pace-history-average-spent-*` and `pace-detail-average-spent` checks and the three
  updated Selected day line-order checks.
- Latest-data check: `./tools/household-copy refresh`, then `./ui` in tmux at 97×46 on
  the copy: Daily Pace / 10d showed the full `Average spent` line unclipped in History
  and in Selected day (amounts not recorded); the household's `book.txt` MD5 was the
  same before and after; `clean-copies` kept the one copy.
- CI for `2071634` passed, the Linux PTY lane included
  ([run 43357838162](https://github.com/shumoku88-bit/bakhlo/actions/runs/43357838162)).
- Physical terminal/IME and P7/power loss **not executed**.

## The TUI restored (2026-11-11)

- `./tools/check` passed: build of `@all`, every sample and core test, the bk command
  checks, the synthetic TUI checks (`tui/`), `arch_check: ok` with
  `test/arch.t`, `test/household.t` on the launcher's new target, and the privacy scan
  (233 changed files; `./tools/privacy-scan --all`, 527 files, no match).
  `./tools/format --check` passed.
- `tools/ci-tui-pty _build/default/tui/app/bakhlo_tui.exe examples/book.txt` passed on
  macOS x86_64 (four PTY sizes, keys, resize, Ctrl-Q, cold reopen, bytes unchanged).
- On a synthetic copy of `examples/book.txt` the program printed `bk help` (first line:
  open the screens) and `bk bal`, and plain `--book` opened the Home screen in tmux.
- Latest-data check: `./tools/household-copy refresh`, then `./ui` in tmux on the copy
  opened Home, Actual, Balances, Daily Pace and Scheduled and left with exit 0, no
  refusal text on any of them (screen contents not recorded); the household's
  `book.txt` MD5 was the same before and after; `clean-copies` kept the one copy.
- `bakhlo.opam.locked` is the file of `a346668` again, not a fresh `opam lock`.
- CI for `09c2380` passed, the Linux PTY lane included
  ([run 43029052997](https://github.com/shumoku88-bit/bakhlo/actions/runs/43029052997)).
- Not executed: a physical terminal with the macOS IME, human acceptance, a write through the screens on household data,
  P7 and power loss.

## Blank line after the launcher's Running line (2026-11-09)

- moko ran `bk` with the edited `tools/household` and saw the blank line. `dune runtest
  test` showed `test/household.t` one blank line short in 14 runs; `dune promote`
  accepted them. `./tools/check` and `./tools/format --check` passed.

## Unused dependencies removed (2026-11-09)

- Product libraries (household, store, cli, the probe) no longer list base or sexplib0;
  parsexp is out of bakhlo.opam. `./tools/opam lock .` regenerated the lock: parsexp
  gone, base, sexplib0, csexp, dune-configurator and ocaml_intrinsics_kernel now
  with-test (50 locked, 34 with-test). `./tools/check` and `./tools/format --check`
  passed. Not executed: a fresh switch installed without test packages.

## Tab completion instead of fzf (2026-11-09)

- The fzf picker on plain `bk` (`092594a`) is removed: plain `bk` again prints today's
  pace and the list and exits. `cli/test/completion.expected`, written by hand from the
  command table, matched what `tools/bk-completion.bash` offers for eight typings, under
  bash 5.3 (dune) and the system bash 3.2. `./tools/check` and `./tools/format --check`
  passed. Not executed: Tab in the household's own shell (it needs the `source` line and
  the launcher's next build, which brings `--commands`).

## The save Preview as every list (2026-11-09)

- The hand-built `bk pay` Preview (plan line, heading, one passbook line), worked out
  from the widths first, matched; `./tools/check` and `./tools/format --check` passed;
  `views.expected` unchanged. `bk r` on a scratch book showed a split as two lines.

## Ctrl-C still backs up (2026-11-09)

- Synthetic household with a local bare remote, in a `script` pseudo-terminal: one record
  saved, `y` to another, Ctrl-C at its Date prompt. New launcher: "Interrupted: …",
  committed and pushed, exit 130. The previous launcher, run the same way, left the saved
  record uncommitted; its next ordinary run committed and pushed it.

## Picking a command with fzf (2026-11-09)

- Hand-built checks with a stand-in fzf: the picked line gives its words; the menu
  holds every command and fzf is told to match the words only (`--nth=1`); Esc (exit
  130) runs nothing. `./tools/check` and `./tools/format --check` passed.
- Real fzf 0.70.0, `--filter` with the same options on the command list: `sh` gives shop,
  `to` the four todo commands, `reg` reg, `cash` nothing (it is only in descriptions).
- Real fzf in a `script` pseudo-terminal: the menu draws (32/32) and Esc runs nothing;
  typed letters did not reach the query there (fzf's cursor-position query gets no
  answer without a terminal emulator). **Not executed:** typing in a real terminal.

## One house style for bal, plans, month, report ie and footers (2026-11-09)

- `views.expected` changed only where intended: bal gained a heading and lost `+`,
  plans reads from-to, month names its first column, report ie separates Measures by a
  blank line, and the last footer reads "10 of 305 records". Hand-built bal, plans,
  month and last lines were worked out from the widths first; two were wrong (the
  heading `account` is the widest cell; `カード` is 6 cells) and were corrected by
  recounting, not by copying the output. `./tools/check` and `./tools/format --check`
  passed.

## bk loci in each account's Measures (2026-11-09)

- A hand-built `bk loci` (dollars only, both Measures, a new account), worked out from
  the column widths first, matched. `views.expected` changed only in `bk loci`: USD cash
  75.00 usd, Travel a second line in usd. `./tools/check` and `./tools/format --check`
  passed.

## bk reg in two passbook columns (2026-11-09)

- The hand-built `reg wallet` lines, worked out from the column widths first, matched the
  output. `views.expected` changed only in the three `reg` views. `./tools/check` and
  `./tools/format --check` passed. Not executed: physical terminal and IME.

## Records as a passbook writes them (2026-11-09)

- `views.expected` diff read line by line: `find`, `last` and `day` gained a heading and
  lost the signs and repeated Measures; the exchange is two lines (Bank 16,000 jpy,
  USD cash 100.00 usd); no other view changed. `./tools/check` (with the updated
  hand-built `find`, `day` and `last` lines) and `./tools/format --check` passed.
- `bakhlo --book … edit` on a scratch book with a split, an exchange and a plain
  record: numbers on each record's first line only, continuation lines aligned.
- Not executed: physical terminal and IME.

## Every view against a synthetic year (2026-11-09)

- `cli/test/views.ml` generated its year (305 records, 33 plans, an exchange, an
  original amount, a refund, matters and the four settings files) and printed 18
  read-only commands; all admitted and ran, 272 lines, written to `views.expected`.
- `./tools/check` passed with it; with one character of `views.expected` changed it
  failed (exit 1) on the diff, and `dune promote` restored the reference.
  `./tools/format --check` and `./tools/privacy-scan` passed.
- Found by reading the output: `bk loci` shows a dollar account as "unknown jpy"
  (in tasks/todo.md).

## A barrier before the rename, one full flush (2026-11-09)

- Throwaway step timings (scratch, median of 21, two runs each): the first sync as
  `F_BARRIERFSYNC` took 1.0 ms at 1,000 entries and 1.9–2.4 ms at 109,500, against
  20.5–26.7 ms as `F_FULLFSYNC`; the directory's full flush rose from 20.4 to 23.4–23.7 ms
  at 109,500. Save totals 45.1–45.5 → 25.0–26.4 ms and 154.7–155.8 → 137.4–142.6 ms.
- `startup_probe detail` on the change (real `Book_file.publish`): 25.9 ms at 1,000
  entries (47.9 ms before), 150.3 ms at 109,500 (163.1 ms before).
- `./tools/check` (incl. interrupted and killed writer tests) and `./tools/format --check`
  passed. CI runs fsync on Ubuntu, as before (no `F_BARRIERFSYNC` there).
- **Not executed:** power loss (P7/power-loss stays unqualified).

## Where a save's time goes (2026-11-09)

- A throwaway program in ignored scratch repeated `Book_file.publish`'s steps on synthetic
  books from `startup_probe gen` (macOS x86_64, OCaml 5.4.1, median of 21 saves, ms):

  | step | 1,000 (0.1 MiB) | 36,500 (3.6 MiB) | 109,500 (11.0 MiB) |
  |---|---:|---:|---:|
  | admit (`Book.apply`) | 0.1 | 0.4 | 3.2 |
  | print (`Book_txt.print`) | 0.3 | 8.4 | 22.7 |
  | digest of the new bytes | 0.3 | 7.3 | 20.9 |
  | unchanged check (read + digest) | 0.5 | 9.8 | 31.9 |
  | create and write the temporary file | 0.3 | 2.0 | 7.9 |
  | full sync of the file | 20.8 | 23.9 | 27.0 |
  | read back the temporary file | 0.2 | 4.3 | 15.4 |
  | link `.prev`, rename | 2.0 | 1.9 | 2.7 |
  | full sync of the directory | 20.5 | 20.3 | 20.6 |
  | read back book.txt | 0.3 | 4.6 | 13.9 |
  | sum | 45.3 | 82.8 | 166.1 |

- At 109,500 entries the live book is 94.9 MiB; `startup_probe detail` there gives a
  163.1 ms save, matching the sum.
- qemacs's save (read in `buffer.c`): renames the old file to `file~`, writes in place,
  requests no flush and detects outside changes by mtime and size only. None of it is
  adopted: Bakhlo's flushes and content checks are user decisions or intentional.
- Not executed: a save on a copy of the household book (a write flow).

## Display widths against Unicode 16.0 (2026-11-09)

- Compared `Width.cells` with widths from Unicode 16.0.0 `EastAsianWidth.txt` (SHA-256
  `43adc76c…5d5b`; W/F two, Mn/Me none, the rest one, as qemacs's generator): about
  10,900 code points in 464 ranges differ (scripts and file in ignored scratch).
- Latest-data check, read only: a fresh `./tools/compare refresh` copy of the household
  book.txt and config has no character whose width differs. The household was unchanged;
  `clean-copies` ran afterwards.
- Not executed: alignment in a physical terminal (WezTerm's own width rules).

## The startup probe is built by dune (a15187d, 2026-11-09)

- `./tools/check` and `./tools/format --check` passed; CI for `a15187d` succeeded.
- `./tools/startup-probe 1000` ran from the dune-built probe (synthetic, macOS x86_64):
  save with full sync 47.9 ms (median of 21), `Book_txt.read` 7.4 ms, cold load
  8.5–12.8 ms.

## One way to choose in every bk command (858b489, 2026-11-09)

- `./tools/check` passed (build, samples, bk command checks, privacy scan), with new checks
  `bk-r-enter-takes-the-first-locus`, `bk-r-letters-narrow-the-loci` and
  `bk-todo-done-narrows-by-text`. CI for `858b489` succeeded.
- `./tools/format --check` was not run before that commit (it was wrongly taken to be
  unavailable); its formatting came in the next commit, after which the check is clean.
- **Not executed:** latest-data paired comparison (no Core change), physical terminal and IME.

## The TUI is removed (2026-11-09)

- User decisions: the TUI goes once the bk commands cover what the household uses
  (2026-11-08); settlements, never used here, are dropped; the remaining reports are not
  added for now. `tui/` (about 43,800 lines with its checks), `tools/tui`,
  `tools/ci-tui-pty`, `tools/arch` with `test/arch.t`, the paired-UI example and the CI PTY
  lane are deleted (in Git up to `a346668`). Notty and uutf are no longer dependencies.
- `cli/` holds the commands and the few pure helpers they used from the TUI (Draft
  wording, Book_display, Locus roles, Attention, coverage rules, balance view), plus
  `Width` (an own East Asian width table instead of Notty), `Config` (settings files beside
  the book) and `Pace` (today's pace, What-if and target plans, moved from the Daily Pace
  screens). The pace breakdown is printed as a table. Plain `bk` prints today's pace and
  the command list. `tools/household` builds and runs `cli/bakhlo.exe`; its cram test
  follows; `./ui` runs bk commands on comparison copies or the synthetic preview.
- `./tools/check` exited 0: all samples, the launcher cram test and every bk check (now
  `cli/test/cli_checks.exe`) pass, including the hand-built Japanese table lines with
  the new width table. Real-terminal IME use is not qualified.
- Docs follow (same day): the TUI-only docs (TUI ownership, UI direction, the per-screen
  LOAM gap ledger, the five-area diff ledger, the cutover checklist) are in Git up to
  `6453e14`; ARCHITECTURE describes cli/store/household/book_txt; `tasks/todo.md` keeps the
  plan and open decisions. cppo, ocamlbuild and topkg (Notty's build tools) left the lock
  too: 51 locked packages.

## bk reg, month, report ie, day (2026-11-08)

- `bk reg <account> [terms]` lists an account's records with the balance at the end of
  each day from `Book.pools_at_end_of_days` (`?` where unsupported, never guessed);
  `bk month [period]` income/expense by month (`Income_expense`), `bk report ie` one
  window by account (default the current cycle), `bk day [date]` records and due plans.
  `Query.days` exposes period words. Tried on synthetic books; `./tools/check` exited 0
  (the every-command check runs each).
- Follow-up: hand-built expected lines for all four views on a book with roles (a
  supported and an unknown day-end balance, a month, a window by account, a day with
  an overdue plan) passed on the first run; a wrong balance made the check fail.

## bk todo (2026-11-08)

- `bk todo` lists open Attention matters with their due state; `add`, `done` and `drop`
  add, resolve and drop one, saved as the book's Attention section through the single
  writer (`Attention_data`'s rules). A CLI check pins the list (a past due marked `!`)
  before and after a matter is done; a wrong line failed. `./tools/check` exited 0.
- Settlements (the commitment trial sidecar) were not moved: the household has no
  `settlements.tsv` (only the file's presence was checked, not read), so whether to keep
  or drop the feature is left to the user.

## bk fx and original amounts (2026-11-08)

- `bk fx` records an exchange; its construction moved from the Exchange screen into
  `Record.exchange` (keys `exchange-source` / `exchange-destination`, refusals
  `same-measure` and `non-positive-amount`), which the screen now calls; the screen's
  own same-Measure check went, the core's refusal keeps its wording. `o` at Save in
  `bk r` / `bk pay` adds an original amount and reviews the same rows again.
- Four hand-written FX samples in `test/records/forms.answers` (with and without memo,
  same Measure, a hidden Locus refused by Book) passed on the first run. CLI checks pin
  the saved exchange and original amount; a wrong amount failed. The pay Preview check
  was updated for the longer Save prompt. `./tools/check` exited 0.

## Daily Pace settings as commands (2026-11-08)

- `bk pace pool` chooses the pool from `Book.pool_candidates` (exact-current balances
  grouped by support; moved from the pool picker, which now calls it), `bk pace cycle`
  edits the current preset through `Period.set_preset` (moved from the cycle editor:
  replace or add a preset, refuse unless today's single cycle is that preset's, new
  refusal `other-preset:<name>`; `Period.print` writes the file back), `bk pace if`
  and `bk pace target` reuse the What-if and target-plan functions. Settings files are
  replaced only if they still hold what was read (`Shell_files.write_config`, now
  addressed by the book path).
- Samples: `test/periods/set.answers` (9 hand-written edits: extend, no cycle,
  another preset, malformed, new file, two presets) and a pool candidates line in
  `test/loci`; all passed on the first run. CLI checks pin both saved files and a
  hand-computed what-if (-4,995 a day); a wrong answer made it fail. `./tools/check`
  exited 0.

## bk check and bk loci (2026-11-08)

- `bk check` saves balances seen outside (Observe). A balance resting on the records (zero
  origin or an opening) is not overwritten: book txt refuses that overlap
  (`support-admission`), so the command compares it and shows the difference to record
  instead; `Book.observation_refusal` owns that rule. `bk loci` lists accounts with role and
  balance; `add`, `name`, `role` add an account, rename it and give it a role once
  (`Book.role_refusal`, now also used by the Loci screen with its wording). Hiding an
  account existed neither in Book nor in the TUI and is not added.
- `test/loci/rules.answers`: 7 hand-written answers (roles once, suspense, seen balances
  over zero origin, opening, counted and unknown), all passing on the first run; a wrong
  OBSERVE answer failed at its line. CLI checks pin the comparison table (built by hand),
  a saved seen balance and each Loci change. `./tools/check` exited 0.

## Record corrections as commands (2026-11-08)

- `bk edit` / `date` / `refund` / `shop` choose a record with `bk find` terms, newest first
  (number, or more terms to narrow). Edit corrects rows (keys kept), memo and date through
  Record; date moves only the date; shop sets the shop once. The refund rule moved from
  `tui/shell/publication.ml` into `Record.refund` (the TUI calls it, wording unchanged);
  its memo is now "Refund: <memo>" instead of naming the original's internal ID (the
  link stays in `REVERSAL-OF`). Book refusals are worded in one place in the CLI.
- Samples: six hand-written REFUND answers in `test/records/forms.answers` (refund with
  keys, without memo, with original and shop not carried, unknown, already refunded, a
  refund itself), all passing on the first run. CLI checks pin each correction's book
  text and a worded refusal; a wrong refund memo made the check fail. The command table
  now builds commands from the words after them, so help and dispatch stay one table.
  `./tools/check` exited 0.

## bk find (2026-11-08)

- User decision: TUI replaced by `bk` commands (AGENTS Product, `tasks/todo.md`). First
  of the remaining commands: `bk find` lists records matching every term, hledger-style:
  a plain word in a Locus name/ID or memo, `acct:`, `memo:`, periods (`2026`, `2026-10`,
  `2026-10-05`, `A..B`, `date:`), amounts (`amt:1200`, ranges `amt:1000..` that need no
  shell quoting, `>`/`<` forms). Rules in `household/query.ml`; a word shaped like a period
  but invalid is refused, never searched for.
- `test/queries/find.answers` pins 32 hand-written queries (first run: 0 failures after
  the expect count; dropping one expected record failed at its line). CLI checks pin the
  printed table, the count and a worded refusal. `./tools/check` exited 0.

## bk plans (2026-11-08)

- User request: the Scheduled operations as commands. `bk plans` prints each series (to,
  from, next amount, next and last day filled, open count; overdue, and the cadence and
  first missing month when `scheduled-coverage.tsv` watches it). `bk plans more` fills the
  coming months from the last plan (a month without its day is dated by the person or
  skipped), `amount` re-prices a series from a day on, `cancel` cancels chosen plans
  (numbers and ranges). Each previews and saves its changes together through
  `Book_file.publish`; rules are `Schedule`'s.
- Synthetic checks with hand-built lines: the series list with its heading, filling with
  a missing 31st, a re-price from a day, an unchanged re-price writing nothing, and a
  chosen cancellation. All passed on the first run; a wrong missing month made the list
  check fail. `./tools/check` exited 0. Not executed: household use.
- Follow-up from first household use (a transfer copied from earlier rows with a new
  amount, and trying `q` to leave the plan list): the last earlier row now offers the
  balance of the rows above it, earlier-row amounts are grouped, and an answer that
  matches no plan or series says how to quit (Ctrl-D) without reprinting the list.
  Checks pin both; a wrong hand line count was replaced by the whole expected text.
  CI for `8d172e7` passed on its fifth attempt (attempts 1-4 failed at `setup-ocaml`
  with HTTP 504, before any build step).
- Follow-up (user request): after a saved record or payment, `bk r` / `bk pay` ask
  "Record another?" / "Pay another?" (Enter: no). The next one works on the book as saved,
  so its earlier rows include the one just saved and no conflict arises; a check pins
  this, and using the book from before the save made it fail.
- Follow-up (user request): `bk help` lists every command, and an unknown command prints
  the same list (exit 2). One table in `tui/app/command_line.ml` both dispatches and
  lists them; a check requires every listed command in the help and runs each on a
  synthetic book (no answers: it stops and writes nothing). Adding a command missing
  from the help made it fail.
  CI for `77555f9` first failed in the Linux PTY matrix ("TUI exited with code 1", no
  other output); the same matrix passed locally on macOS and the rerun of that job
  passed. Recorded as an unexplained one-off, not a fix.

## Plans in series move to the core (2026-11-08)

- Before the `bk plans` commands: grouping open plans into series (same Measure and
  signed Loci), the batch amount change and the replenishment date rule moved from the
  Scheduled editors into `household/schedule.ml`; the bulk and generation editors call it
  and keep their wording. An unreachable refusal went (an admitted plan always has both
  sides). `test/scheduled/series.answers` pins 17 hand-written answers (series, a series
  from a plan, five amount changes, eight dates incl. leap years and missing days); the
  first run had 0 sample failures (only the count in the expect line was off), and a
  wrong leap-day answer failed at its line. TUI self-check exited 0.

## Line commands bk r and bk pay (2026-11-08)

- User request: try recording without the TUI first. `bk r` records an Actual and `bk pay`
  pays a plan with one-line answers (`tui/app/line_commands.ml`): Locus by the screens'
  prefix candidates (one is taken, several are numbered), Enter on an amount balances
  the rows, a memo recorded before offers its earlier rows, plans are listed oldest first
  (overdue marked) and Enter through the Preview pays as planned; `e` edits the rows.
  Rules are `Record`'s, refusals and the Preview are the screens' (`Draft`,
  `Book_display`), the save is `Book_file.publish` against the loaded session.
  `tools/household` passes its arguments to the binary, so commit and backup are unchanged.
- Synthetic checks in the TUI self-check: prefix and numbered picks, the balancing
  default, earlier rows, a refused amount worded as on the screen then fixed, EOF and
  `n` writing nothing, paying as planned and with an edited amount (PAID-BY written), and
  a book changed meanwhile refused as a conflict. `./tools/check` exited 0. A first run
  failed on the refusal case because the editor duplicated the balance rule; the rule
  was left to the core. Not executed: IME composition in a real terminal, household use.
- Follow-up (user request): `bk bal` prints the Balances Current rows and `bk pace` today's
  Daily Pace with its `?` breakdown, from the same config files (the screens' pool/window
  resolution and Current rows are now callable without a screen). A synthetic check
  pins hand-worked answers (-83,900 free over 17 days, -4,936 a day); changing that
  answer made the check fail.
  One `./tools/check` run right after editing `tools/household` failed in the architecture
  check (`Sys_error ../../tools/household`): it walks the whole tree but declares only
  `tui/` and dune files as inputs, so it raced Dune refreshing that copy. The rerun
  exited 0; the check's inputs are not changed in this slice.
- Follow-up (user report: `bk bal` and the plan lists were hard to read): lists are now
  tables padded by display width (a wide character takes two cells), text left and
  amounts right, so Japanese names no longer shift the columns and long names are not
  cut. Covers `bk bal`, the plan list of `bk pay`, the Locus choices and earlier rows of
  `bk r`. The synthetic checks pin hand-built lines, including a Japanese-named Locus;
  one extra space there made the check fail.
- Follow-up (user: the `[ID]` after each name made the columns ragged): `bk` lists name
  a Locus by its display name only; the ID (the book's internal name) is added only when
  two Loci share a label, and a Locus whose label is its ID shows the ID. Pinned by a
  synthetic book with a shared label; one extra space there made the check fail.
- Follow-up (user decision): the `bk pay` list drops the plan ID (internal, e.g. an
  imported `scheduled-NN`): a plan is its day, Loci and amounts, and typing narrows to
  plans moving a Locus whose display name or ID starts with the answer. Narrowing by a
  plan ID prefix no longer selects (checked by reverting the check's input). The
  Preview still names the plan, as on the screen.
- Follow-up (user request): `bk` has its own Preview without IDs: the plan it pays by
  its due day, the day and memo, and each row by display name (the screens' Preview,
  with plan, entry and Locus IDs, is unchanged in the TUI); "Saved." no longer names
  the new entry ID. A hand-written Preview is pinned; a wrong due day made it fail.

## Lighter docs (2026-11-08)

- User request: make the docs lighter. VERIFICATION keeps the last week (from 2026-11-02);
  older entries stay in Git at `5b48008`, and every link to them in docs, `tasks/todo.md`
  and examples became a permalink at that commit. HANDOFF is a short current state (its
  dated log is in Git at `5b48008`). The finished performance/GADT study and the stopped
  admitted-types study are in Git only (pointers in HANDOFF and `tasks/todo.md`).
  tui/README lost stale scope, sharing-plan and Stock–Flow text now owned by the
  ledgers and samples. Docs and tui/README: about 7,250 -> 3,200 lines.
- `./tools/check` exited 0; `./tools/privacy-scan --all` found no match.

## One sample format and reader (2026-11-08)

- The six sample folders share one format (`test/README.md`): `#` notes, `USE <name> <file|->`
  context, one-line or `END<KIND>` block questions, reprint-and-compare by
  `test/samples.ml(i)`; runners keep only their per-kind answers. Every `cases.tsv`,
  `.changes` and `.pace` file went (95 files): notes became `#` lines, change samples
  became `APPLY` blocks in one `changes.answers` per folder. A script compared every
  APPLY block with the old change lines, expected code, before-book and pace answers
  (no difference). Counts unchanged: amounts 78, periods 73, reports 102, common
  format 5+59, Scheduled 14/14/27, Actual changes 13/41.
- Record: `OPEN ENTRY|PLAN` replaces EDITABLE, POSTINGS and PAY-DRAFT (10 questions);
  MOVEMENT went. An admitted book has no empty, zero or unbalanced Movement or undeclared
  Measure, and a form has one Measure and positive amounts, so `movement_fault`,
  `of_effects`, `pair` and their screen messages were unreachable and were removed
  (`Record.open_edit` / `open_plan` remain; `movement:unbalanced` is now `unbalanced`).
  Dropped as unreachable: EDITABLE unknown-scale, POSTINGS invalid / unknown-scale and
  five MOVEMENT faults. Record questions: 37 -> 28 (10 OPEN, 18 FORM).
- Breaking one answer each in reports, scheduled, records changes and forms gave four
  `FAIL <file>:<line>` lines; restored. `./tools/check` and `./tools/tui --self-check`
  exited 0. Started by omp, which stopped on its usage limit; finished by hand.

## Record form tidy and one amount rule (2026-11-08)

- User decision: the Original field reads amounts with `Amount.parse_positive`, as the
  Record rows do. `12,34.5` is now refused (it was read as 1234.5), and arithmetic
  and full-width digits are accepted; saved Original amounts are unchanged. The
  separate Original parser and its 19 `ORIGINAL-INPUT` answers were removed; the
  rule is pinned by `test/amounts/`, and two screen checks pin the field wiring
  (misgrouped comma refused, `(10+20)/2` gives 15.00 eur); breaking the second failed.
- `Record.mode` holds only Actual modes; Scheduled modes are the screen form's
  (`Draft.mode`), so `build_plan` takes `~editing` and lost its impossible branch.
  The one-case `Multiple` became the record `Record.content`; the unreachable
  `day-invalid` was removed (`Day.normalize` returns real days only).
- `./tools/check` and `./tools/tui --self-check` exited 0. Latest-data paired
  comparison not executed.

## Actual recording answer samples (2026-11-08)

- Hand-written, synthetic contracts: `test/records/` has 54 Book changes
  (13 exact after-books, 41 refusals) and 56 Record questions; `test/amounts/`
  has 78 parse/format answers. Scheduled and Actual share one change runner.
  Reasoning was written before execution in ignored `scratch/omp-briefs/records-notes.md`.
- `household/record.ml` owns form construction, movement faults, edit eligibility,
  plan prefill and the Original field's distinct decimal grammar. Screens keep
  their messages; Book_txt admission and saved bytes remain unchanged.
  Put_entry now carries `entry-admission:<code>`; publication keeps its old wording.
  Follow-up: Merchant refusals are Book codes (`merchant-classified`, `merchant-unknown`,
  `merchant-token`, which now also refuses a space), and date corrections and
  classifications carry `entry-admission:<code>` too; the runner no longer translates.
- First command: compilation stopped on two docstrings; the next on two missing
  wrapper exports. First executing run: zero new-sample mismatches, one obsolete
  coarse-code assertion. Three deliberately wrong answers each failed, then were
  restored. Covered old assertions/dead bindings were removed; no test module or
  dune stanza was deleted. UI/key/draft/no-write/cold-reload checks remain.
- Format/apply, full check and TUI self-check exited 0. The real synthetic PTY
  smoke passed four sizes, startup keys and narrow Record Preview refusal with
  unchanged book bytes. The gates and `privacy-scan --all` were rerun independently
  before commit and exited 0. Latest-data paired comparison not executed (no displayed
  answer changed; Record screen text is pinned by the TUI checks); no IME or P7 claim.

## Remaining report calculation samples (2026-11-08)

- User request: move the report calculation rules still asserted by old tui checks
  into the samples. Delegated to omp (parent Codex, deepseek subagents) in Rex with
  a written brief; omp did not commit. 46 report questions (102 in all) and 15
  period lines (73) were written by hand with the arithmetic noted before running,
  including `TREND-CATALOG`, `ELAPSED` and `SAME-AGE`. The only production change
  moves I&E's comparison windows into `Period.elapsed` / `Period.same_age`,
  unchanged.
- First run: every answer that ran matched; one sample book refused
  `section-order` (HISTORY-FROM after ANCHOR) and was reordered without touching
  its answers. Three deliberately wrong answers each failed, then were restored.
- The matching calculation assertions and dead fixtures left the Liquidity,
  Multicurrency, Stock–Flow, Trend projection and I&E frame checks; screen text,
  formatting, the twelve painted Liquidity rows, no-write, cache and cold-reload
  checks remain, and omp's reviewer added explicit checks for the painted
  Liquidity dates and exchange memo.
- Claude re-derived four samples by hand (Liquidity path, Stock–Flow bounded and
  whole-history windows, Trend history start and negative floor, the leap year),
  read the diff, and ran the gates itself (below). Synthetic only.
- `./tools/check`, `./tools/tui --self-check`, `./tools/format --check`,
  `./tools/privacy-scan --all`: exit 0 (102 report answers, 73 period answers). No
  displayed answer changed, so no screen capture was taken.

## Scheduled answer samples (2026-11-08)

- User request: before a later Zig rewrite, pin plan creation, replacement,
  cancellation, payment by an Actual and today's Daily Pace as language-neutral
  answers. `test/scheduled/` holds one synthetic base book and 22 samples
  (10 applied with exact `book.txt` after, 12 refusals with reason, 11 Pace
  questions with exact answers); `test/scheduled/README.md` defines the files.
- The after files and Pace numbers were written by hand from the rules, not
  printed from Bakhlo. `test/scheduled_tests.ml` runs them through `Book.apply`
  and `Book.daily_pace`: all 22 matched on the first run. Three deliberately
  wrong answers (a Pace day value, a refusal code, a CANCELLED date) each
  produced a failure, then were restored.
- `./tools/check`, `./tools/tui --self-check` and `./tools/format --check`: exit 0.
- Not covered: the past-day Pace (History) treatment of paid, reversed and
  cancelled plans still lives in `tui/screens/pace/daily_pace_trend.ml`.
- Follow-up, user decision A: `COMMON_FORMAT` said HIDDEN never refuses
  corrections or refunds, but `Book.put_entry` refused them. Now a correction may
  keep its entry's own Loci and a reversal may use its target's; any other HIDDEN
  Locus is still `locus-unapproved`. Four hand-written samples were added
  (12 applied, 14 refused, 11 Pace answers, 0 failures). `book_cold_reload_tests`
  now expects the correction and refund to save and a correction into a new HIDDEN
  Locus to refuse; the Actual scenario reaches the correction Preview and saves
  the refund on its own copy, keeping the plan paid. LOAM still refuses both;
  this is recorded as an intentional difference. Real-data comparison of this
  change **not executed**.
- Follow-up, at the user's request: History's plan rules moved from
  `tui/screens/pace/daily_pace_trend.ml` into `household/book.ml`. `past_paces`
  owns the past-day guide (a paid plan stays protected until its payment day; a
  cancelled plan is never protected) and `day_activities` the per-day split
  (Scheduled payments and their refunds, the protection released on the paying
  day, same-day reversal pairs cancelled). Today's guide and past days share
  one `protected_plans` rule. The screen keeps period resolution and wording.
  Samples gained `PAST` and `ACTIVITY` questions written by hand (14 applied,
  14 refused, 27 Pace answers, 0 failures on the first run); a wrong PAST pace
  and a wrong released amount each failed, then were restored.
- `./tools/check`, `./tools/tui --self-check` (existing Daily Pace History,
  activity and change checks unchanged), `./tools/format --check` and
  `./tools/privacy-scan --all`: exit 0.
- Before (`c9a14ae` export) and after binaries; fresh `./tools/compare refresh`.
  `scratch/history-core-20261108/capture.sh` at synthetic and latest-copy
  120×36/80×24: all five presets, a day seven days back, its Selected day detail
  and its End scroll read byte-identical before/after; presets, the past day and
  the detail differ from each other, so the flows were reached. Original, copy and
  synthetic digests unchanged; owned tmux closed; `clean-copies`: exit 0. LOAM
  was not driven (no displayed answer changed).
- Follow-up, at the user's request: periods. `Day` moved from `tui/book` into
  `household/`; Book and History now count days through it instead of their own
  copies. `household/period.ml` owns boundary-presets.tsv reading, the cycle of a
  day, Day/Month/Year/Cycle/Previous/All windows and the Daily Pace History
  ranges; `Boundary_presets` and History's and the Trend report's own copies were
  removed, and `Period_window` only adds report labels. One rule changed: Actual
  and the reports picked the first preset covering today, while Daily Pace and
  the Trend report refused; all now refuse (`ambiguous:<day>`). The household's
  presets do not overlap. Wording: "Cycle not configured…" and Daily Pace's
  missing previous cycle now read as the shared Period messages.
- `test/periods/` (README, 10 samples, 58 question/answer lines) written by hand;
  `test/periods_tests.ml` agreed on the first run, and two wrong answers each
  failed before being restored. The old `boundary_presets_checks` cases are now
  samples. `./tools/check`, `./tools/tui --self-check`, `./tools/format --check`,
  `./tools/privacy-scan --all`: exit 0.
- `scratch/period-core-20261108/capture.sh`, before (`5d905a1` export) and after,
  fresh `./tools/compare refresh`: Daily Pace presets 1–5, Actual at its window,
  `[`, `]]`, `{`, and the period picker with `l`, `l`, `hhh`, at synthetic and
  latest-copy 120×36/80×24. Latest copy: byte-identical throughout. Synthetic: the
  only difference is the missing-previous-cycle message (and its wrap); every
  other capture is byte-identical. Digests unchanged; owned tmux closed;
  `clean-copies`: exit 0.
- Report period screens, same binaries, fresh generation (`reports.sh`, `trend.sh`):
  Income & Expense, Transactions Flow and Stock–Flow through periods 1–5, Cycle
  `[` `]]`, Month `[`; Income & Expense table and compare picker; Trend / Locus
  open, `←` `←` `→→→`, finer grain and `←`; Liquidity and Multicurrency open,
  Multicurrency `[` `]]`. Synthetic and latest copy 120×36/80×24 (Trend / Locus
  moves on the latest copy only): 36 + 6 flows per size, all byte-identical
  before/after; the moves change the screen, so they were reached. Synthetic
  Stock–Flow and Trend / Locus stay unavailable (no balance-view.tsv or Locus
  selection) identically before and after. Digests unchanged; owned tmux closed;
  `clean-copies`: exit 0.
- Follow-up, at the user's request: reports and Actual's totals. `test/reports/`
  (README, one synthetic book with two currencies, an exchange, a refund, a
  role-less Locus and three plans; a separate book of Original-amount witnesses)
  holds 29 hand-written questions: EXPENSE-TOTAL (Actual day header and period
  windows), INCOME-EXPENSE, TRANSACTIONS-FLOW, STOCK-FLOW, TREND, TREND-DEFAULT,
  LIQUIDITY and MULTICURRENCY. `tui/app/test/report_answers.ml` reprints each
  block from the report screens' calculations (Actual now exposes
  `expense_sums` under its text total): 29 answers, 0 failures; every hand answer
  matched, the only fixes being in the sample files (a section order in the witness
  book; an answer line read as the block end, now `BALANCE-START`/`BALANCE-END`); three
  deliberately wrong answers each failed, then were restored. No displayed
  answer changed, so no screen capture was taken.
- `./tools/check` (runs the 29 answers), `./tools/tui --self-check`,
  `./tools/format --check` and `./tools/privacy-scan --all`: exit 0.
- Pinned as current behavior: report refusal reasons are English sentences, not codes.
- User decision (2026-11-08): the samples showed Income & Expense counting the
  refund of a plan's payment as other spending while History counted it with the
  plan. Now `Book.settles_plan` (pays a plan or reverses such a payment) owns the
  rule for both; the February window answers Scheduled −80000, other 0, and the
  old answer fails (1 failure), 29 answers, 0 failures. The I&E help line now
  reads "Scheduled: paid for a plan, or its refund" (a longer first try wrapped
  mid-word at 120×36, so it was shortened). LOAM links Scheduled by the payment's
  correction root; whether a refund falls under it was not checked, and LOAM was
  not driven.
- Before (`974d7e4` export) and after binaries, fresh `./tools/compare refresh`,
  `scratch/ie-refund-20261108/capture.sh` at 120×36/80×24. Synthetic (the
  test/reports book): the February summary split and the February and March
  tables move the refund from other to Scheduled, and the help line changes;
  the other flows are byte-identical. Latest copy: Income & Expense open,
  periods 2–5 and twelve months back with their tables (31 flows) are
  byte-identical; only the help line differs. Digests unchanged; owned tmux
  closed; `clean-copies`: exit 0. `./tools/check`, `./tools/tui --self-check`,
  `./tools/format --check`, `./tools/privacy-scan --all`: exit 0.
- Follow-up, at the user's request: report calculations move into the core so that
  the core and its samples hold every rule. `household/income_expense.ml`,
  `transactions_flow.ml`, `liquidity.ml` and `multicurrency_spend.ml` own them and
  read the book's own roles; the screens keep labels, order by label and text.
  The answer runner calls the core for these four. 29 answers, 0 failures;
  `./tools/check`, `./tools/tui --self-check`, `./tools/format --check`: exit 0.
  Then `household/trend.ml` (the screen copy is removed; grain and scope names
  stay in the screen), `stock_flow.ml` (the screen passes its window label) and
  `Income_expense.spending` for Actual's day and window totals; Actual and Trend
  read the book's roles, not a separate list. The answers moved to
  `test/reports_tests.ml`, which needs only the core; a wrong BALANCE-START
  failed there, then was restored. 29 answers, 0 failures; `./tools/check`,
  `./tools/tui --self-check`, `./tools/format --check`: exit 0.
- Before (`d6200ef`) and after binaries, fresh `./tools/compare refresh`,
  `scratch/report-core-20261108/capture.sh`: all six reports through their
  period keys, four months back and ahead, the I&E table and compare picker, the
  Transactions Flow detail, Trend moves, and Actual's window, `[` `]]` `{` and
  period picker, on the test/reports book (with balance-view), the synthetic
  book and the latest copy at 120×36/80×24: 69 flows each, 414 captures, all
  byte-identical; 49 and 64 distinct screens per size (samples, latest), so the
  flows were reached. Digests unchanged; owned tmux closed; `clean-copies`: exit 0.
- Follow-up, at the user's request: report refusals as codes. Liquidity,
  Multicurrency Spend, Stock–Flow and Trend / Locus refuse with a variant whose
  `code` is language-neutral (`overdue:<plan>`, `no-cycle:<day>`, …) and whose
  `message` is the screen's sentence, unchanged except two Stock–Flow date
  sentences that still began with "loam:". Refusals an admitted book cannot reach
  (an invalid plan or entry day, a missing exchange leg) were removed instead of
  coded; Book refuses those on read and save. Samples: TRACK and LOCUS lines now
  name their Measure (the TREND header lost its own), 25 new refusal questions (28 in
  all) and two cases (no presets; two overlapping presets, with one day only one
  covers) were written by hand. 55 report
  answers, 0 failures on the first run; a wrong code failed, then was restored.
- `./tools/check`, `./tools/tui --self-check`, `./tools/format --check`: exit 0.
  Before (`4a01e8a` build) and after, fresh `./tools/compare refresh`, the same
  `capture.sh`: 414 captures byte-identical (69 flows per dataset and size). The
  copy and fixture digests are unchanged. The original book.txt digest changed
  during the run: the user recorded through `./tools/household` (file 11:17:43,
  its commit 11:17:45, the user's session still open); the AI only opened copies.
  Owned tmux closed; `clean-copies`: exit 0.
- Follow-up, at the user's request: Stock–Flow's support reasons as codes.
  `Stock_flow.missing_support` (`no-support`, `empty-cell`, or a Book history code)
  has `missing_code` and `missing_message`; the screen and print preview keep the
  same sentences. The samples name `no-support` and gained an `empty-cell` question
  written by hand: 56 report answers, 0 failures on the first run; a wrong reason
  failed, then was restored. Combinations Book refuses on read (support-overlap,
  history-unanchored) never reach a report.
- `./tools/check`, `./tools/tui --self-check`, `./tools/format --check`: exit 0.
  Before (`362dfcd` build) and after, fresh `./tools/compare refresh`, the same
  `capture.sh`: 414 captures byte-identical; original, copy and fixture digests
  unchanged; owned tmux closed; `clean-copies`: exit 0. No captured Stock–Flow
  selection has an unsupported cell, so the reason sentence itself was compared
  by its unchanged text, not on screen.
- Follow-up, at the user's request: old report checks that the samples pin were
  deleted. The work was delegated to omp (parent Codex, deepseek subagents) in Rex
  with a written brief; omp only edited, and Claude checked each deletion against
  its sample, read the diff and ran the gates. 4 files, 229 lines removed
  (Liquidity, Multicurrency Spend, Stock–Flow and Trend refusals and answers that
  test/reports holds). Kept, as no sample covers them: screen, text and formatting
  checks; non-canonical dates and empty tokens; negative, huge and other-Measure
  amounts; display limits; inside/after-window openings, bounded history,
  observation and other-Measure openings in Stock–Flow; leap days, scope clamps,
  catalog and mutation checks in Trend; I&E comparison windows; cold reloads.
- Claude's own run: `./tools/check`, `./tools/tui --self-check`,
  `./tools/format --check`, `./tools/privacy-scan --all`: exit 0. Only test files
  changed, so no screen capture was taken.

## Record and Preview typography (2026-11-07)

- The user approved continuing the typography series to Record/Preview and asked
  to finish it at a clean point and push it together with the local Daily Pace
  commit `c83645c`. A previous assistant left the slice uncommitted; this pass
  reviewed that diff, ran it and completed the evidence. Remote HEAD was `0153434`.
- `Book_display` now builds Preview rows as `(style, text)` from book fields, never
  from parsing a memo or label: exact Effect quantities (with keys), Date, Original
  amount, Original due date (kept) and Balanced total use Heading; the Effects
  heading, ID and Measure use Chrome; descriptions, Merchant, links and status
  stay Plain. `entry_lines`/`plan_lines` keep their exact text for Actual, Selected
  Day and Scheduled details. The Record form makes a filled, inactive Amount
  Heading; the active field keeps its caret. Wrapped continuations keep the style.
  No text, row order, wrapping, geometry, keys, calculation or save path changes.
- Added checks in `record_session_checks.ml`: exact Preview text and styles for a
  new Movement, a Scheduled plan (open/cancelled/completed) and a Scheduled
  completion; a memo that looks like labels stays Plain prose; Original amount
  and EUR scale stay exact; keyed postings and the completion backlink; 120×36,
  80×24 geometry; a 32×9 huge-quantity continuation keeps Heading; inactive
  filled Amount is strong and the active caret remains at 48×14/80×24/120×36.
- `rtk test ./tools/check`, `rtk test ./tools/tui --self-check` and
  `./tools/format --check`: exit 0.
- Before (`HEAD` export) and after binaries built in ignored scratch.
  `./tools/compare refresh`: exit 0, fresh generation. A scratch tmux script
  drove Record full form → Preview → End → Escape (draft held, never published)
  at synthetic 120×36/80×24/48×14/32×9 and latest-copy 120×36/80×24: plaintext of
  all four flows matches before/after (generated entry ID masked); Preview ANSI
  differs at every size except 32×9, where only the action line is visible.
  Same-generation LOAM reaches Record / Preview at both latest-copy sizes; its
  existing layout difference is unchanged here and LOAM shows no bold.
- Follow-up the same day, at the user's request: Scheduled Previews in a PTY with
  the same before/after binaries and a fresh `./tools/compare refresh`. From
  Scheduled List, Edit (`r`, same ID) and Complete (`Enter`) advance field by field,
  checking for the Preview title before every Enter so nothing is confirmed;
  New (`n`) has its own editor, not `Book_display`, and serves as a control.
  At synthetic 120×36/80×24/48×14/32×9 and latest-copy 120×36/80×24 all three
  reach Preview; form, Preview and End plaintext match before/after (entry ID
  masked). Edit/Complete Preview ANSI changes (at 32×9 only after End, where the
  rows are visible); New stays byte-identical. Newly bold rows are the posting
  quantities, Due/Original due date and Balanced total. LOAM was not driven for
  Scheduled here. Digests unchanged, owned tmux closed, `clean-copies`: exit 0.
- CI for `4473f91` (`core.yml`, including the Linux PTY smoke): success.
- Original, both copies and synthetic book/config digests unchanged; owned tmux
  servers closed; `./tools/compare clean-copies`: exit 0. Private captures stay in
  ignored scratch. Physical terminal/font, IME, human acceptance and P7/power-loss
  **not executed**.

## Daily Pace local commit qualification (2026-11-07)

- User gave favorable feedback on both typography trials and requested committing
  before continuing to Record/Preview. Reviewed scope is the seven Daily Pace
  source/test/policy/ledger/evidence files; no unrelated changes were staged.
- Fresh `rtk test ./tools/check`, `rtk test ./tools/tui --self-check`,
  `./tools/format --check`, `./tools/privacy-scan --all` and `git diff --check`:
  exit 0. The prior synthetic/latest-copy comparisons and scoped static reviews
  are recorded below, not rerun or upgraded into full acceptance in this commit pass.
- This is a local commit only. No push was requested; remote HEAD remains
  `0153434`, so daily `bk` remains unchanged. No matching-new-SHA CI claim.
  Physical terminal/font/IME and P7/power-loss remain unqualified.

## Daily Pace Selected day typography trial (2026-11-07)

- After favorable feedback on History, the user requested continuing with Selected
  day. Remote HEAD remains `0153434`; the prior uncommitted History slice is retained.
  The before executable was rebuilt and byte-matches that History trial's after
  binary. No commit, push, dependency, format, font, palette or launcher change.
- Only `Daily_pace_trend.render_detail` styles change: Selected date, Pace and Spent
  lines use Heading; Pool/deductions/Available, activity inflows/settlements/reversals
  and day-to-day money terms use Plain. Periods, provenance and disclosure remain
  Chrome. Unknown pace and its cause, and unavailable day-to-day breakdown, use
  Status. Existing whole-line wrapping keeps the same style on continuation lines;
  no span/wrapping engine, extra rows, changed text, calculations or save path.
- Existing exact full/partial/unknown detail assertions now specify those styles
  without dropping their text/order checks. Added tests cover ordinary inflows,
  scheduled-linked reversals, settlement variance, negative 400-digit quantities,
  cycle-reset refusal, and exact text/style wrapping at widths 8/26/42/74/114.
  The added detail checks use JPY; other currency formatting is unchanged and the
  existing broader scale checks still pass, not new detail-specific scale coverage.
- `rtk test ./tools/opam exec -- dune runtest tui/app/test --force`: exit 0.
  `rtk test ./tools/opam exec -- dune build tui/app/bakhlo_tui.exe`: exit 0.
  `rtk test ./tools/check`, `rtk test ./tools/tui --self-check` and
  `./tools/format --check`: exit 0. Pinned local ocamlformat ran on the two touched
  source files. Read-only independent review found no blocker and confirmed History
  unchanged; that reviewer did not run tests or inspect private comparisons.
- `./tools/compare refresh`: exit 0, fresh generation for this follow-up.
  `sh scratch/pace-detail-type-20261107/capture.sh`: exit 0. Before/after Trend,
  focused Detail, End-scroll and return plaintext/geometry match at synthetic
  120x36/80x24/48x14/32x9 and latest-copy 120x36/80x24; focused Detail ANSI differs.
  Same-generation LOAM positively reaches Trend and focused Detail at both sizes.
  This is not all-five-period or full styling/operation parity acceptance.
- Owned capture sessions closed; original, both copy and synthetic book/config
  digests stay unchanged. `./tools/compare clean-copies`: exit 0. All private
  captures/results remain in ignored scratch. No operational-household TUI/write.
  Physical terminal/font, IME and Selected day human acceptance **not executed**;
  daily `bk` is not updated and P7/power-loss remain unqualified.

## Daily Pace History typography trial (2026-11-07)

- User asked to continue the typography work. Starting local main and remote HEAD
  were clean `0153434`. This trial changes only `Daily_pace_trend.render_history`
  and its existing scenario checks; no dependency, format, font or palette change.
- History's non-active dates and exact Pace/Spent/diff cells use Heading. `current`
  and absent-activity dashes use Chrome; unknown and overflow substitutions use
  Status. Column headings remain Chrome. Focused selection still paints the whole
  padded row Active; inactive `*` and partial narrow-history `>` behavior remain.
  Chart, Selected day, context/footer, keys, calculations and save paths are unchanged.
- Regression checks exercise widths 26/43/46/70/114, both focus states, span/text
  agreement, canonical table text, zero/negative/scaled quantities, unknown and
  400-digit overflow. Existing partial-history selection and exact detail tests pass.
  Read-only independent diff review found no blocker; it did not run checks or
  inspect private captures. Tiny widths and absent activity have less focused style
  coverage; existing geometry checks remain, not exhaustive byte-for-byte proof.
- `rtk test ./tools/opam exec -- dune runtest tui/app/test --force`: exit 0.
  Initial `./tools/format --check`: exit 1 for formatting only; the pinned local
  ocamlformat corrected the two changed source files. Subsequent
  `./tools/format --check`: exit 0. One overlapping executable build exited 1 on
  Dune's existing-process lock; serialized rebuild passed, exit 0.
- `rtk test ./tools/check` and `rtk test ./tools/tui --self-check`: exit 0.
  The checks include admission/saving regressions and the changed-files privacy scan.
  After the ledger/evidence updates, `./tools/privacy-scan --all`, `git diff --check`
  and `./tools/format --check`: exit 0; no private-token matches.
- Ignored scratch retains disposable before/after binaries, synthetic fixture and
  tmux captures. Before binary was rebuilt from `0153434`; after is that base plus
  this diff. Synthetic Trend, focused Detail, End-scroll and return captures at
  120x36/80x24/48x14/32x9 have identical complete plaintext before/after. Wide History
  ANSI changes; small geometries still hide History as before. No geometry change.
- `./tools/compare refresh`: exit 0, fresh household generation on this pass.
  The same generation supplies Bakhlo before/after and the existing LOAM binary.
  `sh scratch/pace-typography-20261107/capture.sh`: exit 0. At 120x36/80x24 Bakhlo's
  four flows retain complete text; LOAM positively reaches Trend and focused Detail.
  This scopes the paired check, not full operation/style parity or human acceptance.
  All private captures/digests stay in ignored scratch; no private facts recorded here.
- After closing owned sessions, original and both copy book/config digests remain
  identical, as does the synthetic fixture. `./tools/compare clean-copies`: exit 0.
  No operational-household TUI session/write, commit or push. Physical terminal/font,
  IME and human acceptance **not executed**; P7/power-loss remain unqualified.

## PTY readiness after quiet Balance titles (2026-11-04)

- Publication `d147b90` [CI run](https://github.com/shumoku88-bit/bakhlo/actions/runs/41798186668)
  failed in the Linux PTY lane: `expected terminal text absent: Balances [active]`.
  Linux setup, build and contract/regression/synthetic TUI checks all succeeded.
  `gh run watch 41798186668 --exit-status`: exit 1, not a successful qualification.
- The smoke retained two obsolete title waits, in ordinary Balances navigation
  and the startup-queue check. Both now wait for Current's unique `Selected Locus`
  context; bare `Balances` would incorrectly match the Home menu. Exact `1,000`,
  all four dimensions, key/resize/cold-reopen/exit, queued-input and non-writing
  assertions remain unchanged. No product code, workflow, dependency or gate change.
- With isolated UI settings, `rtk test ./tools/ci-tui-pty _build/default/tui/app/bakhlo_tui.exe examples/book.txt`:
  exit 0 locally on macOS. All four PTYs, startup type-ahead discard, exact unchanged
  authority, and 32x9 Preview publication refusal pass. This does not substitute
  for the next matching-SHA Linux CI run or qualify physical font/IME behavior.
- Before this smoke correction, ordinary `bk` fetched/built `d147b90`, showed Home
  and Balances with an isolated synthetic Git household/local backup remote, and
  exited 0. Synthetic book checksum and repository remained unchanged; main,
  origin/main, run worktree and installed stamp matched. No operational-household
  write or TUI session. New-commit CI/installed-revision checks are separate evidence.

## Typography series publication qualification (2026-11-04)

- User explicitly requested committing/pushing the remaining work and closing this
  pass. Starting remote HEAD was `2b03863`; local HEAD was the accepted Balances
  pilot `a0b7e6e`. No unrelated staged or untracked work was included.
- Fresh `rtk test ./tools/opam exec -- dune runtest tui/screens/balances/test tui/app/test --force`,
  `rtk test ./tools/check` and `rtk test ./tools/tui --self-check`: exit 0.
  Independent static review of the complete 11-file follow-up diff found no
  publication blocker, no apparent private material and no unintended quantity,
  action-target, save, key or geometry changes. That reviewer did not execute tests
  or independently repeat prior private comparisons.
- Scoped source/test commits: `9521d44` restores focused whole-row selection in
  Actual/Balances; `3f47bec` refines Scheduled List typography. They follow the
  earlier `a0b7e6e` pilot; current policy/evidence are committed separately. No
  format, dependency, launcher or backup-policy change and no history rewrite.
- This is local pre-publication qualification, not a remote CI or installed-binary
  claim. Matching published-SHA CI and an end-to-end `bk` check with an isolated
  synthetic Git household/local backup remote are separate post-push evidence.
  Operational-household writes are not authorized by this rollout. Physical
  font/terminal/IME and full human acceptance remain unqualified.

## Full-row selection and Scheduled List typography (2026-11-04)

- User requested committing the accepted Balances pilot and continuing. Seven
  reviewed files became local commit `a0b7e6e`; focused Balances checks, formatting,
  full privacy scan and diff checks passed before commit. No push or history edit.
  During the Scheduled work the user explicitly preferred highlighted whole rows
  over marker-only selection. That newer preference supersedes the prior pilots.
- Current follow-up: Actual and Balances Current focused selections use one Active
  span across the interior row, including padding, with separate borders. Inactive
  markers, unselected field hierarchy and exact quantity text remain. Non-account
  Balances configuration errors keep Status; selected unknown accounts retain their
  literal unknown value/state and strong detail reasons, never an inferred zero.
- Scheduled changes are limited to List painting: full-row focused occurrence/Locus
  selection, strong unselected dates/quantity text, ordinary Shape and Chrome column
  headers. `split` and `too wide` remain explicit; inactive overflow is Status.
  Series Calendar, Months, Plan, pace, full detail, keys, action targets, geometry,
  calculations, admission, dependencies and publication behavior are unchanged.
- Static review found two Scheduled display regressions in an intermediate draft:
  fitting Locus labels missed visible escaping, and an exact span boundary could
  lose the old ellipsis. The corrected local helper preserves authoritative whole-
  line `clip_text`, sanitizes spans with `visible` and falls back to plain canonical
  text only when tiny clipping boundaries differ. Owner checks at widths 14/15/16/24
  compare the previous strings; an admitted control-bearing identity remains visibly
  escaped. Follow-up static review found both issues resolved and no blocker.
- Native owner/app checks cover full-row focus and inactive restoration, four normal
  geometries, zero/negative/scaled/unknown/huge amounts, long identities/Measures,
  retained selection, action targets and non-writing paths. Initial focused checks
  exited 1 for old Actual fallback-style expectations, an unabridged 48-column Shape
  assumption and a fixture that left monitoring config undeclared. These expectations
  and the fixture were corrected without changing their old display/safety rules.
- `rtk test ./tools/opam exec -- dune runtest tui/screens/balances/test tui/app/test --force`,
  `rtk test ./tools/check` and `rtk test ./tools/tui --self-check` pass. The build also
  passes. One combined command later exited 1 copying over a read-only Dune-derived
  preview artifact; `install -m 755` fixed only that ignored working copy.
- Public synthetic tmux before/after captures cover Actual, Balances and Scheduled
  List/detail at 120x36, 80x24, 48x14 and 32x9, with Loci focus additionally exercised
  for Actual/Scheduled. Complete plaintext and geometry match; list ANSI differs.
  Book and config checksums remain unchanged. Failed readiness attempts assumed a
  shared Actual header or full period tabs at every width; those were rejected.
  Final captures require the Actuals frame and explicit focus/detail transitions.
- One freshly copied household generation supplies before/after and the existing
  LOAM binary. All three screens at 120x36/80x24 retain complete list/detail text;
  LOAM captures positively show Actual Workspace, Current Balances and Scheduled
  List, not Home. Bounded private review confirms full-interior selection and no
  stale inactive band, consistent with the reference. Private focused-Loci captures
  were not taken; synthetic checks/captures cover them. No accounting/operation-
  parity or physical contrast/IME acceptance is inferred.
- After closing only AI-owned capture processes, original book/config and both
  copies compare identical; `./tools/compare clean-copies`: exit 0. Private material
  remains in ignored scratch. No operational-household writes or TUI session.
  At that trial checkpoint the follow-ups were uncommitted/unpushed and daily `bk`
  remained `2b03863`; they are included in the closing publication qualified above.
  Physical font/terminal/IME and full human acceptance **not executed**.

## Balances Current typography trial (2026-11-04)

- User asked to extend the Actual typography work to another area. Baseline main
  and locally recorded origin/main were clean `2b03863`. Scope: Current rendering
  and its existing owner checks; no dependency, format, palette or font change.
- Exact list amounts use Heading, names remain Plain, list Measures/exact states
  use Chrome, and only the focused selection marker uses Active. Current frame
  titles omit `[active]`; active frames and inactive selection markers remain.
  Detail Amount intentionally emphasizes its unit too, as one reading unit;
  separate Measure metadata remains quiet. Unsupported amounts/states/reasons
  and overflow placeholders use Status, never inferred zeros or partial digits.
  Accounting, text order, geometry, footer, navigation, Observe/Print and save
  semantics stay unchanged. Static review found no source-safety blocker; its
  question about the detail unit was resolved as that intentional distinction.
- Existing focused owner checks passed before editing. Added tests cover exact
  zero, negative/scale-2 amounts, unknown, huge values, long/unidentifiable units,
  malformed display config, marker-only selection, focus, span/text agreement,
  and unchanged Observe/Print/Accounting. Test cell widths are fixture-only
  ASCII/box/CJK widths, not full Notty or physical-font qualification.
- Initial focused checks exited 1: compact Measure styling was missing, then
  test assumptions overestimated the old 32-column footer and expected an
  unsupported value when its unit could not be identified. The compact style
  was corrected and those two expectations now preserve the pre-existing
  display/safety behavior. Final focused owner checks pass.
- `rtk test ./tools/check` and `rtk test ./tools/tui --self-check`: exit 0,
  including existing native Notty cell-width/geometry checks. RTK summarizes
  the existing commands; it does not replace them.
- Final `rtk test ./tools/opam exec -- dune runtest tui/screens/balances/test --force`,
  `./tools/format --check`, `./tools/privacy-scan --all` and `git diff --check`:
  exit 0. Formatting was applied only to the two changed OCaml files.
- Public synthetic tmux before/after captures cover list/detail at 120x36,
  80x24, 48x14 and 32x9. Excluding intentionally changed frame-title rows, body
  text matches exactly; ANSI presentation differs. Book and display-config
  checksums remain unchanged. The synthetic book is admitted by `--check`.
- One fresh read-only household generation was used for before/after and the
  existing LOAM binary, at 120x36/80x24, list and focused detail. Body text
  matches before/after. Initial synthetic/LOAM readiness conditions were wrong
  (Home menu text was mistaken for LOAM Balances); those attempts were rejected.
  Final captures positively require Current context and inactive selection after
  detail focus. A bounded private review confirmed corrected LOAM Current states.
  Reference differences include marker-only versus row-wide selection, money
  emphasis and existing Shell/Amount-versus-Quanta geometry; no full accounting
  or operation-parity claim. No unknown warning is visible in these latest-copy
  captures; warning style is qualified only by synthetic checks in this pass.
- All AI-owned capture processes are closed. Original book/config and both copies
  compare identical; `./tools/compare clean-copies`: exit 0. Private material stays
  only in ignored scratch. No AI operational-household writes, commit or push.
  Daily `bk` remains `2b03863`; this trial has no pushed-SHA CI claim. Physical
  font/terminal/IME and full human acceptance **not executed**. The user subsequently
  responded favorably and requested committing the trial, then continuing with
  Scheduled. This feedback does not establish exhaustive physical-terminal acceptance.

## bk publication preparation (2026-11-04)

- User request: make the changes available through ordinary `bk`; after inspecting
  its pushed-only launcher, the user explicitly selected committing/pushing the
  entire series, not just the Actual changes. No launcher policy was bypassed.
- Remote HEAD and the starting local main both named `ede3d21`. Independent
  read-only review of all 18 changed files found no blocker; it verified that
  Amount/Book_file/Publication production changes are comments/whitespace only.
  That review did not execute tests or reproduce historical private comparisons.
- Fresh `rtk test ./tools/check`, `rtk test ./tools/tui --self-check`,
  `./tools/format --check`, `./tools/privacy-scan --all` and `git diff --check`:
  exit 0. The first two execute the existing qualification commands; RTK only
  summarizes their output. Private payload did not enter files or commit messages.
- Four scoped source/test commits: `96f6de6` (Amount), `ce55121` (Book_file),
  `5060525` (Publication), `2117aa0` (Actual typography). Policy and evidence are
  published in a following documentation slice. No format or dependency change.
- `/Users/user/.local/bin/bk` delegates to `tools/household`; that script fetches
  `origin/main`, builds its dedicated worktree and keeps the last good binary
  when unavailable. Neither wrapper was changed. This entry records pre-push
  qualification only: matching GitHub CI and an installed-revision/full-launcher
  check are separate post-push evidence, not inferred from local green.
  The operational household was not opened or written during this preparation.
- Post-push completion: `2b038634f63db2749e0c6eaad21e3aaffc8f8d0f` was published.
  [Matching CI](https://github.com/shumoku88-bit/bakhlo/actions/runs/41754910195)
  concluded success, including Linux PTY; `gh run watch 41754910195 --exit-status`
  exited 0. The real `bk` wrapper fetched/built this revision using an isolated
  synthetic Git household and local bare backup remote. Updated Actual was visible;
  exit 0, book checksum unchanged, synthetic repository clean. Main, origin/main,
  dedicated run worktree and installed stamp matched. No operational-household TUI
  session in that deployment. Existing Actions deprecation annotations were non-fatal.

## Actual headings and width-fitted help (2026-11-03)

- Follow-up after the user reported a slight improvement and asked to continue.
  Baseline is the prior uncommitted typography pilot on `ede3d21`; snapshots of
  the two Actual files and the baseline binary were kept in ignored scratch.
  Earlier work is preserved. Changes remain in Actual rendering/checks only:
  no geometry, accounting, bindings, publication, theme, font or dependency change.
- Pane titles omit redundant `[active]` text and the duplicate sort code. The
  focused frame and active/inactive selection markers remain. Browse/detail/search
  choose complete two-row legends that fit the native cell width; compact legends
  prioritize important hints rather than being a full key reference. All bindings
  remain available, including hints omitted at narrower widths.
- Window warnings lead with the cause, not date metadata. Long causes explicitly
  truncate while reserving the retained-draft suffix. Review found and corrected
  an initial lost draft badge and an omitted 48-column period hint; regression
  checks cover both. Final read-only source review found no blocker; no tests were
  executed by that reviewer.
- Added checks for seven footer widths (120, 80, 48, 32, 24, 1 and 0), three modes,
  two-row/cell bounds, complete key groups and exit/open hints at supported widths,
  period discovery from 48 columns, short titles and unchanged selection. Four
  native-width warning checks also require the complete short cause first and a
  retained-draft suffix under long warning truncation.
- `./tools/opam exec -- dune runtest tui/app/test --force` failed against the old
  display (exit 1, `typography-warning-cause-first`) and passes after the changes
  (exit 0). Final `./tools/check`, `./tools/tui --self-check`,
  `./tools/format --check` and `git diff --check`: exit 0. The pinned formatter
  was applied only to the two Actual OCaml files. Logs are in ignored scratch.
- Synthetic tmux before/after captures at 120x36, 80x24, 48x14 and 32x9 cover
  browse, detail and search. Final accepted captures use fresh starts/mode checks:
  body rows compare identical, while titles/help intentionally differ; book checksum
  is unchanged. Early scripts were discarded after startup input timing, Escape/i
  batching, search's pane reset and a clipped old search hint invalidated mode
  assumptions. Those attempts are not evidence for the final comparison.
- `./tools/compare refresh` produced a fresh household generation. Bounded private
  capture review observed less crowded titles and complete two-row help at normal
  and compact widths, retaining existing LOAM differences. A later identity check
  found current config different from both agreeing comparison copies (book still
  identical). No original was rewritten: refresh was repeated, then all three
  Actual modes were recaptured at 120x36/80x24 on the new generation. Body rows
  compare identical before/after; LOAM opens its own same-generation copy. No
  claim of full visual/operation parity or exhaustive help discovery.
- After closing only AI-owned processes, original book/config and both copies
  compare identical. `./tools/compare clean-copies`: exit 0. Private captures and
  configuration diagnostics stay only in ignored scratch; no private payload or
  data counts are recorded here. No AI household writes, commit or push; daily
  `bk` has not adopted these edits. Physical-terminal/font/IME and full human
  acceptance, persistent acknowledgement and power-loss checks **not executed**.

## Actual typography pilot (2026-11-03)

- User-approved first typography slice, limited to Actual. HEAD/local `origin/main`
  stayed `ede3d21`; the earlier literate-style edits were preserved. Only Actual's
  rendering and owner checks changed in production/test code. No new style enum,
  renderer, palette, font setting, dependency, geometry, key or publication path.
- Existing spans separate day dates and exact amounts (Heading) from counts,
  column/window labels (Chrome) and descriptions (Plain). Amount-order dates are
  context, not group headings. Active selection reverses only the existing three-cell
  marker; inactive selection keeps its existing marker. Aligned and wrapped detail
  amounts are emphasized; window warnings use Status, not subdued context styling.
  Off-screen entry formatting remains lazy. No runtime-performance claim was measured.
- Owner checks exercise 120x36, 80x24, 48x14 and 32x9 with the native cell-width
  function: styled text/span consistency, localized active and retained inactive
  selection, focus round-trips, day/count/money roles, period/context and warnings,
  Japanese clipping, amount-order columns, huge fully scrollable wrapped quantities
  and separate-Measure summaries. Existing assertions remain, with the old whole-row
  heading assertion updated to check the date span itself.
- Initial `./tools/opam exec -- dune runtest tui/app/test --force` attempts exited 1:
  direct Uutf/Z references were unavailable in this check library; test-only code was
  rewritten using standard UTF-8 and Book amount APIs, without adding dependencies.
  Further test failures exposed a byte-width stand-in used by an old assertion and
  an expectation of an unabridged narrow Description. The old date-heading assertion
  now reads the span directly, while the new tests use actual cell widths and check
  the visible description prefix. No production gate or money expectation was weakened.
  Final focused command: exit 0.
- Pinned formatter applied only to the two changed OCaml files. Final
  `./tools/format --check`, `git diff --check`, `./tools/check` and
  `./tools/tui --self-check`: exit 0, including synthetic safety/recovery checks and
  the standard changed-file privacy scan. Logs are in ignored scratch.
- Synthetic before/after tmux captures at all four sizes: plain text and geometry
  compare byte-identical; ANSI captures differ as intended. Light and Dark captures
  at 120x36/80x24 have the same text too. The synthetic book's checksum is unchanged.
  Initial capture attempts used an incorrect tmux window index; verified captures
  were taken after discovering the actual pane. These are PTY/ANSI checks, not
  physical-font acceptance; no claim fixes the separate terminal-palette remapping issue.
- `./tools/compare refresh`: exit 0, selecting one fresh household generation.
  Before/after Actual and Details text at 120x36/80x24 compares identical. LOAM was
  opened read-only on its own copy of that same generation. Independent private-capture
  review observed the intended weight/marker changes and no new clipping; existing
  LOAM differences (per-row dates, full-row selection, top controls and compact Details)
  remain. This is bounded comparison, not full visual/operation parity. No private
  payload, dates, quantities, identities or data counts are recorded here.
- Original book/config and both comparison copies were checked byte-identical;
  only AI-owned comparison processes were closed, followed by
  `./tools/compare clean-copies` (exit 0). The LOAM process needed its owned tmux
  session closed after Ctrl-Q did not exit it. Private captures remain only in ignored
  scratch. No household edits, commit or push; daily `bk` has not adopted these edits.
  Physical-terminal/font/IME and human acceptance, persistent acknowledgement and
  physical power-loss checks **not executed**.

## Publication as a readable review boundary (2026-11-03)

- Continued the approved reading style in `tui/shell/publication.ml` and `.mli`.
  HEAD/local `origin/main` remained `ede3d21`; the existing Amount/Book_file,
  AGENTS and evidence edits were preserved. Production changes are comments only:
  no request, admission, publication, reload, API or storage behavior changed.
- A plan reviewed against A, followed by a session/file at B, introduces the
  difference between `Conflict_base_changed` and the writer's `Conflict`.
  Commentary also explains retained uncertain evidence, one-save batches,
  real reversals, session-only section updates, Locus/role admission in one
  save and why pending evidence precedes edit-staleness checks during reload.
- Added `check_reviewed_base` to the existing
  `tui/scenarios/book_publication_recovery_checks.ml` runner. A role update
  interrupted at `Replaced` supplies actual uncertain evidence. Cancellation
  from an old session yields file conflict; a current session with the old
  reviewed base yields base conflict. Reload with that evidence confirms B;
  without it the same stale Plan_edit yields `Edit_base_changed`. Book bytes
  remain unchanged after each refused request and reload. Existing landed and
  unlanded recovery scenarios remain unchanged.
- `./tools/opam exec -- dune runtest tui/app/test --force`: exit 0 before and
  after the edit, including the new scenario's PASS line after the edit.
  The subsequent `./tools/format --check` initially exited 1 for one match layout
  in the changed scenario; that layout alone was corrected. Final
  `./tools/format --check`, `git diff --check`, `./tools/check` and
  `./tools/tui --self-check`: exit 0. Full checks include architecture,
  synthetic recovery/UI checks and the standard changed-file privacy scan.
- Independent read-only review found no blocker and passed a scoped
  `git diff --check` (exit 0); it did not run tests. Byte equality alone cannot
  exclude same-byte rewrites; the read-only claim also follows the inspected
  reload path. No household edits, commit or push. Latest-data paired comparison,
  physical-terminal/IME acceptance, persistent acknowledgement and physical
  power-loss checks **not executed**.

## Book file as a readable save story (2026-11-03)

- Continued the user-approved Amount reading style in `store/book_file.ml` and
  `.mli`. Baseline HEAD/local `origin/main` was `ede3d21`, with the prior Amount,
  test and evidence edits still uncommitted; those edits were preserved.
- The opening example distinguishes an uncertain save from a refusal. The
  numbered reading path explains file identity, the stable lock name, flushing
  contents versus directory names, stale sessions, hard-linking the old book
  before replacement, conservative outcomes and fresh recovery copies.
  `full_sync_stubs.c`'s comment now describes flush requests without claiming
  physical power-loss qualification. All production changes are comments only;
  no syscall order, algorithm, API, format or dependency changed.
- One new expect test in `test/book_file_tests.ml` predicts a revision without
  writing, injects `Sys_error` at `Replaced`, checks the retained candidate
  revision, confirms exactly one added entry by reload and verifies that repeating
  from the old session conflicts without changing the reloaded revision. This
  is a deterministic interruption example, not persistent acknowledgement or
  physical power-loss evidence. Existing interruption/SIGKILL checks are unchanged.
- `./tools/opam exec -- dune runtest test --force`: exit 0 before and after the
  edit, including the new example. The first subsequent `./tools/format --check`
  exited 1 for doc-comment/test layout in two changed files; only those layouts
  were corrected. Final `./tools/format --check`, `git diff --check`,
  `./tools/check` and `./tools/tui --self-check`: exit 0. The full check includes
  architecture checks, synthetic recovery/UI scenarios and a changed-file privacy scan.
- Independent read-only source/diff review found no blocker; it did not run tests.
  The approved literate-style preference is recorded in AGENTS. No household edits,
  commit or push. Latest-data paired comparison, physical-terminal/IME acceptance,
  persistent acknowledgement and physical power-loss checks **not executed**.

## Amount as a small readable chapter (2026-11-03)

- User request: try a bounded literate-programming-style pass, explaining why
  the code is needed rather than paraphrasing each instruction. Baseline was
  clean `ede3d21` (also the locally recorded `origin/main`).
- `household/amount.ml` now reads from receipt examples through integer display,
  notation/grouping, exact expression evaluation and literal/signed input rules.
  `.mli` gives the caller's unit/scale contract and concrete accepted/refused
  examples. Existing English comment conventions and the pinned layout are retained.
  Production changes are comments only: no algorithm, API, storage or dependency change.
- Two added expect tests in `test/amount_boundary_tests.ml` exercise the examples
  through Book: exact intermediate thirds, final indivisibility, left associativity,
  zero division/nonpositive results, literal versus expression precision, full-width
  notation and malformed comma grouping. Existing entry-policy and scales 0..9
  round-trip checks remain unchanged.
- `./tools/opam exec -- dune runtest test --force`: exit 0 before and after the edit;
  both new tests passed after the edit. `./tools/check` and
  `./tools/tui --self-check`: exit 0, including architecture checks, synthetic
  recovery/UI scenarios and the standard changed-file privacy scan in `tools/check`.
  `./tools/format --check` and `git diff --check`: exit 0.
- Independent read-only source/diff review found no blocker in prose accuracy or
  test expectations; that review did not execute tests. No household edits, commit
  or push. Latest-data paired comparison, physical-terminal/IME acceptance and
  power-loss testing **not executed**; this pass makes no new claim about them.

## Readability: named balance groups and comments (2026-11-02)

- Daily Pace Pool's internal `0`/`1`/`2` support groups are named variants.
  Local names describe groups and Loci rather than routes; comments explain why
  grouping preserves first appearance and why group order is not reliability.
  No public API, storage format, dependency or intended UI behavior change.
- Removed a duplicated I&E comment and corrected the terminal loop's layout.
- Added synthetic painted-row assertions at widths 120, 80 and 32: zero-origin,
  opening and observed groups retain their order; first appearance wins over
  alphabetical/admitted order within a group, unused supported Loci follow,
  and unknown balances are excluded. These assertions and the existing Pool
  review/save checks passed during both suite runs.
- `./tools/format --check`: exit 0 after running sequentially (the first attempt
  overlapped the TUI checks and exited 1 because another Dune instance was running).
  `git diff --check`: exit 0.
- `./tools/tui --self-check` and `./tools/check`: both exit 1 at the unchanged
  `reports_integration_checks.ml:310`, `flow-shift-back`. That test expects
  September/October 2026 for relative month navigation; the report uses the
  real current day. At that point the suites were not green; the final privacy-scan step
  of `tools/check` was not reached. A separate `./tools/privacy-scan` over the six
  changed files passed (exit 0, no match). No test expectation was weakened.
- Initial pass: latest-data paired comparison, physical-terminal/IME acceptance
  and power-loss testing **not executed**. Household data was not accessed; no
  commit or push during that pass.
- Follow-up at the user's request to commit in small slices: terminal layout is
  isolated in `15920f8`; report scenario date assumptions in `b8c1a9f`. The latter
  checks the actual current month and its previous month, and gives Stock–Flow
  a configured cycle containing today. January's year transition is handled in
  the expectation calculation but was not separately executed.
  Before the second fix, the suite reached Stock–Flow and refused because its
  October-only boundary did not contain today. No production date logic changed.
- Follow-up `./tools/format --check`, `./tools/check` and
  `./tools/tui --self-check`: exit 0, including Pool assertions, report scenarios
  and privacy scan. Independent read-only review
  found no blocker in the code/test diff; it did not execute tests.
- Pushed 2026-11-02 after `./tools/privacy-scan --all` (no match), `./tools/check`
  and `./tools/tui --self-check` (exit 0) on `bc80bd1`; matching CI passed
  ([run 41419809527](https://github.com/shumoku88-bit/bakhlo/actions/runs/41419809527)).
  Latest-data paired comparison, human/IME and power-loss checks remain **not executed**.
