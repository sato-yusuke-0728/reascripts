-- @description Progression Audition - コード進行試聴ツール
-- @version 1.3.0
-- @changelog v1.3.0: 転調・借用系を7種追加（全161種） / v1.2.0: ボイシング機能を追加 / v1.1.1: 作成するMIDIアイテムのループソースをOFFに変更 / v1.1.0: 154種に増量、Spaceで再生/停止トグル対応
-- 大量のコード進行例を、キー/カテゴリ/雰囲気/用途で絞り込んで次々試聴できるツール。
-- 試聴は「選択中トラック」にMIDIアイテムを書き出してループ再生する方式。
-- 気に入った進行は「残す」でそのまま制作に使える。
-- 依存拡張なし（REAPER標準のgfxのみ）。Scalerに飽きたときの発想の種に。

local r = reaper

-- ==== progression library (generated from progressions.json) ====
local PROGRESSIONS = {
  { name = "王道進行", cat = "定番・王道", mood = {"明るい","力強い"}, use = {"サビ"}, desc = "J-POPの黄金パターン。IV→V→iii→viの泣きと勢い", major = {{3,""},{4,""},{2,"m"},{5,"m"}}, minor = {{5,""},{6,""},{4,"m"},{0,"m"}} },
  { name = "小室進行", cat = "定番・王道", mood = {"疾走感","ノスタルジック"}, use = {"サビ","ループ全体"}, desc = "90年代J-POPの象徴。viから始まる疾走ループ", major = {{5,"m"},{3,""},{4,""},{0,""}}, minor = {{0,"m"},{5,""},{6,""},{2,""}} },
  { name = "カノン進行", cat = "定番・王道", mood = {"明るい","壮大"}, use = {"サビ","ループ全体"}, desc = "パッヘルベルのカノン。下降ベースラインが心地いい", major = {{0,""},{4,""},{5,"m"},{2,"m"},{3,""},{0,""},{3,""},{4,""}}, minor = {{0,"m"},{4,""},{5,""},{2,""},{3,"m"},{0,"m"},{3,"m"},{4,""}} },
  { name = "4コード・ポップ", cat = "定番・王道", mood = {"明るい","力強い"}, use = {"サビ","ループ全体"}, desc = "I→V→vi→IV。洋楽ポップスの最定番4コード", major = {{0,""},{4,""},{5,"m"},{3,""}}, minor = {{0,"m"},{6,""},{5,""},{3,"m"}} },
  { name = "哀愁ポップ", cat = "定番・王道", mood = {"切ない","疾走感"}, use = {"サビ","ループ全体"}, desc = "vi→IV→I→V。EDMでも定番の哀愁ループ", major = {{5,"m"},{3,""},{0,""},{4,""}}, minor = {{0,"m"},{5,""},{2,""},{6,""}} },
  { name = "50sプログレッション", cat = "定番・王道", mood = {"ノスタルジック","甘い"}, use = {"Aメロ","ループ全体"}, desc = "I→vi→IV→V。オールディーズの定番循環", major = {{0,""},{5,"m"},{3,""},{4,""}}, minor = {{0,"m"},{5,""},{3,"m"},{4,""}} },
  { name = "ドゥーワップ循環", cat = "定番・王道", mood = {"ノスタルジック","甘い"}, use = {"Aメロ"}, desc = "I→vi→ii→V。コーラスものに合う循環", major = {{0,""},{5,"m"},{1,"m"},{4,""}}, minor = {{0,"m7"},{1,"ø7"},{4,"7"},{0,"m7"}} },
  { name = "ケイデンス・ループ", cat = "定番・王道", mood = {"明るい"}, use = {"イントロ","アウトロ"}, desc = "IV→V→Iの解決感をそのままループに", major = {{3,""},{4,""},{0,""}}, minor = {{3,"m"},{4,""},{0,"m"}} },
  { name = "レトロポップ", cat = "定番・王道", mood = {"明るい","ノスタルジック"}, use = {"Aメロ","サビ"}, desc = "I→IV→vi→V。少し古めかしいポップ感", major = {{0,""},{3,""},{5,"m"},{4,""}} },
  { name = "上昇ポップ", cat = "定番・王道", mood = {"明るい","力強い"}, use = {"サビ前","間奏"}, desc = "I→iii→IV→V。だんだん持ち上がる構成", major = {{0,""},{2,"m"},{3,""},{4,""}} },
  { name = "哀愁ループV", cat = "定番・王道", mood = {"切ない"}, use = {"Aメロ","ループ全体"}, desc = "vi→V→IV→V。解決しないまま揺れる哀愁", major = {{5,"m"},{4,""},{3,""},{4,""}}, minor = {{0,"m"},{6,""},{5,""},{6,""}} },
  { name = "カントリー・ホーム", cat = "定番・王道", mood = {"明るい","ノスタルジック"}, use = {"Aメロ"}, desc = "I→V→IV→I。故郷感のある素朴な循環", major = {{0,""},{4,""},{3,""},{0,""}}, minor = {{0,"m"},{4,""},{3,"m"},{0,"m"}} },
  { name = "ポップii-V-I", cat = "定番・王道", mood = {"クール","明るい"}, use = {"間奏","アウトロ"}, desc = "ii→V→I。ポップスでも使える万能ケイデンス", major = {{1,"m7"},{4,"7"},{0,"△7"}}, minor = {{1,"ø7"},{4,"7"},{0,"m7"}} },
  { name = "シンプル循環", cat = "定番・王道", mood = {"明るい"}, use = {"イントロ","Aメロ"}, desc = "I→IV→I→V。最小構成の王道循環", major = {{0,""},{3,""},{0,""},{4,""}} },
  { name = "ジャズ・ポップ循環", cat = "定番・王道", mood = {"クール","甘い"}, use = {"Aメロ","間奏"}, desc = "vi→ii→V→I。7thで回すと一気に都会的", major = {{5,"m7"},{1,"m7"},{4,"7"},{0,"△7"}} },
  { name = "下降ライン・バラード", cat = "定番・王道", mood = {"切ない","甘い"}, use = {"Aメロ"}, desc = "IV△7→iii7→ii7→I△7。ベースが階段を下りる", major = {{3,"△7"},{2,"m7"},{1,"m7"},{0,"△7"}} },
  { name = "アクセル・ループ", cat = "定番・王道", mood = {"疾走感","力強い"}, use = {"サビ","ループ全体"}, desc = "トニックから一気に駆け抜けるアクセル全開ループ", major = {{0,""},{5,"m"},{4,""},{3,""}}, minor = {{0,"m"},{5,""},{6,""},{4,"m"}} },
  { name = "丸サ進行", cat = "J-POP・アニソン", mood = {"クール","甘い"}, use = {"Aメロ","サビ"}, desc = "I△7→III7→vi。Just The Two Of Us系のお洒落コード", major = {{0,"△7"},{2,"7"},{5,"m7"},{2,"7"}}, minor = {{0,"m7"},{2,"7"},{5,"m7"},{2,"7"}} },
  { name = "泣きの王道（7th版）", cat = "J-POP・アニソン", mood = {"切ない","壮大"}, use = {"サビ"}, desc = "王道進行を全部7thにした、泣きの強い版", major = {{3,"△7"},{4,"7"},{2,"m7"},{5,"m7"}} },
  { name = "疾走アニソン", cat = "J-POP・アニソン", mood = {"疾走感","力強い"}, use = {"サビ","ループ全体"}, desc = "i→VI→VII→V。アニソンサビの疾走パターン", minor = {{0,"m"},{5,""},{6,""},{4,""}} },
  { name = "夕焼けループ", cat = "J-POP・アニソン", mood = {"切ない","ノスタルジック"}, use = {"イントロ","アウトロ"}, desc = "IV→V→vi。夕暮れ感のある3コード", major = {{3,""},{4,""},{5,"m"}} },
  { name = "カノン短縮", cat = "J-POP・アニソン", mood = {"明るい","壮大"}, use = {"サビ"}, desc = "I→V→vi→iii→IV。カノンの前半だけを凝縮", major = {{0,""},{4,""},{5,"m"},{2,"m"},{3,""}} },
  { name = "ボカロ・マイナー", cat = "J-POP・アニソン", mood = {"ダーク","疾走感"}, use = {"サビ","ループ全体"}, desc = "i→VII→VI→VII。ボカロ曲に多い往復マイナー", minor = {{0,"m"},{6,""},{5,""},{6,""}} },
  { name = "エモJ-POP", cat = "J-POP・アニソン", mood = {"切ない","明るい"}, use = {"サビ"}, desc = "I→iii→vi→IV。エモーショナルなJ-POP系", major = {{0,""},{2,"m"},{5,"m"},{3,""}} },
  { name = "サビ前上昇", cat = "J-POP・アニソン", mood = {"力強い","疾走感"}, use = {"サビ前"}, desc = "ii→iii→IV→V。サビに向けて階段を駆け上がる", major = {{1,"m"},{2,"m"},{3,""},{4,""}} },
  { name = "和風マイナー", cat = "J-POP・アニソン", mood = {"神秘的","切ない"}, use = {"Aメロ","ループ全体"}, desc = "i→VII→VI→iv。和の物悲しさが出る", minor = {{0,"m"},{6,""},{5,""},{3,"m"}} },
  { name = "シティポップ循環", cat = "J-POP・アニソン", mood = {"クール","ノスタルジック"}, use = {"Aメロ","ループ全体"}, desc = "ii7→V7→I△7→I7。シティポップの循環にI7のスパイス", major = {{1,"m7"},{4,"7"},{0,"△7"},{0,"7"}} },
  { name = "丸サ短縮", cat = "J-POP・アニソン", mood = {"クール","甘い"}, use = {"イントロ","間奏"}, desc = "I△7→III7→vi。丸サの美味しいところだけ", major = {{0,"△7"},{2,"7"},{5,"m7"}} },
  { name = "キラキラポップ", cat = "J-POP・アニソン", mood = {"明るい","甘い"}, use = {"サビ"}, desc = "I→V→iii→vi。キラキラした王道系の並び", major = {{0,""},{4,""},{2,"m"},{5,"m"}} },
  { name = "ビッグルーム定番", cat = "EDM・ダンス", mood = {"壮大","力強い"}, use = {"サビ","ループ全体"}, desc = "i→VI→III→VII。フェス系EDMの王道マイナー", major = {{5,"m"},{3,""},{0,""},{4,""}}, minor = {{0,"m"},{5,""},{2,""},{6,""}} },
  { name = "プログレッシブ・ハウス", cat = "EDM・ダンス", mood = {"浮遊感","壮大"}, use = {"ループ全体","サビ"}, desc = "add9で広がるI→V→vi→IV。プログレ特有の浮遊感", major = {{0,"add9"},{4,"add9"},{5,"madd9"},{3,"add9"}} },
  { name = "トランス上昇", cat = "EDM・ダンス", mood = {"浮遊感","疾走感"}, use = {"ループ全体"}, desc = "vi→IV→I→Vのadd9版。トランスの上昇感", major = {{5,"madd9"},{3,"add9"},{0,"add9"},{4,"add9"}} },
  { name = "フューチャーベース", cat = "EDM・ダンス", mood = {"明るい","甘い"}, use = {"サビ"}, desc = "7thで柔らかくしたI→V→vi→IV。フューチャーベース系", major = {{0,"△7"},{4,"7"},{5,"m7"},{3,"△7"}} },
  { name = "ダークEDM", cat = "EDM・ダンス", mood = {"ダーク","力強い"}, use = {"ループ全体"}, desc = "i→i→VI→VII。トニックを溜めてから放つ", minor = {{0,"m"},{0,"m"},{5,""},{6,""}} },
  { name = "ハードスタイル", cat = "EDM・ダンス", mood = {"ダーク","疾走感"}, use = {"ループ全体"}, desc = "i→VII→i→VI。ハードスタイルの荒い往復", minor = {{0,"m"},{6,""},{0,"m"},{5,""}} },
  { name = "ドラムンベース", cat = "EDM・ダンス", mood = {"疾走感","クール"}, use = {"ループ全体"}, desc = "i→III→VII→VI。DnBの流れるようなマイナー", minor = {{0,"m"},{2,""},{6,""},{5,""}} },
  { name = "ハウス・ピアノ", cat = "EDM・ダンス", mood = {"クール","明るい"}, use = {"ループ全体"}, desc = "i7中心のハウスピアノ向け循環", minor = {{0,"m7"},{0,"m7"},{5,"△7"},{6,"7"}} },
  { name = "ディープ・テクノ", cat = "EDM・ダンス", mood = {"ダーク","クール"}, use = {"ループ全体"}, desc = "i→iv→VII→III。ディープで催眠的な循環", minor = {{0,"m"},{3,"m"},{6,""},{2,""}} },
  { name = "エレクトロ・ポップ", cat = "EDM・ダンス", mood = {"明るい","力強い"}, use = {"サビ"}, desc = "vi→vi→IV→V。溜めてから上げるエレクトロ系", major = {{5,"m"},{5,"m"},{3,""},{4,""}} },
  { name = "トロピカル", cat = "EDM・ダンス", mood = {"明るい","甘い"}, use = {"サビ","ループ全体"}, desc = "I→IV→V→vi。南国感のある明るい並び", major = {{0,""},{3,""},{4,""},{5,"m"}} },
  { name = "メロディック・ダブステップ", cat = "EDM・ダンス", mood = {"壮大","切ない"}, use = {"サビ"}, desc = "VI→VII→i→III。メロダブの叙情的な上昇", minor = {{5,""},{6,""},{0,"m"},{2,""}} },
  { name = "ロック定番3コード", cat = "ロック", mood = {"力強い","明るい"}, use = {"ループ全体","サビ"}, desc = "I→IV→V。ロックの最小単位", major = {{0,""},{3,""},{4,""}}, minor = {{0,"m"},{3,"m"},{4,""}} },
  { name = "パンク・パワー", cat = "ロック", mood = {"疾走感","力強い"}, use = {"ループ全体"}, desc = "I→V→vi→IVをパワーコードで。パンクの疾走感", major = {{0,"5"},{4,"5"},{5,"5"},{3,"5"}} },
  { name = "グランジ", cat = "ロック", mood = {"ダーク","力強い"}, use = {"ループ全体"}, desc = "I→♭III→♭VII→IVをパワーコードで。グランジの重さ", major = {{0,"5"},{2,"5",-1},{6,"5",-1},{3,"5"}} },
  { name = "オルタナ・パワー", cat = "ロック", mood = {"切ない","力強い"}, use = {"サビ"}, desc = "vi→IV→I→Vのパワーコード版。オルタナの哀愁", major = {{5,"5"},{3,"5"},{0,"5"},{4,"5"}} },
  { name = "メタル・フリジアン", cat = "ロック", mood = {"ダーク","緊張感"}, use = {"ループ全体"}, desc = "i→♭II→i→♭VII。メタルの不穏な半音", minor = {{0,"5"},{1,"5",-1},{0,"5"},{6,"5",-1}} },
  { name = "ハードロック", cat = "ロック", mood = {"力強い","クール"}, use = {"ループ全体"}, desc = "I→♭VII→IV。70年代ハードロックの匂い", major = {{0,""},{6,"",-1},{3,""}} },
  { name = "インディー・借用", cat = "ロック", mood = {"切ない","ノスタルジック"}, use = {"Aメロ"}, desc = "I→iii→IV→iv。最後の借用ivが効くインディー系", major = {{0,""},{2,"m"},{3,""},{3,"m"}} },
  { name = "エモロック", cat = "ロック", mood = {"切ない","疾走感"}, use = {"サビ"}, desc = "i→III→iv→VII。エモロックの叙情マイナー", minor = {{0,"m"},{2,""},{3,"m"},{6,""}} },
  { name = "ブリティッシュ・借用", cat = "ロック", mood = {"壮大","切ない"}, use = {"サビ"}, desc = "I→V→♭VI→♭III。借用コードで広がるブリティッシュ感", major = {{0,""},{4,""},{5,"",-1},{2,"",-1}} },
  { name = "パワーポップ", cat = "ロック", mood = {"明るい","力強い"}, use = {"サビ"}, desc = "I→V→IV→V。パワーポップの直球な並び", major = {{0,""},{4,""},{3,""},{4,""}} },
  { name = "ジャズii-V-I（9th）", cat = "ジャズ・フュージョン", mood = {"クール","甘い"}, use = {"間奏","アウトロ"}, desc = "9thまで伸ばしたii→V→I。ジャズの基本形", major = {{1,"m9"},{4,"9"},{0,"△9"}}, minor = {{1,"ø7"},{4,"7"},{0,"m9"}} },
  { name = "ジャズ循環", cat = "ジャズ・フュージョン", mood = {"クール"}, use = {"ループ全体","間奏"}, desc = "I△7→vi7→ii7→V7。ジャズの循環コード", major = {{0,"△7"},{5,"m7"},{1,"m7"},{4,"7"}}, minor = {{0,"m7"},{5,"△7"},{1,"ø7"},{4,"7"}} },
  { name = "3-6-2-5", cat = "ジャズ・フュージョン", mood = {"クール","疾走感"}, use = {"間奏","アウトロ"}, desc = "iii→VI→ii→V。ドミナントチェーンの入り口", major = {{2,"m7"},{5,"7"},{1,"m7"},{4,"7"}} },
  { name = "バックドア進行", cat = "ジャズ・フュージョン", mood = {"クール","神秘的"}, use = {"アウトロ","間奏"}, desc = "iv7→♭VII7→I△7。裏口から帰るお洒落な解決", major = {{3,"m7"},{6,"7",-1},{0,"△7"}} },
  { name = "ライン・クリシェ（メジャー）", cat = "ジャズ・フュージョン", mood = {"ノスタルジック","甘い"}, use = {"Aメロ"}, desc = "I→I△7→I7→IV。内声が半音で動く定番", major = {{0,""},{0,"△7"},{0,"7"},{3,""}} },
  { name = "ライン・クリシェ（マイナー）", cat = "ジャズ・フュージョン", mood = {"切ない","ダーク"}, use = {"Aメロ","イントロ"}, desc = "i→i△7→i7→i6。マイナーの内声クリシェ", minor = {{0,"m"},{0,"m△7"},{0,"m7"},{0,"m6"}} },
  { name = "モーダル・ジャズ", cat = "ジャズ・フュージョン", mood = {"クール","神秘的"}, use = {"ループ全体","間奏"}, desc = "i7→IV7。ドリアンの浮遊する2コード（So What系）", minor = {{0,"m7"},{3,"7"},{0,"m7"},{3,"7"}} },
  { name = "フュージョン・シフト", cat = "ジャズ・フュージョン", mood = {"浮遊感","クール"}, use = {"Aメロ","間奏"}, desc = "I△9→♭III△9→IV△9→V9。半音上の世界に滑る", major = {{0,"△9"},{2,"△9",-1},{3,"△9"},{4,"9"}} },
  { name = "ボサノバ循環", cat = "ジャズ・フュージョン", mood = {"甘い","ノスタルジック"}, use = {"Aメロ","ループ全体"}, desc = "I△7→II7→ii7→V7。ボサの揺れる循環", major = {{0,"△7"},{1,"7"},{1,"m7"},{4,"7"}} },
  { name = "マイナー・ジャズ", cat = "ジャズ・フュージョン", mood = {"ダーク","クール"}, use = {"ループ全体"}, desc = "i7→iv7→i7→V7。マイナージャズの基本循環", minor = {{0,"m7"},{3,"m7"},{0,"m7"},{4,"7"}} },
  { name = "スムース・ジャズ", cat = "ジャズ・フュージョン", mood = {"甘い","浮遊感"}, use = {"Aメロ"}, desc = "全部9thのvi→ii→V→I。スムースで甘い", major = {{5,"m9"},{1,"m9"},{4,"9"},{0,"△9"}} },
  { name = "ラテン・ジャズ", cat = "ジャズ・フュージョン", mood = {"力強い","疾走感"}, use = {"ループ全体"}, desc = "i→iv→V→V。ラテンの熱いマイナー", minor = {{0,"m"},{3,"m"},{4,""},{4,""}} },
  { name = "12バーブルース", cat = "ブルース・ファンク", mood = {"クール","ノスタルジック"}, use = {"ループ全体","間奏"}, desc = "全部7thの12小節ブルース。ロックの源流", major = {{0,"7"},{3,"7"},{0,"7"},{0,"7"},{3,"7"},{3,"7"},{0,"7"},{0,"7"},{4,"7"},{3,"7"},{0,"7"},{4,"7"}} },
  { name = "マイナーブルース", cat = "ブルース・ファンク", mood = {"ダーク","クール"}, use = {"ループ全体","間奏"}, desc = "マイナー版12小節ブルース", minor = {{0,"m7"},{0,"m7"},{0,"m7"},{0,"m7"},{3,"m7"},{3,"m7"},{0,"m7"},{0,"m7"},{4,"7"},{3,"m7"},{0,"m7"},{4,"7"}} },
  { name = "ファンク・グルーヴ", cat = "ブルース・ファンク", mood = {"クール","力強い"}, use = {"ループ全体"}, desc = "i7を溜めてIV7で弾けるファンクの型", minor = {{0,"m7"},{0,"m7"},{0,"m7"},{3,"7"}} },
  { name = "ソウル・バラード", cat = "ブルース・ファンク", mood = {"甘い","切ない"}, use = {"Aメロ"}, desc = "I△7→iii7→IV△7→V7。ソウルフルな7th循環", major = {{0,"△7"},{2,"m7"},{3,"△7"},{4,"7"}} },
  { name = "ゴスペル上昇", cat = "ブルース・ファンク", mood = {"壮大","明るい"}, use = {"サビ","アウトロ"}, desc = "I→IV→I→ii→V。ゴスペルの高揚する締め", major = {{0,""},{3,""},{0,""},{1,"m7"},{4,"7"}} },
  { name = "ネオソウル", cat = "ブルース・ファンク", mood = {"甘い","浮遊感"}, use = {"Aメロ","ループ全体"}, desc = "全部9thのvi→ii→iii→IV。ネオソウルのまろやかさ", major = {{5,"m9"},{1,"m9"},{2,"m9"},{3,"△9"}} },
  { name = "モータウン上昇", cat = "ブルース・ファンク", mood = {"明るい","ノスタルジック"}, use = {"サビ"}, desc = "I→ii→iii→IV。まっすぐ階段を上がるモータウン感", major = {{0,""},{1,"m"},{2,"m"},{3,""}} },
  { name = "クイックチェンジ・ブルース", cat = "ブルース・ファンク", mood = {"クール","疾走感"}, use = {"ループ全体"}, desc = "I7→IV7→I7→V7。2小節目でIVに行くブルース変形", major = {{0,"7"},{3,"7"},{0,"7"},{4,"7"}} },
  { name = "壮大バラード", cat = "バラード・感動", mood = {"壮大","切ない"}, use = {"サビ"}, desc = "IV△7から始まる7コードの壮大なバラード進行", major = {{3,"△7"},{4,"7"},{2,"m7"},{5,"m7"},{1,"m7"},{4,"7"},{0,"△7"}} },
  { name = "ピアノバラード", cat = "バラード・感動", mood = {"切ない","甘い"}, use = {"Aメロ","サビ"}, desc = "I→V→IV→V→vi。ピアノバラードの素直な流れ", major = {{0,""},{4,""},{3,""},{4,""},{5,"m"}} },
  { name = "卒業ソング", cat = "バラード・感動", mood = {"ノスタルジック","明るい"}, use = {"サビ"}, desc = "vi→IV→V→Iのadd9版。卒業・旅立ちの空気", major = {{5,"madd9"},{3,"add9"},{4,"add9"},{0,"add9"}} },
  { name = "映画バラード", cat = "バラード・感動", mood = {"壮大","切ない"}, use = {"サビ"}, desc = "I→iii→♭VI→IV。借用♭VIで映画的に広がる", major = {{0,""},{2,"m"},{5,"",-1},{3,""}} },
  { name = "ストリングス・マイナー", cat = "バラード・感動", mood = {"切ない","壮大"}, use = {"Aメロ","サビ"}, desc = "i→III→VII→iv。ストリングスが映える叙情マイナー", minor = {{0,"m"},{2,""},{6,""},{3,"m"}} },
  { name = "アコースティック・バラード", cat = "バラード・感動", mood = {"甘い","ノスタルジック"}, use = {"Aメロ"}, desc = "I→IV→vi→V。アコギの素朴なバラード", major = {{0,""},{3,""},{5,"m"},{4,""}} },
  { name = "70年代バラード", cat = "バラード・感動", mood = {"ノスタルジック","甘い"}, use = {"Aメロ"}, desc = "I△7→iii7→IV△7→iv7。最後の借用iv7が泣かせる", major = {{0,"△7"},{2,"m7"},{3,"△7"},{3,"m7"}} },
  { name = "希望のループ", cat = "バラード・感動", mood = {"明るい","壮大"}, use = {"サビ","アウトロ"}, desc = "IV→I→V→vi。前向きに開ける並び", major = {{3,""},{0,""},{4,""},{5,"m"}} },
  { name = "転調サビ風", cat = "バラード・感動", mood = {"壮大","力強い"}, use = {"サビ"}, desc = "ii→V→I→III7。転調してきたような高揚感", major = {{1,"m7"},{4,"7"},{0,"△7"},{2,"7"}} },
  { name = "懐かしい並び", cat = "バラード・感動", mood = {"ノスタルジック","切ない"}, use = {"Aメロ"}, desc = "vi→iii→IV→I。懐かしさの漂う循環", major = {{5,"m"},{2,"m"},{3,""},{0,""}} },
  { name = "アンダルシアン・カデンツ", cat = "ダーク・緊張感", mood = {"ダーク","神秘的"}, use = {"ループ全体","間奏"}, desc = "i→VII→VI→V。フラメンコ由来の下降カデンツ", major = {{5,"m"},{4,""},{3,""},{2,""}}, minor = {{0,"m"},{6,""},{5,""},{4,""}} },
  { name = "フリジアン・ループ", cat = "ダーク・緊張感", mood = {"ダーク","緊張感"}, use = {"ループ全体"}, desc = "i→♭IIの往復。フリジアンの半音の不穏さ", minor = {{0,"m"},{1,"",-1},{0,"m"},{1,"",-1}} },
  { name = "ホラー・不穏", cat = "ダーク・緊張感", mood = {"ダーク","緊張感"}, use = {"イントロ","間奏"}, desc = "i→♭Vdim→i→♭VII dim。三全音の気持ち悪さ", minor = {{0,"m"},{3,"dim",1},{0,"m"},{6,"dim",-1}} },
  { name = "サスペンス", cat = "ダーク・緊張感", mood = {"緊張感","ダーク"}, use = {"イントロ","間奏"}, desc = "i→V→i→♭II。サスペンス映画の緊張感", minor = {{0,"m"},{4,""},{0,"m"},{1,"",-1}} },
  { name = "ダークシンセウェーブ", cat = "ダーク・緊張感", mood = {"ダーク","クール"}, use = {"ループ全体"}, desc = "i→VII→III→VI。シンセウェーブの冷たい夜", minor = {{0,"m"},{6,""},{2,""},{5,""}} },
  { name = "重厚パワー", cat = "ダーク・緊張感", mood = {"ダーク","力強い"}, use = {"ループ全体"}, desc = "i→i→VII→VIをパワーコードで。重厚な溜め", minor = {{0,"5"},{0,"5"},{6,"5"},{5,"5"}} },
  { name = "悪役のテーマ", cat = "ダーク・緊張感", mood = {"ダーク","壮大"}, use = {"イントロ","間奏"}, desc = "i→iv→♭II→V。悪役登場の不穏な荘厳さ", minor = {{0,"m"},{3,"m"},{1,"",-1},{4,""}} },
  { name = "暗黒下降", cat = "ダーク・緊張感", mood = {"ダーク","切ない"}, use = {"ループ全体"}, desc = "i→VII→VI→v。解決せず沈んでいく下降", minor = {{0,"m"},{6,""},{5,""},{4,"m"}} },
  { name = "ミステリー", cat = "ダーク・緊張感", mood = {"神秘的","緊張感"}, use = {"イントロ","Aメロ"}, desc = "iø7→♭II△7→iø7→V7。探偵もののような謎めき", minor = {{0,"ø7"},{1,"△7",-1},{0,"ø7"},{4,"7"}} },
  { name = "終末感", cat = "ダーク・緊張感", mood = {"ダーク","壮大"}, use = {"サビ","アウトロ"}, desc = "VI→VII→i→i。世界の終わりのような溜めと着地", minor = {{5,""},{6,""},{0,"m"},{0,"m"}} },
  { name = "スターライト・フロート", cat = "浮遊・ドリーミー", mood = {"浮遊感","神秘的"}, use = {"イントロ","Aメロ"}, desc = "7thの連なりで星空を漂うような、きらめく浮遊感", major = {{0,"△7"},{3,"△7"},{5,"m7"},{1,"m7"}}, minor = {{0,"m7"},{2,"△7"},{5,"△7"},{3,"m7"}} },
  { name = "ドリームポップ", cat = "浮遊・ドリーミー", mood = {"浮遊感","甘い"}, use = {"Aメロ","サビ"}, desc = "全部9thのI→iii→IV→V。夢の中みたいな柔らかさ", major = {{0,"△9"},{2,"m9"},{3,"△9"},{4,"9"}} },
  { name = "シューゲイザー", cat = "浮遊・ドリーミー", mood = {"浮遊感","ノスタルジック"}, use = {"ループ全体"}, desc = "I add9→IV add9の往復。音の壁に沈む", major = {{0,"add9"},{3,"add9"},{0,"add9"},{3,"add9"}} },
  { name = "アンビエント・ミニマル", cat = "浮遊・ドリーミー", mood = {"浮遊感","神秘的"}, use = {"イントロ","ループ全体"}, desc = "vi add9→IV add9。2コードだけの静かな浮遊", major = {{5,"madd9"},{3,"add9"}} },
  { name = "スペーシー", cat = "浮遊・ドリーミー", mood = {"浮遊感","神秘的"}, use = {"イントロ","間奏"}, desc = "I△7→♭III△7→♭VI△7→♭VII7。宇宙を漂う借用メジャー群", major = {{0,"△7"},{2,"△7",-1},{5,"△7",-1},{6,"7",-1}} },
  { name = "海の浮遊", cat = "浮遊・ドリーミー", mood = {"浮遊感","切ない"}, use = {"Aメロ"}, desc = "全部9thのマイナー循環。海の底みたいな深さ", minor = {{0,"m9"},{2,"△9"},{6,"9"},{5,"△9"}} },
  { name = "夢の階段", cat = "浮遊・ドリーミー", mood = {"浮遊感","明るい"}, use = {"イントロ","Aメロ"}, desc = "I→ii→iii→IVを全部add9で。夢の中の階段", major = {{0,"add9"},{1,"madd9"},{2,"madd9"},{3,"add9"}} },
  { name = "ポストロック", cat = "浮遊・ドリーミー", mood = {"壮大","切ない"}, use = {"ループ全体"}, desc = "vi→IV→I→iii。ポストロックの静かな高揚", major = {{5,"m"},{3,""},{0,""},{2,"m"}} },
  { name = "星空の下降", cat = "浮遊・ドリーミー", mood = {"浮遊感","切ない"}, use = {"アウトロ","間奏"}, desc = "IV△9→iii9→ii9→I△9。9thで下りてくる星空", major = {{3,"△9"},{2,"m9"},{1,"m9"},{0,"△9"}} },
  { name = "ゆらぎマイナー", cat = "浮遊・ドリーミー", mood = {"浮遊感","ダーク"}, use = {"ループ全体"}, desc = "add9のマイナー往復。ゆらゆら揺れる暗さ", minor = {{0,"madd9"},{6,"add9"},{5,"add9"},{6,"add9"}} },
  { name = "冒険の始まり", cat = "劇伴・壮大", mood = {"壮大","明るい"}, use = {"イントロ","サビ"}, desc = "I→IV→vi→V。RPGの旅立ちみたいな開け方", major = {{0,""},{3,""},{5,"m"},{4,""}} },
  { name = "英雄譚", cat = "劇伴・壮大", mood = {"壮大","力強い"}, use = {"サビ"}, desc = "VI→VII→i→V。英雄が立ち上がる上昇", minor = {{5,""},{6,""},{0,"m"},{4,""}} },
  { name = "悲劇のテーマ", cat = "劇伴・壮大", mood = {"切ない","ダーク"}, use = {"Aメロ","間奏"}, desc = "i→♭II→III→iv。悲劇の予感がする並び", minor = {{0,"m"},{1,"",-1},{2,""},{3,"m"}} },
  { name = "戦闘・バトル", cat = "劇伴・壮大", mood = {"緊張感","力強い"}, use = {"ループ全体"}, desc = "i→VIIをパワーコードで往復。戦闘BGMの緊迫", minor = {{0,"5"},{6,"5"},{0,"5"},{6,"5"}} },
  { name = "宮廷・王宮", cat = "劇伴・壮大", mood = {"壮大","ノスタルジック"}, use = {"イントロ","Aメロ"}, desc = "I→V→IV→vi。王宮の荘厳な空気", major = {{0,""},{4,""},{3,""},{5,"m"}} },
  { name = "旅立ちの朝", cat = "劇伴・壮大", mood = {"明るい","壮大"}, use = {"イントロ","アウトロ"}, desc = "IV→V→I→vi。朝の光と旅立ち", major = {{3,""},{4,""},{0,""},{5,"m"}} },
  { name = "神秘の森", cat = "劇伴・壮大", mood = {"神秘的","浮遊感"}, use = {"Aメロ","ループ全体"}, desc = "i→III→iv→VI。森の奥の神秘的な空気", minor = {{0,"m"},{2,""},{3,"m"},{5,""}} },
  { name = "クライマックス上昇", cat = "劇伴・壮大", mood = {"壮大","力強い"}, use = {"サビ","アウトロ"}, desc = "iv→VI→VII→i。クライマックスに向かう上昇", minor = {{3,"m"},{5,""},{6,""},{0,"m"}} },
  { name = "ドリアン・グルーヴ", cat = "モード系", mood = {"クール","浮遊感"}, use = {"ループ全体"}, desc = "i9→IV9のドリアン。グルーヴィーな浮遊感", minor = {{0,"m9"},{3,"9"},{0,"m9"},{6,"9"}} },
  { name = "ミクソリディアン・ロック", cat = "モード系", mood = {"力強い","明るい"}, use = {"ループ全体"}, desc = "I7→♭VII→IV。ミクソリディアンの土臭いロック", major = {{0,"7"},{6,"",-1},{3,""}} },
  { name = "リディアン浮遊", cat = "モード系", mood = {"浮遊感","神秘的"}, use = {"イントロ","Aメロ"}, desc = "I△7→II△7。リディアンの#4が作る浮遊感", major = {{0,"△7"},{1,"△7"},{5,"m9"},{1,"△7"}} },
  { name = "フリジアン・ドミナント", cat = "モード系", mood = {"ダーク","神秘的"}, use = {"ループ全体","間奏"}, desc = "I7→♭II。スパニッシュな情熱と不穏さ", major = {{0,"7"},{1,"",-1},{0,"7"},{1,"",-1}} },
  { name = "エオリアン・バラード", cat = "モード系", mood = {"切ない"}, use = {"Aメロ"}, desc = "i→VII→iv→i。エオリアンの物悲しいバラード", minor = {{0,"m"},{6,""},{3,"m"},{0,"m"}} },
  { name = "イオニアン・セカンダリー", cat = "モード系", mood = {"明るい","クール"}, use = {"Aメロ","間奏"}, desc = "I△7→iii7→vi7→II7。セカンダリードミナントの彩り", major = {{0,"△7"},{2,"m7"},{5,"m7"},{1,"7"}} },
  { name = "ロクリアン・エコー", cat = "モード系", mood = {"神秘的","緊張感"}, use = {"イントロ","間奏"}, desc = "iø7→♭II→iø7→VI。ロクリアンの不安定な残響", minor = {{0,"ø7"},{1,"",-1},{0,"ø7"},{5,""}} },
  { name = "モーダル・インターチェンジ", cat = "モード系", mood = {"切ない","クール"}, use = {"Aメロ","サビ"}, desc = "I△7→iv7→I△7。同主調からの借り物で陰る", major = {{0,"△7"},{3,"m7"},{0,"△7"}} },
  { name = "ドリアン上昇", cat = "モード系", mood = {"明るい","疾走感"}, use = {"ループ全体"}, desc = "i→ii→III→IV。ドリアンの明るいマイナー上昇（iiはマイナー扱い）", minor = {{0,"m"},{1,"m"},{2,""},{3,""}} },
  { name = "混合モード・マイナー", cat = "モード系", mood = {"クール","切ない"}, use = {"ループ全体"}, desc = "i→VII→IV→i。IVのメジャーがドリアンの光を差す", minor = {{0,"m"},{6,""},{3,""},{0,"m"}} },
  { name = "旅のテーマ", cat = "ファンタジー・RPG", mood = {"壮大","明るい"}, use = {"サビ","ループ全体"}, desc = "8小節。I→IV→ii→V→vi→iii→IV→V、RPGの旅のテーマみたいな王道の広がり", major = {{0,""},{3,""},{1,"m"},{4,""},{5,"m"},{2,"m"},{3,""},{4,""}} },
  { name = "王道ファンタジー", cat = "ファンタジー・RPG", mood = {"壮大","切ない"}, use = {"サビ"}, desc = "8小節。王道進行からii→V→Iへ帰る、物語のクライマックス向き", major = {{3,""},{4,""},{2,"m"},{5,"m"},{1,"m"},{4,""},{0,""},{5,"m"}} },
  { name = "精霊の森", cat = "ファンタジー・RPG", mood = {"神秘的","浮遊感"}, use = {"Aメロ","ループ全体"}, desc = "8小節。マイナーで森を彷徨うような、精霊の気配", minor = {{0,"m"},{2,""},{6,""},{5,""},{0,"m"},{2,""},{3,"m"},{4,""}} },
  { name = "古代遺跡", cat = "ファンタジー・RPG", mood = {"神秘的","ダーク"}, use = {"ループ全体","間奏"}, desc = "8小節。♭IIを行き来する遺跡の謎めいた空気", minor = {{0,"m"},{1,"",-1},{0,"m"},{6,""},{0,"m"},{1,"",-1},{2,""},{4,""}} },
  { name = "天空の城", cat = "ファンタジー・RPG", mood = {"浮遊感","壮大"}, use = {"サビ","イントロ"}, desc = "8小節。△9から始まる、空に浮かぶ城のような浮遊感", major = {{0,"△9"},{4,""},{5,"m"},{3,""},{0,""},{4,""},{1,"m"},{4,""}} },
  { name = "竜との戦い", cat = "ファンタジー・RPG", mood = {"力強い","緊張感"}, use = {"ループ全体"}, desc = "8小節。パワーコードで刻むドラゴン戦の緊迫", minor = {{0,"5"},{6,"5"},{0,"5"},{1,"5",-1},{0,"5"},{6,"5"},{2,"5"},{4,"5"}} },
  { name = "酒場と吟遊詩人", cat = "ファンタジー・RPG", mood = {"明るい","ノスタルジック"}, use = {"Aメロ","ループ全体"}, desc = "8小節。酒場の賑わいみたいな素朴な循環", major = {{0,""},{3,""},{0,""},{4,""},{5,"m"},{3,""},{1,"m"},{4,""}} },
  { name = "魔法使いの塔", cat = "ファンタジー・RPG", mood = {"神秘的","クール"}, use = {"Aメロ","間奏"}, desc = "8小節。iiø→V→iで締まる、魔法使いの塔の知的な空気", minor = {{0,"m7"},{3,"m7"},{6,""},{2,""},{5,""},{1,"ø7"},{4,"7"},{0,"m7"}} },
  { name = "ファンタジー・バラード", cat = "ファンタジー・RPG", mood = {"切ない","壮大"}, use = {"サビ"}, desc = "8小節。物語の感動シーンに合う叙情的な流れ", major = {{0,""},{2,"m"},{3,""},{4,""},{5,"m"},{1,"m"},{3,""},{4,""}} },
  { name = "ダンジョン探索", cat = "ファンタジー・RPG", mood = {"ダーク","緊張感"}, use = {"ループ全体"}, desc = "8小節。アンダルシアンに♭IIを混ぜたダンジョンの不穏さ", minor = {{0,"m"},{6,""},{5,""},{4,""},{0,"m"},{6,""},{1,"",-1},{4,""}} },
  { name = "女神の加護", cat = "ファンタジー・RPG", mood = {"壮大","甘い"}, use = {"サビ","アウトロ"}, desc = "8小節。7thの下降ラインで女神の祝福みたいな荘厳さ", major = {{3,"△7"},{2,"m7"},{1,"m7"},{4,"7"},{0,"△7"},{2,"m7"},{3,"△7"},{4,"7"}} },
  { name = "砂漠のキャラバン", cat = "ファンタジー・RPG", mood = {"神秘的","ノスタルジック"}, use = {"ループ全体"}, desc = "8小節。♭IIでエキゾチックに揺れるキャラバンの旅", minor = {{0,"m"},{6,""},{0,"m"},{3,"m"},{0,"m"},{6,""},{1,"",-1},{0,"m"}} },
  { name = "星読みの塔", cat = "ファンタジー・RPG", mood = {"浮遊感","神秘的"}, use = {"イントロ","間奏"}, desc = "8小節。♭III△7の借用で星空みたいに瞬く", major = {{0,"△7"},{2,"△7",-1},{3,"△7"},{4,"7"},{5,"m7"},{2,"7"},{1,"m7"},{4,"7"}} },
  { name = "最終決戦", cat = "ファンタジー・RPG", mood = {"壮大","力強い"}, use = {"サビ","ループ全体"}, desc = "8小節。ビッグルーム系を伸ばしたラスボス戦の構図", minor = {{0,"m"},{5,""},{2,""},{6,""},{0,"m"},{5,""},{6,""},{4,""}} },
  { name = "妖精の舞踏", cat = "ファンタジー・RPG", mood = {"明るい","浮遊感"}, use = {"Aメロ","ループ全体"}, desc = "8小節。軽やかに舞う妖精みたいな循環", major = {{0,""},{4,""},{1,"m"},{5,"m"},{3,""},{0,""},{1,"m"},{4,""}} },
  { name = "城下町の日常", cat = "ファンタジー・RPG", mood = {"明るい","ノスタルジック"}, use = {"Aメロ","ループ全体"}, desc = "8小節。50s進行を伸ばした、城下町の穏やかな日常", major = {{0,""},{5,"m"},{3,""},{4,""},{0,""},{5,"m"},{1,"m"},{4,""}} },
  { name = "Jコア・マイナー", cat = "音ゲー映え", mood = {"疾走感","ダーク"}, use = {"サビ","ループ全体"}, desc = "i→VII→VI→III。J-COREの疾走マイナー", minor = {{0,"m"},{6,""},{5,""},{2,""}} },
  { name = "ハピコア", cat = "音ゲー映え", mood = {"明るい","疾走感"}, use = {"サビ"}, desc = "add9のキラキラ感。ハッピーハードコアの明るさ", major = {{0,"add9"},{4,""},{5,"m"},{3,"add9"}} },
  { name = "アートコア風", cat = "音ゲー映え", mood = {"浮遊感","疾走感"}, use = {"サビ","ループ全体"}, desc = "8小節。全部9thのピアノ主体、アートコア的な浮遊と疾走", major = {{0,"△9"},{2,"m9"},{3,"△9"},{4,"9"},{5,"m9"},{1,"m9"},{3,"△9"},{4,"9"}} },
  { name = "ボス戦ハードコア", cat = "音ゲー映え", mood = {"ダーク","力強い"}, use = {"ループ全体"}, desc = "8小節。トニック連打と♭IIのボス戦ハードコア", minor = {{0,"m"},{0,"m"},{6,""},{5,""},{0,"m"},{0,"m"},{1,"",-1},{4,""}} },
  { name = "トランス・アンセム", cat = "音ゲー映え", mood = {"壮大","疾走感"}, use = {"サビ","ループ全体"}, desc = "8小節。哀愁ポップを伸ばしたトランスのアンセム感", major = {{5,"m"},{3,""},{0,""},{4,""},{5,"m"},{3,""},{1,"m"},{4,""}} },
  { name = "高速マイナー・ラン", cat = "音ゲー映え", mood = {"疾走感","クール"}, use = {"ループ全体"}, desc = "8小節。高速譜面に映える流れるマイナー", minor = {{0,"m"},{2,""},{6,""},{3,"m"},{0,"m"},{2,""},{5,""},{6,""}} },
  { name = "ピアノ疾走", cat = "音ゲー映え", mood = {"疾走感","切ない"}, use = {"サビ"}, desc = "8小節。ピアノの分散和音が映える疾走系の並び", major = {{0,""},{4,""},{2,"m"},{5,"m"},{3,""},{0,""},{1,"m"},{4,""}} },
  { name = "電波ソング", cat = "音ゲー映え", mood = {"明るい","力強い"}, use = {"サビ","ループ全体"}, desc = "I→II7→IV→V。電波ソングの勢いのある循環", major = {{0,""},{1,"7"},{3,""},{4,""}} },
  { name = "ハードベース・ループ", cat = "音ゲー映え", mood = {"ダーク","力強い"}, use = {"ループ全体"}, desc = "i→♭II→VII→i。ロウスタイル系の荒いループ", minor = {{0,"m"},{1,"",-1},{6,""},{0,"m"}} },
  { name = "ユーロビート・マイナー", cat = "音ゲー映え", mood = {"疾走感","切ない"}, use = {"サビ","ループ全体"}, desc = "8小節。アンダルシアンを伸ばしたユーロビートの哀愁", minor = {{0,"m"},{6,""},{5,""},{4,""},{0,"m"},{6,""},{2,""},{4,""}} },
  { name = "緊迫ループ", cat = "音ゲー映え", mood = {"緊張感","ダーク"}, use = {"ループ全体","間奏"}, desc = "i→V→i→♭II。高難度譜面の緊迫感", minor = {{0,"m"},{4,""},{0,"m"},{1,"",-1}} },
  { name = "キラキラ・ハウス", cat = "音ゲー映え", mood = {"明るい","甘い"}, use = {"サビ"}, desc = "8小節。add9でキラキラするハウス系の並び", major = {{0,"add9"},{2,"m"},{3,"add9"},{4,""},{5,"m"},{4,""},{3,""},{4,""}} },
  { name = "ラスボス感", cat = "音ゲー映え", mood = {"ダーク","壮大"}, use = {"サビ","間奏"}, desc = "8小節。♭IIを挟んでラスボス戦みたいに重く進む", minor = {{0,"m"},{3,"m"},{1,"",-1},{2,""},{3,"m"},{5,""},{6,""},{4,""}} },
  { name = "王道8小節", cat = "音ゲー映え", mood = {"疾走感","壮大"}, use = {"サビ"}, desc = "8小節。王道進行を倍に伸ばした、音ゲーのサビ向き王道", major = {{3,""},{4,""},{2,"m"},{5,"m"},{3,""},{4,""},{1,"m"},{2,"m"}} },
  { name = "ネオトランス", cat = "音ゲー映え", mood = {"浮遊感","疾走感"}, use = {"ループ全体","サビ"}, desc = "8小節。全部9thのマイナー循環、近年のトランス系音ゲー曲の空気", minor = {{0,"m9"},{6,"9"},{2,"△9"},{5,"△9"},{0,"m9"},{6,"9"},{3,"m9"},{4,"9"}} },
  { name = "叙情バラード8小節", cat = "バラード・感動", mood = {"切ない","壮大"}, use = {"サビ"}, desc = "8小節。カノン系にiiを足した叙情的なバラード", major = {{0,""},{4,""},{5,"m"},{2,"m"},{3,""},{0,""},{1,"m"},{4,""}} },
  { name = "ジャズ・ターンアラウンド8", cat = "ジャズ・フュージョン", mood = {"クール"}, use = {"ループ全体","間奏"}, desc = "8小節。循環コードを2周分つないだジャズのターンアラウンド", major = {{0,"△7"},{5,"m7"},{1,"m7"},{4,"7"},{2,"m7"},{5,"7"},{1,"m7"},{4,"7"}} },
  { name = "フェス8小節", cat = "EDM・ダンス", mood = {"壮大","明るい"}, use = {"サビ","ループ全体"}, desc = "8小節。4コード定番を伸ばしたフェスの大箱感", major = {{0,""},{4,""},{5,"m"},{3,""},{0,""},{4,""},{1,"m"},{3,""}} },
  { name = "ダーク・オデッセイ", cat = "ダーク・緊張感", mood = {"ダーク","神秘的"}, use = {"ループ全体"}, desc = "8小節。ボカロ・マイナーに♭IIとVを足した長い旅路", minor = {{0,"m"},{6,""},{5,""},{6,""},{0,"m"},{6,""},{1,"",-1},{4,""}} },
  { name = "ラスサビ半音転調", cat = "定番・王道", mood = {"壮大","力強い"}, use = {"サビ"}, desc = "王道進行を後半だけ半音上げて繰り返す、ラスサビの定番転調", major = {{0,""},{4,""},{5,"m"},{3,""},{0,"",1},{4,"",1},{5,"m",1},{3,"",1}}, minor = {{5,""},{6,""},{4,"m"},{0,"m"},{5,"",1},{6,"",1},{4,"m",1},{0,"m",1}} },
  { name = "ラスサビ全音転調", cat = "定番・王道", mood = {"壮大","明るい"}, use = {"サビ"}, desc = "後半を全音上げて繰り返す転調。半音上げより明るく開放的な高揚感", major = {{0,""},{4,""},{5,"m"},{3,""},{0,"",2},{4,"",2},{5,"m",2},{3,"",2}}, minor = {{5,""},{6,""},{4,"m"},{0,"m"},{5,"",2},{6,"",2},{4,"m",2},{0,"m",2}} },
  { name = "ピボット転調", cat = "バラード・感動", mood = {"壮大","切ない"}, use = {"サビ前","サビ"}, desc = "I→IVのあと、全音上のキーのii–V–Iへ橋渡しする部分転調", major = {{0,""},{3,""},{2,"m7"},{5,"7"},{1,"△7"}} },
  { name = "半音転調マイナー", cat = "音ゲー映え", mood = {"ダーク","疾走感"}, use = {"サビ","ループ全体"}, desc = "マイナーの定番ループを後半だけ半音上げ。じわじわ締め上げる高揚感", minor = {{0,"m"},{5,""},{6,""},{0,"m"},{0,"m",1},{5,"",1},{6,"",1},{0,"m",1}} },
  { name = "ネアポリタン終止", cat = "劇伴・壮大", mood = {"壮大","緊張感"}, use = {"サビ前","アウトロ"}, desc = "♭II△7→V7→I。同主調からの借用で劇的に解決する終止形", major = {{1,"△7",-1},{4,"7"},{0,"△7"}}, minor = {{1,"△7",-1},{4,"7"},{0,"m△7"}} },
  { name = "裏コード解決", cat = "ジャズ・フュージョン", mood = {"クール"}, use = {"間奏","アウトロ"}, desc = "V7の代わりに♭II7（トライトーン代理）を使って半音下行で解決", major = {{1,"m7"},{1,"7",-1},{0,"△7"}}, minor = {{1,"ø7"},{1,"7",-1},{0,"m△7"}} },
  { name = "二次ドミナント・ドミノ", cat = "ジャズ・フュージョン", mood = {"明るい","クール"}, use = {"間奏","Aメロ"}, desc = "III7→VI7→II7→V7とドミナントが連鎖する、垢抜けた定番チェーン", major = {{0,""},{2,"7"},{5,"7"},{1,"7"},{4,"7"}} },
}
local CATS = {"定番・王道","J-POP・アニソン","EDM・ダンス","ロック","ジャズ・フュージョン","ブルース・ファンク","バラード・感動","ダーク・緊張感","浮遊・ドリーミー","劇伴・壮大","モード系","ファンタジー・RPG","音ゲー映え"}
local MOODS = {"明るい","切ない","壮大","疾走感","浮遊感","ダーク","緊張感","ノスタルジック","クール","甘い","力強い","神秘的"}
local USES = {"イントロ","Aメロ","サビ前","サビ","間奏","アウトロ","ループ全体"}


