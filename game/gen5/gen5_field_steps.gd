class_name Gen5FieldSteps
extends RefCounted
## The sounds that the ground makes under the player (`FieldPlayerGrid_UpdateTileSFX`): with every step on foot, but
## only every second one of a run and every fourth of a ride.

const RUN_EVERY: int = 2
const RIDE_EVERY: int = 4
const RUSTLE: StringName = &"SEQ_SE_FLD_09"
const TALL: StringName = &"SEQ_SE_FLD_08"
const SNOW: StringName = &"SEQ_SE_FLD_11"
const WET: StringName = &"SEQ_SE_FLD_13"
const SAND: StringName = &"SEQ_SE_FLD_14"
const DEEP_SAND: StringName = &"SEQ_SE_FLD_91"
const LEAVES: StringName = &"SEQ_SE_FLD_12"

var _last: StringName = &""
var _count: int = 0


func listen(player: Gen5FieldPlayer, crowd: Gen5Actors, season: int) -> void: ## After a move has been chosen.
	if player.move_state != Gen4FieldPlayer.Move.MOVING:
		_last = &""
		_count = 0
		return
	var every: int = RIDE_EVERY if player.form() == Gen5FieldPlayer.Form.BIKE else (RUN_EVERY if player.runs else 0)
	var id: StringName = of(player.square_ahead(player.body.facing), season)
	if id == &"" or every == 0:
		_count = 0
		_last = id
	else:
		_count = 0 if _last != id else _count
		_last = id
		if _count != 0 and _count < every:
			id = &""
		_count = 1 if _count == 0 or _count >= every else _count + 1
	if id != &"":
		crowd.notes.append({"kind": "sound", "id": id})


static func of(square: int, season: int) -> StringName: ## `TILE_CLASS_SFX_LAY1`
	var kind: int = Gen5FieldTiles.kind(square)
	if Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.RUSTLES):
		return RUSTLE
	if Gen5FieldTiles.VERY_TALL.has(kind) or kind == Gen5FieldTiles.GROTTO_GRASS:
		return TALL
	if kind == Gen5FieldTiles.SNOW or kind == Gen5FieldTiles.DEEP_SNOW:
		return SNOW
	if kind == Gen5FieldTiles.SPLASHES or kind == Gen5FieldTiles.SWAMP or Gen5FieldTiles.RIPPLES.has(kind):
		return WET
	if kind == Gen5FieldTiles.DEEP_SAND:
		return DEEP_SAND
	if kind == Gen5FieldTiles.BEACH or Gen5FieldTiles.SANDS.has(kind):
		return SAND
	if season == Gen5FieldClock.Season.WINTER and (kind == Gen5FieldTiles.PUDDLE or kind == Gen5FieldTiles.MUD):
		return SNOW
	return LEAVES if season == Gen5FieldClock.Season.AUTUMN and kind == Gen5FieldTiles.LEAVES else &""
