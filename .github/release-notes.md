<!-- Rewrite from the first release heading, `## Added`, `## Changed` or `## Fixed`, for each release. The text below
the release changes is standing guidance with a {VERSION} placeholder. -->

## Added

- Diamond, Pearl, Platinum, HeartGold and SoulSilver are on the shelf for everyone and import like the other eleven cartridges. Thanks to @mpr51.
- The DS screen layout and the X and Y buttons are in Settings for everyone. **Settings > Advanced > Dev cartridges** now only shows Black, White, Black 2 and White 2, which cannot be played yet.

## Fixed

- [RecompLauncher](https://recomplauncher.com) finds the app in the macOS download.

Nobody has played the Generation 3 and 4 games through by hand yet, so keep a second save slot. Not there yet: link play between two devices and wireless.

## Updating this release

- 0.1.95 can install this version itself on Windows, macOS and Linux. From an older version, install it by hand.
- Coming from 0.1.95, there is nothing to reimport. From 0.1.94 or earlier, reimport Diamond, Pearl, Platinum, HeartGold and SoulSilver. From 0.1.89 or earlier, reimport every cartridge. Saves are preserved.
- Mods that ran on 0.1.95 load as before.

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

Every download is one file. `sha256sums.txt` covers all of them. The `windows-x86_64.zip` and `linux-x86_64.zip` hold the same program, packed for RecompLauncher.

## First launch

- **Windows** may show a blue "Windows protected your PC" box, because the build is not signed by a paid certificate. Click **More info**, then **Run anyway**.
- **macOS**: the app is ad-hoc signed and not notarized, so double-clicking it is refused. **Right-click the app, choose Open, then Open again.** Only the first launch needs this.
- **Linux**: `chmod +x pokerecomp-{VERSION}-linux-x86_64` and run it.
- **Android**: your phone will ask you to allow installing from this source.
- **iOS**: the `.ipa` is deliberately **unsigned**. Install it with [AltStore](https://altstore.io) or [SideStore](https://sidestore.io), which sign it on your own machine with your own Apple ID. A free Apple ID works; apps signed that way need re-signing every 7 days. Add pokerecomp's source once, in **Sources** > **+**, and every later release shows up as an update: `https://raw.githubusercontent.com/Decryptu/pokerecomp/main/.github/altstore/source.json`
- **Switch**: extract the zip at the root of your microSD, so the file lands at `switch/pokerecomp.nro`, and launch **pokerecomp** from the homebrew menu. It needs a console that already runs homebrew; nothing here installs one.

## Updating

On Windows, macOS and Linux, the launcher shows an **Update** page when a newer release exists and installs it for you. Elsewhere, or if its folder is read-only, download the new file and replace the old one. **Your saves are kept separately and survive it**, on every platform.
