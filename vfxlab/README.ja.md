# VFX Lab

[English](README.md) · [한국어](README.ko.md) · **日本語**

[Rust Lab](../README.ja.md) / **エフェクト 717 種類** · **開発者のおすすめ 138 種類** · Rust、wgpu、WGSL

[General VFX](general/DYNAMICS.md) では、飛行・天候・爆発・地形の 3D エフェクト 20 種類と、スキルブックの木製人形に適用する [16 種類の状態変化](general/AUTHORING.md) を確認できます。`cargo run --release --bin generalvfx` で起動し、Space で一時停止して O を押すとカメラが周回します。同じ一覧の別の項目を右クリックすると、2 つのエフェクトを重ねられます。E で素材を書き出し、[UE 5.8 用の変換ツール](general/WORLD-HANDOFF.md) で Niagara システムとカメラシーケンスを生成できます。

![5×4 撮影モードの最初のページに並ぶ開発者おすすめの 20 種類](docs/images/showcase.webp)

## オフラインレンダラーで並行作業を進める

Persistent モードでの実働 1 時間で、最初の炎 4 種類に **713 種類**のエフェクトを追加しました。各担当者はショーケース画面の順番を待たずにシェーダーを編集し、複数のアングルで結果を確認できます。

一度ビルドした実行ファイルを直接呼び出せば、Cargo のビルドロックを待たずに済みます。エフェクトごとに独立したフォルダーがあり、レンダラーは起動時に変更を読み込み、毎回新しいフォルダーに結果を保存します。

### 16 枚の一括レンダリングを試す

```powershell
cd vfxlab
cargo build --release --locked
$lab = '.\target\release\vfxlab.exe'
& $lab --capture captures --times '1,2' --yaws '0,90' --jobs 4 --save-source candle torch campfire inferno
```

エフェクト 4 種類に、時刻 2 通りと角度 2 通りを組み合わせます。ローカル環境での実測は、4 回に分けて起動すると 2.53 秒、一括処理では 0.58 秒でした。16 枚の PNG はすべてバイト単位で一致しました。

[炎 4 種類の比較](docs/results.md) · [作業記録](docs/work-log.md)

## 並行制作を再現する

[サブエージェント数の設定と Persistent モードの有効化](docs/codex-setup.ja.md)を確認してください。実際の作業ではサブエージェント 16 個のうち 15 個がエフェクト、1 個が Spellstage を担当しました。1 時間で 713 種類という実績は、GPU、難易度、利用枠によって変わります。

### まず 2 種類で試す

上の例に従って一度だけビルドします。既存の一覧に影響しないよう、`vfxlab` から `captures/` 配下の新しいフォルダーを使います。以下はメインエージェントに送る指示の例です。

> サブエージェントを 2 個並行して起動してください。一方に青い火花がらせんを描く `blue-spiral`、もう一方に霜の輪が浮かび上がる `frost-ring` を割り当て、編集前に担当を報告してください。
>
> 作業場所は `vfxlab` です。下のコマンドの ID を担当分に置き換え、ビルド済みの実行ファイルを使います。それぞれ `captures/trial/effects/` 内の担当フォルダーにある TOML と WGSL だけを編集します。共通ファイルは変更せず、ID が既存ならその作業を止めて報告してください。
>
> 各エフェクトを時刻 2 通り、角度 2 通りでオフライン描画し、PNG 4 枚を比較して見切れ、動き、奥行きを確認してください。問題があれば修正して再描画します。両方が合格するか 10 分経過したら終了し、ID、レポートのパス、残る問題を報告してください。コミットは不要です。

```powershell
$lab = '.\target\release\vfxlab.exe'
$id = 'blue-spiral'
& $lab --root captures/trial/effects --new $id
& $lab --root captures/trial/effects --capture captures/trial/renders --jobs 1 --times '1,2' --yaws '0,90' --save-source $id
```

各担当者が自分の ID で一度実行します。初期ファイルを編集した後は描画コマンドだけを繰り返します。成功すると、実行ごとに `captures/trial/renders/run-…/` に各エフェクトの PNG 4 枚とレポートが保存されます。

### 1 時間に拡張する指示の例

> 実働 60 分で最大 16 個のサブエージェントを使ってください。15 個にはそれぞれ異なるテーマと固有の ID 接頭辞を割り当て、残り 1 個には別の Spellstage シーケンスを任せます。先ほどのフォルダー分離と目視確認の条件を守り、各バッチを確認してから次に進みます。55 分で新規制作を終了し、残りの時間で全体を検証してください。重複を除いた追加数、失敗一覧、経過時間を報告してください。

作業後に下のコマンドで新しい一覧を一括検証します。`--jobs 4` はレンダラープロセスごとのワーカー数です。複数のプロセスが GPU を共有するため、負荷が高ければメインエージェントが描画をまとめ、ほかの担当者は編集を続けます。

