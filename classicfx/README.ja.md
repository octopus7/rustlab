![ClassicFX の 3×3 画面で 9 種類のファンタジーエフェクトを比較](docs/images/showcase.webp)

# ClassicFX

[English](README.md) · [한국어](README.ko.md) · **日本語**

[Rust Lab](../README.ja.md) / **Starwell と 9 種類のファンタジーエフェクト** · Rust 2024 · wgpu · WGSL · egui

剣を振る角度や雷の枝分かれの数、炎が冷める速さを変えながら、その場で結果を確認できるリアルタイムエフェクトビューアーです。3×3 の比較画面で 27 本のスライダーを調整したり、個別のエフェクトを開いてカメラを回し、任意の時点の様子を確認したりできます。

## すぐに実行する

Rust 2024 エディションに対応した Rust と Cargo、および wgpu 対応の GPU が必要です。同じリポジトリの [Skillbook](../skillbook/) のポストプロセスと GPU キャプチャのコードを利用するため、2 つのフォルダーを同じ階層に配置してください。リポジトリのルートから PowerShell で実行します。

```powershell
Set-Location classicfx
cargo build --release --locked
$fx = '.\target\release\classicfx.exe'
& $fx --list
& $fx --grid 3
```

ウィンドウを閉じた後、同じ PowerShell で以下の例を 1 行ずつ実行できます。引数なしで起動すると [Starwell](effects/starwell/effect.toml) が開きます。`--grid` は 2×2、`--grid 3` は 3×3 の画面を表示します。`--set` は単独表示でその実行時にのみ適用されます。最後のコマンドではファイアボールの炎のカードを 120 枚に増やし、煙の寿命を 1.2 秒に指定しています。

```powershell
& $fx --grid
& $fx crescent-slash --paused --time 0.18 --floor
& $fx fireball --set body_cards=120 --set smoke_life=1.2 --yaw -35
```

## 画面の操作

| 操作 | 結果 |
| --- | --- |
| **2 × 2** · **3 × 3** | 各区画にエフェクトと 3 本のスライダーを表示します。 |
| 比較画面のエフェクト名 · 右上のグリッドアイコン | エフェクト名をクリックすると単独表示が開き、アイコンをクリックするとその区画の床グリッドを切り替えます。 |
| スライダーのドラッグ · ダブルクリック | 値をその場で変更したり、その項目のデフォルト値に戻したりできます。 |
| **G** · **Esc** | G で単独表示と比較画面を切り替えます。Esc で比較画面を終了します。 |
| **← / →** · **H** · **Reset** | 単独表示でエフェクトの切り替え、調整パネルの開閉、現在のエフェクトのデフォルト値への復元を行います。 |
| ドラッグ · ホイール · **C** | 単独表示でカメラの回転、ズーム、初期視点への復帰を行います。 |
| **Space** · **R** · タイムライン | 一時停止と再生を切り替えたり、最初に戻ったりできます。単独表示ではタイムラインをドラッグして任意の時点を探せます。 |

各エフェクトの調整値は両方の画面で共有され、ウィンドウを閉じるまで保持されます。次回の起動でも使用する値は、各フォルダーの `effect.toml` を直接編集して保存してください。実行ファイルを移動した場合は、`--root` でエフェクトのフォルダーを格納したディレクトリを指定してください。

## 画面上の並び順とデフォルト値

表は 3×3 画面の左上から横方向に読みます。2×2 では 3×3 の左上にある 2×2 の区画を使用します。別途用意されている Starwell のデフォルトは、周期 6 秒、パーティクル 180 個です。

