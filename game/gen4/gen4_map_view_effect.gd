class_name Gen4MapViewEffect
extends RefCounted

## One of the field's effects: a card with pictures or a little model of `fldeff`, and how long it lives (`ov5_021F1CC8.c` to `ov5_021F600C.c`;
## HeartGold's overlay 1 from `ov01_021FD41C` on). Its [Gen4ObjectSprite] wears [method look] of its kind as if it were a graphics id.

enum Kind {
	GRASS, TALL_GRASS, MUD_GRASS, SPLASH, DUST, SMOKE, EMOTE, EMOTE_AGAIN, SPARKLE, PATCH_SHAKES, PATCH_SHIVERS, PATCH_SHINES, RIPPLE, MUD_RIPPLE,
	SNOWBALL, EXIT, SURF, CLIMB, COVER_SNOW, COVER_SAND, COVER_ROCK, COVER_GRASS, SOIL_VERY_DRY, SOIL_DRY, SOIL_MOIST,
	BALL, BURST, SAND_TRACKS, SNOW_TRACKS = SAND_TRACKS + 10, FEELING = SNOW_TRACKS + 10,
}
## Until its pictures are over; until the square is left; a while and then fading; while its owner stands in shallow water; an emote's leap and rest.
enum Life { ONCE, RUSTLE, FADE, CLING, SPRING }

const TRACKS: int = 10 ## Four of feet, then six of wheels.
## The model, the NSBTX and the frame sequence in Platinum's `fldeff`, the same in HeartGold's, and the last frame.
const CARDS: Dictionary[int, Array] = {
	Kind.GRASS: [83, 0, 170, 126, 25, 140, 12], Kind.TALL_GRASS: [89, 8, 176, 122, 21, 146, 12], Kind.MUD_GRASS: [90, 9, 177, 123, 22, 147, 2],
	Kind.SPLASH: [86, 5, 174, 119, 18, 144, 12], Kind.DUST: [88, 7, 175, 121, 20, 145, 9], Kind.SMOKE: [107, 12, 180, 124, 23, 148, 7],
	Kind.EMOTE: [85, 4, 170, 118, 17, 140, 0], Kind.EMOTE_AGAIN: [108, 13, 170, 125, 24, 140, 0], Kind.SPARKLE: [109, 14, 181, 128, 26, 149, 9],
	Kind.PATCH_SHAKES: [84, 1, 171, 127, 16, 141, 40], Kind.PATCH_SHIVERS: [84, 2, 172, 127, 0, 142, 24], Kind.PATCH_SHINES: [84, 3, 173, 127, 1, 143, 40],
}
## The model and its animation in Platinum's `fldeff`, and the same in HeartGold's; -1 for none.
const MODELS: Dictionary[int, Array] = {
	Kind.RIPPLE: [15, 160, 29, 134], Kind.MUD_RIPPLE: [16, 161, 30, 135], Kind.SNOWBALL: [78, 165, 133, 139], Kind.EXIT: [80, -1, 85, -1],
	Kind.SURF: [81, -1, 86, -1], Kind.CLIMB: [82, -1, 87, -1], Kind.COVER_SNOW: [103, -1, 100, -1], Kind.COVER_SAND: [104, -1, 101, -1],
	Kind.COVER_ROCK: [105, -1, 102, -1], Kind.COVER_GRASS: [106, -1, 103, -1], Kind.SOIL_VERY_DRY: [77, -1, -1, -1], Kind.SOIL_DRY: [76, -1, -1, -1],
	Kind.SOIL_MOIST: [75, -1, -1, -1], Kind.BALL: [-1, -1, 129, -1], Kind.BURST: [-1, -1, 104, 164], Kind.SAND_TRACKS: [59, -1, 74, -1], Kind.SNOW_TRACKS: [93, -1, 90, -1],
}
const DIAMOND_SEQUENCES: int = -53 ## Its `fldeff` ends sooner: where the sequences are, and the animations.
const DIAMOND_ANIMATIONS: int = -49
const LIVES: Dictionary[int, Life] = {
	Kind.GRASS: Life.RUSTLE, Kind.TALL_GRASS: Life.RUSTLE, Kind.MUD_GRASS: Life.RUSTLE, Kind.SPLASH: Life.CLING, Kind.EMOTE: Life.SPRING,
	Kind.EMOTE_AGAIN: Life.SPRING,
}
const TRACKS_LAST: int = 16
const FULL: int = 31
const SPARKLES: Array[float] = [1.0, 1.0, 2.0, 2.0, 1.0] ## A berry patch's five flashes, and how fast each goes.
const EMOTE_AT := Vector3(0.0, 32.0, 1.0)
const EMOTE_LEAP: float = 6.0
const EMOTE_REST: int = 30
const FELT: Array[int] = [4, 12, 26] ## `ov01_02203DF8`: until when a feeling's second, third and last pictures show, once it has landed.
const FEELINGS_FROM: Array[int] = [130, 2, 150] ## The card, the first NSBTX and the first sequence, in HeartGold alone.
const SPLASH_AT := Vector3(0.0, 0.0, 8.0)

