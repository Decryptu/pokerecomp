<!-- Rewrite from the first release heading, `## Added`, `## Changed` or `## Fixed`, for each release. The text below
the release changes is standing guidance with a {VERSION} placeholder. -->

## Added

- Mods reach the experimental Generation 3 games. Ruby, Sapphire, Emerald, FireRed and LeafGreen run mods through the same calls as the Game Boy games, 3D world and battle views included, as mod API version 61. Mods written for earlier versions load as before. All ten of Decrypt's mods have an update for these five games, and those updates need this release.
- Ruby, Sapphire, FireRed, LeafGreen and Emerald cartridge saves import into a slot, and export back into a copy of your cartridge's own `.sav`. A save from another game is refused by name.
- The new-slot form offers Import .sav for every generation.

## Changed

- Foggy and underwater maps in Generation 3 draw about twenty times faster, and maps with rotating gates are faster too.
- Generation 3 colour blends, fades and the opening scenes follow the cartridges much more closely.

## Fixed

- Many Generation 3 battle details now match the real games: the opponent's choice between equally good moves, Ruby's badge boosts, Thrash, Encore, Quick Claw, friendship gains, the toxic counter after a switch, Pursuit's PP, and Mew's and Deoxys' obedience.
- Generation 3 maps show their cave transitions, FireRed's area pictures and the rotating gates, and Dewford Gym has the right light.
- Ruby lets Latios roam, as on the cartridge, instead of Latias. Pokédex pictures no longer come out shiny, and a caught Pokémon is shown alone.
- Several wrong Generation 3 texts, wild encounters repeating on FireRed and LeafGreen, and Battle Frontier rooms entered right after loading a save.

Generation 3 stays experimental, behind Settings > Advanced > Dev cartridges: nobody has played it through by hand yet, so keep a second save slot. Not there yet: link and wireless play.

## Updating this release

- Reimport every cartridge, Game Boy and Game Boy Color ones included: the cache format changed. Saves are preserved.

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
