class_name Gen4BattleTrainer
extends RefCounted

## A trainer on the battlefield: slides in, throws, and slides out and in again around the last words.

const BACKS: Dictionary = { ## Pictures from behind that are not one of the players', by trainer class.
	&"diamond": {63: 2, 90: 3, 91: 4, 92: 5, 93: 6, 94: 7},
	&"platinum": {63: 2, 90: 3, 91: 4, 92: 5, 93: 6, 94: 7, 103: 8, 104: 9},
	&"heartgold": {23: 2, 123: 3, 90: 4, 91: 5, 92: 6, 93: 7, 94: 8, 125: 9, 126: 10, 127: 12, 128: 13},
}
const POINTING: int = 15 ## Ethan's back, then Lyra's, for a Pokémon that needs no ball.
const DIAMOND_BACKS: Array[int] = [47, 195, 203, 211] ## `batt_obj`: the first colours, characters, cells and animation.
const FILES: int = 5 ## Of a class, in the later games.
const HAND: Array[Vector2i] = [Vector2i(0, 128), Vector2i(-34, 4), Vector2i(-28, -11), Vector2i(50, -12)] ## Where the ball is, by frame of the throw.
const HANDS: Dictionary = {
	90: [Vector2i(0, 128), Vector2i(-33, -6), Vector2i(-28, -18), Vector2i(50, -36)],
	91: [Vector2i(0, 128), Vector2i(-33, -2), Vector2i(-28, -18), Vector2i(50, -28)],
	94: [Vector2i(0, 128), Vector2i(-34, 4), Vector2i(-23, -1), Vector2i(50, -2)],
}
const RELEASE: int = 3 ## The frame that lets go.
const AFTER: int = 4
const PAUSE: int = 8
const BY_HAND: float = 1.0 ## In Diamond the throw's own task moves the picture on, before it looks at it.
const THROW_STATES: int = 2 ## Steps of `Task_ThrowTrainerBall` before he moves.
const PACE: int = 5
const SECOND_WAIT: int = 12
const THROWS_AT: int = 160 ## How far right a foe goes before its ball opens.
const OUT: Array[int] = [-40, 296]
const COMES_FROM: Array[int] = [-80, 336]
const COMES_TO: Array = [[64, 32], [192, 224]] ## `gBattlerEncounterX`, by side and the script's position.
const STAND: int = 0 ## Sequences.
const ACT: int = 1
const WALK: int = 2
const FLASH: int = 1 ## What a frame of [constant ACT] may be marked with.
const DONE: int = 4095
const THEN: int = 0x100
const PRIORITY: int = 2
const NEAR: int = 1
const ALONGSIDE: Array[int] = [0, 0, -24, 24, 16, -16] ## From the ground under it, by battler type.

var view: Gen4BattleView
var battler: int
var type: int
var look: Dictionary
var sprite: Gen4Sprite
var _marks: Array[PackedInt32Array] = []
var _flash: int = 0


func _init(on: Gen4BattleView, row: Dictionary) -> void:
	view = on
	battler = row["battler"]
	type = view.type_of(battler)
	look = row
	var files: Gen4Files = view.page.files
	var family: StringName = Gen4Layout.family(view.data.id)
	var trainer_class: int = row["class"]
	var colours: PackedByteArray
	var cells: Gen4Cells
	if Gen4BattleView.theirs(battler):
		if family == &"diamond":
			cells = Gen4Pics.frames(Gen4Pics.pixels(view.data, &"trfgra", trainer_class * 2))
			colours = Nds2d.palette(files.unpacked(&"trfgra", trainer_class * 2 + 1))
		else:
			cells = Gen4Cells.open(files, &"trfgra", trainer_class * FILES, trainer_class * FILES + 2, trainer_class * FILES + 3)
			colours = Nds2d.palette(files.unpacked(&"trfgra", trainer_class * FILES + 1))
			_marks = Nds2d.marks(files.unpacked(&"trfgra", trainer_class * FILES + 3))
	else:
		var back: int = BACKS[family].get(trainer_class, int(bool(row.get("female", false))))
		if trainer_class < 2 and Gen4BattleTrainer._has_one_afoot(view, battler) and (view.type_of(battler) == 0 or int(view.setup["type"]) & Gen4BattleIds.BATTLE_TYPE_2VS2 != 0):
			back += POINTING
		if family == &"diamond":
			cells = Gen4Cells.open(files, &"batt_obj", DIAMOND_BACKS[1] + back, DIAMOND_BACKS[2] + back, DIAMOND_BACKS[3] + back)
			colours = Nds2d.palette(files.unpacked(&"batt_obj", DIAMOND_BACKS[0] + back))
		else:
			cells = Gen4Cells.open(files, &"trbgra", back * FILES, back * FILES + 2, back * FILES + 3)
			colours = Nds2d.palette(files.unpacked(&"trbgra", back * FILES + 1))
	sprite = view.top.sprite(cells, STAND, Gen4BattleTrainer._place(type), PRIORITY, int(type > 3))
	sprite.row = 0
	sprite.palette = Gen4Palette.new()
	sprite.palette.put(colours)
	sprite.set_frame(0)


static func _has_one_afoot(on: Gen4BattleView, who: int) -> bool:
	return Gen4BattleSetup.afoot(on.setup, who) != Gen4BattleSetup.NOBODY


static func _place(battler_type: int) -> Vector2:
	return Vector2(Gen4BattleMon.PLACES[battler_type].x, Gen4BattleMon.PLACES[battler_type].y)


func step() -> void:
	if _flash > 0:
		_flash -= 1
		view.page.top.brightness = _flash * Gen4Page.WHITE / AFTER


