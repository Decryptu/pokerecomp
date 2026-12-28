class_name Gen5SramDex
extends RefCounted
## The Pokédex of a Generation 5 save, one species at a time so that a row nobody changed keeps its bits, the medals and the Habitat List.

const CAUGHT_AT: int = 8
const SEEN_AT: int = 0x5C
const SHOWN_AT: int = 0x1AC
const FORMS_AT: int = 0x2FC
const KIND_BYTES: int = 0x54
const KINDS: int = 4
const FORM_BYTES: Dictionary[StringName, int] = {Gen5Layout.FIRST: 9, Gen5Layout.SECOND: 11}
const LANGUAGE_BYTES: int = 0x1B0
const HEAD: Dictionary[StringName, Dictionary] = {
	Gen5Layout.FIRST: {"national": [0, 1], "obtained": [1, 10], "mode": [11, 1], "last": [12, 10]},
	Gen5Layout.SECOND: {"national": [0, 1], "habitats": [1, 1], "obtained": [2, 8], "mode": [10, 2], "last": [12, 10]},
}
const YES: Array[String] = ["national", "habitats", "obtained"]
const MEDAL: Dictionary = {"year": [0, 7], "month": [7, 4], "day": [11, 5], "status": [16, 3], "new": [19, 1]}
const FAVORITE_AT: int = 0x3FC
const RANK_AT: int = 0x3FD
const EXPLAINED_AT: int = 0x3FE
const STAMPS_AT: int = 0x44A ## In the medals' block, a byte for each place of the Habitat List.
const STAMPED: int = 70
const HABITATS_AT: int = 0x490

var _parts: Gen5SramParts
var _block: Gen5SramBlock
var _forms_at: Dictionary[int, int] = {} ## Where the bits of a species with forms begin.
var _counts: Dictionary = Gen5Dex.FORMS
var _form_bytes: int


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_block = parts.block("dex")
	_form_bytes = FORM_BYTES[parts.family]
	if parts.later:
		_counts = Gen5Dex.FORMS.merged(Gen5Dex.LATER_FORMS)
	var next: int = 0
	for species: int in _counts:
		_forms_at[species] = next
		next += _counts[species]


func run(row: Dictionary) -> void:
	var extra: Dictionary = row["extra"]
	_head(extra.get_or_add("dex", {}))
	if _parts.writing:
		_write(row, extra["dex"])
	else:
		_read(row, extra["dex"])
	if _parts.later:
		_medals(extra)
		_habitats(extra.get_or_add(Gen5Habitats.KEY, {}))


func _head(dex: Dictionary) -> void:
	for name: String in HEAD[_parts.family]:
		var place: Array = HEAD[_parts.family][name]
		if name in YES:
			_block.truth(dex, name, 4, place[0], place[1])
		elif not _parts.writing or dex.has(name):
			_block.bits(dex, name, 4, place[0], place[1])
	_block.number(dex, "spinda", _languages_at() + LANGUAGE_BYTES, 4)


func _read(row: Dictionary, dex: Dictionary) -> void:
	row["dex_seen"] = []
	row["dex_caught"] = []
	dex["met"] = {}
	for species: int in range(1, Gen5Dex.LAST + 1):
		var caught: bool = _has(CAUGHT_AT, species - 1)
		var met: Array = _row(species)
		if met[Gen5Dex.Row.KINDS] != 0 or caught:
			row["dex_seen"].append(species)
			dex["met"][str(species)] = met
		if caught:
			row["dex_caught"].append(species)


func _write(row: Dictionary, dex: Dictionary) -> void:
	var caught: Dictionary = _listed(row.get("dex_caught", []))
	var seen: Dictionary = _listed(row.get("dex_seen", []))
	var met: Dictionary = dex.get("met", {})
	for species: int in range(1, Gen5Dex.LAST + 1):
		_mark(CAUGHT_AT, species - 1, caught.has(species))
		var asked: Array = [0, 0, 0, 0, 0, 0]
		if seen.has(species):
			asked = met.get(str(species), [1, 1, 0, 0, 0, 0])
		var held: Array = _row(species)
		if range(asked.size()).any(func(part: int) -> bool: return int(asked[part]) != int(held[part])):
			_put(species, asked)


static func _listed(numbers: Array) -> Dictionary:
	var out: Dictionary = {}
	for number: Variant in numbers:
		out[int(number)] = true
	return out


