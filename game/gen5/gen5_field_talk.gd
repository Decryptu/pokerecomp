class_name Gen5FieldTalk
extends RefCounted
## The texts and questions of scripts, drawn by a [Gen5Talk]: [method put] takes one, [member answer] answers once [method busy] is over.

const WINDOWS: Dictionary[StringName, Gen5Talk.Kind] = {
	&"balloon": Gen5Talk.Kind.BALLOON, &"plain": Gen5Talk.Kind.PLAIN, &"system": Gen5Talk.Kind.SYSTEM, &"sign": Gen5Talk.Kind.SIGN,
	&"checker": Gen5Talk.Kind.PLAQUE,
}
const EDGES: Array[Gen5Window.Edge] = [Gen5Window.Edge.TALK, Gen5Window.Edge.SPIKY, Gen5Window.Edge.BUMPY]
const MONEY: Array[int] = [158, 208] ## The bank with the money's wording, by pair, and its row,
const MONEY_ROW: int = 1
const MONEY_SLOT: int = 2 ## the slot of the amount,
const MONEY_DIGITS: int = 7 ## and what it is padded to.
const TEAM_AT := Vector2i(1, 7) ## The list of a Mix tournament's team,
const TEAM_WIDE: int = 11 ## and its tiles across.

var talk: Gen5Talk
var answer: Variant = null ## Of the last question: 0 for yes and 1 for no, a list's row or -1 for B, null for a text.
var spot_of := Callable() ## `(actor, place) -> Vector2`: where on the screen the tail points to, asked at every step.
var is_beyond := Callable() ## `(actor) -> bool`: further north than the player, whose window is then at the top.
var _actor: int = -1
var _place: Gen5Talk.Place = Gen5Talk.Place.AUTO
var _asked: StringName = &""
var _purse_at := Vector2i.ZERO


func _init(over: Gen4Page, options: Dictionary) -> void:
	talk = Gen5Talk.new(over, options)


func put(row: Dictionary) -> bool: ## Whether [param row] is one of a text or a question.
	match StringName(row["kind"]):
		&"say":
			_say(row)
		&"close_window":
			_close(StringName(row.get("window", &"")), bool(row.get("at_once", false)))
		&"wait_key":
			_ask(&"")
			talk.wait_advance()
		&"text_goes_on":
			talk.auto = bool(row["on"])
		&"waiting_icon":
			talk.wait_mark(bool(row["on"]))
		&"note":
			talk.note(int(row["slot"]), row["text"], row["at"], row.get("size", Vector2i.ZERO), _edge(row))
		&"close_note":
			talk.close_window(int(row["slot"]))
		&"close_notes":
			talk.close_notes()
		&"money":
			_purse_at = row.get("at", _purse_at)
			talk.panel(&"money", Rect2i(_purse_at, Gen5Talk.PURSE_SIZE), _sum(int(row["money"])))
		&"close_money":
			talk.close_window(&"money")
		&"team_window":
			_show_team(row["rows"])
		&"yes_no":
			_ask(&"yes_no")
			talk.yes_no()
		&"list":
			_choose(row)
		_:
			return false
	return true


func _show_team(rows: Array) -> void: ## None closes it.
	if rows.is_empty():
		talk.close_window(&"team")
		return
	var high: int = ceili(rows.size() * Gen5List.LINE / float(Nds2d.TILE))
	var window: Gen5Window = talk.panel(&"team", Rect2i(TEAM_AT, Vector2i(TEAM_WIDE, high)), "")
	for index: int in rows.size():
		Gen5Printer.new(window, Gen5Font.of(talk.page.data), rows[index], Vector2i(0, index * Gen5List.LINE)).finish()


func _edge(row: Dictionary) -> Gen5Window.Edge:
	return EDGES[clampi(int(row.get("frame", 0)), 0, EDGES.size() - 1)]


func _say(row: Dictionary) -> void:
	var text: String = row["text"]
	var at: Gen5Talk.Place = int(row.get("place", 0)) as Gen5Talk.Place
	var edge: Gen5Window.Edge = _edge(row)
	_ask(&"")
	match StringName(row["window"]):
		&"balloon":
			_actor = int(row["actor"])
			if at == Gen5Talk.Place.AUTO and is_beyond.is_valid():
				at = Gen5Talk.Place.TOP if is_beyond.call(_actor) else Gen5Talk.Place.BOTTOM
			_place = at
			_point()
			talk.say(text, at, edge)
		&"plain":
			talk.tell(text, at != Gen5Talk.Place.TOP, edge)
		&"system":
			talk.inform(text, at, bool(row.get("at_once", false)))
		&"sign":
			talk.sign(text, int(row.get("type", 0)), int(row.get("font", Gen5Font.NORMAL)))
		&"checker":
			talk.plaque(text, row["at"])


func _choose(row: Dictionary) -> void:
	var at: Vector2i = row["at"]
	var texts: Array = row["rows"]
	_ask(&"list")
	talk.choose(range(texts.size()).map(func(index: int) -> Array: return [texts[index], index]), {
		"x": at.x, "y": at.y, "right": row.get("right", false), "at": row.get("cursor", 0), "cancel": row.get("cancel", true), "tall": row.get("low", false),
		"helps": row.get("helps", []),
	})


func _close(window: StringName, at_once: bool) -> void:
	_ask(&"")
	if window == &"" or WINDOWS.get(window) == talk.kind:
		talk.close_box(at_once or window != &"balloon")


func _sum(money: int) -> String:
	var bank: int = MONEY[int(Gen5Layout.family(talk.page.data.id) == Gen5Layout.SECOND)]
	return Gen4Text.filled(talk.page.data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + bank)[MONEY_ROW], {MONEY_SLOT: str(money).lpad(MONEY_DIGITS)})


func _ask(question: StringName) -> void:
	_asked = question
	answer = null


func _point() -> void:
	if _actor >= 0 and spot_of.is_valid():
		talk.speaker = spot_of.call(_actor, _place)


func busy() -> bool: ## What the last row asked for still goes on.
	return talk.busy()


func step(pad: Gen4Pad) -> void:
	if talk.kind == Gen5Talk.Kind.BALLOON:
		_point()
	talk.step(pad)
	if _asked != &"" and talk.answer != Gen5Talk.NOTHING:
		answer = (1 if _asked == &"yes_no" else -1) if talk.answer == Gen5Talk.CANCEL else talk.answer
		_asked = &""


func close() -> void:
	talk.close()
