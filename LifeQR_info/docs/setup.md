# LifeQR パッケージ セットアップガイド

中でライフゲームが動く QR コード（「生きた QR コード」）を GIF アニメーションとして作る Wolfram Language パッケージです。

アイデアの出典: YouTube の動画 [「生きたQRコード」の作り方](https://www.youtube.com/watch?v=_vS6YF0wZZo)（暗い夜も KURAI YOMO）。本パッケージはそのアイデアを独自に実装した非公式のものです。

> macOS/Linux ではパス区切りやシェルコマンドを適宜読み替えてください。

---

## 動作要件

| 項目 | 要件 |
|------|------|
| Mathematica | 15.0 で動作確認（それより前の版では確かめていません） |
| OS | Windows 11 |
| 外部ツール | Git（リポジトリ取得用） |

※ 外部 API キーは不要です。ほかのパッケージにも依存しません。

---

## インストール手順

### 1. リポジトリの取得

PowerShell で以下を実行します。

```powershell
cd $env:USERPROFILE\Documents
git clone https://github.com/transreal/LifeQR.git
```

### 2. パッケージファイルの配置

`LifeQR.wl` を `$packageDirectory` 直下にコピーしてください。

```powershell
copy "$env:USERPROFILE\Documents\LifeQR\LifeQR.wl" "<$packageDirectoryのパス>\"
```

`$packageDirectory` は、パッケージを置くフォルダーを表す変数です。Mathematica 上で以下を実行すると場所を確認できます。未定義の場合は、`init.m` などで自分のフォルダーを設定してください。

```mathematica
$packageDirectory
```

### 3. `$Path` の設定

`init.m` または作業ノートブックの冒頭で、`$packageDirectory` を `$Path` に追加します。

```mathematica
AppendTo[$Path, $packageDirectory]
```

> **注意**: `AppendTo[$Path, "C:\\path\\to\\LifeQR"]` のようにパッケージ固有のサブディレクトリを指定するのは**誤り**です。必ず `$packageDirectory` 自体を追加してください。

---

## パッケージの読み込み

```mathematica
AppendTo[$Path, $packageDirectory];

Block[{$CharacterEncoding = "UTF-8"},
  Needs["LifeQR`", "LifeQR.wl"]];
```

ファイル名のみの指定（`"LifeQR.wl"`）は `$packageDirectory` が `$Path` に含まれているため動作します。ソースは UTF-8 で書かれているので、`$CharacterEncoding = "UTF-8"` を必ず付けてください。

[claudecode](https://github.com/transreal/claudecode) を使用している場合は `$Path` が自動設定されるため、`AppendTo` は不要です。

読み込むと、次のような案内が表示されます。

```
LifeQR パッケージがロードされました。
```

---

## 動作確認

読み込み後、以下を実行して正常動作を確認してください。

```mathematica
(* パターン名の一覧 *)
Length[LifeQRPattern[]]
(* → 24 *)

(* 普通の QR コード (型番 1 は 21 x 21) *)
Dimensions[LifeQRPlain["HELLO"]]
(* → {21, 21} *)

(* コマ列を作る *)
obj = LifeQR["https://www.wolfram.com", "Frames" -> 20, "RandomSeed" -> 1];
Length[obj["Frames"]]
(* → 20 *)

(* 全コマが読み取れるか *)
LifeQRVerify[obj]["OK"]
(* → True *)

(* GIF アニメーションとして書き出す *)
LifeQRExport["lifeqr.gif", obj]
(* → 書き出したファイルのパス *)
```

`LifeQRExport` にファイル名だけを渡すと、ノートブックのあるフォルダーに書き出します。ノートブックが未保存の場合は `$packageDirectory` に置きます。

すべて期待どおりの値を返せば、セットアップは完了です。

---

## 公開シンボル一覧

| 関数 | 説明 |
|------|------|
| `LifeQRExport[file, text, opts]` | 生きた QR コードを GIF アニメーションとして書き出す |
| `LifeQR[text, opts]` | コマ列を作る（`LifeQRObject`） |
| `LifeQRAnimate[obj]` | ノートブック上で再生する |
| `LifeQRImages[obj, opts]` | 各コマを画像にする |
| `LifeQRVerify[obj]` | 全コマが読み取れるか調べる |
| `LifeQRRegionPlot[obj]` | 本文・従属ビット・自由な場所の色分け |
| `LifeQREmbed[text, target]` | 好きな絵やコマ列を描き込む |
| `LifeQRPattern[name]` | 名前付きパターンを行列にする |
| `LifeQRPlace[pattern, pos, opts]` | 初期配置の中での場所と向きの指定 |
| `LifeQRPlain[text]` | 普通の QR コードの行列 |
| `LifeQRObject` | 結果を表すオブジェクト |

---

## トラブルシューティング

- **`Get::noopen` エラー**: `$packageDirectory` が `$Path` に含まれているか確認してください。
- **文字化け**: `Block[{$CharacterEncoding = "UTF-8"}, ...]` で読み込んでいるか確認してください。
- **`LifeQR::toolong`**: 文字列が長すぎます。`"Version"` を大きくするか、`"ErrorCorrection"` を `"L"` にしてください。
- **`LifeQR::nofree`**: 自由に塗れるモジュールがありません。`"Version"` を大きくしてください。
- **`LifeQRVerify` の `"OK"` が `False`**: `"ErrorBudget"` を小さくする（0 にすると符号語は常に正しくなります）か、`"ModuleSize"` を大きくして試してください。
