class_name Gen4TransitionChampion
extends Gen4TransitionEffect

## The Elite Four and the Champion of Platinum (`EncounterEffect_EliteFourChampion`) and HeartGold
## (`ov115_0225F978`): the field stands still in the dark while the player and the trainer come in
## from either side, sparks between them.

const FIRST: Dictionary[StringName, int] = {&"platinum": 20, &"heartgold": 29} ## `ENCEFF_CUTIN_ELITE_FOUR_AARON`, and Will.
const COUNT: int = 5 ## The Champion is the last.
const PLAYERS: Dictionary[StringName, int] = {&"platinum": 147, &"heartgold": 207} ## The boy, then the girl; palette, tiles, cells and animations.
const PORTRAITS: Dictionary[StringName, int] = {&"platinum": 87, &"heartgold": 131}
const PORTRAIT_FILES: int = 4
const STRIPS: Dictionary[StringName, Array] = {&"platinum": [39, 43, 44, 45, 46], &"heartgold": [47, 51, 52, 53, 54]} ## The palettes; the rest follows the first of them.
const STRIP_COLOURS: int = 12
const SPARKS: Dictionary[StringName, int] = {&"platinum": 107, &"heartgold": 151} ## As the two meet, and then those after the flash.
const PLAYER_ROW: int = 0
const FOE_ROW: int = 1
const VERSUS_ROW: int = 2
const STRIP_ROW: int = 4
const DIM: int = 14
const HEIGHT: float = 92.0
const TREMBLES: Array[int] = [32, 32, 32, 32, 9] ## `facePanFrames`

var _player: Gen4Sprite
var _foe: Gen4Sprite
var _strips: Array[Gen4Sprite] = []
var _middles: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _versus: Gen4TransitionVersus
var _name: Gen4Window
var _stage: Gen4Stage
var _sparks: NdsParticles
var _shown: NdsParticleView


static func has(of_family: StringName, kind: int) -> bool:
	return FIRST.has(of_family) and kind >= FIRST[of_family] and kind < FIRST[of_family] + COUNT


func play(kind: int) -> void:
	leaves = WHITE
	leaves_below = WHITE
	var who: Dictionary = foe()
	var girl: int = int(battle.get("player_gender", 0))
	var number: int = kind - FIRST[family]
	var own: int = PLAYERS[family] + girl * PORTRAIT_FILES
	var other: int = PORTRAITS[family] + number * PORTRAIT_FILES
	_cast(own, other, number)
	await ticked
	portray(PLAYER_ROW, own, 1 - girl, DIM) # The other one's colours in Platinum, until the flash.
	portray(FOE_ROW, other, who["class"], DIM)
	lens.keep()
	await ticked
	_darken()
	await after_flash(WHITE, WHITE, 1)
	await ticked
	_scatter(SPARKS[family])
	_step_stage()
	await ticked
	_name = label(who["name"], Vector2(168.0, 104.0), Vector2i(11, 2))
	await _come_in()
	await ticked
	while not (_versus.step() and _sparks.emitters.is_empty()):
		await ticked
	await light(0, WHITE, 3)
	portray(PLAYER_ROW, own, girl, 0)
	portray(FOE_ROW, other, who["class"], 0)
	for strip: Gen4Sprite in _strips:
		animate(strip, Gen4Sprite.SPEED)
	_scatter(SPARKS[family] + 1)
	await ticked
	_emit(4)
	_stage.z_index = Gen4Surface.plane(1, 0)
	await light(WHITE, 0, 6)
	await wait(9)
	await _tremble(TREMBLES[number])
	_name.visible = false
	await _part()
	await ticked


func _cast(own: int, other: int, number: int) -> void:
	var strip: int = STRIPS[family][0]
	_player = sprite([own + 1, own + 2, own + 3], own, Vector2.ZERO, false, PLAYER_ROW, 1, 0)
	_foe = sprite([other + 1, other + 2, other + 3], other, Vector2.ZERO, false, FOE_ROW, 1, 1)
	for side: int in 2:
		_strips.append(sprite([strip + 1, strip + 2, strip + 3], STRIPS[family][number], Vector2.ZERO, false, STRIP_ROW, 1, 2 + side, STRIP_COLOURS))
		_strips[side].play(side)
	_versus = Gen4TransitionVersus.new(self, Vector2(128.0, 96.0), VERSUS_ROW)
	_stage = Gen4Stage.new()
	_stage.z_index = Gen4Surface.plane(0, 0)
	put(_stage)
	lens.z_index = Gen4Surface.plane(3, 0)


func _darken() -> void: ## `ov5_021DF038`: the picture taken before the flash, blended a quarter into nothing.
	await wait(8)
	await settled
	lens.show_kept(4)


func _scatter(member: int) -> void: ## `ov5_021DF0CC`
	_stage.remove_particles(_shown)
	_sparks = NdsParticles.new(NdsParticleFile.open(page.files.unpacked(ARCHIVE, member)))
	_shown = _stage.add_particles(_sparks)


func _emit(kinds: int) -> void:
	for kind: int in kinds:
		_sparks.emit(kind)


func _step_stage() -> void:
	while not done:
		await settled
		_stage.step()


func _place(own: Vector2, other: Vector2) -> void: ## The strips stand a little behind and below.
	_player.position = own.floor()
	_foe.position = other.floor()
	_strips[0].position = (own + Vector2(16.0, 4.0)).floor()
	_strips[1].position = (other + Vector2(-16.0, 4.0)).floor()


func _come_in() -> void:
	var own: Gen4Tween = Gen4Tween.curved(-128.0, 56.0, 80.0, 6)
	var other: Gen4Tween = Gen4Tween.curved(384.0, 200.0, -80.0, 6)
	_place(Vector2(own.at(), HEIGHT), Vector2(other.at(), HEIGHT))
	for each: Gen4Sprite in [_player, _foe, _strips[0], _strips[1]]:
		each.visible = true
	var wait_for: int = 3
	while not other.done:
		await ticked
		wait_for -= 1
		if wait_for == 0:
			_emit(3)
			_name.visible = true
		elif wait_for < 0:
			_versus.step()
		own.step()
		other.step()
		_middles = [Vector2(own.at(), HEIGHT), Vector2(other.at(), HEIGHT)]
		_place(_middles[0], _middles[1])


func _tremble(frames: int) -> void:
	var off: Gen4Tween = Gen4Tween.curved(0.0, -2.0, 0.0, frames)
	var frame: int = 0
	while not off.done:
		await ticked
		frame += 1
		off.step()
		var by: Vector2 = Vector2.ONE * (off.at() if frame / 2 % 2 == 0 else -off.at())
		_place(_middles[0] + by, _middles[1] - by)
		if off.done:
			_middles = [_middles[0] + by, _middles[1] - by]


func _part() -> void:
	var by: Gen4Tween = Gen4Tween.curved(0.0, 192.0, 24.0, 16)
	wipe(0, 8, true)
	while not gone:
		await ticked
		by.step()
		_place(_middles[0] - Vector2.ONE * by.at(), _middles[1] + Vector2.ONE * by.at())
