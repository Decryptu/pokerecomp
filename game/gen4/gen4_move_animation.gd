class_name Gen4MoveAnimation
extends RefCounted

## A move, or one of the shared effects, shown on the battlefield: its script ([Gen4MoveScript]) and all
## that the script and the effects it starts ([Gen4MoveEffects]) have in common.

signal _ticked
signal _even
signal _odd

const MOVES: StringName = &"we"
const SHARED: StringName = &"we_sub"
const POUND: int = 1
const SECRET_POWER: int = 290
const LAST_MOVE: int = 467
const BY_TERRAIN: Array[int] = [189, 189, 302, 302, 88, 88, 419, 352, 420, 34, 341, 16, 34] ## What Secret Power looks like; anywhere else as [constant ELSEWHERE].
const ELSEWHERE: int = 161
const MOVE_FLAG_SHOWS_BOXES: int = 0x40 ## `MOVE_FLAG_HIDES_HP_GAUGES`, which does the opposite.
const MOVE_FLAG_HIDES_SHADOWS: int = 0x80
const NO_BOXES: Array[int] = [18, 19, 20, 21, 22, 31, 32, 34, 35, 36, 37, 38, 39] ## Shared effects without health boxes: weather, and what traps or drains.
const NO_SHADOWS: Array[int] = [36, 38]
const DOLL_OUT: int = 15
const DOLL_IN: int = 16
const NUMBERS: int = 10
const COPIES: int = -1 ## What copies of battlers count as in place of a sprite manager.
const COPY_RANK: int = 100
const HIDDEN_RANK: int = 255
const FULL: int = 16
const CLEAR: Vector2i = Vector2i(26, 5) ## How a sprite is mixed unless told otherwise.
const DOLL_COLOURS: int = -3 ## Members of `otherpoke`, from its end: the doll's back and front are the two before.
const DOLL_SHADOW: int = 1
const DOLL_HEIGHT: int = 134 ## Of `height_o`: its back's, then its front's.

enum Target { ATTACKER = 2, FRIEND = 4, DEFENDER = 8, ITS_FRIEND = 16, OTHERS = 32, ALL = 64, BATTLERS = 256, COPIES = 512, GROUND = 1024, BY_PLACE = 2048 } ## `BATTLE_ANIM_*`: whom an effect is for.

static var _cells: Dictionary = {}

## Each step of the hardware's tasks: an effect does one, then waits for the next. A task runs from the step
## after its making on (`SysTaskManager_InternalAddTask`), so what the script starts lets one go by.
var ticked: Signal:
	get:
		return (_even if _turn else _odd) if _reads else _ticked
var view: Gen4BattleView
var files: Gen4Files
var row: Dictionary
var attacker: int
var defender: int
var vars := PackedInt32Array()
var reader: Gen4MoveScript
var ground: Gen4MoveGround
var particles: Gen4MoveParticles
var copies: Dictionary = {} ## [Gen4MoveSprite]s that look like battlers, by slot.
var sprites: Dictionary = {} ## Those a script made for an effect to come, by slot.
var last: Array = [] ## What the last sprite was made of, for more of them: its manager, characters, colours, cells and animation.
var effects: int = 0 ## Still going on.
var sounds: int = 0
var weights := Vector2i(FULL, 0)
var over_mixes: bool = false ## Whether the picture on background 2 is seen through too.
var _reads: bool = false ## The script is being read.
var _turn: bool = false
var _all: Array[Gen4MoveSprite] = []
var _managers: Dictionary = {}
var _palettes: Dictionary = {}
var _follows: Dictionary = {}
var _stand_ins: Dictionary = {}


static func play(on: Gen4BattleView, what: Dictionary) -> void: ## [param what] is the engine's row `animation`.
	var effect: int = int(what.get("effect", 0))
	var move: int = int(what.get("move", 0))
	var flags: int = int(on.data.move(move).get("flags", 0)) if effect == 0 else 0
	var from: int = int(what["attacker"])
	var doll: bool = effect == 0 and bool((what["mons"][from] as Dictionary).get("substitute", false)) and on.mons[from] != null and not on.mons[from].hidden
	if doll:
		await dress(on, from, false)
	var boxes: bool = flags & MOVE_FLAG_SHOWS_BOXES != 0 if effect == 0 else effect not in NO_BOXES
	var shadowless: bool = flags & MOVE_FLAG_HIDES_SHADOWS != 0 if effect == 0 else effect in NO_SHADOWS
	if not boxes:
		on.show_boxes(false)
	_shade(on, shadowless)
	await _play(on, what, SHARED if effect != 0 else MOVES, effect if effect != 0 else _look_of(int(on.data.move(move).get("animation", move)), int(what.get("terrain", 0))))
	if not boxes:
		on.show_boxes(true)
	_shade(on, false)
	if doll and on.mons[from] != null and not on.mons[from].hidden:
		await dress(on, from, true)


