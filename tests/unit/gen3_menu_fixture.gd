class_name Gen3MenuFixture
extends GameData # A made-up cartridge for the Generation 3 menus: a few species, moves and items, one-colour art and short texts.

const POTION: int = 13
const REVIVE: int = 24
const RARE_CANDY: int = 68
const SUN_STONE: int = 93
const TM_CUT: int = 289
const HM_SURF: int = 341
const KEY: int = 260
const BALL: int = 4
const REPEL: int = 86
const BERRY: int = 133
const ESCAPE_ROPE: int = 85
const LETTER: int = 121
const SPECIES: int = 32 # As many as the made-up icons cover.
const USES: Dictionary = {POTION: "medicine", REVIVE: "medicine", RARE_CANDY: "rare_candy", SUN_STONE: "stone", TM_CUT: "machine", HM_SURF: "machine", REPEL: "repel", ESCAPE_ROPE: "escape_rope", BERRY: "medicine",
	Gen3Bag.TM_CASE: "tm_case", Gen3Bag.BERRY_POUCH: "berry_pouch"}
const BATTLE_USES: Dictionary = {POTION: "medicine", REVIVE: "medicine", BALL: "ball", BERRY: "medicine"}
const TEXTS: Dictionary = {"needs_replace": "MORE", "stop_learning": "STOP?", "memo_met": "MET", "memo_hatched": "HATCHED", "memo_trade": "TRADE", "memo_probably": "PROBABLY", "memo_fateful": "FATEFUL",
	"memo_met_somewhere": "SOMEWHERE", "mail_from": "FROM ", "easy_chat_unknown": "???"}

var sections: Dictionary = {}


static func cartridge(game: StringName) -> Gen3MenuFixture:
	var out := Gen3MenuFixture.new()
	out.id = game
	out.generation = RomRegistry.GEN3
	out._tmhm_moves.assign(range(1, 59))
	return out


static func events_for(data: GameData, party: Array = []) -> Gen3EventData:
	var events := Gen3EventData.new(data.id)
	events.bag = Gen3Bag.new(data, events)
	events.party.assign(party)
	return events


static func mon(name: String, more: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"species": 1, "nickname": name, "egg": false, "personality": 0, "ot_id": 0, "ot_name": "", "ot_gender": 0, "exp": 1000, "level": 10, "friendship": 70, "item": 0,
		"ivs": [0, 0, 0, 0, 0, 0], "evs": [0, 0, 0, 0, 0, 0], "contest": [0, 0, 0, 0, 0, 0], "ability_num": 0, "ball": 4, "met_location": 0, "met_level": 5, "met_game": "", "pokerus": 0, "markings": 0,
		"ribbons": {}, "status": 0, "hp": 30, "stats": [30, 10, 10, 10, 10, 10], "moves": [33], "pp": [35], "pp_ups": [0]}
	out.merge(more, true)
	return out


static func step(screen: Gen3Screen, button: int, after: int = 40) -> void: # One press, then enough frames for a fade or a line.
	var keys: Array[int] = [button]
	screen.frame(keys, keys)
	settle(screen, after)


static func settle(screen: Gen3Screen, frames: int = 40) -> void:
	var none: Array[int] = []
	for at: int in frames:
		screen.frame(none, none)


func species(number: int) -> Dictionary:
	var black: Array = []
	black.resize(16)
	black.fill(0)
	return {"name": "MON%d" % number, "index": number, "palette": {"normal": black, "shiny": black}, "growth_rate": 0, "abilities": [0, 0], "types": [0, 0], "gender_ratio": 127, "friendship": 70,
		"stats": {"hp": 50, "attack": 50, "defense": 50, "speed": 50, "sp_attack": 50, "sp_defense": 50},
		"learnset": [{"level": 11, "move": 45}] if number == 1 else [], "evolutions": [{"method": Gen3Mon.Evolve.ITEM, "parameter": SUN_STONE, "condition": 0, "target": 2}] if number == 1 else []}


func gen3_species_number(internal: int) -> int:
	return internal


func move(number: int) -> Dictionary:
	return {"name": "MOVE%d" % number, "pp": 10, "type": 0, "power": 40, "accuracy": 100}