| エフェクトと ID | 周期 | 注目する変化 | 比較画面のデフォルト値 |
| --- | ---: | --- | --- |
| [三日月斬撃](effects/crescent-slash/effect.toml) `crescent-slash` | 0.8 秒 | 1 つの曲面上を移動する複数の軌跡と 2 回の斬撃 | `arc=144` `width=0.72` `sparks=128` |
| [連鎖雷撃](effects/chain-lightning/effect.toml) `chain-lightning` | 4 秒 | 異なる経路に発生する雷の主幹と枝分かれ | `strands=4` `branches=3` `arc_width=1` |
| [衝撃閃光](effects/impact-flash/effect.toml) `impact-flash` | 0.75 秒 | 閃光から飛び散る金色の火花の角度と距離 | `sparks=96` `spread_angle=100` `launch_speed=9` |
| [世界樹の祝福](effects/healing-light/effect.toml) `healing-light` | 6 秒 | 風に舞う葉の枚数や大きさ、金色の葉の割合 | `leaves=30` `leaf_size=0.5` `gold_share=20` |
| [ファイアボール](effects/fireball/effect.toml) `fireball` | 2.4 秒 | 中心部の温度と大きさ、飛行後に残る炎の軌跡の長さ | `core_heat=1` `radius=0.49` `trail_length=2.8` |
| [大地の一撃](effects/ground-slam/effect.toml) `ground-slam` | 2.5 秒 | 衝撃波に沿って割れる地面と飛び散る岩 | `wave_speed=5` `cracks=10` `rock_height=0.9` |
| [旋風](effects/whirlwind/effect.toml) `whirlwind` | 5 秒 | 回転速度と漏斗の形状、らせんの密度 | `spin=288` `top_ratio=2.4` `spirals=3` |
| [氷の棘](effects/ice-spikes/effect.toml) `ice-spikes` | 3 秒 | 1 列の結晶が順に突き出す間隔と時間差 | `crystals=7` `spacing=0.42` `spawn_delay=0.06` |
| [毒霧](effects/poison-mist/effect.toml) `poison-mist` | 5 秒 | 地面に沿って広がる幅と上昇する高さ、風に流される距離 | `spread_speed=0.45` `smoke_height=1.3` `wind_speed=0.45` |

長さの単位は m、時間は秒、角度は度です。`spawn_delay=0.06` は画面上では 60 ms、相対温度の `core_heat=1` は 100% と表示されます。世界樹の祝福では既存のフォルダー ID である `healing-light` を維持しています。

## 静止画キャプチャと 15 秒のデモ動画

`--capture` はウィンドウを開かず、実行ごとに `run-…/` に PNG と `frames.csv` を生成します。最初のコマンドではファイアボールの飛行、衝突、冷却の様子を、2 つ目では比較画面を 1 枚記録します。

```powershell
& $fx fireball --capture captures --times '0,0.21,0.55,0.84' --width 1920 --height 1080
& $fx --grid 3 --capture captures --width 2880 --height 1620 --time 0
```

`--demo` では全区画の調整値を同時に動かし、60fps で 15 秒分に相当する 900 枚を生成します。短い衝撃や飛行の動きは確認しやすいように再生時間を調整します。フレームごとのエフェクトの時刻とスライダー値は CSV で確認できます。以下の最後の行でのみ FFmpeg の `libx264` エンコーダーが必要です。

```powershell
$out = 'captures/demo-3x3'
& $fx --grid 3 --demo --capture $out --width 3840 --height 2160
if ($LASTEXITCODE -ne 0) { throw "ClassicFX capture failed" }
$run = Get-ChildItem -LiteralPath $out -Directory -Filter 'run-*' | Sort-Object Name -Descending | Select-Object -First 1
ffmpeg -n -framerate 60 -start_number 1 -i "$($run.FullName)/%04d.png" -frames:v 900 -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart "$($run.FullName)/ClassicFX-3x3.mp4"
```

4K の例では 900 枚の PNG に約 5.6 GB を使用しました。手早く確認するには 1920×1080 に下げてください。完成した動画、中間の連番画像、CSV はローカルの `captures/` のみに保管し、コミットの対象から除外します。この文書の代表画像は別途キャプチャし、非可逆圧縮で保存した WebP 1 枚です。

## Unreal Engine 5.9 ショーケース

[ClassicFXShowcase](ue59/ClassicFXShowcase.uproject) は UE 5.9 専用の C++ プロジェクトです。Windows に UE 5.9 用の C++ ビルドツールをインストールした後、上記で使用した `classicfx` フォルダーから PowerShell で実行してください。一から生成する場合は [ショーケース用プリセット](ue59/Showcase.toml) を 1 セット使用します。

```powershell
& $fx --bake-ue59 ue59/Bake --preset ue59/Showcase.toml
.\ue59\Tools\Build.ps1
.\ue59\Tools\Run.ps1 -Mode Import
.\ue59\Tools\Run.ps1 -Mode Preview -View Eye
.\ue59\Tools\Run.ps1 -Mode Preview -View Bird
.\ue59\Tools\Run.ps1 -Mode Record -View Eye
.\ue59\Tools\Run.ps1 -Mode Record -View Bird
```

ベイクでは空のフォルダーにエフェクトごとの三角形、UV、発光色、マテリアルパラメータ、アトラスを保存します。`Import` ではベイクしたデータから圧縮済みのクリップ 9 個とマテリアル、および [ショーケースレベル](ue59/Tools/showcase.py) を作成します。生成されたプロジェクトで `/Game/ClassicFX/Maps/Showcase` を開いて Play を押してください。ベイク済みのデータとアセットがある場合は `Preview` や `Record` から実行できます。

