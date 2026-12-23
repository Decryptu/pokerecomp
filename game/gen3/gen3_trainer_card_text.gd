class_name Gen3TrainerCardText
extends RefCounted # What trainer_card.c prints on the card, in each engine's own places.

const FRONT: Dictionary = { # A label's left and a value's right edge; `name` and `id` are where those start, -1 centred.
	&"firered": {"name": Vector2i(20, 29), "id": Vector2i(142, 10), "label": 20, "value": 144, "money": 56},
	&"emerald": {"name": Vector2i(16, 33), "id": Vector2i(-1, 9), "label": 16, "value": 128, "money": 57},
}
const ID_AREA := Rect2i(120, 9, 96, 16)
const FIRERED_DIGIT: int = 6
const FIRERED_MONEY: int = 134 # FireRed counts letters back from here, not pixels.
const FIRERED_DEX: int = 136
const FIRERED_TIME := Vector3i(101, 119, 124)
const TIME_WIDTH: int = 30
const HOURS_WIDTH: int = 18
const RUBY_VALUE: int = 128
const LINE: int = 16
const DEBUT: Dictionary = {&"ruby": "FIRST HALL OF FAME", &"firered": "HALL OF FAME DEBUT", &"emerald": "HALL OF FAME DEBUT"}

var _canvas: Gen3Canvas
var _card: Gen3TrainerCard
var _font: Gen3Font
var _ink: PackedInt32Array
var _red: PackedInt32Array


func _init(canvas: Gen3Canvas, card: Gen3TrainerCard, font: Gen3Font, ink: PackedInt32Array, red: PackedInt32Array) -> void:
	_canvas = canvas
	_card = card
	_font = font
	_ink = ink
	_red = red


func _padded(value: int, digits: int) -> String: # `STR_CONV_MODE_RIGHT_ALIGN`; only Emerald has a space as wide as a digit.
	var text: String = str(value)
	return ("<UNK_SPACER>" if _card.engine == &"emerald" else " ").repeat(maxi(digits - text.length(), 0)) + text


func _print(at: Vector2i, text: String, ink: PackedInt32Array = _ink) -> int:
	return _font.draw(_canvas.image, at, text, ink)


func _right(at: Vector2i, text: String, ink: PackedInt32Array = _ink) -> void:
	_font.draw_right(_canvas.image, at, text, ink)


func front() -> void:
	if _card.engine == &"ruby":
		_ruby_front()
		return
	var row: Dictionary = FRONT[_card.engine]
	var origin: Vector2i = Gen3TrainerCardScreen.TEXT_AT
	var money: int = row["money"]
	_print(origin + row["name"], "NAME: " + _card.name)
	var id: String = "IDNo.%05d" % _card.id
	if int(row["id"].x) >= 0:
		_print(origin + row["id"], id)
	else:
		_font.draw_centered(_canvas.image, Rect2i(origin + ID_AREA.position, ID_AREA.size), id, _ink)
	for index: int in 3:
		if index != 1 or _card.dex >= 0:
			_print(origin + Vector2i(row["label"], money + index * LINE), ["MONEY", "POKéDEX", "TIME"][index])
	_value(origin.y + money, "¥%d" % _card.money, FIRERED_MONEY)
	if _card.dex >= 0:
		_value(origin.y + money + LINE, str(_card.dex), FIRERED_DEX)


func _value(y: int, text: String, firered_from: int) -> void:
	if _card.engine == &"firered":
		_print(Vector2i(Gen3TrainerCardScreen.TEXT_AT.x + firered_from - FIRERED_DIGIT * text.length(), y), text)
	else:
		_right(Vector2i(Gen3TrainerCardScreen.TEXT_AT.x + int(FRONT[_card.engine]["value"]), y), text)


func _ruby_front() -> void:
	_print(Vector2i(56, 40), _card.name)
	_print(Vector2i(160, 16), "%05d" % _card.id)
	_right(Vector2i(RUBY_VALUE, 64), "¥%d" % _card.money)
	if _card.dex >= 0:
		_right(Vector2i(RUBY_VALUE, 80), str(_card.dex))


func time(origin: Vector2i, played: Dictionary, colon: bool) -> void: # `PrintTimeOnCard`; the colon blinks alone.
	var hours: int = mini(int(played["hours"]), Gen3TrainerCard.HOURS_LIMIT)
	var minutes: String = "%02d" % mini(int(played["minutes"]), 59)
	if _card.engine == &"ruby":
		_right(origin + Vector2i(RUBY_VALUE, 96), "%d %s %s" % [hours, ":" if colon else " ", minutes])
		return
	var row: Dictionary = FRONT[_card.engine]
	var places: Vector3i = FIRERED_TIME
	if _card.engine == &"emerald":
		var from: int = int(row["value"]) - TIME_WIDTH - _font.width(":")
		places = Vector3i(from, from + HOURS_WIDTH, from + HOURS_WIDTH + _font.width(":"))
	var y: int = int(row["money"]) + LINE * 2
	_print(origin + Vector2i(places.x, y), _padded(hours, 3))
	if colon:
		_print(origin + Vector2i(places.y, y), ":")
	_print(origin + Vector2i(places.z, y), minutes)


