class_name Gen5Importer
extends RefCounted

## Checks a Generation 5 dump's header against its registry row and decodes nothing yet, so
## these cartridges are recognised and never seated.

const HEADERS: Dictionary = { ## Game code and revision, as aletheia's `docs/ROMS.md` and pokebw2's `README.md` build them.
	RomRegistry.BLACK: ["IRBO", 0],
	RomRegistry.WHITE: ["IRAO", 0],
	RomRegistry.BLACK2: ["IREO", 0],
	RomRegistry.WHITE2: ["IRDO", 0],
}


static func verify_layout(rom: RomFile) -> Dictionary:
	if not HEADERS.has(rom.id):
		return {"ok": false, "message": "No Generation 5 header for %s." % rom.id}
	var cartridge: NdsRom = NdsRom.open(rom)
	var wanted: Array = HEADERS[rom.id]
	if cartridge.game_code != String(wanted[0]) or cartridge.revision != int(wanted[1]) or not cartridge.checksum_holds():
		return {"ok": false, "message": "%s claims to be %s, not %s revision %d." % [
			RomRegistry.title_for(rom.id), cartridge.describe(), wanted[0], wanted[1],
		]}
	return {"ok": true, "message": "Header verified."}


static func import_rom(rom: RomFile) -> Dictionary:
	return {"ok": false, "message": "%s is recognised, but cannot be played yet." % RomRegistry.title_for(rom.id)}
