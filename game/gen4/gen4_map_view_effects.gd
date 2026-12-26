class_name Gen4MapViewEffects
extends RefCounted

## The field's effects on the map view: grass over the feet, tracks, dust, ripples, emotes, what
## hides a trainer, the mounts, wet soil and the arrow of a way out (`field_effect_manager.c`).
## Each frame: [method take] for the field's rows, [method Gen4MapViewPeople.step], [method step].

const GRASS_AT := Vector3(8.0, 0.0, 18.0) ## From the corner of its square.
const MUD_GRASS_AT := Vector3(7.5, -8.0, 13.0)
const DUST_AT := Vector3(0.0, 0.0, 8.0) ## From the middle.
const RIPPLE_AT := Vector3(0.0, -8.0, 1.0)
const MUD_RIPPLE_AT := Vector3(0.0, -8.0, 0.0)
const PATCH_AT := Vector3(8.0, 1.0, 9.0)
const SPARKLE_AT := Vector3(0.0, 0.0, 8.0)
const TRACKS_AT := Vector3(0.0, -8.0, 1.0)
const DEEP_TRACKS_AT := Vector3(0.0, -10.0, -2.0)
const FEET: int = 1
const WHEELS: int = 2
const BENDS: Array[Array] = [[4, 4, 7, 6], [4, 4, 9, 8], [8, 6, 5, 5], [9, 7, 5, 5]] ## `Unk_ov5_022003C4`: by the way before, then the way now.
const SOILS: Array[Gen4MapViewEffect.Kind] = [
	Gen4MapViewEffect.Kind.SOIL_VERY_DRY, Gen4MapViewEffect.Kind.SOIL_DRY, Gen4MapViewEffect.Kind.SOIL_MOIST,
]
const ARROW_TURNS: Array[float] = [PI, 0.0, -PI / 2.0, PI / 2.0]
const RODS: Dictionary[String, int] = {"cast": 1, "bite": 2, "landed": 3, "end": 0}
const ARROW_BEAT: int = 16
const ARROW_STEP: float = 2.0

var _view: Gen4MapView
var _people: Gen4MapViewPeople
var _live: Array[Gen4MapViewEffect] = []
var _moves: Gen4MapViewMoves
var _models: Gen4MapViewModels
var _dark: Gen4MapViewDark
var _covers: Dictionary[Gen4Object, Gen4MapViewEffect] = {}
var _soils: Dictionary[Gen4Object, Gen4MapViewEffect] = {}
var _mount: Gen4MapViewMount
var _arrow: Gen4ObjectSprite
var _arrow_way: int = -1
var _arrow_beat: int = 0


func _init(view: Gen4MapView, people: Gen4MapViewPeople, screen: Gen4Surface = null) -> void: ## [param screen] only for Sweet Scent, which colours it.
	_view = view
	_people = people
	_moves = Gen4MapViewMoves.new(view, people, screen)
	_models = Gen4MapViewModels.new(view)
	_dark = Gen4MapViewDark.new(view)


## Shows what a row of the field asks for; false when it is not for here.
func take(row: Dictionary) -> bool:
	if _moves.take(row) or _models.take(row) or _dark.take(row):
		return true
	match String(row["kind"]):
		"emote":
			var emote: int = row["emote"]
			return _begin(row, Gen4MapViewEffect.Kind.EMOTE + emote if emote < 2 else Gen4MapViewEffect.Kind.FEELING + emote - 2, Vector3.ZERO)
		"field_effect":
			return _take_effect(row)
		"fishing":
			var player: Gen4MapViewPerson = _people.person_of(_people.crowd.player)
			if player != null:
				player.rod = RODS[row["state"]]
			return true
		"mount":
			if _mount is Gen4MapViewMountAbyss:
				(_mount as Gen4MapViewMountAbyss).ride = row if row.has("angles") else {}
			return true
	return false


func shine(person: Gen4MapViewPerson) -> void:
	_add(Gen4MapViewEffect.Kind.SPARKLE, person.head() + SPARKLE_AT, person)


func busy(row: Dictionary) -> bool: ## Whether what [method take] began for [param row] is still seen.
	return _moves.busy(row) or _live.any(func(effect: Gen4MapViewEffect) -> bool: return is_same(effect.row, row))


func step() -> void:
	if _people.crowd.paused:
		return
	for effect: Gen4MapViewEffect in _live.duplicate():
		if not effect.step():
			effect.drop()
			_live.erase(effect)
	for person: Gen4MapViewPerson in _people.changed:
		shine(person)
	_hide_people()
	_wet_soils()
	_carry()
	_moves.step()
	_models.step()
	_dark.step()
	_point_out()


