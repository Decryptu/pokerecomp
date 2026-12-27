class_name Gen4ContestActingPage
extends Gen4ContestPage
## The acting round of a Super Contest (`ov17_0223B140`, `ov17_02243C28`): plays what [Gen4ContestActing] works out.

const TEXT := Rect2i(11, 19, 20, 4)
const TEXT_ROW: int = 13
const Cue := Gen4ContestActing.Cue
const Line := Gen4ContestLines.Line
const PLAYS: Dictionary[int, StringName] = {
	Cue.ENTER: &"_enter", Cue.LEAVE: &"_leave_stage", Cue.TO_JUDGE: &"_turn_to_judge", Cue.MOVE: &"_perform", Cue.APPEAL: &"_appeal", Cue.EFFECT: &"_effect",
	Cue.DOUBLED: &"_told_hearts", Cue.VOLTAGE: &"_voltage", Cue.IMPRESSED: &"_impressed", Cue.SHARED: &"_told_hearts", Cue.PITY: &"_told_hearts",
}
const APPLAUSE: int = 70
const FAVOUR: Array[int] = [0, 40, 70, 100] ## How loud a contestant is greeted, by each fifty points so far.
const HOME := Vector2i(216, 112) ## Where they perform.
const WINGS := Vector2i(256, 172) ## Where they come from.
const PACE := Vector2i((40 << 8) / 7, (60 << 8) / 7) ## In 256ths of a pixel.
const STEADY: int = 3 ## Steps between two hearts.
const HOPS_FOR: Array[int] = [4, 5, 6] ## By how many others performed for the judge.
const HOP_SOUNDS: Array[StringName] = [&"SEQ_SE_DP_CON_023", &"SEQ_SE_DP_CON_022", &"SEQ_SE_DP_CON_021", &"SEQ_SE_DP_CON_001"]
const TWO_PARTS: Array[int] = [13, 76, 130, 143, 467] ## Razor Wind, Solar Beam, Skull Bash, Sky Attack and Shadow Force.
const SHADOW_FORCE: int = 467
const INSTEAD: Dictionary[int, int] = {119: 1, 267: 161} ## Mirror Move shows Pound, Nature Power Tri Attack.
const FRIENDSHIPS: Dictionary[int, int] = {216: 255, 218: 0} ## Return's and Frustration's.
const CURSE: int = 174
const BRICK_BREAK: int = 280
const CHANGING: Array[int] = [144, 164] ## Transform and Substitute leave another picture.
const GHOST: int = 7
const POWER: int = 10
const TERRAIN: int = 9

var rules: Gen4ContestActing
var lines: Gen4ContestLines
var stage: Gen4ContestActingStage
var panel: Gen4ContestActingPanel
var view: Gen4ContestView
var _rivals: Gen4ContestActingAi


func _init(of: Gen4SuperContest) -> void:
	super(of)
	rules = Gen4ContestActing.new(of.kind, of.random, data.move, Gen4Tables.of(files, &"contest_effects"), Gen4Tables.of(files, &"contest_voltage"))
	rules.order = of.order()
	_rivals = Gen4ContestActingAi.new(rules, Gen4Tables.of(files, &"contest_hints"), of.random, of.rank)
	lines = Gen4ContestLines.new(of)
	stage = Gen4ContestActingStage.new(self, rules.order)
	view = Gen4ContestView.new(self)
	panel = Gen4ContestActingPanel.new(self, rules, _moves_of(Gen4SuperContest.PLAYER))
	box = top.window(Gen4ContestActingStage.FRAME, TEXT, TEXT_ROW)
	box.fill(Gen4Font.PAPER)
	begin()
	_run()


func _moves_of(who: int) -> Array[int]:
	var out: Array[int] = []
	out.assign(contest.entrants[who]["mon"]["moves"])
	while out.size() < Gen4ContestActingPanel.MOVE_AREAS.size():
		out.append(0)
	return out


func _animate() -> void:
	contest.random.next()
	view.step(pad)
	panel.step()


func close() -> void:
	view.close()
	super()


