# Goodboy Galaxy Dual-Screen Companion (`v0.8.0`)

A clean-room dual-screen companion pack (`goodboy-galaxy-companion-0.8.0.zip`) for **Goodboy Galaxy** (GBA) designed for **GBA Duo** on dual-screen handhelds such as the AYN Thor.

- **Game Code:** `2GBP`
- **CRC32:** `EC2C7F1D` (*Goodboy Galaxy* `v1.4` Steam release)
- **Version:** `0.8.0`
- **Author:** `Sauce4117`
- **Pack Format:** GBA Duo `formatVersion: 2` (`4 Hz` tick rate)

![Goodboy Galaxy Companion Overview](overview/goodboy-galaxy-companion-overview.png)

## Features

### 1. Live ROM Decoding & Persistent Top HUD (Clean-Room)
- **Zero Copyrighted Assets Bundled:** Reads room maps, item icons, Cassettedisk titles, task text, planet metadata, and Friend Card data directly from your own loaded ROM at runtime using GBA Duo's `mem`, `gfx.decode`, and `gfx.tilemap` APIs (including runtime RLE `0x30` decompression and palette stripping). Only original clean-room UI icons and bundled pixel fonts (`Jersey 10`, `Silkscreen`) are packaged in the `.zip`.
- **Standby Screen & Persistent Top Bar:** Displays a **pawsOS UPLINK** standby screen before gameplay begins (with an **`OPEN TERMINAL`** button to view the pack early), and a persistent top HUD showing the active **Planet Name**, live **Blaster**, **Jetpack**, and **Shield** status pills (Active, Taken by an Ancient Gate, Shield Broken/Recharging, or Unowned), and your **Small Shards (gems)** counter.

### 2. Map Tab (Live Corridor Map, POI Tracker & Destination Briefing)
- **Runtime 4bpp Corridor Maps & Wrap-Around Support:** Decodes and renders the active room directly from the ROM with unexplored fog, walkable corridors, walls, special/water terrain, and hazard/spike tiles. Automatically handles horizontally and vertically wrapping rooms, including cylindrical panorama rendering with wrap seam indicators (`<` / `>`) in **`FULL`** mode.
- **Map Legend & Live POIs:** Sidebar legend covering **YOU**, **CHKPT**, **DOOR**, **CHEST**, **DISK**, **NPC** (pending & completed), **SPIKE**, **BLASTER** (Red), **JETPACK** (Green), **SHIELD** (Blue) Ancient Gates, and **RESTORE** shrines. Collected chests, items, and disks automatically disappear from the map as you pick them up.
- **`FOLLOW` / `FULL` Modes & Zoom:** Toggle between **`FOLLOW`** mode (smoothly centered on Maxwell's live position with crisp sprite overlays, including decoded ROM item and disk icons) and **`FULL`** room view, with **`-`** / **`+`** zoom controls (`1x`–`3x`) and native pinch-to-zoom.
- **Room Status Bar:** Displays explored room **`%`**, current **Room ID** (`RM XX`), and Maxwell's live tile coordinates (`X / Y`).
- **Galaxy Destination Briefing Overlay:** Automatically replaces the room map whenever you open the in-game Galaxy Destination Map, showing the hovered planet's **Mapped `%`**, per-planet **Cards / Disks / Chests / Fruit / Checkpoints** progress, up to 3 **Open Tasks** on that planet, and a live **Minigame** rank/species callout for Music Tower, Arcade, and Fishing planets.

### 3. Items Tab (Utility, Charge & Key Items)
- **Utility & Charge:** Tracks utility modules (Blaster, Shield, Jetpack) with ROM-decoded icons and live status meters (`ON`, `TAKEN` when stripped by an Ancient Gate, or `OFF` / hidden as `?????????` until found), alongside **Charge-Shot Modules** (Blast, Shrink, Teleport). Supports temporary story-confiscation inventory swaps seamlessly.
- **Key Items:** Paginated list (5 per page) of acquired key items with ROM-decoded icons, filtering out Alien Fruit and Cassettedisk pickups to keep the list focused.

### 4. Tasks Tab (Live Task Manager)
- **Progress Tracking:** Completion bar and summary strip (`% · ACTIVE · DONE`) evaluating all **50** in-game tasks directly from save RAM.
- **Active & Completed Lists:** Paginated **Active** tasks (3 per page) with live sub-step counters (`X/Y`) and planet tags, plus a **Completed** section below. Task titles and descriptions are read straight from the ROM's `v1.4` string table.

### 5. Collect Tab (Collectables, Planet/Area Breakdown & Minigame Scorecards)
- **Collectables Home:** Two-column overview splitting **Planet Tracked** collectables (**Friendship Cards `67`**, **Cassettes `46`**, **Chests `30`**, **Fruit `30`**) and **Galaxy Totals** (**Checkpoints `38`**, **Beasties `18`**, **Pooki Packs `10`**, **Fish `12`**).
- **Planet / Area Counts (`SHOW PLANET / AREA COUNTS`):** Scrollable per-planet table breaking down **Cards**, **Cassettes**, **Chests**, and **Fruit** across every planet and district (highlighting your current planet and summarizing story/non-pickup cassette unlocks).
- **Minigame Scorecards (`SHOW MINIGAME SCORECARDS`):** 2×3 scorecard grid tracking live ranks, best times, and high scores for **Poopsweeper**, **Fishing**, **Woofer**, **Tweeter**, **Burgerdog**, and **Lilac Force**, with a **`SHOW LOC` / `HIDE LOC`** toggle for minigame locations.

---

## Installation

1. Download `goodboy-galaxy-companion-0.8.0.zip` from the **Releases** page.
2. Import or install the `.zip` companion pack in **GBA Duo**.
3. Launch *Goodboy Galaxy* `v1.4` (`2GBP`, CRC32 `EC2C7F1D`).

---

## Packaging from Source

Zip the runtime pack files at the archive root (no outer folder): `manifest.json`, `layout.json`, `style.css`, `main.lua`, `tasks_data.lua`, `collectables_data.lua`, `preview-data.json`, and `assets/`.
