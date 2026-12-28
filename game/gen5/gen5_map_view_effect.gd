class_name Gen5MapViewEffect
extends Gen4MapViewEffect
## One of the field's effects (`effect_*.c`), a card or a little model; the numbers are those of the sequels' archive.

enum Sort {
	BUBBLE, RIPPLE = 4, DUST, SPLASH, LEAVES, SPARKS, LINE, TRACKS, GRASS = TRACKS + 26, MOUNT = GRASS + 32, WAKE, BREATH, LANDS, FOOT, FALL, FOOT_ACROSS,
	TREE, EARTH, SPARKLE, COVER, SPOT = COVER + 3,
}

const SEASONS: int = 4
const LONG: Array[int] = [2, 3] ## The kinds of grass that shake longer, and end as soon as they are left.
const GRASS_CARDS: Array[Array] = [
	[1, 2, 3, 4], [6, 7, 8, 9], [11, 12, 13, 14], [15, 16, 17, 18], [5, 5, 5, 5], [10, 10, 10, 10], [1, 1, 1, 1], [6, 6, 6, 6],
]
const TRACK_CARDS: Array[int] = [19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 39, 40, 41, 42, 43, 44, 33, 34, 35, 36, 37, 38]
const TRACKS_LOOK: int = 0x3F1E8001 ## A shade less than solid: no line is drawn around them.
const RIPPLE_CARD: int = 46
const RIPPLE_SCRIPT: Array[int] = [0x30000, 0x30001, 0x30002, 0x30003] ## A picture, and for how many steps.
const SHAKES: Array[int] = [0x30000, 0x30001, 0x30002, 0x40003]
const SHAKES_LONG: Array[int] = [0x20000, 0x20001, 0x20000, 0x20001, 0x20000, 0x20001]
const BUBBLE_MODELS: int = 50
const MODELS_OF: Dictionary[int, Dictionary] = {
	Sort.DUST: {"model": 48, "clips": [100]}, Sort.SPLASH: {"model": 95, "clips": [110], "loops": NdsModelPlayer.FOREVER},
	Sort.LEAVES: {"model": 96, "clips": [132]}, Sort.SPARKS: {"model": 80, "clips": [106]},
	Sort.LINE: {"model": 84, "clips": [107], "loops": NdsModelPlayer.FOREVER},
	Sort.MOUNT: {"model": 49, "clips": []}, Sort.WAKE: {"model": 54, "clips": [111, 140], "loops": NdsModelPlayer.FOREVER},
	Sort.BREATH: {"model": 83, "clips": [157, 138]},
	Sort.LANDS: {"model": 55, "clips": [135, 112]}, Sort.FOOT: {"model": 58, "clips": [115, 103], "loops": NdsModelPlayer.FOREVER},
	Sort.FALL: {"model": 57, "clips": [114, 102], "loops": NdsModelPlayer.FOREVER},
	Sort.FOOT_ACROSS: {"model": 59, "clips": [116, 104], "loops": NdsModelPlayer.FOREVER},
	Sort.TREE: {"model": 82, "clips": [118, 137, 156]}, Sort.EARTH: {"model": 77, "clips": [117, 105, 155, 136]},
	Sort.SPARKLE: {"model": 99, "clips": [158], "loops": NdsModelPlayer.FOREVER},
	Sort.COVER: {"model": 94, "clips": [109]}, Sort.COVER + 1: {"model": 93, "clips": [108]}, Sort.COVER + 2: {"model": 98, "clips": [134]},
}
## By [enum Gen5Phenomenon.Kind]: the model, how many it has by season or inside and outside, and its animations (`ENCOUNTER_EFFECT_SPECS`).
const SPOTS: Array[Array] = [
	[60, 4, 141], [64, 4, 145], [60, 1, 141], [68, 4, 149], [76, 1, 154, 123], [72, 2, 119], [74, 1, 121], [75, 1, 153, 139, 122],
]
const NEW_MODELS := Vector2i(96, 100) ## The first pair has not these, nor the three animations before the later ones.
const LATER_CLIP: int = 135
const RISE: float = 22.0
const BUBBLE_LEAD: float = 4.0

var _view: Gen4MapView
var _grass: int = -1


static func look_of(sort: int) -> Dictionary:
	if MODELS_OF.has(sort):
		return MODELS_OF[sort]
	if sort >= Sort.SPOT:
		var spot: Array = SPOTS[(sort - Sort.SPOT) / SEASONS]
		var face: int = (sort - Sort.SPOT) % SEASONS % int(spot[1])
		return {"model": spot[0] + face, "clips": spot.slice(2).map(func(clip: int) -> int: return clip + face), "loops": NdsModelPlayer.FOREVER}
	if sort >= Sort.GRASS:
		var grass: int = (sort - Sort.GRASS) / SEASONS
		var card_of: int = GRASS_CARDS[grass][(sort - Sort.GRASS) % SEASONS]
		return {"card": card_of, "side": 28.0, "lies": false, "script": PackedInt32Array(SHAKES_LONG if grass in LONG else SHAKES)}
	if sort >= Sort.TRACKS:
		return {"card": TRACK_CARDS[sort - Sort.TRACKS], "side": 16.0, "lies": true, "look": TRACKS_LOOK, "lead": Vector2.RIGHT / 2.0, "script": PackedInt32Array([0x10000])}
	if sort == Sort.RIPPLE:
		return {"card": RIPPLE_CARD, "side": 14.0, "lies": true, "script": PackedInt32Array(RIPPLE_SCRIPT)}
	return {"model": BUBBLE_MODELS + sort, "bright": true, "lead": Vector2(1.0, BUBBLE_LEAD)}


static func member(number: int, first: bool) -> int:
	if not first or number < NEW_MODELS.x:
		return number
	return -1 if number < NEW_MODELS.y else number - (4 if number < LATER_CLIP else 7)


func _init(view: Gen4MapView, which: int, at: Vector3, owner: Gen4MapViewPerson = null) -> void:
	_view = view
	_grass = (which - Sort.GRASS) / SEASONS if which >= Sort.GRASS else -1
	super(view, which as Gen4MapViewEffect.Kind, at, owner)


func _life_of(which: int) -> Life:
	if which < Sort.RIPPLE:
		return Life.SPRING
	if which == Sort.SPLASH:
		return Life.CLING
	if MODELS_OF.has(which) or which >= Sort.SPOT:
		return Life.ONCE
	return Life.RUSTLE if which >= Sort.GRASS else Life.FADE if which >= Sort.TRACKS else Life.ONCE


func _make_sprite(view: Gen4MapView, which: int) -> Gen4ObjectSprite:
	return Gen5ActorSprite.new(view, look(which))


func _play() -> bool:
	return not sprite.advance(1.0)


func _is_wet() -> bool:
	return Gen5FieldTiles.kind(who.under) == Gen5FieldTiles.SPLASHES


func _above(height: float) -> Vector3:
	return _person.stand() + _view.camera.global_basis.y * (height + RISE)


func settle() -> void:
	sprite.seek(look_of(kind).script.size() - 1)
	sprite.advance(1.0)


func _rustle() -> bool: ## `GrassTask_Update`
	var left: bool = who.tile.x != _tile.x or who.tile.z != _tile.z
	if not (sprite as Gen5ActorSprite).ended:
		sprite.advance(1.0)
		return not (_grass in LONG and left and who.moving == Gen4Object.Way.SOUTH)
	if left and not _grass in LONG and who.moving == Gen4Object.Way.NORTH:
		return who.before.x == _tile.x and who.before.z == _tile.z
	return not left
