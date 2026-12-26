class_name Gen4FieldPuzzleDistortionSky
extends RefCounted
## What the Distortion World says of its sky: how dark it is, how its clouds turn, and the fog over what lies deep
## (`RecalculateSkyBackgroundDarkness`, `InitSkyCloudAnimators`, `InitFog`). [Gen4MapViewAbyss] shows it.

enum Turning { NORMAL, ROOM, STORM } ## `SKY_GIRATINA_ROOM`, `SKY_GIRATINA_ROOM_DARK`

const LOWEST: int = 65 ## Tiles.
const HIGHEST: int = 289
const DARKEST: int = 12
const GROWS: int = NdsFixed.ONE * 8 / 90 ## In a frame, as Giratina comes.
const WON_AGAINST_CYRUS: int = 10 ## The progress.
const ARRIVED: int = 13 ## Giratina.
const FOG_SLOPE: int = 6
const FOG_OFFSET: int = 0x7600
const FOG_DENSITY: int = 88 / 32
const FOG_CLEAR: float = 15 / 31.0 ## The part of it that lets the sky through.

var turning: Turning = Turning.NORMAL
var _field: Gen4Field
var _own: int = -1 ## In 4096ths, once it no longer follows the height.
var _shown := Vector2i(-1, -1)


func _init(field: Gen4Field, room: bool, progress: int) -> void:
	_field = field
	if room and progress >= WON_AGAINST_CYRUS and progress < ARRIVED:
		turning = Turning.ROOM
	elif room and progress == ARRIVED:
		turning = Turning.STORM
		_own = DARKEST * NdsFixed.ONE
	_put_fog()


func _put_fog() -> void: ## The cartridge's is half clear, and the sky is seen through it. Here it hides as much, in black.
	var table := PackedByteArray()
	for index: int in 32:
		var dense: float = index * FOG_DENSITY / 128.0
		table.append(roundi((1.0 - (1.0 - dense) * (1.0 - dense * FOG_CLEAR)) * 127.0))
	_field.put({"kind": "fog", "colour": Color.BLACK, "slope": FOG_SLOPE, "offset": FOG_OFFSET, "table": table, "people": true})


func storm() -> void: ## `EventCmdPlayGiratinaArrival_InitSpriteAndSky`
	turning = Turning.STORM
	_own = 0


func darken() -> bool: ## One frame of it; whether it is as dark as it gets.
	_own = mini(_own + GROWS, DARKEST * NdsFixed.ONE)
	return _own == DARKEST * NdsFixed.ONE


func step() -> void:
	var height: int = _field.player.body.position.y - LOWEST * Gen4FieldGround.TILE
	var dark: int = clampi(height / ((HIGHEST - LOWEST) * Gen4FieldGround.TILE / DARKEST), 0, DARKEST) if _own < 0 else _own / NdsFixed.ONE
	if Vector2i(dark, turning) != _shown:
		_shown = Vector2i(dark, turning)
		_field.put({"kind": "abyss", "dark": dark, "turning": turning})


func leave() -> void:
	_field.put({"kind": "abyss"})