static func dress(on: Gen4BattleView, battler: int, as_doll: bool) -> void: ## Into the substitute's doll, or out of it.
	if on.mons[battler] == null:
		return
	var what: Dictionary = {"move": 0, "effect": DOLL_OUT, "attacker": battler, "defender": battler, "mons": []}
	await _play(on, what, SHARED, DOLL_OUT)
	if on.mons[battler] == null:
		return
	if as_doll:
		wear_doll(on.mons[battler])
	else:
		wear(on.mons[battler], on.mons[battler].mon)
	await _play(on, what, SHARED, DOLL_IN)


static func _shade(on: Gen4BattleView, away: bool) -> void:
	for mon: Gen4BattleMon in on.mons:
		if mon != null:
			mon.shadowless = away
			mon.settle()


static func _look_of(move: int, terrain: int) -> int: ## `BattleAnimSystem_StartMove`: which script a move has.
	if move == SECRET_POWER:
		return BY_TERRAIN[terrain] if terrain < BY_TERRAIN.size() else ELSEWHERE
	return move if move > 0 and move <= LAST_MOVE else POUND


static func _play(on: Gen4BattleView, what: Dictionary, archive: StringName, member: int) -> void:
	await Gen4MoveAnimation.new(on, what).run(on.data.gen4_files().unpacked(archive, member).to_int32_array())


func _init(on: Gen4BattleView, what: Dictionary) -> void:
	view = on
	files = on.data.gen4_files()
	row = what
	attacker = int(what["attacker"])
	defender = int(what["defender"])
	vars.resize(NUMBERS)
	ground = Gen4MoveGround.new(self)
	particles = Gen4MoveParticles.new(self)


func run(words: PackedInt32Array) -> void:
	reader = Gen4MoveScript.new(self, words)
	while reader.active:
		step()
		await view.stepped
	close()


func step() -> void:
	_turn = not _turn
	_reads = true
	reader.step()
	_reads = false
	_ticked.emit()
	(_odd if _turn else _even).emit()
	for sprite: Gen4MoveSprite in _follows:
		_follow(sprite, _follows[sprite])
	for sprite: Gen4MoveSprite in _all:
		sprite.step()
	ground.step()
	settle()


func settle() -> void: ## The battlers, as the effects left them.
	for battler: int in view.mons.size():
		if view.mons[battler] != null:
			view.mons[battler].settle()


func close() -> void:
	for beat: Signal in [_ticked, _even, _odd]: # What is not waited for may still go on.
		for waiting: Dictionary in beat.get_connections():
			beat.disconnect(waiting["callable"])
	particles.close_all()
	ground.close()
	for sprite: Gen4MoveSprite in _all.duplicate():
		drop(sprite)
	for mon: Gen4BattleMon in _stand_ins.values():
		mon.close()
	settle()
	Parts.release(self)


func numbers(count: int) -> PackedInt32Array:
	return reader.numbers(count)


func type_of(battler: int) -> int:
	return view.type_of(battler)


func theirs(battler: int) -> bool:
	return Gen4BattleView.theirs(battler)


func way(battler: int) -> int: ## `BattleAnimUtil_GetTransformDirectionX`: what is meant for the player's side is the other way round for the foe's.
	return -1 if theirs(battler) != view.contest else 1


func types() -> Array:
	return [type_of(attacker), type_of(defender)]


func friend(battler: int) -> int: ## `BattleAnimUtil_GetAlliedBattler`: itself when alone.
	return battler ^ 2 if view.pairs else battler


func has(battler: int) -> bool:
	return battler < view.mons.size() and view.mons[battler] != null


func mon(battler: int) -> Gen4BattleMon: ## One that is not there has a stand-in nobody sees.
	if has(battler):
		return view.mons[battler]
	if not _stand_ins.has(battler):
		var looks: Array = row["mons"]
		var out := Gen4BattleMon.new(view.data, view.stage, type_of(battler), looks[battler] if battler < looks.size() else view.mons.filter(func(one: Gen4BattleMon) -> bool: return one != null)[0].mon)
		out.hidden = true
		out.centre.x = Gen4BattleMon.ENDS[out.type]
		if view.contest:
			out.centre.y = Gen4BattleMon.PLACES[out.type].y
		out.settle()
		_stand_ins[battler] = out
	return _stand_ins[battler]


