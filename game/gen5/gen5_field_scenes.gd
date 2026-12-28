class_name Gen5FieldScenes
extends RefCounted
## The little scenes a script lets the map play; those over a still of it go to the page in a row `scene`, which ends [member shown].

const OVER_ALL: Array[StringName] = [&"cut_in", &"calls", &"fly_off", &"fly_down", &"fly_away", &"effect", &"face_up", &"face_away", &"power"] ## Seen over the land.
const BALL: int = 0x62 ## Among the things of the land.
const BALLS_AT: Array[Vector3] = [Vector3(-4, 14, -3), Vector3(4, 14, -3), Vector3(9, 14, 4), Vector3(4, 14, 8), Vector3(-4, 14, 8), Vector3(-9, 14, 4)]
const BALLS_REST: int = 10
const BALL_LAID: StringName = &"SEQ_SE_BOWA1"
const HEALED: StringName = &"SEQ_ME_ASA"
const HEALS := Vector3i(3, 5, 15) ## The kind of thing, how many squares away it may be, and frames from ball to ball.
const HONOURS := Vector3i(8, 5, 20)
const PC := Vector2i(4, 1)
const POKEMON: int = 3 ## Among the scenes over a picture: the one who uses a move,
const FLIGHTS: Dictionary[StringName, Array] = {&"black": [Vector2i(11, 12), Vector2i(18, 19)], &"black2": [Vector2i(11, 12), Vector2i(31, 32)]} ## up and down, of a boy and a girl,
const ALDERS: Dictionary[StringName, int] = {&"black": 17, &"black2": 30} ## somebody else's,
const ABRUPT: int = 115 ## and one that begins without a fade.
enum Screen { LIGHTS_UP, GLOWS, GOES_OUT }
const PC_ON: StringName = &"SEQ_SE_PC_ON"
const PC_LOGIN: StringName = &"SEQ_SE_PC_LOGIN"
const PC_LOGOFF: StringName = &"SEQ_SE_PC_LOGOFF"
const DIVES: StringName = &"SEQ_SE_FLD_123"
const RAISES: int = 0x80 ## `FieldPlayer_SetSpecialSequence`: the player holds up the ball of whoever is to act,
const RAISED: int = 0xA2
const LOWERS: int = 8
const SCENTED: StringName = &"SEQ_SE_FLD_18"
const SCENT := Vector2i(8, 3) ## How thick it gets, in sixteenths, and frames to each.
const FACE_FRAMES: int = 30 ## Until N is there,
const FACE_LEAVES: int = -8 ## and how fast the picture goes to black for good.
const POWER: StringName = &"SEQ_SE_W295_01"
const POWER_FADES: Array[Vector3i] = [Vector3i(10, 16, 4), Vector3i(16, 0, 8)]
const SINK := Vector2i(-64 * Gen4Object.UNIT, 40)
const SINK_WAIT: int = 8
const RISE_WAIT: int = 24
const MURK := Vector2i(0x7F0F, 26) ## Where the water's fog begins when one runs out of breath, and frames until then.
const RISE_SPINS: Array[Vector2i] = [Vector2i(20, 3), Vector2i(12, 3)] ## When one runs out of breath: frames and turns.

var shown: bool = false
var scent: int = 0 ## Sixteenths of the picture that a sweet scent fills.
var face: int = -1 ## The place before which N fills the picture ([Gen5CloseUp]),
var face_seen: int = 0 ## how many sixteenths of him are there,
var speaks: bool = false ## and whether the next text is his.
var _field: Gen5Field
var _going: int = 0


func _init(field: Gen5Field) -> void:
	_field = field


func busy() -> bool:
	return _going > 0


func start(scene: StringName, how: Dictionary) -> void:
	_going += 1
	if scene in OVER_ALL:
		await _play_over(scene, how)
	else:
		await _play_there(scene, how)
	_going -= 1


