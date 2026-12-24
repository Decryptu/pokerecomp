class_name Gen3RentalSelectScreen
extends Gen3RentalScreen # `DoBattleFactorySelectScreen`: three of the six `mons` laid out, finished with their places as `chosen`.

const TEAM: int = 3
const ASKS: Array[String] = ["first", "second", "third", "all_three"]

var mons: Array
var cursor: int = 0
var chosen: Array[int] = []


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	mons = options["mons"]
	for index: int in mons.size():
		add_ball(32 + 35 * index, false)
	info = ASKS[0]
	_show()
	fade_in(_go_on)


func _show() -> void:
	category = mons[cursor]
	named = mons[cursor]


func _go_on() -> void:
	pulsing = true
	task(_choose)


func _choose() -> void:
	if moving():
		return
	if PokeButton.A in pressed:
		sound("select")
		pulsing = false
		show_panes([[88, mons[cursor]]])
		task(_open_menu)
		return
	var step: int = int(PokeButton.RIGHT in repeated) - int(PokeButton.LEFT in repeated)
	if step != 0:
		sound("select")
		cursor = posmod(cursor + step, mons.size())
		_show()


func _open_menu() -> void:
	if not moving():
		open_choices(["summary", "deselect" if cursor in chosen else "rent", "others"])
		task(_run_menu)


func _run_menu() -> void:
	match picked():
		0: summary(mons, cursor, _viewed)
		1 when cursor not in chosen and chosen.any(func(index: int) -> bool: return int(mons[index]["species"]) == int(mons[cursor]["species"])):
			info = "same"
			choices = []
			task(_refused)
		1: _toggle()
		2, CANCELLED: _close_menu()


func _viewed(last: int) -> void:
	cursor = last
	_show()
	panes = [[88, mons[cursor]]]
	choices[1] = "deselect" if cursor in chosen else "rent"
	task(_run_menu)


func _close_menu() -> void:
	choices = []
	hide_panes()
	_go_on()


func _refused() -> void:
	if PokeButton.A in pressed:
		sound("select")
		info = ASKS[chosen.size()]
		_close_menu()


func _toggle() -> void: # `Select_HandleMonSelectionChange`.
	if cursor in chosen:
		chosen.erase(cursor)
	else:
		chosen.append(cursor)
	balls[cursor]["chosen"] = cursor in chosen
	info = ASKS[chosen.size()]
	_close_menu()
	if chosen.size() == TEAM:
		pulsing = false
		task(_show_team)


func _show_team() -> void:
	if moving():
		return
	show_panes(range(TEAM).map(func(place: int) -> Array: return [16 + 72 * place, mons[chosen[place]]]))
	task(func() -> void:
		if not moving():
			open_choices(["yes", "no"])
			task(_confirm))


func _confirm() -> void:
	match picked():
		0:
			hide_panes()
			task(_take)
		1, CANCELLED: _toggle()


func _take() -> void:
	if not moving():
		leave({"chosen": chosen})


func draw(canvas: Gen3Canvas) -> void:
	super(canvas)
	centered_arrow(canvas, int(balls[cursor]["x"]))
	draw_page(canvas, "rental")
