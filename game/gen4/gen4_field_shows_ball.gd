class_name Gen4FieldShowsBall
extends RefCounted

## The ball a following Pokémon shrinks into and bursts out of (`overlay_01_022031C0.s`). The field hides and
## shows the Pokémon itself.

const AT := Vector3(0.0, 0.0, 6.0)
const ARCHIVE: StringName = &"fldeff"
const RISE: Array[int] = [131, 167, 165] ## The model and its two animations, HeartGold's.
const CHANGE: Array[int] = [132, 168, 166]
const CLOSED: int = 2 ## Frames.
const SHRINKS: int = 4 ## The last of these frames shows the ball.
const LEFT: int = 4 ## The ball stays, once the Pokémon is in it.
const LEFT_SLOWLY: int = 16 ## At a nurse's desk.
const LEANS: Array[Vector3] = [Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, 1.0), Vector3(-10.0, 0.0, 0.0), Vector3(10.0, 0.0, 0.0)] ## How far one that fills more than its square moves while it shrinks, by the way it faces.

var _shows: Gen4FieldShows


func _init(shows: Gen4FieldShows) -> void:
	_shows = shows


func let_out(who: Gen4Object) -> void: ## `ov01_022033E4`
	var at: Vector3 = Vector3(who.position) / Gen4MapViewPerson.UNITS + AT
	var ball: Gen4MapViewEffect = _put(Gen4MapViewEffect.Kind.BALL, at)
	await _shows.wait(CLOSED)
	ball.drop()
	await _burst(at)


func burst(who: Gen4Object) -> void: ## `ov01_022034F8`: what a Pokémon that has done its part leaves.
	await _burst(Vector3(who.position) / Gen4MapViewPerson.UNITS + AT)


func _burst(at: Vector3) -> void:
	var sparks: Gen4MapViewEffect = _put(Gen4MapViewEffect.Kind.BURST, at)
	while sparks.step():
		await _shows.ticked
	sparks.drop()


func take_off(who: Gen4Object) -> void: ## `ov02_0224B784`: it is off before anyone sees it rise.
	await _whirl(who, RISE)


func change(who: Gen4Object) -> void: ## `ov01_022052C4`: over a Pokémon that takes another form.
	await _whirl(who, CHANGE)


func _whirl(who: Gen4Object, members: Array[int]) -> void:
	var view: Gen4MapView = _shows.page.view
	var file: PackedByteArray = view.files.member(ARCHIVE, members[0])
	var animations: Array[PackedByteArray] = [view.files.member(ARCHIVE, members[1]), view.files.member(ARCHIVE, members[2])]
	var atlas: NdsModelAtlas = view.effects_atlas()
	var gust := Gen4MapViewBurst.new(view, NdsModel.parse(file), atlas.add_set(NdsTexture.open(file)), animations, 1, atlas)
	gust.position = Vector3(who.position) / Gen4MapViewPerson.UNITS
	while gust.step():
		await _shows.ticked
	gust.drop()


func call_back(who: Gen4Object, white: int) -> void: ## `ov01_02203654`, `ov01_02203890`
	var person: Gen4MapViewPerson = _shows.page.people.person_of(who)
	if person == null:
		return
	var at: Vector3 = person.stand() + AT
	var lean: Vector3 = LEANS[who.facing] if who.data[1] >> 8 & 15 != 0 else Vector3.ZERO
	person.sprite.white = white
	for frame: int in range(1, SHRINKS):
		person.sprite.stretch(Vector2.ONE / frame)
		person.seat = lean * frame / SHRINKS
		await _shows.ticked
	var ball: Gen4MapViewEffect = _put(Gen4MapViewEffect.Kind.BALL, at)
	await _shows.wait(LEFT if white > 0 else LEFT_SLOWLY)
	ball.drop()
	if not person.gone:
		person.seat = Vector3.ZERO
		person.sprite.white = 0
		person.sprite.stretch(Vector2.ONE)


func _put(kind: Gen4MapViewEffect.Kind, at: Vector3) -> Gen4MapViewEffect:
	return Gen4MapViewEffect.new(_shows.page.view, kind, at)