func battler_of(role: int) -> int: ## `BattleAnimSystem_GetBattlerWithRole`.
	match role:
		0:
			return attacker
		1:
			return defender
		2:
			return friend(attacker)
		3:
			return friend(defender)
	return role - 4 if role < 6 or view.pairs else 0


func battlers(targets: int) -> Array[int]: ## `BattleAnimUtil_GetBattlerSprites`, those that are there.
	var out: Array[int] = []
	var others: Array[int] = [friend(attacker), attacker ^ 1, friend(attacker ^ 1)]
	if targets & Target.BY_PLACE != 0:
		for index: int in 4:
			if targets & 2 << index != 0:
				out.append([0, 2, 1, 3][index])
	elif targets & (Target.ALL | Target.OTHERS) != 0:
		out.assign(others if targets & Target.ALL == 0 else [attacker] as Array[int] + others)
	else:
		for index: int in 4:
			if targets & 2 << index != 0 and (view.pairs or index & 1 == 0):
				out.append([attacker, friend(attacker), defender, friend(defender)][index])
	var seen: Array[int] = []
	for battler: int in out:
		if has(battler) and battler not in seen and not (targets & Target.OTHERS != 0 and battler == attacker):
			seen.append(battler)
	return seen


func mons(targets: int) -> Array[Gen4BattleMon]:
	var out: Array[Gen4BattleMon] = []
	for battler: int in battlers(targets):
		out.append(view.mons[battler])
	return out


func one(targets: int) -> Gen4BattleMon: ## The first of them, if any; a place where nobody is counts as the player's first.
	var found: Array[Gen4BattleMon] = mons(targets)
	if found.is_empty():
		return mon(0) if targets & Target.BY_PLACE != 0 else null
	return found[0]


func target(targets: int) -> int: ## The battler meant, there or not; below nothing for the partner of one alone.
	for index: int in 4:
		if targets & 2 << index != 0:
			return [attacker, friend(attacker), defender, friend(defender)][index] if view.pairs or index & 1 == 0 else -1
	return -1


func vanished(battler: int) -> bool: ## `BattleAnimSystem_IsBattlerSemiInvulnerable`.
	var looks: Array = row["mons"]
	return battler < looks.size() and bool((looks[battler] as Dictionary).get("vanished", false))


func follow(path: Gen4MoveMotion, each: Callable, now: bool = false) -> void: ## Calls [param each] on every step of [param path], the first at once or on the next tick, until a tick finds it at its end.
	while true:
		if not now:
			await ticked
		now = false
		if not path.update():
			return
		each.call()


func once_not(going: Callable) -> void: ## From the next tick on, until one finds [param going] false.
	await ticked
	while going.call():
		await ticked


func lead_mix(own: int, under: int, by: int = 1) -> void: ## The one mix, step by step until both weights are there.
	while weights != Vector2i(own, under):
		await ticked
		remix(int(move_toward(weights.x, own, by)), int(move_toward(weights.y, under, by)))


func wait(steps: int) -> void:
	for step_of: int in steps:
		await ticked


func dissolve(own: Vector2i, under: Vector2i, count: int) -> void: ## `AlphaFadeContext`: the one mix, from X to Y of each.
	var path: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(own.x, under.x), Vector2i(own.y, under.y), count)
	await follow(path, func() -> void: remix(maxi(path.x, 0), maxi(path.y, 0)))


func tint(sprite: Gen4MoveSprite, every: int, by: int, from: int, to: int, colour: Color) -> void: ## `PaletteFadeContext`, in sixteenths.
	var now: int = from
	var since: int = every
	while true:
		await ticked
		since += 1
		if since < every:
			continue
		since = 0
		sprite.blend(now, colour)
		if now == to:
			return
		now = int(move_toward(now, to, maxi(by, 1)))


func copies_of(targets: int) -> Array[Gen4MoveSprite]: ## `BattleAnimUtil_GetPokemonSprites`: a bit for each slot.
	var out: Array[Gen4MoveSprite] = []
	for slot: int in 4:
		if targets & 2 << slot != 0 and copies.has(slot):
			out.append(copies[slot])
	return out


func home(battler: int) -> Vector2i: ## `BattleAnimUtil_GetBattlerDefaultPos`, without its own height.
	return Vector2i(Gen4BattleMon.ENDS[type_of(battler)], Gen4BattleMon.PLACES[type_of(battler)].y)