-- ================= music logic (pure functions) =================
local SCALE = { major = {0, 2, 4, 5, 7, 9, 11}, minor = {0, 2, 3, 5, 7, 8, 10} }
local SUFFIX = {
  [""]    = {0, 4, 7},
  ["m"]   = {0, 3, 7},
  ["5"]   = {0, 7, 12},
  ["6"]   = {0, 4, 7, 9},
  ["m6"]  = {0, 3, 7, 9},
  ["7"]   = {0, 4, 7, 10},
  ["△7"]  = {0, 4, 7, 11},
  ["m7"]  = {0, 3, 7, 10},
  ["m△7"] = {0, 3, 7, 11},
  ["9"]   = {0, 4, 7, 10, 14},
  ["m9"]  = {0, 3, 7, 10, 14},
  ["△9"]  = {0, 4, 7, 11, 14},
  ["add9"]  = {0, 4, 7, 14},
  ["madd9"] = {0, 3, 7, 14},
  ["sus4"]  = {0, 5, 7},
  ["sus2"]  = {0, 2, 7},
  ["7sus4"] = {0, 5, 7, 10},
  ["dim"]   = {0, 3, 6},
  ["dim7"]  = {0, 3, 6, 9},
  ["ø7"]    = {0, 3, 6, 10},
  ["aug"]   = {0, 4, 8},
  ["aug7"]  = {0, 4, 8, 10},
}
local NAMES_SHARP = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}
local NAMES_FLAT  = {"C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"}
-- keys whose tonic names are normally spelled with flats
local FLAT_MAJOR = {[5] = true, [10] = true, [3] = true, [8] = true, [1] = true, [6] = true} -- F Bb Eb Ab Db Gb
local FLAT_MINOR = {[2] = true, [7] = true, [0] = true, [5] = true, [10] = true, [3] = true}  -- Dm Gm Cm Fm Bbm Ebm

