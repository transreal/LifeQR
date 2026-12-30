# LifeQR API リファレンス

中でライフゲームが動く QR コード (「生きた QR コード」) を作り、GIF アニメーションとして書き出すパッケージ。どのコマも同じ文字列として読み取れる。
コンテキスト: `LifeQR``。読み込み: `Block[{$CharacterEncoding = "UTF-8"}, Needs["LifeQR`", "LifeQR.wl"]]`。外部依存なし、API キー不要、ノートブックのセルには触れない。
アイデアの出典: YouTube の動画「生きたQRコード」の作り方 (暗い夜も KURAI YOMO) https://www.youtube.com/watch?v=_vS6YF0wZZo 。技法は QArt Codes (Russ Cox) https://research.swtch.com/qart 。実装は独自 (非公式)。
失敗時はメッセージを出して `$Failed` を返す (`LifeQR::toolong`, `LifeQR::badopt`, `LifeQR::badinit`, `LifeQR::nofree`)。オプション名はすべて文字列。

## 用語
型番: QR コードの大きさ 1..40。1 辺のマス数は 17 + 4 型番 (型番 6 は 41、10 は 57、12 は 65)。
モジュール: QR コードの 1 マス。行列では 1 が暗い (黒)、0 が明るい (白)。
盤面 (Field): 自由に塗れるモジュール。ライフゲームはここに表示される。
領域コード (`obj["Regions"]`): 0 機能パターン、1 本文 (固定)、2 従属ビット (誤り訂正ぶん。盤面に合わせて毎コマ解き直す)、3 自由、4 上書き (誤り訂正に頼る)、5 残余ビット。盤面は 3 以上。
堀 (Moat): `"Isolate"` で常に白に固定した盤面のマス。

## 作成
### LifeQR[text, opts] → LifeQRObject
文字列 text を表す QR コードの中でライフゲームを進め、コマ列を作る。
→ `LifeQRObject[<|...|>]`。失敗時 `$Failed`。
Options (QR コード側): "Version" -> Automatic (1..40。Automatic は 6 以上で本文が容量の 2 割以下になる最小の型番), "ErrorCorrection" -> "L" ("L" | "M" | "Q" | "H"), "Mask" -> Automatic (0..7), "Mode" -> Automatic ("Numeric" | "Alphanumeric" | "Byte"), "Priority" -> "Center" (自由に塗れる場所の優先度。"Center" | "Disk" | "Top" | "Bottom" | "Left" | "Right" | "Standard" | n 次の数値行列 | 画像 | 関数 f[{r, c}, n]。値が大きいマスから自由になる), "ErrorBudget" -> 0.5 (誤り訂正能力のうち、わざと上書きに使う割合。0 なら符号語は常に正しい)
Options (ライフゲーム側): "Initial" -> "Random" (初期配置。下の「初期配置の指定」), "Rule" -> "B3/S23" ("B.../S..." 形式 | 規則名 | {誕生数のリスト, 生存数のリスト}), "World" -> "Free" ("Free" | "Confined" | "Coupled"), "Isolate" -> None (None | "Noise" | "Border"), "Wrap" -> True (端を反対側につなぐ), "Reseed" -> "Border" (止まりかけたときの種のまき直し。下の「Reseed の指定」), "Frames" -> 120 (コマ数), "StepsPerFrame" -> 1 (1 コマあたりの世代数), "Warmup" -> 0 (最初のコマの前に進める世代数), "RandomSeed" -> Automatic (整数などを与えると同じ結果を作り直せる)
"World": "Free" は全面でライフゲームを進め、盤面のところだけ表示する (QR コードの裏の別の面で動く)。"Confined" は盤面の外を常に死とする。"Coupled" は塗れないモジュールも表示どおりの色で近傍に数える (動かない黒は死なない生きたセルとして働く)。
"Isolate": "Noise" は従属ビット (領域 2) に接する盤面のマスを常に白にする。"Border" は本文 (領域 1) に接するマスも白にする。"World" -> "Coupled" と "Isolate" -> "Noise" を組み合わせると、盤面の進み方は QR コードの解き直しに左右されず、表示されているコマにライフゲームの規則を当てはめたものが次のコマの盤面 (堀を除く) と一致する。
規則名: "Life", "Conway", "HighLife", "DayAndNight", "Seeds", "Maze", "Replicator", "34Life", "Diamoeba", "2x2", "Morley", "Anneal", "LifeWithoutDeath", "Coral", "Amoeba", "Gnarl", "LongLife"
例: LifeQR["https://www.wolfram.com", "Frames" -> 100, "RandomSeed" -> 1]
例: LifeQR["https://www.wolfram.com", "Version" -> 12, "Initial" -> LifeQRPlace["GosperGliderGun", {14, 14}], "World" -> "Coupled", "Isolate" -> "Noise", "Reseed" -> None, "Wrap" -> False, "Frames" -> 400]

### 初期配置の指定 ("Initial")
"Random": 密度 0.3 の乱数。{"Random", p}: 密度 p の乱数。
"QR": 規格どおりの普通の QR コードの模様から始める (最初のコマは普通の QR コード)。
"Empty" | None: 空。
パターン名 (`LifeQRPattern[]` の名前) | RLE 文字列 (例 "bo$2bo$3o!") | 0/1 行列 | 画像: 中央に置く。n 次の 0/1 行列はそのまま全面に使う。
{"Text", 文字列, "Height" -> 9, "FontFamily" -> Automatic, "Bold" -> True}: 文字を点描にして中央に置く (Rasterize を使う)。
{"Image", 画像, "Size" -> Round[0.6 n], "Threshold" -> Automatic, "Invert" -> False}: 画像を 2 値化して中央に置く。
{"Random", p, {高さ, 幅}}: 密度 p の乱数の小片。
LifeQRPlace[...]: 場所と向きを決めて置く。
上記のリスト: 重ね合わせ (BitOr)。
関数 f: `f[env]` が n 次の 0/1 行列を返す。env は `<|"Size" -> n, "Field" -> 行列, "Regions" -> 行列, "QR" -> 普通の QR コードの行列|>`。

### Reseed の指定 ("Reseed")
"Border" | "All" | "Random" | None | {方法, 規則...} | 連想。
方法: "Border" は盤面に接する塗れないモジュールを、"All" は塗れないモジュールすべてを、一時的に表示どおりの色でライフゲームに参加させる。"Random" は盤面に乱数の種をまく。None はまき直さない。
規則 (既定値): "Threshold" -> 0.03 (1 世代で変わるマスがこれ未満なら停滞。1 未満は盤面に対する割合、1 以上は個数), "Patience" -> 3 (停滞が続く世代数), "Cooldown" -> 6, "Duration" -> 1, "Density" -> 0.15, "MinGeneration" -> 8, "MaxPeriod" -> 6 (この周期以下の繰り返しも停滞とみなす)
例: "Reseed" -> {"Random", "Density" -> 0.2}

### LifeQRPlace[pattern, pos, opts]
"Initial" の中で、パターンを置く場所と向きを指定する入れ物 (単独では評価されない)。
pattern はパターン名 | RLE 文字列 | 0/1 行列 | 画像 | {"Text", ...} | {"Image", ...} | {"Random", p, {h, w}}。pos は左上のマス {行, 列} | Center | Scaled[{行, 列}] (中心位置の割合)。省略時 Center。はみ出した部分は捨てる。
Options: "Rotate" -> 0 (反時計回りに 90 度を k 回), "Flip" -> False (True | "Horizontal" は左右反転、"Vertical" は上下反転。回転のあとに反転する)
例: LifeQRPlace["LWSS", {30, 14}, "Rotate" -> 2]

### LifeQREmbed[text, target, opts] → LifeQRObject
0/1 行列または画像 target を描き込んだ QR コードを作る。target をリストにするとコマ列になる (自作のセルオートマトンや動画を入れる用)。
n 次でない 0/1 行列は中央に置く。画像は n 次に縮小して 2 値化する。
Options: "Version" -> Automatic, "ErrorCorrection" -> "L", "Mask" -> Automatic, "Mode" -> Automatic, "Priority" -> "Center", "ErrorBudget" -> 0.5
例: LifeQREmbed["https://www.wolfram.com", CellularAutomaton[{224, {2, {{2, 2, 2}, {2, 1, 2}, {2, 2, 2}}}, {1, 1}}, RandomInteger[1, {41, 41}], 60], "Version" -> 6]

### LifeQRPlain[text, opts] → 0/1 行列
規格どおりの普通の QR コードを返す (1 が暗いモジュール)。
Options: "Version" -> Automatic (収まる最小の型番), "ErrorCorrection" -> "M", "Mask" -> Automatic, "Mode" -> Automatic

## 結果オブジェクト
### LifeQRObject[assoc]
`LifeQR` / `LifeQREmbed` の結果。`obj[key]` で項目を取り出す。無い項目は `Missing["KeyAbsent", key]`。
`obj["Properties"]` → 項目名のリスト
"Text" (文字列), "Version", "Size" (1 辺のマス数 n), "ErrorCorrection", "Mask", "Mode"
"Frames": コマのリスト。各コマは n 次の 0/1 行列 (QR コード全体。余白なし)
"LifeFrames": 各コマのライフゲームの盤面 (n 次の 0/1 行列。`LifeQREmbed` では描き込んだ絵)
"Field": 盤面なら 1 の n 次行列。"Regions": 領域コードの n 次行列
"ErrorCounts": コマごと・ブロックごとの、わざと入れた誤りの符号語数。"Correctable": 1 ブロックで訂正できる符号語数。"ErrorBudget": 上書きに使う上限の符号語数
"ReseedFrames": 種をまき直したコマの番号
"Rule", "World" (`LifeQREmbed` では None), "Moat" (堀なら 1 の n 次行列。`LifeQR` のみ), "Setup" ({Priority, ErrorBudget} の指定値)

## 表示・書き出し
### LifeQRImages[obj, opts] → {Image, ...}
各コマを画像にする。
Options: "ModuleSize" -> 8 (1 マスの画素数), "QuietZone" -> 4 (余白のマス数), "DarkColor" -> Black, "LightColor" -> White, "LifeColor" -> Automatic (盤面の生きたセルの色。Automatic は DarkColor), "TrailColor" -> None (直前のコマで生きていたセルの色。明るい色にする)

### LifeQRAnimate[obj, opts]
ノートブック上でアニメーション表示する (ListAnimate)。
Options: LifeQRImages のオプション, "FrameDuration" -> 0.25 (秒)

### LifeQRExport[file, text, opts] → パス
`LifeQR[text, opts]` を作って書き出す。
### LifeQRExport[file, obj, opts] → パス
作成済みの LifeQRObject を書き出す。
file がファイル名だけのときは、ノートブックのあるフォルダーに置く (未保存なら `$packageDirectory`、それも無ければパッケージのあるフォルダー)。拡張子 gif は GIF アニメーション。コマが 1 枚なら静止画。それ以外の拡張子はコマ列をそのまま Export に渡す。
Options: LifeQR のオプション, LifeQRImages のオプション, "FrameDuration" -> 0.25 (秒), "FirstFrameDuration" -> Automatic (最初のコマだけ長く見せる秒数), "Loop" -> True
例: LifeQRExport["lifeqr.gif", "https://www.wolfram.com"]
例: LifeQRExport["lifeqr_gun.gif", obj, "ModuleSize" -> 6, "FrameDuration" -> 0.08, "FirstFrameDuration" -> 1]

## 検査・図
### LifeQRVerify[obj, opts]
各コマを `BarcodeRecognize` で読み取り、もとの文字列に戻るかを調べる。符号語の検査と、わざと入れた誤りの個数も報告する。
→ <|"Text" -> ..., "FramesChecked" -> 個数, "Decoded" -> 読めた個数, "FailedFrames" -> {番号...}, "CodewordsValid" -> True|False, "PayloadIntact" -> True|False, "MaxByteErrors" -> {ブロックごとの最大...}, "Correctable" -> 訂正できる上限, "OK" -> True|False|>
Options: "Frames" -> All (All | 個数 (等間隔に選ぶ) | 番号のリスト), "ModuleSize" -> 6, "QuietZone" -> 4
`LifeQREmbed` の結果にも使える。

### LifeQRRegionPlot[obj]
### LifeQRRegionPlot[text, opts]
どのモジュールが本文・従属ビット・自由に塗れる場所なのかを色分けして示す (凡例つき)。堀があれば青で示す。
opts は LifeQR のオプションと Graphics のオプション (obj の形では Graphics のオプションのみ)。
例: LifeQRRegionPlot["https://www.wolfram.com", "Version" -> 12, "World" -> "Coupled", "Isolate" -> "Noise", "Wrap" -> False]

## パターン
### LifeQRPattern[] → {名前, ...}
名前付きパターンの一覧。
### LifeQRPattern[name] → 0/1 行列
名前付きパターンまたは RLE 文字列を 0/1 行列にする。解釈できなければ `$Failed`。
名前: "Acorn", "BHeptomino", "Beacon", "Beehive", "Blinker", "Block", "Boat", "Copperhead", "Diehard", "Galaxy", "Glider", "GosperGliderGun", "HWSS", "LWSS", "Loaf", "MWSS", "Pentadecathlon", "PiHeptomino", "Pulsar", "RPentomino", "SimkinGliderGun", "Thunderbird", "Toad", "Tub"

## 注意
誤り訂正の余裕を使って描いているので、確実に読ませたい用途には使わない。
読み取りの確認は `LifeQRVerify` (BarcodeRecognize) による。実機のカメラでの読み取りは別に確かめること。
大きなパターン (グライダー銃は 9 x 36) を置くときは "Version" を大きくして盤面を広げる。盤面の形は `LifeQRRegionPlot` で確かめる。
