class_name Gen5EffectSounds
extends RefCounted

## The sounds and cries of a battle's animations, on five players of their own, and how they slide from
## one side, pitch or volume to another (`BattleViewEffectVM_CommandPlaySE` and what follows it).

enum Pan { LEFT, RIGHT, MIDDLE }
enum Slide { PITCH, VOLUME, PAN }
const PLAYERS: int = 5 ## And that number for the sound's own player, or for all of them.
const SIDES: Array[int] = [-128, 127]
const AS_IT_IS: int = -0x80000000 ## A cry's speed: lower when hurt.
const HURT: int = -0xA00
const PANS: Array[Array] = [[20, 107], [12, 115, 28, 99], [0, 127, 20, 107, 40, 87], [12, 115, 28, 99, 20, 107]] ## Cries', by style, of 128.
const MIDDLE: int = 64
const NAMES: Array[StringName] = [&"pitch", &"volume", &"pan"]
const CRY_HUSH: int = 10

var played: bool = false
var _machine: Gen5EffectMachine
var _late: Array[Array] = [] ## `[ticks, what to do]`, of sounds that wait,
var _late_cries: Array[Array] = [] ## and of cries.
var _slides: Array[Dictionary] = []
var _last: Array[int] = [-1, -1, -1, -1, -1, -1] ## What each player plays.
var _hushed: bool = false ## The music, for a cry.


func _init(machine: Gen5EffectMachine) -> void:
	_machine = machine


func play(with: PackedInt32Array) -> void:
	played = true
	var row: Dictionary = {"kind": "sound", "id": with[0], "player": with[1] if with[1] < PLAYERS else -1, "pan": _pan(with[2]), "pitch": with[4], "volume": with[5]}
	if with[6] != 0:
		row["mod_depth"] = mini(with[6], 255)
		row["mod_speed"] = mini(with[7], 255)
	if with[3] == 0:
		_put(with[1], row)
	else:
		_late.append([with[3], _put.bind(with[1], row)])


func _put(player: int, row: Dictionary) -> void:
	_last[clampi(player, 0, PLAYERS)] = row["id"]
	_machine.view.page.sounds.append(row)


func _pan(side: int) -> int:
	if side == Pan.MIDDLE:
		return 0
	return SIDES[(side if side <= Pan.RIGHT else _machine.targets.one(side)) & 1]


func stop(with: PackedInt32Array) -> void:
	if with[0] >= PLAYERS:
		_machine.view.page.sounds.append({"kind": "stop_sounds"})
	elif _last[with[0]] >= 0:
		_machine.view.page.sounds.append({"kind": "stop_sound", "id": _last[with[0]], "player": with[0]})


func pan(with: PackedInt32Array) -> void:
	_slide(with[0], with[1], Slide.PAN, SIDES[_machine.targets.one(with[2]) & 1], SIDES[_machine.targets.one(with[3]) & 1], with.slice(4))


func slide(with: PackedInt32Array) -> void:
	_slide(with[0], with[1], with[2] as Slide, with[3], with[4], with.slice(5))


func _slide(player: int, swings: int, what: Slide, from: int, to: int, timing: PackedInt32Array) -> void: ## [param timing]: delay, ticks, wait, count.
	_slides.append({"player": player, "what": what, "value": from * NdsFixed.ONE, "ends": Vector2i(from, to), "pace": NdsFixed.over((to - from) * NdsFixed.ONE, maxi(timing[1], 1) * NdsFixed.ONE),
		"delay": timing[0], "ticks": timing[1], "left": timing[1], "every": timing[2], "wait": 0, "count": maxi(timing[3], 1) * 2 if swings else 0})


func _step_slide(slide_on: Dictionary) -> bool: ## Whether it goes on.
	if slide_on["delay"] > 0:
		slide_on["delay"] -= 1
		return true
	if slide_on["wait"] > 0:
		slide_on["wait"] -= 1
		return true
	slide_on["wait"] = slide_on["every"]
	var ends: Vector2i = slide_on["ends"]
	var goal: int = ends.x if int(slide_on["count"]) & 1 else ends.y
	var value: int = int(slide_on["value"]) + int(slide_on["pace"]) >> NdsFixed.SHIFT
	value = maxi(value, goal) if int(slide_on["pace"]) < 0 else mini(value, goal)
	slide_on["value"] = value * NdsFixed.ONE + (int(slide_on["value"]) + int(slide_on["pace"]) & 0xFFF if value != goal else 0)
	var player: int = slide_on["player"]
	if _last[clampi(player, 0, PLAYERS)] >= 0:
		_machine.view.page.sounds.append({"kind": "adjust_sound", "id": _last[clampi(player, 0, PLAYERS)], "player": player, NAMES[slide_on["what"]]: value})
	if slide_on["left"] > 0:
		slide_on["left"] -= 1
		return true
	slide_on["left"] = slide_on["ticks"]
	slide_on["count"] -= 1
	slide_on["pace"] = -int(slide_on["pace"])
	return slide_on["count"] > 0


func cry(with: PackedInt32Array) -> void:
	for position: int in _machine.targets.several(with[0]):
		if with[6] == 0:
			_cry(position, with)
		else:
			_late_cries.append([with[6], _cry.bind(position, with)])


func _cry(position: int, with: PackedInt32Array) -> void:
	var view: Gen5BattleView = _machine.view
	var facts: Dictionary = view.facts[position]
	if facts.is_empty():
		return
	var pans: Array = PANS[0] if position < Gen5EffectTargets.PAIRED else PANS[view.arena.style]
	var speed: int = with[1]
	if speed == AS_IT_IS:
		speed = HURT if facts.get("hurt", false) else 0
	view.page.sounds.append({"kind": "cry", "species": facts["species"], "form": facts.get("form", 0), "pan": (int(pans[position % 2 if position < 2 else position - 2]) - MIDDLE) * 2,
		"speed": speed, "volume": with[2], "chorus_volume": with[3], "chorus_speed": with[4], "reverse": with[5] != 0})
	if not _hushed:
		_hushed = true
		view.hush(Gen5EffectMachine.LOUD, Gen5EffectMachine.HUSHED, CRY_HUSH)


func tick() -> void:
	for waiting: Array[Array] in [_late, _late_cries] as Array[Array]:
		for index: int in range(waiting.size() - 1, -1, -1):
			waiting[index][0] -= 1
			if waiting[index][0] <= 0:
				(waiting[index][1] as Callable).call()
				waiting.remove_at(index)
	_slides = _slides.filter(_step_slide)
	if _hushed and _late_cries.is_empty() and not _machine.view.page.playing(&"cry"):
		_hushed = false
		if not _machine.is_move:
			_machine.view.hush(Gen5EffectMachine.HUSHED, Gen5EffectMachine.LOUD, CRY_HUSH)


func quiet(player: int = PLAYERS) -> bool: ## Whether nothing more is to be heard of [param player], or of any.
	if not _late.is_empty() or not _slides.is_empty():
		return false
	if player >= PLAYERS:
		return not _machine.view.page.playing(&"effect")
	return not _machine.view.sounding(_last[player])


func cried() -> bool:
	return _late_cries.is_empty() and not _machine.view.page.playing(&"cry")


func end() -> void: ## What waits is heard no more.
	_late.clear()
	_late_cries.clear()
	_slides.clear()
	if played:
		_machine.view.page.sounds.append({"kind": "stop_sounds"})
	played = false


func forget() -> void:
	_late.clear()
	_late_cries.clear()
	_slides.clear()
