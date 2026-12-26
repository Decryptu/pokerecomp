class_name Gen4UndergroundTrapShow
extends RefCounted
## What a trap stepped on in the Underground puts on the screen (`underground/traps.c`): its name in a flash of light,
## and for many of them something that keeps the player there until the pen or a breath has taken it away. No device's
## microphone is listened to: the pen held on the screen, or A, is a breath as strong as the console knows.

enum Line { NAME = 70, BLOW = 76, TOUCH = 77 }

const FLASH: int = 10 ## Sixteenths towards white, from the first of these frames until the second.
const FLASHES := Vector2i(2, 4)
const READ: int = 30 ## Frames that the name is there, after so many to get the trap ready.
const READY: int = 6
const READY_SOONER: Dictionary[int, int] = {
	Gen4UndergroundTraps.Trap.HOLE: 5, Gen4UndergroundTraps.Trap.PIT: 5, Gen4UndergroundTraps.Trap.REVERSE: 0, Gen4UndergroundTraps.Trap.CONFUSE: 0,
	Gen4UndergroundTraps.Trap.SMOKE: 4, Gen4UndergroundTraps.Trap.BIG_SMOKE: 4,
}
const READY_TO_CARRY: int = 4
const TOLD: int = 60 ## Frames that what to do is told.
const BREATH: int = 127
const SMOKES: Array[int] = [Gen4UndergroundTraps.Trap.SMOKE, Gen4UndergroundTraps.Trap.BIG_SMOKE]
const ROCKS: Array[int] = [Gen4UndergroundTraps.Trap.ROCK, Gen4UndergroundTraps.Trap.ROCKFALL]
const BUBBLES: Array[int] = [Gen4UndergroundTraps.Trap.FOAM, Gen4UndergroundTraps.Trap.BUBBLE]
const LEAVES: Array[int] = [Gen4UndergroundTraps.Trap.LEAF, Gen4UndergroundTraps.Trap.FLOWER]
const FLAMES: Array[int] = [Gen4UndergroundTraps.Trap.EMBER, Gen4UndergroundTraps.Trap.FIRE]

var _shows: Gen4FieldShows
var _page: Gen4FieldPage
var _trap: int
var _with: Array ## Models that the flash shows.


func _init(shows: Gen4FieldShows, row: Dictionary) -> void:
	_shows = shows
	_page = shows.page
	_trap = row["trap"]
	_with = row["with"]


static func breath(pad: Gen4Pad) -> int:
	return BREATH if pad.touch != Gen4Pad.NO_TOUCH or PokeButton.A in pad.held else 0


func _text(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Underground.text(_page.data, Gen4Underground.Text.COMMON, entry, slots)


func play() -> void:
	var name: String = Gen4Underground.text(_page.data, Gen4Underground.Text.TRAPS, _trap)
	_page.talk.say(_text(Line.NAME, {0: name}), {"instant": true})
	var ready: int = READY_SOONER.get(_trap, READY if _trap > Gen4UndergroundTraps.Trap.HURL_LEFT else READY_TO_CARRY)
	for frame: int in ready + READ:
		if frame == FLASHES.x or frame == FLASHES.y:
			_page.top.scene_light = FLASH if frame == FLASHES.x else 0
		if frame == FLASHES.x:
			for row: Dictionary in _with:
				_page.effects.take(row)
		elif frame == FLASHES.x + 1:
			_page.effects.take({"kind": "model_set", "tag": Gen4UndergroundTraps.Tag.MARK, "at": Gen4UndergroundTraps.MARK_AT})
		await _shows.ticked
	var mess: RefCounted = _mess()
	_dim(Gen4UndergroundTraps.DIMMED)
	if mess != null:
		_page.talk.say(_text(Line.BLOW if _trap in LEAVES or _trap in FLAMES else Line.TOUCH), {"instant": true})
		await _clear(mess)
	_page.talk.close_box()
	if mess == null:
		await _shows.ticked
	_dim(0)


func _mess() -> RefCounted: ## What is in the player's way: its `step`, given the pad, answers whether it is gone.
	if _trap in SMOKES:
		return Gen4UndergroundSmoke.new(_page, _trap)
	if _trap in ROCKS:
		return Gen4UndergroundBoulder.new(_page, _trap)
	if _trap in BUBBLES:
		return Gen4UndergroundBubbles.new(_page, _trap)
	if _trap in LEAVES:
		return Gen4UndergroundLeaves.new(_page, _trap)
	return Gen4UndergroundFlame.new(_page, _trap) if _trap in FLAMES else null


func _dim(to: int) -> void: ## The map alone, or all of the screen.
	if _trap in SMOKES or _trap in LEAVES:
		_page.top.scene_light = to
	elif _trap >= Gen4UndergroundTraps.Trap.ALERT and _trap <= Gen4UndergroundTraps.Trap.LAST_ALERT or _trap in BUBBLES or _trap in FLAMES:
		_page.top.brightness = to


func _clear(mess: RefCounted) -> void:
	var text: Gen4Layer = _page.top.layer(Gen4Talk.LAYER)
	var plane: int = text.z_index
	_page.top.set_priority(Gen4Talk.LAYER, 0)
	var told: int = TOLD
	await _shows.ticked
	while not mess.call(&"step", _page.field.pad):
		told -= 1
		if told == 0:
			_page.talk.close_box()
		await _shows.ticked
	mess.call(&"clear")
	text.z_index = plane
