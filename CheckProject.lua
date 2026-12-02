-- @description Check Project - プロジェクト情報表示
-- @version 1.0.0
-- CheckProject.lua
-- プロジェクトの基本情報をコンソールに表示します（プロジェクトは変更しません）
-- 使い方: Actions > Show action list > ReaScript: Load... で読み込み、Run

local proj = 0

local function fmt_time(sec)
  local m = math.floor(sec / 60)
  local s = sec - m * 60
  return string.format("%d:%05.2f", m, s)
end

local title = reaper.GetProjectName(proj, "")
if title == "" then title = "(未保存プロジェクト)" end

local length = reaper.GetProjectLength(proj)
local tempo = reaper.Master_GetTempo()
local _, beats_total = reaper.TimeMap2_timeToBeats(proj, length)
local sr = reaper.GetSetProjectInfo(proj, "PROJECT_SRATE", 0, false)

local num_tracks = reaper.CountTracks(proj)
local num_items = reaper.CountMediaItems(proj)
local _, num_markers, num_regions = reaper.CountProjectMarkers(proj)

local ts_start, ts_end = reaper.GetSet_LoopTimeRange(false, false, 0, 0, false)
local ts_len = ts_end - ts_start

local out = {}
out[#out + 1] = "===== プロジェクトチェック ====="
out[#out + 1] = "プロジェクト名: " .. title
out[#out + 1] = string.format("全長: %s (%.3f 秒 / 約 %.1f 拍)", fmt_time(length), length, beats_total)
out[#out + 1] = string.format("テンポ: %.3f BPM", tempo)
out[#out + 1] = string.format("プロジェクトのサンプルレート設定: %d Hz", math.floor(sr))
out[#out + 1] = string.format("トラック数: %d / アイテム数: %d", num_tracks, num_items)
out[#out + 1] = string.format("マーカー数: %d / リージョン数: %d", num_markers, num_regions)
if ts_len > 0 then
  out[#out + 1] = string.format("時間選択: %s ～ %s (長さ %s)",
    fmt_time(ts_start), fmt_time(ts_end), fmt_time(ts_len))
else
  out[#out + 1] = "時間選択: なし"
end

-- マーカー一覧と LOOP マーカーの有無
local has_loop_start, has_loop_end = false, false
if num_markers + num_regions > 0 then
  out[#out + 1] = "--- マーカー / リージョン ---"
  local total = num_markers + num_regions
  for i = 0, total - 1 do
    local _, is_region, pos, rgn_end, name = reaper.EnumProjectMarkers(i)
    if is_region then
      out[#out + 1] = string.format("[リージョン] %s : %s ～ %s", name, fmt_time(pos), fmt_time(rgn_end))
    else
      out[#out + 1] = string.format("[マーカー] %s : %s", name, fmt_time(pos))
      if name == "LOOP_START" then has_loop_start = true end
      if name == "LOOP_END" then has_loop_end = true end
    end
  end
end

out[#out + 1] = "--- 気づき ---"
if has_loop_start and has_loop_end then
  out[#out + 1] = "LOOP_START / LOOP_END マーカー: あり"
elseif has_loop_start or has_loop_end then
  out[#out + 1] = "注意: LOOP マーカーが片方だけあります"
else
  out[#out + 1] = "LOOP_START / LOOP_END マーカー: なし（ゲーム用ループ曲では必要なら付けてください）"
end
if ts_len == 0 then
  out[#out + 1] = "注意: 時間選択がありません（書き出し範囲の確認用に使う場合は選択してください）"
end
out[#out + 1] = "================================"

local text = table.concat(out, "\n") .. "\n"
reaper.ClearConsole()
reaper.ShowConsoleMsg(text)
reaper.ShowMessageBox(text, "プロジェクトチェック", 0)