func item(number: int) -> Dictionary:
	return {"number": number, "name": "ITEM%d" % number, "price": 200, "hold_effect": 0, "hold_effect_parameter": 100 if number == REPEL else 0, "description": "", "importance": int(number == KEY), "registrability": int(number == KEY),
		"pocket": _pocket(number), "type": 4, "battle_usage": 0, "secondary_id": 0}


func _pocket(number: int) -> int:
	var frlg: bool = Gen3FieldInput.ENGINES[id] == &"firered"
	if number == BALL:
		return 3 if frlg else 2
	if number >= Gen3Bag.TM01 and number <= Gen3Bag.HM08:
		return 4 if frlg else 3
	if number >= Gen3Bag.FIRST_BERRY and number <= Gen3Bag.LAST_BERRY:
		return 5 if frlg else 4
	return (2 if frlg else 5) if number >= KEY else 1


func gen3_assets(section: StringName) -> Gen3Assets:
	if not sections.has(section):
		sections[section] = Gen3Assets.from_runs(_runs_of(section))
	return sections[section]


func _runs_of(section: StringName) -> Dictionary:
	match section:
		&"mon": return _mon_runs()
		&"ui": return {"text_palette": _blank(0xA0), "menu_palette": _blank(0x20), "frame_0": _blank(9 * 32), "frame_palette_0": _blank(0x20)}
		&"menu":
			var runs: Dictionary = {"message_palette": _blank(0x20), "message_frame": _blank(0x240), "help_frame": _blank(0x280), "std_frame": _blank(9 * 32),
				"text_tag_measure": PackedByteArray([0xFD, 2, 0xAD, 0xFD, 3, Gen3Text.EOS])}
			for name: String in TEXTS:
				runs["text_%s" % name] = Gen3Text.encode(TEXTS[name])
			return runs
		&"summary_ui": return {"palette": _blank(0x100), "text_palette": _blank(0x20), "pp_palette": _blank(0x20), "header_palette": _blank(0x20), "moves_palette": _blank(0x20),
			"contest_moves": _blank(0xB18), "contest_effects": _blank(0xC0)}
		&"party_ui": return {"bg_palette": _blank(0x160)}
		&"battle_ui": return _battle_runs()
		&"battle_anim": return _table(Gen3BattleAnimAssets)
		&"mail": return _mail_runs()
		&"easy_chat": return _easy_chat_runs()
		&"bag_ui": return {"info_palette_1": _blank(0x20), "field_uses": _uses(USES, Gen3BagAssets.FIELD_USES), "battle_uses": _uses(BATTLE_USES, Gen3BagAssets.BATTLE_USES), "icon_tiles": _blank(Gen3BagAssets.ICON_BYTES), "icon_palettes": _blank(0x20)}
	return {}


static func _uses(named: Dictionary, rows: Dictionary) -> PackedByteArray:
	var out: PackedByteArray = _blank(400)
	for number: int in named:
		out[number] = rows.keys().find(named[number])
	return out


func _mon_runs() -> Dictionary:
	var experience := PackedByteArray()
	for growth: int in 8:
		for level: int in Gen3Mon.MAX_LEVEL + 1:
			experience.append_array(_word(level * 100))
	var effects: PackedByteArray = _blank(163 * Gen3MonAssets.EFFECT_BYTES)
	for row: Array in [[POTION, [0, 0, 0, 0, 0x04, 0, 20]], [REVIVE, [0, 0, 0, 0, 0x44, 0, 0xFE]], [RARE_CANDY, [0, 0, 0, 0x40, 0x44, 0, 0xFD]], [SUN_STONE, [0, 0, 0, 0, 0x80, 0]]]:
		for at: int in (row[1] as Array).size():
			effects[(int(row[0]) - POTION) * Gen3MonAssets.EFFECT_BYTES + at] = row[1][at]
	var machines: PackedByteArray = _blank(0xCE0)
	machines.fill(0xFF)
	return {"experience": experience, "item_effects": effects, "tmhm_learnsets": machines, "icons": _blank(SPECIES * 0x400), "icon_palettes": _blank(0x60), "icon_palette_indices": _blank(SPECIES)}


