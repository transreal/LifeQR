# LifeQR 使用例集

中でライフゲームが動く QR コードを作る例です。アイデアの出典は、YouTube の動画 [「生きたQRコード」の作り方](https://www.youtube.com/watch?v=_vS6YF0wZZo)（暗い夜も KURAI YOMO）です。

同じ内容をまとめたノートブックが [LifeQR_examples.nb](../../examples/LifeQR_examples.nb) にあります。

## 準備

```mathematica
Block[{$CharacterEncoding = "UTF-8"},
  Needs["LifeQR`", "LifeQR.wl"]];
```

## 例 1: まず 1 本作る

```mathematica
LifeQRExport["lifeqr.gif", "https://www.wolfram.com"]
```

出力: 書き出した GIF のパス。ファイル名だけなら、ノートブックのあるフォルダーに置きます。

## 例 2: 作って確かめる

```mathematica
obj = LifeQR["https://www.wolfram.com", "Frames" -> 100, "RandomSeed" -> 1];
LifeQRAnimate[obj]
LifeQRVerify[obj]["OK"]
```

出力: アニメーションと `True`（全コマが読み取れた）。

## 例 3: 普通の QR コードから始める

```mathematica
LifeQRExport["lifeqr_from_qr.gif", "https://www.wolfram.com",
  "Initial" -> "QR", "FirstFrameDuration" -> 2]
```

出力: 最初のコマが普通の QR コードで、そこからライフゲームが始まる GIF。

![普通の QR コードの模様から始めたもの](../images/lifeqr_from_qr.gif)

## 例 4: グライダー銃（別の面で動かす）

```mathematica
LifeQRExport["lifeqr_glider_gun.gif", "https://www.wolfram.com", "Version" -> 10,
  "Initial" -> LifeQRPlace["GosperGliderGun", {14, 8}], "Reseed" -> None, "Wrap" -> False,
  "Frames" -> 200, "FrameDuration" -> 0.1]
```

出力: グライダー銃がグライダーを打ち続ける GIF。銃は横 36 マスあるので、型番を大きくして盤面を広げます。

![別の面で動くグライダー銃](../images/lifeqr_glider_gun.gif)

## 例 5: 黒いマスとぶつかるグライダー銃

```mathematica
obj4 = LifeQR["https://www.wolfram.com", "Version" -> 12,
   "Initial" -> LifeQRPlace["GosperGliderGun", {14, 14}],
   "World" -> "Coupled", "Isolate" -> "Noise", "Reseed" -> None, "Wrap" -> False, "Frames" -> 400];
LifeQRExport["lifeqr_gun_collision.gif", obj4, "ModuleSize" -> 6,
  "FrameDuration" -> 0.08, "FirstFrameDuration" -> 1]
```

出力: グライダーが位置合わせパターンと本文に当たって破片になり、やがて銃も壊れる GIF。

![QR コードの黒いマスとぶつかるグライダー銃](../images/lifeqr_gun_collision.gif)

表示されているコマにライフゲームの規則を当てはめると、次のコマの盤面と一致します。

```mathematica
lifeStep[m_] := ArrayPad[CellularAutomaton[{224, {2, {{2, 2, 2}, {2, 1, 2}, {2, 2, 2}}}, {1, 1}},
    ArrayPad[m, 1], {{{1}}}], -1];
board = obj4["Field"] (1 - obj4["Moat"]);
And @@ Table[lifeStep[obj4["Frames"][[t]]] board === obj4["Frames"][[t + 1]] board,
  {t, Length[obj4["Frames"]] - 1}]
```

出力: `True`

## 例 6: パターンを並べる

```mathematica
obj2 = LifeQR["https://www.wolfram.com", "Version" -> 8, "Frames" -> 150,
   "Initial" -> {LifeQRPlace["Glider", {12, 12}], LifeQRPlace["LWSS", {30, 14}, "Rotate" -> 2],
     LifeQRPlace["Pulsar", Scaled[{0.5, 0.5}]], LifeQRPlace["RPentomino", Scaled[{0.3, 0.65}]]}];
LifeQRAnimate[obj2]
```

出力: グライダー・宇宙船・パルサー・R ペントミノを置いたアニメーション。

## 例 7: 規則を変える

```mathematica
LifeQRAnimate[LifeQR["https://www.wolfram.com", "Rule" -> "HighLife", "Frames" -> 80]]
LifeQRAnimate[LifeQR["https://www.wolfram.com", "Rule" -> "B3678/S34678",
  "Initial" -> {"Random", 0.5}, "Frames" -> 80]]
```

出力: HighLife と Day & Night のアニメーション。

## 例 8: 塗れる場所を確かめる

```mathematica
LifeQRRegionPlot["https://www.wolfram.com", "Version" -> 12,
  "World" -> "Coupled", "Isolate" -> "Noise", "Wrap" -> False]
```

出力: 本文（赤）、従属ビット（紫）、盤面（緑）、堀（青）を色分けした図。

## 例 9: 色を付ける

```mathematica
LifeQRExport["lifeqr_color.gif", obj, "LifeColor" -> RGBColor[0, 0.3, 0.45],
  "TrailColor" -> RGBColor[0.85, 0.93, 1], "ModuleSize" -> 10, "FrameDuration" -> 0.15]
```

出力: 生きたセルを青緑に、直前まで生きていたセルを薄い青にした GIF。

## 例 10: 自作のコマ列を描き込む

```mathematica
frames = CellularAutomaton[{224, {2, {{2, 2, 2}, {2, 1, 2}, {2, 2, 2}}}, {1, 1}},
   RandomInteger[1, {41, 41}], 60];
obj3 = LifeQREmbed["https://www.wolfram.com", frames, "Version" -> 6];
LifeQRVerify[obj3]["OK"]
```

出力: `True`
