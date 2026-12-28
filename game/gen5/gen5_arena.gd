class_name Gen5Arena
extends Node3D

## Where a battle takes place (`view_stage.c`, `view_field.c`): the scenery all around, the ground under
## either side, those who stand on them and the camera that looks at it all. One [method tick] is a sixtieth of
## a second.

enum Style { SINGLE, DOUBLE, TRIPLE, ROTATION }
enum Side { PLAYER, ENEMY }
const TABLES: StringName = &"battle_bg_data"
const ARCHIVE: StringName = &"batt_obj"
const FIRST: Dictionary[StringName, int] = {&"terrains": 17, &"variants": 4, &"sides": 1, &"width": 4, &"edge": 4, &"padding": 0} ## Black and White's rows,
const SECOND: Dictionary[StringName, int] = {&"terrains": 20, &"variants": 8, &"sides": 2, &"width": 2, &"edge": 2, &"padding": 2} ## and their sequels'.
const RUNS: Array[Array] = [[432, 270], [420, 305], [383, 258], [361, 268], [353, 267]] ## Of the sequels' battle graphics, and how many fewer come before them in Black and White.
const FILES: int = 4 ## A model and its animations.
const NOWHERE: int = 0xFF
const SET := Vector2i(0x14, 27) ## The scenery and the ground of a shoot of Pokéstar Studios,
const FILMED: int = 0x15 ## and the scenery of a finished film without another.
const STADIUM := Vector2i(0x2E, 4) ## The World Tournament's, and its look in the final.
const LOOKS: Array[int] = [0, 4, 5, 6, 7] ## `FIELD_PARAM_VARIANTS`
const TURNING: Array[int] = [353, 354] ## The ground of a rotation battle and its turn,
const TURNING_AT: Array[int] = [10, -15]
const SHADOW_COLOURS: int = 355
const GROUND_AT: Array[int] = [0x572F, -0xCB7D]
const GROUND_SIZE: Array[float] = [1.0, 1.2, 1.5, 1.0]
const FIGHTERS: int = 14 ## Eight Pokémon and six trainers.
const TRAINERS: int = 8
const HOMES: Array[Array] = [
	[Vector3i(0x800, 0x666, 0x7000), Vector3i(0x4CD, 0x666, -0xA000)],
	[Vector3i(-0x1B00, 0x666, 0x6600), Vector3i(0x26CD, 0x666, -0xA600), Vector3i(0x2800, 0x666, 0x7A00), Vector3i(-0x2333, 0x666, -0xB900)],
	[Vector3i(-0x4000, 0x666, 0x7000), Vector3i(0x4800, 0x666, -0xC000), Vector3i(0xC00, 0x666, 0x4C00), Vector3i(0xBCD, 0x666, -0x9000), Vector3i(0x5300, 0x666, 0x6300),
		Vector3i(-0x4633, 0x666, -0xC000)],
	[Vector3i(0, 0x666, 0x7000), Vector3i(0, 0x666, -0x8000), Vector3i(-0x454C, 0x666, 0xE801), Vector3i(0x454A, 0x666, -0xF801), Vector3i(0x454A, 0x666, 0xE801),
		Vector3i(-0x454C, 0x666, -0xF801)],
	[Vector3i(0x800, 0, 0x7000), Vector3i(0, 0x666, -0xC000), Vector3i(0, 0, 0x8800), Vector3i(0x26CD, 0x666, -0xC000), Vector3i(0x3585, 0, 0x9000), Vector3i(-0x2333, 0x666, -0xC000)],
]
const SIZES: Array[Array] = [[0x1030, 0x11BF], [0x11B8, 0x118E, 0xE6A, 0x1320], [0x11F0, 0x11F0, 0x1270, 0x110E, 0xEC4, 0x13F0], [0x1040, 0x109C, 0xD80, 0x1440, 0xC00, 0x1610],
	[0x1030, 0x1300, 0xF00, 0x1300, 0xD00, 0x1300]]
