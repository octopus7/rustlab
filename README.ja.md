# Rust Lab

[English](README.md) · [한국어](README.ko.md) · **日本語**

Rust Lab は、Rust を使って 3D エフェクトとアニメーションを試作するリポジトリです。

## スキルブック

[深淵の束縛の制作過程を15段階で比較](skillbook/docs/abyssal-bind.ja.md)

## ClassicFX

[ClassicFX](classicfx/) はテクスチャを貼ったメッシュと、カメラの方を向くパーティクルを組み合わせます。上部のタブまたは **← / →** で [Starwell](classicfx/effects/starwell/) と 4 種類のファンタジーエフェクトを切り替えます。スライダーの値はビューアーを閉じるまで個別に保持されます。**Reset** で選択中のエフェクトを初期値に戻し、**H** で操作パネルの表示を切り替えます。

| エフェクト | 主な調整項目 |
| --- | --- |
| [三日月斬り](classicfx/effects/crescent-slash/effect.toml) | 振り角、刃の幅、残像数 |
| [連鎖する稲妻](classicfx/effects/chain-lightning/effect.toml) | 連鎖回数、分岐数、更新頻度 |
| [癒やしの光](classicfx/effects/healing-light/effect.toml) | 光線の数、上昇する粒子の数、蓮の花の大きさ |
| [ファイアボール](classicfx/effects/fireball/effect.toml) | 飛行速度、炎の尾の長さ、爆発半径 |

`--set` で今回の実行にだけ適用する値を指定できます。初期値は各エフェクトの `effect.toml` で変更します。

```sh
cargo run --release --manifest-path classicfx/Cargo.toml
cargo run --release --manifest-path classicfx/Cargo.toml -- fireball --set trail_length=3.2 --set sparks=200
cargo run --release --manifest-path classicfx/Cargo.toml -- starwell --capture classicfx/captures --times 0,1.5,3
```

ドラッグでカメラを回転し、ホイールで拡大・縮小します。**C** で視点をリセットし、**Space** で再生と一時停止を切り替えます。**R** で先頭に戻り、タイムラインをドラッグすると任意のフレームを確認できます。

## SFX Lab

[SFX Lab](sfxlab/README.ja.md) では、リアルタイムのショーケースと、並行作業向けのオフライン GPU レンダラーを組み合わせています。

![5×4 撮影モードの最初のページに並ぶ開発者おすすめの 20 種類](sfxlab/docs/images/showcase.webp)

### Persistent モードでの 1 時間

16 のエージェントが並行して作業し、実働 1 時間で SFX Lab に **713 種類**のエフェクトを追加しました。内訳はファンタジー RPG 向けの 709 種類と、炎のバリエーション 4 種類です。最初の炎 4 種類を含めると、合計は **717 種類**です。16 のうち 1 つのエージェントは、木製の人形 2 体が決闘する 8 秒間のアニメーション [Spellstage](spellstage/) を専任で制作しました。

[並行制作の再現手順](sfxlab/README.ja.md#並行制作を再現する) · [Codex の設定](sfxlab/docs/codex-setup.ja.md)

### 並行作業の待ち時間を減らす仕組み

制作のボトルネックは、変更のたびに結果を確認する工程でした。オフラインレンダラーを使えば、各エージェントは個別のフォルダーで作業し、共有画面の順番や再ビルドを待たずに、担当する ID だけを描画できます。時刻とカメラの角度をまとめて指定でき、出力先も実行ごとに分かれます。

ローカル環境で同じ 16 枚を描画したところ、**4 回に分けて起動すると 2.53 秒**、**一括処理では 0.58 秒**でした。16 枚の PNG はすべてバイト単位で一致しました。

### ショーケースを開く

```sh
cargo run --release --manifest-path sfxlab/Cargo.toml -- --film
```

**S** で開発者のおすすめと全件表示を切り替えます。**← / →** でページを移動し、**Esc** で終了します。

[SFX Lab の使い方とオフラインでの作業手順](sfxlab/README.ja.md) · [エフェクトのソース](sfxlab/effects/) · [Spellstage](spellstage/)