local function useFlatNames(rootPc, isMinor, offset)
  if offset and offset < 0 then return true end
  if offset and offset > 0 then return false end
  if isMinor then return FLAT_MINOR[rootPc] == true end
  return FLAT_MAJOR[rootPc] == true
end

-- Build the chord list for a progression in a key.
-- Returns array of { name = "Am7", notes = {57,60,64,67}, bass = 45 }.
local function buildChords(prog, keyType, rootPc)
  local scale = SCALE[keyType]
  local isMinor = (keyType == "minor")
  local seq = prog[keyType]
  local out = {}
  for i, ch in ipairs(seq) do
    local deg, suf, off = ch[1], ch[2], ch[3] or 0
    local pc = (rootPc + scale[deg + 1] + off) % 12
    local rn = 48 + pc
    while rn < 55 do rn = rn + 12 end
    local ivs = SUFFIX[suf]
    local notes = {}
    for j, iv in ipairs(ivs) do notes[j] = rn + iv end
    local names = useFlatNames(rootPc, isMinor, off) and NAMES_FLAT or NAMES_SHARP
    out[i] = { name = names[pc + 1] .. suf, notes = notes, bass = rn - 12 }
  end
  return out
end

local function contains(t, v)
  for _, x in ipairs(t) do if x == v then return true end end
  return false
