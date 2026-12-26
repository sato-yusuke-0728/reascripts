-- @description Composer Memo - 作曲の自戒メモ
-- @version 1.0.0
-- @changelog v1.0.0: 初版
-- 作曲で自戒しておきたいことを書いておくメモ帳スクリプト。
-- 本文はテキストファイル (ComposerMemo.txt) に保存され、
-- 「編集」ボタンでOSのテキストエディタ（メモ帳）が開くので日本語入力もそのまま使える。
-- エディタで保存すれば、表示は自動で再読み込みされる。
-- 依存拡張なし（REAPER標準のgfxのみ）。

local r = reaper

local MEMO_PATH = r.GetResourcePath() .. "/ComposerMemo.txt"

local SEED = "# 作曲の自戒メモ\n"
  .. "- 音が小さい・目立たないと思ったら、レイヤーを足す前にまず1音をFXで目立たせる（2026-12-26）\n"

-- ---------- file ----------
local function readFile(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

local function writeFile(path, s)
  local f = io.open(path, "w")
  if not f then return false end
  f:write(s)
  f:close()
  return true
end

local function ensureFile()
  if not readFile(MEMO_PATH) then
    writeFile(MEMO_PATH, SEED)
  end
end

local function openInEditor(path)
  local osName = r.GetOS() or ""
  if osName:match("Win") then
    r.ExecProcess('cmd.exe /C start "" "' .. path:gsub("/", "\\") .. '"', 5000)
  elseif osName:match("OSX") or osName:match("macOS") then
    r.ExecProcess('open "' .. path .. '"', 5000)
  else
    r.ExecProcess('xdg-open "' .. path .. '"', 5000)
  end
end

-- ---------- UI ----------
local WIN_W, WIN_H = 560, 640
local COL = {
  bg = {0.13, 0.14, 0.18, 1},
  panel = {0.19, 0.20, 0.26, 1},
  btn = {0.25, 0.27, 0.35, 1},
  btnHover = {0.32, 0.35, 0.46, 1},
  accent = {0.98, 0.55, 0.20, 1},
  text = {0.92, 0.93, 0.96, 1},
  dim = {0.62, 0.65, 0.72, 1},
}
local LINE_H = 24
local TEXT_TOP = 64
local TEXT_LEFT = 20
local TEXT_W = WIN_W - 52 -- room for the scrollbar

local content = ""
local wrapped = {}
local scroll = 0
local frameCount = 0

local function setCol(c) gfx.set(c[1], c[2], c[3], c[4]) end

local function wrapText(s)
  s = (s or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
  local lines = {}
  for raw in (s .. "\n"):gmatch("(.-)\n") do
    if raw == "" then
      lines[#lines + 1] = ""
    else
      -- wrap by display width, character by character (UTF-8 aware enough for measuring)
      local cur = ""
      local i = 1
      while i <= #raw do
        -- take one UTF-8 character
        local b = raw:byte(i)
        local len = (b < 0x80) and 1 or (b < 0xE0) and 2 or (b < 0xF0) and 3 or 4
        local ch = raw:sub(i, i + len - 1)
        if gfx.measurestr(cur .. ch) > TEXT_W and cur ~= "" then
          lines[#lines + 1] = cur
          cur = ch
        else
          cur = cur .. ch
        end
        i = i + len
      end
      lines[#lines + 1] = cur
    end
  end
  return lines
end

local function reload()
  local s = readFile(MEMO_PATH) or ""
  if s ~= content then
    content = s
    wrapped = wrapText(s)
  end
end

local btnLatch = false
local function drawButton(x, y, w, h, label)
  local mx, my = gfx.mouse_x, gfx.mouse_y
  local hover = mx >= x and mx < x + w and my >= y and my < y + h
  setCol(hover and COL.btnHover or COL.btn)
  gfx.rect(x, y, w, h, 1)
  setCol(COL.text)
  gfx.setfont(1)
  local tw = gfx.measurestr(label)
  gfx.x, gfx.y = x + (w - tw) / 2, y + (h - 17) / 2
  gfx.drawstr(label)
  if hover and (gfx.mouse_cap & 1) == 1 and not btnLatch then
    btnLatch = true
    return true
  end
  if (gfx.mouse_cap & 1) == 0 then btnLatch = false end
  return false
end

local function visibleLines()
  return math.floor((WIN_H - TEXT_TOP - 16) / LINE_H)
end

local function frame()
  frameCount = frameCount + 1
  if frameCount % 20 == 0 then reload() end

  setCol(COL.bg)
  gfx.rect(0, 0, WIN_W, WIN_H, 1)

  -- title
  setCol(COL.accent)
  gfx.setfont(2)
  gfx.x, gfx.y = TEXT_LEFT, 14
  gfx.drawstr("作曲の自戒メモ")
  setCol(COL.dim)
  gfx.setfont(1)
  gfx.x, gfx.y = TEXT_LEFT + 170, 20
  gfx.drawstr("ComposerMemo.txt に保存されます")

  -- buttons
  if drawButton(WIN_W - 316, 12, 140, 30, "編集（メモ帳で開く）") then
    openInEditor(MEMO_PATH)
  end
  if drawButton(WIN_W - 164, 12, 148, 30, "＋ 1行追加") then
    local ok, val = r.GetUserInputs("自戒メモに1行追加", 1, "メモ,extrawidth=420", "")
    if ok and val and val ~= "" then
      local line = val
      if not line:match("^%-") and not line:match("^#") then line = "- " .. line end
      local cur = readFile(MEMO_PATH) or ""
      if cur ~= "" and not cur:match("\n$") then cur = cur .. "\n" end
      writeFile(MEMO_PATH, cur .. line .. "\n")
      reload()
    end
  end

  -- text panel
  setCol(COL.panel)
  gfx.rect(12, TEXT_TOP - 8, WIN_W - 24, WIN_H - TEXT_TOP - 8, 1)

  -- mouse wheel scroll
  local wheel = gfx.mouse_wheel
  if wheel ~= 0 then
    scroll = scroll - math.floor(wheel / 120) * 3
    gfx.mouse_wheel = 0
  end
  local maxScroll = math.max(0, #wrapped - visibleLines())
  if scroll < 0 then scroll = 0 end
  if scroll > maxScroll then scroll = maxScroll end

  -- scrollbar (draggable)
  if maxScroll > 0 then
    local trackX, trackY, trackH = WIN_W - 24, TEXT_TOP, WIN_H - TEXT_TOP - 16
    setCol(COL.btn)
    gfx.rect(trackX, trackY, 6, trackH, 1)
    local thumbH = math.max(30, trackH * visibleLines() / #wrapped)
    local thumbY = trackY + (trackH - thumbH) * (scroll / maxScroll)
    setCol(COL.accent)
    gfx.rect(trackX, thumbY, 6, thumbH, 1)
    local mx, my = gfx.mouse_x, gfx.mouse_y
    if (gfx.mouse_cap & 1) == 1 and mx >= trackX - 4 and mx < trackX + 12 and my >= trackY and my < trackY + trackH then
      local ratio = (my - trackY - thumbH / 2) / math.max(1, trackH - thumbH)
      scroll = math.floor(ratio * maxScroll + 0.5)
    end
  end

  -- text
  setCol(COL.text)
  gfx.setfont(1)
  local vl = visibleLines()
  for i = 1, vl do
    local line = wrapped[scroll + i]
    if not line then break end
    gfx.x, gfx.y = TEXT_LEFT, TEXT_TOP + (i - 1) * LINE_H
    gfx.drawstr(line)
  end

  gfx.update()
  local ch = gfx.getchar()
  if ch == -1 or ch == 27 then -- window closed or ESC
    gfx.quit()
  else
    r.defer(frame)
  end
end

ensureFile()
reload()
gfx.init("作曲の自戒メモ", WIN_W, WIN_H)
gfx.setfont(1, "Yu Gothic UI", 16)
gfx.setfont(2, "Yu Gothic UI", 22)
r.defer(frame)