func _run() -> void:
	await until(func() -> bool: return not fading())
	stage.clap(APPLAUSE)
	await wait(31)
	await until(_quiet)
	await say(lines.begins())
	while not rules.finished():
		await _choose()
		for cue: Dictionary in rules.play():
			await call(PLAYS[cue["cue"]], cue)
		await say(lines.noticed(Gen4SuperContest.PLAYER, rules.acts[Gen4SuperContest.PLAYER].score))
		stage.clap(APPLAUSE)
		await stage.gather()
		await until(_quiet)
		if rules.turn < Gen4ContestActing.TURNS - 1 and not rules.all_drawn():
			await say(lines.line(Line.LOWEST_FIRST))
		rules.close_turn()
		stage.renew(rules.order)
	contest.acting = rules.totals.duplicate()
	sound(&"SEQ_SE_DP_CON_032")
	await say(lines.line(Line.OVER))
	await wait(31)
	await stage.clap(APPLAUSE)
	end()


func _quiet() -> bool: ## The public has sat down.
	return stage.clapping == 0


func _choose() -> void: ## `ov17_022449B8`, then the others by their own lights.
	var turn: Dictionary = {&"number": rules.turn + 1}
	var last: bool = rules.turn == Gen4ContestActing.TURNS - 1
	if last:
		sound(&"SEQ_SE_DP_CON_029")
	var judge: int = Gen4ContestActingPanel.EXIT
	while judge == Gen4ContestActingPanel.EXIT:
		say(lines.line(Line.LAST_MOVE if last else Line.CHOOSE_MOVE, turn), true)
		rules.moves[Gen4SuperContest.PLAYER] = panel.known[await panel.ask_move()]
		say(lines.line(Line.CHOOSE_JUDGE, turn), true)
		judge = await panel.ask_judge()
	rules.aims[Gen4SuperContest.PLAYER] = judge
	panel.show_title()
	for who: int in range(1, Gen4SuperContest.ENTRANTS):
		var chosen: Vector2i = _rivals.choose(who, _moves_of(who), contest.entrants[who]["skill"])
		rules.moves[who] = chosen.x
		rules.aims[who] = chosen.y


# --- Coming and going ------------------------------------------------------------------------------------------

func _enter(cue: Dictionary) -> void: ## `ov17_02243F68`
	say_nothing()
	var cleared: Array[bool] = [false]
	_clear_way(cleared)
	await wait(11)
	var mon: Gen4BattleMon = view.put_mon(Gen4ContestView.PERFORMER, contest.entrants[cue["who"]]["mon"])
	if int(cue["who"]) == Gen4SuperContest.PLAYER:
		sound(&"SEQ_SE_DP_CON_031")
	await _walk(mon, WINGS, HOME, -PACE)
	await until(func() -> bool: return cleared[0])


func _clear_way(cleared: Array[bool]) -> void:
	await stage.fade_panels(false)
	cleared[0] = true


func _leave_stage(_cue: Dictionary) -> void: ## `ov17_0224413C`
	await _walk(view.mons[Gen4ContestView.PERFORMER], HOME, WINGS, PACE)
	view.drop_mon(Gen4ContestView.PERFORMER)
	await ticked


func _walk(mon: Gen4BattleMon, from: Vector2i, to: Vector2i, by: Vector2i) -> void: ## Until either way is gone.
	var at: Vector2i = from * 256
	mon.centre = from + Vector2i(0, mon.picture_y)
	await ticked
	while true:
		at += by
		var spot := Vector2i(at.x >> 8, at.y >> 8)
		var there: bool = signi(by.x) * (spot.x - to.x) >= 0 or signi(by.y) * (spot.y - to.y) >= 0
		mon.centre = (to if there else spot) + Vector2i(0, mon.picture_y)
		await ticked
		if there:
			return


func _turn_to_judge(cue: Dictionary) -> void: ## `ov17_022442AC`
	var loudness: int = FAVOUR[clampi(rules.totals[cue["who"]] / 50, 0, FAVOUR.size() - 1)]
	if loudness > 0:
		await stage.clap(loudness)
	var look: int = int(bool(cue.get("crowded", false)))
	stage.star(cue["judge"], look as Gen4ContestActingStage.Look)
	await stage.hop(cue["judge"], look)
	await wait(6)
	stage.hide_star()


# --- The move --------------------------------------------------------------------------------------------------

func _perform(cue: Dictionary) -> void: ## `ov17_022444BC`
	var words: Dictionary = cue["words"]
	var those: Array[int] = cue["lines"]
	await say(lines.line(those[0], words))
	await _say_effect(cue)
	for line: int in those.slice(1):
		await say(lines.line(line, words))
	await _show_move(cue["who"], int(words[&"move"]))
	await stage.fade_panels(true)


func _say_effect(cue: Dictionary) -> void:
	if int(cue["said"]) != 0:
		await say(lines.effect(cue["said"], cue["variant"], cue["words"]))