func _row(species: int) -> Array: ## As [enum Gen5Dex.Row] has it.
	var kinds: int = 0
	var kind: int = 0
	for each: int in KINDS:
		kinds |= int(_has(SEEN_AT + each * KIND_BYTES, species - 1)) << each
		if _has(SHOWN_AT + each * KIND_BYTES, species - 1):
			kind = each
	var out: Array = [kinds, int(kinds & 3 != 0), int(kinds & 12 != 0), kind, 0, 0]
	if _forms_at.has(species):
		var shiny: int = int(kind >= Gen5Dex.Kind.SHINY_MALE)
		out[Gen5Dex.Row.FORMS] = _bits(FORMS_AT, _forms_at[species], _counts[species])
		out[Gen5Dex.Row.SHINY_FORMS] = _bits(FORMS_AT + _form_bytes, _forms_at[species], _counts[species])
		for form: int in _counts[species]:
			if _has(FORMS_AT + (2 + shiny) * _form_bytes, _forms_at[species] + form):
				out[Gen5Dex.Row.SHOWN_FORM] = form
	if species <= Gen5Dex.LAST_IN_LANGUAGES:
		out[Gen5Dex.Row.LANGUAGES] = _bits(_languages_at(), (species - 1) * Gen5Dex.LANGUAGES.size(), Gen5Dex.LANGUAGES.size())
	return out


func _put(species: int, row: Array) -> void:
	for kind: int in KINDS:
		_mark(SEEN_AT + kind * KIND_BYTES, species - 1, int(row[Gen5Dex.Row.KINDS]) >> kind & 1 != 0)
		_mark(SHOWN_AT + kind * KIND_BYTES, species - 1, int(row[Gen5Dex.Row.KINDS]) != 0 and kind == int(row[Gen5Dex.Row.SHOWN_KIND]))
	for form: int in _counts.get(species, 0):
		var at: int = _forms_at[species] + form
		_mark(FORMS_AT, at, int(row[Gen5Dex.Row.FORMS]) >> form & 1 != 0)
		_mark(FORMS_AT + _form_bytes, at, int(row[Gen5Dex.Row.SHINY_FORMS]) >> form & 1 != 0)
		for shiny: int in 2:
			var shown: bool = form == int(row[Gen5Dex.Row.SHOWN_FORM]) and shiny == int(int(row[Gen5Dex.Row.SHOWN_KIND]) >= Gen5Dex.Kind.SHINY_MALE)
			_mark(FORMS_AT + (2 + shiny) * _form_bytes, at, shown and int(row[Gen5Dex.Row.KINDS]) != 0)
	if species <= Gen5Dex.LAST_IN_LANGUAGES:
		for language: int in Gen5Dex.LANGUAGES.size():
			_mark(_languages_at(), (species - 1) * Gen5Dex.LANGUAGES.size() + language, int(row[Gen5Dex.Row.LANGUAGES]) >> language & 1 != 0)


func _languages_at() -> int:
	return FORMS_AT + _form_bytes * 4


func _has(at: int, bit: int) -> bool:
	return _block.bytes[at + (bit >> 3)] >> (bit & 7) & 1 != 0


func _mark(at: int, bit: int, on: bool) -> void:
	var here: int = at + (bit >> 3)
	_block.bytes[here] = _block.bytes[here] & ~(1 << (bit & 7)) | int(on) << (bit & 7)


func _bits(at: int, from: int, count: int) -> int:
	var out: int = 0
	for bit: int in count:
		out |= int(_has(at, from + bit)) << bit
	return out


func _medals(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("medals")
	var kept: Dictionary = extra.get_or_add(Gen5Medals.KEY, {})
	for medal: int in Gen5Medals.ALL:
		var one: Dictionary = {}
		if _parts.writing:
			if not kept.has(str(medal)):
				continue
			var saved: Array = kept[str(medal)]
			var date: Array = saved[1] if saved.size() > 1 and not (saved[1] as Array).is_empty() else [0, 0, 0]
			one = {"status": saved[0], "year": int(date[0]) % 100, "month": date[1], "day": date[2], "new": int(saved.size() > 2 and saved[2])}
		for name: String in MEDAL:
			block.bits(one, name, medal * 4, MEDAL[name][0], MEDAL[name][1])
		if not _parts.writing and one["status"] != 0:
			var known: bool = one["month"] != 0
			kept[str(medal)] = [one["status"], [int(one["year"]) + 2000, one["month"], one["day"]] if known else [], one["new"]]
	block.number(extra, Gen5Medals.FAVORITE, FAVORITE_AT)
	block.number(extra, "medal_rank", RANK_AT)
	block.number(extra, Gen5Medals.EXPLAINED, EXPLAINED_AT)


func _habitats(kept: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("medals")
	block.number(kept, "zone", HABITATS_AT, 2)
	for index: int in 2:
		block.number(kept, ["season", "kind"][index], HABITATS_AT + 2 + index)
		block.truth(kept, ["seen_told", "caught_told"][index], HABITATS_AT + 2, 16 + index * 8)
	var stamps: Dictionary = kept.get_or_add("stamps", {})
	for area: int in STAMPED:
		var bits: int = block.peek(STAMPS_AT + area, 1)
		if not _parts.writing and bits != 0:
			stamps[str(area)] = range(Gen5Habitats.WHOLE + 1).map(func(at: int) -> int: return bits >> at * 2 & 3)
		elif _parts.writing and stamps.has(str(area)):
			var given: Array = stamps[str(area)]
			block.put(STAMPS_AT + area, 1, range(given.size()).reduce(func(sum: int, at: int) -> int: return sum | int(given[at]) << at * 2, 0))
