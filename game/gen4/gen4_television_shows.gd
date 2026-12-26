class_name Gen4TelevisionShows
extends RefCounted
## The programmes about what players did (`tv_segment.c`, `TVSegment_LoadMessage_*` and `TVSegment_IsEligible_*`): which
## line of its bank a segment says, after its names were put in place, and whether it may be shown at all yet.

const Kind := Gen4Television.Kind
const Sighting := Gen4TelevisionNews.Sighting
const Record := Gen4TelevisionNews.Record

enum Interview { TOWER = 2, POKEMON = 4, POKETCH = 6, CONTEST = 7, PHOTO = 9, STREET, POFFIN, AMITY = 13, HALL, FACE, LAST_FACE = 18, PARTNER } ## `TV_PROGRAM_SEGMENT_*` of the interviews.
enum Town { RESORT = 6, OREBURGH = 9, FIGHT_AREA = 17 } ## `FIRST_ARRIVAL_*`

const EXPLORER_KIT: int = 428
const PARTNER_LINES: Dictionary[int, int] = {1: 52, 4: 53, 5: 54, 2: 55, 3: 55, 6: 56} ## By the Frontier's facility.
const POFFIN_LINES: Dictionary[int, int] = {Gen4Poffins.Type.RICH: 39, Gen4Poffins.Type.OVERRIPE: 40, Gen4Poffins.Type.FOUL: 41, Gen4Poffins.Type.MILD: 42}
const COMMON_POFFIN: int = 38

var field: Gen4Field
var television: Gen4Television
var names: Gen4ScriptNames
var _body: PackedByteArray
var _who: String


func _init(with: Gen4Television, writer: Gen4ScriptNames) -> void:
	television = with
	names = writer
	field = writer.field


func _seen(species: int) -> bool:
	return field.state.dex_seen.has(species)


func visited(town: int) -> bool: ## `SystemFlag_HandleFirstArrivalToZone`
	return field.state.flag(Gen4FieldFlags.FLY_POINTS + town)


func has_kit() -> bool:
	return Gen4Bag.count(field.data, field.state, EXPLORER_KIT) > 0


func fits(kind: Kind, number: int) -> bool: ## `TVSegment_IsEligible`
	var segment: int = television.segment_of(kind, number)
	_body = television.body_of(kind, number)
	match kind:
		Kind.SIGHTINGS:
			return _sighting_fits(segment as Sighting)
		Kind.RECORDS:
			return _record_fits(segment as Record)
	return _interview_fits(segment as Interview)


func _sighting_fits(segment: Sighting) -> bool:
	match segment:
		Sighting.CAUGHT:
			return _seen(_body.decode_u16(6))
		Sighting.FISHED:
			return _body.decode_s32(8) == 0 or _seen(_body.decode_u16(0))
		Sighting.EGG, Sighting.RENAMED, Sighting.SAFARI, Sighting.SEALS:
			return _seen(_body.decode_u16(0))
		Sighting.STORAGE:
			return field.family == &"platinum" and _seen(_body.decode_u16(0))
		Sighting.HERBS:
			return field.family == &"diamond" and _seen(_body.decode_u16(0))
		Sighting.TREASURE, Sighting.FLAG_TAKEN, Sighting.FLAG_LOST:
			return has_kit()
		Sighting.BARE_VILLA, Sighting.FURNITURE:
			return visited(Town.RESORT)
	return true


func _record_fits(segment: Record) -> bool:
	match segment:
		Record.TOWER:
			return _seen(_body.decode_u16(2)) and visited(Town.FIGHT_AREA)
		Record.SIZE:
			return _seen(_body.decode_u16(0))
		Record.TRAPS, Record.FLAGS:
			return has_kit()
		Record.BATTLE_POINTS:
			return visited(Town.FIGHT_AREA)
		Record.TRADES:
			return visited(Town.OREBURGH)
	return true


func _interview_fits(segment: Interview) -> bool:
	match segment:
		Interview.POKEMON, Interview.PHOTO:
			return _seen(_body.decode_u16(0))
		Interview.CONTEST:
			return _seen(_body.decode_u16(2))
		Interview.TOWER, Interview.HALL, Interview.PARTNER:
			return visited(Town.FIGHT_AREA)
	return true


