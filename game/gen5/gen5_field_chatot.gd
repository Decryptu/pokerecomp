class_name Gen5FieldChatot
extends RefCounted
## Chatter in the field: a second of what the player says becomes the Chatot's cry (`event_chatot.c`).

enum Line { AGAIN, NOW, LEARNT, FAILED, READY = 6 }

const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 88, Gen5Layout.SECOND: 108}
const WARMS_UP: int = 91 ## Steps until the microphone may be used.
const HUSH: int = 6
const BACK: int = 30 ## Frames, of which a step takes two.
const HOPS: int = 2
const HOP: Array[int] = [3, 2, 1, 0, -1, -2, -3]
const EFFECTS_BY: Array[int] = [100, 500, 700] ## The bytes that decide what Chatter does in battle.
const CONFUSES_BELOW: int = 100
const LOUD := Vector2i(150, 255)

var microphone := NdsMicrophone.new()
var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


static func effect(state: Gen4State) -> int: ## `ChatotVoice_GetChatterEffect`
	var kept: PackedByteArray = Marshalls.base64_to_raw(String(state.extra.get(Gen4ChatotCry.KEY, "")))
	if kept.size() != Gen4ChatotCry.SIZE:
		return 0
	var mixed: int = EFFECTS_BY.reduce(func(sum: int, at: int) -> int: return sum ^ kept[at], 0)
	return 1 if mixed < CONFUSES_BELOW else 2 if mixed >= LOUD.x and mixed <= LOUD.y else 0


func record(slot: int) -> void: ## `EventChatotRecord_Main`
	var mon: Dictionary = _field.state.party[slot]
	_field.crowd.set_paused(true)
	_field.put({"kind": "portrait", "mon": mon})
	if not _field.state.extra.has(Gen4ChatotCry.KEY) or await _asks_again():
		await _listen(mon)
	_field.put({"kind": "close_portrait"})
	_field.put({"kind": "close_window", "window": &"system"})
	_field.crowd.set_paused(false)


func _asks_again() -> bool:
	await _say(Line.AGAIN)
	return int(await _field.ask({"kind": "yes_no"})) == 0


func _listen(mon: Dictionary) -> void:
	await _say(Line.READY)
	_field.put({"kind": "waiting_icon", "on": true})
	await _field.go_on(WARMS_UP)
	_field.put({"kind": "waiting_icon", "on": false})
	_field.put({"kind": "push_music", "id": 0, "frames": HUSH})
	await _say(Line.NOW)
	var worked: bool = await _hear()
	_field.put({"kind": "pop_music", "in": BACK})
	await _field.go_on(BACK / 2)
	if not worked:
		await _say(Line.FAILED, mon)
		return
	for step: int in HOPS * HOP.size():
		_field.put({"kind": "portrait", "lift": HOP[step % HOP.size()]})
		await _field.go_on(1)
	await _say(Line.LEARNT, mon)
	_field.put({"kind": "cry", "species": Gen4ChatotCry.SPECIES, "form": 0, "chatter": true})
	await _field.go_on(1)
	while _field.sounds(&"cry"):
		await _field.go_on(1)


func _hear() -> bool: ## Whether there was a microphone; the system may ask the player first.
	microphone.listen(Gen4ChatotCry.RATE, Gen4ChatotCry.SIZE * 2)
	while microphone.state == NdsMicrophone.State.ASKING:
		await _field.go_on(1)
	if microphone.state != NdsMicrophone.State.OPEN:
		return false
	while microphone.state == NdsMicrophone.State.OPEN:
		await _field.go_on(1)
	Gen4ChatotCry.store(_field.state, microphone.heard)
	return true


func _say(line: Line, mon: Dictionary = {}) -> void:
	var text: String = _field.data.gen4_text(TEXTS[_field.family])[line]
	if not mon.is_empty():
		text = Gen4Text.filled(text, {0: str(mon.nickname)})
	await _field.ask({"kind": "say", "window": &"system", "text": text})
