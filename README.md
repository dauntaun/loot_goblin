# Loot Goblin
**Works with PD2 Season 14**

Stash manager for Project Diablo II singleplayer. Loot Goblin helps you:
<details>
  <summary>📷Store an infinite amount of items offline</summary>

  ![Screenshot](./assets/screenshot/store.gif)

</details>

<details>
  <summary>📷Search and locate items across all save files</summary>

  ![Screenshot](./assets/screenshot/find.gif)

</details>

<details>
  <summary>📷Filter items for specific properties</summary>

  ![Screenshot](./assets/screenshot/filter.gif)

</details>

<details>
  <summary>📷Transfer items between save files</summary>

  ![Screenshot](./assets/screenshot/retrieve.gif)

</details>

![screenshot](./assets/screenshot/screenshot1.png "Main")

## Setup

## **!!! Important !!!**

**Recommended to backup your saves before using**

```
Diablo II needs to be closed or in the main menu / character select for save files to stay in sync in Loot Goblin

Diablo II reads save files into memory when entering a game and re-writes them when exiting

Outside changes made in Loot Goblin will be overwritten by Diablo II while the game is running

When Loot Goblin detects outside changes to loaded save files, exit the game and reload Loot Goblin
```

Choose the PD2 save folder location in settings (`Save` folder in the Diablo II installation containing `pd2_shared.stash`). Choose which stash page should be selected by default and whether to automatically store items from this page on startup.

Softcore/Hardcore is toggled in the settings to load the appropriate save files. Loot Goblin also keeps a separate file per game mode.

Goblin save files are stored in:
`%Appdata%/Roaming/Godot/app_userdata/Loot Goblin`

Automatic backups are stored in:
`%Appdata%/Roaming/Godot/app_userdata/Loot Goblin/backups`

Supported save files:
- Read/Write:
   - Goblin: `*.gstash)`
   - PD2 shared (shared pages 1-9): `*.stash`
   - PD2 compendium (unique and set pages): `.compendium`
   - D2 character (personal page, character and mercenary): `*.d2s`
- Read-only (for importing items into Loot Goblin):
   - PlugY personal: `*.d2x`
   - PlugY shared: `*.sss`


# Filtering
Sidebar filters can be combined with the search bar. Search queries will by default string match
- Item name (e.g "The Vile Husk")
- Item base name (e.g "Balrog Sword")
- Item base type (e.g "Sword")
- Any magical properties (e.g "Enhanced Damage")

Loot Goblin uses a simple query language for more control:

- Terms can be combined with `&`, and negated with `!`
- `prop:` or `p:` will string match any property
- `type:` or `t:` will string match the item type
- `base:` or `b:` will string match the item base
- Properties can be matched with specific keywords (`Ctrl+H` shortcut brings up more info)
  - Example: `ed>100` will match any item with more than 100% Enhanced Damage

Combining multiple terms allows filtering for specific items

Example: `t: ring & r: rare & fcr & !corrupt` will match uncorrupted rare rings with faster cast rate

# File Format

## **Goblin (`*.gstash`)**

| Byte Offset | Size | Description |
| --- | --- | --- |
| 0 | 4 | Header: GOB (`0x00424F47`)
| 4 | 2 | File Version: `1`
| 48 | 2 | Collection count
| 50 | ... | Beginning of collection data

## Collection (offsets relative to start)
| Byte Offset | Size | Description
| --- | --- | --- |
| 0 | 2 | Header: CG (`0x4743`)
| 20 | 50 | Name (null-terminated). First collection is always "Main"
| 70 | ... | Beginning of contiguous item data: JM (`0x4D4A`)

## **PD2 Shared (`*.stash`)**
| Byte Offset | Size | Description |
| --- | --- | --- |
| 0 | 4 | Header: `0xBB55BB55`
| 4 | 2 | File Version: `3` in S14, `2` in S13
| 8 | 2 | File size
| 12 | 4 | Checksum
| 308 | 4 | Shared gold
| 82-472 | - | Materials byte layout
| 474 | 2 | Discovery header: gh (`0x6867`)
| 476-537 | - | Unique discovery bitfield representing `uniqueID`
| 732-748 | - | Set discovery bitfield representing `setID`
| 860 | ... | Beginning of contiguous item data: JM (`0x4D4A`). Legacy files begin at 302

**Note**: Items need to have their `d2location` set to `6` and `equippedID` to their stage page.


## **PD2 Compendium (`*.compendium`)**
| Byte Offset | Size | Description |
| --- | --- | --- |
| 0 | 4 | Header: `0xBC55BC55`
| 4 | 2 | File Version: `1`
| 8 | 2 | File size
| 12 | 4 | Checksum
| 16 | ... | Beginning of contiguous item data: JM (`0x4D4A`)

**Note**: Items need to have their `d2location` set to `7` and `equippedID` to `0`.

See [d2itemreader](https://squeek502.github.io/d2itemreader/formats/d2.html) for general info on parsing D2 save files
