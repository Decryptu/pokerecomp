class_name Gen3MoveRelearnerScreen
extends Gen3MenuScreen # `TeachMoveRelearnerMove`: a move a Pokémon once knew, or its level has offered, taught for a HEART SCALE or mushrooms.

var mon: Dictionary
var view: Gen3MoveRelearnerView


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void: # Option `party`: whose moves. The result's `learned` tells whether it took one.
	super(game_data, event_data, screen_options)
	if engine == &"firered":
		metrics = metrics.merged({"message_top": 2}, true)
	mon = events.party[int(options.get("party", 0))]
	view = Gen3MoveRelearnerView.new(self, Gen3Mon.relearner_moves(data, mon))
	resume(_offer)


func draw(canvas: Gen3Canvas) -> void:
	view.draw(canvas)


func draw_over(canvas: Gen3Canvas) -> void:
	view.draw_sprites(canvas)


func _named(old: String = "") -> Dictionary:
	return {1: mon["nickname"], 2: data.move(view.move()).get("name", ""), 3: old}


func _offer() -> void: # `ShowTeachMoveText`.
	open(&"message", view.layout["message"]).text(Vector2i(0, metrics["message_top"]), words("relearn_which", _named()), pair(colors(&"text"), metrics["ink"]), Gen3Font.NORMAL, metrics["line"])
	view.browsing = true
	task(_browse)


func _browse() -> void:
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		view.browsing = false
		if PokeButton.A in pressed and view.move() != 0:
			_ask("teach", _teach, _offer)
		else:
			_ask("give_up", leave.bind({"learned": false}), _offer)
	elif engine != &"firered" and (PokeButton.LEFT in pressed or PokeButton.RIGHT in pressed or events.shoulder(pressed) != 0):
		sound("select")
		view.contest = not view.contest
		view.refresh()
	elif step != 0 and view.list.move(step):
		sound("select")
		view.refresh()


func _ask(text: String, yes: Callable, no: Callable) -> void:
	_tell(text, _named(), func() -> void: yes_no(yes, no, view.layout["yes_no"]))


func _tell(text: String, names: Dictionary, then: Callable) -> void:
	say(words("relearn_%s" % text, names), then, view.layout["message"], &"user")


func _teach() -> void:
	if Gen3Mon.add_move(data, mon, view.move()):
		_tell("learned", _named(), _celebrate)
	else:
		_replace()


func _replace() -> void: # Four moves are known already.
	_ask("replace", func() -> void: _tell("forget", _named(), _pick_old), _ask.bind("stop", _offer, _replace))


func _pick_old() -> void:
	var page: Dictionary = {"index": int(options.get("party", 0)), "forget_move": view.move(), "frame": setting("frame"), "text_speed": setting("text_speed")}
	nest(Gen3SummaryScreen.new(data, events, page), func(answer: Dictionary) -> void:
		var slot: int = int(answer.get("slot", -1))
		resume(_ask.bind("stop", _offer, _replace) if slot < 0 else _forget.bind(slot)))


func _forget(slot: int) -> void:
	var names: Dictionary = _named(String(data.move(int(mon["moves"][slot]))["name"]))
	Gen3Mon.replace_move(data, mon, slot, view.move())
	_tell("poof", names, func() -> void:
		fanfare("level_up")
		_tell("forgot", names, _celebrate))


func _celebrate() -> void: # A press before the fanfare is over does nothing.
	fanfare("level_up")
	var ends: int = clock + LEVEL_UP_FRAMES
	task(func() -> void:
		if clock > ends and PokeButton.A in pressed:
			sound("select")
			leave({"learned": true}))
