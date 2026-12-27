class_name Gen5PokedexCover
extends Gen4SequencePage

## The Pokédex's cover (`pokedex_open.c`): it slides open when it is touched, or by itself after a while.
## It answers `{"to": &"open" | &"back" | &"closed"}`.

const ARCHIVE: StringName = Gen5PokedexScreen.ARCHIVE
const COLOURS: Array[int] = [104, 105] ## By who plays; the first pair has everything two members earlier.
const TILES: int = 107
enum { FRONT, BACK } ## Backgrounds: the cover, and the panel that comes near at the end.
const WAIT: int = 300 ## Vertical blanks.
const SLIDE: int = 26
const SLIDE_BY: int = 8
const REST: int = 32
const NEARER: float = 1.0 / 32.0
const ZOOM: int = 5
const DARKENING: int = 6
const CENTRES: Array[Vector2] = [Vector2(128, 96), Vector2(128, 120)] ## Of what comes near, above and below.
const FADE: int = 3

var _near: Array[Gen4Layer]


func _init(game_data: GameData, state: Gen4State) -> void:
	super(game_data)
	var under: int = 0 if Gen5Layout.family(data.id) == Gen5Layout.SECOND else -2
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.load(files, ARCHIVE, COLOURS[state.gender] + under)
	_put(top, FRONT, 111 + under, Vector2i(32, 64), 24)
	_put(bottom, FRONT, 112 + under, Vector2i(32, 64), 0)
	_near = [_put(top, BACK, 114 + under, Vector2i(32, 32), 0), _put(bottom, BACK, 110 + under, Vector2i(64, 64), 232)]
	fade(DARK, 0, FADE)


func _put(screen: Gen4Surface, number: int, map: int, size: Vector2i, down: int) -> Gen4Layer:
	var out: Gen4Layer = screen.layer(number)
	out.resize(size.x, size.y)
	out.load_tiles(files, ARCHIVE, TILES + (0 if Gen5Layout.family(data.id) == Gen5Layout.SECOND else -2))
	var source: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, map))
	out.copy_map(source["entries"], source["width"], Rect2i(0, 0, source["width"], source["height"]), Vector2i.ZERO)
	out.scroll.y = down
	return out


func _live() -> void:
	await clock.until(_still)
	clock.play(WAIT, func(_tick: int) -> void: pass)
	while clock.moving() and not (pad.touched or pad.hit(PokeButton.A)):
		if pad.hit(PokeButton.B) or pad.hit(PokeButton.X):
			leave({"to": &"back" if pad.hit(PokeButton.B) else &"closed"}, DARK, FADE)
			return
		await clock.steps(1)
	clock.stop()
	clock.play(SLIDE, func(_tick: int) -> void: _slide())
	await clock.settled()
	sound(&"SEQ_SE_SYS_76")
	await clock.steps(REST / 2)
	sound(&"SEQ_SE_SYS_77")
	clock.play(ZOOM, _come_near)
	await clock.settled()
	clock.play((DARKENING + 1) * 2, func(tick: int) -> void: _come_near(ZOOM + tick))
	leave({"to": &"open"}, DARK, DARKENING)


func _slide() -> void:
	for layer: Gen4Layer in [top.layer(FRONT), bottom.layer(FRONT), bottom.layer(BACK)]:
		layer.scroll.y -= SLIDE_BY


func _come_near(tick: int) -> void:
	for which: int in _near.size():
		_near[which].scale = Vector2.ONE * (1.0 + tick * NEARER)
		_near[which].position = -CENTRES[which] * tick * NEARER