func _show_move(who: int, move: int) -> void: ## `ov17_022439C8`: once, or in two parts for a move that takes two turns.
	view.performer = who
	var own: Dictionary = contest.entrants[who]["mon"]
	var next: Dictionary = contest.entrants[(who + 1) % Gen4SuperContest.ENTRANTS]["mon"]
	var what: Dictionary = {
		"move": INSTEAD.get(move, move), "attacker": 0, "defender": 1, "damage": 1, "power": POWER, "terrain": TERRAIN, "weather": 0,
		"friendship": FRIENDSHIPS.get(move, 0), "chance": int(move == BRICK_BREAK or move == CURSE and GHOST in _types_of(own)), "mons": [own, next, own, own],
	}
	for part: int in 1 + int(move in TWO_PARTS):
		var mon: Gen4BattleMon = view.mons[Gen4ContestView.PERFORMER]
		if part == 0 or move != SHADOW_FORCE:
			mon.hidden = false
		mon.centre = HOME + Vector2i(0, mon.picture_y)
		await Gen4MoveAnimation.play(view, what)
		what["chance"] += 1
	if move in CHANGING:
		view.put_mon(Gen4ContestView.PERFORMER, own)


func _types_of(mon: Dictionary) -> Array:
	return Gen4Mon.record(data, int(mon["species"]), int(mon.get("form", 0)))["types"]


# --- Hearts and voltage ----------------------------------------------------------------------------------------

func _appeal(cue: Dictionary) -> void: ## `ov17_02244C68`
	await _count(cue["who"], cue["place"], cue["from"], cue["to"])


func _count(who: int, place: int, from: int, to: int) -> void:
	for points: int in range(from + Gen4ContestActing.HEART, to + 1, Gen4ContestActing.HEART):
		stage.hearts(who, place, points)
		await wait(STEADY)


func _told_hearts(cue: Dictionary) -> void: ## `ov17_02245034`, `ov17_02245588`, `ov17_022459D4`
	await _say_effect(cue)
	await _appeal(cue)


func _effect(cue: Dictionary) -> void: ## `ov17_02244D98`
	await _told_hearts(cue)
	if cue["lowered"]:
		for judge: int in Gen4ContestActing.JUDGES:
			if stage.level_of(judge) > 0:
				stage.voltage(judge, stage.level_of(judge) * Gen4ContestActing.HEART - Gen4ContestActing.HEART)
				sound(&"SEQ_SE_DP_CON_001")
		await wait(STEADY)
	for place: int in cue["marks"]:
		stage.mark(place, cue["marks"][place])
		sound(&"SEQ_SE_DP_CON_004")
	await wait(3)


func _voltage(cue: Dictionary) -> void: ## `ov17_0224519C`
	var judge: int = cue["judge"]
	var was: int = cue["voltage_was"][judge]
	var now: int = cue["voltage"][judge]
	var those: Array[int] = cue["lines"]
	var full: bool = now >= Gen4ContestActing.FULL
	if now > was:
		var look: int = Gen4ContestActingStage.Look.FULL if full else Gen4ContestActingStage.Look.UP
		stage.star(judge, look as Gen4ContestActingStage.Look)
		await stage.hop(judge, look)
	if not those.is_empty():
		await say(lines.line(those[0], cue["words"]))
	if now > was:
		stage.clap(APPLAUSE, now)
	await wait(9)
	for level: int in range(was, now, signi(now - was) * Gen4ContestActing.HEART if now != was else 1):
		stage.voltage(judge, level + signi(now - was) * Gen4ContestActing.HEART)
		if now < was:
			sound(&"SEQ_SE_DP_CON_001")
		await until(stage.settled.bind(judge))
		await wait(STEADY)
	stage.blink(judge, full)
	for line: int in those.slice(1):
		await say(lines.line(line, cue["words"]))
	if full:
		await stage.fly_out(judge, cue["place"])
	await _appeal(cue)
	stage.hide_star()
	if full:
		stage.voltage(judge, 0)
	await until(_quiet)


func _impressed(cue: Dictionary) -> void: ## `ov17_022456E8`
	var group: Array = cue["group"]
	sound(HOP_SOUNDS[group.size() - 1])
	if group.size() <= HOPS_FOR.size():
		await stage.hop(cue["judge"], HOPS_FOR[group.size() - 1])
	for line: int in cue["lines"]:
		await say(lines.line(line, cue["words"], group))
	for member: Dictionary in group:
		await _count(member["who"], member["place"], member["from"], member["to"])
