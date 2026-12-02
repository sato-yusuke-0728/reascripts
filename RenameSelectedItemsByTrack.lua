-- @description Rename Selected Items By Track - アイテム一括リネーム
-- @version 1.0.0
-- RenameSelectedItemsByTrack.lua
-- 選択中のアイテム名を「トラック名_01」「トラック名_02」... に一括リネームします
-- ステム整理やアイテム名の統一用。Ctrl+Z で元に戻せます
-- 使い方: リネームしたいアイテムを選択してから実行

local proj = 0
local count = reaper.CountSelectedMediaItems(proj)

if count == 0 then
  reaper.ShowMessageBox("アイテムが選択されていません。", "アイテム一括リネーム", 0)
  return
end

reaper.Undo_BeginBlock()
for i = 0, count - 1 do
  local item = reaper.GetSelectedMediaItem(proj, i)
  local track = reaper.GetMediaItem_Track(item)
  local _, track_name = reaper.GetTrackName(track)
  if track_name == "" then track_name = "Track" end
  local take = reaper.GetActiveTake(item)
  if take then
    local new_name = string.format("%s_%02d", track_name, i + 1)
    reaper.GetSetMediaItemTakeInfo_String(take, "P_NAME", new_name, true)
  end
end
reaper.Undo_EndBlock("選択アイテムをトラック名で一括リネーム", -1)
reaper.UpdateArrange()
reaper.ShowConsoleMsg(string.format("%d 個のアイテムをリネームしました\n", count))
