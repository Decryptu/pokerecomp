class_name Gen4RecordMixPage
extends Gen4LinkGroupPage ## Record mixing for two (`ov59_021D0D80.c`, HeartGold's `overlay_73.s`): what is exchanged is in both saves before the page says so.

const TEXTS: Dictionary[StringName, int] = {&"diamond": 482, &"platinum": 533, &"heartgold": 422}
const PULSE: Array[Vector2i] = [Vector2i(8, 2), Vector2i(8, 3), Vector2i(8, 4), Vector2i(24, 0)] ## How many frames, and the colours' row.
const HUM: StringName = &"SEQ_SE_DP_F209"
const MIXING: int = 150
const CANCELED_FOR: int = 45
const PHOTOS: int = 11
const SCORES: Dictionary[StringName, int] = {&"diamond": 20, &"platinum": 20, &"heartgold": 19}

var store: Callable
var _mixing: bool = false
var _pulse := Vector2i.ZERO ## Which of [constant PULSE], and its frames.
var _angle: int = 0


func _init(game_data: GameData, game_state: Gen4State, other: Gen4Peer, writer: Callable) -> void:
	var family: StringName = Gen4Layout.family(game_data.id)
	super(game_data, game_state, other, TEXTS[family], &"record", family == &"heartgold")
	store = writer
	_told = &"mixed"
	_linger = CANCELED_FOR


func step(pad: Gen4Pad) -> void:
	super(pad)
	if _mixing:
		_glow()


func _go_ahead() -> bool:
	_entitle(Entry.UNDER_WAY)
	_sprites[0].play(Machine.WORKS)
	_mixing = true
	sound(HUM)
	await _tell(Entry.MIXING)
	await _wait(MIXING)
	var done: bool = exchange(data, state, peer, store)
	_mixing = false
	sounds.append({"kind": "stop_sound", "id": HUM})
	_sprites[0].play(Machine.WAITS)
	if done:
		await _tell(Entry.MIXED)
		await _wait(LINGER)
	return done


static func exchange(data: GameData, state: Gen4State, peer: Gen4Peer, store: Callable) -> bool: ## False when a save could not be written: then nothing happened.
	return peer.settle(state, store, func() -> void:
		for one: Gen4State in [state, peer.state]:
			Gen4RecordGroups.new(one)
		var own: Gen4State = Gen4State.from_dict(state.to_dict())
		_receive(data, state, peer.state)
		_receive(peer.data, peer.state, own))


static func _receive(data: GameData, state: Gen4State, from: Gen4State) -> void: ## `ov59_021D313C`
	var family: StringName = Gen4Layout.family(data.id)
	Gen4RecordGroups.new(state).receive(Gen4RecordGroups.new(from))
	if family != &"heartgold":
		_receive_photo(state, from)
		Gen4Television.new(state).receive(Gen4Television.new(from))
	Gen4Rankings.receive(state, Gen4Rankings.entries(from))
	Gen4Journal.join(state, Gen4Journal.Meeting.MIXED_RECORDS)
	Gen4FieldRecords.score(state, family, SCORES[family])


static func _receive_photo(state: Gen4State, from: Gen4State) -> void: ## `ImageClips_AddReceivedDressUpPhotos`: after the player's own.
	var sent: Array = from.extra.get("dress_up_photos", [])
	var kept: Array = state.extra.get("dress_up_photos", [])
	if sent.is_empty() or (sent[0] as Dictionary).is_empty() or sent[0] in kept:
		return
	kept = (kept.slice(0, 1) if not kept.is_empty() else [{}]) + [sent[0].duplicate(true)] + kept.slice(1)
	state.extra["dress_up_photos"] = kept.slice(0, PHOTOS)


func _glow() -> void: ## `ov59_021D109C`, twice a step.
	for frame: int in 2:
		_pulse.y += 1
		if _pulse.y > PULSE[_pulse.x].x + 1:
			_pulse = Vector2i((_pulse.x + 1) % PULSE.size(), 0)
			_board.sprite_colours.load(files, _archive, (JOHTO_MEMBERS if _johto else MEMBERS)["sprite_colours"], 0, 1, PULSE[_pulse.x].y)
		_angle = _angle + 10 if _angle < 360 else 0
	for row: int in 2:
		_board.sprite_colours.set_colour(row * Gen4Palette.ROW + 5, Gen4Palette.colour_of(29 | 15 + int(sin(deg_to_rad(_angle)) * 10) << 5))
