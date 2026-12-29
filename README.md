# Git と Atomic の比較

AI が書いたコードを合わせるとき、Git で困る所と、[Atomic](https://github.com/atomicdotdev/atomic) (AI エージェント向けのバージョン管理) で変わる所を、同じ編集で比べた記録です。2026-12-29 に Atomic v0.24.0 と Git 2.43 で試しました。

## 動かし方

Docker があれば動きます (Linux x86_64)。Atomic の登録は要りません。

```bash
docker build -t git-vs-atomic .
docker run --rm --network none git-vs-atomic bash /s/compare.sh
docker run --rm git-vs-atomic bash /s/import.sh https://github.com/pallets/itsdangerous
```

## 2 人が別々に直した Python のファイルを合わせた結果

a と b の編集はそれぞれ単体では動きます。合わせたあとに `price()` を呼び、動くかどうかを見ました。

| 場面 | Git | Atomic |
|---|---|---|
| 離れた行を 1 行ずつ直した | 合わさり、動く | 合わさり、動く |
| 隣り合う行を 1 行ずつ直した | 衝突する | 合わさり、動く |
| 同じ行の別の値を直した | 衝突する | 合わさり、動く |
| 離れた所で、続く 2 行ずつ直した | 合わさり、動く | **中身が二重になって動かない。それでも「衝突なし」と出る** |
| a が関数の名前を変え、b が前の名前で呼び出しを足した | 合わさるが、動かない | 合わさるが、動かない |
| 同じ語を別の語に直した | 衝突する | 衝突する |

4 行目は Atomic の [Issue #382](https://github.com/atomicdotdev/atomic/issues/382) に報告されている不具合と同じ現れ方です。24 回試し、24 回とも同じ結果でした。

5 行目はどちらのツールでも見つかりません。合わせたあとにテストを動かす必要があります。

出力の全文は [results/compare.log](results/compare.log) にあります。

## AI が書いた行の記録

Claude Code の hook を Atomic につなぎ、`shop.py` に割引の処理を足すように頼みました。`atomic blame` を見ると、AI が直した 4 行と元の行を区別できます。`atomic change` には、頼んだ文の初めの部分、モデル (claude-haiku-5-5)、セッションの ID が残っています。

- `atomic blame` の行番号は、5 行のファイルなのに 465〜468 と出ました。[Issue #383](https://github.com/atomicdotdev/atomic/issues/383) に近い報告があります。
- AI の変更を `dev` に入れる操作は、記録していないファイル (`.claude/settings.json`) が残っていると止まりました。よけてからもう一度動かすと入りました。
- トークン数と費用は記録に出ませんでした。`atomic agent attest` と `atomic provenance trace` も、この変更の記録を見つけられませんでした。hook をコンテナの外から呼ぶ独自のつなぎ方なので、Atomic の標準の入れ方で同じになるかは確かめていません。
- `atomic agent enable --agent claude-code` は、説明書ではリポジトリの `.claude/settings.json` に書くとありますが、v0.24.0 では `~/.claude/settings.json` に書きました。ふだん使う環境で実行すると、全体の設定が変わります。

出力は [results/agent-record.log](results/agent-record.log) にあります。

## Git の履歴の取り込み

[pallets/itsdangerous](https://github.com/pallets/itsdangerous) (677 コミット) を `atomic git import` で取り込むと、18 秒で終わりました。取り込まれたのは、統合したブランチの中のコミットを除いた 369 コミットです (`git rev-list --first-parent` の数と同じ)。Git と Atomic のどちらの `status` にも差分は出ませんでした。`.git` は 1.1 MB、`.atomic` は 35 MB です。32 個のタグのうち 12 個は取り込めませんでした。

出力は [results/import.log](results/import.log) にあります。

## 確かめていないこと

- 大きなリポジトリや、多くのエージェントを同時に動かしたときの動作
- Atomic Storage (リモートの置き場所) と、企業向けの機能
- macOS と Windows での動作
