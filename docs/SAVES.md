# Saves

Project slots live under `user://save_slots`, keyed by game revision. They are
separate from disposable cartridge caches. Export/import project slots through
the save screen; imported files must match the selected ROM identity.

## Persistence

Ordinary gameplay updates the live run; SAVE persists it. Closing without saving
loses later changes. Nuzlocke deaths and claimed encounters persist immediately.
Party/storage transactions validate a candidate before committing; failed writes
restore live state. A full party routes catches/gifts to the current box; if both
are full the transaction refuses without consuming the item or ball.

Slots store Pokémon, storage, world progress, clock, run rules and per-mod state.
Battle stats are rebuilt; volatile battle state is omitted. The clock catches up
across sessions. Older formats migrate in memory and are rewritten on the next save.

Each slot has primary JSON and `.bak` files with an additive-checksum header.
Writes update primary then backup; loads try primary then backup and do not
repair either while listing slots. Either file reserves the slot number. Legacy
headerless files remain readable. Export copies the file, header included.

The authoritative model, versions and validation live in
[save_data.gd](../game/save/save_data.gd),
[save_mon.gd](../game/save/save_mon.gd) and [save_store.gd](../game/save/save_store.gd).

## Cartridge `.sav` compatibility

| Cartridge | Import/export scope |
|---|---|
| Red, Blue, Yellow | Player, party, twelve boxes, Day-Care, bag/PC items, currency, Pokédex, map/position, supported flags and progress, Hall of Fame; Yellow's Pikachu/minigame fields |
| Gold, Silver, Crystal | Player and party only; no world or PC-box transfer |
| Ruby, Sapphire, FireRed, LeafGreen, Emerald | The whole game, but for what the paragraph below lists |
| Diamond, Pearl, Platinum, HeartGold, SoulSilver | The whole game, but for what the paragraph below lists |
| Black, White, Black 2, White 2 | The whole game, but for what the paragraph below lists |

The save screen's Export .sav patches a chosen valid SRAM image into a new file: supported fields change,
other bytes stay, and no whole save is built from project state. Mod-only species/items/moves are refused,
never truncated to cartridge bytes. Keep the original image if you write over it.

Generation 2 accepts 32 KiB plus optional trailing emulator RTC data, validates
markers/checksums and selects primary then backup. Export repairs and updates
both save copies. Crystal gender is outside those copies; only bit 0 changes.

Generation 1 has one main-data checksum and no backup. Before the first CHANGE BOX, only the current box is
initialized; the import honors that flag. Continue faces down, matching the cartridge. Options, transient
buffers and fields the cartridge clears on entry stay in the base SRAM.

Generation 3 accepts 128 KiB plus an optional RTC trailer, takes the newer sound slot and exports over the
older. Not mapped: television, the Lilycove lady, the Mauville men, apprentices, other players' records and
the Enigma Berry. An import starts them afresh; an export keeps the base image's. Another game's save is
refused by name, but Ruby's and Sapphire's read alike, as do FireRed's and LeafGreen's.

Generation 4 accepts 512 KiB, takes the newer sound copy of either block and exports the save that would follow. A game begun here takes nothing from another player's base image but its wireless records. A cartridge's Vs. Recorder battles play here; one fought here is not exported.
A save made in the Distortion World goes on from its first floor. A save of another of the three families is refused by name. The Union Room and the Pokémon Center's upper desks find the player's other Generation 4 slots:
a trade, a spin of Eggs or a mix of records writes both slots or neither, and battles leave them alone. CHAT, Wi-Fi and the Pokéwalker have nobody at the other end and are left out.

Generation 5 accepts 512 KiB, reads the newer sound copy (a torn block comes from the other) and, like the cartridge, writes both. A save of the other pair is refused by name, but Black's and White's read alike, as do Black 2's and White 2's.
Not mapped: friend lists and Pal Pad, C-Gear and Pokédex skins, Mystery Gift, the Dream World and Dream Radar, Chatter, the Trainer log, GTS, Wi-Fi subway and tournaments, Battle Videos, and the films of Pokéstar Studios (their results are).
An import leaves them out and an export keeps the base image's: the project has neither those services nor the recorder.

Imports refuse invalid checksums, malformed/unterminated lists, unsupported records
and values the project cannot represent, such as Generation 1's duplicate item stacks.
Export also refuses unsupported world state, naming the field.

For exact layouts, mapped fields and refusal rules, use
[sram_adapter.gd](../game/save/sram_adapter.gd), `gen1_sram_adapter.gd`,
`gen3_sram_adapter.gd`, `gen4_sram_adapter.gd`, `gen5/gen5_sram_adapter.gd` and the `sram_*` helpers beside them. Original layouts are in the
pinned sources' `ram/sram.asm` and `include/save.h`; see [reference setup](REFERENCES.md).