static func _battle_runs() -> Dictionary:
	var out: Dictionary = _table(Gen3BattleUiAssets)
	var still: PackedByteArray = var_to_bytes([])
	var ball: Dictionary = {"tile_tag": 1, "palette_tag": 1, "anims": [], "affine": [], "shape": 0, "size": 0, "affine_mode": 0, "blend": 0, "priority": 0, "tile": 0}
	var balls: Array = []
	balls.resize(Gen3BattleUiAssets.BALL_COUNT)
	balls.fill(ball)
	out.merge({"front_anims": still, "player_affine": still, "opponent_affine": still, "box_map": _blank(0x1000), "ball_templates": var_to_bytes(balls), "particle_templates": var_to_bytes(balls)}, true)
	for index: int in Gen3BattleUiAssets.BALL_COUNT:
		out.merge({"ball_%d" % index: _blank(0x180), "ball_palette_%d" % index: _blank(0x20), "particle_%d" % index: _blank(0x100), "particle_palette_%d" % index: _blank(0x20), "trainer_back_anims_%d" % index: still})
	return out


static func _table(provider: GDScript) -> Dictionary: # Every run a cartridge has, all noughts.
	var out: Dictionary = {}
	for name: String in provider.TABLE:
		var size: int = (provider.TABLE[name][0] as Array).max() if provider.TABLE[name][0] is Array else int(provider.TABLE[name][0])
		out[name] = _blank(size if size != Gen3Assets.LZ else (0xC0 if name.contains("palette") else 0x1000))
	return out


static func _mail_runs() -> Dictionary: # Letters in a colour apiece, written in ink 0x7FFF.
	var rows: PackedByteArray = _blank(Gen3MailAssets.DESIGNS * Gen3MailAssets.ROW_BYTES)
	var out: Dictionary = {"rows": rows}
	for design: int in Gen3MailAssets.DESIGNS:
		rows.encode_u16(design * Gen3MailAssets.ROW_BYTES + Gen3MailAssets.COLORS_AT, 0x7FFF)
		var palette: PackedByteArray = _blank(0x20)
		palette.encode_u16(2, design + 1)
		var tiles: PackedByteArray = _blank(0x40)
		for at: int in range(0x20, 0x40):
			tiles[at] = 0x11
		out.merge({"palette_%d" % design: palette, "tiles_%d" % design: tiles, "map_%d" % design: _blank(0x500)})
	return out


static func _easy_chat_runs() -> Dictionary: # Five words a group, listed backwards, their second out of use; "A" lists the same word of two groups as one.
	var out: Dictionary = {"names": PackedByteArray(), "letter_0": _halves([1 << 9, 1 << 9 | 1]), "letter_1": _halves([0xFFFF, 2, 17 << 9, 2 << 9 | 3, 3 << 9]),
		"phrase_profile": _halves([1 << 9, 1 << 9, 1 << 9, 1 << 9]), "phrase_event": _halves([2 << 9, 2 << 9, 2 << 9, 2 << 9]), "phrase_gift": _halves([3 << 9, 3 << 9, 3 << 9, 3 << 9]),
		"phrase_sayings": _halves([4 << 9, 4 << 9, 5 << 9, 6 << 9])}
	for group: int in Gen3EasyChatAssets.GROUP_COUNT:
		(out["names"] as PackedByteArray).append_array(Gen3Text.encode("GROUP %d" % group))
		out["order_%d" % group] = _halves([5, 4, 3, 2, 1] if group in Gen3EasyChatAssets.VALUE_GROUPS else [4, 3, 2, 1, 0])
		if group in Gen3EasyChatAssets.VALUE_GROUPS:
			continue
		var texts := PackedByteArray()
		for word: int in 5:
			texts.append_array(Gen3Text.encode("WORD %d %d" % [group, word]))
		out["words_%d" % group] = texts
		out["used_%d" % group] = PackedByteArray([1, 0, 1, 1, 1])
	return out


static func _halves(values: Array) -> PackedByteArray:
	var out := PackedByteArray()
	for value: int in values:
		out.append_array([value & 0xFF, value >> 8])
	return out


static func _blank(size: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	return out


static func _word(value: int) -> PackedByteArray:
	return PackedByteArray([value & 0xFF, value >> 8 & 0xFF, value >> 16 & 0xFF, value >> 24])
