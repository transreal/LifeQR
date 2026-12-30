# LifeQR

中でライフゲームが動く QR コード（「生きた QR コード」）を作り、GIF アニメーションとして書き出す Wolfram Language パッケージです。どのコマを読み取っても、同じ文字列（URL など）になります。

**リポジトリ:** https://github.com/transreal/LifeQR

![QR コードの黒いマスとぶつかるグライダー銃](LifeQR_info/docs/images/lifeqr_gun_collision.gif)

## アイデアの出典

**このパッケージのアイデアは、YouTube の動画 [「生きたQRコード」の作り方](https://www.youtube.com/watch?v=_vS6YF0wZZo)（[暗い夜も KURAI YOMO](https://www.youtube.com/@SakuraiYomogi)）によるものです。**

QR コードの中でライフゲームを走らせ、しかもどのコマも同じ内容として読み取れるようにする、という発想はこの動画から得ました。動画で紹介されているページは [lifeqr.pages.dev](https://lifeqr.pages.dev/) です。本パッケージは、そのアイデアを Wolfram Language で独自に実装したものであり、動画の作者によるものではありません（非公式）。もとになっている技法は、Russ Cox 氏の [QArt Codes](https://research.swtch.com/qart) です。

---

## 設計思想と実装の概要

### なぜ読み取れるのか

QR コードのデータ領域は、本文（URL など）の後ろに終端記号を置けば、残りに何が入っていても読み取り結果は変わりません。一方、誤り訂正の符号語はデータから決まるので、データを好きに変えると誤り訂正の側も変わります。QR コードの符号語は GF(2) 上の線形符号なので、ブロックごとに掃き出し法を行うと、自由なデータビットの個数ぶんだけ、好きなモジュールを選んで白黒を指定できます。残りのモジュール（従属ビット）は、指定に合わせて自動的に決まります。

`LifeQR` は、この「自由に塗れるモジュール」をライフゲームの盤面として使います。各世代の盤面を目標にして QR コードを解き直し、コマ列にします。

### 設計方針

**QR コードの符号化を自前で持つ:** ビット単位で制御する必要があるので、組み込みの `BarcodeImage` は使わず、型番 1 から 40、誤り訂正 L/M/Q/H、数字・英数字・バイトの各モード、8 種類のマスクを規格どおりに実装しています。読み取りの確認には組み込みの `BarcodeRecognize` を使います。

**塗れる場所を選べる:** どのモジュールを自由にするかは `"Priority"` で決めます。既定では中央に集めます。型番を大きくすると盤面が広がります。`LifeQRRegionPlot` で、本文・従属ビット・自由な場所を色分けして確かめられます。

**誤り訂正の余裕も使う:** `"ErrorBudget"` は、誤り訂正能力のうち「わざと間違える」ために使う割合です。既定の 0.5 では、訂正できる個数の半分までを上書きに回して盤面を広げます。0 にすると符号語は常に正しくなります。

**ライフゲームと QR コードの関わり方を選べる:** `"World"` で 3 通りから選びます。

| 値 | 動き |
|----|------|
| `"Free"`（既定） | ライフゲームは全面で進み、盤面のところだけが見える。QR コードの裏の別の面で動いている |
| `"Confined"` | 盤面の外は常に死んでいるものとする |
| `"Coupled"` | 位置検出パターンや本文など塗れないモジュールも、表示どおりの色で近傍に数える。動かない黒は「死なない生きたセル」として働く |

`"Coupled"` では、グライダーが黒いマスに当たれば破片になり、破片がグライダー銃に届けば銃も壊れます。ただし従属ビットは毎コマ解き直すので、ライフゲームから見ると乱数のように変わります。`"Isolate" -> "Noise"` は、従属ビットに接するマスを常に白にして盤面から切り離します。こうすると、盤面にぶつかってくるのは動かない黒だけになり、表示されているコマにライフゲームの規則を当てはめたものが、そのまま次のコマの盤面になります。

**止まったら種をまき直す:** ライフゲームは放っておくと静止したり短い周期に落ち着いたりします。`"Reseed"` は、止まりかけたときに塗れないモジュールを一時的に参加させるなどして、動きを続けさせます。`None` で止められます。

**外部依存なし:** 組み込みの Wolfram Language 関数だけを使います。外部ツールも API キーも不要です。

---

## 詳細説明

### 動作環境

| 項目 | 要件 |
|------|------|
| Mathematica | 15.0 で動作確認（それより前の版では確かめていません） |
| OS | Windows 11 |
| 外部ツール | Git（リポジトリ取得用） |

外部 API キーは不要です。

> macOS/Linux ではパス区切りやシェルコマンドを適宜読み替えてください。

---

### インストール

#### 1. リポジトリの取得

```powershell
cd $env:USERPROFILE\Documents
git clone https://github.com/transreal/LifeQR.git
```

#### 2. パッケージファイルの配置

`LifeQR.wl` を `$packageDirectory` 直下にコピーします。

```powershell
copy "$env:USERPROFILE\Documents\LifeQR\LifeQR.wl" "<$packageDirectoryのパス>\"
```

`$packageDirectory` は、パッケージを置くフォルダーを表す変数です。未定義の場合は、`init.m` などで自分のフォルダーを設定してください。

#### 3. `$Path` の設定と読み込み

```mathematica
AppendTo[$Path, $packageDirectory];

Block[{$CharacterEncoding = "UTF-8"},
  Needs["LifeQR`", "LifeQR.wl"]];
```

ソースは UTF-8 で書かれているので、必ず `$CharacterEncoding = "UTF-8"` を付けて読み込んでください。[claudecode](https://github.com/transreal/claudecode) を使用している場合は `$Path` が自動設定されるため、`AppendTo` は不要です。

詳しくは [setup.md](LifeQR_info/docs/setup.md) を参照してください。

---

### クイックスタート

```mathematica
(* 1 行で GIF アニメーションを作る。ファイル名だけなら、ノートブックのあるフォルダーに置く *)
LifeQRExport["lifeqr.gif", "https://www.wolfram.com"]

(* コマ列を作って、ノートブック上で確かめる *)
obj = LifeQR["https://www.wolfram.com", "Frames" -> 100, "RandomSeed" -> 1]
LifeQRAnimate[obj]

(* 全コマが読み取れるかを調べる *)
LifeQRVerify[obj]["OK"]
(* => True *)

(* 本文・従属ビット・自由に塗れる場所の色分け *)
LifeQRRegionPlot[obj]

(* グライダー銃を置く *)
LifeQRExport["lifeqr_glider_gun.gif", "https://www.wolfram.com", "Version" -> 10,
  "Initial" -> LifeQRPlace["GosperGliderGun", {14, 8}], "Reseed" -> None, "Wrap" -> False,
  "Frames" -> 200, "FrameDuration" -> 0.1]
```

---

### 主な機能

| 関数 | 説明 |
|------|------|
| `LifeQRExport[file, text, opts]` | 生きた QR コードを作って GIF アニメーションとして書き出します |
| `LifeQR[text, opts]` | コマ列を作り、`LifeQRObject` を返します |
| `LifeQRAnimate[obj]` | ノートブック上でアニメーション表示します |
| `LifeQRImages[obj, opts]` | 各コマを画像にします（マスの大きさ・色を指定） |
| `LifeQRVerify[obj]` | 全コマを `BarcodeRecognize` で読み取り、もとの文字列に戻るかを調べます |
| `LifeQRRegionPlot[obj]` | 本文・従属ビット・自由に塗れる場所を色分けします |
| `LifeQREmbed[text, target]` | 好きな絵やコマ列（自作のセルオートマトンなど）を描き込みます |
| `LifeQRPattern[name]` | 名前付きパターン（グライダー、グライダー銃など 24 種）や RLE 文字列を行列にします |
| `LifeQRPlace[pattern, pos, opts]` | 初期配置の中で、パターンを置く場所と向きを指定します |
| `LifeQRPlain[text]` | 規格どおりの普通の QR コードを 0/1 行列で返します |

#### 自由に設定できるもの

| 項目 | オプション | 例 |
|------|-----------|----|
| 初期配置 | `"Initial"` | 乱数、普通の QR コードの模様、パターン名、RLE 文字列、0/1 行列、画像、文字、これらの重ね合わせ、関数 |
| 規則 | `"Rule"` | `"B3/S23"`、`"HighLife"`、`"DayAndNight"`、`{{3, 6}, {2, 3}}` |
| 世界の扱い | `"World"`, `"Isolate"`, `"Wrap"` | 別の面で動かす／黒いマスとぶつける |
| 種のまき直し | `"Reseed"` | `"Border"`、`"Random"`、`None` |
| QR コード | `"Version"`, `"ErrorCorrection"`, `"Mask"`, `"Priority"`, `"ErrorBudget"` | 盤面の広さと場所 |
| 長さ | `"Frames"`, `"StepsPerFrame"`, `"Warmup"`, `"RandomSeed"` | |
| 見た目 | `"ModuleSize"`, `"QuietZone"`, `"DarkColor"`, `"LightColor"`, `"LifeColor"`, `"TrailColor"` | 生きたセルに色を付ける |
| 再生 | `"FrameDuration"`, `"FirstFrameDuration"`, `"Loop"` | |

---

### ドキュメント一覧

| ファイル | 内容 |
|----------|------|
| [setup.md](LifeQR_info/docs/setup.md) | インストール手順・動作確認 |
| [user_manual.md](LifeQR_info/docs/user_manual.md) | 関数とオプションの使い方 |
| [api.md](LifeQR_info/docs/api.md) | 全公開シンボルの API リファレンス |
| [examples/example.md](LifeQR_info/docs/examples/example.md) | コード例 |
| [LifeQR_examples.nb](LifeQR_info/examples/LifeQR_examples.nb) | 例をまとめたノートブック |

---

## 使用例・デモ

### 黒いマスとぶつかるグライダー銃

冒頭のアニメーションです。`"World" -> "Coupled"` と `"Isolate" -> "Noise"` を組み合わせています。グライダーは右の位置合わせパターンと本文に当たって破片になり、破片が育って 275 コマ目あたりで銃に届き、銃が壊れます。

```mathematica
obj4 = LifeQR["https://www.wolfram.com", "Version" -> 12,
   "Initial" -> LifeQRPlace["GosperGliderGun", {14, 14}],
   "World" -> "Coupled", "Isolate" -> "Noise", "Reseed" -> None, "Wrap" -> False, "Frames" -> 400];
LifeQRExport["lifeqr_gun_collision.gif", obj4, "ModuleSize" -> 6, "FrameDuration" -> 0.08, "FirstFrameDuration" -> 1]
```

### 別の面で動くグライダー銃

既定の `"World" -> "Free"` では、ライフゲームは QR コードの裏で進むので、黒いマスに重なっても何も起きません。銃は壊れずにグライダーを打ち続けます。

![別の面で動くグライダー銃](LifeQR_info/docs/images/lifeqr_glider_gun.gif)

```mathematica
LifeQRExport["lifeqr_glider_gun.gif", "https://www.wolfram.com", "Version" -> 10,
  "Initial" -> LifeQRPlace["GosperGliderGun", {14, 8}], "Reseed" -> None, "Wrap" -> False,
  "Frames" -> 200, "FrameDuration" -> 0.1]
```

### 乱数の初期配置

既定の設定（乱数の初期配置、止まりかけたら種をまき直す）で作った 160 コマの例です。乱数から始めるので、作るたびに違う動きになります。

![乱数の初期配置から始めた生きた QR コード](LifeQR_info/docs/images/lifeqr_random.gif)

```mathematica
LifeQRExport["lifeqr_random.gif", "https://www.wolfram.com", "Frames" -> 160]
```

### 普通の QR コードの模様から始める

最初のコマは規格どおりの普通の QR コードで、そこからライフゲームが始まります。

![普通の QR コードの模様から始めたもの](LifeQR_info/docs/images/lifeqr_from_qr.gif)

```mathematica
LifeQRExport["lifeqr_from_qr.gif", "https://www.wolfram.com", "Initial" -> "QR", "FirstFrameDuration" -> 2]
```

### 動画

- [「生きたQRコード」の作り方](https://www.youtube.com/watch?v=_vS6YF0wZZo)（暗い夜も KURAI YOMO、YouTube）: このパッケージのアイデアのもとになった動画です。

### 注意

- 誤り訂正の余裕を使って描いているので、確実に読ませたい用途には使わないでください。
- 読み取りの確認は `LifeQRVerify`（`BarcodeRecognize`）で行っています。実機のカメラでは、動きが速すぎると読みにくいことがあります。

## 参考文献

- [「生きたQRコード」の作り方](https://www.youtube.com/watch?v=_vS6YF0wZZo): 暗い夜も KURAI YOMO による YouTube の動画。このパッケージのアイデアの出典です。
- [lifeqr.pages.dev](https://lifeqr.pages.dev/): 上の動画で紹介されているページ。
- [QArt Codes](https://research.swtch.com/qart): Russ Cox 氏による、QR コードの自由なデータビットで絵を描く技法の解説。

---

## 謝辞

このパッケージのアイデアは、YouTube の動画 [「生きたQRコード」の作り方](https://www.youtube.com/watch?v=_vS6YF0wZZo)（[暗い夜も KURAI YOMO](https://www.youtube.com/@SakuraiYomogi)）によるものです。QR コードの中でライフゲームを走らせ、どのコマも同じ内容として読み取れるようにするという発想は、この動画から得ました。動画で紹介されているページは [lifeqr.pages.dev](https://lifeqr.pages.dev/) です。

自由なデータビットを使って QR コードの模様を描くという技法は、Russ Cox 氏の [QArt Codes](https://research.swtch.com/qart) によります。

---

## 免責事項

本ソフトウェアは "as is"（現状有姿）で提供されており、明示・黙示を問わずいかなる保証もありません。
本ソフトウェアの使用または使用不能から生じるいかなる損害についても責任を負いません。
今後の動作保証のための更新が行われるとは限りません。
本ソフトウェアとドキュメントはほぼすべてが生成AIによって生成されたものです。
Windows 11上での実行を想定しており、MacOS, LinuxのMathematicaでの動作検証は一切していません(生成AIの処理で対応可能と想定されます)。

- 本パッケージは、YouTube の動画「「生きたQRコード」の作り方」(暗い夜も KURAI YOMO) のアイデアを Wolfram Language で独自に実装した非公式のものであり、動画の作者によるものではありません。
- QR コードは株式会社デンソーウェーブの登録商標です。

---

## ライセンス

```
MIT License

Copyright (c) 2026 Katsunobu Imai

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```