const FLAT_SIZES: Array[int] = [0x20000, 0x10000]
## `SPECIES_SHADOWS`: by species and side, how far to the side and behind it its shadow falls and which way; nothing for one without.
const SHADOWS: Dictionary[Vector2i, Array] = {
	Vector2i(19, 1): [0, -0x1200, 0xEE00], Vector2i(47, 0): [-0x400, -0x400, 0xFC00], Vector2i(50, 1): [], Vector2i(51, 1): [], Vector2i(58, 1): [0, -0x1200, 0xEE00],
	Vector2i(111, 0): [-0x400, -0x600, 0xF400], Vector2i(128, 1): [0, -0x1200, 0xEE00], Vector2i(167, 1): [0, -0x1200, 0xEE00], Vector2i(227, 1): [-0x400, -0x600, 0xFE00],
	Vector2i(244, 0): [-0x400, -0x900, 0xF400], Vector2i(253, 1): [-0x400, -0xC00, 0x100], Vector2i(254, 1): [-0x400, -0xC00, 0x100], Vector2i(254, 0): [-0x400, -0xA00, 0xF000],
	Vector2i(257, 1): [-0x800, -0x1400, 0x100], Vector2i(262, 1): [0, -0x1200, 0xEE00], Vector2i(262, 0): [-0x400, -0x900, 0xF400], Vector2i(264, 1): [0, -0x1200, 0xEE00],
	Vector2i(283, 1): [-0x400, -0x1800, 0xF800], Vector2i(304, 1): [0, -0x1200, 0xF000], Vector2i(305, 1): [0, -0x1200, 0xEE00], Vector2i(317, 1): [0, -0x1200, 0xEE00],
	Vector2i(359, 1): [0, -0x1A00, 0xEE00], Vector2i(373, 0): [-0x400, -0xA00, 0xF000], Vector2i(376, 1): [-0x800, -0x1400, 0x100], Vector2i(388, 1): [0, -0x1600, 0xEE00],
	Vector2i(388, 0): [-0x400, -0x900, 0xF400], Vector2i(389, 1): [0, -0x1600, 0xEE00], Vector2i(389, 0): [-0x400, -0x900, 0xF400], Vector2i(392, 1): [-0x800, -0x1400, 0x100],
	Vector2i(450, 1): [], Vector2i(450, 0): [], Vector2i(466, 1): [-0x400, -0xC00, 0x100], Vector2i(467, 1): [-0x400, -0xC00, 0x100], Vector2i(483, 1): [-0x400, -0x1000, 0xFC00],
	Vector2i(485, 1): [0, -0x2000, 0xF800], Vector2i(485, 0): [-0x400, -0x900, 0xF400], Vector2i(503, 1): [-0x400, -0x1000, 0xFA00], Vector2i(503, 0): [-0x400, -0x900, 0xF400],
	Vector2i(510, 1): [-0x400, -0x1000, 0xF800], Vector2i(521, 1): [-0x400, -0xC00, 0x100], Vector2i(571, 1): [-0x800, -0x1400, 0x100], Vector2i(596, 1): [-0x400, -0x1000, 0xFC00],
	Vector2i(612, 1): [-0x400, -0x1C00, 0xF800], Vector2i(619, 1): [0, -0x1200, 0xEE00], Vector2i(626, 1): [-0x400, -0x1600, 0xFA00], Vector2i(643, 1): [-0x400, -0xC00, 0x100],
	Vector2i(643, 0): [-0x400, -0xA00, 0xF600], Vector2i(644, 1): [-0x400, -0xC00, 0x100],
}
const LIGHT_WAY := Vector3(-1, -1, -1) * (4095.0 / 4096.0)
const FROM_ABOVE := Vector3(0, -1, 0)

var style: int
var camera := Gen5ArenaCamera.new()
var fighters: Array[Gen5Fighter] = [] ## By position, null where nobody stands.
var fades: Array[Gen5Fade] = [] ## Of the grounds and of the scenery.
var turning: int = 0 ## Sixtieths left of a rotation, and which ground turns:
var _turning_side: int = 0
var _turning_way: int = 0
var _files: Gen4Files
var _sequel: bool
var _atlas := NdsModelAtlas.new()
var _scenery: Gen4ModelBody
var _grounds: Array[Gen4ModelBody] = []
var _parts: int = 0
var _shades: PackedByteArray


## [param place]: `background` and `terrain` as the field gives them, `season`, `light`, a colour of five bits a part where the place's own light shows, `film` and `final`.
func _init(data: GameData, battle_style: int, place: Dictionary) -> void:
	style = battle_style
	_files = data.gen4_files()
	_sequel = Gen5Layout.family(data.id) == Gen5Layout.SECOND
	fighters.resize(FIGHTERS)
	_shades = Nds2d.palette(_files.unpacked(ARCHIVE, member(_sequel, SHADOW_COLOURS)))
	add_child(camera)
	var row: Dictionary = place_row(_files, _sequel, int(place.get("background", 0)), int(place.get("terrain", 0)))
	var season: int = int(place.get("season", 0)) if row["seasonal"] else 0
	var scenery := Vector2i(int(row["field"]), season)
	if place.has("film"):
		var film: Dictionary = place["film"]
		var chosen: int = Gen5Shoot.new(_files, film["film"], film["audience"]).field() if film.get("shown", false) else SET.x
		scenery = _look(chosen if chosen != 0 else FILMED)
		row["stage"] = SET.y
	elif place.get("final", false) and scenery.x == STADIUM.x:
		scenery = STADIUM
	_light(place.get("light", Gen4TitleView.WHITE), place.has("light") and bool(row["lit"]))
	_scenery = _stand_up(_field_files(scenery.x, scenery.y))
	for side: int in 2:
		var body: Gen4ModelBody = _stand_up(_ground_files(int(row["stage"]), season, side))
		body.place.position = Vector3(0, 0, TURNING_AT[side] if style == Style.ROTATION else GROUND_AT[side] / float(NdsFixed.ONE))
		body.place.scale = Vector3.ONE * GROUND_SIZE[style]
		_grounds.append(body)
	fades = [Gen5Fade.new(_tint.bind(_grounds)), Gen5Fade.new(_tint_scenery)]


