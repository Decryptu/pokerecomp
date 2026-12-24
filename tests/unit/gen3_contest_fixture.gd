class_name Gen3ContestFixture
extends Gen3MenuFixture # A made-up Hoenn cartridge whose move n has contest effect n - 1, worth 20 and startling by 30, and category (n - 1) % 5. Move 1 leads to move 2.

const FOES: int = 16 # Foe n is of rank n / 4 and of every category, but the last of each rank, which the game's end brings or takes away.
const HUNG: int = 8 # Portrait n of a new game shows "OLD n" of "ONE n", of category n % 5 and rank n % 4.
const FAVORITE: int = 7 # What the first script scores up.
const FAVORED: int = 10


static func hall(game: StringName = RomRegistry.EMERALD) -> Gen3ContestFixture:
	var out := Gen3ContestFixture.new()
	out.id = game
	out.generation = RomRegistry.GEN3
	return out


func _runs_of(section: StringName) -> Dictionary:
	var runs: Dictionary = super(section)
	match section:
		&"contest": return _contest_runs()
		&"painting": return _painting_runs()
		&"summary_ui":
			var moves: PackedByteArray = _blank(0xB18)
			var effects: PackedByteArray = _blank(0xC0)
			for effect: int in Gen3ContestEffects.EFFECTS.size():
				moves[(effect + 1) * 8] = effect
				moves[(effect + 1) * 8 + 1] = effect % 5
				effects[effect * 4 + 1] = 20
				effects[effect * 4 + 2] = 30
			moves[1 * 8 + 2] = 1
			moves[2 * 8 + 3] = 1
			runs["contest_moves"] = moves
			runs["contest_effects"] = effects
	return runs


func _contest_runs() -> Dictionary:
	var foes: PackedByteArray = _blank(FOES * Gen3Contest.MEMBER_BYTES)
	var filter: PackedByteArray = _blank(FOES)
	for index: int in FOES:
		var at: int = index * Gen3Contest.MEMBER_BYTES
		foes.encode_u16(at, index + 1)
		_put(foes, at + 2, "FOE%d" % index)
		_put(foes, at + 0xD, "OWN%d" % index)
		foes[at + 0x15] = index + 5
		foes[at + 0x18] = 1
		foes[at + 0x1C] = index / 4 | 0x7C
		for slot: int in 4:
			foes.encode_u16(at + 0x1E + slot * 2, slot + 5)
		foes[at + 0x26] = 10
		filter[index] = [0, 0, Gen3Contest.NOT_AFTER, Gen3Contest.ONLY_AFTER][index % 4]
	var excitement: PackedByteArray = _blank(25)
	for index: int in 5:
		excitement[index * 5 + index] = 1
		excitement[index * 5 + (index + 1) % 5] = 0xFF
	var out: Dictionary = _table(Gen3ContestAssets)
	for name: String in Gen3ContestAssets.TEXTS:
		out[name] = Gen3Text.encode("WORDS")
	for name: String in Gen3ContestAssets.LISTS:
		for index: int in int(Gen3ContestAssets.LISTS[name][0]):
			out["%s_%d" % [name, index]] = Gen3Text.encode("SAID")
	out.merge({"opponents": foes, "opponent_filter": filter, "scripts": _pick_scripts(), "combo_starters": PackedByteArray([0, 1]), "excitement": excitement, "winners": _portraits()}, true)
	return out


static func _portraits() -> PackedByteArray:
	var out: PackedByteArray = _blank(HUNG * Gen3ContestWinners.ROW)
	for slot: int in HUNG:
		var at: int = slot * Gen3ContestWinners.ROW
		out.encode_u16(at + 8, slot + 1)
		out[at + 0xA] = slot % 5
		_put(out, at + 0xB, "OLD %d" % slot)
		_put(out, at + 0x16, "ONE %d" % slot)
		out[at + 0x1E] = slot % 4
	return out


static func _painting_runs() -> Dictionary: # The background's colour 1 is white, and every frame is all of it.
	var out: Dictionary = _table(Gen3PaintingAssets)
	out["palettes"].encode_u16(2, 0x7FFF)
	for frame: int in 6:
		out["tiles_%d" % frame].fill(1)
	for name: String in Gen3PaintingAssets.TEXTS:
		out[name] = Gen3Text.encode(" %s " % name.trim_prefix("text_").to_upper())
	for name: String in Gen3PaintingAssets.LISTS:
		for index: int in int(Gen3PaintingAssets.LISTS[name][0]):
			out["%s_%d" % [name, index]] = Gen3Text.encode("%s %d " % [name.trim_prefix("text_").to_upper(), index])
	return out


func contest(stream: Gen3Random, category: int = 0, rank: int = 0) -> Gen3Contest: # The player's moves are 1 to 4.
	var out := Gen3Contest.new(self, stream, category, rank)
	out.invite(self, false)
	out.enter(mon("A", {"moves": [1, 2, 3, 4], "contest": [200, 0, 0, 0, 0, 0]}), "ASH", 0)
	return out


static func _pick_scripts() -> PackedByteArray: # The first scores a move of effect FAVORITE - 1 up; the others end at once.
	var out: PackedByteArray = _blank(32 * 4)
	var first: int = out.size()
	out.append_array(PackedByteArray([0x28, FAVORITE - 1, 0, 0, 0, 0, Gen3ContestAi.END, Gen3ContestAi.SCORE, FAVORED, Gen3ContestAi.END]))
	for index: int in 32:
		out.encode_u32(index * 4, 0x08000000 + (first if index == 0 else first + 6))
	out.encode_u32(first + 2, 0x08000000 + first + 7)
	return out


static func _put(into: PackedByteArray, at: int, text: String) -> void:
	var name: PackedByteArray = Gen3Text.encode(text)
	for index: int in name.size():
		into[at + index] = name[index]