```powershell
.\target\release\vfxlab.exe --root captures/trial/effects --capture captures/trial/renders --jobs 4 --times '1,2' --yaws '0,90'
```

## 起動

Rust 1.95 以降と wgpu 対応の GPU を用意し、`vfxlab` フォルダーで実行します。

```powershell
cargo run --release
cargo run --release -- --list
cargo run --release -- campfire
cargo run --release -- --effect torch --yaw 75 --pitch 25 --zoom 1.2
```

### 5×4 撮影モード

`cargo run --release -- --film` で開発者のおすすめを全画面表示します。画面にはカードと名前、金色の星だけが残ります。**S** で全件表示と切り替え、**← / →** でページ移動、**Space** で一時停止、**Esc** で終了します。

```powershell
cargo run --release -- --video captures/showcase.mp4
```

libx264 に対応した FFmpeg に PATH を通し、未使用の出力名を指定します。ウィンドウを開かずに 1920×1080、30 fps の無音 MP4 を生成します。おすすめ 138 種類を 1 ページ 1 秒、続いて全 717 種類を 1 ページ 0.5 秒で表示します。現在の構成では合計 25 秒です。

### 閲覧と絞り込み

格子ボタンを押すたびに 2×2、3×3、4×4 の順で切り替わります。Ctrl+F で ID、タイトル、説明を検索できます。`fire #L` のように単語とサイズを組み合わせられます。

カードのハートでお気に入りを登録・解除します。上部のハートでお気に入りだけを表示できます。登録すると `effects/.vfxlab-favorites/<ID>` に空のファイルができ、Git の対象から除外されます。`--root` 指定時はそのフォルダー内に保存します。別のウィンドウでの変更は F5 で読み込みます。

金色の星は開発者のおすすめです。星とハート、検索条件を併用できます。おすすめの変更は [recommended.txt](src/recommended.txt) に 1 行 1 ID で記入し、再ビルドすると反映されます。個人のお気に入りとは独立しています。

| 操作 | 動作 |
|---|---|
| カードをクリック、または 1–4 | 個別表示。数字キーは先頭 4 枚に対応 |
| ← / → | ページ移動、個別表示では前後のエフェクトへ移動 |
| ドラッグ / ホイール | 個別表示でカメラを回転 / ズーム |
| Space / R | 一時停止・再生 / 0 秒に戻す |
| O / C | 自動回転の切り替え / 初期カメラに戻す |
| H / Esc | 個別表示の UI を切り替え / 一覧に戻る |
| F5 | 一覧とシェーダーを再読み込み |

一時停止中に **O** を押すと、同じ瞬間を別の角度から観察できます。

### カードの容量表示

白いファイルアイコンは固有の WGSL と TOML に共通シェーダー 3 ファイルを加えた容量を示します（1 KB = 1,000 B）。頂点シェーダーは画面全体を覆う三角形を 1 枚描き、フラグメントシェーダーは各ピクセルの視線に沿ってエフェクトを計算します。個別のメッシュやテクスチャのファイルは不要です。カードにポインターを重ねると正確なバイト数が表示されます。複数のエフェクトをまとめる場合は共通分を 1 回だけ加算します。実行に必要なレンダラーと、共有ノイズテクスチャ 256 KiB などの GPU メモリは含みません。

## プロジェクトのファイル構成

| パス | 役割 |
|---|---|
| [effects/candle/effect.toml](effects/candle/effect.toml) | カードのタイトル、サイズ、説明。フォルダー名が ID になります。 |
| [effects/candle/effect.wgsl](effects/candle/effect.wgsl) | カメラ位置、視線方向、時刻から色を求める関数 |
| [src/common.wgsl](src/common.wgsl) · [src/light.wgsl](src/light.wgsl) | ノイズ、交差判定、発光表現の共通関数 |
| [src/screen.wgsl](src/screen.wgsl) | 全画面の三角形、ピクセルごとの視線、シェーダーのエントリーポイント |
| [src/render.rs](src/render.rs) | シェーダーの結合、GPU リソースの作成、描画と読み戻し |
| [src/main.rs](src/main.rs) · [src/catalog.rs](src/catalog.rs) · [src/starter.wgsl](src/starter.wgsl) | 起動オプション、エフェクトの検出、`--new` 用テンプレート |
| [src/batch.rs](src/batch.rs) · [src/shots.rs](src/shots.rs) | 並列キャプチャ、構図と時刻の順序、レポート |
| [src/showcase.rs](src/showcase.rs) · [src/ui.rs](src/ui.rs) · [src/recommended.txt](src/recommended.txt) | 一覧の操作、カード表示、ビルドに含めるおすすめ一覧 |
| [src/showcase/film.rs](src/showcase/film.rs) | 5×4 撮影モードと MP4 出力 |
| `captures/` · `effects/.vfxlab-favorites/` · `target/` | ローカルのキャプチャ、お気に入り、ビルド成果物。すべて Git の対象外です。 |

