class_name Gen3DiplomaScreen
extends Gen3MenuScreen # diploma.c: the paper for a full Pokédex, regional or National.

const SCREEN_BLOCK: int = 0x800
const TEXT: Dictionary = {&"ruby": Rect2i(48, 16, 192, 144), &"emerald": Rect2i(40, 17, 160, 127)}
const PLAYER_Y: int = 20 # FireRed's three texts, the first two centred.
const DOCUMENT_Y: int = 46
const AUTHOR := Vector2i(120, 121)
const MIDDLE: int = 120
const FANFARE: int = 0x104 # `MUS_OBTAIN_BADGE`, which FireRed waits out.
const FANFARE_FRAMES: int = 340

var national: bool
var _paper: Image
var _wait: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	national = Gen3Dex.completed_national(events)
	_paper = _painted()
	fade_in(_praise if engine == &"firered" else _read)


func _praise() -> void:
	if _wait == 0:
		sounds.append({"kind": "fanfare", "id": FANFARE})
	_wait += 1
	if _wait > FANFARE_FRAMES:
		task(_read)


func _read() -> void:
	if PokeButton.A in pressed or (PokeButton.B in pressed and engine != &"firered"):
		leave({"action": "close"})


func _painted() -> Image:
	var assets: Gen3Assets = data.gen3_assets(&"diploma")
	var canvas := Gen3Canvas.new(Gen3Canvas.colors(assets.bytes("palette"), true)[0])
	var map: PackedByteArray = assets.bytes("map").slice(SCREEN_BLOCK if national else 0)
	canvas.draw(Gen3Canvas.tilemap(assets.bytes("tiles"), map, Gen3Canvas.colors(assets.bytes("palette")), Gen3Canvas.SIZE / 8, {"stride": 32}), Vector2i.ZERO)
	var region: String = words("diploma_national" if national else "diploma_regional")
	if engine == &"firered":
		var ink: PackedInt32Array = pair(colors(&"text"), metrics["ink"])
		var values: Dictionary = {"DYNAMIC 0": events.player_name, "DYNAMIC 1": region}
		for row: Array in [["diploma_player", PLAYER_Y], ["diploma_document", DOCUMENT_Y]]:
			var said: String = words(row[0], values)
			font.draw(canvas.image, Vector2i(MIDDLE - font.width(said) / 2, row[1]), said, ink)
		font.draw(canvas.image, AUTHOR, words("diploma_author"), ink)
		return canvas.image
	var area: Rect2i = TEXT[engine]
	var palette: PackedInt32Array = colors(&"text").duplicate()
	palette[0] = Gen3Canvas.CLEAR
	var printer := Gen3Printer.new(font, area.size, palette, metrics["ink"] + [0])
	printer.start(words("diploma", {1: region}))
	canvas.draw(printer.image, area.position)
	return canvas.image


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_paper, Vector2i.ZERO)