func start(number: int) -> void:
	_run(Gen4MoveEffects.of(number).bind(self, vars.duplicate()))


func start_sprite(number: int, sprite: Gen4MoveSprite) -> void:
	_run(Gen4MoveEffects.of_sprite(number).bind(self, vars.duplicate(), sprite))


func _run(what: Callable) -> void:
	effects += 1
	await what.call()
	effects -= 1


func add_sprite(manager: int, parts: PackedInt32Array) -> Gen4MoveSprite: ## In the middle of the defender's place, of the members [param parts]: characters, colours, cells, animation.
	last = [manager, parts]
	if not _palettes.has(parts[1]):
		var colours := Gen4Palette.new()
		colours.load(files, &"wepltt", parts[1])
		_palettes[parts[1]] = colours
	var key: Array = [view.data.id, parts[0], parts[2], parts[3]]
	if not _cells.has(key):
		_cells[key] = Gen4Cells.from_bytes(files.unpacked(&"wechar", parts[0]), files.unpacked(&"wecell", parts[2]), files.unpacked(&"wecellanm", parts[3]))
	var out: Gen4MoveSprite = _add(Gen4MoveSprite.new(_cells[key], _palettes[parts[1]]), manager)
	out.centre = home(defender)
	return out


func another() -> Gen4MoveSprite: ## Like the last one.
	return add_sprite(last[0], last[1])


func more(first: Gen4MoveSprite, count: int) -> Array[Gen4MoveSprite]: ## [param first] and others like it.
	var out: Array[Gen4MoveSprite] = [first]
	while out.size() < count:
		out.append(another())
	return out


func _add(sprite: Gen4MoveSprite, manager: int) -> Gen4MoveSprite:
	_all.append(sprite)
	_managers[sprite] = manager
	sprite.weights = Vector2(weights.clampi(0, FULL)) / FULL
	sprite.behind = int(view.contest)
	sprite.rank(COPY_RANK)
	view.top.add_child(sprite)
	view.top.move_child(sprite, 0) # The older of two as near is over the other.
	return sprite


func drop(sprite: Gen4MoveSprite) -> void:
	if sprite in _all:
		_all.erase(sprite)
		_managers.erase(sprite)
		_follows.erase(sprite)
		view.top.remove_child(sprite)
		sprite.queue_free()


func drop_all(those: Array[Gen4MoveSprite]) -> void:
	for one_of: Gen4MoveSprite in those:
		drop(one_of)


func drop_sprites(manager: int) -> void:
	for sprite: Gen4MoveSprite in _managers.keys():
		if _managers[sprite] == manager:
			drop(sprite)
	if manager == COPIES:
		copies.clear()


func copy_mon(battler: int, slot: int, follows: bool) -> void: ## `AddPokemonSprite`.
	var of: Gen4BattleMon = mon(battler)
	var out: Gen4MoveSprite = copy_of(of)
	copies[slot] = out
	if follows:
		_follows[out] = of


func copy_of(of: Gen4BattleMon) -> Gen4MoveSprite:
	var colours := Gen4Palette.new(Gen4Palette.ROW)
	colours.put(of.colours())
	var out: Gen4MoveSprite = _add(Gen4MoveSprite.new(of.actor.cells, colours), COPIES)
	out.away = of.hidden
	out.flip_x = of.actor.flip_x
	_follow(out, of)
	return out


static func _follow(sprite: Gen4MoveSprite, of: Gen4BattleMon) -> void:
	sprite.centre = of.centre - Vector2i(0, of.lift)


func drop_copy(slot: int) -> void:
	if copies.has(slot):
		drop(copies[slot])
		copies.erase(slot)


func order_copy(role: int, slot: int) -> void: ## `StartPokemonSpriteDrawTask`: which of two partners stands in front; nobody alone needs a copy.
	if not copies.has(slot):
		return
	var sprite: Gen4MoveSprite = copies[slot]
	var side: int = type_of(attacker if role in [0, 2] else defender)
	var near: bool = side in [3, 4] if role in [0, 1] else side in [2, 5]
	sprite.away = not view.pairs or mon(battler_of(role)).hidden or not near and role in [0, 2]
	sprite.rank(1 if near else HIDDEN_RANK)


func mix(own: int = -1, under: int = -1, with_ground: bool = false) -> void: ## `G2_SetBlendAlpha`: the one pair of weights the screen has, for the sprites, or for the picture on background 2 [param with_ground].
	over_mixes = with_ground
	remix(own if own >= 0 else CLEAR.x, under if under >= 0 else CLEAR.y)


