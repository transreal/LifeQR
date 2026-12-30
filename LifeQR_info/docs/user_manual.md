# LifeQR ユーザーマニュアル

中でライフゲームが動く QR コード（「生きた QR コード」）を作り、GIF アニメーションとして書き出します。どのコマを読み取っても、同じ文字列になります。

アイデアの出典: YouTube の動画 [「生きたQRコード」の作り方](https://www.youtube.com/watch?v=_vS6YF0wZZo)（暗い夜も KURAI YOMO）。本パッケージはそのアイデアを独自に実装した非公式のものです。

以下の例では、パッケージを読み込み済みとします（[setup.md](setup.md)）。

---

## 1. 作る・書き出す

### LifeQRExport

生きた QR コードを作って、GIF アニメーションとして書き出します。書き出したファイルのパスを返します。

```mathematica
LifeQRExport[file, text, opts]
LifeQRExport[file, obj, opts]    (* 作成済みの LifeQRObject を書き出す *)
```

```mathematica
LifeQRExport["lifeqr.gif", "https://www.wolfram.com"]
```

`file` がファイル名だけのときは、ノートブックのあるフォルダーに置きます（未保存なら `$packageDirectory`）。`LifeQR` と `LifeQRImages` のオプションに加えて、次のオプションを取ります。

| オプション | 既定値 | 意味 |
|-----------|--------|------|
| `"FrameDuration"` | `0.25` | 1 コマの秒数 |
| `"FirstFrameDuration"` | `Automatic` | 最初のコマだけ長く見せる秒数 |
| `"Loop"` | `True` | 繰り返し再生する |

### LifeQR

コマ列を作り、`LifeQRObject` を返します。

```mathematica
obj = LifeQR["https://www.wolfram.com", "Frames" -> 100, "RandomSeed" -> 1]
```

`"RandomSeed"` を決めておくと、同じ結果を作り直せます。主なオプションは「3. ライフゲームの設定」「4. QR コードの設定」で説明します。

### LifeQRObject

結果のオブジェクトです。`obj["Frames"]` でコマ（0/1 行列、1 が黒）のリスト、`obj["Properties"]` で項目の一覧が得られます。

```mathematica
Dimensions[obj["Frames"]]
(* => {100, 41, 41} *)
```

---

## 2. 見る・確かめる

### LifeQRAnimate

ノートブック上でアニメーション表示します。

```mathematica
LifeQRAnimate[obj, "FrameDuration" -> 0.1]
```

### LifeQRImages

各コマを画像のリストにします。

```mathematica
First[LifeQRImages[obj, "ModuleSize" -> 10]]
```

| オプション | 既定値 | 意味 |
|-----------|--------|------|
| `"ModuleSize"` | `8` | 1 マスの画素数 |
| `"QuietZone"` | `4` | 余白のマス数 |
| `"DarkColor"` / `"LightColor"` | `Black` / `White` | 暗いマス・明るいマスの色 |
| `"LifeColor"` | `Automatic` | 盤面の生きたセルの色 |
| `"TrailColor"` | `None` | 直前のコマで生きていたセルの色（明るい色にします） |

色を変えるときは、暗い色は十分暗く、明るい色は十分明るくしてください。

```mathematica
LifeQRExport["lifeqr_color.gif", obj, "LifeColor" -> RGBColor[0, 0.3, 0.45],
  "TrailColor" -> RGBColor[0.85, 0.93, 1], "ModuleSize" -> 10, "FrameDuration" -> 0.15]
```

### LifeQRVerify

全コマを `BarcodeRecognize` で読み取り、もとの文字列に戻るかを調べます。

```mathematica
LifeQRVerify[obj]
(* => <|"Text" -> "https://www.wolfram.com", "FramesChecked" -> 100, "Decoded" -> 100,
       "FailedFrames" -> {}, "CodewordsValid" -> True, "PayloadIntact" -> True,
       "MaxByteErrors" -> {...}, "Correctable" -> ..., "OK" -> True|> *)
```

`"MaxByteErrors"` はわざと入れた誤りの個数（ブロックごとの最大）、`"Correctable"` は訂正できる上限です。`"Frames" -> 10` のように個数を指定すると、等間隔に選んだコマだけを調べます。

### LifeQRRegionPlot

どのマスが自由に塗れるのかを色分けします。緑がライフゲームの盤面、赤が本文、紫が従属ビット、橙が誤り訂正に頼って上書きするところ、青が堀です。

```mathematica
LifeQRRegionPlot[obj]
LifeQRRegionPlot["https://www.wolfram.com", "Version" -> 10, "Priority" -> "Disk"]
```

---

## 3. ライフゲームの設定

### 初期配置（`"Initial"`）

| 指定 | 意味 |
|------|------|
| `"Random"` / `{"Random", 密度}` | 乱数（既定は密度 0.3） |
| `"QR"` | 普通の QR コードの模様から始める（最初のコマは普通の QR コード） |
| `"Empty"` | 空 |
| パターン名 | `LifeQRPattern[]` の名前。中央に置く |
| RLE 文字列 | `"bo$2bo$3o!"` のような形式。中央に置く |
| 0/1 行列・画像 | 中央に置く |
| `{"Text", 文字列}` | 文字を点描にして置く（`"Height" -> 9` などを付けられます） |
| `{"Image", 画像, "Size" -> 26}` | 画像を 2 値化して置く |
| `LifeQRPlace[...]` | 場所と向きを決めて置く |
| 上のもののリスト | 重ね合わせ |
| 関数 | `f[env]` が盤面と同じ大きさの 0/1 行列を返す |

```mathematica
LifeQR["https://www.wolfram.com", "Initial" -> "QR"]
LifeQR["https://www.wolfram.com", "Version" -> 8, "Initial" -> {"Text", "LIFE", "Height" -> 11}]
```

### LifeQRPlace

初期配置の中で、パターンを置く場所と向きを指定します。位置は左上のマス `{行, 列}`、`Center`、または中心位置を割合で表す `Scaled[{行, 列}]` です。

```mathematica
LifeQR["https://www.wolfram.com", "Version" -> 8, "Frames" -> 150,
  "Initial" -> {LifeQRPlace["Glider", {12, 12}], LifeQRPlace["LWSS", {30, 14}, "Rotate" -> 2],
    LifeQRPlace["Pulsar", Scaled[{0.5, 0.5}]]}]
```

`"Rotate" -> k` は反時計回りに 90 度を k 回、`"Flip" -> True` は左右反転（`"Vertical"` は上下反転）です。

### LifeQRPattern

名前付きパターンまたは RLE 文字列を 0/1 行列にします。引数なしで名前の一覧を返します。

```mathematica
LifeQRPattern[]
ArrayPlot[LifeQRPattern["GosperGliderGun"], Mesh -> True]
```

### 規則（`"Rule"`）

`"B3/S23"` の形、規則名、または `{誕生数のリスト, 生存数のリスト}` で指定します。規則名は `"Life"`、`"HighLife"`、`"DayAndNight"`、`"Seeds"`、`"Maze"`、`"Replicator"`、`"34Life"`、`"Diamoeba"`、`"2x2"`、`"Morley"`、`"Anneal"`、`"LifeWithoutDeath"`、`"Coral"`、`"Amoeba"`、`"Gnarl"`、`"LongLife"` です。

```mathematica
LifeQR["https://www.wolfram.com", "Rule" -> "HighLife"]
LifeQR["https://www.wolfram.com", "Rule" -> {{3, 6}, {2, 3}}]
```

### 世界の扱い（`"World"`、`"Isolate"`、`"Wrap"`）

| 指定 | 意味 |
|------|------|
| `"World" -> "Free"` | 全面でライフゲームを進め、盤面のところだけ見せます（既定）。QR コードの裏の別の面で動きます |
| `"World" -> "Confined"` | 盤面の外は常に死んでいるものとします |
| `"World" -> "Coupled"` | 塗れないマスも表示どおりの色で近傍に数えます。動かない黒は「死なない生きたセル」になります |
| `"Isolate" -> "Noise"` | 毎コマ変わる従属ビットに接するマスを常に白にして、盤面から切り離します |
| `"Isolate" -> "Border"` | 本文に接するマスも切り離します |
| `"Wrap" -> False` | 端を反対側につなぎません（既定は `True`） |

黒いマスとライフゲームをぶつけたいときは、`"Coupled"` と `"Isolate" -> "Noise"` を組み合わせます。

```mathematica
obj4 = LifeQR["https://www.wolfram.com", "Version" -> 12,
   "Initial" -> LifeQRPlace["GosperGliderGun", {14, 14}],
   "World" -> "Coupled", "Isolate" -> "Noise", "Reseed" -> None, "Wrap" -> False, "Frames" -> 400];
```

### 種のまき直し（`"Reseed"`）

ライフゲームが止まりかけたときに、動きを続けさせます。`"Border"`（既定。盤面に接する塗れないマスを一時的に参加させる）、`"All"`、`"Random"`（乱数の種をまく）、`None`（まき直さない）から選びます。パターンの動きをそのまま見せたいときは `None` にします。

```mathematica
LifeQR["https://www.wolfram.com", "World" -> "Confined", "Reseed" -> {"Random", "Density" -> 0.2}]
```

### 長さ

`"Frames" -> 120`（コマ数）、`"StepsPerFrame" -> 1`（1 コマあたりの世代数）、`"Warmup" -> 0`（最初のコマの前に進める世代数）。

---

## 4. QR コードの設定

| オプション | 既定値 | 意味 |
|-----------|--------|------|
| `"Version"` | `Automatic` | 型番 1 から 40。大きいほど盤面が広くなります |
| `"ErrorCorrection"` | `"L"` | 誤り訂正レベル `"L"`、`"M"`、`"Q"`、`"H"` |
| `"Mask"` | `Automatic` | マスク 0 から 7 |
| `"Priority"` | `"Center"` | 自由に塗れる場所をどこに集めるか。`"Disk"`、`"Top"`、`"Bottom"`、`"Left"`、`"Right"`、`"Standard"`、行列、画像、関数 |
| `"ErrorBudget"` | `0.5` | 誤り訂正能力のうち上書きに使う割合。0 にすると符号語は常に正しくなります |

大文字と数字だけの文字列は短く符号化されるので、本文が小さくなり、盤面が広がります。

```mathematica
LifeQRRegionPlot["HTTPS://WWW.WOLFRAM.COM"]
LifeQRRegionPlot["https://www.wolfram.com", "Priority" -> "Standard", "ErrorBudget" -> 0]
```

### LifeQRPlain

規格どおりの普通の QR コードを 0/1 行列で返します。

```mathematica
ArrayPlot[LifeQRPlain["https://www.wolfram.com"]]
```

---

## 5. 好きな絵やコマ列を描き込む

### LifeQREmbed

与えた 0/1 行列や画像をそのまま描き込みます。リストを渡せばコマ列になるので、自作のセルオートマトンなども入れられます。

```mathematica
frames = CellularAutomaton[{224, {2, {{2, 2, 2}, {2, 1, 2}, {2, 2, 2}}}, {1, 1}},
   RandomInteger[1, {41, 41}], 60];
obj3 = LifeQREmbed["https://www.wolfram.com", frames, "Version" -> 6];
LifeQRAnimate[obj3]
```

---

## 6. 注意

- 誤り訂正の余裕を使って描いているので、確実に読ませたい用途には使わないでください。
- 読み取りの確認は `LifeQRVerify`（`BarcodeRecognize`）で行えます。実機のカメラでは、動きが速すぎると読みにくいことがあります。
- 指定が正しくないときは、メッセージ（`LifeQR::badopt`、`LifeQR::badinit`、`LifeQR::toolong`、`LifeQR::nofree`）を出して `$Failed` を返します。
- QR コードは株式会社デンソーウェーブの登録商標です。