var kind: Kind
var life: Life
var who: Gen4Object
var sprite: Gen4ObjectSprite
var row: Dictionary = {} ## What asked for it.
var _tile: Vector3i
var _person: Gen4MapViewPerson
var _gfx: int = -1
var _step: int = 0
var _speed: float = EMOTE_LEAP
var _height: float = 0.0
var _shy: bool = false ## Unseen while its owner is, in HeartGold.


static func card(of: int) -> Array: ## As in [constant CARDS]; empty for a model.
	if of < Kind.FEELING:
		return CARDS.get(of, [])
	return [-1, -1, -1, FEELINGS_FROM[0], FEELINGS_FROM[1] + of - Kind.FEELING, FEELINGS_FROM[2] + of - Kind.FEELING, 0]


static func look(of: int) -> int: ## As a graphics id for [method Gen4MapView.sheet].
	return -2 - of


func _init(view: Gen4MapView, which: Kind, at: Vector3, owner: Gen4MapViewPerson = null) -> void: ## [param at] in DS units.
	kind = which
	life = _life_of(which)
	_person = owner
	if owner != null:
		who = owner.who
		_tile = who.tile
		_gfx = who.gfx
		_shy = view.family == &"heartgold" and (life in [Life.RUSTLE, Life.CLING] or which == Kind.RIPPLE)
	sprite = _make_sprite(view, which)
	sprite.position = at
	view.add_child(sprite)


func _life_of(which: int) -> Life:
	if which >= Kind.SAND_TRACKS:
		return Life.FADE if which < Kind.FEELING else Life.SPRING
	return LIVES.get(which, Life.ONCE)


func _make_sprite(view: Gen4MapView, which: int) -> Gen4ObjectSprite:
	return Gen4ObjectSprite.new(view, look(which))


func settle() -> void: ## Grass somebody already stands in.
	sprite.seek(CARDS[kind][6])


func drop() -> void:
	sprite.queue_free()


func step() -> bool: ## False once it is over.
	if life in [Life.RUSTLE, Life.CLING] and (who.gfx != _gfx or _person.gone):
		return false
	if _shy:
		sprite.visible = not who.hidden
	match life:
		Life.RUSTLE:
			return _rustle()
		Life.FADE:
			_step += 1
			if _step > TRACKS_LAST:
				sprite.set_alpha(maxi(FULL - (_step - TRACKS_LAST) * 2, 0))
			return FULL - (_step - TRACKS_LAST) * 2 >= 0
		Life.CLING:
			sprite.position = _person.stand() + SPLASH_AT
			if sprite.advance(1.0):
				sprite.seek(0.0)
			return _is_wet()
		Life.SPRING:
			return _spring()
	return _play()


func _play() -> bool:
	return _sparkle() if kind == Kind.SPARKLE else not sprite.advance(1.0)


func _is_wet() -> bool:
	return who.under == Gen4FieldTiles.SHALLOW_WATER


func _rustle() -> bool:
	if sprite.progress() < CARDS[kind][6]:
		sprite.advance(1.0)
		return true
	return who.tile.x == _tile.x and who.tile.z == _tile.z


func _spring() -> bool: ## `ov5_021F5E58`: it leaps over the head, then waits a second.
	if _step == 0:
		_height += _speed
		_speed -= 2.0
		_step = 1 if _height <= 0.0 else 0
	else:
		if kind >= Kind.FEELING:
			sprite.seek((FELT.bsearch(_step) + 1) * 4.0)
		_step += 1
	sprite.position = _above(_height)
	return _step <= (EMOTE_REST if kind < Kind.FEELING else FELT[-1]) and not _person.gone


func _above(height: float) -> Vector3:
	return _person.head() + EMOTE_AT + Vector3(0.0, height, 0.0)


func _sparkle() -> bool:
	if sprite.advance(SPARKLES[_step]):
		_step += 1
		sprite.seek(0.0)
	return _step < SPARKLES.size()
