class_name Gen5EvolutionView
extends Gen5LightsView

## `evolution_view.c`, `evolution_effect.c`: both forms' sprites, the pieces between them and the light that hides the change.

signal came_apart ## The pieces are about to move,
signal came_together ## and are back.
signal darkens ## The light goes away again.

const ARCHIVE: StringName = &"evolution_demo"
const PIECES_EYE := Vector3(0.0, 0.5, 100.0) ## Which sees them half a unit lower.
const SPARKS_EYE: float = 13.0
const LEVEL: float = -18.0
const LEVELS: Dictionary[int, float] = {608: -27.0, 609: -39.0, 64: -17.9} ## Lampent, Chandelure and Kadabra.
const DOT: float = 0.33 ## Units.
const EVENTS: Dictionary[int, Array] = {0: [1, 0, 2, 3, 4], 500: [5, 6], 755: [7], 783: [8]} ## Emitters, by frame.
const STILL: int = 9
const HOME_FOR: int = 31
const STOPPED_FOR: int = 30 ## The particles go on.
const RUSH: int = 5
const BACK: int = 2
const HOLD: int = 2
const REST: int = 30 ## Before the new form cries.

var stopped: bool = false
var _mons: Array[Dictionary]
var _pieces := Gen5EvolutionPieces.new()
var _picture: Gen5EvolutionPicture
var _held: int = -1 ## Since when the glare is at its brightest.


func _init(page: Gen5StoryPage, mon: Dictionary, into: int) -> void:
	super(page, ARCHIVE, SPARKS_EYE, HALF_VIEW)
	_events = EVENTS
	_mons = [mon, mon.merged({"species": into}, true)]
	for number: int in 2:
		_add_sprite(_mons[number], Vector3(0.0, LEVELS.get(int(_mons[number]["species"]), LEVEL), 0.0), DOT)
	_sprites[1].visible = false
	_sprites[1].puppet.held = true
	_picture = Gen5EvolutionPicture.new(page.data, _mons[0], _mons[1])
	_picture.transform = Transform3D(Basis.IDENTITY, EYE).looking_at(Vector3.ZERO) * Transform3D(Basis.IDENTITY, PIECES_EYE).affine_inverse()
	_picture.visible = false
	_view.place(_picture)


func _pose() -> void:
	super()
	if _picture.visible:
		_picture.show_pieces(_pieces)


func _tick() -> void:
	if _picture.visible:
		_pieces.step(stopped)
	super()
	if _held >= 0:
		_held += 1
		_pace = -BACK if _held > HOLD + 1 else 0
	elif _pace > 0 and _at == _last():
		_held = 0
		_quiet_in = 0


func cry(which: int) -> void:
	await cry_of(_mons[which])


func evolve() -> void: ## Until the new form has cried, or the old one after [method stop].
	_spark_frame = 0
	_sprites[0].puppet.held = true
	_fade = Vector3i(0, WHITE, 0)
	await _faded()
	await wait(STILL)
	_sprites[0].visible = false
	_picture.visible = true
	_pieces.clear()
	while _pieces.look != Gen5EvolutionPieces.Look.IDLE:
		await ticked
	came_apart.emit()
	_pieces.moving = true
	while _pieces.look != Gen5EvolutionPieces.Look.RETURNED:
		await ticked
	if not stopped:
		await wait(HOME_FOR)
		_rush()
	came_together.emit()
	while _held < 0:
		await ticked
	await _reveal()
	await cry(_shown)


func _rush() -> void:
	if _held < 0:
		_pace = RUSH


func _reveal() -> void:
	_picture.visible = false
	_shown = int(not stopped)
	_sprites[_shown].visible = true
	_whiten(_shown, WHITE)
	while _held < HOLD:
		await ticked
	darkens.emit()
	_fade = Vector3i(WHITE, 0, 0)
	await _faded()
	_sprites[_shown].puppet.held = false
	await wait(0 if stopped else REST)


func stop() -> void:
	stopped = true
	_pieces.stop()
	_spark_frame = -1
	_quiet_in = STOPPED_FOR
	_rush()
