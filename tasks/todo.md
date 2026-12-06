# やること

まだのことだけを、上ほど先に置く。済んだら、その作業のコミットで消す（何をしたかはGitと
[検証記録](../docs/VERIFICATION.md)に残る）。不具合は再現できる形で書く：コマンドと、打った
答えの順（例：`bk pay` → `q` → Enter）。コマンドは[cli/README](../cli/README.md)。
済んだ項目の残る前の版は`858b489:tasks/todo.md`、TUIの未完了・受入領域は`6453e14:tasks/todo.md`
（TUIは2026-11-11に戻した。その一覧はまだここへ戻していない）。

## 不具合

- CIのLinux PTYの検査がときどき落ちる：`f42232f`と`7b4c04e`の1回目に`FAIL: TUI exited with code 1`。
  どちらもやり直しで通る。ログにはその1行しか出ない（`tools/ci-tui-pty`は`log_user 0`）ので、
  原因はまだ探せていない。案：落ちたときに、それまでの画面の出力を末尾だけ出すようにする。

## 次

- 戻した画面（TUI）を普段使いして、合わないところ（気づいたらここに足す）。実端末・IMEでの確認は本人。
- `tui/README.md`のコマンドの説明は削除前のまま：画面の説明だけに直し、コマンドは`cli/README.md`へ任せる。
- `6453e14:tasks/todo.md`のTUIの未完了・受入領域から、今も要るものだけをここへ戻す。
- 家計で日々足りないと感じたもの（気づいたらここに足す）。
- 認められたMeasure・Locusの型（2026-10-28に設計で止めた）：再開はGitの
  `5b48008:docs/ADMITTED_TYPES_STUDY.ja.md`から。

## 仕上げ（AGENTS.mdの2026-12-05の決定）

1ファイル（`.ml`と`.mli`の組）ずつ、`household/amount.ml`の形へ。書き直しは確かめてからコミット・pushまで進め、moko は
あとから読む（2026-12-05）。動きは変えない（前後の版を同じ入力で比べ、速さも比べる）。遅くなったら（ぶれの5%を超えたら）速い形にして、理由をコメントに書く（2026-12-05）。答えや`.mli`の型が
変わるときは先に聞く。コミットの件名は`Finish <path>`、済んだら行を消す。
済んだもの：`household/amount.ml`（`53255fd`）と`Finish`の件名のコミット。内側（household）から外側（tui）へ、小さいものから。

- `tui/`（41,959行）：着いたら層ごとに分けてここへ並べる。`screens`（21,620）→`shell`（6,404）→`app`（942）、`scenarios`（10,494）
  `screens`は1ファイルずつ整える前に、編集の流れ（入力→Preview→保存→失敗なら入力に戻ってお知らせ）を
  共通の部品にする（moko の決定、2026-12-06）。まず編集画面2つで試して減る行数を確かめてから広げる。
  試した結果（2026-12-06）：`edit_flow`（113行）で日付の修正とScheduledの取り消しが226→159行。Actualの
  逆仕訳（reversal）の画面まで広げた（moko の決定、2026-12-06）：3画面で363→259行、部品込みで差し引き+9行。
  部品は小さな問い（`date`、`too_small`、`unread`）だけにし、確かめの順番と文言は各画面に書く（moko の決定、
  2026-12-06）：部品込みで371行。
  同じときに：日付の確かめ（`Day.is_valid`）と短い表示（`tui/book/day_text`）は1か所に、レポート画面の
  ヘルプとスクロールの一歩（1通り、moko の決定、2026-12-06）は`report_frame`/`report_period`に寄せた。期間キーの受け方は各画面に書く。
  `screens`は小さいものから：day → exchange → observe → settlements → loci → attention → balances →
  scheduled → actual → pace → editors → reports。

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
