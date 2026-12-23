-- Clean-room Task Manager evaluators for Goodboy Galaxy v1.4 (2GBP, CRC32 EC2C7F1D).
-- Derived from static analysis of ROM 0x09E495C0 (all 50 tasks: 0..49).
-- Contains only numeric v1.4 ROM string IDs, gSaveData offsets, bitmasks, and targets.
-- All display strings are read at runtime from the player's own loaded ROM.

local TAB27_SUB = { [0] = 0x117, 0x117, 0x117, 0x118, 0x118, 0x118, 0x118, 0x119 }
local TAB38_TITLE = { [0] = 0x12F, 0x12F, 0x12F, 0x132, 0x134 }
local TAB38_SUB   = { [0] = 0x130, 0x130, 0x131, 0x133, 0x135 }

local M = {}

function M.evaluateAll(ctx)
  local u8 = ctx.u8
  local u16 = ctx.u16
  local u32 = ctx.u32
  local pop32 = ctx.pop32
  local own = ctx.itemOwned
  local used = ctx.itemUsed

  local function bit8(off, b)
    return ((u8(off) >> b) & 1) ~= 0
  end

  local function bit16(off, b)
    return ((u16(off) >> b) & 1) ~= 0
  end

  local function bit32(off, b)
    return ((u32(off) >> b) & 1) ~= 0
  end

  local function flagBit(baseOff, idx)
    return ((u8(baseOff + (idx >> 3)) >> (idx & 7)) & 1) ~= 0
  end

  local function countOwnedRange(a, b)
    local n = 0
    for id = a, b do
      if own(id) then n = n + 1 end
    end
    return n
  end

  local function countUsedRange(a, b)
    local n = 0
    for id = a, b do
      if used(id) then n = n + 1 end
    end
    return n
  end

  local function countOwnedList(list)
    local n = 0
    for i = 1, #list do
      if own(list[i]) then n = n + 1 end
    end
    return n
  end

  local out = {}
  local function add(id, planet, titleId, subId, cur, target, vis, weight)
    if not vis then return end
    out[#out + 1] = {
      id = id,
      planet = planet,
      titleId = titleId,
      subId = subId,
      cur = cur,
      target = target,
      done = (cur >= target),
      weight = weight or 100,
    }
  end

  -- Task 00: Find / Deliver spare parts (The Outpost)
  do
    local vis = bit8(0x0FE, 0)
    local o = countOwnedRange(114, 117)
    local u = countUsedRange(114, 117)
    if o > 2 then
      add(0, "OUTPOST", 0x0C0, 0x0C1, (u > 0) and 1 or 0, 1, vis, 100)
    else
      add(0, "OUTPOST", 0x0BE, 0x0BF, o, 3, vis, 100)
    end
  end

  -- Task 01: Find tuff-stuff (Croxco Scrapheap)
  do
    local vis = bit8(0x249, 4)
    local o = countOwnedList({ 23, 33, 118, 119 })
    add(1, "SCRAP", 0x0C2, 0x0C3, o, 4, vis, 100)
  end

  -- Task 02: Deliver gloves to Crox (Croxco Scrapheap)
  do
    local anyF = flagBit(0x0FE, 4) or flagBit(0x0FE, 5) or flagBit(0x0FE, 6)
    local vis = anyF and own(23)
    add(2, "SCRAP", 0x0C4, 0x0C5, used(23) and 1 or 0, 1, vis, 120)
  end

  -- Task 03: Deliver jacket (Croxco Scrapheap)
  do
    local vis = bit16(0x248, 12) and own(33)
    add(3, "SCRAP", 0x0C6, 0x0C7, used(33) and 1 or 0, 1, vis, 120)
  end

  -- Task 04: Deliver sword parts (Croxco Scrapheap)
  do
    local o = countOwnedRange(118, 119)
    local u = countUsedRange(118, 119)
    local vis = bit8(0x249, 4) and (o > 1)
    add(4, "SCRAP", 0x0C8, 0x0C9, (u > 1) and 1 or 0, 1, vis, 120)
  end

  -- Task 05: Find / Deliver Pooki for Starbi (Zandunia)
  do
    local vis = bit8(0x24C, 3)
    local o = countOwnedRange(100, 109)
    local u = countUsedRange(100, 109)
    if o <= 4 then
      add(5, "ZANDUNIA", 0x0CA, 0x0CB, o, 5, vis, 100)
    elseif u <= 4 then
      add(5, "ZANDUNIA", 0x0CC, 0x0CD, 0, 1, vis, 120)
    elseif o <= 9 then
      add(5, "ZANDUNIA", 0x0CE, 0x0CF, o, 10, vis, 50)
    else
      add(5, "ZANDUNIA", 0x0D0, 0x0D1, (u > 9) and 1 or 0, 1, vis, 50)
    end
  end

  -- Task 06: Find / Deliver battery to Bones (Croxco Scrapheap)
  do
    local vis = bit8(0x249, 2)
    if own(14) then
      add(6, "SCRAP", 0x0D4, 0x0D5, used(14) and 1 or 0, 1, vis, 120)
    else
      add(6, "SCRAP", 0x0D2, 0x0D3, 0, 1, vis, 50)
    end
  end

  -- Task 07: Find / Deliver bone for Whippy (Zandunia)
  do
    local vis = bit8(0x24D, 3)
    if own(120) then
      add(7, "ZANDUNIA", 0x0D8, 0x0D9, used(120) and 1 or 0, 1, vis, 120)
    else
      add(7, "ZANDUNIA", 0x0D6, 0x0D7, 0, 1, vis, 50)
    end
  end

  -- Task 08: Find / Deliver light bulb to Precise's cave (Rumbly Jungle)
  do
    local vis = bit8(0x256, 4)
    if own(20) then
      add(8, "JUNGLE", 0x0DC, 0x0DD, used(20) and 1 or 0, 1, vis, 120)
    else
      add(8, "JUNGLE", 0x0DA, 0x0DB, 0, 1, vis, 50)
    end
  end

  -- Task 09: Reunite Jeeko & Teeko (Rumbly Jungle)
  do
    local vis = bit8(0x256, 1)
    local done = bit8(0x059, 1)
    add(9, "JUNGLE", 0x0DE, done and 0x0E0 or 0x0DF, done and 1 or 0, 1, vis, 120)
  end

  -- Task 10: Explore / Escape the dark cave (Rumbly Jungle)
  do
    local hasPooki = bit8(0x062, 1)
    local caveFlag = bit16(0x256, 8)
    local titleId = (hasPooki or caveFlag) and 0x0E2 or 0x0E1
    local escaped = bit8(0x121, 3)
    local bearFlag = bit8(0x121, 2)
    local enteredFlag = bit8(0x101, 2)
    local bulbUsed = bit8(0x067, 4)
    local vis, subId = false, 0x0E3
    if escaped then
      vis = hasPooki or bulbUsed
      subId = 0x0E7
    elseif bearFlag then
      vis = hasPooki or bulbUsed
      subId = 0x0E6
    elseif enteredFlag then
      vis = hasPooki or bulbUsed
      subId = 0x0E6
    elseif hasPooki then
      vis = true
      subId = 0x0E5
    else
      vis = bulbUsed
      subId = caveFlag and 0x0E4 or 0x0E3
    end
    add(10, "JUNGLE", titleId, subId, escaped and 1 or 0, 1, vis, 150)
  end

  -- Task 11: Investigate crater (Rumbly Jungle)
  do
    local vis = bit8(0x101, 5)
    local done = bit8(0x121, 5)
    add(11, "JUNGLE", 0x0E8, done and 0x0EA or 0x0E9, done and 1 or 0, 1, vis, 100)
  end

  -- Task 12: Search / Clear warehouse (Rumbly Jungle)
  do
    local a0 = bit8(0x101, 7) and 1 or 0
    local a1 = bit8(0x102, 0) and 1 or 0
    local a2 = bit8(0x102, 1) and 1 or 0
    local vis = (a0 + a1 + a2) > 0
    local b0 = bit8(0x121, 7) and 1 or 0
    local b1 = bit8(0x122, 0) and 1 or 0
    local b2 = bit8(0x122, 1) and 1 or 0
    local anyDone = (b0 + b1 + b2) > 0
    local gotItem = bit8(0x061, 4)
    if anyDone and not gotItem then
      add(12, "JUNGLE", 0x0EB, 0x0ED, 0, 1, vis, 70)
    elseif b2 ~= 0 then
      add(12, "JUNGLE", 0x0EC, 0x0F1, 19, 19, vis, 100)
    elseif b1 ~= 0 then
      add(12, "JUNGLE", 0x0EC, 0x0F0, 1, 1, vis, 100)
    elseif anyDone and b0 ~= 0 then
      add(12, "JUNGLE", 0x0EC, 0x0EF, 0, 19, vis, 100)
    elseif bit16(0x24C, 1) then
      local cleared = (a0 + a1 + a2 > 0) and (19 - pop32(u32(0x250))) or 0
      add(12, "JUNGLE", 0x0EC, 0x0EE, cleared, 19, vis, 160)
    else
      add(12, "JUNGLE", 0x0EB, 0x0ED, 0, 1, vis, 100)
    end
  end

  -- Task 13: Raft across the sea (Zandunia)
  do
    local vis = flagBit(0x0FE, 36) or flagBit(0x0FE, 37) or flagBit(0x0FE, 38)
    local done = flagBit(0x11E, 36) and flagBit(0x11E, 37) and flagBit(0x11E, 38)
    add(13, "ZANDUNIA", 0x0F2, 0x0F3, done and 1 or 0, 1, vis, 75)
  end

  -- Task 14: Ghost hunt (Wytchberg)
  do
    local v = u16(0x248)
    local vis = (v & 1) ~= 0
    local c = ((v >> 5) & 1) + ((v >> 6) & 1) + ((v >> 7) & 1) + ((v >> 8) & 1)
    add(14, "WYTCH", 0x0F4, 0x0F5, c, 4, vis, 75)
  end

  -- Task 15: Buy the Shrink Ray (Wytchberg)
  do
    local vis = bit8(0x25A, 5)
    add(15, "WYTCH", 0x0F6, 0x0F7, own(7) and 1 or 0, 1, vis, 100)
  end

  -- Task 16: Find / Deliver magic herbs (Wytchberg)
  do
    local vis = bit8(0x25B, 1)
    local o = countOwnedRange(24, 31)
    local u = countUsedRange(24, 31)
    if o <= 4 then
      add(16, "WYTCH", 0x0F8, 0x0F9, o, 5, vis, 100)
    elseif u <= 4 then
      add(16, "WYTCH", 0x0FA, 0x0FB, 0, 1, vis, 120)
    elseif o <= 7 then
      add(16, "WYTCH", 0x0FC, 0x0F9, o, 8, vis, 50)
    else
      add(16, "WYTCH", 0x0FD, 0x0FB, (u > 7) and 1 or 0, 1, vis, 50)
    end
  end

  -- Task 17: Unlock / Explore treasure room (Totummy Temples)
  do
    local v = u32(0x260)
    local hasKey = bit8(0x059, 0)
    local vis = hasKey or (((v >> 10) & 1) ~= 0)
    local titleId = (((v >> 11) & 1) ~= 0) and 0x10A or 0x109
    local done = ((v >> 14) & 1) ~= 0
    add(17, "TEMPLE", titleId, 0x10B, done and 1 or 0, 1, vis, hasKey and 150 or 100)
  end

  -- Task 18: Ring the bells (Totummy Temples)
  do
    local v = u8(0x106)
    local vis = ((v & 7) ~= 0)
    local d = u8(0x126)
    local c = (d & 1) + ((d >> 1) & 1) + ((d >> 2) & 1)
    add(18, "TEMPLE", 0x0FE, 0x0FF, c, 3, vis, 110)
  end

  -- Task 19: Solve Totummy Temple (Totummy Temples)
  do
    local vis = bit8(0x106, 3)
    local done = bit8(0x260, 3)
    add(19, "TEMPLE", 0x100, 0x101, done and 1 or 0, 1, vis, 150)
  end

  -- Task 20: Gather the Toots (Resonarion)
  do
    local vis = flagBit(0x0FE, 68) or flagBit(0x0FE, 69) or flagBit(0x0FE, 70)
    local c = (flagBit(0x11E, 68) and 1 or 0) + (flagBit(0x11E, 69) and 1 or 0) + (flagBit(0x11E, 70) and 1 or 0)
    add(20, "RESONARION", 0x102, 0x103, c, 3, vis, 100)
  end

  -- Task 21: Repair Musicator (Resonarion)
  do
    local vis = bit8(0x107, 0)
    local b1 = bit8(0x265, 2) and 1 or 0
    local b2 = bit8(0x265, 3) and 1 or 0
    local comb = (b1 << 1) | b2
    local subId = (comb == 3) and 0x108 or (0x105 + comb)
    add(21, "RESONARION", 0x104, subId, b1 + b2, 2, vis, 100)
  end

  -- Task 22: Stack the cacti (Resonarion)
  do
    local vis = bit8(0x265, 4)
    local c = pop32(u8(0x2FD))
    local doneFlag = bit8(0x025, 5)
    if doneFlag or c <= 4 then
      add(22, "RESONARION", 0x10C, 0x10D, c + 1, 6, vis, 70)
    else
      add(22, "RESONARION", 0x10C, 0x10D, 0, 1, vis, 70)
    end
  end

  -- Task 23: Rescue Wilbo (Wytchberg)
  do
    local vis = bit8(0x25B, 2)
    local done = bit8(0x024, 0)
    add(23, "WYTCH", 0x10E, 0x10F, done and 1 or 0, 1, vis, 70)
  end

  -- Task 24: Banana drama (The Outpost)
  do
    local vis = u8(0x2FC) ~= 0
    local done = bit8(0x028, 6)
    add(24, "OUTPOST", 0x110, 0x111, done and 1 or 0, 1, vis, 50)
  end

  -- Task 25: Explore Bolly Nests (Resonarion)
  do
    local vis = bit8(0x103, 1)
    local a = u16(0x25A)
    local b = u32(0x2A8)
    local c = ((a >> 11) & 1) + ((a >> 12) & 1) + ((b >> 14) & 1) + ((b >> 20) & 1)
    if c == 4 and not bit8(0x123, 1) then
      add(25, "RESONARION", 0x112, 0x113, 0, 1, vis, 70)
    else
      add(25, "RESONARION", 0x112, 0x113, c, 4, vis, 70)
    end
  end

  -- Task 26: Deliver bomb parts (Lunar Penitentiary)
  do
    local u = countUsedRange(15, 19)
    local vis = (u > 0) or (u16(0x268) > 1)
    add(26, "PRISON", 0x114, 0x115, u, 5, vis, 101)
  end

  -- Task 27: Escape prison! (Lunar Penitentiary)
  do
    local st = u8(0x266)
    local vis = st > 1
    local subId = (st <= 7) and (TAB27_SUB[st] or 0x11A) or 0x11A
    add(27, "PRISON", 0x116, subId, (st == 10) and 1 or 0, 1, vis, 101)
  end

  -- Task 28: Collect / Deliver 10,000 shards (Echelon)
  do
    local shards = u32(0x01C)
    if shards > 10000 then shards = 10000 end
    if bit8(0x056, 4) then
      add(28, "ECHELON", 0x11B, 0x11C, 10000, 10000, true, 50)
    else
      local vis = bit8(0x278, 2)
      if shards >= 10000 then
        add(28, "ECHELON", 0x11D, 0x11E, 0, 1, vis, 120)
      else
        add(28, "ECHELON", 0x11B, 0x11C, shards, 10000, vis, 105)
      end
    end
  end

  -- Task 29: Fix the trains (Echelon)
  do
    local v = u32(0x278)
    local vis = (v & 3) ~= 0
    local done = ((v >> 5) & 1) ~= 0
    add(29, "ECHELON", 0x11F, done and 0x121 or 0x120, done and 1 or 0, 1, vis, 120)
  end

  -- Task 30: Find / Use access cards (Echelon)
  do
    local o = countOwnedRange(10, 13)
    local u = countUsedRange(10, 13)
    if o == 4 and u < 4 then
      add(30, "ECHELON", 0x137, 0x138, 0, 1, true, 200)
    else
      local vis = bit8(0x107, 6) or bit8(0x056, 4)
      add(30, "ECHELON", 0x136, 0x138, o, 4, vis, 102)
    end
  end

  -- Task 31: Ace Lilac Force (Echelon)
  do
    local vis = bit8(0x109, 6)
    local done = bit8(0x129, 6)
    add(31, "ECHELON", 0x139, 0x13A, done and 1 or 0, 1, vis, 99)
  end

  -- Task 32: Burgerdog (Echelon)
  do
    local vis = bit8(0x109, 5)
    local done = bit8(0x129, 5)
    add(32, "ECHELON", 0x122, done and 0x124 or 0x123, done and 1 or 0, 1, vis, 101)
  end

  -- Task 33: Clear the mall (Echelon)
  do
    local vis = bit8(0x109, 1)
    local done = bit8(0x129, 1)
    add(33, "ECHELON", 0x13B, 0x13C, done and 1 or 0, 1, vis, 101)
  end

  -- Task 34: Hide 'n' seek (Echelon)
  do
    local vis = bit8(0x109, 0)
    local done = bit8(0x129, 0)
    add(34, "ECHELON", 0x13D, done and 0x13F or 0x13E, done and 1 or 0, 1, vis, 101)
  end

  -- Task 35: Reach Echelon Upper (Echelon)
  do
    local vis = bit8(0x056, 4)
    local done = bit8(0x279, 0)
    add(35, "ECHELON", 0x125, 0x126, done and 1 or 0, 1, vis, 120)
  end

  -- Task 36: Get off this planet! / Escape Xenolith (Xenolith)
  do
    local st = u8(0x288)
    if st > 4 then
      add(36, "XENOLITH", 0x129, 0x12A, 1, 1, true, 110)
    else
      add(36, "XENOLITH", 0x127, 0x128, 0, 1, st > 0, 200)
    end
  end

  -- Task 37: Visit Echelon Council / Open Heaven's Gate (Echelon)
  do
    if bit8(0x128, 4) then
      add(37, "ECHELON", 0x12B, 0x12E, 1, 1, true, 200)
    elseif bit32(0x278, 9) then
      local fc = u8(0x020)
      if fc > 49 then
        add(37, "ECHELON", 0x12B, 0x12D, 0, 1, true, 200)
      else
        add(37, "ECHELON", 0x12B, 0x12C, fc, 50, true, 200)
      end
    else
      add(37, "ECHELON", 0x12F, 0x130, 0, 1, u8(0x288) > 4, 200)
    end
  end

  -- Task 38: Echelon Council battle (Echelon)
  do
    local st = u8(0x289)
    local vis = bit8(0x128, 4)
    local tId = TAB38_TITLE[st] or 0x134
    local sId = TAB38_SUB[st] or 0x135
    add(38, "ECHELON", tId, sId, (st == 4) and 1 or 0, 1, vis, 300)
  end

  -- Task 39: Orange Hunt / Orange Pursuit (The Outpost)
  do
    local vis = bit8(0x10B, 3)
    local o = countOwnedRange(38, 67)
    local u = countUsedRange(38, 67)
    if o <= 21 then
      add(39, "OUTPOST", 0x140, 0x141, o, 22, vis, 100)
    elseif not bit8(0x12A, 6) then
      add(39, "OUTPOST", 0x142, 0x143, 0, 1, vis, 100)
    elseif o < 30 then
      add(39, "OUTPOST", 0x144, 0x145, o, 30, vis, 100)
    elseif u < 30 then
      add(39, "OUTPOST", 0x142, 0x143, 0, 1, vis, 100)
    else
      add(39, "OUTPOST", 0x144, 0x146, 1, 1, vis, 100)
    end
  end

  -- Task 40: Find Azure's Stuff / Deliver alien tech (The Outpost)
  do
    local o = countOwnedRange(35, 37)
    if o < 3 then
      add(40, "OUTPOST", 0x147, 0x148, o, 3, bit8(0x10A, 7), 100)
    else
      local done = bit8(0x12B, 2)
      add(40, "OUTPOST", 0x149, 0x14A, done and 1 or 0, 1, true, 110)
    end
  end

  -- Task 41: Friend Zone (Galaxy)
  do
    local c = u8(0x020)
    add(41, "GALAXY", 0x0A9, (c > 66) and 0x0AB or 0x0AA, c, 67, c > 0, 50)
  end

  -- Task 42: Collector (Galaxy)
  do
    local c = u8(0x0FC)
    local vis = u8(0x242) >= 14
    add(42, "GALAXY", 0x0AC, (c > 123) and 0x0AE or 0x0AD, c, 124, vis, 50)
  end

  -- Task 43: Fill Grand Zootel (Grand Zootel)
  do
    local c = u8(0x2A0)
    local tgt = 18 + (bit8(0x29A, 2) and 1 or 0)
    local vis = bit8(0x056, 1)
    add(43, "ZOOTEL", 0x0AF, (c >= tgt) and 0x0B1 or 0x0B0, c, tgt, vis, 50)
  end

  -- Task 44: Catch a Special Guest (Grand Zootel)
  do
    local done = bit32(0x298, 18)
    local vis = done or bit8(0x276, 4) or bit8(0x025, 6)
    add(44, "ZOOTEL", 0x14E, 0x14F, done and 1 or 0, 1, vis, 50)
  end

  -- Task 45: Fishing Time (Saltsoup Basin)
  do
    local c = pop32(u16(0x2B0))
    local vis = u8(0x2B2) ~= 0
    add(45, "SALTSOUP", 0x0B2, (c > 11) and 0x0B4 or 0x0B3, c, 12, vis, 50)
  end

  -- Task 46: Poop Sweeper (Galaxy)
  do
    local c = u16(0x2AC)
    local vis = bit16(0x2FA, 4)
    add(46, "GALAXY", 0x0B5, (c > 4) and 0x0B7 or 0x0B6, c, 5, vis, 50)
  end

  -- Task 47: Record Collection (Galaxy)
  do
    local c = countOwnedRange(68, 97) + (bit8(0x061, 2) and 1 or 0)
    local vis = bit16(0x2F8, 5)
    add(47, "GALAXY", 0x0B8, (c > 30) and 0x0BA or 0x0B9, c, 31, vis, 50)
  end

  -- Task 48: Points? Check! (Galaxy)
  do
    local lo, hi = u32(0x300), u32(0x304)
    local c = pop32(lo) + pop32(hi)
    add(48, "GALAXY", 0x0BB, (c > 37) and 0x0BD or 0x0BC, c, 38, (lo ~= 0) or (hi ~= 0), 50)
  end

  -- Task 49: Open all chests (Galaxy)
  do
    local mask = u32(0x2A4)
    local c = pop32(mask)
    add(49, "GALAXY", 0x14B, (c > 29) and 0x14D or 0x14C, c, 30, mask ~= 0, 50)
  end

  return out
end

return M