### エフェクトを 1 つ移す場合

互換性のある VFX Lab に Candle を移すには、`effects/candle/` の 2 ファイルをフォルダーごとコピーします。`--save-source` もこの 2 ファイルを保存します。共通シェーダー 3 ファイルは移行先の実行ファイルに含まれています。

別のレンダラーに移植する場合は、`effect.wgsl` → `common.wgsl` → `light.wgsl` → `screen.wgsl` の順に結合します。`vs_main` の 3 頂点で画面を覆う三角形を作り、`fs_main` がピクセルごとに視線を求めて `effect` を呼び出します。グループ 0 のバインディング 0～2 には順にフレーム用ユニフォームバッファ、64³ R8 ノイズテクスチャ、サンプラーを渡します。生成シードとバッファ配置は `render.rs` にあります。カードに表示する 5 ファイルはソースデータで、実行にはレンダラーが必要です。

## オフラインレンダリング

```powershell
cargo build --release --locked
$lab = '.\target\release\vfxlab.exe'
& $lab --capture captures --jobs 4 --time 2
& $lab --capture captures --yaw 90 --pitch 12 candle torch
& $lab --capture captures --yaw 30 --pitch 76 campfire
```

実行ごとに `captures/run-…/` を作り、480×480 の PNG と `report.md` を保存します。ID を省略すると全件を処理し、同じ ID は一度だけ処理します。既定の時刻は 2 秒です。`--yaw` で水平方向、`--pitch` で俯角（0～80°）、`--zoom` で倍率（0.5～2 倍）を指定します。

GPU の初期化は実行ごとに 1 回、シェーダーのコンパイルはエフェクトごとに 1 回です。既定では最大 4 ワーカーで、読み取り専用のノイズテクスチャと GPU キューを共有します。シェーダーとカメラバッファは各ワーカーが個別に持ち、描画先と読み戻しバッファを再利用します。`--jobs` は同時処理するエフェクト数の上限です。同じエフェクトのフレームは順番に処理します。シェーダーやメタデータに問題があると、その ID のエラーログを残し、ほかの処理を終えてから失敗を返します。

### 構図の指定と連番出力

```powershell
$lab = '.\target\release\vfxlab.exe'

& $lab --capture captures --shot '2,0,12,1' --shot '1.4,144,18,1' --save-source campfire

& $lab --capture captures --time 0 --frames 48 --fps 24 torch
```

- `--times` は `--time` の別名です。`--yaws` の角度ごとに時刻を指定順に処理します。角度が 1 つなら `--yaw` を使えます。
- `--shot '時刻,水平角,俯角,倍率'` を繰り返して構図を指定します。後ろ 2 項目の省略時はカメラ設定を使います。`--time`、`--yaw`、`--yaws`、`--frames` との併用はできません。
- `--frames N` は 1 つの開始時刻から各角度につき N 枚を出力します。既定は 30 fps です。
- 1 枚なら `<ID>.png`、複数なら `<ID>/0001.png` からの連番です。レポートには時刻とカメラ設定が残ります。
- `--save-source` は実行フォルダー内の `sources/<ID>/` に 2 つのソースを保存します。その `sources` を `--root` に指定すると当時のファイルで再実行できます。

## 並行してエフェクトを追加する

1. 作業ごとに固有の ID を割り当てます。先頭は半角英小文字か数字で、2 文字目以降はハイフンとアンダースコアも使えます。
2. `& $lab --new blue-flame` を実行します。同時に同じ ID を指定しても既存のフォルダーは上書きされません。
3. `effects/blue-flame/effect.toml` と `effect.wgsl` だけを編集します。TOML にタイトル、サイズ、説明を書きます。共有の登録ファイルはありません。XS、S、M、L、XL、その他の順で、同じサイズでは ID 順に並びます。
4. `& $lab --capture captures blue-flame` で担当分を確認します。独立した一覧には `--root` を使い、統合後に全件を描画します。

WGSL に `fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f` を定義します。引数はワールド空間のカメラ位置、正規化された視線方向、秒単位の時刻です。背景を含む RGB を返します。Y 軸が上、床は y=0 で、カメラは (0, 0.30, 0) を向きます。水平角 0° で +Z 側、90° で +X 側です。[共通 WGSL](src/common.wgsl) に 3D ノイズとレイ・ボックス交差判定があります。各シェーダーは別々にコンパイルされるので、補助関数名は重複しても構いません。

ビルドと通常のキャプチャは Git の対象外です。出力先を変えても実行フォルダーごとに `.gitignore` が作られます。文書に使う画像は `docs/images/` に置きます。

## 検証

```powershell
cargo fmt --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
cargo test --locked -- --include-ignored
```

最後のコマンドには GPU を使うオフライン描画と画面操作のテストも含まれます。
