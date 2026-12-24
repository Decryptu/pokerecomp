class_name Gen3FrontierHalls
extends Gen3FrontierTower # battle_palace.c, battle_arena.c and battle_tent.c: the Battle Palace and Arena, and the tents that fight by their rules for a prize of their own.

const HALL_ROWS: Dictionary = {
	"CallBattlePalaceFunction": [&"_ask_at", "palace", [&"_begin_challenge", &"_tell_hall", &"_set_hall", &"_comment", &"_send_early_opponent", &"_greet_player", &"_raise_palace_streak", &"_save_challenge",
		&"_draw_prize", &"_give_prize"]],
	"CallBattleArenaFunction": [&"_ask_at", "arena", [&"_begin_challenge", &"_tell_hall", &"_set_hall", &"_save_challenge", &"_draw_prize", &"_give_prize", &"_name_opponent"]],
	"CallVerdanturfTentFunction": [&"_ask_at", "verdanturf", [&"_begin_visit", &"_tell_prize", &"_set_prize", &"_send_early_opponent", &"_greet_player", &"_save_challenge", &"_draw_tent_prize", &"_give_prize"]],
	"CallFallarborTentFunction": [&"_ask_at", "fallarbor", [&"_begin_visit", &"_tell_prize", &"_set_prize", &"_save_challenge", &"_draw_tent_prize", &"_give_prize", &"_name_opponent"]],
}
const HALL_PRIZE: int = 0 # `PALACE_DATA_PRIZE` and `ARENA_DATA_PRIZE`; the others are the Tower's.
const LATE_STREAK: int = 41 # Past which the prizes are better.
const COMMENTS: int = 3 # Drawn from until a streak of 50, then one each up to 99 and past it.

var _place: String = "" # Whose prize is asked about: a tent is asked before a challenge there begins.


func rows() -> Dictionary:
	return super().merged(HALL_ROWS)


func _ask_at(place: String, methods: Array) -> void:
	_place = place
	_ask(methods)


func _tell_hall() -> void:
	if events.var_get(0x8005) == HALL_PRIZE:
		_tell_prize()
	else:
		_tell_tower()


func _set_hall() -> void:
	if events.var_get(0x8005) == HALL_PRIZE:
		_set_prize()
	else:
		_set_tower()


func _tell_prize() -> void:
	result(int(of(events)["prizes"].get(_place, 0)))


func _set_prize() -> void:
	of(events)["prizes"][_place] = events.var_get(0x8006)


func _draw_prize() -> void:
	_draw_from("late_prizes" if _streak() > LATE_STREAK else "early_prizes")


func _draw_tent_prize() -> void:
	_draw_from(_place + "_prizes")


func _draw_from(table: String) -> void:
	var items: PackedByteArray = _assets.bytes(table)
	of(events)["prizes"][_place] = items.decode_u16(events.random.next() % (items.size() / 2) * 2)


func _give_prize() -> void:
	var prize: int = int(of(events)["prizes"].get(_place, 0))
	var room: bool = events.bag.add(prize, 1)
	result(int(room))
	if room:
		services.strings[0] = String(data.item(prize).get("name", ""))
		of(events)["prizes"].erase(_place)


func _comment() -> void: # `GetPalaceCommentId`.
	result(events.random.next() % COMMENTS if _streak() < 50 else COMMENTS + int(_streak() >= 99))


func _send_early_opponent() -> void: # `SetPalaceOpponent`: any of the first twenty.
	battle.opponent_a = 5 * (events.random.next() % 255) / 64
	events.var_set(VAR_PERSON, _person(_class_of(battle.opponent_a)))


func _greet_player() -> void:
	if battle.opponent_a != BRAIN:
		services.field_text = _speech(battle.opponent_a, "greet")


func _name_opponent() -> void:
	services.strings[0] = _name_of(battle.opponent_a)


func _raise_palace_streak() -> void: # `IncrementPalaceStreak`, whose misplaced bracket lets a shorter streak replace the record.
	var state: Dictionary = of(events)
	_raise_streak()
	var record: int = int(state["streaks_best"].get(_here(), 0))
	if int(state["streaks_won"].get(key(_site(), _mode(), int(int(state["level_mode"]) > record)), 0)) != 0:
		state["streaks_best"][_here()] = _streak()
