class_name Gen5ScriptSubway
extends Gen5ScriptCommands
## The Battle Subway's commands (`scrcmd_bsubway.c`): what the lobby, the platforms and the cars ask of [Gen5Subway].
## Nobody answers by wireless or Wi-Fi: every question about them is told no.

enum Tool { LINE_HERE, SWITCH_OFF, FORGET_PLAY, IS_KEPT, STAY_HERE, BE_OFF, STREAK, GIVE_UP, CAR_KEPT, CAR = 11, OWN_LOOK, HIDE, IS_CLEARED, CLEAR, PARTNER_MET, MEET_PARTNER,
	TRAIN, TRAIN_MOVES, TRAIN_HIDDEN, KEPT_LINE, IS_MULTI, SET_HEIGHT, ON_GROUND, IS_THERE, PASSENGER_SAYS, WIFI_RANK, STAGE = 30, PARTNER_LOOK, HAS_BOX, NO_TRAIN = 34, FACE, STAND_STILL,
	IS_BOARDED = 38, HAS_GIFT, GIFT_BEFORE, GIFT_AFTER, GIFT, YES_NO = 44, TO_LINE_HERE, SET_RESULTS = 100, RESULTS, RECORDS = 111, PICK = 300, PICKED, IS_OVER = 303, LOSE, WIN, REST, MAKE_TRAINERS,
	TRAINER_LOOK, FIGHT, LINE, SET_BOSS, BOSS, GIVE_POINTS, SET_PARTNER, PARTNER, DRAW, SLOT, SAYS_ABOVE = 320, KEEP_TEAM, TO_LINE_KEPT, LOAD_TEAM, USE_BOX, IS_SUPER = 326, PASSENGERS = 329,
	SET_SYNC, SYNC, HAS_WON, FORGET_WIN, VOICES, MAKE_PARTNERS, SPECIES, CAN_ENTER = 339, RULES = 341, TEAM_SIZE, GET_OFF = 349, STILL, TRAINER, SAYS_BELOW, NO_VIDEO = 355, USES_BOX,
	ADVANCE, WINS, BOARD, FIRST_ENTRY = 403, SECOND_ENTRY, MATCH = 409, NO_CONNECTION = 415 }

const RIDE: int = 300 ## From here on, somebody has to be on their way.
const AWAY: Dictionary[StringName, int] = {Gen5Layout.FIRST: 0x966, Gen5Layout.SECOND: 0x965} ## The save goes on at the next zone instead.
const LOBBIES: Array[int] = [67, 69, 71, 71, 73, 68, 70, 72, 72] ## The platforms, by line.
const DOOR := Vector3i(11, 0, 15) ## Where they are entered.
const FIRST_PASSENGER: int = 0x80
const PASSENGER_SCRIPT: int = 5
const TURNS: int = 2 ## `MOVE_CODE_TURN_RANDOM`
const REFUSED: int = 1

var subway: Gen5Subway
var _picked: Array = []
var _fought: bool = false
var _sync: int = 0


func _init(on: Gen5ScriptHost) -> void:
	super(on)
	subway = Gen5Subway.new(on.field.data, on.field.state)


func do_subway_create_work(values: PackedInt32Array) -> void:
	_fought = false
	if values[0] != 0:
		subway.resume()
	else:
		subway.start(values[1])


func do_subway_clear_work(_values: PackedInt32Array) -> void:
	subway.close()


func do_subway_free_work(_values: PackedInt32Array) -> void:
	subway.close()


func cmd_subway_tool(context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] >= RIDE and subway.run.is_empty():
		return false
	match values[0]:
		Tool.SWITCH_OFF:
			return ask({"kind": "restart"})
		Tool.YES_NO:
			return ask({"kind": "yes_no", "at": int(values[1] == 1)}, [values[3]])
		Tool.RECORDS:
			return screens().show("subway_records")
		Tool.PICK:
			return _pick()
		Tool.FIGHT:
			_fought = true
			return trainers().fight(field.battles.fight.bind(subway.setup()))
		Tool.SAYS_ABOVE:
			return _says(context, values, Gen5ScriptTalk.Place.TOP_RIGHT)
		Tool.SAYS_BELOW:
			return _says(context, values, Gen5ScriptTalk.Place.BOTTOM_RIGHT)
	var answer: Variant = _about_line(values[0], values[1])
	if answer == null:
		answer = _about_people(values[0], values[1], values[2])
	if answer == null and values[0] >= RIDE:
		answer = _about_ride(values[0], values[1])
	if values[3] != 0:
		host.set_variable(values[3], int(answer) if answer != null else 0)
	return false