end

-- ================= voicings =================
local VOICINGS = {"standard", "spread", "drop2", "smooth", "arp_up", "arp_down"}
local VOICING_LABELS = {"標準", "スプレッド", "ドロップ2", "なめらか", "アルペジオ↑", "アルペジオ↓"}

local function copyNotes(notes)
  local out = {}
  for i, n in ipairs(notes) do out[i] = n end
  return out
end

-- Voice leading: choose per-note octaves minimising movement from the previous chord.
local function smoothVoicing(prev, base)
  local n = #base
  local best, bestCost = nil, math.huge
  local offs = {}
  local function gen(i)
    if i > n then
      local cand = {}
      for j = 1, n do cand[j] = base[j] + offs[j] end
      table.sort(cand)
      for j = 2, n do if cand[j] <= cand[j - 1] then return end end
      if cand[1] < 36 or cand[n] > 96 then return end
      local cost = 8 * math.abs(n - #prev)
      local m = math.min(n, #prev)
      for j = 1, m do cost = cost + math.abs(cand[j] - prev[j]) end
      if cost < bestCost then bestCost = cost best = cand end
      return
    end
    for _, o in ipairs({-12, 0, 12}) do offs[i] = o gen(i + 1) end
  end
  gen(1)
  return best or copyNotes(base)
end

-- Apply a voicing mode to a built chord list. Arp modes keep the same notes
-- (they only change timing, handled in buildItem).
local function applyVoicing(chords, mode)
  local out = {}
  if mode == "spread" then
    for i, c in ipairs(chords) do
      local n = copyNotes(c.notes)
      table.sort(n)
      if #n >= 3 then n[2] = n[2] + 12 table.sort(n) end
      out[i] = { name = c.name, notes = n, bass = c.bass }
    end
  elseif mode == "drop2" then
    for i, c in ipairs(chords) do
      local n = copyNotes(c.notes)
      table.sort(n)
      if #n >= 4 then n[#n - 1] = n[#n - 1] - 12
      elseif #n == 3 then n[3] = n[3] - 12 end
      table.sort(n)
      out[i] = { name = c.name, notes = n, bass = c.bass }
    end
  elseif mode == "smooth" then
    local prev = nil
    for i, c in ipairs(chords) do
      local n
      if prev then n = smoothVoicing(prev, c.notes) else n = copyNotes(c.notes) end
      out[i] = { name = c.name, notes = n, bass = c.bass }
      prev = n
    end
  else
    for i, c in ipairs(chords) do
      out[i] = { name = c.name, notes = copyNotes(c.notes), bass = c.bass }
    end
  end
  return out
end

-- ================= self test (used by the build harness) =================
local function runSelfTest()
  local total = 0
  for _, prog in ipairs(PROGRESSIONS) do
    for _, kt in ipairs({"major", "minor"}) do
      if prog[kt] then
        for root = 0, 11 do
          local chords = buildChords(prog, kt, root)
          assert(#chords == #prog[kt], "chord count mismatch: " .. prog.name)
          for _, c in ipairs(chords) do
            assert(c.name and #c.name >= 1, "empty chord name: " .. prog.name)
            assert(c.bass >= 21, "bass too low: " .. prog.name)
            for _, n in ipairs(c.notes) do
              assert(n >= 21 and n <= 108, "note out of range: " .. prog.name)
            end
          end
          for _, mode in ipairs(VOICINGS) do
            local v = applyVoicing(chords, mode)
            assert(#v == #chords, "voicing count mismatch: " .. prog.name)
            for ci, vc in ipairs(v) do
              assert(#vc.notes == #chords[ci].notes, "voicing changed note count: " .. prog.name .. " " .. mode)
              for _, n in ipairs(vc.notes) do
                assert(n >= 21 and n <= 108, "voiced note out of range: " .. prog.name .. " " .. mode)
              end
            end
          end
          total = total + 1
        end
      end
    end
  end
  print(("self-test OK: %d progressions, %d transpositions checked"):format(#PROGRESSIONS, total))
end

if rawget(_G, "PROGAUD_TEST") then runSelfTest() return end

-- ================= state =================
local SECTION = "ProgAudition"
local function loadSetting(key, default)
  local v = r.GetExtState(SECTION, key)
  if v == "" then return default end
  return v
end
local function saveSetting(key, v) r.SetExtState(SECTION, key, tostring(v), true) end

local S = {
  rootPc  = tonumber(loadSetting("rootPc", "0")) or 0,
  keyType = loadSetting("keyType", "major"),       -- "major" | "minor"
  catIdx  = 0,                                      -- 0 = all, else index into CATS
  moodIdx = 0,
  useIdx  = 0,
  cur     = 1,                                      -- index into filtered list
  beatsIdx = tonumber(loadSetting("beatsIdx", "2")) or 2, -- BEATS_OPTIONS index
  voicingIdx = tonumber(loadSetting("voicingIdx", "1")) or 1, -- VOICINGS index
  withBass = loadSetting("withBass", "1") == "1",
}
local BEATS_OPTIONS = {2, 4, 8}
local BEATS_LABELS  = {"半小節", "1小節", "2小節"}
local ROOT_LABELS   = {"C", "C# / Db", "D", "D# / Eb", "E", "F", "F# / Gb", "G", "G# / Ab", "A", "A# / Bb", "B"}

local function filteredList()
  local list = {}
  for i, p in ipairs(PROGRESSIONS) do
    if p[S.keyType] then
      if S.catIdx == 0 or p.cat == CATS[S.catIdx] then
        if S.moodIdx == 0 or contains(p.mood, MOODS[S.moodIdx]) then
          if S.useIdx == 0 or contains(p.use, USES[S.useIdx]) then
            list[#list + 1] = i
          end
        end
      end
    end
  end
  return list
end

-- ================= REAPER item building / playback =================
local auditionItem = nil

local function getTargetTrack()
  local tr = r.GetSelectedTrack(0, 0)
  if tr then return tr end
  local n = r.CountTracks(0)
  r.InsertTrackAtIndex(n, true)
  tr = r.GetTrack(0, n)
  r.GetSetMediaTrackInfo_String(tr, "P_NAME", "Progression Audition", true)
  r.SetOnlyTrackSelected(tr)
  return tr
end

local function keyLabel()
  return NAMES_SHARP[S.rootPc + 1] .. (S.keyType == "minor" and " minor" or " major")
end

-- Writes the progression as a MIDI item at the edit cursor on the target track.
-- Returns item, startTime, endTime (or nil).
local function buildItem(prog, itemName)
  local mode = VOICINGS[S.voicingIdx]
  local chords = applyVoicing(buildChords(prog, S.keyType, S.rootPc), mode)
  local beatsPerChord = BEATS_OPTIONS[S.beatsIdx]
  local totalBeats = beatsPerChord * #chords
  local tr = getTargetTrack()
  local startTime = r.GetCursorPosition()
  local _, _, _, fullbeats = r.TimeMap2_timeToBeats(0, startTime)
  local endTime = r.TimeMap2_beatsToTime(0, fullbeats + totalBeats)
  local item = r.CreateNewMIDIItemInProj(tr, startTime, endTime, false)
  if not item then return nil end
  local take = r.GetActiveTake(item)
  r.GetSetMediaItemTakeInfo_String(take, "P_NAME", itemName, true)
  for i, c in ipairs(chords) do
    local cs = r.TimeMap2_beatsToTime(0, fullbeats + (i - 1) * beatsPerChord)
    local ce = r.TimeMap2_beatsToTime(0, fullbeats + i * beatsPerChord) - 0.03
    local sPPQ = r.MIDI_GetPPQPosFromProjTime(take, cs)
    local ePPQ = r.MIDI_GetPPQPosFromProjTime(take, ce)
    if S.withBass then
      r.MIDI_InsertNote(take, false, false, sPPQ, ePPQ, 0, c.bass, 108, true)
    end
    if mode == "arp_up" or mode == "arp_down" then
      local notes = copyNotes(c.notes)
      if mode == "arp_down" then
        table.sort(notes, function(a, b) return a > b end)
      else
        table.sort(notes)
      end
      for j, n in ipairs(notes) do
        local ns = r.TimeMap2_beatsToTime(0, fullbeats + (i - 1) * beatsPerChord + (j - 1) * 0.25)
        local nsPPQ = r.MIDI_GetPPQPosFromProjTime(take, ns)
        r.MIDI_InsertNote(take, false, false, nsPPQ, ePPQ, 0, n, 96, true)
      end
    else
      for _, n in ipairs(c.notes) do
        r.MIDI_InsertNote(take, false, false, sPPQ, ePPQ, 0, n, 96, true)
      end
    end
  end
  r.MIDI_Sort(take)
  r.SetMediaItemInfo_Value(item, "B_LOOPSRC", 0) -- アイテム自体はループさせない（引き延ばしても繰り返さない）
  r.UpdateItemInProject(item)
  return item, startTime, endTime
end

local function audition(prog)
  r.Undo_BeginBlock()
  if auditionItem and r.ValidatePtr2(0, auditionItem, "MediaItem*") then
    local tr = r.GetMediaItem_Track(auditionItem)
    r.DeleteTrackMediaItem(tr, auditionItem)
  end
  auditionItem = nil
  local item, s, e = buildItem(prog, "♪試聴: " .. prog.name .. " [" .. keyLabel() .. "]")
  if not item then r.Undo_EndBlock("Progression audition", -1) return end
  auditionItem = item
  r.Undo_EndBlock("Progression audition: " .. prog.name, -1)
  r.GetSet_LoopTimeRange(true, true, s, e, false)
  r.GetSetRepeat(1)
  r.OnStopButton()
  r.SetEditCurPos(s, false, false)
  r.OnPlayButton()
end

-- Keep the current audition item permanently (detach it from the audition slot),
-- or build a fresh kept item if nothing has been auditioned yet.
local function keepCurrent(prog)
  r.Undo_BeginBlock()
  if auditionItem and r.ValidatePtr2(0, auditionItem, "MediaItem*") then
    local take = r.GetActiveTake(auditionItem)
    r.GetSetMediaItemTakeInfo_String(take, "P_NAME", prog.name .. " [" .. keyLabel() .. "]", true)
    r.UpdateItemInProject(auditionItem)
    auditionItem = nil
    r.Undo_EndBlock("Keep progression: " .. prog.name, -1)
  else
    buildItem(prog, prog.name .. " [" .. keyLabel() .. "]")
    r.Undo_EndBlock("Insert progression: " .. prog.name, -1)
  end
end

-- ================= gfx UI =================
local WIN_W, WIN_H = 620, 660
local COL = {
  bg     = {0.10, 0.10, 0.13},
  card   = {0.16, 0.16, 0.20},
  field  = {0.20, 0.20, 0.25},
  button = {0.24, 0.24, 0.30},
  accent = {0.96, 0.62, 0.14},
  accentDark = {0.55, 0.34, 0.06},
  text   = {0.92, 0.92, 0.94},
  dim    = {0.60, 0.62, 0.68},
  line   = {0.35, 0.36, 0.42},
}
local function setCol(c, a) gfx.set(c[1], c[2], c[3], a or 1) end

gfx.init("コード進行 試聴 - Progression Audition", WIN_W, WIN_H)

local osName = r.GetOS()
if osName:find("Win") then
  gfx.setfont(1, "Yu Gothic UI", 17)
  gfx.setfont(2, "Yu Gothic UI", 24)
  gfx.setfont(3, "Yu Gothic UI", 14)
elseif osName:find("OSX") or osName:find("mac") then
  gfx.setfont(1, "Hiragino Kaku Gothic ProN", 17)
  gfx.setfont(2, "Hiragino Kaku Gothic ProN", 24)
  gfx.setfont(3, "Hiragino Kaku Gothic ProN", 14)
else
  gfx.setfont(1, "DejaVu Sans", 17)
  gfx.setfont(2, "DejaVu Sans", 24)
  gfx.setfont(3, "DejaVu Sans", 14)
end

local function text(str, x, y, font, col)
  gfx.setfont(font or 1)
  setCol(col or COL.text)
  gfx.x, gfx.y = x, y
  gfx.drawstr(str)
end

local function textW(font) -- current font line height approx
  if font == 2 then return 26 elseif font == 3 then return 16 end
  return 20
end

-- UTF-8 aware wrap: returns array of lines fitting maxW pixels in the given font.
local function wrapText(str, font, maxW)
  gfx.setfont(font)
  local lines, cur = {}, ""
  for ch in str:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    local trial = cur .. ch
    local w = gfx.measurestr(trial)
    if w > maxW and cur ~= "" then
      lines[#lines + 1] = cur
      cur = ch
    else
      cur = trial
    end
  end
  if cur ~= "" then lines[#lines + 1] = cur end
  return lines
end

local mousePrevDown = false
local frameBlock = false -- true while a dropdown is open: other widgets ignore clicks
local function clicked(x, y, w, h)
  local down = (gfx.mouse_cap & 1) == 1
  local hit = down and not mousePrevDown
    and gfx.mouse_x >= x and gfx.mouse_x < x + w
    and gfx.mouse_y >= y and gfx.mouse_y < y + h
  return hit
end

local function drawButton(x, y, w, h, label, accent)
  setCol(accent and COL.accent or COL.button)
  gfx.rect(x, y, w, h, 1)
  gfx.setfont(1)
  local tw = gfx.measurestr(label)
  setCol(accent and {0.10, 0.08, 0.04} or COL.text)
  gfx.x, gfx.y = x + (w - tw) / 2, y + (h - 20) / 2 + 1
  gfx.drawstr(label)
  if frameBlock then return false end
  return clicked(x, y, w, h)
end

-- dropdown state: which dropdown is open (string id or nil)
local openDD = nil
local function drawDropdown(id, x, y, w, items, curIdx)
  -- field
  setCol(COL.field)
  gfx.rect(x, y, w, 26, 1)
  setCol(COL.line)
  gfx.rect(x, y, w, 26, 0)
  text(items[curIdx + 1] .. "  ▾", x + 8, y + 4, 1, COL.text)
  if frameBlock and openDD ~= id then return curIdx, false end
  if clicked(x, y, w, 26) then
    openDD = (openDD == id) and nil or id
    return curIdx, false
  end
  return curIdx, openDD == id
end

local function drawDropdownList(id, x, y, w, items, curIdx)
  -- returns new index or nil; draws overlay list under the field
  local itemH = 24
  local maxShow = math.min(#items, 12)
  local listH = maxShow * itemH
  setCol({0.13, 0.13, 0.17})
  gfx.rect(x, y + 28, w, listH, 1)
  setCol(COL.line)
  gfx.rect(x, y + 28, w, listH, 0)
  for i = 1, maxShow do
    local iy = y + 28 + (i - 1) * itemH
    if i - 1 == curIdx then
      setCol(COL.accentDark)
      gfx.rect(x + 1, iy + 1, w - 2, itemH - 2, 1)
    end
    text(items[i], x + 8, iy + 3, 1, COL.text)
    if clicked(x, iy, w, itemH) then
      openDD = nil
      return i - 1
    end
  end
  if (gfx.mouse_cap & 1) == 1 and not mousePrevDown then
    -- a fresh click outside both the field and the list closes the dropdown
    local mx, my = gfx.mouse_x, gfx.mouse_y
    local inField = mx >= x and mx < x + w and my >= y and my < y + 26
    local inList = mx >= x and mx < x + w and my >= y + 28 and my < y + 28 + listH
    if not inField and not inList then openDD = nil end
  end
  return nil
end

math.randomseed(os.time())

local function currentProg(list)
  if #list == 0 then return nil end
  if S.cur > #list then S.cur = #list end
  if S.cur < 1 then S.cur = 1 end
  return PROGRESSIONS[list[S.cur]]
end

local function step(list, delta)
  if #list == 0 then return end
  S.cur = ((S.cur - 1 + delta) % #list) + 1
end

local function randomPick(list)
  if #list <= 1 then return end
  local n
  repeat n = math.random(#list) until n ~= S.cur
  S.cur = n
end

local function frame()
  frameBlock = (openDD ~= nil)
  local list = filteredList()
  local prog = currentProg(list)

  -- background
  setCol(COL.bg)
  gfx.rect(0, 0, WIN_W, WIN_H, 1)

  local x0, y = 16, 12
  text("コード進行 試聴", x0, y, 2, COL.text)
  text(("全%d種 / 該当 %d 件"):format(#PROGRESSIONS, #list), x0 + 250, y + 6, 3, COL.dim)
  y = y + 38

  -- key row
  text("キー", x0, y + 3, 1, COL.dim)
  local rootItems = ROOT_LABELS
  local newRoot, rootOpen = drawDropdown("root", x0 + 52, y, 130, rootItems, S.rootPc)
  if newRoot ~= S.rootPc then S.rootPc = newRoot saveSetting("rootPc", newRoot) end
  text("調", x0 + 200, y + 3, 1, COL.dim)
  local typeItems = {"メジャー", "マイナー"}
  local typeIdx = (S.keyType == "minor") and 1 or 0
  local newType, typeOpen = drawDropdown("ktype", x0 + 232, y, 120, typeItems, typeIdx)
  if newType ~= typeIdx then
    S.keyType = (newType == 1) and "minor" or "major"
    saveSetting("keyType", S.keyType)
    S.cur = 1
  end
  y = y + 36

  -- filter row
  local catItems = {"すべて"}
  for _, c in ipairs(CATS) do catItems[#catItems + 1] = c end
  local moodItems = {"すべて"}
  for _, m in ipairs(MOODS) do moodItems[#moodItems + 1] = m end
  local useItems = {"すべて"}
  for _, u in ipairs(USES) do useItems[#useItems + 1] = u end

  text("分類", x0, y + 3, 1, COL.dim)
  local newCat, catOpen = drawDropdown("cat", x0 + 52, y, 170, catItems, S.catIdx)
  if newCat ~= S.catIdx then S.catIdx = newCat S.cur = 1 end
  text("雰囲気", x0 + 238, y + 3, 1, COL.dim)
  local newMood, moodOpen = drawDropdown("mood", x0 + 302, y, 130, moodItems, S.moodIdx)
  if newMood ~= S.moodIdx then S.moodIdx = newMood S.cur = 1 end
  text("用途", x0 + 448, y + 3, 1, COL.dim)
  local newUse, useOpen = drawDropdown("use", x0 + 496, y, 108, useItems, S.useIdx)
  if newUse ~= S.useIdx then S.useIdx = newUse S.cur = 1 end
  y = y + 40

  -- card
  local cardY = y
  setCol(COL.card)
  gfx.rect(x0, cardY, WIN_W - 32, 218, 1)
  setCol(COL.line)
  gfx.rect(x0, cardY, WIN_W - 32, 218, 0)
  local cx = x0 + 16
  local cy = cardY + 12
  if prog then
    text(prog.name, cx, cy, 2, COL.accent)
    text(("%d / %d"):format(S.cur, #list), WIN_W - 110, cy + 6, 3, COL.dim)
    cy = cy + 34
    local meta = prog.cat .. " ｜ " .. table.concat(prog.mood, "・") .. " ｜ " .. table.concat(prog.use, "・")
    text(meta, cx, cy, 3, COL.dim)
    cy = cy + 22
    for _, line in ipairs(wrapText(prog.desc or "", 1, WIN_W - 64)) do
      text(line, cx, cy, 1, COL.text)
      cy = cy + 21
    end
    cy = cy + 6
    local chords = buildChords(prog, S.keyType, S.rootPc)
    local names = {}
    for i, c in ipairs(chords) do names[i] = c.name end
    local chordLine = keyLabel() .. ":  " .. table.concat(names, "  →  ")
    for _, line in ipairs(wrapText(chordLine, 1, WIN_W - 64)) do
      text(line, cx, cy, 1, COL.text)
      cy = cy + 21
    end
  else
    text("条件に合う進行がありません", cx, cy, 1, COL.text)
    text("フィルターを緩めてみてください", cx, cy + 24, 1, COL.dim)
  end
  y = cardY + 218 + 14

  -- transport buttons
  local bw = 92
  if drawButton(x0, y, bw, 40, "◀ 前へ") then step(list, -1) end
  if drawButton(x0 + bw + 10, y, bw, 40, "次へ ▶") then step(list, 1) end
  if drawButton(x0 + (bw + 10) * 2, y, 170, 40, "ランダムで試聴") then
    randomPick(list)
    local p = currentProg(list)
    if p then audition(p) end
  end
  if drawButton(x0 + (bw + 10) * 2 + 180, y, 190, 40, "今すぐ試聴 ▶") then
    if prog then audition(prog) end
  end
  y = y + 52
  if drawButton(x0, y, 280, 40, "この進行を残す（アイテム確定）") then
    if prog then keepCurrent(prog) end
  end
  if drawButton(x0 + 292, y, 292, 40, "停止") then r.OnStopButton() end
  y = y + 56

  -- settings row
  text("コード長", x0, y + 3, 1, COL.dim)
  local newBeats, beatsOpen = drawDropdown("beats", x0 + 76, y, 110, BEATS_LABELS, S.beatsIdx - 1)
  if newBeats ~= S.beatsIdx - 1 then
    S.beatsIdx = newBeats + 1
    saveSetting("beatsIdx", S.beatsIdx)
  end
  local bassLabel = S.withBass and "ベース音: ON" or "ベース音: OFF"
  if drawButton(x0 + 200, y, 120, 26, bassLabel) then
    S.withBass = not S.withBass
    saveSetting("withBass", S.withBass and "1" or "0")
  end
  text("ボイシング", x0 + 336, y + 3, 1, COL.dim)
  local newVoicing, voicingOpen = drawDropdown("voicing", x0 + 424, y, 164, VOICING_LABELS, S.voicingIdx - 1)
  if newVoicing ~= S.voicingIdx - 1 then
    S.voicingIdx = newVoicing + 1
    saveSetting("voicingIdx", S.voicingIdx)
  end
  y = y + 40

  text("使い方: シンセを読み込んだトラックを選んで「今すぐ試聴」。試聴アイテムは次の試聴で上書きされます。", x0, y, 3, COL.dim)
  text("残したい進行は「残す」を押してください。キー操作: Space=試聴/停止 / R=ランダム / N=次 / P=前", x0, y + 18, 3, COL.dim)

  -- dropdown overlays (drawn last)
  if rootOpen then
    local v = drawDropdownList("root", x0 + 52, 48, 130, rootItems, S.rootPc)
    if v and v ~= S.rootPc then S.rootPc = v saveSetting("rootPc", v) end
  elseif typeOpen then
    local v = drawDropdownList("ktype", x0 + 232, 48, 120, typeItems, typeIdx)
    if v and v ~= typeIdx then
      S.keyType = (v == 1) and "minor" or "major"
      saveSetting("keyType", S.keyType)
      S.cur = 1
    end
  elseif catOpen then
    local v = drawDropdownList("cat", x0 + 52, 84, 170, catItems, S.catIdx)
    if v and v ~= S.catIdx then S.catIdx = v S.cur = 1 end
  elseif moodOpen then
    local v = drawDropdownList("mood", x0 + 302, 84, 130, moodItems, S.moodIdx)
    if v and v ~= S.moodIdx then S.moodIdx = v S.cur = 1 end
  elseif useOpen then
    local v = drawDropdownList("use", x0 + 496, 84, 108, useItems, S.useIdx)
    if v and v ~= S.useIdx then S.useIdx = v S.cur = 1 end
  elseif beatsOpen then
    local v = drawDropdownList("beats", x0 + 76, y - 40, 110, BEATS_LABELS, S.beatsIdx - 1)
    if v and v ~= S.beatsIdx - 1 then
      S.beatsIdx = v + 1
      saveSetting("beatsIdx", S.beatsIdx)
    end
  elseif voicingOpen then
    local v = drawDropdownList("voicing", x0 + 424, y - 40, 164, VOICING_LABELS, S.voicingIdx - 1)
    if v and v ~= S.voicingIdx - 1 then
      S.voicingIdx = v + 1
      saveSetting("voicingIdx", S.voicingIdx)
    end
  end

  -- keyboard
  local ch = gfx.getchar()
  if ch == 32 then -- space: toggle play/stop
    if (r.GetPlayState() & 1) == 1 then
      r.OnStopButton()
    elseif prog then
      audition(prog)
    end
  elseif ch == 114 or ch == 82 then -- r / R
    randomPick(list)
    local p = currentProg(list)
    if p then audition(p) end
  elseif ch == 110 or ch == 78 then -- n / N
    step(list, 1)
  elseif ch == 112 or ch == 80 then -- p / P
    step(list, -1)
  end

  mousePrevDown = (gfx.mouse_cap & 1) == 1
  if ch >= 0 then r.defer(frame) end
end

r.defer(frame)
