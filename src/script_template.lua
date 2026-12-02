-- @description Progression Audition - コード進行試聴ツール
-- @version 1.4.0
-- @changelog v1.4.0: コードごとの長さ（緩急）に対応＋緩急パターン15種を追加（全176種） / v1.3.0: 転調・借用系を7種追加 / v1.2.0: ボイシング機能を追加 / v1.1.1: 作成するMIDIアイテムのループソースをOFFに変更 / v1.1.0: 154種に増量、Spaceで再生/停止トグル対応
-- 大量のコード進行例を、キー/カテゴリ/雰囲気/用途で絞り込んで次々試聴できるツール。
-- 試聴は「選択中トラック」にMIDIアイテムを書き出してループ再生する方式。
-- 気に入った進行は「残す」でそのまま制作に使える。
-- 依存拡張なし（REAPER標準のgfxのみ）。Scalerに飽きたときの発想の種に。

local r = reaper

--__DATA_TABLE__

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
    out[i] = { name = names[pc + 1] .. suf, notes = notes, bass = rn - 12, w = ch[4] or 1 }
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
      out[i] = { name = c.name, notes = n, bass = c.bass, w = c.w }
    end
  elseif mode == "drop2" then
    for i, c in ipairs(chords) do
      local n = copyNotes(c.notes)
      table.sort(n)
      if #n >= 4 then n[#n - 1] = n[#n - 1] - 12
      elseif #n == 3 then n[3] = n[3] - 12 end
      table.sort(n)
      out[i] = { name = c.name, notes = n, bass = c.bass, w = c.w }
    end
  elseif mode == "smooth" then
    local prev = nil
    for i, c in ipairs(chords) do
      local n
      if prev then n = smoothVoicing(prev, c.notes) else n = copyNotes(c.notes) end
      out[i] = { name = c.name, notes = n, bass = c.bass, w = c.w }
      prev = n
    end
  else
    for i, c in ipairs(chords) do
      out[i] = { name = c.name, notes = copyNotes(c.notes), bass = c.bass, w = c.w }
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
            assert(not c.w or (c.w >= 0.5 and c.w <= 4), "bad weight: " .. prog.name)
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
  local totalUnits = 0
  for _, c in ipairs(chords) do totalUnits = totalUnits + (c.w or 1) end
  local totalBeats = beatsPerChord * totalUnits
  local tr = getTargetTrack()
  local startTime = r.GetCursorPosition()
  local _, _, _, fullbeats = r.TimeMap2_timeToBeats(0, startTime)
  local endTime = r.TimeMap2_beatsToTime(0, fullbeats + totalBeats)
  local item = r.CreateNewMIDIItemInProj(tr, startTime, endTime, false)
  if not item then return nil end
  local take = r.GetActiveTake(item)
  r.GetSetMediaItemTakeInfo_String(take, "P_NAME", itemName, true)
  local acc = 0
  for i, c in ipairs(chords) do
    local w = c.w or 1
    local cs = r.TimeMap2_beatsToTime(0, fullbeats + acc * beatsPerChord)
    local ce = r.TimeMap2_beatsToTime(0, fullbeats + (acc + w) * beatsPerChord) - 0.03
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
        local ns = r.TimeMap2_beatsToTime(0, fullbeats + acc * beatsPerChord + (j - 1) * 0.25)
        local nsPPQ = r.MIDI_GetPPQPosFromProjTime(take, ns)
        r.MIDI_InsertNote(take, false, false, nsPPQ, ePPQ, 0, n, 96, true)
      end
    else
      for _, n in ipairs(c.notes) do
        r.MIDI_InsertNote(take, false, false, sPPQ, ePPQ, 0, n, 96, true)
      end
    end
    acc = acc + w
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
