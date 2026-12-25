<!-- Rewrite from the first release heading, `## Added`, `## Changed` or `## Fixed`, for each release. The text below
the release changes is standing guidance with a {VERSION} placeholder. -->

## Added

- Ruby, Sapphire, FireRed, LeafGreen and Emerald have a HOME row in the START menu, which returns to the launcher as in the Game Boy games. It asks first and does not save. The Safari Zone and Battle Frontier challenges, whose menus have no SAVE, leave it out.
- The save editor opens Generation 3 slots: party, boxes, items, money, badges, event flags, position, clock and Pokédex, and each Pokémon's nature, ability, shininess, IVs and EVs.

## Fixed

- Android's back button no longer drops a Generation 3 game along with its unsaved progress. In the field it closes what is open, or opens the START menu.
- The first use of the reset buttons in a Generation 3 game asks before it resets, as in the Game Boy games.
- The save editor's badges work for Red, Blue and Yellow, and it shows the twelve PC boxes those cartridges have.

Ruby, Sapphire, FireRed, LeafGreen and Emerald are on the shelf for everyone and import like the other six cartridges. Nobody has played them through by hand yet, so keep a second save slot. Not there yet: link and wireless play.

## Updating this release

- Coming from 0.1.90, there is nothing to reimport. From 0.1.89 or earlier, reimport every cartridge, Game Boy and Game Boy Color ones included. Saves are preserved.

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
