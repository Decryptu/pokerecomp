class_name Gen5BattleEntry
extends RefCounted
## How the field gives way to a battle and to which song (`effect_encounter_effect.c`): `{look, song}`, the look being a
## row of `ENCOUNTER_EFFECT_CONTROLLERS`.

enum Look { GRASS, DARK_GRASS, WATER, CAVE, SAND, TRAINER, TRAINER_WATER, TRAINER_INSIDE, TRAINER_SAND, STRONG = 0x20, DRAGON, GENIE, SWORDS, ILLUSION }

const WILD: StringName = &"SEQ_BGM_VS_NORAPOKE"
const STRONG_WILD: StringName = &"SEQ_BGM_VS_TSUYOPOKE"
const TRAINER: StringName = &"SEQ_BGM_VS_TRAINER"
const VICTORY_ROAD: int = 214
const KYUREM: int = 646
const KYUREM_SONGS: Array[StringName] = [&"SEQ_BGM_VS_RAI", &"SEQ_BGM_VS_KYURAMU", &"SEQ_BGM_VS_KYUROMU"]
const OWN: Array[Array] = [ ## Species, a look and a song.
	[[571], Look.ILLUSION, STRONG_WILD], [[643], Look.DRAGON, &"SEQ_BGM_VS_SHIN"], [[644], Look.DRAGON, &"SEQ_BGM_VS_MU"],
	[[637, 380, 381, 488, 612], Look.STRONG, STRONG_WILD], [[494], Look.STRONG, &"SEQ_BGM_VS_SETPOKE"],
	[[638, 639, 640, 647], Look.SWORDS, &"SEQ_BGM_VS_SETPOKE"], [[641, 642, 645], Look.GENIE, &"SEQ_BGM_VS_MOVEPOKE"],
	[[377, 378, 379, 486], Look.STRONG, &"SEQ_BGM_VS_REGI"], [[480, 481, 482], Look.STRONG, &"SEQ_BGM_VS_UMA"],
	[[485], Look.STRONG, &"SEQ_BGM_VS_DPLEGEND"],
]


static func wild(field: Gen5Field, setup: Dictionary) -> Dictionary: ## `EventBattleCall_DecideEnvWild`; the first pair has one scene fewer before the last looks.
	var out: Dictionary = _wild(field, setup)
	if field.family == Gen5Layout.FIRST and int(out.look) >= Look.STRONG:
		out.look -= 1
	return out


static func _wild(field: Gen5Field, setup: Dictionary) -> Dictionary:
	var mon: Dictionary = setup.wild[0]
	if int(mon.species) == KYUREM:
		return {"look": Look.DRAGON, "song": KYUREM_SONGS[clampi(int(mon.get("form", 0)), 0, 2)]}
	for row: Array in OWN:
		if int(mon.species) in row[0]:
			return {"look": row[1], "song": row[2]}
	if setup.get("phenomenon", false):
		return {"look": Look.STRONG, "song": STRONG_WILD}
	var road: bool = int(field.header.parent) == VICTORY_ROAD and field.family == Gen5Layout.SECOND
	if setup.get("fishing", false):
		return {"look": Look.WATER, "song": STRONG_WILD if road else WILD}
	var look: Look = _look_at(field.player.body.under, setup.get("double", false))
	return {"look": look, "song": STRONG_WILD if road or look == Look.DARK_GRASS else WILD}


static func _look_at(square: int, both: bool) -> Look:
	var kind: int = Gen5FieldTiles.kind(square)
	if Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WATER):
		return Look.WATER
	if Gen5FieldTiles.grass(square):
		return Look.DARK_GRASS if both else Look.GRASS
	if kind == Gen5FieldTiles.SWAMP or kind == Gen5FieldTiles.GROTTO_GRASS:
		return Look.GRASS
	return Look.SAND if Gen5FieldTiles.SANDS.has(kind) else Look.CAVE


static func trainer(field: Gen5Field) -> Dictionary: ## `EventBattleCall_DecideEnvTrainer`, of those with no song of their own.
	var square: int = field.player.body.under
	var look: Look = Look.TRAINER if Gen5Area.is_outside(field.files, field.header.area) else Look.TRAINER_INSIDE
	if Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WATER):
		look = Look.TRAINER_WATER
	elif Gen5FieldTiles.SANDS.has(Gen5FieldTiles.kind(square)):
		look = Look.TRAINER_SAND
	return {"look": look, "song": TRAINER}