func _play_over(scene: StringName, how: Dictionary) -> void:
	match scene:
		&"cut_in":
			await _over(POKEMON, {"mon": _field.state.party[how.slot]})
		&"calls":
			await _call_on(how.slot)
		&"fly_off":
			await _over(_flight().x, {}, _field.player.body)
		&"fly_down":
			await _land()
		&"fly_away":
			await _over(ALDERS[_field.family], {}, how.who)
			_field.crowd.remove(how.who)
		&"effect":
			await _over(how.number)
		&"face_up":
			await _face_up(how.kind)
		&"face_away":
			await _face_away(how.black)
		&"power":
			await _flash()


func _play_there(scene: StringName, how: Dictionary) -> void:
	match scene:
		&"heal":
			await _heal(how.balls)
		&"hall_of_fame":
			await _honour()
		&"pc_open":
			await _turn_on()
		&"pc_idle":
			_field.props.play(_near(PC), Screen.GLOWS, Gen5FieldProps.Play.LOOP)
		&"pc_close":
			await _turn_off(how.quiet)
		&"surf":
			await _field.mount.get_on()
		&"waterfall":
			await _field.mount.take_fall()
		&"cut":
			_fell()
		&"dive":
			await _dive()
		&"surface":
			await _surface(how.forced)
		&"scent":
			await _spread()


func _face_up(kind: int) -> void: ## `EventFaceUpStart_Callback`
	await _fade(Gen5FieldFade.MAIN_BLACK, 0, Gen5FieldFade.FULL, 0)
	face = kind
	face_seen = 0
	speaks = true
	await _fade(Gen5FieldFade.MAIN_BLACK, Gen5FieldFade.FULL, 0, 0)
	for frame: int in range(1, FACE_FRAMES + 1):
		await _field.go_on(1)
		face_seen = frame * Gen5FieldFade.FULL / FACE_FRAMES


func _face_away(black: bool) -> void: ## `EventFaceUpEnd_Callback`
	await _fade(Gen5FieldFade.BLACK if black else Gen5FieldFade.MAIN_BLACK, 0, Gen5FieldFade.FULL, FACE_LEAVES if black else 0)
	face = -1
	if not black:
		await _fade(Gen5FieldFade.MAIN_BLACK, Gen5FieldFade.FULL, 0, 0)


func _flash() -> void: ## `EventPassPowerFlash_Callback`
	_field.sound(POWER)
	for fade: Vector3i in POWER_FADES:
		await _fade(Gen5FieldFade.MAIN_WHITE, fade.x, fade.y, fade.z)


func _call_on(slot: int) -> void:
	_field.player.special(RAISES)
	await _field.mount.act(RAISED)
	await _over(POKEMON, {"mon": _field.state.party[slot]})
	_field.player.special(LOWERS)


func _spread() -> void: ## `EventSweetScent_FadeMain`
	_field.sound(SCENTED)
	for way: int in [1, -1]:
		for level: int in SCENT.x:
			await _field.go_on(SCENT.y)
			scent += way


func _flight() -> Vector2i:
	return FLIGHTS[_field.family][int(_field.state.gender)]


func _over(number: int, how: Dictionary = {}, leaves: Gen5Actor = null) -> void: ## `EventFieldEffect_Callback`
	if number != ABRUPT:
		await _fade(Gen5FieldFade.MAIN_WHITE, 0, Gen5FieldFade.FULL, Gen5FieldFade.QUICK)
	if leaves != null:
		leaves.hidden = true
	await _show(number, how)
	await _fade(Gen5FieldFade.MAIN_WHITE, Gen5FieldFade.FULL, 0, Gen5FieldFade.QUICK)
	await _shown_out()


func _land() -> void:
	await _show(_flight().y, {})
	await _fade(Gen5FieldFade.BLACK, Gen5FieldFade.FULL, 0, 0)
	await _shown_out()


func _show(number: int, how: Dictionary) -> void:
	_field.put({"kind": "scene", "number": number}.merged(how))
	await _field.go_on(1)


func _shown_out() -> void:
	while shown:
		await _field.passed


func _fade(screens: int, from: int, to: int, slowness: int) -> void:
	_field.fade_screens(screens, from, to, slowness)
	while _field.fades.running():
		await _field.passed


