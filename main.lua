-- Goodboy Galaxy Companion (GBA Duo) v0.8.0
-- Target build: Goodboy Galaxy v1.4 Steam release (gameCode "2GBP", CRC32 0xEC2C7F1D).
-- Clean-room offsets documented in refs/re-notes/ram_map.md.
-- All raw GBA bus addresses are centralized in ADDR below; display names, corridor
-- maps, item icons, and Friend Card artwork are decoded at runtime from the player's
-- own loaded ROM (zero copyrighted assets bundled).

local TASKS = pack.require("tasks_data")
local COLLECT_DATA = pack.require("collectables_data")

-- ============================================================================
-- CENTRALIZED MEMORY ADDRESS TABLE (v1.4 Verified)
-- ============================================================================
local SAVE_BASE = 0x020061A8

local ADDR = {
  -- Active EWRAM Save Struct (0x020061A8, size 0x310 bytes)
  saveBase        = SAVE_BASE,          -- u32 checksum at +0x000
  saveMagic       = SAVE_BASE + 0x004,  -- char[8] == "GbGalax1" when a valid save is loaded
  playTime        = SAVE_BASE + 0x00C,  -- u32 play time / frame counter
  dayCounter      = SAVE_BASE + 0x010,  -- u8 day / chapter counter

  -- Persistent progression fields
  gems            = SAVE_BASE + 0x01C,  -- u32 Small Shards (gem) counter
  friendCardCount = SAVE_BASE + 0x020,  -- u8 collected Friend Cards count (0..67)
  friendCards     = SAVE_BASE + 0x021,  -- u8[9] Friend Cards bitfield (67 cards, LSB-first)
  planetGates     = SAVE_BASE + 0x034,  -- u8[16] per-planet Ancient Gate clears (+ planetId)
  itemsOwnedBits  = SAVE_BASE + 0x055,  -- u8[16] items owned bitfield (124 items = 0x7C)
  itemsUsedBits   = SAVE_BASE + 0x065,  -- u8[16] items delivered/used bitfield
  itemsList       = SAVE_BASE + 0x078,  -- u8[128] acquired item IDs
  itemsListCount  = SAVE_BASE + 0x0F8,  -- u32 count of acquired item IDs in itemsList
  itemsOwnedCount = SAVE_BASE + 0x0FC,  -- u8 total items owned count (0..124)
  mapExploredBase = SAVE_BASE + 0x140,  -- u32[N] per-room explored sector bitmasks (+ roomId * 4)
  saveStateFlags  = SAVE_BASE + 0x267,  -- u8 save state flags (bit 0: story confiscation / alternate inventory active)
  beastiesCount   = SAVE_BASE + 0x2A0,  -- u8 extracted beasties count (0..18)
  chestsBits      = SAVE_BASE + 0x2A4,  -- u32 opened hidden chests bitfield (30 chests, Task 49)
  cassettesFlags  = SAVE_BASE + 0x2B8,  -- u64 (8 bytes) unlocked Cassettedisk tracks (46 tracks = 0x2E)
  checkpointsBits = SAVE_BASE + 0x300,  -- u64 (8 bytes) activated checkpoints (38 total, Task 48)

  -- Minigame persistent scores & progress (v1.4 verified via Score Card app)
  poopWins        = SAVE_BASE + 0x2AC,  -- u16 Poopsweeper win count (Task 46, target 5)
  poopBest        = SAVE_BASE + 0x2AE,  -- u16 Poopsweeper best clear time in seconds (0 = unplayed)
  fishBits        = SAVE_BASE + 0x2B0,  -- u16 Fishing 12-species caught bitfield (Task 45)
  rhythm0         = SAVE_BASE + 0x2C0,  -- u32 Rhythm Game mode 0 best score (chart max 870)
  rhythm1         = SAVE_BASE + 0x2C4,  -- u32 Rhythm Game mode 1 best score (chart max 550)
  rhythm2         = SAVE_BASE + 0x2C8,  -- u32 Rhythm Game mode 2 best score (chart max 4680)
  rhythm3         = SAVE_BASE + 0x2CC,  -- u32 Rhythm Game mode 3 best score (chart max 5100)
  burgerStd       = SAVE_BASE + 0x2DC,  -- u32 Burgerdog Standard best score
  burgerSpc       = SAVE_BASE + 0x2E4,  -- u32 Burgerdog Special best score
  lilacScore      = SAVE_BASE + 0x2F4,  -- u32 Lilac Force best score

  -- Live runtime telemetry (v1.4)
  inGame          = 0x020015CC, -- u8 active gameplay flag (0 = title screen, 1 = in-game)
  uiMode          = 0x02001DB4, -- u8 active scene/overlay mode (5 = Galaxy Destination Map)
  destBannerState = 0x02001D59, -- u8 galaxy destination banner state (0 = closed, 1..8 = active)
  destHoveredNode = 0x02001D68, -- u8 hovered galaxy destination node index (1..15)
  roomId          = 0x03004ED8, -- u32 current room / map ID
  planetId        = 0x03004EDC, -- u8 current planet display index
  maxwellX        = 0x03004DD4, -- s32 Maxwell true player X coordinate
  maxwellY        = 0x03004DD8, -- s32 Maxwell true player Y coordinate
  shieldTimer     = 0x03004D54, -- u32 shield break/recharge timer (0 = intact, >0 = broken)
  shieldState     = 0x03004D58, -- u32 shield state ptr
  gateStripMode   = 0x03004D89, -- u8 live gate-strip mode (0x03004D10 + 0x79: 0 = normal, 1 = Jetpack, 2 = Blaster)
  shieldEnabled   = 0x030052A1, -- u8 live shield enabled flag (0 = Shield taken, 1 = active)
  altInvPtr       = 0x03004854, -- u32 ptr to temporary inventory struct when saveStateFlags bit 0 is set (+0xA8 list, +0x128 count)

  -- ROM metadata & Butano sprite tables (v1.4)
  rom = {
    version          = "v1.4",
    crc32            = 0xEC2C7F1D,
    verSigAddr       = 0x09F9D638,
    verSigText       = "V1.4",
    gameCode         = 0x080000AC,
    strTable         = 0x087B367C, -- Master English string pointer table (u32[0xA27])
    strCount         = 0x0A27,
    taskStrShift     = 1,          -- v1.4 inserted "HARD" at ID 43, shifting IDs >= 43 by +1
    cassetteStrs     = 0x087B3C04, -- Cassettedisk track name pointer table (46 entries)
    roomMapTable     = 0x09469B44, -- Room descriptor pointer table (54 rooms)
    friendTable      = 0x09E4190C, -- Friend Card metadata table (67 entries, stride 24)
    planetTable      = 0x09E41F54, -- Planet metadata table (16 entries, stride 16)
    galaxyNodeTable  = 0x09E44D04, -- Galaxy destination node table (15 nodes, stride 16, +0x0C = landing roomId)
    itemTable        = 0x09E4B17C, -- Item metadata table (124 entries, stride 16)
    fishNames        = 0x09E52998, -- u16[12] Fish species English string IDs (706..717)
    fishPrizes       = 0x09E529B0, -- u32[12] Fish species shard prize values
    fishTiers        = 0x09E529E0, -- u32[12] Fish species size/tier values (0x600/0x6C0/0x780)
    spritePalTable   = 0x089F0F20, -- Master Butano palette pointer table (u32[264])
    spriteMapTable   = 0x089F1340, -- Master Butano tilemap pointer table (u32[264])
    spriteTilesTable = 0x089F1760, -- Master Butano RLE 0x30 4bpp tiles pointer table (u32[264])
    poiFns = {
      door1 = 0x08164A21, door2 = 0x08164AF1, door3 = 0x08164AC1,
      chkpt = 0x08164A49,
      gate  = 0x08164935,
      restore = 0x08164991,
      chest = 0x08164A25,
      item  = 0x081649B1,
      disk  = 0x081649E5,
      npcMin = 0x08164C00, npcMax = 0x08169000,
    },
  },
}

-- ============================================================================
-- SAFE MEMORY & ROM STRING READERS
-- ============================================================================
local function readU8(addr)
  if not addr then return 0 end
  return mem.u8(addr)
end

local function readU16(addr)
  if not addr then return 0 end
  return mem.u16(addr)
end

local function readS16(addr)
  if not addr then return 0 end
  return mem.s16(addr)
end

local function readU32(addr)
  if not addr then return 0 end
  return mem.u32(addr)
end

local function readS32(addr)
  if not addr then return 0 end
  return mem.s32(addr)
end

local function readBytes(addr, len)
  if not addr or len <= 0 then return nil end
  return mem.read(addr, len)
end

local function testBit(bitfield, bitIndex)
  return (bitfield & (1 << bitIndex)) ~= 0
end

