class_name Gen3WhiteOut
extends Gen3Screen # `CB2_WhiteOut`: the dark after a loss, then the last Pokémon Center, whose nurse or whose player's mother FireRed runs to.

const DARK_FRAMES: int = 120
const HOME: int = 1 # `HEAL_LOCATION_PALLET_TOWN`.
const LAST_TALKED: int = 0x800F
const RUSH_MAPS: Array = [[4, 0, 1], [5, 4, 1], [6, 5, 3], [7, 3, 1], [8, 0, 1], [9, 1, 1], [10, 12, 1], [11, 5, 1], [12, 5, 1], [13, 0, 2], [14, 6, 1],
	[16, 0, 1], [21, 0, 1], [32, 0, 1], [33, 2, 1], [34, 1, 1], [35, 1, 1], [36, 0, 1], [31, 3, 1], [37, 0, 1]] # `sWhiteoutRespawnHealCenterMapIdxs` and the healers, by heal location.
const RUSH_CELLS: Dictionary = {Vector2i(4, 0): Vector2i(8, 5), Vector2i(13, 0): Vector2i(13, 12), Vector2i(32, 0): Vector2i(5, 4), Vector2i(31, 3): Vector2i(4, 11)}
const RUSH_CELL := Vector2i(7, 4)
const MESSAGE := Rect2i(0, 40, 240, 88)
const INK: Array[int] = [0x7FFF, 0x318C] # White on dark grey.

var _game: Gen3Game
var _clock: int = 0
var _printer: Gen3Printer
var _home: bool = false


func _init(game: Gen3Game) -> void:
	_game = game


func frame(_held: Array[int], pressed: Array[int]) -> void:
	_clock += 1
	if _clock < DARK_FRAMES:
		return
	if _clock == DARK_FRAMES:
		_wake()
	elif _printer == null or _printer.done():
		_leave()
	else:
		_printer.frame(false, _printer.state != Gen3Printer.State.TEXT and (PokeButton.A in pressed or PokeButton.B in pressed))


func picture() -> Image:
	var out := Gen3Canvas.new()
	if _printer != null:
		out.draw(_printer.image, MESSAGE.position)
	return out.image


func _wake() -> void: # `DoWhiteOut`.
	var field: Gen3FieldScreen = _game.field
	var events: Gen3EventData = _game.events
	var frlg: bool = field.host.avatar.frlg
	sounds.append({"kind": "stop_music"})
	field.host.run_native("white_out")
	events.bag.money -= field.host.map_specials.white_out_loss()
	for mon: Dictionary in events.party:
		Gen3Mon.heal(_game.data, mon)
	field.host.reset_travel(true)
	field.host.input.exit_safari()
	if frlg:
		var heal: int = Gen3Warp.heal_id(events.game, events.last_heal_location)
		_home = heal == HOME
		var row: Array = RUSH_MAPS[clampi(heal, 1, RUSH_MAPS.size()) - 1]
		var cell: Vector2i = RUSH_CELLS.get(Vector2i(row[0], row[1]), RUSH_CELL)
		field.enter(Gen3Warp.record(row[0], row[1], -1, cell.x, cell.y))
		events.var_set(LAST_TALKED, row[2])
		field.host.avatar.object().facing = Gen3ObjectEvents.Direction.NORTH
		_print()
	else:
		field.enter(events.last_heal_location)


func _print() -> void: # `PrintWhiteOutRecoveryMessage`.
	var texts: Array[String] = Gen3FieldAssets.texts(_game.data, "white_out")
	var palette := PackedInt32Array([0, Gen3FieldVram.rgba(INK[0]), Gen3FieldVram.rgba(INK[1])])
	var engine: StringName = _game.field.host.input.engine
	_printer = Gen3Printer.new(Gen3Font.new(_game.data.gen3_assets(&"ui"), engine), MESSAGE.size, palette, [1, 2, 0], {"top": Vector2i(2, 8)})
	_printer.start(Gen3Text.expand_placeholders(texts[int(_home)], _game.field.host.services.placeholders()), 1)


func _leave() -> void:
	var field: Gen3FieldScreen = _game.field
	finish()
	if _printer == null:
		field.warp.arrive()
	else:
		field.come_back(func() -> void: field.host.use_script("white_out_mom" if _home else "white_out_heal", 0))
	_game.music.play_map()
	_game = null
