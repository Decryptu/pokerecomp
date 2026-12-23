class_name Gen3CornerGame
extends Gen3Scene # What the Game Corners' machines share: their sounds, and how long a jingle holds them.

const JINGLES: Dictionary = {"jackpot": 250, "win": 150, "too_bad": 160} # `sFanfares`' frames.
const HOENN: Dictionary = {"bet": 95, "stop": 24, "coin": 21, "explosion": 178, "jackpot": 389, "win": 390, "too_bad": 391, "roulette": 392}
const SONGS: Dictionary = {
	&"ruby": HOENN, &"emerald": HOENN,
	&"firered": {"bet": 88, "stop": 24, "coin": 21, "jackpot": 268, "win": 269},
}
const STAT_SLOT_JACKPOTS: int = 28

var events: Gen3EventData
var _frame_index: int
var _step_now: StringName
var _wait: int = 0
var _ringing: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, options: Dictionary = {}) -> void: # Option: `frame`, the OPTION screen's window.
	super(game_data)
	events = event_data
	_frame_index = int(options.get("frame", 0))


func frame(held_buttons: Array[int], pressed_buttons: Array[int]) -> void:
	_ringing = maxi(_ringing - 1, 0)
	super(held_buttons, pressed_buttons)


func effect(name: String) -> void:
	play(int(SONGS[engine][name]))


func jingle(name: String) -> void: # `PlayFanfare`.
	fanfare(int(SONGS[engine][name]))
	_ringing = int(JINGLES[name]) + 1


func stop_music() -> void:
	sounds.append({"kind": "stop_music"})


func map_music() -> void:
	sounds.append({"kind": "field_music"})


func stamped(key: Variant, sheet: PackedByteArray, cells: Array, words: Array, colors: PackedInt32Array) -> Image: # A screen of [param sheet]'s tiles, only at [param cells] of a map 32 wide, all in the sixteen [param colors].
	return cached(key, func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		for index: int in cells.size():
			var word: int = int(words[index])
			var tile: Image = Gen3Canvas.tilemap(sheet, PackedByteArray([word & 255, (word >> 8) & 15]), colors, Vector2i.ONE)
			canvas.draw(tile, Vector2i(int(cells[index]) & 31, int(cells[index]) >> 5) * 8)
		return canvas.image)


static func words_at(map: PackedByteArray, cells: Array) -> Array:
	return cells.map(func(cell: int) -> int: return map.decode_u16(cell * 2))


static func cells_in_bank(map: PackedByteArray, bank: int) -> Array: # The cells of [param map] that palette colours.
	return range(map.size() >> 1).filter(func(cell: int) -> bool: return map.decode_u16(cell * 2) >> 12 == bank)


func ringing() -> bool: # Not `IsFanfareTaskInactive`.
	return _ringing > 0


func _to(step: StringName) -> void:
	_step_now = step
	_wait = 0