**トレーニングルームの配置**では、UE 標準のチェッカー模様の床に 9 個のアクターを奥行きを変えて配置し、1 台の透視投影カメラで全体を映します。[壁の基準線と目盛り](ue59/Tools/room.py) を目安に、ファイアボールの熱、大地の一撃の衝撃波、旋風の周囲で光がどのように屈折するかを確認できます。`-Mode Preview -NoDistortion` で [局所的な歪み](ue59/Tools/Distortion.hlsl) を無効にし、同じ時点の画面を比較してください。

[カメラの移動経路](ue59/Source/ClassicFXShowcase/ShowcaseDirector.cpp) は 2 種類です。`Eye` は人の目の高さで横方向に移動し、`Bird` はトレーニングルームの上空で緩やかな弧を描いて移動しながら室内を見下ろします。`Preview` に `-StartFrame 150` を追加すると、2 ループ目の開始時の構図を確認できます。カメラの移動中も、歪みは各エフェクトのワールド座標に追従します。

`Record` は各視点につき 5 秒間、2.5 秒の周期を 2 回撮影します。動きの速い三日月斬撃と衝撃閃光は 1 周期に 3 回、残りの 7 種類のエフェクトは 1 回ずつ再生されます。各動画は UE のゲームビューポートで 1280×720、60fps で撮影した 300 フレームを FFmpeg でエンコードし、`captures/ue59/` に保存します。ビューアーの 15 秒間のスライダーデモは別途実行します。

エフェクトを 1 種類だけベイクする場合は、`& $fx fireball --set body_cards=120 --bake-ue59 ue59/Bake/Single` のように ID と新しい出力先を指定し、`.\ue59\Tools\Run.ps1 -Mode Import -BakeRoot ue59/Bake/Single` を実行してください。インポート時に同名の生成済みアセットを更新するため、編集したアセットは事前にバックアップしてください。クリップの再生にはこのプロジェクトの C++ モジュールと Procedural Mesh Component が必要です。ビルボードの向きと半透明のソート順は、ベイク時のカメラを基準に固定されます。

## 実装と検証

[設定と範囲](src/effect.rs)、[エフェクトごとのメッシュ生成](src/effects/)、[マスクと色の処理](src/scene.wgsl)、[比較画面](src/player/grid.rs)、[同時調整用のカーブ](src/player/grid/demo.rs) を個別に管理しています。新しいエフェクトを追加するには、`effects/<id>/` に設定ファイルとアトラスを作成し、Rust モジュールを作って [一覧](src/effects/mod.rs) に登録します。詳細は [新規 5 種類の制作計画](docs/fantasy-effects-plan.ko.md) と [ファイアボールのフリップブック設計](docs/fireball-flipbooks.ko.md) で確認できます。最後の検査では実際の GPU を使い、ウィンドウを開かずにビューアーを操作します。

```powershell
cargo fmt --check
cargo clippy --release --locked --all-targets --no-deps -- -D warnings
cargo test --release --locked -- --include-ignored
```

## 一から再現するためのプロンプト

新しいプロジェクトに以下のプロンプトをコピーすると、ビューアーの動作と画面構成を再現できます。元のピクセル単位の見た目も揃えたい場合は、`effects/` のオリジナルのアトラスと設定ファイルも一緒に渡してください。