func line(kind: Kind, number: int) -> int: ## `TVSegment_LoadMessage`
	var segment: int = television.segment_of(kind, number)
	_body = television.body_of(kind, number)
	_who = television.who(kind, number)
	match kind:
		Kind.SIGHTINGS:
			return _sighting(segment as Sighting)
		Kind.RECORDS:
			return _record(segment as Record)
	return _interview(segment as Interview)


# --- Its names -----------------------------------------------------------------------------------------------------

func _species(slot: int, at: int) -> void:
	names.write(slot, names.species_name(_body.decode_u16(at)))


func _nickname(slot: int, at: int) -> void:
	names.write(slot, Gen4Television.name_in(_body, at, Gen4TelevisionNews.NAME))


func _of(slot: int, bank: StringName, index: int) -> void:
	names.write(slot, names.of(bank, index))


func _word(slot: int, at: int) -> void:
	names.write(slot, names.word(_body.decode_u16(at)))


func _count(slot: int, count: int) -> void:
	names.write(slot, str(count))


# --- Trainer sightings -----------------------------------------------------------------------------------------------

func _sighting(segment: Sighting) -> int:
	names.write(1 if segment == Sighting.HIDDEN_ITEM else 2 if segment == Sighting.SHOPPING else 0, _who)
	match segment:
		Sighting.CAUGHT, Sighting.NOT_CAUGHT, Sighting.FISHED, Sighting.EGG, Sighting.RENAMED, Sighting.SAFARI, Sighting.STORAGE, Sighting.HERBS, Sighting.SEALS:
			return _sighted_mon(segment)
		Sighting.GROUP_LEFT, Sighting.GROUP_MADE:
			_nickname(1, 0)
			return 6 if segment == Sighting.GROUP_LEFT else 32
		Sighting.HIDDEN_ITEM:
			_of(0, &"locations", _body.decode_u16(2))
			_of(2, &"item_names", _body.decode_u16(0))
			return 10
		Sighting.SHOPPING:
			_of(0, &"item_names", _body.decode_u16(0))
			_count(1, _body[2])
			_of(3, &"item_names_plural", _body.decode_u16(0))
			return 11
		Sighting.TREASURE:
			_of(1, &"underground_items", _body.decode_u16(0))
			_count(2, _body.decode_u16(2))
			return 24
		Sighting.BERRIES, Sighting.NO_BERRIES:
			_of(1, &"item_names", _body.decode_u16(0))
			if segment == Sighting.BERRIES:
				_count(2, _body.decode_u16(4))
			return 30 if segment == Sighting.BERRIES else 31
		Sighting.FLAG_TAKEN, Sighting.FLAG_LOST:
			names.write(1, Gen4Television.name_in(_body, 4, 8))
			return 36 if segment == Sighting.FLAG_TAKEN else 37
		Sighting.FURNITURE:
			_of(1, &"furniture", _body[0])
			return 39
	return 38


func _sighted_mon(segment: Sighting) -> int:
	match segment:
		Sighting.CAUGHT:
			_species(1, 6)
			_of(2, &"item_names", _body.decode_u16(34))
			_count(3, _body.decode_u16(4))
			if _body[11] == 0:
				return 1
			_nickname(4, 12)
			return 0
		Sighting.NOT_CAUGHT:
			_count(1, _body.decode_u16(4))
			return 2 if _body.decode_s32(0) == Gen4BattleIds.BATTLE_RESULT_WIN else 3
		Sighting.FISHED:
			if _body.decode_s32(8) == 0:
				return 5
			_of(1, &"item_names", _body.decode_u16(6))
			_species(2, 0)
			return 4
		Sighting.EGG:
			_of(1, &"locations", _body.decode_u16(6))
			_species(2, 0)
			return 12
		Sighting.SEALS:
			_of(1, &"seals", _body[6])
			_species(2, 0)
			return 33 + field.below(3)
	_species(1, 0)
	match segment:
		Sighting.RENAMED:
			_nickname(2, 6)
			return 17 + field.below(5)
		Sighting.SAFARI:
			_count(2, _body[5])
			return 26
		Sighting.HERBS:
			_of(2, &"item_names", _body.decode_u16(6))
			return 29
	return 27 if _body[2] == Gen4Mon.GENDER_MALE else 28


