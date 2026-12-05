# やること

まだのことだけを、上ほど先に置く。済んだら、その作業のコミットで消す（何をしたかはGitと
[検証記録](../docs/VERIFICATION.md)に残る）。不具合は再現できる形で書く：コマンドと、打った
答えの順（例：`bk pay` → `q` → Enter）。コマンドは[cli/README](../cli/README.md)。
済んだ項目の残る前の版は`858b489:tasks/todo.md`、TUIの未完了・受入領域は`6453e14:tasks/todo.md`
（TUIは2026-11-11に戻した。その一覧はまだここへ戻していない）。

## 不具合

- CIのLinux PTYの検査が一度だけ落ちた：`f42232f`の1回目に、Ctrl-Qのあと`FAIL: TUI exited with code 1`。
  同じコミットのやり直しとmacOSでの3回は通る。もう一度落ちたら、そのログで原因を探す（検証記録の`f42232f`）。

## 次

- 戻した画面（TUI）を普段使いして、合わないところ（気づいたらここに足す）。実端末・IMEでの確認は本人。
- `tui/README.md`のコマンドの説明は削除前のまま：画面の説明だけに直し、コマンドは`cli/README.md`へ任せる。
- `6453e14:tasks/todo.md`のTUIの未完了・受入領域から、今も要るものだけをここへ戻す。
- 家計で日々足りないと感じたもの（気づいたらここに足す）。
- 認められたMeasure・Locusの型（2026-10-28に設計で止めた）：再開はGitの
  `5b48008:docs/ADMITTED_TYPES_STUDY.ja.md`から。

## 仕上げ（AGENTS.mdの2026-12-05の決定）

1ファイル（`.ml`と`.mli`の組）ずつ、`household/amount.ml`の形へ。書き直しは確かめてからコミット・pushまで進め、moko は
あとから読む（2026-12-05）。動きは変えない（前後の版を同じ入力で比べ、速さも比べる）。答えや`.mli`の型が
変わるときは先に聞く。コミットの件名は`Finish <path>`、済んだら行を消す。
済んだもの：`household/amount.ml`（`53255fd`）と`Finish`の件名のコミット。内側（household）から外側（tui）へ、小さいものから。

- `household/liquidity.ml(i)`（183行）
- `household/period.ml(i)`（255行）
- `household/record.ml(i)`（305行）
- `household/multicurrency_spend.ml(i)`（312行）
- `household/trend.ml(i)`（410行）
- `household/stock_flow.ml(i)`（452行）
- `household/book.ml(i)`（1,100行）
- `household/bakhlo_household.ml(i)`（52行）
- `book_txt/book_txt.ml(i)`（1,576行）
- `store/book_file.ml(i)`（403行）
- `cli/`の小さいもの：`width`、`locus_roles`、`balance_view_data`、`config`、`amount_refusal`
  （前から出ない`"invalid-integer"`を消す）、`book_display`、`attention_data`、`draft`
- `cli/command_line.ml(i)`（156行）、`cli/scheduled_coverage.ml(i)`（284行）、`cli/pace.ml(i)`（351行）
- `cli/line_commands.ml(i)`（1,860行）
- テスト：`test/`、`cli/test/`（4,824行）
- `tui/`（41,959行）：着いたら層ごとに分けてここへ並べる。`kit`（1,525）→`book`（647）→`protocol`（327）→
  `screens`（21,620）→`shell`（6,404）→`app`（942）、`scenarios`（10,494）

## きっかけを待つ

- 起動：遅く感じたら、捨ててよいsnapshotから。古い年の遅延読み込みは必要なときだけ。
- 保存：遅く感じたら。同じ守りのまま削れる候補は、読み込んだ時のbook.txtの中身を覚えてMD5の代わりに
  直接比べる（109,500件で約35〜40 ms減、メモリ約11 MiB増）と、rename後の読み戻しをinodeの一致の
  確認に替える（約14 ms減）。内訳は検証記録の「Where a save's time goes」。
- `bk`の速さ：遅く感じたら、全件走査・sortの費用を測ってから決める。追加のGADT化は勧めない
  （調査はGitの`5b48008:docs/PERFORMANCE_AND_GADT_STUDY.ja.md`）。
- 予算配分・振替・消化・routing・Budget Window：必要になるまで作らない。
- 表示幅：表が1文字でもずれたら、`cli/width.ml`の手で選んだ範囲を、qemacsのように版の名前つきで
  EastAsianWidth.txtから生成した表に替える（違いはそのファイルの冒頭）。

## 要判断

- LOAMのComplete Since（履歴の完全性の記録）をパリティ一覧に入れるか（Daily Paceの過去日に関わる）。
