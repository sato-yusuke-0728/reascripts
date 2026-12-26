# ReaScripts

REAPER スクリプト置き場。ReaPack 対応なので、REAPER から直接読み込み・更新できます。

## ReaPack で読み込む

1. REAPER で `Extensions > ReaPack > Import repositories...` を開く
2. この URL を貼る：
   `https://github.com/sato-yusuke-0728/reascripts/raw/main/index.xml`
3. `Extensions > ReaPack > Synchronize packages` を実行
4. `Extensions > ReaPack > Browse packages...` で欲しいスクリプトを選んでインストール → アクションリストに登録されます

更新は `Synchronize packages` で自動的に入ります。

## スクリプト一覧

| スクリプト | 内容 |
|---|---|
| `ProgressionAudition.lua` | コード進行試聴ツール（176種の進行ライブラリ、カテゴリ/雰囲気/用途フィルター付き）。詳細は [docs/ProgressionAudition.md](docs/ProgressionAudition.md) |
| `CheckProject.lua` | プロジェクト名・全長・BPM・マーカー一覧などを表示（変更なし）。納品前の確認用 |
| `SetLoopMarkersFromTimeSelection.lua` | 時間選択の両端に LOOP_START / LOOP_END マーカーを設置 |
| `RenameSelectedItemsByTrack.lua` | 選択アイテムを「トラック名_01…」に一括リネーム。ステム整理用 |
| `ComposerMemo.lua` | 作曲の自戒メモ。メモ帳感覚で開いて見返せて、編集ボタンでテキストエディタが開く |

すべて REAPER 標準機能だけで動きます（SWS 等の拡張は不要）。

## 開発

- 進行ツールのソースは `src/`（`progressions.json` がライブラリの元データ、`node build.js` で検証＋Lua 生成、`node test.js` / `node test-ui.js` で自動テスト）
- 新しいスクリプトを追加したら、`index.xml` にパッケージを足してバージョンを付けてください