func screens() -> Gen5ScriptScreens:
	return host.helper(Gen5ScriptScreens)


func trainers() -> Gen5ScriptTrainers:
	return host.helper(Gen5ScriptTrainers)


func _says(_context: Gen5ScriptContext, values: PackedInt32Array, place: Gen5ScriptTalk.Place) -> bool:
	var who: Dictionary = subway.foes[mini(values[1], subway.foes.size() - 1)]
	return (host.helper(Gen5ScriptTalk) as Gen5ScriptTalk).say(&"balloon", subway.line(int(who["number"])), {"actor": values[2], "place": place, "frame": Gen5ScriptTalk.Frame.NORMAL})


func _pick() -> bool: ## The answer is their places in the order of the fight, or nothing.
	_picked = []
	field.ask({"kind": "screen", "screen": "party", "mode": "enter", "rules": Gen5Subway.RULES[Gen5Subway.kind(subway.mode())], "box": subway.run["box"]}, func(answer: Variant) -> void:
		_picked = answer if answer is Array else [])
	return hold(func() -> bool: return not field.asking)


func _about_line(tool: Tool, value: int) -> Variant: ## The record and where the player goes next.
	match tool:
		Tool.LINE_HERE:
			return maxi(LOBBIES.find(field.zone), 0)
		Tool.FORGET_PLAY:
			subway.memory.erase("play")
		Tool.IS_KEPT:
			return bool(subway.play().get("kept", false))
		Tool.STAY_HERE:
			(host.helper(Gen5ScriptMaps) as Gen5ScriptMaps).do_field_set_next_zone_here([])
			state.set_flag(AWAY[field.family])
		Tool.BE_OFF:
			state.set_flag(AWAY[field.family], false)
		Tool.STREAK:
			return mini(subway.streak(value), Gen5Subway.MOST_STREAK)
		Tool.GIVE_UP:
			return subway.give_up()
		Tool.CAR_KEPT, Tool.CAR:
			return subway.round_now() + 1
		Tool.IS_CLEARED:
			return subway.cleared(value)
		Tool.CLEAR:
			subway.clear_line(value)
		Tool.PARTNER_MET:
			return subway.flag(Gen5Subway.Flag.PARTNER_MET)
		Tool.MEET_PARTNER:
			subway.set_flag(Gen5Subway.Flag.PARTNER_MET)
		Tool.KEPT_LINE:
			return int(subway.play().get("mode", 0))
		Tool.IS_MULTI:
			return Gen5Subway.kind(value) == 2
		Tool.WIFI_RANK:
			return 1
		Tool.STAGE:
			return subway.stage(value)
		Tool.HAS_BOX:
			return not (state.extra.get("battle_box", []) as Array).is_empty()
		Tool.IS_BOARDED:
			return subway.boarded(value)
		Tool.TO_LINE_HERE:
			_go_to(maxi(LOBBIES.find(field.zone), 0))
		Tool.TO_LINE_KEPT:
			_go_to(int(subway.play().get("mode", 0)))
	return null


func _go_to(line: int) -> void:
	state.extra[Gen5ScriptMaps.NEXT_ZONE] = {"zone": LOBBIES[line], "facing": Gen4Object.Way.EAST, "at": [DOOR.x, DOOR.y, DOOR.z]}
	state.set_flag(AWAY[field.family])


func _about_people(tool: Tool, who: int, value: int) -> Variant:
	var body: Gen5Actor = field.actor(who)
	var trains := field.puzzle as Gen5FieldPuzzleSubway
	match tool:
		Tool.OWN_LOOK:
			return _own_look(state.gender)
		Tool.PARTNER_LOOK:
			return _own_look(1 - state.gender)
		Tool.HIDE when body != null:
			body.hidden = value != 0
		Tool.TRAIN when trains != null:
			trains.bring(who, value)
		Tool.TRAIN_MOVES when trains != null:
			trains.move(who)
		Tool.TRAIN_HIDDEN when trains != null:
			trains.hide(who != 0)
		Tool.NO_TRAIN when trains != null:
			trains.bring_empty()
		Tool.STILL when trains != null:
			trains.steady()
		Tool.SET_HEIGHT when body != null:
			body.stand_at(Vector3i(body.position.x, value << 16, body.position.z), false)
			body.flies = true
		Tool.ON_GROUND when body != null:
			body.flies = false
		Tool.IS_THERE:
			return body != null
		Tool.FACE when body != null:
			body.face(value)
		Tool.STAND_STILL when body != null:
			body.drop_action()
		Tool.PASSENGER_SAYS when body != null:
			return body.data[1]
		Tool.HAS_GIFT when body != null:
			return not subway.gift(body.data[0]).is_empty()
		Tool.GIFT_BEFORE, Tool.GIFT_AFTER when body != null:
			return int(subway.gift(body.data[0]).get("before" if tool == Tool.GIFT_BEFORE else "after", 0))
		Tool.GIFT when body != null:
			return int(subway.gift(body.data[0]).get("item", Gen5Subway.NO_GIFT))
	return null