func change_scenery(number: int) -> void: ## `BattleViewField_Reload`
	var scenery: Vector2i = _look(number)
	_scenery.place.queue_free()
	_scenery = _stand_up(_field_files(scenery.x, scenery.y))


static func _look(number: int) -> Vector2i: ## A film's place has which of its looks in its second byte.
	return Vector2i(number & 0xFF, LOOKS[number >> 8])


static func member(sequel: bool, number: int) -> int: ## Of the battle's graphics, named as in the sequels.
	if not sequel:
		for run: Array in RUNS:
			if number >= int(run[0]):
				return number - int(run[1])
	return number


func _shape() -> Dictionary[StringName, int]:
	return SECOND if _sequel else FIRST


static func place_row(files: Gen4Files, sequel: bool, background: int, terrain: int) -> Dictionary: ## What `battle_bg_data` says of a place.
	var terrains: int = (SECOND if sequel else FIRST)[&"terrains"]
	var size: int = 2 + terrains * 2 + (SECOND if sequel else FIRST)[&"padding"]
	var table: PackedByteArray = files.member(TABLES, 0)
	var at: int = mini(background, table.size() / size - 1) * size
	terrain = clampi(terrain, 0, terrains - 1)
	var field: int = table[at + 2 + terrain]
	return {"lit": table[at] != 0, "seasonal": table[at + 1] != 0, "field": table[at + 2] if field == NOWHERE else field, "stage": table[at + 2 + terrains + terrain]}


func _numbers(table: int, row: int, start: int, stride: int, column: int, per_row: int) -> PackedInt32Array: ## A model's and its animations'.
	var bytes: PackedByteArray = _files.member(TABLES, table)
	var width: int = _shape()[&"width"]
	var out := PackedInt32Array()
	for file: int in FILES:
		var at: int = row * stride + start + (file * per_row + column) * width
		var number: int = -1 if at + width > bytes.size() else (bytes.decode_u16(at) if width == 2 else bytes.decode_s32(at))
		out.append(-1 if number == 0xFFFF else number)
	return out


func _field_files(number: int, variant: int) -> PackedInt32Array:
	var per_row: int = _shape()[&"variants"]
	var stride: int = FILES * per_row * _shape()[&"width"]
	var out: PackedInt32Array = _numbers(1, number, 0, stride, variant, per_row)
	return out if out[0] >= 0 else _numbers(1, number, 0, stride, 0, per_row)


func _ground_files(number: int, season: int, side: int) -> PackedInt32Array:
	if style == Style.ROTATION:
		return [member(_sequel, TURNING[0]), member(_sequel, TURNING[1])]
	var shape: Dictionary[StringName, int] = _shape()
	var per_row: int = 4 * shape[&"sides"]
	var stride: int = shape[&"edge"] + FILES * per_row * shape[&"width"]
	side = mini(side, shape[&"sides"] - 1)
	var out: PackedInt32Array = _numbers(2, number, shape[&"edge"], stride, season * shape[&"sides"] + side, per_row)
	return out if out[0] >= 0 else _numbers(2, number, shape[&"edge"], stride, side, per_row)


func _stand_up(numbers: PackedInt32Array) -> Gen4ModelBody:
	var file: PackedByteArray = _files.unpacked(ARCHIVE, numbers[0])
	var movements: Array[PackedByteArray] = []
	for index: int in range(1, numbers.size()):
		if numbers[index] >= 0:
			movements.append(_files.unpacked(ARCHIVE, numbers[index]))
	var out := Gen4ModelBody.new(_atlas, NdsModel.parse(file), _atlas.add_set(NdsTexture.open(file)), movements, StringName("arena %d" % _parts), false, _parts)
	_parts += out.parts.size()
	out.frame = 0
	add_child(out.place)
	return out


func _light(colour: Vector3, from_above: bool) -> void:
	var way: Vector3 = Gen4TitleView.ten_bits(LIGHT_WAY)
	var first: Vector3 = Gen4TitleView.ten_bits(FROM_ABOVE) if from_above else way
	_atlas.set_parameter(&"light_ways", PackedVector3Array([first, way, way, way]))
	_atlas.set_parameter(&"light_colours", PackedVector3Array([colour, Gen4TitleView.WHITE, Gen4TitleView.WHITE, Gen4TitleView.WHITE]))
	_atlas.set_parameter(&"stretch", camera.stretch)


