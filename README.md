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

A native [Godot 4](https://godotengine.org) reimplementation of the Game Boy
Pokémon games. Gold, Silver, Crystal, Red, Blue and Yellow are playable from the
bedroom to the Hall of Fame and their own credits. It is written from
scratch in GDScript, not an emulator, static recompilation or disassembly. A
user-supplied cartridge dump is SHA-1 verified, decoded once into a cache, then
released. No game data ships here: bring your own ROM.

## Download

**[Latest release](https://github.com/Decryptu/pokerecomp/releases/latest)** ships
one file per platform. `sha256sums.txt` covers every one of them.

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

The About page tells you when a newer release exists. It does not install it:
download the new file and replace the old one. Saves live elsewhere and survive.

<p align="center">
  <img src="assets/brand/launcher.webp" alt="The launcher's Play page, a shelf of cartridges" width="820">
</p>

## Getting started

Use Godot 4.8 or newer. Enable the cartridge-data and release checks:

```bash
git config core.hooksPath .githooks
```

Put supported dumps in `roms/` ([instructions](roms/README.md)), then run:

```bash
godot --headless --path . -s res://tools/verify_rom.gd
godot --headless --path . -s res://tools/import_rom.gd
godot --path .
```

The launcher also imports through its file picker or a dump dropped onto a bay.

Caches use Godot's `user://`; reimport after format updates. Saves survive; `--verify` checks without writing.

Generation 3 is experimental and **not playable**. Enable Settings > Advanced > Dev cartridges (`--dev` for CLI imports). [Script hosts](game/gen3/gen3_script_host.gd)
use `start(offset)` or `run_map_script(type)`; call `step(held, pressed)` per frame with `PokeButton` lists and handle returned events. SELECT casts a registered rod. A bag screen can cast through `use_fishing_rod(item)`.
After each screen task call `finish_message()`, `finish_wait()`, `choose(value)`, `finish_battle(outcome)`, `finish_wild_battle(outcome)`, `complete_warp()`, `finish_dive()`, `end_field_menu()` or `resume()`.
[`Gen3FieldScreen`](game/gen3/gen3_field_screen.gd) does that for the field: `open()`, then `frame(held, pressed)` and `picture()` per frame. It answers warps, doors, fades, weather, messages and menus, and returns the rest. `tools/preview_world.gd -- <game> <group> <map> <output.png> live <x> <y>` walks it in a window.
On return from the party menu, call `screen.host.use_dig(slot)`, `use_sweet_scent(slot)`, or `use_teleport(slot)` on the host. Teleport requires a heal point set by a map script. Use `screen.use_escape_rope()` after acknowledging the bag's item prompt.
Unsupported commands emit `script_error` and stop.

## Playing

Play opens the save-slot screen. New Game runs the original opening; Continue
restores the last save. Slots support naming, editing, import and export.
Generation 1 `.sav` imports carry the whole game; Generation 2 imports carry
player and party only. See [save compatibility](docs/SAVES.md).

Choose a mode when creating a slot; it is fixed for that run:

| Mode | Rules |
|---|---|
| Vanilla | Original cartridge rules |
| Hard | All trainer AI layers, teams 15% higher, perfect DVs and full stat experience |
| Nuzlocke | First encounter per area, mandatory nicknames, permanent fainting, wipe ends the run |

Nuzlocke deaths and claimed encounters persist immediately. Ordinary gameplay
persists through SAVE; closing without saving discards later progress.

### Controls

| Button | Keyboard | Controller |
|---|---|---|
| Directions | Arrows, WASD | D-pad, left stick |
| A | Z, Space | Bottom face button |
| B | X, Escape | Right face button |
| START | Enter | Start |
| SELECT | Backspace, Tab | Back |

Bindings use physical key positions and can be changed in Settings. Touch
controls appear on touch; three quick taps restore them. A+B+START+SELECT
resets to the save screen without saving; the first reset asks for confirmation.

### Display and sound

Settings > Application controls screen fill, zoom, window mode, scrolling,
game speed and frame rate. Fill extends the map around the original 160x144
interface; Framed keeps the hardware rectangle. Connected maps are scenery:
only the current map runs gameplay. Use +/-, the wheel, or 0 to reset zoom.

Smooth scrolling interpolates movement without changing game timing. Game speed
changes gameplay timing while audio keeps its original pitch and tempo. Display
frame rate follows the panel; lower caps can save battery.

Settings > Second screen opens read-only party, bag, map, Pokédex and trainer
pages on a second display or desktop window. Availability follows the same gates
as the game's start menu.

## Mods

Install and manage mods from the launcher's Mods tab. Mods are interpreted
GDScript. [The mod guide](docs/MODS.md) covers authoring and public APIs;
[examples](mods/examples/) demonstrate content and renderer mods.

## Tools

Use a tool only for the subject being investigated. `tools/validate.gd` lists
cartridge-check topics when called without arguments; select a topic rather
than `all` for routine work. Arguments and preview options live in each script.

| Tool | Purpose |
|---|---|
| [validate.gd](tools/validate.gd) | Checks against imported cartridges |
| [dump_tables.gd](tools/dump_tables.gd) | Decoded tables |
| [preview_pics.gd](tools/preview_pics.gd) | Sprite contact sheets |
| [preview_world.gd](tools/preview_world.gd) | Map previews |
| [preview_world_story.gd](tools/preview_world_story.gd) | Scripted story routes |
| [replay_world.gd](tools/replay_world.gd) | Deterministic input replay |
| [render_audio.gd](tools/render_audio.gd) | WAV and register traces |
| [screenshot.gd](tools/screenshot.gd) | Scene capture; requires a window |
| [record_clip.gd](tools/record_clip.gd) | Scripted video capture |
| [profile.gd](tools/profile.gd) | Frame costs; requires a window |

## Tests

[GUT](https://github.com/bitwes/Gut) is in `addons/gut`. Tests use synthetic
files, never a real cartridge. Run affected tests with the shared local/CI command:

```bash
python3 tools/test.py --base origin/main
```

Use `--list` to preview selection, pass a test file to run that subject, and use
`--full` for the complete suite. Add `--import` after introducing scripts.
PR CI checks affected consumers; `main` checks everything. The
[verification policy](docs/CONTRIBUTING.md#verifying) defines when engine tests,
visual inspection and cartridge checks are appropriate.

## Development and exports

Feature scripts and scenes live together in `game/`; `autoload/` owns singletons,
`tests/` owns synthetic fixtures and screen tests, and `tools/checks/` owns
cartridge checks. Third-party code lives in `addons/`.

Install matching export templates, then use a preset from `export_presets.cfg`:

```bash
godot --headless --path . --export-release "Linux" builds/linux/pokerecomp.x86_64
```

[Release automation](.github/workflows/release.yml) builds all platforms from a
`v*` tag. [Template builds](.github/workflows/export-templates.yml) own engine
pins and platform setup. Android needs `tools/build_android_plugin.sh` and the
Android build template. Switch uses its fork's template and pack wrapping rather
than a stock editor preset. iOS releases are unsigned for sideloading.

## Reporting a bug

Use **Report a bug** on the launcher's About page to [open an issue](https://github.com/Decryptu/pokerecomp/issues/new).

Say which cartridge, where you were and what you did. A screenshot settles most
of it.

The same sheet has **Save a report file**, which writes one `.zip` to your
downloads folder. It holds the build, your machine, your settings, your installed
mods and the last few session logs, and nothing else: no save data, no other file
from your computer. **Copy the details** copies the summary without the logs.
Attach the file if the game crashed or looked wrong.

The launcher tells you at the next launch when a session did not shut down
cleanly. Logs live under `logs/` beside your saves:
`%APPDATA%\Godot\app_userdata\pokerecomp` on Windows,
`~/Library/Application Support/Godot/app_userdata/pokerecomp` on macOS,
`~/.local/share/godot/app_userdata/pokerecomp` on Linux. Old ones are deleted as
new ones arrive.

## Contributing

Read [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md). No cartridge-derived data may
enter the repository: no ROM, `.sav`, extracted sprites, text, maps or audio.
`.gitignore`, the pre-commit hook and tests enforce this; do not weaken them.
For reproducible comparisons with the upstream disassemblies, see
[docs/REFERENCES.md](docs/REFERENCES.md).

## Licence

[MIT](LICENSE) covers the engine source here, not the games or supplied dumps,
which remain the property of their respective owners.
