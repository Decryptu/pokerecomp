<!-- Rewrite from the first release heading, `## Added`, `## Changed` or `## Fixed`, for each release. The text below
the release changes is standing guidance with a {VERSION} placeholder. -->

## Added

- Ruby, Sapphire, FireRed, LeafGreen and Emerald are on the shelf for everyone and import like the other six cartridges. The Dev cartridges switch is gone.
- Choosing one of those five on the shelf plays its own title screen and theme behind the launcher.
- Mods can change texts, add moves and move effects, and take over battles on Generation 3 (mod API 62). Mods that ran on 0.1.91 load as before.

## Changed

- The launcher opens faster when there are Generation 3 saves, and moving along the shelf no longer opens every cartridge it passes.

## Fixed

- The save editor no longer slows to a few frames a second while a long list, such as the Generation 3 items, is open. Every launcher page and list gets the same fix.
- Feebas can be found on Route 119 in Ruby, Sapphire and Emerald.

Nobody has played the five Generation 3 games through by hand yet, so keep a second save slot. Not there yet: link and wireless play.

## Updating this release

- Coming from 0.1.90 or 0.1.91, there is nothing to reimport. From 0.1.89 or earlier, reimport every cartridge, Game Boy and Game Boy Color ones included. Saves are preserved.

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