func close() -> void:
	_moves.close()
	_models.close()
	_dark.close()
	for effect: Gen4MapViewEffect in _live + _covers.values() + _soils.values():
		effect.drop()
	_live.clear()
	_covers.clear()
	_soils.clear()
	if _mount != null:
		_mount.drop()
		_mount = null
	if _arrow != null:
		_arrow.queue_free()
		_arrow = null


func _add(kind: int, at: Vector3, person: Gen4MapViewPerson = null) -> Gen4MapViewEffect:
	var effect := Gen4MapViewEffect.new(_view, kind as Gen4MapViewEffect.Kind, at, person)
	_live.append(effect)
	return effect


func _begin(row: Dictionary, kind: int, at: Vector3) -> bool:
	var person: Gen4MapViewPerson = _people.person_of(row["object"])
	if person != null:
		_add(kind, at, person).row = row
	return true


func _take_effect(row: Dictionary) -> bool:
	var effect: String = row["effect"]
	if effect == "radar_patch":
		_add(Gen4MapViewEffect.Kind.PATCH_SHAKES + int(row["shake"]), _corner(row["x"], row["z"], _people.crowd.player.position.y) + PATCH_AT)
		return true
	var who: Gen4Object = row.get("object")
	var person: Gen4MapViewPerson = _people.person_of(who)
	if not effect in ["grass", "tracks", "wade", "splash", "dust", "reveal", "crumble"]:
		return false
	if person == null:
		return true
	var middle: Vector3 = _middle(row.get("x", who.tile.x), row.get("z", who.tile.z), person)
	match effect:
		"grass":
			_grow(row, person)
		"tracks":
			_mark(row, person)
		"wade":
			if not _live.any(func(old: Gen4MapViewEffect) -> bool: return old.who == who and old.life == Gen4MapViewEffect.Life.CLING):
				_begin(row, Gen4MapViewEffect.Kind.SPLASH, person.stand() + Gen4MapViewEffect.SPLASH_AT)
		"splash":
			var at: Vector3i = row.get("at", who.tile)
			var mud: bool = row["mud"]
			_begin(row, Gen4MapViewEffect.Kind.MUD_RIPPLE if mud else Gen4MapViewEffect.Kind.RIPPLE, _middle(at.x, at.z, person) + (MUD_RIPPLE_AT if mud else RIPPLE_AT))
		"dust":
			_begin(row, Gen4MapViewEffect.Kind.DUST, middle + DUST_AT)
		"reveal":
			_begin(row, Gen4MapViewEffect.Kind.SMOKE, middle + DUST_AT)
		"crumble":
			_begin(row, Gen4MapViewEffect.Kind.SNOWBALL, person.head())
	return true


static func _middle(x: int, z: int, person: Gen4MapViewPerson) -> Vector3:
	return Vector3(x * Gen4MapView.TILE + 8.0, person.stand().y, z * Gen4MapView.TILE + 8.0)


func _corner(x: int, z: int, from: int) -> Vector3: ## With the ground's height there.
	var height: int = _people.crowd.ground.height(from, x << 16, z << 16)
	return Vector3(x * Gen4MapView.TILE, (from if height == Gen4FieldGround.NO_HEIGHT else height) / Gen4MapViewPerson.UNITS, z * Gen4MapView.TILE)


func _grow(row: Dictionary, person: Gen4MapViewPerson) -> void: ## `ov5_021F2EA4`, `ov5_021F3844`, `ov5_021F3AEC`.
	var muddy: bool = Gen4FieldTiles.grassy_mud(person.who.under)
	var kind: int = Gen4MapViewEffect.Kind.TALL_GRASS if row["tall"] else Gen4MapViewEffect.Kind.GRASS
	var at: Vector3 = _corner(row["x"], row["z"], person.who.position.y)
	_begin(row, Gen4MapViewEffect.Kind.MUD_GRASS if muddy else kind, at + (MUD_GRASS_AT if muddy else GRASS_AT))
	if muddy or row["still"]:
		_live[-1].settle()


func _mark(row: Dictionary, person: Gen4MapViewPerson) -> void: ## `sub_02063994` and `ov5_021F1ECC`.
	var by: int = person.sprite.sheet.tracks if person.sprite.sheet != null else 0
	var ground: String = row["ground"]
	var facing: int = person.who.facing
	if by == 0 or by == WHEELS and ground == "shaded_snow":
		return
	var deep: bool = ground == "deep_snow"
	var wheels: bool = deep or by == WHEELS and ground == "sand"
	var kind: int = Gen4MapViewEffect.Kind.SAND_TRACKS if ground == "sand" else Gen4MapViewEffect.Kind.SNOW_TRACKS
	var bend: int = BENDS[person.way if person.way >= 0 else facing][facing]
	var at: Vector3 = _middle(row["from_x"], row["from_z"], person)
	_begin(row, kind + (bend if wheels else facing), at + (DEEP_TRACKS_AT if deep or ground == "snow" else TRACKS_AT))


