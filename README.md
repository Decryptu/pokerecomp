<p align="center">
  <img src="assets/brand/banner.png" alt="pokerecomp" width="820">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Godot-4.8.dev7-478CBF?style=flat-square&logo=godotengine&logoColor=white" alt="Godot 4.8.dev7">
  <img src="https://img.shields.io/badge/GDScript-355570?style=flat-square&logo=godotengine&logoColor=white" alt="GDScript">
  <img src="https://img.shields.io/badge/platforms-Windows%20%C2%B7%20macOS%20%C2%B7%20Linux%20%C2%B7%20Android%20%C2%B7%20iOS%20%C2%B7%20Switch-8f8c98?style=flat-square" alt="Platforms">
  <img src="https://img.shields.io/badge/status-alpha-e0a138?style=flat-square" alt="Status: alpha">
  <a href="https://github.com/Decryptu/pokerecomp/releases/latest"><img src="https://img.shields.io/github/v/release/Decryptu/pokerecomp?style=flat-square&color=4c9a5a&label=download" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/licence-MIT-7d59d4?style=flat-square" alt="MIT licence"></a>
  <a href="https://x.com/DecryptTV"><img src="https://img.shields.io/badge/follow-%40DecryptTV-000000?style=flat-square&logo=x&logoColor=white" alt="X"></a>
</p>

Play the Game Boy, Game Boy Advance and Nintendo DS Pokémon games natively, on a PC, a phone or a
Switch. It is written from scratch in [Godot 4](https://godotengine.org), not an emulator. No game
data ships here: bring your own ROM.

- **Playable to the credits**: Red, Blue, Yellow, Gold, Silver, Crystal, Ruby, Sapphire, Emerald,
  FireRed, LeafGreen, Diamond, Pearl, Platinum, HeartGold and SoulSilver.
- **Still being checked**: Black, White, Black 2 and White 2. Turn on *Settings*, *Advanced*, *Dev cartridges* to play them.

## Download

**[Latest release](https://github.com/Decryptu/pokerecomp/releases/latest)**: one file per platform, and `sha256sums.txt` for all.

| You have | File |
|---|---|
| Windows | `pokerecomp-<version>-windows-x86_64.exe` |
| Windows on ARM | `pokerecomp-<version>-windows-arm64.exe` |
| macOS | `pokerecomp-<version>-macos.zip` |
| Linux | `pokerecomp-<version>-linux-x86_64` |
| Linux on a Pi, an SBC or an ARM handheld | `pokerecomp-<version>-linux-arm64` |
| Android, handhelds included | `pokerecomp-<version>-android.apk` |
| iPhone or iPad | `pokerecomp-<version>-ios.ipa` |
| Nintendo Switch running homebrew | `pokerecomp-<version>-switch.zip` |

Nothing is signed with a paid certificate, so each platform asks once:

- **Windows**: *More info*, then *Run anyway*.
- **macOS**: right-click the app, *Open*, then *Open* again.
- **Linux**: `chmod +x` the file, then run it.
- **Android**: allow installing from this source.
- **iOS**: the `.ipa` is deliberately **unsigned**. Install it with
  [AltStore](https://altstore.io) or [SideStore](https://sidestore.io), which
  sign it on your own machine with your own Apple ID. A free Apple ID works and
  needs re-signing weekly. Add this source to either one and every release
  arrives as an update:

  ```
  https://raw.githubusercontent.com/Decryptu/pokerecomp/main/.github/altstore/source.json
  ```
- **Switch**: extract the zip at the root of your microSD and launch
  `pokerecomp` from the homebrew menu. It needs a console that already runs
  homebrew; nothing here installs one.

The launcher shows an Update page when a newer release exists. On Windows, macOS and Linux it
installs it and restarts; elsewhere, download the new file. Saves live elsewhere and survive.

<p align="center">
  <img src="assets/brand/launcher.webp" alt="The launcher's Play page, a shelf of cartridges" width="820">
</p>

## Getting started

Open the launcher and drop your cartridge dumps on it, or select them. Several files and `.zip`
archives can go in together. Each is checked, then imported once.

## Playing

Play opens the save-slot screen. New Game runs the original opening; Continue
restores the last save. Slots can be named, edited, imported and exported.
Generation 1, 3, 4 and 5 `.sav` imports carry the whole game; Generation 2 imports carry
player and party only. See [save compatibility](docs/SAVES.md).

Choose a mode when creating a slot; it is fixed for that run (Generations 3 to 5 are always Vanilla):

| Mode | Rules |
|---|---|
| Vanilla | Original cartridge rules |
| Hard | All trainer AI layers, teams 15% higher, perfect DVs and full stat experience |
| Nuzlocke | First encounter per area, mandatory nicknames, permanent fainting, wipe ends the run |

Save from the game's own menu before closing. Nuzlocke deaths and claimed encounters are kept at once.

### Controls

| Button | Keyboard | Controller |
|---|---|---|
| Directions | Arrows, WASD | D-pad, left stick |
| A | Z, Space | Bottom face button |
| B | X, Escape | Right face button |
| START | Enter | Start |
| SELECT | Backspace, Tab | Back |

Change them in Settings. Touch controls appear on touch; three quick taps restore them.
A+B+START+SELECT goes back to the save screen without saving.

### Display and sound

Settings > Application has screen fill, zoom, window mode, game speed and frame rate. +/- or the
wheel zoom, 0 resets. A lower frame rate saves battery. Settings > Second screen shows your party,
bag, map, Pokédex and trainer card on a second display or window.

## Mods

Install and manage mods from the launcher's Mods tab. [The mod guide](docs/MODS.md)
covers writing one, beside two [examples](mods/examples/).

## Reporting a bug

Use **Report a bug** on the launcher's About page to [open an issue](https://github.com/Decryptu/pokerecomp/issues/new).

Say which cartridge, where you were and what you did, with a screenshot. If the game crashed or
looked wrong, attach the `.zip` that **Save a report file** writes on the same sheet. It holds no save data.

## Contributing

[docs/CONTRIBUTING.md](docs/CONTRIBUTING.md) covers running from source, tests, tools and releases.

## Licence

[MIT](LICENSE) covers the engine source here, not the games or supplied dumps,
which remain the property of their respective owners.
