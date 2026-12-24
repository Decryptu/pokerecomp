<!-- Rewrite from the first release heading, `## Added`, `## Changed` or `## Fixed`, for each release. The text below
the release changes is standing guidance with a {VERSION} placeholder. -->

## Added

- Ruby, Sapphire, FireRed, LeafGreen and Emerald start games from the launcher once Settings > Advanced > Dev cartridges is on. The title screen, the opening speech, the field and its scripts, battles, the bag, party, PC, Pokédex, shops and saves run from your own cartridge, and so do the Safari Zones, Game Corners, Pokéblocks, the VS Seeker, the Teachy TV, the Trainer Tower and the Battle Towers. Secret bases and their decorations, the TV programmes, the Lilycove ladies and the old men of Mauville play too. They are experimental: a script has played all five to their credits, but nobody has by hand yet.
- Emerald's Battle Frontier runs with its seven facilities, their Frontier Brains, the apprentices who ask for advice and the three Battle Tents, and so does Trainer Hill. Pokémon Contests run in all of Hoenn, from the reception desk to the portraits in the museum. The ferry to the Sevii Islands, the cable car up Mt. Chimney and the S.S. Anne's departure are shown, and L and R open FireRed and LeafGreen's HELP system. Not there yet: link and wireless play.

## Changed

- The launcher directs bug reports to GitHub Issues.

## Updating this release

- Reimport Generation 3 cartridges: their caches now hold the art, sound and tables the games need. Game Boy and Game Boy Color imports remain compatible, and saves are preserved.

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
