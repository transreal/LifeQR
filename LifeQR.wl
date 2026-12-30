(* ::Package:: *)

(* LifeQR.wl
   中でライフゲームが動く QR コード (「生きた QR コード」) を GIF アニメーションとして作る。

   アイデアの出典:
   このパッケージのアイデアは、YouTube の動画
     「生きたQRコード」の作り方 (暗い夜も KURAI YOMO)
     https://www.youtube.com/watch?v=_vS6YF0wZZo
   による。動画で紹介されているページは https://lifeqr.pages.dev/ 。
   本パッケージは、そのアイデアを Wolfram Language で独自に実装したものであり、動画の作者によるものではない (非公式)。

   考え方 (QArt Codes, Russ Cox, https://research.swtch.com/qart):
   - QR コードのデータ領域は、本文 (URL など) の後ろに終端記号を置けば、残りに何が入っていても読み取り結果は変わらない。
   - 符号語 (データ + 誤り訂正) は GF(2) 上の線形符号なので、自由なデータビットの個数ぶんだけ、
     好きなモジュール (QR コードの 1 マス) の色を連立方程式で指定できる。
   - 指定できない残り (誤り訂正の個数ぶん) は、優先度の低い場所 (既定では外周) に追いやる。
   - 誤り訂正能力の一部を使えば、本文や従属ビットの一部もライフゲームで上書きできる。
   - ライフゲームが止まりかけたら、指定できないモジュールを一時的にライフゲームに参加させて活動を起こす。
*)

BeginPackage["LifeQR`"];

LifeQR::usage = "LifeQR[text, opts] は、中でライフゲームが動く QR コードのコマ列を作り、LifeQRObject を返す。どのコマも text として読み取れる。
QR コード側のオプション:
  \"Version\" -> Automatic | 1..40 (型番。Automatic は 6 以上で本文が容量の 2 割以下になる最小の型番)
  \"ErrorCorrection\" -> \"L\" | \"M\" | \"Q\" | \"H\"
  \"Mask\" -> Automatic | 0..7,  \"Mode\" -> Automatic | \"Numeric\" | \"Alphanumeric\" | \"Byte\"
  \"Priority\" -> \"Center\" | \"Disk\" | \"Top\" | \"Bottom\" | \"Left\" | \"Right\" | \"Standard\" | 行列 | 画像 | 関数 f[{r,c}, n] (自由に塗れる場所の優先度)
  \"ErrorBudget\" -> 0.5 (誤り訂正能力のうち、わざと上書きに使う割合。0 なら符号語は常に正しい)
ライフゲーム側のオプション:
  \"Initial\" -> \"Random\" | {\"Random\", 密度} | \"QR\" | \"Empty\" | パターン名 | RLE 文字列 | 0/1 行列 | 画像 | {\"Text\", 文字列} | LifeQRPlace[...] | これらのリスト (重ね合わせ) | 関数
  \"Rule\" -> \"B3/S23\" | 規則名 (\"HighLife\" など) | {誕生数のリスト, 生存数のリスト}
  \"World\" -> \"Free\" (全面で進めて見える所だけ表示) | \"Confined\" (塗れる領域の外は常に死) | \"Coupled\" (塗れないモジュールも表示どおりの色で近傍に数える)
  \"Isolate\" -> None | \"Noise\" (毎コマ変わる従属ビットに接するマスを常に白にして、盤面から切り離す) | \"Border\" (本文に接するマスも切り離す)。\"Coupled\" と組み合わせると、動かない黒だけがライフゲームとぶつかる
  \"Wrap\" -> True (端を反対側につなぐ)
  \"Reseed\" -> \"Border\" | \"All\" | \"Random\" | None | {方法, \"Threshold\" -> 0.03, \"Patience\" -> 3, \"Cooldown\" -> 6, \"Duration\" -> 1, \"Density\" -> 0.15, \"MinGeneration\" -> 8, \"MaxPeriod\" -> 6}
  \"Frames\" -> 120,  \"StepsPerFrame\" -> 1,  \"Warmup\" -> 0,  \"RandomSeed\" -> Automatic
アイデアの出典: YouTube の動画「生きたQRコード」の作り方 (暗い夜も KURAI YOMO) https://www.youtube.com/watch?v=_vS6YF0wZZo";
LifeQRExport::usage = "LifeQRExport[file, text, opts] は生きた QR コードを作って GIF アニメーションとして書き出し、書き出したパスを返す。LifeQRExport[file, obj, opts] は作成済みの LifeQRObject を書き出す。
file がファイル名だけのときは、ノートブックのあるフォルダー (未保存なら $packageDirectory) に置く。
LifeQR と LifeQRImages のオプションに加えて \"FrameDuration\" -> 0.25 (秒), \"FirstFrameDuration\" -> Automatic, \"Loop\" -> True を取る。";
LifeQRImages::usage = "LifeQRImages[obj, opts] は LifeQRObject の各コマを画像にしたリストを返す。
オプション: \"ModuleSize\" -> 8 (1 マスの画素数), \"QuietZone\" -> 4 (余白のマス数), \"DarkColor\" -> Black, \"LightColor\" -> White, \"LifeColor\" -> Automatic (ライフゲームの生きたセルの色), \"TrailColor\" -> None (直前まで生きていたセルの色。明るい色にする)";
LifeQRAnimate::usage = "LifeQRAnimate[obj, opts] は LifeQRObject をノートブック上でアニメーション表示する。LifeQRImages のオプションと \"FrameDuration\" を取る。";
LifeQREmbed::usage = "LifeQREmbed[text, target, opts] は 0/1 行列または画像 target を描き込んだ QR コードを作る。target をリストにするとコマ列になる (自作のセルオートマトンや動画を入れる用)。QR コード側のオプションは LifeQR と同じ。";
LifeQRVerify::usage = "LifeQRVerify[obj, opts] は各コマを BarcodeRecognize で読み取り、もとの文字列に戻るかを調べる。符号語の検査と、わざと入れた誤りの個数も報告する。
オプション: \"Frames\" -> All | 個数 | 番号のリスト, \"ModuleSize\" -> 6, \"QuietZone\" -> 4";
LifeQRRegionPlot::usage = "LifeQRRegionPlot[obj] または LifeQRRegionPlot[text, opts] は、QR コードのどのモジュールが本文・従属ビット・自由に塗れる場所なのかを色分けして示す。";
LifeQRPattern::usage = "LifeQRPattern[name] は名前付きパターン (\"Glider\", \"GosperGliderGun\" など) または RLE 文字列を 0/1 行列にして返す。LifeQRPattern[] は名前の一覧を返す。";
LifeQRPlace::usage = "LifeQRPlace[pattern, pos, opts] は \"Initial\" の中で、パターンを置く場所と向きを指定する。pos は左上のマス {行, 列}、Center、または中心位置を割合で表す Scaled[{行, 列}]。オプション: \"Rotate\" -> k (反時計回りに 90 度を k 回), \"Flip\" -> False | True | \"Vertical\"";
LifeQRPlain::usage = "LifeQRPlain[text, opts] は規格どおりの普通の QR コードを 0/1 行列で返す (1 が暗いモジュール)。オプション: \"Version\", \"ErrorCorrection\" -> \"M\", \"Mask\", \"Mode\"";
LifeQRObject::usage = "LifeQRObject[...] は LifeQR / LifeQREmbed の結果を表す。obj[\"Frames\"] でコマの 0/1 行列のリスト、obj[\"Properties\"] で項目の一覧が得られる。";

LifeQR::toolong = "文字列が長すぎて、型番 `1`・誤り訂正 `2` の QR コードに収まりません。";
LifeQR::badopt = "オプション `1` の値 `2` は使えません。";
LifeQR::badinit = "初期配置の指定 `1` を解釈できません。";
LifeQR::nofree = "自由に塗れるモジュールがありません。\"Version\" を大きくしてください。";

Begin["`Private`"];

$dir = DirectoryName[$InputFileName];
$tag = "LifeQRAbort";
SetAttributes[iFail, HoldFirst];
iFail[msg_, args___] := (Message[msg, args]; Throw[$Failed, $tag]);

(* ============================================================ GF(256) とリード・ソロモン符号 *)

$gfExp = Module[{x = 1}, Table[With[{v = x}, x = BitShiftLeft[x, 1]; If[x > 255, x = BitXor[x, 285]]; v], {255}]];
$gfLog = Module[{t = ConstantArray[0, 255]}, Do[t[[$gfExp[[i + 1]]]] = i, {i, 0, 254}]; t];
gfMul[a_Integer, b_Integer] := If[a == 0 || b == 0, 0, $gfExp[[Mod[$gfLog[[a]] + $gfLog[[b]], 255] + 1]]];
gfScale[v_List, c_Integer] := If[c == 0, ConstantArray[0, Length[v]],
   With[{lc = $gfLog[[c]]}, If[# == 0, 0, $gfExp[[Mod[$gfLog[[#]] + lc, 255] + 1]]] & /@ v]];

(* 生成多項式の係数 (最高次の 1 を除き、高い次数から) *)
rsDivisor[deg_Integer] := rsDivisor[deg] = Module[{res = Append[ConstantArray[0, deg - 1], 1], root = 1},
    Do[
     Do[res[[j]] = gfMul[res[[j]], root]; If[j < deg, res[[j]] = BitXor[res[[j]], res[[j + 1]]]], {j, deg}];
     root = gfMul[root, 2], {deg}];
    res];

(* データ語から誤り訂正語を求める *)
rsRemainder[data_List, deg_Integer] := Module[{div = rsDivisor[deg], res = ConstantArray[0, deg]},
   Do[res = BitXor[Append[Rest[res], 0], gfScale[div, BitXor[b, First[res]]]], {b, data}];
   res];

(* x^(deg+j) を生成多項式で割った余り (j = 0..k-1) *)
rsPowers[k_Integer, deg_Integer] := rsPowers[k, deg] = With[{div = rsDivisor[deg]},
    NestList[BitXor[Append[Rest[#], 0], gfScale[div, First[#]]] &, div, k - 1]];

(* データ 8k ビット → 符号語 8(k+deg) ビットの生成行列 (GF(2)。ビットは上位から) *)
blockGenerator[k_Integer, deg_Integer] := blockGenerator[k, deg] = With[{pw = rsPowers[k, deg]},
    Developer`ToPackedArray[Join[IdentityMatrix[8 k],
      Flatten[Table[Flatten[IntegerDigits[gfScale[pw[[k - i]], 2^(7 - p)], 2, 8]], {i, 0, k - 1}, {p, 0, 7}], 1], 2]]];

(* ============================================================ QR コードの規格の表 *)

$eccPerBlock = <|
   "L" -> {7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30},
   "M" -> {10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28},
   "Q" -> {13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30},
   "H" -> {17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28, 30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30}|>;
$numBlocks = <|
   "L" -> {1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25},
   "M" -> {1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49},
   "Q" -> {1, 1, 2, 2, 4, 4, 6, 6, 8, 8, 8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68},
   "H" -> {1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25, 25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81}|>;

(* 位置合わせパターンの中心 (0 始まり) *)
alignPositions[1] = {};
alignPositions[ver_Integer] := Module[{n = 17 + 4 ver, na = Quotient[ver, 7] + 2, step},
   step = If[ver == 32, 26, 2 Quotient[4 ver + 2 na + 1, 2 na - 2]];
   Prepend[Reverse[Table[n - 7 - i step, {i, 0, na - 2}]], 6]];

(* 型番ごとの配置。座標は 1 始まりの {行, 列}。Order はデータを置く順の通し番号 (行優先) *)
qrLayout[ver_Integer] := qrLayout[ver] = Module[{n = 17 + 4 ver, fn, val, set, al, fmtCells, verCells, order},
    fn = ConstantArray[0, {n, n}]; val = fn;
    set = Function[{r, c, v}, If[1 <= r <= n && 1 <= c <= n, fn[[r, c]] = 1; val[[r, c]] = v]];
    (* タイミングパターン *)
    Do[set[7, i, Mod[i, 2]]; set[i, 7, Mod[i, 2]], {i, n}];
    (* 位置検出パターンと分離帯 *)
    Do[set[cen[[1]] + dr, cen[[2]] + dc, Boole[! MemberQ[{2, 4}, Max[Abs[dr], Abs[dc]]]]],
     {cen, {{4, 4}, {4, n - 3}, {n - 3, 4}}}, {dr, -4, 4}, {dc, -4, 4}];
    (* 位置合わせパターン *)
    al = alignPositions[ver] + 1;
    Do[If[! ((a == First[al] && b == First[al]) || (a == First[al] && b == Last[al]) || (a == Last[al] && b == First[al])),
      Do[set[a + dr, b + dc, Boole[Max[Abs[dr], Abs[dc]] != 1]], {dr, -2, 2}, {dc, -2, 2}]], {a, al}, {b, al}];
    (* 形式情報 (15 ビット、2 か所) と型番情報 (18 ビット、2 か所) の置き場所 *)
    fmtCells = Join[
      Table[{{i + 1, 9}, i}, {i, 0, 5}], {{{8, 9}, 6}, {{9, 9}, 7}, {{9, 8}, 8}},
      Table[{{9, 15 - i}, i}, {i, 9, 14}],
      Table[{{9, n - i}, i}, {i, 0, 7}],
      Table[{{n - 14 + i, 9}, i}, {i, 8, 14}]];
    verCells = If[ver >= 7,
      Flatten[Table[With[{a = n - 11 + Mod[i, 3], b = Quotient[i, 3]}, {{{b + 1, a + 1}, i}, {{a + 1, b + 1}, i}}], {i, 0, 17}], 1], {}];
    Scan[set[#[[1, 1]], #[[1, 2]], 0] &, Join[fmtCells, verCells]];
    set[n - 7, 9, 1];
    (* データを置く順 (右下から 2 列ずつ上下に折り返す) *)
    order = Reap[Module[{right = n - 1, up, x, y},
         While[right >= 1,
          If[right == 6, right = 5];
          up = BitAnd[right + 1, 2] == 0;
          Do[x = right - j; y = If[up, n - 1 - vert, vert];
           If[fn[[y + 1, x + 1]] == 0, Sow[y n + x + 1]], {vert, 0, n - 1}, {j, 0, 1}];
          right -= 2]]][[2, 1]];
    <|"Size" -> n, "Function" -> fn, "Value" -> val, "Order" -> order, "FormatCells" -> fmtCells, "VersionCells" -> verCells|>];

(* 機能パターンの色 (形式情報・型番情報を含む) *)
qrFunctionValues[ver_Integer, ec_String, mask_Integer] := Module[{lay = qrLayout[ver], val, data, rem, bits},
   val = lay["Value"];
   data = 8 <|"L" -> 1, "M" -> 0, "Q" -> 3, "H" -> 2|>[ec] + mask;
   rem = data; Do[rem = BitXor[BitShiftLeft[rem, 1], 1335 BitShiftRight[rem, 9]], {10}];
   bits = BitXor[BitOr[BitShiftLeft[data, 10], rem], 21522];
   Scan[(val[[#[[1, 1]], #[[1, 2]]]] = BitGet[bits, #[[2]]]) &, lay["FormatCells"]];
   If[ver >= 7,
    rem = ver; Do[rem = BitXor[BitShiftLeft[rem, 1], 7973 BitShiftRight[rem, 11]], {12}];
    bits = BitOr[BitShiftLeft[ver, 12], rem];
    Scan[(val[[#[[1, 1]], #[[1, 2]]]] = BitGet[bits, #[[2]]]) &, lay["VersionCells"]]];
   val];

(* 誤り訂正ブロックの構成。CodewordPos は各ブロックの符号語が、置く順の何番目か (0 始まり) *)
qrBlocks[ver_Integer, ec_String] := qrBlocks[ver, ec] = Module[
    {raw = Quotient[Length[qrLayout[ver]["Order"]], 8], nb = $numBlocks[ec][[ver]], e = $eccPerBlock[ec][[ver]], ns, sl, ks, seq, pos},
    ns = nb - Mod[raw, nb]; sl = Quotient[raw, nb];
    ks = Table[sl - e + Boole[b > ns], {b, nb}];
    seq = Join[
      Flatten[Table[If[i < ks[[b]], {{b, i}}, {}], {i, 0, Max[ks] - 1}, {b, nb}], 2],
      Flatten[Table[{b, ks[[b]] + i}, {i, 0, e - 1}, {b, nb}], 1]];
    pos = Table[ConstantArray[0, ks[[b]] + e], {b, nb}];
    MapIndexed[(pos[[#1[[1]], #1[[2]] + 1]] = First[#2] - 1) &, seq];
    <|"NumBlocks" -> nb, "EC" -> e, "DataLengths" -> ks, "CodewordPos" -> pos, "TotalData" -> Total[ks], "Raw" -> raw|>];

iBlockCells[ver_Integer, ec_String, b_Integer] := iBlockCells[ver, ec, b] = With[{order = qrLayout[ver]["Order"]},
    Flatten[Table[order[[8 q + Range[8]]], {q, qrBlocks[ver, ec]["CodewordPos"][[b]]}]]];

(* 1 ブロックで安全に訂正できる符号語数 (小さい型番は誤訂正防止ぶんを引く) *)
iCorrectable[ver_Integer, ec_String, e_Integer] :=
  Quotient[e - Lookup[<|{1, "L"} -> 3, {1, "M"} -> 2, {1, "Q"} -> 1, {1, "H"} -> 1, {2, "L"} -> 2, {3, "L"} -> 1|>, Key[{ver, ec}], 0], 2];

iMaskMatrix[n_Integer, m_Integer] := iMaskMatrix[n, m] = Table[With[{x = c - 1, y = r - 1}, Boole[Switch[m,
       0, Mod[x + y, 2] == 0, 1, Mod[y, 2] == 0, 2, Mod[x, 3] == 0, 3, Mod[x + y, 3] == 0,
       4, Mod[Quotient[x, 3] + Quotient[y, 2], 2] == 0, 5, Mod[x y, 2] + Mod[x y, 3] == 0,
       6, Mod[Mod[x y, 2] + Mod[x y, 3], 2] == 0, _, Mod[Mod[x + y, 2] + Mod[x y, 3], 2] == 0]]], {r, n}, {c, n}];

(* ============================================================ 文字列の符号化 *)

$alnum = Characters["0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:"];
iAutoMode[s_String] := Which[
   s =!= "" && StringMatchQ[s, DigitCharacter ..], "Numeric",
   s =!= "" && SubsetQ[$alnum, Characters[s]], "Alphanumeric",
   True, "Byte"];
iCountBits[mode_String, ver_Integer] :=
  <|"Numeric" -> {10, 12, 14}, "Alphanumeric" -> {9, 11, 13}, "Byte" -> {8, 16, 16}|>[mode][[Which[ver <= 9, 1, ver <= 26, 2, True, 3]]];

iSegmentBits[s_String, mode_String, ver_Integer] := Module[{cnt, payload, d},
   Switch[mode,
    "Numeric",
    d = ToCharacterCode[s] - 48; cnt = Length[d];
    payload = Flatten[IntegerDigits[FromDigits[#], 2, {4, 7, 10}[[Length[#]]]] & /@ Partition[d, UpTo[3]]],
    "Alphanumeric",
    d = Flatten[FirstPosition[$alnum, #] & /@ Characters[s]] - 1; cnt = Length[d];
    payload = Flatten[If[Length[#] == 2, IntegerDigits[45 #[[1]] + #[[2]], 2, 11], IntegerDigits[#[[1]], 2, 6]] & /@ Partition[d, UpTo[2]]],
    _,
    d = ToCharacterCode[s, "UTF-8"]; cnt = Length[d];
    payload = Flatten[IntegerDigits[d, 2, 8]]];
   Join[IntegerDigits[<|"Numeric" -> 1, "Alphanumeric" -> 2, "Byte" -> 4|>[mode], 2, 4], IntegerDigits[cnt, 2, iCountBits[mode, ver]], payload]];

(* データビット列の先頭を読み戻す (検査用)。{文字列, 終端記号が正しいか} *)
iDecodeBits[bits_List, ver_Integer] := Module[{mode, cb, cnt, p, len, g, text},
   mode = Switch[FromDigits[bits[[;; 4]], 2], 1, "Numeric", 2, "Alphanumeric", 4, "Byte", _, None];
   If[mode === None, Return[{Missing["UnknownMode"], False}]];
   cb = iCountBits[mode, ver]; cnt = FromDigits[bits[[5 ;; 4 + cb]], 2]; p = 4 + cb;
   len = Switch[mode, "Byte", 8 cnt, "Numeric", 10 Quotient[cnt, 3] + {0, 4, 7}[[Mod[cnt, 3] + 1]], _, 11 Quotient[cnt, 2] + 6 Mod[cnt, 2]];
   If[p + len > Length[bits], Return[{Missing["Truncated"], False}]];
   g = bits[[p + 1 ;; p + len]];
   text = Switch[mode,
     "Byte", FromCharacterCode[FromDigits[#, 2] & /@ Partition[g, 8], "UTF-8"],
     "Numeric", StringJoin[Join[
        IntegerString[FromDigits[#, 2], 10, 3] & /@ Partition[g[[;; 10 Quotient[cnt, 3]]], 10],
        If[Mod[cnt, 3] > 0, {IntegerString[FromDigits[g[[10 Quotient[cnt, 3] + 1 ;;]], 2], 10, Mod[cnt, 3]]}, {}]]],
     _, StringJoin[Join[
        Flatten[With[{v = FromDigits[#, 2]}, {$alnum[[Quotient[v, 45] + 1]], $alnum[[Mod[v, 45] + 1]]}] & /@ Partition[g[[;; 11 Quotient[cnt, 2]]], 11]],
        If[OddQ[cnt], {$alnum[[FromDigits[g[[-6 ;;]], 2] + 1]]}, {}]]]];
   {text, AllTrue[bits[[p + len + 1 ;; Min[p + len + 4, Length[bits]]]], # == 0 &]}];

(* ============================================================ 普通の QR コード *)

iPlainBits[text_String, ver_Integer, ec_String, mode_String] := Module[{cap = 8 qrBlocks[ver, ec]["TotalData"], bits = iSegmentBits[text, mode, ver], pad},
   bits = Join[bits, ConstantArray[0, Min[4, cap - Length[bits]]]];
   bits = Join[bits, ConstantArray[0, Mod[-Length[bits], 8]]];
   pad = cap - Length[bits];
   Join[bits, Take[Flatten[ConstantArray[Flatten[IntegerDigits[{236, 17}, 2, 8]], Ceiling[pad/16]]], pad]]];

iAssemble[ver_Integer, ec_String, mask_Integer, dataBits_List] := Module[{lay = qrLayout[ver], blk = qrBlocks[ver, ec], n, out, mk, offs, rem},
   n = lay["Size"]; out = Flatten[qrFunctionValues[ver, ec, mask]]; mk = Flatten[iMaskMatrix[n, mask]];
   offs = Accumulate[Prepend[8 blk["DataLengths"], 0]];
   Do[Module[{k = blk["DataLengths"][[b]], db, cw, cells = iBlockCells[ver, ec, b]},
     db = dataBits[[offs[[b]] + 1 ;; offs[[b]] + 8 k]];
     cw = Join[db, Flatten[IntegerDigits[rsRemainder[FromDigits[#, 2] & /@ Partition[db, 8], blk["EC"]], 2, 8]]];
     out[[cells]] = BitXor[cw, mk[[cells]]]], {b, blk["NumBlocks"]}];
   rem = Drop[lay["Order"], 8 blk["Raw"]];
   If[rem =!= {}, out[[rem]] = mk[[rem]]];
   Partition[out, n]];

iPlainMatrix[text_String, ver_Integer, ec_String, mask_Integer, mode_String] := iAssemble[ver, ec, mask, iPlainBits[text, ver, ec, mode]];

(* マスク選びの失点 (規格の 4 項目) *)
iPenalty[m_List] := Module[{n = Length[m], lines = Join[m, Transpose[m]], dark = Total[m, 2]},
   Total[If[# >= 5, # - 2, 0] & /@ Flatten[Map[Length, Split /@ lines, {2}]]]
    + 3 Count[Flatten[ListCorrelate[{{1, 1}, {1, 1}}, m]], 0 | 4]
    + 40 Total[(SequenceCount[#, {1, 0, 1, 1, 1, 0, 1, 0, 0, 0, 0}, Overlaps -> True] + SequenceCount[#, {0, 0, 0, 0, 1, 0, 1, 1, 1, 0, 1}, Overlaps -> True]) & /@ lines]
    + 10 Max[0, Ceiling[Abs[20 dark - 10 n^2]/n^2] - 1]];

iBestMask[text_String, ver_Integer, ec_String, mode_String] := With[{bits = iPlainBits[text, ver, ec, mode]},
   First[Ordering[Table[iPenalty[iAssemble[ver, ec, m, bits]], {m, 0, 7}], 1]] - 1];

(* 型番・誤り訂正・マスク・モードを決める *)
iResolve[text_String, verOpt_, ecOpt_, maskOpt_, modeOpt_, minVer_Integer, frac_] := Module[{ec, mode, ver, mask, need, cap},
   ec = ecOpt /. {"Low" -> "L", "Medium" -> "M", "Quartile" -> "Q", "High" -> "H"};
   If[! MemberQ[{"L", "M", "Q", "H"}, ec], iFail[LifeQR::badopt, "ErrorCorrection", ecOpt]];
   mode = If[modeOpt === Automatic, iAutoMode[text], modeOpt];
   If[! MemberQ[{"Numeric", "Alphanumeric", "Byte"}, mode] ||
     (mode === "Numeric" && iAutoMode[text] =!= "Numeric") ||
     (mode === "Alphanumeric" && ! MemberQ[{"Numeric", "Alphanumeric"}, iAutoMode[text]]), iFail[LifeQR::badopt, "Mode", modeOpt]];
   need = Function[v, Length[iSegmentBits[text, mode, v]]];
   cap = Function[v, 8 qrBlocks[v, ec]["TotalData"]];
   ver = Which[
     IntegerQ[verOpt] && 1 <= verOpt <= 40, verOpt,
     verOpt === Automatic,
     SelectFirst[Range[minVer, 40], need[#] + 4 <= frac cap[#] &, SelectFirst[Range[1, 40], need[#] <= cap[#] &, 40]],
     True, iFail[LifeQR::badopt, "Version", verOpt]];
   If[need[ver] > cap[ver], iFail[LifeQR::toolong, ver, ec]];
   mask = Which[
     IntegerQ[maskOpt] && 0 <= maskOpt <= 7, maskOpt,
     maskOpt === Automatic, iBestMask[text, ver, ec, mode],
     True, iFail[LifeQR::badopt, "Mask", maskOpt]];
   {ver, ec, mask, mode}];

(* ============================================================ 塗れる場所を決めて解く準備 *)

(* 優先度 (大きいほど自由に塗りたい場所)。長さ n^2 の実数リスト *)
iPriority[spec_, n_Integer] := Module[{c = (n + 1)/2., m},
   m = Switch[spec,
     "Center" | "Standard" | Automatic, Table[-(Max[Abs[r - c], Abs[k - c]] + 0.001 Sqrt[(r - c)^2 + (k - c)^2]), {r, n}, {k, n}],
     "Disk", Table[-Sqrt[(r - c)^2 + (k - c)^2], {r, n}, {k, n}],
     "Top", Table[-r - 0.001 Abs[k - c], {r, n}, {k, n}],
     "Bottom", Table[r - 0.001 Abs[k - c], {r, n}, {k, n}],
     "Left", Table[-k - 0.001 Abs[r - c], {r, n}, {k, n}],
     "Right", Table[k - 0.001 Abs[r - c], {r, n}, {k, n}],
     _String, iFail[LifeQR::badopt, "Priority", spec],
     _?ImageQ, 1. - ImageData[ImageResize[ColorConvert[RemoveAlphaChannel[spec, White], "Grayscale"], {n, n}]],
     _?(MatrixQ[#, NumericQ] &), If[Dimensions[spec] === {n, n}, N[spec], iFail[LifeQR::badopt, "Priority", "(" <> ToString[n] <> " 次でない行列)"]],
     _, Table[spec[{r, k}, n], {r, n}, {k, n}]];
   If[! MatrixQ[m, NumericQ], iFail[LifeQR::badopt, "Priority", spec]];
   Flatten[N[m]]];

(* 領域番号: 0 機能パターン, 1 本文 (固定), 2 従属ビット (誤り訂正ぶん), 3 自由, 4 上書き, 5 残余ビット *)
$lastPrepared = None;
iPrepare[args__] := If[ListQ[$lastPrepared] && First[$lastPrepared] === {args}, Last[$lastPrepared], Last[$lastPrepared = {{args}, iPrepareRaw[args]}]];

iPrepareRaw[text_String, ver_Integer, ec_String, mask_Integer, mode_String, prio_, budget_] := Module[
   {lay = qrLayout[ver], blk = qrBlocks[ver, ec], n, mk, seg, cap, fixed, P, pri, w, ks, e, offs, t, B, blocks, rem, reg},
   If[! (NumericQ[budget] && 0 <= budget <= 1), iFail[LifeQR::badopt, "ErrorBudget", budget]];
   n = lay["Size"]; mk = Flatten[iMaskMatrix[n, mask]];
   ks = blk["DataLengths"]; e = blk["EC"]; cap = 8 Total[ks];
   seg = iSegmentBits[text, mode, ver];
   If[Length[seg] > cap, iFail[LifeQR::toolong, ver, ec]];
   fixed = Join[seg, ConstantArray[0, Min[4, cap - Length[seg]]]]; P = Length[fixed];
   pri = iPriority[prio, n]; w = N[Ordering[Ordering[pri]]]/n^2;
   offs = Accumulate[Prepend[8 ks, 0]];
   t = iCorrectable[ver, ec, e]; B = Clip[Floor[budget t + 10^-9], {0, t}];
   reg = ConstantArray[0, n^2];
   blocks = Table[Module[{k = ks[[b]], len, cells, nfix, db, baseMod, free, ord, rr, piv = {}, R = {}, unc, groups, sc, forced = {}},
      len = 8 (k + e); cells = iBlockCells[ver, ec, b];
      nfix = Clip[P - offs[[b]], {0, 8 k}];
      db = PadRight[If[nfix > 0, fixed[[offs[[b]] + 1 ;; offs[[b]] + nfix]], {}], 8 k];
      baseMod = BitXor[Join[db, Flatten[IntegerDigits[rsRemainder[FromDigits[#, 2] & /@ Partition[db, 8], e], 2, 8]]], mk[[cells]]];
      free = Range[nfix + 1, 8 k];
      If[free =!= {},
       (* 優先度の高い列から順に掃き出すと、塗りたい場所から先に「自由に決められるビット」になる *)
       ord = If[prio === "Standard", Range[len], Ordering[-pri[[cells]]]];
       rr = RowReduce[blockGenerator[k, e][[free, ord]], Modulus -> 2];
       piv = ord[[SparseArray[rr]["AdjacencyLists"][[All, 1]]]];
       R = ConstantArray[0, Dimensions[rr]]; R[[All, ord]] = rr; R = Developer`ToPackedArray[R]];
      unc = Complement[Range[len], piv];
      (* 誤り訂正に頼って上書きする符号語 (優先度の高いものから B 個) *)
      If[B > 0 && unc =!= {},
       groups = GatherBy[unc, Quotient[# - 1, 8] &];
       sc = Total[w[[cells[[#]]]]] & /@ groups;
       forced = Sort[Flatten[Take[groups[[Ordering[-sc]]], UpTo[B]]]]];
      If[piv =!= {}, reg[[cells[[piv]]]] = 3];
      With[{fx = Complement[Range[nfix], forced], dp = Complement[unc, Range[nfix], forced]},
       If[fx =!= {}, reg[[cells[[fx]]]] = 1];
       If[dp =!= {}, reg[[cells[[dp]]]] = 2]];
      If[forced =!= {}, reg[[cells[[forced]]]] = 4];
      <|"Cells" -> cells, "BaseMod" -> baseMod, "Pivots" -> piv, "R" -> R, "Forced" -> forced, "K" -> k, "E" -> e|>], {b, blk["NumBlocks"]}];
   rem = Drop[lay["Order"], 8 blk["Raw"]];
   If[rem =!= {}, reg[[rem]] = 5];
   If[Max[reg] < 3, iFail[LifeQR::nofree]];
   <|"Text" -> text, "Version" -> ver, "EC" -> ec, "Mask" -> mask, "Mode" -> mode, "Size" -> n,
    "FunctionFlat" -> Flatten[qrFunctionValues[ver, ec, mask]], "MaskFlat" -> mk, "Blocks" -> blocks, "Remainder" -> rem,
    "Regions" -> reg, "Field" -> Clip[reg - 2, {0, 1}], "Border" -> 2 - Unitize[reg - 1] - Unitize[reg - 2],
    "Correctable" -> t, "Budget" -> B, "FixedBits" -> P|>];

(* 目標の 0/1 行列 target に、塗れる場所だけ合わせた QR コードを作る。{行列, ブロックごとの誤り符号語数} *)
iSolve[ctx_Association, target_List] := Module[{t = Flatten[target], out = ctx["FunctionFlat"], errs},
   errs = Table[Module[{cells = bl["Cells"], tb, m = bl["BaseMod"], piv = bl["Pivots"], forced = bl["Forced"], valid},
      tb = t[[cells]];
      If[piv =!= {}, m = Mod[m + BitXor[m[[piv]], tb[[piv]]] . bl["R"], 2]];
      valid = m;
      If[forced =!= {}, m[[forced]] = tb[[forced]]];
      out[[cells]] = m;
      Count[Total /@ Partition[BitXor[m, valid], 8], _?Positive]], {bl, ctx["Blocks"]}];
   If[ctx["Remainder"] =!= {}, out[[ctx["Remainder"]]] = t[[ctx["Remainder"]]]];
   {Partition[out, ctx["Size"]], errs}];

(* ============================================================ ライフゲーム *)

$ruleNames = <|"Life" -> "B3/S23", "Conway" -> "B3/S23", "HighLife" -> "B36/S23", "DayAndNight" -> "B3678/S34678",
   "Seeds" -> "B2/S", "Maze" -> "B3/S12345", "Replicator" -> "B1357/S1357", "34Life" -> "B34/S34", "Diamoeba" -> "B35678/S5678",
   "2x2" -> "B36/S125", "Morley" -> "B368/S245", "Anneal" -> "B4678/S35678", "LifeWithoutDeath" -> "B3/S012345678",
   "Coral" -> "B3/S45678", "Amoeba" -> "B357/S1358", "Gnarl" -> "B1/S1", "LongLife" -> "B345/S5"|>;

(* {誕生の表, 生存の表} (近傍の生セル数 0..8 に対する 0/1) *)
iParseRule[s_String] := Module[{m = StringCases[Lookup[$ruleNames, s, s], RegularExpression["(?i)^\\s*B(\\d*)\\s*/\\s*S(\\d*)\\s*$"] :> {"$1", "$2"}]},
   If[m === {}, $Failed, Table[Boole[MemberQ[ToExpression /@ Characters[d], i]], {d, First[m]}, {i, 0, 8}]]];
iParseRule[{b_List, s_List}] := Table[Boole[MemberQ[d, i]], {d, {b, s}}, {i, 0, 8}];
iParseRule[_] := $Failed;

$kernel = {{1, 1, 1}, {1, 0, 1}, {1, 1, 1}};
iLifeStep[x_List, {bt_List, st_List}, wrap_] := With[{nb = Flatten[If[wrap, ListConvolve[$kernel, x, 2], ListConvolve[$kernel, x, 2, 0]]] + 1, f = Flatten[x]},
   Partition[f st[[nb]] + (1 - f) bt[[nb]], Last[Dimensions[x]]]];

$patterns = <|
   "Block" -> "2o$2o!", "Beehive" -> "b2o$o2bo$b2o!", "Loaf" -> "b2o$o2bo$bobo$2bo!", "Boat" -> "2o$obo$bo!", "Tub" -> "bo$obo$bo!",
   "Blinker" -> "3o!", "Toad" -> "b3o$3o!", "Beacon" -> "2o$o$3bo$2b2o!",
   "Pulsar" -> "2b3o3b3o2$o4bobo4bo$o4bobo4bo$o4bobo4bo$2b3o3b3o2$2b3o3b3o$o4bobo4bo$o4bobo4bo$o4bobo4bo2$2b3o3b3o!",
   "Pentadecathlon" -> "2bo4bo$2ob4ob2o$2bo4bo!",
   "Galaxy" -> "6ob2o$6ob2o$7b2o$2o5b2o$2o5b2o$2o5b2o$2o$2ob6o$2ob6o!",
   "Glider" -> "bo$2bo$3o!", "LWSS" -> "bo2bo$o$o3bo$4o!", "MWSS" -> "3bo$bo3bo$o$o4bo$5o!", "HWSS" -> "3b2o$bo4bo$o$o5bo$6o!",
   "Copperhead" -> "b2o2b2o$3b2o$3b2o$obo2bobo$o6bo2$o6bo$b2o2b2o$2b4o2$3b2o$3b2o!",
   "RPentomino" -> "b2o$2o$bo!", "Acorn" -> "bo$3bo$2o2b3o!", "Diehard" -> "6bo$2o$bo3b3o!",
   "BHeptomino" -> "ob2o$3o$bo!", "PiHeptomino" -> "3o$obo$obo!", "Thunderbird" -> "3o2$bo$bo$bo!",
   "GosperGliderGun" -> "24bo$22bobo$12b2o6b2o12b2o$11bo3bo4b2o12b2o$2o8bo5bo3b2o$2o8bo3bob2o4bobo$10bo5bo7bo$11bo3bo$12b2o!",
   "SimkinGliderGun" -> "2o5b2o$2o5b2o2$4b2o$4b2o5$22b2ob2o$21bo5bo$21bo6bo2b2o$21b3o3bo3b2o$26bo4$20b2o$20bo$21b3o$23bo!"|>;

iRLEQ[s_String] := StringContainsQ[s, "!"] && StringMatchQ[StringJoin[Select[StringSplit[s, "\n"], ! StringStartsQ[StringTrim[#], "#" | "x"] &]], RegularExpression["[0-9bo$!\\s]+"]];

iParseRLE[s_String] := Module[{body, rows = {}, cur = {}, cnt},
   body = StringJoin[Select[StringSplit[s, "\n"], ! StringStartsQ[StringTrim[#], "#" | "x"] &]];
   Do[
    cnt = If[tk[[1]] === "", 1, ToExpression[tk[[1]]]];
    Switch[tk[[2]],
     "b", cur = Join[cur, ConstantArray[0, cnt]],
     "o", cur = Join[cur, ConstantArray[1, cnt]],
     "$", AppendTo[rows, cur]; cur = {}; Do[AppendTo[rows, {}], {cnt - 1}],
     _, Break[]],
    {tk, StringCases[body, RegularExpression["(\\d*)([bo$!])"] :> {"$1", "$2"}]}];
   If[cur =!= {}, AppendTo[rows, cur]];
   If[rows === {}, rows = {{0}}];
   PadRight[#, Max[1, Max[Length /@ rows]]] & /@ rows];

LifeQRPattern[] := Sort[Keys[$patterns]];
LifeQRPattern[name_String] := Which[
   KeyExistsQ[$patterns, name], iParseRLE[$patterns[name]],
   iRLEQ[name], iParseRLE[name],
   True, (Message[LifeQR::badinit, name]; $Failed)];

iBinMatrixQ[m_] := MatrixQ[m, IntegerQ] && SubsetQ[{0, 1}, Union[Flatten[m]]];

iTextMatrix[str_String, h_Integer, font_, bold_] := Module[{img},
   img = Rasterize[Style[str, FontSize -> 64, If[TrueQ[bold], Bold, Plain], Black, If[font === Automatic, Sequence @@ {}, FontFamily -> font]],
     "Image", Background -> White];
   img = ImageCrop[ColorConvert[img, "Grayscale"]];
   1 - ImageData[Binarize[ImageResize[img, {Automatic, h}], 0.55]]];

iImageMatrix[img_, size_, thr_, inv_] := Module[{g = ColorConvert[RemoveAlphaChannel[img, White], "Grayscale"], d = ImageDimensions[img], b},
   g = ImageResize[g, Max[1, Round[#]] & /@ (d size/Max[d])];
   b = If[thr === Automatic, Binarize[g], Binarize[g, thr]];
   If[TrueQ[inv], ImageData[b], 1 - ImageData[b]]];

(* 小さなパターン (0/1 行列) として解釈する *)
iPatternMatrix[m_?iBinMatrixQ, env_] := m;
iPatternMatrix[s_String, env_] := Which[
   KeyExistsQ[$patterns, s], iParseRLE[$patterns[s]],
   iRLEQ[s], iParseRLE[s],
   True, iFail[LifeQR::badinit, s]];
iPatternMatrix[img_?ImageQ, env_] := iPatternMatrix[{"Image", img}, env];
iPatternMatrix[{"Image", img_?ImageQ, o___Rule}, env_] :=
  iImageMatrix[img, Lookup[{o}, "Size", Round[0.6 env["Size"]]], Lookup[{o}, "Threshold", Automatic], Lookup[{o}, "Invert", False]];
iPatternMatrix[{"Text", s_String, o___Rule}, env_] :=
  iTextMatrix[s, Lookup[{o}, "Height", 9], Lookup[{o}, "FontFamily", Automatic], Lookup[{o}, "Bold", True]];
iPatternMatrix[{"Random", p_?NumericQ, {h_Integer, w_Integer}}, env_] := RandomChoice[{p, 1 - p} -> {1, 0}, {h, w}];
iPatternMatrix[spec_, env_] := iFail[LifeQR::badinit, spec];

iTransform[m_, o_List] := Module[{r = Nest[Reverse[Transpose[#]] &, m, Mod[Lookup[o, "Rotate", 0], 4]]},
   Switch[Lookup[o, "Flip", False], True | "Horizontal", Reverse /@ r, "Vertical", Reverse[r], _, r]];

iPut[canvas_, pat_, pos_] := Module[{n = Length[canvas], h, w, r0, c0, rr, cc, out = canvas},
   {h, w} = Dimensions[pat];
   {r0, c0} = Switch[pos,
     {_Integer, _Integer}, pos,
     Scaled[{_?NumericQ, _?NumericQ}], Round[1 + First[pos] (n - 1) - ({h, w} - 1)/2],
     _, Floor[(n - {h, w})/2] + 1];
   rr = Select[Range[h], 1 <= r0 + # - 1 <= n &]; cc = Select[Range[w], 1 <= c0 + # - 1 <= n &];
   If[rr =!= {} && cc =!= {}, out[[r0 + rr - 1, c0 + cc - 1]] = BitOr[out[[r0 + rr - 1, c0 + cc - 1]], pat[[rr, cc]]]];
   out];

(* 初期配置の指定 → n 次の 0/1 行列 *)
iInitial[spec_, env_] := With[{n = env["Size"], z = ConstantArray[0, {env["Size"], env["Size"]}]},
   Switch[spec,
    "Random", RandomChoice[{0.3, 0.7} -> {1, 0}, {n, n}],
    {"Random", _?NumericQ}, RandomChoice[{spec[[2]], 1 - spec[[2]]} -> {1, 0}, {n, n}],
    "Empty" | None, z,
    "QR", env["QR"],
    _?iBinMatrixQ, If[Dimensions[spec] === {n, n}, spec, iPut[z, spec, Center]],
    _String | _?ImageQ | {"Image", __} | {"Text", __} | {"Random", _, {_, _}}, iPut[z, iPatternMatrix[spec, env], Center],
    _LifeQRPlace,
    With[{a = List @@ spec}, If[a === {}, iFail[LifeQR::badinit, spec]];
     iPut[z, iTransform[iPatternMatrix[First[a], env], Cases[a, _Rule]],
      With[{p = Cases[Rest[a], Except[_Rule]]}, If[p === {}, Center, First[p]]]]],
    _List, If[spec === {}, z, BitOr @@ (iInitial[#, env] & /@ spec)],
    _, With[{r = spec[env]}, If[iBinMatrixQ[r] && Dimensions[r] === {n, n}, r, iFail[LifeQR::badinit, spec]]]]];

iReseedSpec[spec_] := Module[{def = <|"Method" -> "Border", "Threshold" -> 0.03,"Patience" -> 3, "Cooldown" -> 6, "Duration" -> 1,
      "Density" -> 0.15, "MinGeneration" -> 8, "MaxPeriod" -> 6|>, r},
   r = Switch[spec,
     None | False, Append[def, "Method" -> None],
     Automatic | True, def,
     _String, Append[def, "Method" -> spec],
     {_String | None, ___Rule}, Join[def, <|"Method" -> First[spec]|>, Association[Rest[spec]]],
     _Association, Join[def, spec],
     _, $Failed];
   If[r === $Failed || ! MemberQ[{"Border", "All", "Random", None}, r["Method"]], iFail[LifeQR::badopt, "Reseed", spec]];
   r];

(* 堀: 指定した種類の塗れないモジュールに接する盤面のマスを、常に死 (白) に固定する。
   "World" -> "Coupled" では塗れないモジュールも近傍に数えるが、従属ビットは盤面に合わせて毎コマ解き直すので、
   ライフゲームから見ると乱数のように変わる。堀でそこだけ切り離すと、盤面に影響するのは動かない黒
   (機能パターンと本文) だけになり、盤面の進み方は QR コードの解き直しに左右されなくなる *)
iIsolation[spec_, ctx_, wrap_] := Module[{n = ctx["Size"], reg = ctx["Regions"], cls, k = ConstantArray[1, {3, 3}]},
   cls = Switch[spec,
     None | False, 0 reg,
     "Noise" | True, 1 - Unitize[reg - 2],
     "Border", 2 - Unitize[reg - 1] - Unitize[reg - 2],
     _, iFail[LifeQR::badopt, "Isolate", spec]];
   cls = Partition[cls, n];
   Partition[ctx["Field"], n] Unitize[If[wrap, ListConvolve[k, cls, 2], ListConvolve[k, cls, 2, 0]]]];

(* コマ列を作る。ライフゲームの盤面 L (n 次) を進め、各世代で QR コードを解く *)
iRun[ctx_, init_, rule_, world_, wrap_, rs_, nF_, spf_, warm_, frozen_] := Module[
   {n = ctx["Size"], field, nonField, border, L = init, shown, errs, frames = {}, lifes = {}, errAll = {}, reseeds = {},
    low = 0, cool = 0, inj = 0, gen = 0, hist = {}, seen = {}, thr, x, new, h, stag, method = rs["Method"], step, sprinkle},
   field = Partition[ctx["Field"], n]; nonField = 1 - field; border = Partition[ctx["Border"], n];
   thr = If[rs["Threshold"] < 1, Max[4, rs["Threshold"] Total[field, 2]], rs["Threshold"]];
   sprinkle[] := field RandomChoice[{rs["Density"], 1 - rs["Density"]} -> {1, 0}, {n, n}];
   If[world === "Confined", L = L field];
   L = L (1 - frozen);
   {shown, errs} = iSolve[ctx, L];
   step[] := (
     x = Switch[world, "Free", L, "Confined", L field, _, L field + shown nonField];
     If[inj > 0,
      (* 塗れないモジュールを、いま表示されている色のままライフゲームに参加させる *)
      x = Switch[method,
        "Border", x (1 - border) + shown border,
        "All", x field + shown nonField,
        "Random", Unitize[x + sprinkle[]],
        _, x];
      inj--];
     new = iLifeStep[x, rule, wrap];
     If[world === "Confined", new = new field];
     new = new (1 - frozen);
     h = Hash[new field];
     stag = Total[Abs[new - L] field, 2] < thr || MemberQ[hist, h];
     hist = Append[If[Length[hist] >= rs["MaxPeriod"], Rest[hist], hist], h];
     L = new; gen++;
     low = If[stag, low + 1, 0];
     If[cool > 0, cool--];
     If[method =!= None && gen >= rs["MinGeneration"] && low >= rs["Patience"] && cool == 0,
      (* 同じ状態から同じ注入を繰り返しそうなら、乱数でも種をまく *)
      If[MemberQ[seen, h] && method =!= "Random", L = Unitize[L + sprinkle[]] (1 - frozen)];
      AppendTo[seen, h]; inj = rs["Duration"]; cool = rs["Cooldown"] + rs["Duration"]; low = 0; AppendTo[reseeds, Length[frames] + 1]];
     {shown, errs} = iSolve[ctx, L]);
   Do[step[], {warm}];
   Do[
    If[f > 1, Do[step[], {spf}]];
    AppendTo[frames, shown]; AppendTo[lifes, L]; AppendTo[errAll, errs], {f, nF}];
   <|"Frames" -> frames, "LifeFrames" -> lifes, "ErrorCounts" -> errAll, "ReseedFrames" -> Union[reseeds]|>];

iMakeObject[ctx_, run_, extra_Association] := With[{n = ctx["Size"]},
   LifeQRObject[Join[<|"Text" -> ctx["Text"], "Version" -> ctx["Version"], "Size" -> n, "ErrorCorrection" -> ctx["EC"], "Mask" -> ctx["Mask"], "Mode" -> ctx["Mode"],
      "Frames" -> run["Frames"], "LifeFrames" -> run["LifeFrames"], "Field" -> Partition[ctx["Field"], n], "Regions" -> Partition[ctx["Regions"], n],
      "ErrorCounts" -> run["ErrorCounts"], "Correctable" -> ctx["Correctable"], "ErrorBudget" -> ctx["Budget"],
      "ReseedFrames" -> run["ReseedFrames"]|>, extra]]];

Options[LifeQR] = {"Version" -> Automatic, "ErrorCorrection" -> "L", "Mask" -> Automatic, "Mode" -> Automatic,
   "Priority" -> "Center", "ErrorBudget" -> 0.5,
   "Initial" -> "Random", "Rule" -> "B3/S23", "World" -> "Free", "Wrap" -> True, "Reseed" -> "Border", "Isolate" -> None,
   "Frames" -> 120, "StepsPerFrame" -> 1, "Warmup" -> 0, "RandomSeed" -> Automatic};

LifeQR[text_String, opts : OptionsPattern[]] := Catch[Module[
    {ver, ec, mask, mode, ctx, n, rule, world, rs, nF, spf, warm, seed, env, gen, frozen},
    {ver, ec, mask, mode} = iResolve[text, OptionValue["Version"], OptionValue["ErrorCorrection"], OptionValue["Mask"], OptionValue["Mode"], 6, 0.2];
    ctx = iPrepare[text, ver, ec, mask, mode, OptionValue["Priority"], OptionValue["ErrorBudget"]];
    n = ctx["Size"];
    rule = iParseRule[OptionValue["Rule"]];
    If[rule === $Failed, iFail[LifeQR::badopt, "Rule", OptionValue["Rule"]]];
    world = OptionValue["World"];
    If[! MemberQ[{"Free", "Confined", "Coupled"}, world], iFail[LifeQR::badopt, "World", world]];
    rs = iReseedSpec[OptionValue["Reseed"]];
    {nF, spf, warm} = OptionValue[{"Frames", "StepsPerFrame", "Warmup"}];
    If[! (IntegerQ[nF] && nF >= 1), iFail[LifeQR::badopt, "Frames", nF]];
    If[! (IntegerQ[spf] && spf >= 1), iFail[LifeQR::badopt, "StepsPerFrame", spf]];
    If[! (IntegerQ[warm] && warm >= 0), iFail[LifeQR::badopt, "Warmup", warm]];
    seed = OptionValue["RandomSeed"];
    env = <|"Size" -> n, "Field" -> Partition[ctx["Field"], n], "Regions" -> Partition[ctx["Regions"], n], "QR" -> iPlainMatrix[text, ver, ec, mask, mode]|>;
    frozen = iIsolation[OptionValue["Isolate"], ctx, TrueQ[OptionValue["Wrap"]]];
    gen = Function[iRun[ctx, iInitial[OptionValue["Initial"], env], rule, world, TrueQ[OptionValue["Wrap"]], rs, nF, spf, warm, frozen]];
    iMakeObject[ctx, If[seed === Automatic, gen[], BlockRandom[SeedRandom[seed]; gen[]]],
     <|"Rule" -> OptionValue["Rule"], "World" -> world, "Moat" -> frozen, "Setup" -> {OptionValue["Priority"], OptionValue["ErrorBudget"]}|>]], $tag];

(* 好きな絵・コマ列を描き込む *)
Options[LifeQREmbed] = {"Version" -> Automatic, "ErrorCorrection" -> "L", "Mask" -> Automatic, "Mode" -> Automatic, "Priority" -> "Center", "ErrorBudget" -> 0.5};

iTargetMatrix[t_, n_Integer] := Which[
   iBinMatrixQ[t], If[Dimensions[t] === {n, n}, t, iPut[ConstantArray[0, {n, n}], t, Center]],
   ImageQ[t], 1 - ImageData[Binarize[ImageResize[ColorConvert[RemoveAlphaChannel[t, White], "Grayscale"], {n, n}]]],
   True, iFail[LifeQR::badinit, t]];

LifeQREmbed[text_String, target_, opts : OptionsPattern[]] := Catch[Module[{ver, ec, mask, mode, ctx, n, ts, res},
    {ver, ec, mask, mode} = iResolve[text, OptionValue["Version"], OptionValue["ErrorCorrection"], OptionValue["Mask"], OptionValue["Mode"], 6, 0.2];
    ctx = iPrepare[text, ver, ec, mask, mode, OptionValue["Priority"], OptionValue["ErrorBudget"]];
    n = ctx["Size"];
    ts = iTargetMatrix[#, n] & /@ If[iBinMatrixQ[target] || ImageQ[target], {target}, target];
    res = iSolve[ctx, #] & /@ ts;
    iMakeObject[ctx, <|"Frames" -> res[[All, 1]], "LifeFrames" -> ts, "ErrorCounts" -> res[[All, 2]], "ReseedFrames" -> {}|>,
     <|"Rule" -> None, "World" -> None, "Setup" -> {OptionValue["Priority"], OptionValue["ErrorBudget"]}|>]], $tag];

Options[LifeQRPlain] = {"Version" -> Automatic, "ErrorCorrection" -> "M", "Mask" -> Automatic, "Mode" -> Automatic};
LifeQRPlain[text_String, opts : OptionsPattern[]] := Catch[
   iPlainMatrix[text, ##] & @@ iResolve[text, OptionValue["Version"], OptionValue["ErrorCorrection"], OptionValue["Mask"], OptionValue["Mode"], 1, 1], $tag];

(* ============================================================ 結果オブジェクト *)

LifeQRObject[a_Association]["Properties"] := Keys[a];
LifeQRObject[a_Association][key_String] := Lookup[a, key, Missing["KeyAbsent", key]];

iSummary[a_Association] := "LifeQRObject[<" <> a["Text"] <> ", 型番 " <> ToString[a["Version"]] <> " (" <> ToString[a["Size"]] <> "x" <> ToString[a["Size"]] <> "), " <>
   ToString[Length[a["Frames"]]] <> " コマ>]";
Format[LifeQRObject[a_Association], OutputForm] := iSummary[a];
LifeQRObject /: MakeBoxes[obj : LifeQRObject[a_Association], fmt_] := BoxForm`ArrangeSummaryBox[LifeQRObject, obj,
   Image[1 - ArrayPad[First[a["Frames"]], 2], "Bit", ImageSize -> 72],
   {BoxForm`SummaryItem[{"内容: ", a["Text"]}],
    BoxForm`SummaryItem[{"型番: ", Row[{a["Version"], " (", a["Size"], "\[Times]", a["Size"], "), 誤り訂正 ", a["ErrorCorrection"], ", マスク ", a["Mask"]}]}],
    BoxForm`SummaryItem[{"コマ数: ", Length[a["Frames"]]}]},
   {BoxForm`SummaryItem[{"規則: ", a["Rule"]}],
    BoxForm`SummaryItem[{"塗れるモジュール: ", Row[{Total[a["Field"], 2], " / ", a["Size"]^2}]}],
    BoxForm`SummaryItem[{"わざと入れる誤り (上限/訂正能力): ", Row[{a["ErrorBudget"], " / ", a["Correctable"], " 符号語 (ブロックごと)"}]}],
    BoxForm`SummaryItem[{"種をまき直したコマ: ", a["ReseedFrames"]}]},
   fmt, "Interpretable" -> Automatic];

(* ============================================================ 画像・書き出し *)

iRGB[c_] := Round[255 Take[List @@ ColorConvert[c, "RGB"], 3]];

Options[LifeQRImages] = {"ModuleSize" -> 8, "QuietZone" -> 4, "DarkColor" -> Black, "LightColor" -> White, "LifeColor" -> Automatic, "TrailColor" -> None};
LifeQRImages[obj_LifeQRObject, opts : OptionsPattern[]] := Module[
   {frames = obj["Frames"], field = obj["Field"], s = OptionValue["ModuleSize"], qz = OptionValue["QuietZone"], dark, light, life, trail, tab, plain, one, prev},
   dark = OptionValue["DarkColor"]; light = OptionValue["LightColor"];
   life = OptionValue["LifeColor"] /. Automatic -> dark; trail = OptionValue["TrailColor"] /. None -> light;
   tab = iRGB /@ {light, dark, life, trail};
   plain = tab === {{255, 255, 255}, {0, 0, 0}, {0, 0, 0}, {255, 255, 255}};
   one = ConstantArray[1, {s, s}];
   prev = ConstantArray[0, Dimensions[field]];
   Table[
    With[{idx = fr (1 + field) + 3 field (1 - fr) prev},
     prev = fr;
     If[plain,
      Image[1 - KroneckerProduct[ArrayPad[fr, qz], one], "Bit"],
      With[{big = KroneckerProduct[ArrayPad[idx, qz], one]},
       Image[ArrayReshape[tab[[Flatten[big] + 1]], Append[Dimensions[big], 3]], "Byte"]]]], {fr, frames}]];

iBaseDir[] := Module[{d = Quiet[NotebookDirectory[InputNotebook[]]]},
   Which[
    StringQ[d] && DirectoryQ[d], d,
    StringQ[Global`$packageDirectory] && DirectoryQ[Global`$packageDirectory], Global`$packageDirectory,
    True, $dir]];
iResolvePath[file_String] := If[FileNameSplit[ExpandFileName[file]] === FileNameSplit[file], file, FileNameJoin[{iBaseDir[], file}]];

Options[LifeQRExport] = Join[Options[LifeQR], Options[LifeQRImages], {"FrameDuration" -> 0.25, "FirstFrameDuration" -> Automatic, "Loop" -> True}];
LifeQRExport[file_String, obj_LifeQRObject, opts : OptionsPattern[]] := Module[
   {imgs = LifeQRImages[obj, Sequence @@ FilterRules[{opts}, Options[LifeQRImages]]], path = iResolvePath[file], d = OptionValue["FrameDuration"], d1, ext},
   d1 = OptionValue["FirstFrameDuration"] /. Automatic -> d;
   ext = ToLowerCase[FileExtension[path]];
   Which[
    Length[imgs] == 1, Export[path, First[imgs]],
    ext === "gif",
    Export[path, imgs, "GIF", "DisplayDurations" -> Prepend[ConstantArray[d, Length[imgs] - 1], d1],
     AnimationRepetitions -> If[TrueQ[OptionValue["Loop"]], Infinity, 1]],
    True, Export[path, imgs, FrameRate -> 1/d]]];
LifeQRExport[file_String, text_String, opts : OptionsPattern[]] := With[{obj = LifeQR[text, Sequence @@ FilterRules[{opts}, Options[LifeQR]]]},
   If[Head[obj] === LifeQRObject, LifeQRExport[file, obj, opts], $Failed]];

Options[LifeQRAnimate] = Join[Options[LifeQRImages], {"FrameDuration" -> 0.25}];
LifeQRAnimate[obj_LifeQRObject, opts : OptionsPattern[]] :=
  ListAnimate[LifeQRImages[obj, Sequence @@ FilterRules[{opts}, Options[LifeQRImages]]], 1/OptionValue["FrameDuration"]];

(* ============================================================ 検査・図 *)

Options[LifeQRVerify] = {"Frames" -> All, "ModuleSize" -> 6, "QuietZone" -> 4};
LifeQRVerify[obj_LifeQRObject, opts : OptionsPattern[]] := Catch[Module[
    {frames = obj["Frames"], text = obj["Text"], sel, imgs, dec, bad, ctx, mk, internal, maxErr},
    sel = Switch[OptionValue["Frames"],
      All, Range[Length[frames]],
      _Integer, Union[Round[Subdivide[1, Length[frames], Max[1, Min[OptionValue["Frames"], Length[frames]] - 1]]]],
      _List, Select[OptionValue["Frames"], IntegerQ[#] && 1 <= # <= Length[frames] &],
      _, iFail[LifeQR::badopt, "Frames", OptionValue["Frames"]]];
    (* 1. 外部の読み取り器 (BarcodeRecognize) *)
    imgs = LifeQRImages[LifeQRObject[<|"Frames" -> frames[[sel]], "Field" -> obj["Field"]|>], "ModuleSize" -> OptionValue["ModuleSize"], "QuietZone" -> OptionValue["QuietZone"]];
    dec = BarcodeRecognize[#, "Data", "QR"] & /@ imgs;
    bad = Pick[sel, MatchQ[#, text | {___, text, ___}] & /@ dec, False];
    (* 2. 内部検査: 塗れるビットから正しい符号語を復元し、誤り訂正語と本文を確かめる *)
    ctx = iPrepare[text, obj["Version"], obj["ErrorCorrection"], obj["Mask"], obj["Mode"], Sequence @@ obj["Setup"]];
    mk = ctx["MaskFlat"];
    internal = Table[Module[{fl = Flatten[frames[[f]]], res},
       res = Table[Module[{cells = bl["Cells"], m, valid, bits, k = bl["K"]},
          m = fl[[cells]]; valid = bl["BaseMod"];
          If[bl["Pivots"] =!= {}, valid = Mod[valid + BitXor[valid[[bl["Pivots"]]], m[[bl["Pivots"]]]] . bl["R"], 2]];
          bits = BitXor[valid, mk[[cells]]];
          {bits[[;; 8 k]],
           rsRemainder[FromDigits[#, 2] & /@ Partition[bits[[;; 8 k]], 8], bl["E"]] === (FromDigits[#, 2] & /@ Partition[bits[[8 k + 1 ;;]], 8]),
           Count[Total /@ Partition[BitXor[m, valid], 8], _?Positive]}], {bl, ctx["Blocks"]}];
       {AllTrue[res[[All, 2]], TrueQ], iDecodeBits[Flatten[res[[All, 1]]], obj["Version"]] === {text, True}, res[[All, 3]]}], {f, sel}];
    maxErr = Max /@ Transpose[internal[[All, 3]]];
    <|"Text" -> text, "FramesChecked" -> Length[sel], "Decoded" -> Length[sel] - Length[bad], "FailedFrames" -> bad,
     "CodewordsValid" -> AllTrue[internal[[All, 1]], TrueQ], "PayloadIntact" -> AllTrue[internal[[All, 2]], TrueQ],
     "MaxByteErrors" -> maxErr, "Correctable" -> obj["Correctable"],
     "OK" -> (bad === {} && AllTrue[Flatten[internal[[All, {1, 2}]]], TrueQ] && Max[maxErr] <= obj["Correctable"])|>], $tag];

LifeQRRegionPlot[obj_LifeQRObject, opts : OptionsPattern[Graphics]] := Module[{reg = obj["Regions"], fr = First[obj["Frames"]], moat = obj["Moat"], cols, labels, show},
   cols = {White, Black, RGBColor["#e15759"], RGBColor["#b07aa1"], RGBColor["#8cd17d"], RGBColor["#f28e2b"], RGBColor["#bfe5b8"], RGBColor["#76b7d2"]};
   labels = {"機能パターン (明)", "機能パターン (暗)", "本文 (固定)", "従属ビット (誤り訂正ぶん)", "自由 (ライフゲーム)", "上書き (誤り訂正に頼る)", "残余ビット (自由)", "堀 (常に白)"};
   If[! (MatrixQ[moat] && Dimensions[moat] === Dimensions[reg]), moat = 0 reg];
   show = If[Max[moat] > 0, Range[3, 8], Range[3, 7]];
   Legended[
    ArrayPlot[MapThread[Which[#3 == 1, 7, #1 == 0, #2, True, #1 + 1] &, {reg, fr, moat}, 2], opts, ColorRules -> Thread[Range[0, 7] -> cols], Frame -> False,
     Mesh -> All, MeshStyle -> GrayLevel[0.85], ImageSize -> 420],
    SwatchLegend[cols[[show]], labels[[show]]]]];
LifeQRRegionPlot[text_String, opts___Rule] := With[{obj = LifeQR[text, "Frames" -> 1, "Initial" -> "Empty", Sequence @@ FilterRules[{opts}, Options[LifeQR]]]},
   If[Head[obj] === LifeQRObject, LifeQRRegionPlot[obj, Sequence @@ FilterRules[{opts}, Options[Graphics]]], $Failed]];

End[];
EndPackage[];

Print[Style["LifeQR パッケージがロードされました。", Bold]];
Print["
  LifeQRExport[file, text, opts]  → 生きた QR コードを GIF アニメーションとして書き出す
  LifeQR[text, opts]              → コマ列を作る (LifeQRObject)
  LifeQRAnimate[obj]              → ノートブック上で再生する
  LifeQRVerify[obj]               → 全コマが読み取れるか調べる
  LifeQRRegionPlot[obj]           → 本文・従属ビット・自由な場所の色分け
  LifeQREmbed[text, target]       → 好きな絵やコマ列を描き込む
  LifeQRPattern[]                 → パターン名の一覧

  アイデアの出典: 「生きたQRコード」の作り方 (暗い夜も KURAI YOMO)
                  https://www.youtube.com/watch?v=_vS6YF0wZZo
"];
