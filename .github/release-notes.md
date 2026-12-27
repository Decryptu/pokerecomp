<!-- Rewrite from the first release heading, `## Added`, `## Changed` or `## Fixed`, for each release. The text below
the release changes is standing guidance with a {VERSION} placeholder. -->

## Added

- Diamond, Pearl, Platinum, HeartGold and SoulSilver import and run from their opening to their credits. They are a work in progress and hidden: **Settings > Advanced > Dev cartridges** puts them on the shelf, in their own cartridge artwork. Thanks to @mpr51.
- On those five, the save page can send six Pokémon from a Generation 3 slot to Pal Park, and take a Wonder Card file.
- Mods can run on Generation 4 (mod API 63). Mods that ran on 0.1.92 load as before.

## Fixed

- Updating a mod from the launcher runs its new version at once. The old code used to stay loaded until the app was closed, which left Voxel 3D black and Overworld Encounters without Pokémon on Generation 3.
- Wild Pokémon from Overworld Encounters no longer stay away after going back to the launcher and opening a save again.
- A mod installed from a file loads at once, even when other mods are already running.
- The Generation 3 games no longer keep every page they closed in memory.

Nobody has played the Generation 3 and 4 games through by hand yet, so keep a second save slot. Not there yet: link and wireless play.

## Updating this release

- Update PokeRecomp first, then the mods: the new versions of the mods need 0.1.93.
- Coming from 0.1.90 or later, there is nothing to reimport. From 0.1.89 or earlier, reimport every cartridge. Saves are preserved.

## Which file

| You have | Download |
|---|---|
| Windows, any PC from the last 15 years | `pokerecomp-{VERSION}-windows-x86_64.exe` |
| Windows on a Snapdragon or Surface Pro X | `pokerecomp-{VERSION}-windows-arm64.exe` |
| A Mac | `pokerecomp-{VERSION}-macos.zip` |
| Linux on a desktop or laptop | `pokerecomp-{VERSION}-linux-x86_64` |
| Linux on a Raspberry Pi, an SBC or an arm64 handheld | `pokerecomp-{VERSION}-linux-arm64` |
| Android, including handhelds like the Ayn Thor | `pokerecomp-{VERSION}-android.apk` |
| iPhone or iPad | `pokerecomp-{VERSION}-ios.ipa` |
| A Nintendo Switch running homebrew | `pokerecomp-{VERSION}-switch.zip` |

Every download is one file. `sha256sums.txt` covers all of them.

## First launch

- **Windows** may show a blue "Windows protected your PC" box, because the build is not signed by a paid certificate. Click **More info**, then **Run anyway**.
- **macOS**: the app is ad-hoc signed and not notarized, so double-clicking it is refused. **Right-click the app, choose Open, then Open again.** Only the first launch needs this.
- **Linux**: `chmod +x pokerecomp-{VERSION}-linux-x86_64` and run it.
- **Android**: your phone will ask you to allow installing from this source.
- **iOS**: the `.ipa` is deliberately **unsigned**. Install it with [AltStore](https://altstore.io) or [SideStore](https://sidestore.io), which sign it on your own machine with your own Apple ID. A free Apple ID works; apps signed that way need re-signing every 7 days. Add pokerecomp's source once, in **Sources** > **+**, and every later release shows up as an update: `https://raw.githubusercontent.com/Decryptu/pokerecomp/main/.github/altstore/source.json`
- **Switch**: extract the zip at the root of your microSD, so the file lands at `switch/pokerecomp.nro`, and launch **pokerecomp** from the homebrew menu. It needs a console that already runs homebrew; nothing here installs one.

## Updating

The launcher's about page tells you when a newer release exists. It does not install it: download the new file and replace the old one. **Your saves are kept separately and survive it**, on every platform.