func back() -> void:
	match _card.engine:
		&"ruby":
			_ruby_back()
		&"firered":
			_firered_back()
		_:
			_emerald_back()


func _debut(gap: String) -> String:
	return "%s%s%02d%s%02d" % [_padded(_card.debut.x, 3), gap, _card.debut.y, gap, _card.debut.z]


func _ruby_back() -> void:
	_right(Vector2i(224, 16), _card.name + "'s TRAINER CARD")
	_row(Vector2i(24, 40), 224, DEBUT[&"ruby"], _debut(" : "), _card.debut != Vector3i.ZERO)
	if _card.wins + _card.losses > 0:
		_print(Vector2i(24, 56), "LINK CABLE BATTLES  W/            L/")
		_right(Vector2i(176, 56), str(_card.wins), _red)
		_right(Vector2i(224, 56), str(_card.losses), _red)
	_row(Vector2i(24, 72), 224, "POKéMON TRADES", _padded(_card.trades, 5), _card.trades > 0)
	_row(Vector2i(24, 88), 224, "<POKEBLOCK>S W/FRIENDS", _padded(_card.pokeblocks, 5), _card.pokeblocks > 0)
	_row(Vector2i(24, 104), 224, "CONTESTS W/FRIENDS W/", _padded(_card.contests, 3), _card.contests > 0)
	if _card.tower != Vector2i.ZERO:
		_print(Vector2i(24, 120), "BATTLE TOWER W/")
		_print(Vector2i(138, 120), "&")
		_print(Vector2i(176, 120), "STRAIGHT")
		_right(Vector2i(136, 120), str(_card.tower.x), _red)
		_right(Vector2i(173, 120), str(_card.tower.y), _red)


func _row(at: Vector2i, right: int, label: String, value: String, shown: bool) -> void:
	if shown:
		_print(at, label)
		_right(Vector2i(right, at.y), value, _red)


func _firered_back() -> void:
	var origin: Vector2i = Gen3TrainerCardScreen.TEXT_AT
	_print(origin + Vector2i(138, 11), _card.name)
	_firered_row(35, DEBUT[&"firered"], 164, _debut(":"), _card.debut != Vector3i.ZERO)
	_firered_row(67, "POKéMON TRADES", 186, _padded(_card.trades, 5), _card.trades > 0)
	_firered_row(83, "UNION TRADES & BATTLES", 186, _padded(_card.union_room, 5), _card.union_room > 0)
	_firered_row(99, "BERRY CRUSH", 186, _padded(_card.berry_crush, 5), _card.berry_crush > 0)
	if _card.wins + _card.losses > 0:
		_firered_row(51, "LINK BATTLES", 144, _padded(_card.wins, 4), true)
		_print(origin + Vector2i(130, 51), "W:")
		_print(origin + Vector2i(178, 51), "L:")
		_print(origin + Vector2i(192, 51), _padded(_card.losses, 4), _red)


func _firered_row(y: int, label: String, x: int, value: String, shown: bool) -> void:
	if shown:
		_print(Gen3TrainerCardScreen.TEXT_AT + Vector2i(10, y), label)
		_print(Gen3TrainerCardScreen.TEXT_AT + Vector2i(x, y), value, _red)


func _emerald_back() -> void:
	var origin: Vector2i = Gen3TrainerCardScreen.TEXT_AT + Vector2i(16, 33)
	var right: int = Gen3TrainerCardScreen.TEXT_AT.x + 216
	_right(Vector2i(right, Gen3TrainerCardScreen.TEXT_AT.y + 9), _card.name + "'s TRAINER CARD")
	_row(origin, right, DEBUT[&"emerald"], _debut(":"), _card.debut != Vector3i.ZERO)
	_row(origin + Vector2i(0, LINE * 2), right, "POKéMON TRADES", _padded(_card.trades, 5), _card.trades > 0)
	_row(origin + Vector2i(0, LINE * 3), right, "<POKEBLOCK>S W/FRIENDS", _padded(_card.pokeblocks, 5), _card.pokeblocks > 0)
	_row(origin + Vector2i(0, LINE * 4), right, "WON CONTESTS W/FRIENDS", _padded(_card.contests, 5), _card.contests > 0)
	if _card.wins + _card.losses > 0:
		var parts: Array[String] = ["W:", str(_card.wins), "  L:", str(_card.losses)]
		_print(origin + Vector2i(0, LINE), "LINK BATTLES")
		_pieces(Vector2i(right, origin.y + LINE), parts)
	if _card.battle_points > 0:
		var points: Array[String] = ["", _padded(_card.battle_points, 5), "BP", ""]
		_print(origin + Vector2i(0, LINE * 5), "BATTLE POINTS WON")
		_pieces(Vector2i(right, origin.y + LINE * 5), points)


func _pieces(right: Vector2i, parts: Array[String]) -> void: # Dark and red by turns, up to [param right].
	var x: int = right.x - _font.width("".join(parts))
	for index: int in parts.size():
		x = _print(Vector2i(x, right.y), parts[index], _red if index % 2 == 1 else _ink)
