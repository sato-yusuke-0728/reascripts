-- @description Set Loop Markers From Time Selection - LOOP_START/LOOP_ENDマーカー設置
-- @version 1.0.0
-- SetLoopMarkersFromTimeSelection.lua
-- 時間選択（Time Selection）の開始/終了位置に LOOP_START / LOOP_END マーカーを置きます
-- 既に同名マーカーがある場合は位置だけ更新します
-- 使い方: ループ範囲を時間選択してから実行

local proj = 0
local ts_start, ts_end = reaper.GetSet_LoopTimeRange(false, false, 0, 0, false)

if ts_end - ts_start <= 0 then
  reaper.ShowMessageBox("時間選択がありません。先にループ範囲をドラッグで選択してください。", "LOOPマーカー", 0)
  return
end

local function upsert_marker(name, pos)
  local _, num_markers, num_regions = reaper.CountProjectMarkers(proj)
  local total = num_markers + num_regions
  for i = 0, total - 1 do
    local _, is_region, _, _, mname = reaper.EnumProjectMarkers(i)
    if not is_region and mname == name then
      reaper.SetProjectMarkerByIndex(proj, i, false, pos, 0, 0, name, 0)
      return
    end
  end
  reaper.AddProjectMarker(proj, false, pos, 0, name, 0)
end

reaper.Undo_BeginBlock()
upsert_marker("LOOP_START", ts_start)
upsert_marker("LOOP_END", ts_end)
-- 再生ループ範囲も同じ範囲に合わせる
reaper.GetSet_LoopTimeRange(true, true, ts_start, ts_end, false)
reaper.Undo_EndBlock("LOOPマーカーを時間選択から設定", -1)
reaper.UpdateArrange()
reaper.ShowConsoleMsg(string.format("LOOP_START=%.3f / LOOP_END=%.3f を設定しました\n", ts_start, ts_end))