func remix(own: int, under: int) -> void:
	weights = Vector2i(own, under)
	for sprite: Gen4MoveSprite in _all:
		sprite.weights = Vector2(weights.clampi(0, FULL)) / FULL
	if over_mixes and ground.over != null:
		Gen4MoveGround.weigh(ground.over, weights)


func pan(given: int) -> int: ## `BattleAnimSound_CorrectPanDirection`.
	if view.contest:
		return given if theirs(attacker) else -given
	if theirs(attacker) != theirs(defender):
		return -given if theirs(attacker) else given
	return absi(given) if theirs(attacker) else -absi(given)


func play_sound(id: int, at: int) -> void:
	view.page.sounds.append({"kind": "sound", "id": id, "pan": at})


func _heard(id: int) -> bool:
	if view.page.sounds.any(func(one: Dictionary) -> bool: return one["kind"] == "sound" and one["id"] == id):
		return true
	return view.page.speaker != null and bool(view.page.speaker.call(&"is_effect_playing", id))


func move_sound(id: int, from: int, to: int, by: int, every: int) -> void:
	sounds += 1
	play_sound(id, from)
	var at: int = from
	while at != to and by != 0:
		await wait(every + 1)
		at += by * signi(to - from)
		view.page.sounds.append({"kind": "pan_sounds", "pan": at})
		if (at - to) * signi(to - from) >= 0 or not _heard(id):
			break
	sounds -= 1


func repeat_sound(id: int, at: int, every: int, times: int) -> void:
	sounds += 1
	await ticked
	for time: int in times:
		play_sound(id, at)
		if time < times - 1:
			await wait(every + 1)
	sounds -= 1


func delay_sound(id: int, at: int, steps: int) -> void:
	sounds += 1
	await wait(steps + 1)
	play_sound(id, at)
	sounds -= 1


func cry(how: int, at: int, volume: int) -> void:
	var look: Dictionary = mon(attacker).mon
	view.page.sounds.append({"kind": "cry", "species": int(look["species"]), "form": int(look.get("form", 0)), "variation": how, "pan": at, "volume": volume, "own": view.says_own(attacker, look)})


func flash(steps: int) -> void: ## HeartGold's: all but the Pokémon and the messages goes white and comes back.
	var front: PackedByteArray = view.top.sprite_colours.bytes.duplicate()
	for step_of: int in steps * 2 + 1:
		var level: int = FULL * (step_of if step_of <= steps else steps * 2 - step_of) / maxi(steps, 1)
		ground.blend(0, Gen4MoveGround.BACK_ROW + 1, Color.WHITE, level)
		view.top.sprite_colours.blend(0, Gen4Palette.WIDTH, Color.WHITE, level, front)
		for sprite: Gen4MoveSprite in _all:
			sprite.blend(level, Color.WHITE)
		await ticked


func dress_battler(how: int) -> void: ## `StartBattlerSlideIn`: the attacker looks like the defender, or like a doll.
	if how == 2:
		wear_doll(mon(attacker))
	else:
		var looks: Array = row["mons"]
		var as_battler: int = defender if how == 0 else attacker
		wear(mon(attacker), looks[as_battler] if as_battler < looks.size() else mon(as_battler).mon)


func undress_battler() -> void:
	var looks: Array = row["mons"]
	wear(mon(attacker), looks[attacker] if attacker < looks.size() else mon(attacker).mon)


static func wear(one: Gen4BattleMon, look: Dictionary) -> void: ## `ov12_022380BC`.
	one.wear(look)
	one.centre.y = Gen4BattleMon.PLACES[one.type].y + one.picture_y
	if one.foe():
		one.read_shadow()
	one.settle()


static func wear_doll(one: Gen4BattleMon) -> void: ## `ov12_02238390`.
	var from: Gen4Files = one.data.gen4_files()
	var member: int = from.count(&"otherpoke") + DOLL_COLOURS
	var height: PackedByteArray = from.member(&"height_o", DOLL_HEIGHT + int(one.foe()))
	one.show_picture([Gen4Pics.frames(Gen4Pics.pixels(one.data, &"otherpoke", member - (1 if one.foe() else 2))), Nds2d.palette(from.unpacked(&"otherpoke", member))], height.decode_s8(0) if not height.is_empty() else 0)
	one.centre.y = Gen4BattleMon.PLACES[one.type].y + one.picture_y
	if one.foe():
		one.shadow_size = DOLL_SHADOW
		one.shadow_from = Vector2i(0, Gen4BattleMon.SHADOW_FLOOR - one.picture_y)
		one.lift = 0
	one.settle()