func _own_look(gender: int) -> int:
	return Gen5FieldPlayer.LOOKS[field.family][gender][Gen5FieldPlayer.Look.WALK]


func _about_ride(tool: Tool, value: int) -> Variant:
	match tool:
		Tool.PICKED:
			return subway.choose(_picked)
		Tool.IS_OVER:
			return subway.is_over()
		Tool.LOSE, Tool.WIN:
			subway.finish(tool == Tool.WIN)
		Tool.REST, Tool.KEEP_TEAM:
			subway.rest(tool == Tool.REST)
		Tool.MAKE_TRAINERS:
			subway.draw_foes()
		Tool.TRAINER_LOOK:
			return subway.looks_of(int(subway.foes[value]["class"])) if value < subway.foes.size() else Gen5Hall.STRANGER
		Tool.LINE:
			return subway.mode()
		Tool.SET_BOSS:
			subway.run["boss"] = value != 0
		Tool.BOSS:
			return subway.run["boss"]
		Tool.GIVE_POINTS:
			return subway.give_points()
		Tool.SET_PARTNER:
			subway.run["partner"] = value
		Tool.PARTNER:
			return subway.run["partner"]
		Tool.DRAW:
			subway.draw_trainers()
		Tool.SLOT:
			return subway.run["slots"][value] if value < subway.run["slots"].size() else Gen5Subway.NO_SLOT
		Tool.LOAD_TEAM:
			subway.choose(subway.play().get("slots", []))
		Tool.USE_BOX:
			subway.run["box"] = value != 0
		Tool.USES_BOX:
			return subway.run["box"]
		Tool.IS_SUPER:
			return Gen5Subway.is_super(subway.mode())
		Tool.PASSENGERS:
			_seat_passengers()
		Tool.SET_SYNC:
			_sync = value
		Tool.SYNC:
			return _sync
		Tool.HAS_WON:
			return _fought and field.battles.won()
		Tool.FORGET_WIN:
			subway.forget_win()
		_:
			return _about_team(tool, value)
	return null


func _about_team(tool: Tool, value: int) -> Variant:
	match tool:
		Tool.VOICES:
			for voice: int in range(1, subway.round_now() + 1):
				(host.helper(Gen5ScriptSounds) as Gen5ScriptSounds).do_interactive_sound_switch_enable([voice])
		Tool.MAKE_PARTNERS:
			subway.draw_partners(state.gender == 0)
		Tool.SPECIES:
			var chosen: Array = subway.chosen()
			return int(chosen[value]["species"]) if value < chosen.size() else 0
		Tool.CAN_ENTER:
			return Gen5Regulation.new(field.files, Gen5Subway.RULES[Gen5Subway.kind(subway.mode())]).can_pick(subway.team())
		Tool.RULES:
			return Gen5Subway.RULES[Gen5Subway.kind(subway.mode())]
		Tool.TEAM_SIZE:
			return subway.size()
		Tool.GET_OFF:
			subway.get_off()
		Tool.TRAINER:
			return subway.trainer(value)
		Tool.ADVANCE:
			return mini(subway.advance(), Gen5Subway.MOST_STREAK)
		Tool.WINS:
			return mini(int(subway.run["wins"]), Gen5Subway.MOST_STREAK)
		Tool.BOARD:
			subway.board()
		Tool.NO_VIDEO, Tool.FIRST_ENTRY, Tool.SECOND_ENTRY, Tool.MATCH, Tool.NO_CONNECTION:
			return REFUSED
	return null


func _seat_passengers() -> void:
	var id: int = FIRST_PASSENGER
	for row: Dictionary in subway.passengers():
		var body: Gen5Actor = field.crowd.spawn(row["x"], row["z"], int(row["row"]) % 4, id, row["look"], TURNS)
		body.data[0] = row["row"]
		body.data[1] = row["message"]
		body.script_id = PASSENGER_SCRIPT
		id += 1