func _hide_people() -> void: ## `ov5_021F3D90`: under snow, sand, a rock or grass until they spring out.
	for person: Gen4MapViewPerson in _people.everybody():
		var who: Gen4Object = person.who
		if who.disguise >= 0 and not _covers.has(who):
			var kind: int = Gen4MapViewEffect.Kind.COVER_SNOW + who.disguise
			_covers[who] = Gen4MapViewEffect.new(_view, kind as Gen4MapViewEffect.Kind, _middle(who.tile.x, who.tile.z, person), person)
	_drop_from(_covers, func(who: Gen4Object) -> bool: return who.disguise < 0)


func _wet_soils() -> void: ## `BerryPatchMoistureEffect_Update`
	for person: Gen4MapViewPerson in _people.everybody():
		var found: Dictionary = _people.patch(person.who)
		if found.is_empty() or int(found["stage"]) == Gen4FieldBerries.Stage.NONE:
			continue
		var kind: Gen4MapViewEffect.Kind = SOILS[Gen4FieldBerries.moisture(found)]
		var old: Gen4MapViewEffect = _soils.get(person.who)
		if old != null and old.kind != kind:
			old.drop()
		if old == null or old.kind != kind:
			_soils[person.who] = Gen4MapViewEffect.new(_view, kind, person.stand(), person)
		_soils[person.who].sprite.visible = not person.who.hidden
	_drop_from(_soils, func(who: Gen4Object) -> bool: return int(_people.patch(who).get("stage", 0)) == Gen4FieldBerries.Stage.NONE)


func _drop_from(effects: Dictionary[Gen4Object, Gen4MapViewEffect], over: Callable) -> void:
	for who: Gen4Object in effects.keys():
		if _people.person_of(who) == null or over.call(who):
			effects[who].drop()
			effects.erase(who)


func _carry() -> void:
	var person: Gen4MapViewPerson = _people.person_of(_people.crowd.player)
	if person == null:
		return
	var who: Gen4Object = person.who
	var here: int = _people.crowd.ground.behaviour(who.tile.x, who.tile.z)
	var climbs: bool = here in [Gen4FieldTiles.ROCK_CLIMB_NORTH_SOUTH, Gen4FieldTiles.ROCK_CLIMB_EAST_WEST]
	var wanted: bool = person.swims() or climbs
	if wanted and _mount == null:
		var ahead: bool = person.swims() and not who.flies and not who.on_water(_people.crowd.ground, here)
		var square: Vector3i = who.ahead(who.facing) if ahead else who.tile
		var at: Vector3 = _corner(square.x, square.z, who.position.y) + Vector3(8.0, 0.0, 8.0)
		var how: GDScript = Gen4MapViewMountAbyss if _people.crowd.ground is Gen4FieldPuzzleDistortionGround else Gen4MapViewMount
		_mount = how.new(_view, person, person.swims(), Vector2i(square.x, square.z), at)
	if _mount == null:
		return
	_mount.step(wanted)
	if _mount.over:
		_mount.drop()
		_mount = null


## `ov5_021F62A0`: an arrow on the square ahead, for a player who faces the way a warp under them
## leads.
func _point_out() -> void:
	var player: Gen4Object = _people.crowd.player
	if player == null:
		return
	var side: int = Gen4FieldTiles.WARP_ENTRANCES.find(_people.crowd.ground.behaviour(player.tile.x, player.tile.z))
	var shown: bool = side >= 0 and side == player.facing
	if _arrow == null and shown:
		_arrow = Gen4ObjectSprite.new(_view, Gen4MapViewEffect.look(Gen4MapViewEffect.Kind.EXIT))
		_view.add_child(_arrow)
	if _arrow == null:
		return
	_arrow_beat = _arrow_beat + 1 if shown and side == _arrow_way else 1
	_arrow_way = side if shown else -1
	_arrow.visible = shown
	if shown:
		var step_out := Vector3(Gen4Object.STEPS[side].x, 0.0, Gen4Object.STEPS[side].y)
		var away: float = Gen4MapView.TILE + (ARROW_STEP if _arrow_beat / ARROW_BEAT % 2 == 1 else 0.0)
		_arrow.position = Vector3(player.tile.x * Gen4MapView.TILE + 8.0, player.position.y / Gen4MapViewPerson.UNITS, player.tile.z * Gen4MapView.TILE + 8.0) + step_out * away
		_arrow.rotation.y = ARROW_TURNS[side]