```text
Rust 2024 で classicfx というスタンドアロンの 3D エフェクトビューアーを一から作ってください。
eframe と egui で英語の UI を作り、wgpu と WGSL でテクスチャ付きメッシュ、リボン、ビルボードパーテ
ィクルを描画してください。
Rust Lab 内では隣の skillbook の HDR、ブルーム、画面キャプチャ機能を再利用し、空のプロジェクトなら
同じ機能を直接実装してください。
エフェクトごとに effects/<id>/effect.toml とグレースケールのマスクを 2×2 に配置した atlas.png を作
り、固定シードと絶対時刻でシーンを計算してください。
一時停止した状態で値を変更したり時刻を巻き戻したりしても、同じ設定と時刻なら即座に同じ結果を得られ
るようにしてください。

初期画面は周期 6 秒、パーティクル 180 個の Starwell にしてください。
3×3 の 1 行目には、固定した曲面の UV を移動させて 0.07 秒ずつ 0.18 秒間隔で 2 回斬る三日月斬撃、主
幹 4 本から最大 3 段階まで枝分かれする連鎖雷撃、金色の火花とリングが広がる衝撃閃光を配置してくださ
い。
2 行目には、金色の葉脈が入った世界樹の葉 30 枚、立体的なファイアボール、亀裂と岩が波面に沿って現れ
る大地の一撃を入れてください。
3 行目には、らせん状の旋風、時間差で突き出す六角形の氷の棘、風に流される毒霧と気泡を入れてください。
ファイアボールでは炎のカード 96 枚を球の内外に分散させ、2 種類の 16 フレームの炎を再生してください。
通過した軌跡には 32 フレームの煙を残し、寿命に応じてオレンジ色から炭のような色へ冷めて消えるように
してください。

以下の順序で各エフェクトのフォルダー ID、ループ周期、3 本のスライダーのデフォルト値を設定してくださ
い。
crescent-slash  0.8s  arc=144 width=0.72 sparks=128
chain-lightning  4s  strands=4 branches=3 arc_width=1
impact-flash  0.75s  sparks=96 spread_angle=100 launch_speed=9
healing-light  6s  leaves=30 leaf_size=0.5 gold_share=20
fireball  2.4s  core_heat=1 radius=0.49 trail_length=2.8
ground-slam  2.5s  wave_speed=5 cracks=10 rock_height=0.9
whirlwind  5s  spin=288 top_ratio=2.4 spirals=3
ice-spikes  3s  crystals=7 spacing=0.42 spawn_delay=0.06
poison-mist  5s  spread_speed=0.45 smoke_height=1.3 wind_speed=0.45

背景を黒にして、各区画の左上にエフェクト名、右上に横線 2 本と遠近感のある縦線 2 本で構成された床グ
リッドのボタンを配置してください。
下部にはエフェクトごとの色を使ったリアルタイムのスライダー 3 本と現在値を表示してください。
エフェクト名で単独表示を開き、カメラの回転、ズーム、一時停止、時刻のシーク、リセットができるように
してください。
2×2 では 3×3 の左上にある 2×2 の区画を使用し、画面を切り替えても調整値を保持してください。

--list、--set、--grid 3、--capture、--times、--demo に対応してください。
3×3 のデモでは最初のフレームに各エフェクトの代表的な瞬間を表示し、27 本のスライダーを最初から同時に
動かしてください。
3840×2160、60fps で 15 秒間、実際の GPU で 900 枚をレンダリングし、フレームごとの設定を CSV に保存
した上で H.264 動画として検証してください。
ループの境界、時刻の巻き戻し、調整範囲、区画ごとの独立性をテストしてください。
英語、韓国語、日本語の README を作り、非可逆圧縮の WebP 画像 1 枚を共有してください。
動画と制作に使った連番画像はローカルにのみ置き、コミットしないでください。

Unreal Engine 5.9 専用の C++ ショーケースプロジェクトも作ってください。
--bake-ue59 で各エフェクトの三角形、UV、発光色、マテリアルパラメータ、アトラスをエクスポートし、UE
で圧縮済みのクリップとマテリアルに変換してください。
代表的なプリセットは 1 セットだけ残してください。
UE のレベルは格闘ゲームのトレーニングルームのようにしてください。
エンジン標準のチェッカー模様の床を 1 枚作り、奥と左右に基準線と目盛りのある壁を配置してください。
ワールド座標上に 9 個の Procedural Mesh アクターを奥行きを変えて並べ、ひと続きの空間に全体を表示し
てください。
UE の画面からビューアーのカードとスライダーを取り除いてください。
ファイアボールの熱、大地の一撃の衝撃波、旋風にのみ、それぞれの位置と再生時刻に合わせた局所的な画面
の屈折を適用してください。
壁と床の線を目安にして、歪みを有効にした画面と無効にした画面を比較してください。
カメラは、人の目の高さで横方向に移動する Eye と、上空で緩やかな弧を描いて移動しながら見下ろす Bird
の 2 つの経路で演出してください。
毎フレーム、カメラの位置と向きを歪み用のマテリアルに渡してください。
UE のゲームビューポートで各カメラの移動経路を別々に 5 秒ずつ撮影してください。
2.5 秒の周期ごとに三日月斬撃と衝撃閃光は 3 回ずつ、残りは 1 回ずつ繰り返してください。
2 周期目もカメラが途切れずに動き続けるようにしてください。
各動画を 1280×720、60fps、合計 300 フレームの H.264 で書き出し、2 つのループと構図を検証してくださ
い。
動画と中間フレームはコミットしないでください。
```