# --- Records --------------------------------------------------------------------------------------------------------

func _record(segment: Record) -> int:
	names.write(0, _who)
	match segment:
		Record.TOWER:
			_species(1, 2)
			_count(2, _body.decode_u16(0))
			return 0 if _body[7] != 0 else 1
		Record.SIZE:
			var size: int = (_body.decode_u32(8) * 1000 / 254 + 5) / 10 ## `MM_TO_TENTH_OF_INCH`
			_species(1, 0)
			_count(2, size / 10)
			_count(3, size % 10)
			return 2
		Record.SLOTS:
			for slot: int in 3:
				_count(slot + 1, _body.decode_u32([8, 0, 4][slot]))
			return 3
		Record.RIBBONS:
			if _body[24] != 0:
				_nickname(1, 0)
			else:
				_species(1, 28)
			_of(2, &"ribbon_names", _body[22])
			_count(3, _body[23])
			return 4
		Record.BERRIES:
			_of(1, &"berries", _body.decode_u16(0) - Gen4ScriptNames.FIRST_BERRY)
			return 5
		Record.TRAPS:
			_of(1, &"traps", _body.decode_u16(0))
			_count(2, mini(_body.decode_u16(2), Gen4TelevisionNews.MOST))
			return 7
		Record.FLAGS:
			_count(1, mini(_body.decode_u16(0), Gen4TelevisionNews.MOST))
			return 8
		Record.BATTLE_POINTS:
			_count(1, _body.decode_u32(4))
			return 9
	_count(1, _body.decode_u16(2))
	return 10


# --- Interviews -----------------------------------------------------------------------------------------------------

func _interview(segment: Interview) -> int:
	names.write(1 if segment == Interview.TOWER else 4 if segment == Interview.CONTEST else 0, _who)
	match segment:
		Interview.TOWER:
			_count(0, _body.decode_u16(2))
			_word(2, 4)
			return 8 if _body[1] == 1 else 9
		Interview.POKETCH:
			_of(1, &"poketch", _body.decode_s32(0))
			_word(2, 4)
			return 16
		Interview.STREET:
			return 21 + _body.decode_s32(0) - 1
		Interview.POFFIN:
			names.write(1, Gen4Poffins.title(field.data, _body[1]))
			_word(2, 2)
			return POFFIN_LINES.get(int(_body[1]), COMMON_POFFIN)
		Interview.PARTNER:
			names.write(1, Gen4Television.name_in(_body, 6, 8))
			_word(2, 22)
			return PARTNER_LINES.get(int(_body[1]), 52)
	if segment >= Interview.FACE and segment <= Interview.LAST_FACE:
		_word(1, 0)
		return 48 + segment - Interview.FACE
	return _interviewed_mon(segment)


func _interviewed_mon(segment: Interview) -> int:
	match segment:
		Interview.POKEMON:
			_species(1, 0)
			_word(3, 28)
			if _body[5] == 0:
				return 11
			_nickname(2, 6)
			return 10
		Interview.CONTEST:
			var texts: int = Gen4SuperContest.TEXTS[field.family]
			_species(0, 2)
			names.write(1, field.line(texts, Gen4SuperContest.TYPE_TEXT + _body[8]))
			names.write(2, field.line(texts, Gen4SuperContest.RANK_TEXT + _body[7]))
			_count(3, _body[9])
			_word(5, 10)
			return 18 if _body[9] == 1 else 17
		Interview.PHOTO:
			_species(1, 0)
			_word(2, 2)
			return 20
		Interview.HALL:
			_species(1, 2)
			if _body[7] != 0:
				_nickname(2, 8)
			else:
				_species(2, 2)
			_word(3, 30)
			return 47
	_species(1, 2)
	_of(2, &"nature_names", _body[30])
	_word(5, 36)
	match _body[31]:
		1:
			_of(3, &"item_names", _body.decode_u16(34))
			return 46
		2:
			_of(3, &"accessories", _body[32])
			return 44
	return 45