func _has(sequence: int) -> bool:
	return sprite.cells.sequences.size() > sequence


func _act() -> void:
	sprite.play(ACT if _has(ACT) else STAND, true)
	sprite.set_frame(0)
	sprite.speed = Gen4Sprite.SPEED if _has(ACT) else BY_HAND
	if _has(ACT):
		sprite.step() # Sprites move after the tasks of the same step.


func close() -> void:
	sprite.queue_free()
	view.trainers[battler] = null


static func encounter(on: Gen4BattleView, row: Dictionary) -> void: ## `Task_SetTrainerEncounter`.
	var who := Gen4BattleTrainer.new(on, row)
	on.trainers[who.battler] = who
	var side: int = who.battler & 1
	if side == 1 and who._has(WALK):
		who.sprite.play(WALK)
		who.sprite.speed = Gen4Sprite.SPEED
	if not on.ground.moving():
		on.ground.slide_in()
	var goal: int = Gen4BattleMon.ENDS[who.type]
	var aside: int = 0 if int(on.setup.get("type", 0)) & Gen4BattleIds.BATTLE_TYPE_2VS2 == 0 else ALONGSIDE[who.type]
	while on.ground.moving():
		who.sprite.position.x = on.ground.patches[side].position.x + aside
		await on.stepped
	who.sprite.position.x = goal
	if side == 1 and who._has(ACT):
		await who._show_off()


func _show_off() -> void: ## `BattleDisplay_AdvanceTrainerThrowAnim`: the marks on the frames of its act say what else happens.
	_act()
	var flashed: bool = false
	while sprite.playing:
		await view.stepped
		var mark: int = _marks[ACT][sprite.frame] if _marks.size() > ACT and sprite.frame < _marks[ACT].size() else 0
		if mark == FLASH and not flashed:
			flashed = true
			_flash = AFTER + 1
		elif mark == DONE:
			return
		elif mark & 0xF00 == THEN and mark & 0xFF != 0:
			sprite.play((mark & 0xFF) - 1, true)
			return


static func throw_ball(on: Gen4BattleView, row: Dictionary) -> void: ## `Task_ThrowTrainerBall`.
	var who: Gen4BattleTrainer = on.trainers[row["battler"]]
	if who == null:
		return
	if int(row["manner"]) != 0:
		await who._throw_at_foe(row)
	elif who.battler & 1 != 0:
		await who._walk_off(true)
	else:
		await who._throw_and_leave()


func _release() -> void: ## In a double battle of its own, its second ball too.
	if view.balls[battler] != null:
		view.balls[battler].let_go()
	if view.pairs and int(view.setup.get("type", 0)) & Gen4BattleIds.BATTLE_TYPE_2VS2 == 0 and view.balls[battler ^ 2] != null:
		view.balls[battler ^ 2].let_go(SECOND_WAIT)


func _walk_off(lets_go: bool) -> void: ## A foe's ball opens where its Pokémon will stand.
	while sprite.position.x < OUT[1]:
		sprite.position.x += PACE
		if lets_go and sprite.position.x >= THROWS_AT:
			_release()
		await view.stepped
	close()


func _hand(frame: int) -> Vector2:
	var places: Array = HANDS.get(int(look["class"]), HAND)
	return sprite.position + Vector2(places[mini(frame, RELEASE)])


func _throw_and_leave() -> void:
	for count: int in THROW_STATES:
		await view.stepped
	_act()
	var frame: int = sprite.frame
	if Gen4BattleTrainer._has_one_afoot(view, battler): # `ov12_0225D644`: it leaves as the act begins, in front of the one that comes.
		sprite.z_index = Gen4Surface.depth(NEAR, 0)
	else:
		await view.stepped
	while sprite.position.x > OUT[0]:
		if not _has(ACT):
			frame = sprite.frame
		sprite.position.x -= PACE
		if view.balls[battler] != null and view.balls[battler].held:
			view.balls[battler].at_hand(_hand(frame))
		if frame >= RELEASE:
			_release()
		frame = sprite.frame
		await view.stepped
	close()


func _throw_at_foe(row: Dictionary) -> void: ## A Safari Ball, bait or mud; it stays where it is.
	var ball: Gen4BallThrow = Gen4BallThrow.at_foe(view, row["manner"])
	view.balls[battler] = ball
	_act()
	while sprite.playing and sprite.frame < RELEASE:
		ball.at_hand(_hand(sprite.frame))
		await view.stepped
	if not ball.is_ball():
		view.sound(&"SEQ_SE_DP_NAGERU")
	ball.let_go()
	while sprite.playing and sprite.frame <= RELEASE:
		await view.stepped
	for count: int in PAUSE:
		await view.stepped
	while not ball.is_ball() and ball.busy:
		await view.stepped
	if not ball.is_ball():
		view.drop_ball(battler)


static func slide(on: Gen4BattleView, row: Dictionary) -> void:
	var who: Gen4BattleTrainer = on.trainers[row["battler"]]
	if bool(row["out"]):
		if who == null:
			return
		var away: int = OUT[who.battler & 1]
		while who.sprite.position.x != away:
			who.sprite.position.x = move_toward(who.sprite.position.x, away, PACE)
			await on.stepped
		who.close()
		return
	if who == null:
		who = Gen4BattleTrainer.new(on, row)
		on.trainers[who.battler] = who
	var side: int = who.battler & 1
	var goal: int = COMES_TO[side][clampi(row["position"], 0, 1)]
	who.sprite.position.x = COMES_FROM[side]
	while who.sprite.position.x != goal:
		who.sprite.position.x = move_toward(who.sprite.position.x, goal, PACE)
		await on.stepped