local function testByteBit(bytes, index)
  if not bytes then return false end
  local byteIdx = (index // 8) + 1
  if byteIdx > #bytes then return false end
  local b = string.byte(bytes, byteIdx)
  return (b & (1 << (index % 8))) ~= 0
end

local function popcount32(v)
  local n = 0
  for bit = 0, 31 do
    if (v & (1 << bit)) ~= 0 then n = n + 1 end
  end
  return n
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local romStrCache = {}
local function readCString(busAddr, maxLen)
  if not busAddr or busAddr < 0x08000000 or busAddr >= 0x0A000000 then return "" end
  local cached = romStrCache[busAddr]
  if cached ~= nil then return cached end
  local raw = mem.read(busAddr, maxLen or 48)
  local z = raw:find("\0", 1, true)
  local s = z and raw:sub(1, z - 1) or raw
  s = s:gsub("[\r\n]+", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
  romStrCache[busAddr] = s
  return s
end

local function readMasterString(strId)
  if not strId or strId <= 0 or strId >= ADDR.rom.strCount then return "" end
  local ptr = readU32(ADDR.rom.strTable + strId * 4)
  return readCString(ptr, 64)
end

local function readTaskString(strId)
  if not strId or strId <= 0 then return "" end
  return readMasterString(strId + ADDR.rom.taskStrShift)
end

-- ============================================================================
-- RUNTIME ROM RLE (0x30) + TILEMAP SPRITE DECODER
-- ============================================================================
local romSpriteCache = {}

local function rleDecomp(addr)
  if not addr or addr < 0x08000000 or addr >= 0x0A000000 then return nil end
  local hdr = readU32(addr)
  local ctype = hdr & 0xFF
  local outSize = hdr >> 8
  if ctype ~= 0x30 or outSize <= 0 or outSize > 32768 then return nil end

  local raw = mem.read(addr + 4, math.min(outSize * 2 + 16, 32768))
  local out, n = {}, 0
  local pos, rawLen, total = 1, #raw, 0
  local sbyte, schar, srep, ssub = string.byte, string.char, string.rep, string.sub

  while total < outSize and pos <= rawLen do
    local fl = sbyte(raw, pos)
    pos = pos + 1
    if (fl & 0x80) ~= 0 then
      local cnt = (fl & 0x7F) + 3
      if pos > rawLen then break end
      local val = sbyte(raw, pos)
      pos = pos + 1
      local take = math.min(cnt, outSize - total)
      n = n + 1
      out[n] = srep(schar(val), take)
      total = total + take
    else
      local cnt = (fl & 0x7F) + 1
      local take = math.min(cnt, outSize - total, rawLen - pos + 1)
      if take <= 0 then break end
      n = n + 1
      out[n] = ssub(raw, pos, pos + take - 1)
      pos = pos + cnt
      total = total + take
    end
  end
  return table.concat(out)
end

local ITEM_BG_BGR555 = {
  [0x49F1] = true, -- #8b7b94 outer card border
  [0x5634] = true, -- #a48bac inner bevel
  [0x6715] = true, -- #acc5cd grey card fill
}

local function stripItemCardBg(tiles, pal)
  local sunpack, sbyte, schar = string.unpack, string.byte, string.char
  local bgIdx = {}
  local anyBg = false
  for k = 1, 15 do
    local c = sunpack("<H", pal, k * 2 + 1)
    if ITEM_BG_BGR555[c] then
      bgIdx[k] = true
      anyBg = true
    end
  end
  if not anyBg then return tiles end

  local out = {}
  for i = 1, #tiles do
    local b = sbyte(tiles, i)
    local lo = b & 0x0F
    local hi = (b >> 4) & 0x0F
    if bgIdx[lo] then lo = 0 end
    if bgIdx[hi] then hi = 0 end
    out[i] = schar(lo | (hi << 4))
  end
  return table.concat(out)
end

local function decodeRomSprite(sidx, cols, rows)
  if not sidx or sidx < 0 or sidx >= 264 then return nil end
  local cached = romSpriteCache[sidx]
  if cached ~= nil then return cached or nil end

  local p1 = readU32(ADDR.rom.spritePalTable + sidx * 4)
  local p2 = readU32(ADDR.rom.spriteMapTable + sidx * 4)
  local p3 = readU32(ADDR.rom.spriteTilesTable + sidx * 4)
  local tiles = rleDecomp(p3)
  if not tiles or #tiles == 0 then
    romSpriteCache[sidx] = false
    return nil
  end

  local pal = mem.read(p1, 32)
  if cols == 8 and rows == 8 then
    tiles = stripItemCardBg(tiles, pal)
  end

  local mapBytes = cols * rows * 2
  local rawMap = mem.read(p2, mapBytes)
  -- Mask palette bank bits (12-15) to 0 so 16-color bank 0 palette applies cleanly
  local sunpack, spack = string.unpack, string.pack
  local mparts = {}
  for i = 1, mapBytes, 2 do
    local e = sunpack("<H", rawMap, i)
    mparts[#mparts + 1] = spack("<H", e & 0x0FFF)
  end

  local ok, key = pcall(gfx.tilemap, {
    tiles = tiles,
    map = table.concat(mparts),
    palette = pal,
    stride = cols,
    x = 0,
    y = 0,
    width = cols * 8,
    height = rows * 8,
  })
  romSpriteCache[sidx] = (ok and key) or false
  return ok and key or nil
end

-- ============================================================================
-- CONSTANTS & CACHED METADATA
-- ============================================================================
local HIDDEN = "?????????"
local SAVE_MAGIC = "GbGalax1"
local TOTAL_FRIEND_CARDS = 67
local TOTAL_CASSETTES = 46
local TOTAL_ITEMS = 124
local TOTAL_TASKS = 50
local TOTAL_CHESTS = 30
local TOTAL_FRUITS = 30
local TOTAL_CHECKPOINTS = 38
local TOTAL_BEASTIES = 18
local TOTAL_POOKI = 10
local TOTAL_FISH = 12
local MAP_VIEW_W, MAP_VIEW_H = 400, 304
local FOLLOW_ZOOMS = {
  { w = 96, h = 72, tag = "1x" },
  { w = 64, h = 48, tag = "2x" },
  { w = 40, h = 32, tag = "3x" },
}

local MODULE_ITEM_IDS = {}
local CHARGE_ITEM_IDS = {}
local ITEM_SPRITE_IDX = {}

local function getItemSprite(iid, fallback)
  local sidx = ITEM_SPRITE_IDX[iid]
  if not sidx then
    sidx = readU16(ADDR.rom.itemTable + iid * 16 + 10)
    ITEM_SPRITE_IDX[iid] = sidx
  end
  return decodeRomSprite(sidx, 8, 8) or fallback
end

function init()
  romStrCache = {}
  romSpriteCache = {}
  ITEM_SPRITE_IDX = {}
  MODULE_ITEM_IDS = {}
  CHARGE_ITEM_IDS = {}

  for iid = 0, TOTAL_ITEMS - 1 do
    local cat = readU16(ADDR.rom.itemTable + iid * 16)
    if cat == 1 then
      MODULE_ITEM_IDS[#MODULE_ITEM_IDS + 1] = iid
    elseif cat == 2 then
      CHARGE_ITEM_IDS[#CHARGE_ITEM_IDS + 1] = iid
    end
  end

  -- Pre-decode core modules (0..8), Alien Fruit (38), and Cassettedisk (68) during init budget
  for iid = 0, 8 do
    getItemSprite(iid, nil)
  end
  getItemSprite(38, nil)
  getItemSprite(68, nil)
end

function probe()
  if game and game.crc32 and game.crc32 ~= ADDR.rom.crc32 then
    return false, string.format("Expected Goodboy Galaxy v1.4 (EC2C7F1D), got %08X.", game.crc32)
  end
  if mem.read(ADDR.rom.verSigAddr, 4) ~= ADDR.rom.verSigText then
    return false, "ROM version signature mismatch for Goodboy Galaxy v1.4."
  end
  local s0 = readCString(readU32(ADDR.rom.strTable), 16)
  if s0 ~= "NEW GAME" then
    return false, "ROM string table mismatch for Goodboy Galaxy v1.4."
  end
  return true
end

local function getItemName(iid)
  local nameId = readU16(ADDR.rom.itemTable + iid * 16 + 2)
  local name = readMasterString(nameId)
  return (name ~= "" and name) or string.format("ITEM #%03d", iid)
end

local function getItemDesc(iid, catCounts)
  local cat = readU16(ADDR.rom.itemTable + iid * 16)
  local descId = readU16(ADDR.rom.itemTable + iid * 16 + 4)
  local desc = readMasterString(descId)
  if desc == "" then return "FOUND" end
  local cnt = catCounts[cat] or 1
  desc = desc:gsub("%%d", tostring(cnt))
  return desc
end

local function getItemCategory(iid)
  return readU16(ADDR.rom.itemTable + iid * 16)
end

local function getPlanetInfo(planetIdx, friendCardsBytes)
  if planetIdx > 0 and planetIdx < 16 then
    local entry = ADDR.rom.planetTable + planetIdx * 16
    local strId = readU16(entry)
    local gatesAvail = readU16(entry + 2)
    local fCount = readU16(entry + 4)
    local fPtr = readU32(entry + 8)
    local name = readMasterString(strId)
    local upper = (name ~= "" and name:upper()) or string.format("PLANET %02d", planetIdx)
    local short = upper:gsub("^THE%s+", ""):gsub("[^A-Z0-9]", ""):sub(1, 3)

    local fOwned = 0
    if fCount > 0 and fCount <= 16 and fPtr >= 0x08000000 and fPtr < 0x0A000000 then
      local ids = mem.read(fPtr + 4, fCount)
      for k = 1, fCount do
        local fid = string.byte(ids, k)
        if testByteBit(friendCardsBytes, fid) then
          fOwned = fOwned + 1
        end
      end
    end

    local gateCleared = readU8(ADDR.planetGates + planetIdx)
    return {
      name = upper,
      code = (short ~= "" and short) or string.format("P%02d", planetIdx),
      hasFriends = fCount > 0,
      friendText = string.format("%d/%d", fOwned, fCount),
      hasGateRed = testBit(gatesAvail, 0),
      hasGateBlue = testBit(gatesAvail, 1),
      hasGateGreen = testBit(gatesAvail, 2),
      clearedRed = testBit(gateCleared, 0),
      clearedBlue = testBit(gateCleared, 1),
      clearedGreen = testBit(gateCleared, 2),
    }
  end
  return {
    name = string.format("PLANET %02d", planetIdx),
    code = string.format("P%02d", planetIdx),
    hasFriends = false,
    friendText = "0/0",
    hasGateRed = false, hasGateBlue = false, hasGateGreen = false,
    clearedRed = false, clearedBlue = false, clearedGreen = false,
  }
end

local function getRoomDescriptor(roomId)
  if roomId > 0 and roomId < 256 then
    local descPtr = readU32(ADDR.rom.roomMapTable + roomId * 4)
    if descPtr >= 0x08000000 and descPtr < 0x0A000000 then
      local wTiles = readU32(descPtr)
      local hTiles = readU32(descPtr + 4)
      local mapPtr = readU32(descPtr + 0x38)
      local totalSectors = readU32(descPtr + 0x3C)
      local poiPtr = readU32(descPtr + 0x40)
      local poiCount = readU32(descPtr + 0x44)
      if wTiles >= 16 and wTiles <= 512 and hTiles >= 16 and hTiles <= 512 then
        return wTiles, hTiles, mapPtr, totalSectors, poiPtr, poiCount
      end
    end
  end
  return 128, 128, 0, 0, 0, 0
end

-- ============================================================================
-- RUNTIME 4BPP PIXEL-MAP RENDERER (FULL & FOLLOW + LIVE ROM MARKER OVERLAYS)
-- ============================================================================
local MAP_PALETTE = string.pack(
  "<HHHHHHHHHHHHHHHH",
  0x0000, -- 0: transparent
  0x1461, -- 1: unexplored fog (#0d1b2a)
  0x28E3, -- 2: explored sector wall/outline (#1a3d54)
  0x6AE7, -- 3: explored walkable corridor (#3abed4)
  0x253F, -- 4: spikes / hazard tiles (#ff4b4b)
  0x45C4, -- 5: special / water / platform tiles (#24748f)
  0x279F, -- 6: chest / alien fruit collectible (#ffe14d)
  0x7FFF, -- 7: checkpoint (#ffffff)
  0x2CFF, -- 8: blaster strip gate - Red triangle (#ff3b5c)
  0x47E9, -- 9: jetpack strip gate - Green triangle (#4dff88)
  0x7E89, -- 10: shield strip gate - Blue triangle (#4da6ff)
  0x7DF7, -- 11: door / exit / ship (#b87aff)
  0x227F, -- 12: cassettedisk collectible (#ff9f43)
  0x6DDF, -- 13: friend card / NPC (#ff70d9)
  0x5E8F, -- 14: gear restore gate / subtle seam dash (#7aa4b8)
  0x3143  -- 15: dimmed panorama wrap corridor (~44% of #3abed4)
)

local roomRawCache = {}
local roomPoiCache = {}
local roomHWrapCache = {}
local roomVWrapCache = {}
local roomBestCutYCache = {}
local lastMapKey, lastMapImg = nil, nil
local camX, camY = nil, nil
local camRoomId, camZoom, camWasFollow = -1, -1, false
local fullCamX, fullRoomId, fullWasActive = nil, -1, false

local function wrapMod(v, n)
  if n <= 0 then return 0 end
  local r = v % n
  if r < 0 then r = r + n end
  return r
end

local function wrapDelta(a, b, period)
  if period <= 0 then return a - b end
  local d = (a - b) % period
  if d >= period * 0.5 then d = d - period end
  return d
end

local function roomHasHorizontalWrap(roomId, wTiles, hTiles, raw)
  local cached = roomHWrapCache[roomId]
  if cached ~= nil then return cached end
  if not raw then return false end
  local sbyte = string.byte
  local matches = 0
  for y = 0, hTiles - 1 do
    local row = y * wTiles + 1
    local l = sbyte(raw, row) & 0xE0
    local r = sbyte(raw, row + wTiles - 1) & 0xE0
    if l == 0x40 and r == 0x40 then
      matches = matches + 1
      if matches >= 2 then break end
    end
  end
  local wraps = (matches >= 2)
  roomHWrapCache[roomId] = wraps
  return wraps
end

-- True vertically-wrapping rooms (e.g. Croxco Scrapheap RM 6) have >= 13 connecting walkable
-- columns across y=0 <-> y=hTiles-1; non-wrapping rooms (incl. Outpost RM 31 sky shaft) have <= 4.
local function roomHasVerticalWrap(roomId, wTiles, hTiles, raw)
  local cached = roomVWrapCache[roomId]
  if cached ~= nil then return cached end
  if not raw then return false end
  local sbyte = string.byte
  local botRow = (hTiles - 1) * wTiles + 1
  local matches = 0
  for x = 0, wTiles - 1 do
    if (sbyte(raw, 1 + x) & 0xE0) == 0x40 and (sbyte(raw, botRow + x) & 0xE0) == 0x40 then
      matches = matches + 1
      if matches >= 8 then break end
    end
  end
  local wraps = (matches >= 8)
  roomVWrapCache[roomId] = wraps
  return wraps
end

local function getRoomBestCutY(roomId, wTiles, hTiles, raw, vWraps)
  if not vWraps or not raw then return 0 end
  local cached = roomBestCutYCache[roomId]
  if cached ~= nil then return cached end
  local sbyte = string.byte
  local bestY, bestCross = 0, wTiles + 1
  for y = 0, hTiles - 1 do
    local ym1 = (y == 0) and (hTiles - 1) or (y - 1)
    local rowA = y * wTiles + 1
    local rowB = ym1 * wTiles + 1
    local cross = 0
    for x = 0, wTiles - 1 do
      if (sbyte(raw, rowA + x) & 0xE0) == 0x40 and (sbyte(raw, rowB + x) & 0xE0) == 0x40 then
        cross = cross + 1
        if cross >= bestCross then break end
      end
    end
    if cross < bestCross then
      bestCross = cross
      bestY = y
      if bestCross == 0 then break end
    end
  end
  roomBestCutYCache[roomId] = bestY
  return bestY
end

local function getRoomRawMap(roomId, wTiles, hTiles, mapPtr)
  local cached = roomRawCache[roomId]
  if cached ~= nil then return cached end
  if mapPtr < 0x08000000 or mapPtr >= 0x0A000000 then
    roomRawCache[roomId] = false
    return false
  end
  local size = wTiles * hTiles
  if size <= 0 or size > 65536 then
    roomRawCache[roomId] = false
    return false
  end
  local raw = mem.read(mapPtr, size)
  roomRawCache[roomId] = raw
  return raw
end

local function parseNpcBit(addr)
  local hw0 = readU16(addr)
  if (hw0 & 0xFF00) ~= 0x2200 then return nil, nil end
  local saveOff = hw0 & 0xFF
  local hw1 = readU16(addr + 2)
  local hw3 = readU16(addr + 6)
  -- Bit 0: MOV r2,#off; MOV r0,#1; LDR r3,=save; LDRB r3,[r3,r2]; AND r0,r3
  if hw1 == 0x2001 then
    return saveOff, 0
  end
  -- Bit 7: MOV r2,#off; LDR r3,=save; LDRB r0,[r3,r2]; LSR r0,#7
  if hw3 == 0x09C0 then
    return saveOff, 7
  end
  -- Bits 1..6: MOV r2,#off; LDR r3,=save; LDRB r0,[r3,r2]; LSL r0,#s; LSR r0,#31
  if (hw3 & 0xF83F) == 0x0000 and readU16(addr + 8) == 0x0FC0 then
    return saveOff, 31 - ((hw3 >> 6) & 0x1F)
  end
  return nil, nil
end

local function classifyPoi(objPtr, fnPtr)
  local pf = ADDR.rom.poiFns
  if fnPtr == pf.door1 or fnPtr == pf.door2 or fnPtr == pf.door3 then
    return "door", 11, "sq", 0, 0
  elseif fnPtr == pf.chkpt then
    return "chkpt", 7, "plus", 0, 0
  elseif fnPtr == pf.gate then
    local gtype = readU16(objPtr + 12)
    if gtype == 11 then return "gate_red", 8, "tri", 0, 0
    elseif gtype == 12 then return "gate_grn", 9, "tri", 0, 0
    else return "gate_blu", 10, "tri", 0, 0 end
  elseif fnPtr == pf.restore then
    return "restore", 14, "bar", 0, 0
  elseif fnPtr == pf.chest then
    local bit = (readU32(objPtr + 16) >> 2) & 0x1F
    return "chest", 6, "plus", bit, 0
  elseif fnPtr == pf.item then
    local iid = (readU32(objPtr + 16) >> 2) & 0xFF
    return "item", 6, "plus", iid, 0
  elseif fnPtr == pf.disk then
    local iid = (readU32(objPtr + 16) >> 2) & 0xFF
    return "disk", 12, "plus", iid, 0
  elseif fnPtr >= pf.npcMin and fnPtr < pf.npcMax then
    local base = fnPtr - 1
    local hw0 = readU16(base)
    if hw0 == 0x2000 and readU16(base + 2) == 0x4770 then
      return nil, 0, nil, 0, 0
    end
    -- Standard NPC handlers (bits 0..7)
    local saveOff, bit = parseNpcBit(base)
    if not saveOff and hw0 == 0x6943 and readU16(base + 2) == 0xB510 then
      -- Conditional-spawn NPC handlers (11-halfword prefix + standard bit check at +22)
      saveOff, bit = parseNpcBit(base + 22)
    end
    return "npc", 13, "plus", saveOff or 0, bit or 0
  end
  return nil, 0, nil, 0, 0
end

local function getRoomPois(roomId, wTiles, hTiles, raw, poiPtr, poiCount)
  local cached = roomPoiCache[roomId]
  if cached ~= nil then return cached end
  local list = {}
  if raw and poiPtr >= 0x08000000 and poiPtr < 0x0A000000 and poiCount > 0 and poiCount <= 128 then
    for i = 0, poiCount - 1 do
      local objPtr = readU32(poiPtr + i * 8)
      local fnPtr = readU32(poiPtr + i * 8 + 4)
      if objPtr >= 0x08000000 and objPtr < 0x0A000000 then
        local tx = readS16(objPtr) >> 4
        local ty = readS16(objPtr + 2) >> 4
        if tx >= -2 and tx <= wTiles + 2 and ty >= -2 and ty <= hTiles + 2 then
          tx = clamp(tx, 0, wTiles - 1)
          ty = clamp(ty, 0, hTiles - 1)
          local kind, col, shape, param, param2 = classifyPoi(objPtr, fnPtr)
          if kind then
            local sec = string.byte(raw, ty * wTiles + tx + 1) & 0x1F
            list[#list + 1] = {
              tx = tx, ty = ty, sec = sec,
              kind = kind, col = col, shape = shape,
              param = param, param2 = param2,
            }
          end
        end
      end
    end
  end
  roomPoiCache[roomId] = list
  return list
end

local function isNpcBefriended(p)
  if p.kind == "npc" and p.param > 0 then
    local b = readU8(ADDR.saveBase + p.param)
    return (b & (1 << p.param2)) ~= 0
  end
  return false
end

local function isPoiCollected(p, itemsBits, chestsMask)
  if p.kind == "chest" then
    return testBit(chestsMask, p.param)
  elseif p.kind == "item" or p.kind == "disk" then
    return testByteBit(itemsBits, p.param)
  end
  return false
end

local function buildColorLut(exploredMask)
  local lut = {}
  for b = 0, 255 do
    local sec = b & 0x1F
    local explored = (exploredMask & (1 << sec)) ~= 0
    local flag = b & 0xE0
    if explored and flag == 0x80 then
      lut[b] = 4 -- red spikes / hazards
    elseif explored and flag == 0x40 then
      lut[b] = 3 -- cyan walkable room/corridor
    elseif explored and (flag == 0x60 or flag == 0xA0) then
      lut[b] = 5 -- mid-teal special / water / platform terrain
    elseif explored and flag == 0x20 then
      lut[b] = 2 -- explored wall/outline
    else
      lut[b] = 1 -- unexplored fog
    end
  end
  return lut
end

local function stampPoi(overlay, imgW, imgH, px, py, col, shape)
  if px < 1 or px >= imgW - 1 or py < 1 or py >= imgH - 1 then return end
  if shape == "tri" then
    overlay[(py - 1) * imgW + px] = col
    overlay[py * imgW + px - 1] = col
    overlay[py * imgW + px] = col
    overlay[py * imgW + px + 1] = col
    if py + 1 < imgH then
      overlay[(py + 1) * imgW + px - 1] = col
      overlay[(py + 1) * imgW + px] = col
      overlay[(py + 1) * imgW + px + 1] = col
    end
  elseif shape == "sq" then
    for dy = -1, 1 do
      local row = (py + dy) * imgW
      overlay[row + px - 1] = col
      overlay[row + px] = col
      overlay[row + px + 1] = col
    end
  elseif shape == "bar" then
    overlay[py * imgW + px - 1] = col
    overlay[py * imgW + px] = col
    overlay[py * imgW + px + 1] = col
  else
    overlay[py * imgW + px] = col
    overlay[py * imgW + px - 1] = col
    overlay[py * imgW + px + 1] = col
    overlay[(py - 1) * imgW + px] = col
    overlay[(py + 1) * imgW + px] = col
  end
end

local function getMarkerIcon(p)
  if p.kind == "disk" then
    return getItemSprite(p.param, "asset:ui/ic-cassette.png")
  elseif p.kind == "item" then
    return getItemSprite(p.param, "asset:ui/ic-keyitem.png")
  elseif p.kind == "chkpt" then
    return "asset:ui/poi-chkpt.png"
  elseif p.kind == "door" then
    return "asset:ui/poi-door.png"
  elseif p.kind == "chest" then
    return "asset:ui/poi-chest.png"
  elseif p.kind == "npc" then
    return isNpcBefriended(p) and "asset:ui/poi-npc-done.png" or "asset:ui/poi-npc.png"
  elseif p.kind == "restore" then
    return "asset:ui/poi-restore.png"
  elseif p.kind == "gate_red" then
    return "asset:ui/poi-gred.png"
  elseif p.kind == "gate_grn" then
    return "asset:ui/poi-ggrn.png"
  elseif p.kind == "gate_blu" then
    return "asset:ui/poi-gblu.png"
  end
  return nil
end

-- Dimmed color remap for repeated 360-degree panorama margins (~44% brightness)
local DIM_COLOR = {
  [0] = 0, [1] = 0, [2] = 1, [3] = 15, [4] = 2, [5] = 2,
  [6] = 2, [7] = 2, [8] = 2, [9] = 2, [10] = 2, [11] = 2,
  [12] = 2, [13] = 2, [14] = 1, [15] = 15,
}

local function buildRoomPixelMap(roomId, wTiles, hTiles, mapPtr, poiPtr, poiCount, exploredMask, winX, winY, winW, winH, itemsBits, chestsMask, followMode, hWraps, vWraps, padX)
  local itemSum = readU8(ADDR.itemsOwnedCount)
  local friendSum = readU8(ADDR.friendCardCount)
  padX = padX or 0
  local stepX = winW > 256 and 2 or 1
  local stepY = winH > 256 and 2 or 1
  local imgW = ((((winW + stepX - 1) // stepX) + 7) // 8) * 8
  local imgH = ((((winH + stepY - 1) // stepY) + 7) // 8) * 8
  local effW = imgW * stepX
  local effH = imgH * stepY

  local normWX = hWraps and wrapMod(winX, wTiles) or winX
  local normWY = vWraps and wrapMod(winY, hTiles) or winY
  local key = string.format("%d:%d:%d:%d:%d:%d:%d:%d:%d:%s:%s:%s:%d",
    roomId, exploredMask, normWX, normWY, imgW, imgH, chestsMask, itemSum, friendSum,
    followMode and "F" or "W", hWraps and "H" or "N", vWraps and "V" or "N", padX)
  if key == lastMapKey then
    return lastMapImg, effW, effH
  end

  local raw = getRoomRawMap(roomId, wTiles, hTiles, mapPtr)
  if not raw or imgW < 8 or imgH < 8 then
    lastMapKey, lastMapImg = key, nil
    return nil, effW, effH
  end

  local pois = getRoomPois(roomId, wTiles, hTiles, raw, poiPtr, poiCount)
  local overlay = nil
  if not followMode then
    local centerStart = wrapMod(normWX + padX, wTiles)
    for _, p in ipairs(pois) do
      if (exploredMask & (1 << p.sec)) ~= 0 and not isPoiCollected(p, itemsBits, chestsMask) then
        local relX = hWraps and (padX + wrapMod(p.tx - centerStart, wTiles)) or (p.tx - winX)
        local relY = vWraps and wrapMod(p.ty - normWY, hTiles) or (p.ty - winY)
        if relX >= 0 and relX < effW and relY >= 0 and relY < effH then
          local px = clamp(relX // stepX, 1, imgW - 2)
          local py = clamp(relY // stepY, 1, imgH - 2)
          if not overlay then overlay = {} end
          local col = isNpcBefriended(p) and 9 or p.col
          stampPoi(overlay, imgW, imgH, px, py, col, p.shape)
        end
      end
    end
  end

  local lut = buildColorLut(exploredMask)
  local sbyte = string.byte
  local schar = string.char
  local out, n = {}, 0

  local pow2X = (wTiles & (wTiles - 1)) == 0
  local pow2Y = (hTiles & (hTiles - 1)) == 0
  local xMask = wTiles - 1
  local yMask = hTiles - 1
  local wrapX = hWraps
  local wrapY = vWraps

  -- Panorama seam columns in pixel coordinates (when FULL mode has wrapped margins)
  local hasPano = (not followMode) and hWraps and (padX > 0)
  local seamL = hasPano and (padX // stepX) or -1
  local seamR = hasPano and ((padX + wTiles) // stepX - 1) or -1

  -- Precompute X source column & dim flag for each pixel column
  local xMap = {}
  local dimCol = {}
  for ix = 0, imgW - 1 do
    local wx = normWX + ix * stepX
    if wrapX then
      xMap[ix] = pow2X and (wx & xMask) or wrapMod(wx, wTiles)
    elseif wx >= 0 and wx < wTiles then
      xMap[ix] = wx
    else
      xMap[ix] = -1
    end
    dimCol[ix] = hasPano and (ix < seamL or ix > seamR)
  end

  local function pickCol(rawRow, ix, iy, ovIdx)
    if overlay then
      local ov = overlay[ovIdx]
      if ov then return ov end
    end
    if hasPano and (ix == seamL or ix == seamR) and (iy % 3 == 0) then
      return 14
    end
    local sx = xMap[ix]
    if sx < 0 then return 0 end
    local c = lut[sbyte(raw, rawRow + sx)]
    if dimCol[ix] then return DIM_COLOR[c] or 0 end
    return c
  end

  for ty = 0, imgH - 8, 8 do
    for tx = 0, imgW - 8, 8 do
      for dy = 0, 7 do
        local iy = ty + dy
        local wyRaw = normWY + iy * stepY
        local ry
        if wrapY then
          ry = pow2Y and (wyRaw & yMask) or wrapMod(wyRaw, hTiles)
        elseif wyRaw >= 0 and wyRaw < hTiles then
          ry = wyRaw
        else
          ry = -1
        end
        if ry < 0 then
          n = n + 1
          out[n] = "\0\0\0\0"
        else
          local rowBase = ry * wTiles + 1
          local ovRow = iy * imgW
          local c0 = pickCol(rowBase, tx + 0, iy, ovRow + tx + 0)
          local c1 = pickCol(rowBase, tx + 1, iy, ovRow + tx + 1)
          local c2 = pickCol(rowBase, tx + 2, iy, ovRow + tx + 2)
          local c3 = pickCol(rowBase, tx + 3, iy, ovRow + tx + 3)
          local c4 = pickCol(rowBase, tx + 4, iy, ovRow + tx + 4)
          local c5 = pickCol(rowBase, tx + 5, iy, ovRow + tx + 5)
          local c6 = pickCol(rowBase, tx + 6, iy, ovRow + tx + 6)
          local c7 = pickCol(rowBase, tx + 7, iy, ovRow + tx + 7)
          n = n + 1
          out[n] = schar(
            c0 | (c1 << 4),
            c2 | (c3 << 4),
            c4 | (c5 << 4),
            c6 | (c7 << 4)
          )
        end
      end
    end
  end

  local ok, imgKey = pcall(gfx.decode, {
    tiles = table.concat(out),
    palette = MAP_PALETTE,
    width = imgW,
    height = imgH,
  })
  lastMapKey = key
  lastMapImg = ok and imgKey or nil
  return lastMapImg, effW, effH
end

local function buildMapState(planet, roomId, itemsBits, ui)
  local wx = readS32(ADDR.maxwellX)
  local wy = readS32(ADDR.maxwellY)
  local onMap = (wx ~= 0 or wy ~= 0)

  local wTiles, hTiles, mapPtr, totalSectors, poiPtr, poiCount = getRoomDescriptor(roomId)
  local raw = getRoomRawMap(roomId, wTiles, hTiles, mapPtr)
  local hWraps = roomHasHorizontalWrap(roomId, wTiles, hTiles, raw)
  local vWraps = roomHasVerticalWrap(roomId, wTiles, hTiles, raw)

  -- Wrap X/Y per room topology (matches 40-room ROM sweep: 9 rooms wrap vertically as well)
  local tileX = hWraps and wrapMod(wx / 16, wTiles) or clamp(wx / 16, 0, wTiles)
  local tileY = vWraps and wrapMod(wy / 16, hTiles) or clamp(wy / 16, 0, hTiles)

  -- Default to FOLLOW mode unless explicitly toggled to FULL ("0")
  local follow = not (ui and ui.mapFollow == "0")
  local fZoom = clamp(tonumber(ui and ui.followZoom) or 2, 1, #FOLLOW_ZOOMS)
  local zCfg = FOLLOW_ZOOMS[fZoom]

  local winX, winY, winW, winH = 0, 0, wTiles, hTiles
  local padX = 0
  local viewCenterX, viewCenterY = wTiles * 0.5, hTiles * 0.5

  if follow and onMap then
    winW = math.min(zCfg.w, wTiles)
    winH = math.min(zCfg.h, hTiles)
    if camX == nil or roomId ~= camRoomId or fZoom ~= camZoom or not camWasFollow then
      camX, camY = tileX, tileY
    else
      local dzX = winW * 0.18
      local dzY = winH * 0.25
      local relX = hWraps and wrapDelta(tileX, camX, wTiles) or (tileX - camX)
      local relY = vWraps and wrapDelta(tileY, camY, hTiles) or (tileY - camY)
      local moveX, moveY = 0, 0
      if relX < -dzX then moveX = relX + dzX
      elseif relX > dzX then moveX = relX - dzX end
      if relY < -dzY then moveY = relY + dzY
      elseif relY > dzY then moveY = relY - dzY end

      local stepCX = (math.abs(moveX) < 0.25) and moveX or (moveX * 0.35)
      local stepCY = (math.abs(moveY) < 0.25) and moveY or (moveY * 0.35)
      camX = hWraps and wrapMod(camX + stepCX, wTiles) or (camX + stepCX)
      camY = vWraps and wrapMod(camY + stepCY, hTiles) or (camY + stepCY)
    end
    camRoomId, camZoom, camWasFollow = roomId, fZoom, true
    fullWasActive = false
    winX = hWraps and wrapMod(math.floor(camX - winW * 0.5 + 0.5), wTiles) or math.floor(camX - winW * 0.5 + 0.5)
    winY = vWraps and wrapMod(math.floor(camY - winH * 0.5 + 0.5), hTiles) or math.floor(camY - winH * 0.5 + 0.5)
    viewCenterX = hWraps and wrapMod(winX + winW * 0.5, wTiles) or (winX + winW * 0.5)
    viewCenterY = vWraps and wrapMod(winY + winH * 0.5, hTiles) or (winY + winH * 0.5)
  else
    -- FULL mode: align Y to fewest-crossings vertical cut on vertically-wrapping rooms (e.g. Croxco y=52);
    -- on horizontally-wrapping planets, render an over-wide cylindrical panorama with smooth X scroll
    camWasFollow = false
    local centerWinX = 0
    if hWraps and onMap then
      if fullCamX == nil or roomId ~= fullRoomId or not fullWasActive then
        fullCamX = tileX
      else
        local dzX = wTiles * 0.25
        local relX = wrapDelta(tileX, fullCamX, wTiles)
        local moveX = 0
        if relX < -dzX then moveX = relX + dzX
        elseif relX > dzX then moveX = relX - dzX end
        local stepX = (math.abs(moveX) < 0.25) and moveX or (moveX * 0.30)
        fullCamX = wrapMod(fullCamX + stepX, wTiles)
      end
      fullRoomId = roomId
      fullWasActive = true
      centerWinX = wrapMod(math.floor(fullCamX - wTiles * 0.5 + 0.5), wTiles)
    else
      fullCamX = nil
      fullRoomId = roomId
      fullWasActive = true
      centerWinX = 0
    end

    if hWraps then
      local targetW = math.floor(hTiles * (MAP_VIEW_W / MAP_VIEW_H))
      local wantPad = math.max(16, (targetW - wTiles) // 2)
      padX = clamp((wantPad // 4) * 4, 8, math.min(24, wTiles // 3))
      winX = wrapMod(centerWinX - padX, wTiles)
      winW = wTiles + padX * 2
    else
      padX = 0
      winX = centerWinX
      winW = wTiles
    end
    winY = getRoomBestCutY(roomId, wTiles, hTiles, raw, vWraps)
    winH = hTiles
    viewCenterX = hWraps and wrapMod(centerWinX + wTiles * 0.5, wTiles) or (wTiles * 0.5)
    viewCenterY = vWraps and wrapMod(winY + hTiles * 0.5, hTiles) or (hTiles * 0.5)
  end

  local maskAddr = ADDR.mapExploredBase + (roomId % 64) * 4
  local exploredMask = readU32(maskAddr)
  local exploredBits = popcount32(exploredMask)
  local pct = totalSectors > 0 and math.floor((math.min(exploredBits, totalSectors) * 100) / totalSectors) or 0

  local chestsMask = readU32(ADDR.chestsBits)
  local imgKey, effW, effH = buildRoomPixelMap(roomId, wTiles, hTiles, mapPtr, poiPtr, poiCount, exploredMask, winX, winY, winW, winH, itemsBits, chestsMask, follow, hWraps, vWraps, padX)

  local scale = math.min(MAP_VIEW_W / effW, MAP_VIEW_H / effH)
  local drawnW = math.floor(effW * scale + 0.5)
  local drawnH = math.floor(effH * scale + 0.5)
  local offX = math.floor((MAP_VIEW_W - drawnW) * 0.5)
  local offY = math.floor((MAP_VIEW_H - drawnH) * 0.5)

  local dotX, dotY = 0, 0
  if onMap then
    local localX
    if not follow and hWraps and padX > 0 then
      local centerStart = wrapMod(winX + padX, wTiles)
      localX = padX + wrapMod(tileX - centerStart, wTiles)
    elseif hWraps then
      localX = wrapMod(tileX - winX, wTiles)
    else
      localX = tileX - winX
    end
    local localY = vWraps and wrapMod(tileY - winY, hTiles) or (tileY - winY)
    local fx = clamp(localX / effW, 0, 1)
    local fy = clamp(localY / effH, 0, 1)
    dotX = clamp(math.floor(offX + fx * drawnW + 0.5), 4, MAP_VIEW_W - 4)
    dotY = clamp(math.floor(offY + fy * drawnH + 0.5), 4, MAP_VIEW_H - 4)
  end

  local hasWrapIndicators = (not follow) and hWraps and (padX > 0) and (imgKey ~= nil)
  local seamLeftX = hasWrapIndicators and clamp(math.floor(offX + (padX / effW) * drawnW) - 14, 2, MAP_VIEW_W - 20) or 0
  local seamRightX = hasWrapIndicators and clamp(math.floor(offX + ((padX + wTiles) / effW) * drawnW) + 2, 2, MAP_VIEW_W - 16) or 0

  -- Build real sprite marker overlays in FOLLOW mode
  local markers = {}
  if follow and imgKey ~= nil then
    local pois = getRoomPois(roomId, wTiles, hTiles, raw, poiPtr, poiCount)
    for _, p in ipairs(pois) do
      if (exploredMask & (1 << p.sec)) ~= 0 and not isPoiCollected(p, itemsBits, chestsMask) then
        local relX = hWraps and (wrapDelta(p.tx + 0.5, viewCenterX, wTiles) + effW * 0.5) or ((p.tx + 0.5) - winX)
        local relY = vWraps and (wrapDelta(p.ty + 0.5, viewCenterY, hTiles) + effH * 0.5) or ((p.ty + 0.5) - winY)
        if relX >= 0 and relX < effW and relY >= 0 and relY < effH then
          local icon = getMarkerIcon(p)
          if icon then
            local mx = clamp(math.floor(offX + (relX / effW) * drawnW - 8), 0, MAP_VIEW_W - 16)
            local my = clamp(math.floor(offY + (relY / effH) * drawnH - 8), 0, MAP_VIEW_H - 16)
            markers[#markers + 1] = {
              x = tostring(mx),
              y = tostring(my),
              icon = icon,
            }
          end
        end
      end
    end
  end

  return {
    has = true,
    none = false,
    legendDiskIcon = getItemSprite(68, "asset:ui/ic-cassette.png"),
    hasImage = imgKey ~= nil,
    hasGrid = imgKey == nil,
    image = imgKey or "",
    imgX = tostring(offX),
    imgY = tostring(offY),
    imgW = tostring(drawnW),
    imgH = tostring(drawnH),
    hasWrapIndicators = hasWrapIndicators,
    seamLeftX = tostring(seamLeftX),
    seamRightX = tostring(seamRightX),
    cells = {},
    markers = markers,
    hasMarkers = #markers > 0,
    onMap = onMap,
    x = dotX,
    y = dotY,
    follow = follow,
    isFull = not follow,
    nextFollow = follow and "0" or "1",
    prevFZoom = tostring(math.max(1, fZoom - 1)),
    nextFZoom = tostring(math.min(#FOLLOW_ZOOMS, fZoom + 1)),
    modeLabel = follow and ("FOLLOW " .. zCfg.tag) or "FULL",
    title = string.format("%d%%", pct),
    roomLabel = string.format("RM %d", roomId),
    coords = onMap and string.format("X:%d Y:%d", math.floor(tileX), math.floor(tileY)) or "X:-- Y:--",
    exploredText = totalSectors > 0
      and string.format("%d/%d SEC", math.min(exploredBits, totalSectors), totalSectors)
      or string.format("%dx%d", wTiles, hTiles),
    status = string.format("%s · %d%%", planet.name, pct),
  }
end

-- ============================================================================
-- TAB 2: ITEMS (UTILITY & CHARGE MODS + DE-SPAMMED KEY ITEMS)
-- ============================================================================
local MODULE_FALLBACKS = {
  [0] = "asset:ui/ic-blaster.png",
  [1] = "asset:ui/ic-shield.png",
  [2] = "asset:ui/ic-jetpack.png",
}

local function readActiveInventory()
  local altActive = (readU8(ADDR.saveStateFlags) & 1) ~= 0
  if altActive then
    local base = readU32(ADDR.altInvPtr)
    local validEwram = (base >= 0x02000000 and base < 0x0203FE00)
    local validIwram = (base >= 0x03000000 and base < 0x03007E00)
    if validEwram or validIwram then
      local vecCount = math.min(128, readU32(base + 0x128))
      local rawList = vecCount > 0 and readBytes(base + 0xA8, vecCount) or nil
      local ownedSet = {}
      if rawList then
        for i = 1, vecCount do
          ownedSet[string.byte(rawList, i)] = true
        end
      end
      return true, rawList, vecCount, vecCount, ownedSet
    end
  end
  local vecCount = math.min(128, readU32(ADDR.itemsListCount))
  local rawList = vecCount > 0 and readBytes(ADDR.itemsList, vecCount) or nil
  local totalOwned = readU8(ADDR.itemsOwnedCount)
  return false, rawList, vecCount, totalOwned, nil
end

local function buildItemsState(blasterTaken, shieldTaken, jetpackTaken, inv, ui)
  local itemsBits = readBytes(ADDR.itemsOwnedBits, 16)
  local usedBits = readBytes(ADDR.itemsUsedBits, 16)
  local altActive, rawList, vecCount, totalOwned, altOwned =
    inv.altActive, inv.rawList, inv.vecCount, inv.totalOwned, inv.altOwned

  -- Count owned items per category (for formatting %d in item descriptions)
  local catCounts = {}
  local fruitCount = 0
  for iid = 0, TOTAL_ITEMS - 1 do
    if testByteBit(itemsBits, iid) then
      local cat = getItemCategory(iid)
      catCounts[cat] = (catCounts[cat] or 0) + 1
      if cat == 7 then fruitCount = fruitCount + 1 end
    end
  end

  local modRows = {}
  for i, iid in ipairs(MODULE_ITEM_IDS) do
    local has = testByteBit(itemsBits, iid)
    local isTaken = has and (
      (iid == 0 and blasterTaken) or
      (iid == 1 and shieldTaken) or
      (iid == 2 and jetpackTaken) or
      (altActive and not altOwned[iid])
    )
    local label = has and getItemName(iid):upper() or HIDDEN
    local statusTag = "OFF"
    local meter = 0
    if has and isTaken then
      statusTag = "TAKEN"
      meter = 0.5
    elseif has then
      statusTag = "ON"
      meter = 1
    end
    modRows[i] = {
      name = label,
      icon = getItemSprite(iid, MODULE_FALLBACKS[iid] or "asset:ui/ic-keyitem.png"),
      statusTag = statusTag,
      meter = meter,
      on = has and not isTaken,
      off = (not has) or isTaken,
      taken = isTaken,
    }
  end

  -- Charge-Shot Modules (cat == 2: Blast, Shrink, Teleport)
  local chargeRows = {}
  for i, iid in ipairs(CHARGE_ITEM_IDS) do
    local has = testByteBit(itemsBits, iid)
    local isTaken = has and altActive and not altOwned[iid]
    local shortName = has and getItemName(iid):upper():gsub("%s+MODULE$", "") or "????"
    chargeRows[i] = {
      name = shortName,
      icon = getItemSprite(iid, "asset:ui/ic-blaster.png"),
      on = has and not isTaken,
      off = (not has) or isTaken,
    }
  end

  -- Collect owned non-module items, excluding cat 1, 2, 7 (Alien Fruit), and 8 (Cassettedisk pickups)
  local allKeys = {}
  if rawList then
    for i = 1, vecCount do
      local iid = string.byte(rawList, i)
      if iid < TOTAL_ITEMS then
        local cat = getItemCategory(iid)
        if cat ~= 1 and cat ~= 2 and cat ~= 7 and cat ~= 8 then
          allKeys[#allKeys + 1] = iid
        end
      end
    end
  end

  local KEYS_PER_PAGE = 5
  local keyPages = math.max(1, (#allKeys + KEYS_PER_PAGE - 1) // KEYS_PER_PAGE)
  local keyPage = clamp(tonumber(ui and ui.keyPage) or 0, 0, keyPages - 1)
  local keyRows = {}
  local kStart = keyPage * KEYS_PER_PAGE + 1
  for i = kStart, math.min(#allKeys, kStart + KEYS_PER_PAGE - 1) do
    local iid = allKeys[i]
    keyRows[#keyRows + 1] = {
      name = getItemName(iid):upper(),
      desc = getItemDesc(iid, catCounts),
      icon = getItemSprite(iid, "asset:ui/ic-keyitem.png"),
      on = true,
      off = false,
    }
  end
  if #keyRows == 0 then
    keyRows[1] = {
      name = "NO KEY ITEMS",
      desc = "Explore to find key gear.",
      icon = "asset:ui/ic-keyitem.png",
      on = false,
      off = true,
    }
  end

  -- Cassettedisks: all 46 tracks paginated (4 per page -> 12 pages)
  local diskBytes = readBytes(ADDR.cassettesFlags, 8)
  local diskCount = 0
  for i = 0, TOTAL_CASSETTES - 1 do
    if testByteBit(diskBytes, i) then diskCount = diskCount + 1 end
  end

  local DISKS_PER_PAGE = 4
  local diskPages = (TOTAL_CASSETTES + DISKS_PER_PAGE - 1) // DISKS_PER_PAGE
  local diskPage = clamp(tonumber(ui and ui.diskPage) or 0, 0, diskPages - 1)
  local diskRows = {}
  local dStart = diskPage * DISKS_PER_PAGE
  for i = dStart, math.min(TOTAL_CASSETTES - 1, dStart + DISKS_PER_PAGE - 1) do
    local has = testByteBit(diskBytes, i)
    local trackPtr = has and readU32(ADDR.rom.cassetteStrs + i * 4) or nil
    local trackName = has and readCString(trackPtr, 24):upper() or HIDDEN
    if has and trackName == "" then trackName = string.format("TRACK %02d", i + 1) end
    diskRows[#diskRows + 1] = {
      code = string.format("TRK %02d", i + 1),
      name = trackName,
      statusText = has and "UNLOCKED" or "LOCKED",
      on = has,
      off = not has,
    }
  end

  return {
    modules = modRows,
    charges = chargeRows,
    keyItems = keyRows,
    cassettes = diskRows,
    fruitCount = fruitCount,
    keyCountText = string.format("%d", #allKeys),
    keyPageText = string.format("%d/%d", keyPage + 1, keyPages),
    prevKeyPage = tostring((keyPage - 1 + keyPages) % keyPages),
    nextKeyPage = tostring((keyPage + 1) % keyPages),
    diskCountText = string.format("%d/%d", diskCount, TOTAL_CASSETTES),
    diskPageText = string.format("%d/%d", diskPage + 1, diskPages),
    prevDiskPage = tostring((diskPage - 1 + diskPages) % diskPages),
    nextDiskPage = tostring((diskPage + 1) % diskPages),
    diskSummary = string.format("%d/%d", diskCount, TOTAL_CASSETTES),
    summary = string.format("%d/%d ITEMS · %d/%d DISKS", totalOwned, TOTAL_ITEMS, diskCount, TOTAL_CASSETTES),
  }, itemsBits, usedBits
end

-- ============================================================================
-- TAB 3: TASK MANAGER (ALL 50 ROM-VERIFIED EVALUATORS FROM 0x09E495C0)
-- ============================================================================
local function evalAllTasks(itemsBits, usedBits)
  local base = ADDR.saveBase
  return TASKS.evaluateAll({
    u8 = function(off) return readU8(base + off) end,
    u16 = function(off) return readU16(base + off) end,
    u32 = function(off) return readU32(base + off) end,
    pop32 = popcount32,
    itemOwned = function(id) return testByteBit(itemsBits, id) end,
    itemUsed = function(id) return testByteBit(usedBits, id) end,
  })
end

local function buildQuestsState(allTasks, ui)
  local allActive, completed = {}, {}

  for _, t in ipairs(allTasks) do
    local title = readMasterString(t.titleId)
    if title == "" then title = string.format("TASK #%02d", t.id) end
    local sub = readMasterString(t.subId)
    if t.done then
      completed[#completed + 1] = {
        title = title:upper(),
        planet = t.planet,
        step = (sub ~= "" and sub) or "COMPLETED",
        done = true,
      }
    else
      local stepText = t.target > 1
        and string.format("%s (%d/%d)", sub ~= "" and sub or "Progress", t.cur, t.target)
        or (sub ~= "" and sub or "In progress")
      allActive[#allActive + 1] = {
        title = title:upper(),
        planet = t.planet,
        step = stepText,
        done = false,
      }
    end
  end

  local PER_PAGE = 3
  local pages = math.max(1, (#allActive + PER_PAGE - 1) // PER_PAGE)
  local page = clamp(tonumber(ui and ui.questPage) or 0, 0, pages - 1)
  local activeSlice = {}
  local qStart = page * PER_PAGE + 1
  for i = qStart, math.min(#allActive, qStart + PER_PAGE - 1) do
    activeSlice[#activeSlice + 1] = allActive[i]
  end

  local doneSlice = {}
  for i = 1, math.min(#completed, 2) do
    doneSlice[i] = completed[i]
  end

  local completePct = math.floor((#completed * 100) / TOTAL_TASKS)
  return {
    active = activeSlice,
    completed = doneSlice,
    pct = math.min(1, #completed / TOTAL_TASKS),
    hasPages = pages > 1,
    pageText = string.format("%d/%d", page + 1, pages),
    prevPage = tostring((page - 1 + pages) % pages),
    nextPage = tostring((page + 1) % pages),
    summary = string.format("%d%% · %d ACTIVE · %d DONE", completePct, #allActive, #completed),
  }
end

-- ============================================================================
-- TAB 4: COLLECT (FRIEND CARDS + GALAXY COLLECTIBLES STRIP)
-- ============================================================================
local function getFriendCardMeta(idx)
  local entry = ADDR.rom.friendTable + idx * 24
  local name = readMasterString(readU16(entry))
  local role = readMasterString(readU16(entry + 2))
  local goal = readMasterString(readU16(entry + 4))
  return
    (name ~= "" and name:upper()) or string.format("FRIEND #%02d", idx + 1),
    (role ~= "" and role:upper()) or "VERIFIED",
    (goal ~= "" and goal) or "Befriended!"
end

local function buildCardsState(raw, ui)
  local CARDS_PER_PAGE = 12
  local cardPages = (TOTAL_FRIEND_CARDS + CARDS_PER_PAGE - 1) // CARDS_PER_PAGE
  local cardPage = clamp(tonumber(ui and ui.cardPage) or 0, 0, cardPages - 1)
  local selIdx = clamp(tonumber(ui and ui.selectedCard) or 0, 0, TOTAL_FRIEND_CARDS - 1)

  local bitCount = 0
  for i = 0, TOTAL_FRIEND_CARDS - 1 do
    if testByteBit(raw, i) then bitCount = bitCount + 1 end
  end

  local list = {}
  local cStart = cardPage * CARDS_PER_PAGE
  for i = cStart, math.min(TOTAL_FRIEND_CARDS - 1, cStart + CARDS_PER_PAGE - 1) do
    local owned = testByteBit(raw, i)
    local num = string.format("#%02d", i + 1)
    list[#list + 1] = {
      idx = tostring(i),
      num = num,
      owned = owned,
      selected = (i == selIdx),
    }
  end

  local selNum = string.format("#%02d", selIdx + 1)
  local selected
  if testByteBit(raw, selIdx) then
    local name, role, goal = getFriendCardMeta(selIdx)
    local art = decodeRomSprite(196 + selIdx, 32, 10)
    selected = {
      num = selNum,
      name = name,
      role = role,
      goal = goal,
      hasArt = art ~= nil,
      art = art or "",
    }
  else
    selected = {
      num = selNum,
      name = HIDDEN,
      role = "UNCOLLECTED",
      goal = "Tap a collected card.",
      hasArt = false,
      art = "",
    }
  end

  local ownedCount = readU8(ADDR.friendCardCount)
  if ownedCount == 0 and bitCount > 0 then ownedCount = bitCount end
  local pct = math.min(1, ownedCount / TOTAL_FRIEND_CARDS)

  return {
    list = list,
    countText = string.format("%d/%d", ownedCount, TOTAL_FRIEND_CARDS),
    pctText = string.format("%d%%", math.floor(pct * 100)),
    pct = pct,
    pageText = string.format("%d/%d", cardPage + 1, cardPages),
    prevPage = tostring((cardPage - 1 + cardPages) % cardPages),
    nextPage = tostring((cardPage + 1) % cardPages),
    selected = selected,
  }
end

local function buildCollectTotals(fruitCount)
  local chests = popcount32(readU32(ADDR.chestsBits))
  local chkpts = popcount32(readU32(ADDR.checkpointsBits)) + popcount32(readU32(ADDR.checkpointsBits + 4))
  local beasties = readU8(ADDR.beastiesCount)
  return {
    chests = string.format("%d/%d", math.min(chests, TOTAL_CHESTS), TOTAL_CHESTS),
    fruits = string.format("%d/%d", math.min(fruitCount, TOTAL_FRUITS), TOTAL_FRUITS),
    chkpts = string.format("%d/%d", math.min(chkpts, TOTAL_CHECKPOINTS), TOTAL_CHECKPOINTS),
    beasties = string.format("%d/%d", math.min(beasties, TOTAL_BEASTIES), TOTAL_BEASTIES),
  }
end

-- ============================================================================
-- TAB 4 REVAMP (v0.7.5): 2x4 SPLIT LIST + SCROLLABLE PLANET COUNTS + SCORECARDS
-- ============================================================================
local planetFriendIdsCache = nil

local function getPlanetFriendIds()
  if planetFriendIdsCache then return planetFriendIdsCache end
  local byPlanet = {}
  local assigned = {}

  -- Read P13 (Echelon Mega Mall) first so its 4 cards are not double-counted in P12
  local readOrder = { 13, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16, 17, 18 }
  for _, p in ipairs(readOrder) do
    byPlanet[p] = {}
    local entry = ADDR.rom.planetTable + p * 16
    local fCount = readU16(entry + 4)
    local fPtr = readU32(entry + 8)
    if fCount > 0 and fCount <= 16 and fPtr >= 0x08000000 and fPtr < 0x0A000000 then
      local ids = mem.read(fPtr + 4, fCount)
      for k = 1, fCount do
        local fid = string.byte(ids, k)
        if not assigned[fid] then
          assigned[fid] = p
          byPlanet[p][#byPlanet[p] + 1] = fid
        end
      end
    end
  end

  -- Apply wiki/extended overrides (ensures all 67 Friend Cards are assigned uniquely)
  for fid, p in pairs(COLLECT_DATA.friendPlanetOverride) do
    local prev = assigned[fid]
    if prev and prev ~= p and byPlanet[prev] then
      for i = #byPlanet[prev], 1, -1 do
        if byPlanet[prev][i] == fid then
          table.remove(byPlanet[prev], i)
        end
      end
    end
    if prev ~= p then
      byPlanet[p] = byPlanet[p] or {}
      byPlanet[p][#byPlanet[p] + 1] = fid
      assigned[fid] = p
    end
  end

  planetFriendIdsCache = byPlanet
  return byPlanet
end

local function fmtNumber(n)
  local s = tostring(math.floor(n or 0))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

local function fmtTime(sec)
  if not sec or sec <= 0 then return "--" end
  local m = sec // 60
  local s = sec % 60
  return string.format("%d:%02d", m, s)
end

local function rankFromQ8(score, maxScore)
  if not score or score <= 0 or not maxScore or maxScore <= 0 then return "--", false end
  local best = 1
  for idx = 14, 1, -1 do
    local thresh = (maxScore * COLLECT_DATA.rankQ8[idx]) >> 8
    if score >= thresh then
      best = idx
      break
    end
  end
  return COLLECT_DATA.rankLabels[best], true
end

local function rankPoopsweeper(sec)
  if not sec or sec <= 0 then return "--", false end
  if sec <= 10 then return "S+", true
  elseif sec <= 15 then return "S", true
  elseif sec <= 20 then return "A+", true
  elseif sec <= 25 then return "A", true
  elseif sec <= 30 then return "B+", true
  elseif sec <= 35 then return "B", true
  elseif sec <= 40 then return "C+", true
  elseif sec <= 50 then return "C", true
  elseif sec <= 60 then return "D+", true
  elseif sec <= 70 then return "D", true
  elseif sec <= 85 then return "E+", true
  elseif sec <= 100 then return "E", true
  else return "F", true end
end

local function rankLilacForce(score)
  if not score or score <= 0 then return "--", false end
  if score == 9999999 then return "MAX", true
  elseif score > 390463 then return "S+", true
  elseif score > 99999 then return "S", true
  elseif score > 89999 then return "A+", true
  elseif score > 79999 then return "A", true
  elseif score > 69999 then return "B+", true
  elseif score > 59999 then return "B", true
  elseif score > 49999 then return "C+", true
  elseif score > 39999 then return "C", true
  elseif score > 29999 then return "D+", true
  elseif score > 19999 then return "D", true
  elseif score > 14999 then return "E+", true
  elseif score > 9999 then return "E", true
  else return "F", true end
end

local function rankBurgerSpc(score)
  if not score or score <= 0 then return "--", false end
  if score > 255999999 then return "MAX", true
  elseif score > 2559999 then return "S+", true
  elseif score > 1919999 then return "S", true
  elseif score > 1279999 then return "A+", true
  elseif score > 767999 then return "A", true
  elseif score >= 512000 then return "B+", true
  elseif score > 383999 then return "B", true
  elseif score >= 256000 then return "C+", true
  elseif score >= 204800 then return "C", true
  elseif score >= 153600 then return "D+", true
  elseif score >= 102400 then return "D", true
  elseif score >= 51200 then return "E+", true
  elseif score >= 25600 then return "E", true
  else return "F", true end
end

local function fmtCountCell(cur, tot)
  if tot <= 0 then
    return "-", false, true
  end
  return string.format("%d/%d", cur, tot), (cur >= tot), false
end

local function buildCollectState(itemsBits, friendCardsBytes, planetIdx, ui)
  local view = (ui and ui.collectView) or "home"
  if view ~= "home" and view ~= "planets" and view ~= "games" then view = "home" end
  local showMgHints = (ui and ui.mgHints) == "1"

  -- Gather totals for all 8 collectables
  local chkLo = readU32(ADDR.checkpointsBits)
  local chkHi = readU32(ADDR.checkpointsBits + 4)
  local chkCount = math.min(popcount32(chkLo) + popcount32(chkHi), TOTAL_CHECKPOINTS)

  local frCount = readU8(ADDR.friendCardCount)
  if frCount == 0 then
    for i = 0, TOTAL_FRIEND_CARDS - 1 do
      if testByteBit(friendCardsBytes, i) then frCount = frCount + 1 end
    end
  end
  frCount = math.min(frCount, TOTAL_FRIEND_CARDS)

  local diskBytes = readBytes(ADDR.cassettesFlags, 8)
  local diskCount = 0
  for i = 0, TOTAL_CASSETTES - 1 do
    if testByteBit(diskBytes, i) then diskCount = diskCount + 1 end
  end

  local chestsMask = readU32(ADDR.chestsBits)
  local chestCount = math.min(popcount32(chestsMask), TOTAL_CHESTS)

  local fruitCount = 0
  for _, f in ipairs(COLLECT_DATA.fruits) do
    if testByteBit(itemsBits, f.id) then fruitCount = fruitCount + 1 end
  end

  local pookiCount = 0
  for _, iid in ipairs(COLLECT_DATA.pookiIds) do
    if testByteBit(itemsBits, iid) then pookiCount = pookiCount + 1 end
  end

  local beastieCount = math.min(readU8(ADDR.beastiesCount), TOTAL_BEASTIES)

  local fishMask = readU16(ADDR.fishBits)
  local fishCount = math.min(popcount32(fishMask), TOTAL_FISH)

  -- Left column: 4 planet-tracked collectables
  local planetList = {
    { count = string.format("%d/%d", frCount, TOTAL_FRIEND_CARDS), title = "Friendship Cards", complete = frCount >= TOTAL_FRIEND_CARDS },
    { count = string.format("%d/%d", diskCount, TOTAL_CASSETTES),  title = "Cassettes",        complete = diskCount >= TOTAL_CASSETTES },
    { count = string.format("%d/%d", chestCount, TOTAL_CHESTS),    title = "Chests",           complete = chestCount >= TOTAL_CHESTS },
    { count = string.format("%d/%d", fruitCount, TOTAL_FRUITS),    title = "Fruit",            complete = fruitCount >= TOTAL_FRUITS },
  }

  -- Right column: 4 global / single-location collectables
  local globalList = {
    { count = string.format("%d/%d", chkCount, TOTAL_CHECKPOINTS), title = "Checkpoints",           complete = chkCount >= TOTAL_CHECKPOINTS },
    { count = string.format("%d/%d", beastieCount, TOTAL_BEASTIES), title = "Beasties",             complete = beastieCount >= TOTAL_BEASTIES },
    { count = string.format("%d/%d", pookiCount, TOTAL_POOKI),     title = "Pooki Packs",           complete = pookiCount >= TOTAL_POOKI },
    { count = string.format("%d/%d", fishCount, TOTAL_FISH),       title = "Fish (Saltsoup Basin)", complete = fishCount >= TOTAL_FISH },
  }

  -- Scrollable Planet / Area Counts table (built when viewing planets)
  local planetRows = {}
  if view == "planets" then
    local pfIds = getPlanetFriendIds()
    local r2p = COLLECT_DATA.roomToPlanet

    local diskCur, diskTot = {}, {}
    local worldDiskOwned = 0
    for _, d in ipairs(COLLECT_DATA.diskItems) do
      local pid = r2p[d.room] or 0
      diskTot[pid] = (diskTot[pid] or 0) + 1
      if testByteBit(itemsBits, d.id) then
        diskCur[pid] = (diskCur[pid] or 0) + 1
        worldDiskOwned = worldDiskOwned + 1
      end
    end

    local chestCur, chestTot = {}, {}
    for _, c in ipairs(COLLECT_DATA.chests) do
      local pid = r2p[c.room] or 0
      chestTot[pid] = (chestTot[pid] or 0) + 1
      if testBit(chestsMask, c.bit) then
        chestCur[pid] = (chestCur[pid] or 0) + 1
      end
    end

    local fruitCur, fruitTot = {}, {}
    for _, f in ipairs(COLLECT_DATA.fruits) do
      local pid = r2p[f.room] or 0
      fruitTot[pid] = (fruitTot[pid] or 0) + 1
      if testByteBit(itemsBits, f.id) then
        fruitCur[pid] = (fruitCur[pid] or 0) + 1
      end
    end

    for _, p in ipairs(COLLECT_DATA.planets) do
      local pid = p.id
      local fids = pfIds[pid] or {}
      local fOwned = 0
      for _, fid in ipairs(fids) do
        if testByteBit(friendCardsBytes, fid) then fOwned = fOwned + 1 end
      end

      local cText, cDone, cEmpty = fmtCountCell(fOwned, #fids)
      local dText, dDone, dEmpty = fmtCountCell(diskCur[pid] or 0, diskTot[pid] or 0)
      local hText, hDone, hEmpty = fmtCountCell(chestCur[pid] or 0, chestTot[pid] or 0)
      local rText, rDone, rEmpty = fmtCountCell(fruitCur[pid] or 0, fruitTot[pid] or 0)

      planetRows[#planetRows + 1] = {
        name = p.name,
        sub = p.code .. " · " .. p.rooms,
        isCurrent = (pid == planetIdx),
        isOther = false,
        cards = cText,  cardsDone = cDone,  cardsEmpty = cEmpty,
        disks = dText,  disksDone = dDone,  disksEmpty = dEmpty,
        chests = hText, chestsDone = hDone, chestsEmpty = hEmpty,
        fruits = rText, fruitsDone = rDone, fruitsEmpty = rEmpty,
      }
    end

    -- Final row: Other / Story cassette unlocks so Cassettes sum cleanly to 46/46
    local otherTot = TOTAL_CASSETTES - #COLLECT_DATA.diskItems
    local otherCur = clamp(diskCount - worldDiskOwned, 0, otherTot)
    local oText, oDone, oEmpty = fmtCountCell(otherCur, otherTot)
    planetRows[#planetRows + 1] = {
      name = "OTHER / STORY",
      sub = "STORY & NON-PICKUP UNLOCKS",
      isCurrent = false,
      isOther = true,
      cards = "-",  cardsDone = false,  cardsEmpty = true,
      disks = oText, disksDone = oDone, disksEmpty = oEmpty,
      chests = "-", chestsDone = false, chestsEmpty = true,
      fruits = "-", fruitsDone = false, fruitsEmpty = true,
    }
  end

  -- Minigame Scorecards (2x3 grid)
  local poopWins = readU16(ADDR.poopWins)
  local poopBest = readU16(ADDR.poopBest)
  local poopRank, poopHas = rankPoopsweeper(poopBest)

  local fishPct = math.floor((fishCount * 100) / TOTAL_FISH)

  local rhy0 = readU32(ADDR.rhythm0)
  local rhy1 = readU32(ADDR.rhythm1)
  local rhy2 = readU32(ADDR.rhythm2)
  local rhy3 = readU32(ADDR.rhythm3)
  local wRank, wHas = rankFromQ8(rhy0, COLLECT_DATA.rhythmMax[1])
  local tRank, tHas = rankFromQ8(rhy1, COLLECT_DATA.rhythmMax[2])

  local bStd = readU32(ADDR.burgerStd)
  local bSpc = readU32(ADDR.burgerSpc)
  local bRank, bHas = rankBurgerSpc(bSpc)

  local lilac = readU32(ADDR.lilacScore)
  local lRank, lHas = rankLilacForce(lilac)

  local games = {
    {
      title = "POOPSWEEPER",
      rank = poopRank,
      hasRank = poopHas,
      line1 = string.format("BEST: %s", fmtTime(poopBest)),
      line2 = string.format("WINS: %d / 5", math.min(poopWins, 99)),
      loc = "pawsOS",
      showHint = showMgHints,
    },
    {
      title = "FISHING",
      rank = (fishCount >= TOTAL_FISH) and "MAX" or string.format("%d%%", fishPct),
      hasRank = fishCount > 0,
      line1 = string.format("SPECIES: %d / %d", fishCount, TOTAL_FISH),
      line2 = (fishCount >= TOTAL_FISH) and "ZOOTEL COMPLETE" or "BLUE YAMO QUEST",
      loc = "SALTSOUP BASIN",
      showHint = showMgHints,
    },
    {
      title = "WOOFER",
      rank = wRank,
      hasRank = wHas,
      line1 = string.format("STD: %s", rhy0 > 0 and fmtNumber(rhy0) or "--"),
      line2 = string.format("SPC: %s", rhy2 > 0 and fmtNumber(rhy2) or "--"),
      loc = "RESONARION · TOWER",
      showHint = showMgHints,
    },
    {
      title = "TWEETER",
      rank = tRank,
      hasRank = tHas,
      line1 = string.format("STD: %s", rhy1 > 0 and fmtNumber(rhy1) or "--"),
      line2 = string.format("SPC: %s", rhy3 > 0 and fmtNumber(rhy3) or "--"),
      loc = "RESONARION · TOWER",
      showHint = showMgHints,
    },
    {
      title = "BURGERDOG",
      rank = bRank,
      hasRank = bHas,
      line1 = string.format("STD: %s", bStd > 0 and fmtNumber(bStd) or "--"),
      line2 = string.format("SPC: %s", bSpc > 0 and fmtNumber(bSpc) or "--"),
      loc = "ECHELON L. RES.",
      showHint = showMgHints,
    },
    {
      title = "LILAC FORCE",
      rank = lRank,
      hasRank = lHas,
      line1 = string.format("HI: %s", lilac > 0 and fmtNumber(lilac) or "--"),
      line2 = "S-RANK: 100,000+",
      loc = "ECHELON L. RES.",
      showHint = showMgHints,
    },
  }

  return {
    isHome = (view == "home"),
    isPlanets = (view == "planets"),
    isGames = (view == "games"),
    planetList = planetList,
    globalList = globalList,
    planets = planetRows,
    games = games,
    mgHints = showMgHints,
    nextMgHints = showMgHints and "0" or "1",
    mgHintBtnText = showMgHints and "HIDE LOC" or "SHOW LOC",
  }
end

-- ============================================================================
-- GALAXY DESTINATION BRIEFING (MAP TAB OVERLAY WHEN CHOOSING A PLANET)
-- ============================================================================
local PLANET_TASK_TAG = {
  [2] = "OUTPOST",
  [3] = "SCRAP",
  [4] = "ZANDUNIA",
  [5] = "JUNGLE",
  [6] = "WYTCH",
  [7] = "TEMPLE",
  [8] = "ZOOTEL",
  [9] = "RESONARION",
  [10] = "PRISON",
  [11] = "ECHELON",
  [12] = "ECHELON",
  [13] = "ECHELON",
  [14] = "ECHELON",
  [15] = "ECHELON",
  [16] = "XENOLITH",
  [17] = "SALTSOUP",
}

local planetMetaById = nil
local function getPlanetMeta(pid)
  if not planetMetaById then
    planetMetaById = {}
    for _, p in ipairs(COLLECT_DATA.planets) do
      planetMetaById[p.id] = p
    end
  end
  return planetMetaById[pid]
end

local planetRoomsCache = nil
local function getPlanetRooms(pid)
  if not planetRoomsCache then
    planetRoomsCache = {}
    for rid, p in pairs(COLLECT_DATA.roomToPlanet) do
      if p > 0 then
        local list = planetRoomsCache[p]
        if not list then
          list = {}
          planetRoomsCache[p] = list
        end
        list[#list + 1] = rid
      end
    end
  end
  return planetRoomsCache[pid] or {}
end

local function buildTravelState(itemsBits, allTasks, friendCardsBytes, currentPlanetIdx)
  local uiMode = readU8(ADDR.uiMode)
  local bannerSt = readU8(ADDR.destBannerState)
  local nodeId = readU8(ADDR.destHoveredNode)

  local pid = 0
  if uiMode == 5 and bannerSt ~= 0 and nodeId >= 1 and nodeId <= 15 then
    local landRoom = readU32(ADDR.rom.galaxyNodeTable + nodeId * 16 + 12)
    if landRoom <= 53 then
      pid = COLLECT_DATA.roomToPlanet[landRoom] or 0
    end
  end

  if pid <= 0 then
    return {
      active = false,
      notActive = true,
      name = "",
      code = "",
      isCurrent = false,
      mappedText = "0%",
      mappedRatio = 0,
      stats = {},
      tasks = {},
      hasTasks = false,
      noTasks = true,
      taskMeta = "ALL CLEAR",
      hasMinigame = false,
      minigameTitle = "",
      minigameText = "",
    }
  end

  local meta = getPlanetMeta(pid)
  local pInfo = getPlanetInfo(pid, friendCardsBytes)
  local pName = (meta and meta.name) or pInfo.name
  local pCode = (meta and meta.code) or pInfo.code

  -- Planet-wide mapped % across all rooms belonging to this planet
  local rooms = getPlanetRooms(pid)
  local expSectors, totSectors = 0, 0
  for _, rid in ipairs(rooms) do
    local _, _, _, rTot = getRoomDescriptor(rid)
    if rTot and rTot > 0 then
      local mask = readU32(ADDR.mapExploredBase + rid * 4)
      expSectors = expSectors + math.min(popcount32(mask), rTot)
      totSectors = totSectors + rTot
    end
  end
  local mappedPct = (totSectors > 0) and clamp(math.floor((expSectors * 100) / totSectors), 0, 100) or 0

  -- Per-planet collectable counts
  local r2p = COLLECT_DATA.roomToPlanet
  local pfIds = getPlanetFriendIds()[pid] or {}
  local fOwned = 0
  for _, fid in ipairs(pfIds) do
    if testByteBit(friendCardsBytes, fid) then fOwned = fOwned + 1 end
  end

  local dOwned, dTot = 0, 0
  for _, d in ipairs(COLLECT_DATA.diskItems) do
    if r2p[d.room] == pid then
      dTot = dTot + 1
      if testByteBit(itemsBits, d.id) then dOwned = dOwned + 1 end
    end
  end

  local chestsMask = readU32(ADDR.chestsBits)
  local cOwned, cTot = 0, 0
  for _, c in ipairs(COLLECT_DATA.chests) do
    if r2p[c.room] == pid then
      cTot = cTot + 1
      if testBit(chestsMask, c.bit) then cOwned = cOwned + 1 end
    end
  end

  local frOwned, frTot = 0, 0
  for _, f in ipairs(COLLECT_DATA.fruits) do
    if r2p[f.room] == pid then
      frTot = frTot + 1
      if testByteBit(itemsBits, f.id) then frOwned = frOwned + 1 end
    end
  end

  local chkLo = readU32(ADDR.checkpointsBits)
  local chkHi = readU32(ADDR.checkpointsBits + 4)
  local ckOwned, ckTot, ckSeen = 0, 0, {}
  for _, ck in ipairs(COLLECT_DATA.checkpoints) do
    if r2p[ck.room] == pid and not ckSeen[ck.bit] then
      ckSeen[ck.bit] = true
      ckTot = ckTot + 1
      local bitSet = (ck.bit < 32) and testBit(chkLo, ck.bit) or testBit(chkHi, ck.bit - 32)
      if bitSet then ckOwned = ckOwned + 1 end
    end
  end

  local function makeStat(label, cur, tot)
    local val, done, empty = fmtCountCell(cur, tot)
    return { label = label, value = val, done = done, empty = empty }
  end

  local stats = {
    makeStat("CARDS", fOwned, #pfIds),
    makeStat("DISKS", dOwned, dTot),
    makeStat("CHESTS", cOwned, cTot),
    makeStat("FRUIT", frOwned, frTot),
    makeStat("CHKPTS", ckOwned, ckTot),
  }

  -- Open tasks for this planet (up to 3)
  local taskTag = PLANET_TASK_TAG[pid]
  local openTasks = {}
  local openCount = 0
  if taskTag then
    for _, t in ipairs(allTasks) do
      if t.planet == taskTag and not t.done then
        openCount = openCount + 1
        if #openTasks < 3 then
          local title = readMasterString(t.titleId)
          if title == "" then title = string.format("TASK #%02d", t.id) end
          local sub = readMasterString(t.subId)
          local stepText = t.target > 1
            and string.format("%s (%d/%d)", sub ~= "" and sub or "Progress", t.cur, t.target)
            or (sub ~= "" and sub or "In progress")
          openTasks[#openTasks + 1] = {
            title = title:upper(),
            step = stepText,
          }
        end
      end
    end
  end

  -- Minigame callout for planets hosting minigames
  local hasMinigame, mgTitle, mgText = false, "", ""
  if pid == 9 then
    local wRank = rankFromQ8(readU32(ADDR.rhythm0), COLLECT_DATA.rhythmMax[1])
    local tRank = rankFromQ8(readU32(ADDR.rhythm1), COLLECT_DATA.rhythmMax[2])
    hasMinigame = true
    mgTitle = "MUSIC TOWER"
    mgText = string.format("WOOFER %s · TWEETER %s", wRank, tRank)
  elseif pid == 12 then
    local bRank = rankBurgerSpc(readU32(ADDR.burgerSpc))
    local lRank = rankLilacForce(readU32(ADDR.lilacScore))
    hasMinigame = true
    mgTitle = "ARCADE"
    mgText = string.format("BURGERDOG %s · LILAC FORCE %s", bRank, lRank)
  elseif pid == 17 then
    local fishCount = math.min(popcount32(readU16(ADDR.fishBits)), TOTAL_FISH)
    hasMinigame = true
    mgTitle = "FISHING"
    mgText = string.format("%d / %d SPECIES CAUGHT", fishCount, TOTAL_FISH)
  end

  return {
    active = true,
    notActive = false,
    name = pName,
    code = pCode,
    isCurrent = (pid == currentPlanetIdx),
    mappedText = string.format("%d%%", mappedPct),
    mappedRatio = mappedPct / 100,
    stats = stats,
    tasks = openTasks,
    hasTasks = (#openTasks > 0),
    noTasks = (#openTasks == 0),
    taskMeta = (openCount > 0) and string.format("%d OPEN", openCount) or "NO OPEN TASKS",
    hasMinigame = hasMinigame,
    minigameTitle = mgTitle,
    minigameText = mgText,
  }
end

-- ============================================================================
-- LIFECYCLE HOOKS
-- ============================================================================
local function isGameLive()
  return readBytes(ADDR.saveMagic, 8) == SAVE_MAGIC
    and readU8(ADDR.inGame) ~= 0
    and readU32(ADDR.roomId) ~= 0
end

local function buildSnapshot(ui)
  local page = (ui and ui.page) or "map"
  local planetIdx = readU8(ADDR.planetId)
  local roomId = readU32(ADDR.roomId)
  local friendCardsBytes = readBytes(ADDR.friendCards, 9)
  local planet = getPlanetInfo(planetIdx, friendCardsBytes)

  local altActive, rawList, vecCount, totalOwned, altOwned = readActiveInventory()
  local inv = {
    altActive = altActive,
    rawList = rawList,
    vecCount = vecCount,
    totalOwned = totalOwned,
    altOwned = altOwned,
  }

  local shieldTaken = (readU8(ADDR.shieldEnabled) == 0) or (altActive and not altOwned[1])
  local stripMode = readU8(ADDR.gateStripMode)
  local blasterTaken = (stripMode == 2) or (altActive and not altOwned[0])
  local jetpackTaken = (stripMode == 1) or (altActive and not altOwned[2])

  local shieldTimer = readU32(ADDR.shieldTimer)
  local shieldDown = (not shieldTaken) and (shieldTimer ~= 0)
  local shieldOk = (not shieldTaken) and (not shieldDown)
  local shieldText = shieldTaken and "SHIELD TAKEN" or (shieldDown and "SHIELD DOWN" or "SHIELD OK")

  local itemsState, itemsBits, usedBits = buildItemsState(blasterTaken, shieldTaken, jetpackTaken, inv, ui)
  local allTasks = evalAllTasks(itemsBits, usedBits)

  local hasBlaster = testByteBit(itemsBits, 0)
  local hasShield  = testByteBit(itemsBits, 1)
  local hasJetpack = testByteBit(itemsBits, 2)
  local gems = readU32(ADDR.gems)

  return {
    ready = true,
    waiting = false,
    waitMessage = "Waiting for active Goodboy Galaxy gameplay...",
    nav = {
      map = page == "map",
      items = page == "items",
      tasks = page == "tasks",
      collect = page == "collect",
    },
    planet = planet,
    hud = {
      hpText = shieldText,
      blasterIcon = getItemSprite(0, "asset:ui/ic-blaster.png"),
      jetpackIcon = getItemSprite(2, "asset:ui/ic-jetpack.png"),
      shieldIcon  = getItemSprite(1, "asset:ui/ic-shield.png"),
      blasterOk = hasBlaster and not blasterTaken,
      blasterTaken = hasBlaster and blasterTaken,
      blasterOff = not hasBlaster,
      jetpackOk = hasJetpack and not jetpackTaken,
      jetpackTaken = hasJetpack and jetpackTaken,
      jetpackOff = not hasJetpack,
      shieldOk = hasShield and shieldOk,
      shieldDown = hasShield and shieldDown,
      shieldTaken = hasShield and shieldTaken,
      shieldOff = not hasShield,
      gemsText = tostring(gems),
    },
    map = buildMapState(planet, roomId, itemsBits, ui),
    travel = buildTravelState(itemsBits, allTasks, friendCardsBytes, planetIdx),
    items = itemsState,
    quests = buildQuestsState(allTasks, ui),
    cards = buildCardsState(friendCardsBytes, ui),
    totals = buildCollectTotals(itemsState.fruitCount),
    collect = buildCollectState(itemsBits, friendCardsBytes, planetIdx, ui),
  }
end

function update(ui)
  local live = isGameLive()
  local snap = buildSnapshot(ui)

  if not live then
    if ui and ui.openEarly == "1" then
      snap.ready = true
      snap.waiting = false
      return snap
    end
    snap.ready = false
    snap.waiting = true
    return snap
  end

  return snap
end