# --- Those who stand there ----------------------------------------------------------------------------------------

func table_of(position_in_battle: int, by: int = -1) -> Vector2i: ## Which row of [constant HOMES] and of [constant SIZES], and where in it, in another style of battle too.
	if position_in_battle >= TRAINERS:
		return Vector2i(4, position_in_battle - TRAINERS)
	return Vector2i(0, position_in_battle) if position_in_battle < 2 else Vector2i(style if by < 0 else by, position_in_battle - 2)


func home_of(position_in_battle: int, by: int = -1) -> Vector3i:
	var spot: Vector2i = table_of(position_in_battle, by)
	return HOMES[spot.x][mini(spot.y, HOMES[spot.x].size() - 1)]


func size_of(position_in_battle: int, flat: bool) -> int:
	var spot: Vector2i = table_of(position_in_battle)
	return FLAT_SIZES[0 if position_in_battle & 1 == 0 and position_in_battle < TRAINERS else 1] if flat else int(SIZES[spot.x][mini(spot.y, SIZES[spot.x].size() - 1)])


func put(position_in_battle: int, rig: Gen5Rig, species: int = 0) -> Gen5Fighter: ## Takes the place of whoever stood there.
	remove(position_in_battle)
	var out := Gen5Fighter.new(position_in_battle, rig)
	out.shade_with(_shades)
	_set_shadow(out, species)
	out.settle(home_of(position_in_battle), size_of(position_in_battle, true), size_of(position_in_battle, false))
	fighters[position_in_battle] = out
	add_child(out)
	return out


func _set_shadow(fighter: Gen5Fighter, species: int) -> void:
	var known: Array = SHADOWS.get(Vector2i(species, fighter.stand & 1), [-0x400, -0x600, 0xF800])
	fighter.casts = not known.is_empty() and fighter.stand < TRAINERS
	if fighter.casts:
		fighter.shadow_at = Vector3i(known[0], 0, known[1])
		fighter.shadow_turn = known[2]


func remove(position_in_battle: int) -> void:
	if fighters[position_in_battle] != null:
		fighters[position_in_battle].queue_free()
		fighters[position_in_battle] = null


func move(to: Dictionary[int, int]) -> void: ## Everyone at one of the keys goes to its value, as large as it is.
	var going: Array[Gen5Fighter] = []
	for from: int in to:
		going.append(fighters[from])
		fighters[from] = null
	for index: int in going.size():
		var there: int = to.values()[index]
		fighters[there] = going[index]
		if going[index] != null:
			going[index].stand = there
			going[index].home = home_of(there)
			going[index].at = going[index].home


func flatten(position_in_battle: int, on: bool) -> void:
	var fighter: Gen5Fighter = fighters[position_in_battle]
	if fighter != null:
		fighter.flat = on
		var wide: int = size_of(position_in_battle, on)
		fighter.size = Vector3i(wide, wide, NdsFixed.ONE)


# --- As time goes by ----------------------------------------------------------------------------------------------

func tick() -> void:
	for body: Gen4ModelBody in ([_scenery] if style == Style.ROTATION else [_scenery] + _grounds):
		_animate(body, 1)
	if turning > 0:
		turning -= 1
		_animate(_grounds[_turning_side], _turning_way)
	for fade: Gen5Fade in fades:
		fade.tick()
	camera.tick()


func _tint_scenery(fade: Gen5Fade) -> void:
	_tint(fade, [_scenery])


static func _tint(fade: Gen5Fade, bodies: Array[Gen4ModelBody]) -> void:
	for body: Gen4ModelBody in bodies:
		body.tint(Vector4(fade.towards.x, fade.towards.y, fade.towards.z, fade.level / float(Gen5Fade.WHOLE)))


static func _animate(body: Gen4ModelBody, by: int) -> void:
	if body.joints != null:
		body.frame = posmod(body.frame + by, body.joints.frames)
	body.player.step()


func turn_ground(side: int, way: int, ticks: int) -> void:
	_turning_side = side
	_turning_way = way
	turning = ticks


func hide_ground(side: int, on: bool) -> void:
	_grounds[side].place.visible = not on


func hide_scenery(on: bool) -> void:
	_scenery.place.visible = not on


func flush() -> void: ## Once all that has been ticked is to be seen.
	for body: Gen4ModelBody in [_scenery] + _grounds:
		body.pose(camera.basis)
	_atlas.commit()
	var sight: Projection = camera.sight()
	var view: Transform3D = camera.transform.affine_inverse()
	for fighter: Gen5Fighter in fighters:
		if fighter != null:
			fighter.draw(sight, view)