func _near(thing: Vector2i) -> int:
	return _field.props.around(thing.x, _field.player.body.position, thing.y)


func _heal(balls: int) -> void: ## `EventPokemonCenterHeal_Callback`
	var machine: int = _near(Vector2i(HEALS.x, HEALS.y))
	var laid: Array[int] = await _lay(machine, balls, HEALS.z)
	for ball: int in laid:
		_field.props.play(ball, 0)
	_field.props.play(machine, 0)
	_field.put({"kind": "fanfare", "id": HEALED})
	await _field.go_on(1)
	while _field.sounds(&"fanfare") or laid.any(_field.props.playing):
		await _field.passed
	laid.map(_field.props.release)


func _honour() -> void: ## `EventHallOfFameMachine_Callback`; its balls stay.
	var team: Array = _field.state.party.filter(func(mon: Dictionary) -> bool: return not bool(mon["egg"]))
	var machine: int = _near(Vector2i(HONOURS.x, HONOURS.y))
	for ball: int in await _lay(machine, team.size(), HONOURS.z):
		_field.props.play(ball, 0, Gen5FieldProps.Play.LOOP)
	_field.props.play(machine, 0)
	await _field.go_on(1)
	while _field.props.playing(machine):
		await _field.passed


func _lay(machine: int, balls: int, every: int) -> Array[int]:
	var out: Array[int] = []
	for index: int in mini(balls, BALLS_AT.size()):
		await _field.go_on(every if index > 0 else 0)
		if machine != Gen5FieldProps.NONE:
			out.append(_field.props.create(BALL, _field.props.held[machine].at + BALLS_AT[index]))
		_field.sound(BALL_LAID)
	await _field.go_on(1 + BALLS_REST)
	return out


func _turn_on() -> void: ## `pcEntrySound`
	_field.sound(PC_ON)
	_field.props.play(_near(PC), Screen.LIGHTS_UP)
	await _heard_out()
	_field.sound(PC_LOGIN)
	_field.props.play(_near(PC), Screen.GLOWS, Gen5FieldProps.Play.LOOP)
	await _field.go_on(1)


func _turn_off(quiet: bool) -> void: ## `pcLogOffSound`
	_field.props.play(_near(PC), Screen.GOES_OUT)
	if not quiet:
		_field.sound(PC_LOGOFF)
		await _heard_out()


func _heard_out() -> void:
	await _field.go_on(1)
	while _field.sounds(&"effect"):
		await _field.passed


func _fell() -> void: ## `FieldEffectCut_Start`
	_field.put({"kind": "field_effect", "effect": "cut", "object": _field.player.body})


func _dive() -> void: ## `EventDiveIn_Callback`
	_sink()
	await _field.go_on(SINK_WAIT)
	_field.sound(DIVES)
	await _heard_out()
	_field.player.change(Gen5FieldPlayer.Form.DIVE)
	await _field.changes.dive()
	await _field.mount.act(Gen4ObjectAction.WALK + _field.player.body.facing)


func _sink() -> void:
	var body: Gen5Actor = _field.player.body
	var here: int = _field.zone
	for frame: int in SINK.y:
		if _field.zone != here:
			break
		body.jump.y = SINK.x * (frame + 1) / SINK.y
		await _field.passed
	body.jump.y = 0


func _surface(forced: bool) -> void: ## `EventDiveOut_Callback`
	_field.sound(DIVES)
	if forced:
		_spin()
		var haze: Dictionary = Gen5ZoneWeather.fog(_field)
		if _field.puzzle != null and not haze.is_empty():
			_field.puzzle.fog(MURK.y, MURK.x, haze.slope)
	await _field.go_on(RISE_WAIT)
	_field.player.change(Gen5FieldPlayer.Form.SURF)
	await _field.changes.surface()


func _spin() -> void:
	for turns: Vector2i in RISE_SPINS:
		await _field.travel.spin(_field.player.body, turns.x, turns.y, int(turns == RISE_SPINS[0]))
