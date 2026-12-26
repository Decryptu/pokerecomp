class_name Gen4BlockSmashPage
extends Gen4AthleticsEvent

## Block Smash as it is seen: the pile on the touch screen with whoever strikes at it, and the three opponents behind;
## on the other the two that rest, and what each team has broken. The rules are [Gen4BlockSmash]'s.

const NUMBERS: int = 5 ## Of [constant Gen4Athlete.NUMBERS].
const FIELD: Array[int] = [8, 9, 10, 7] ## Characters, cells, sequences, colours: what is on the touch screen,
const BOARD: Array[int] = [12, 13, 14, 11] ## on the other,
const PICTURE: Array[int] = [16, 17, 18, 15] ## and the motions of a Pokémon's own picture.
enum Part { WHOLE = 1, SPLIT, CRUMBLES, WEAK, PUFF, SPARK, FIST, FOE_PILE = 12, FOE_FULL, FOE_SMOKE, SMOKE, FIRE, ZEAL, FIST_HARD, SWITCH, SWITCHED, NO_SWITCH, NOT_NOW, SWITCH_SOON, SWEAT, FACE, DOWN, BALL, BIT } ## Sequences of FIELD
enum Look { SWEAT = 17, BALL } ## and BOARD, where each team has three from 1: a block, one that falls, and five of them.
enum Motion { STILL, WAITS, STRIKES }
enum Sound { DOWN = 0x890, SMOKE = 0x8B4, FALLS, OPENS, HOLDS = 0x8B8, BREAKS, HARD = 0x8BB, FILLED = 0x8BD, FIRE = 0x8BF, ZEAL, DROPS, CALLED = 0x89B, NOT_NOW }
const PIECES_LINE: int = 301 ## Of [constant TEXTS].
const FIELD_ROW: int = 16 ## The field's first row that is seen, unless it shakes.
const FIGURES: Array[int] = [8, 24, 40]
const FIGURES_Y: int = 176
const CLOCK := Vector2i(192, 184)
const DIGITS: Array[int] = [212, 228]
const SWITCH := Vector2i(32, 16)
const PIECES := Rect2i(6, 22, 4, 2)
const ABOVE: int = -64 ## Where an opponent's ball goes.
const BELOW_TOP: int = -24
const MON := Vector2i(136, 112)
const RISES: Array[int] = [68, 35, 11, -7, -21, -31, -39, -45, -49, -52] ## The rows of the ball that takes one away,
const COMES_DOWN: Array[int] = [2, 17, 39, 72, 112] ## and of the one that brings the next.
enum Turn { SMOKE = 1, BALL = 3, MOVED = 18, DOWN = 23, OPEN = 25 } ## The steps of a change.
const PEN := Vector2i(120, 132)
const FOE := Vector2i(72, 48) ## The first opponent's,
const FOES_APART: int = 64 ## and the way to the next one's.
const FOE_SMALL := Vector2(0.7, 0.7)
const TALL_ONES: int = 16 ## Rows its sweat is higher, over a big one.
const STACK := Vector2i(120, 136) ## The lowest block of what the first team has broken,
const STACKS_APART: int = 32
const LEAN := Vector2i(6, -20) ## and where five at once are, behind them.
const ICON_Y: int = 152
const STACKED: int = 20
const BLOCKS_OF: int = 5 ## Broken, for each that is stacked.
const TIRED_FROM: int = 40 ## In a hundred of its strength.
const ZEAL_FROM: int = 50
const LEAST_PACE: int = 0x99A ## Of the zeal's motion, in 4096ths.
const SHAKES := Vector2i(16, 2) ## By how many rows, and how many less each time,
const SHAKES_LESS := Vector2i(4, 1)
const SEEN_FROM: int = 16 ## The step its sprites are in when they are seen,
const STANDS_FROM: int = 3 ## and that the opponents stand still in until the count is over.
const LATE := Vector2i(3, 2) ## Steps after which the board and the opponents show the player's team, and the others.


class Told: ## A team as it is told to the screens.
	var broken: int
	var now: int
	var strength: int
	var zeal: int
	var eager: bool
	var changes: bool


class Foe: ## An opponent's place, in the order its sprites lie: `ov96_0220BE28`.
	var at: Vector2i
	var pile: Gen4Sprite
	var puff: Gen4Sprite
	var smoke: Gen4Sprite
	var ball: Gen4Sprite
	var sweat: Gen4Sprite
	var zeal: Gen4Sprite
	var mons: Array[Gen4Athlete] = []
	var big: Array[bool] = []
	var shown: int = 0
	var next: int = 0
	var broken: int = 0
	var turn: int = 0 ## Of the parts of a change, from 1; 0 without one,
	var waits: int = 0 ## and the steps of the one it is in.
	var height: int = 0 ## The ball's row.


var game: Gen4BlockSmash
var _pictures: Array[Array] = [] ## Of the player's three: cells, colours.
var _mon: Gen4Sprite
var _mon_sweat: Gen4Sprite
var _zeal: Gen4Sprite
var _smoke: Gen4Sprite
var _ball: Gen4Sprite
var _bench: Gen4AthleticsBench
var _switch: Gen4Sprite
var _face: Gen4Sprite
var _is_low: bool = false
var _fist: Gen4Sprite
var _spark: Gen4Sprite
var _bits: Array[Gen4Sprite] = []
var _blocks: Array[Gen4Sprite] = []
var _weak: Array[Gen4Sprite] = []
var _foes: Array[Foe] = []
var _icons: Array[Array] = []
var _iconed: Array[int] = [0, 0, 0, 0]
var _balls: Array[Gen4Sprite] = []
var _stacks: Array[Array] = []
var _fives: Array[Array] = []
var _figures: Array[Gen4Sprite] = []
var _clock: Array[Gen4Sprite] = []
var _pieces: Gen4Window
var _past: Array[Array] = [] ## How each team was told, the latest first.
var _shake := Vector3i.ZERO ## Rows, how many less each time, and 1 for down or -1.
var _moved: int = 0 ## How far down the field is,
var _lifted: int = 0 ## and how far up all its sprites.


func dress() -> void:
	graphics = &"a/2/3/2"
	lay([[bottom, 0, 3, 1, 2], [top, 0, 3, 4, 5], [top, 1, 1, 4, 6]])
	bottom.set_priority(1, 1)
	top.set_priority(2, 0)
	bottom.colours.load(files, graphics, 0)
	top.colours.load(files, graphics, 3)
	bottom.layer(0).scroll.y = FIELD_ROW
	game = Gen4BlockSmash.new(run.random, run.random)
	clock = game.clock
	digits = 1
	var numbers: PackedByteArray = files.member(Gen4Athlete.NUMBERS, NUMBERS)
	for index: int in Gen4AthleticsRun.TEAMS * Gen4Athletics.TEAM:
		game.add(numbers, Vector3i(star(index, Gen4Performance.Stat.POWER), star(index, Gen4Performance.Stat.STAMINA), star(index, Gen4Performance.Stat.SKILL)))
	_add_pile()
	_add_team()
	for team: int in range(1, Gen4AthleticsRun.TEAMS):
		_add_foe(team)
	for team: int in Gen4AthleticsRun.TEAMS:
		_add_stack(team)
		_past.append([_as_told(team)])
	_add_board()
	for step: int in SEEN_FROM:
		if step == STANDS_FROM:
			for one: Gen4Athlete in athletes:
				one.picture.parts[0].speed = 0.0
		top.step_sprites()
		bottom.step_sprites()
	_show_clock()


func _add_pile() -> void: ## `ov96_0220A744`; of those of the same order the first is nearest.
	for index: int in range(game.bits.size() - 1, -1, -1):
		_bits.push_front(part(bottom, FIELD, Part.BIT + index % 3, 1))
	_spark = part(bottom, FIELD, Part.FIST_HARD, 1)
	_fist = part(bottom, FIELD, Part.FIST, 1)
	for index: int in game.blocks.size():
		_weak.append(part(bottom, FIELD, Part.WEAK, 22 - index * 2))
		_blocks.append(part(bottom, FIELD, Part.WHOLE, 23 - index * 2))


func _add_team() -> void: ## `ov96_0220B374`
	for mon: Dictionary in run.teams[0]["mons"]:
		var made: Array = Gen4Pics.picture(data, mon)
		var sheet: Gen4Cells = cells(PICTURE)
		sheet.paint(0, made[0].image(0))
		var colouring := Gen4Palette.new(Gen4Palette.ROW)
		colouring.put(made[1])
		_pictures.append([sheet, colouring])
	_mon = part(bottom, PICTURE, Motion.STILL, 27, MON, 2, true)
	_dress(0)
	_zeal = part(bottom, FIELD, Part.ZEAL, 26, MON)
	_mon_sweat = part(bottom, FIELD, Part.SWEAT, 25, MON - Vector2i(0, Gen4AthleticsBench.OVER))
	_ball = part(bottom, FIELD, Part.BALL, 24, MON)
	_smoke = part(bottom, FIELD, Part.SMOKE, 23, MON)
	_bench = Gen4AthleticsBench.new(self, 2, BOARD, Look.SWEAT, 2, Gen4AthleticsBench.Kind.BLOCKS)


func _dress(number: int) -> void:
	_mon.change_cells(_pictures[number][0])
	_mon.palette = _pictures[number][1]
	_mon.visible = true


func _add_foe(team: int) -> void:
	var one := Foe.new()
	var at := FOE + Vector2i(FOES_APART * (team - 1), 0)
	one.at = at
	one.zeal = part(bottom, FIELD, Part.FIRE, 31, at - Vector2i(0, 8))
	one.zeal.enlarged = FOE_SMALL
	one.sweat = part(bottom, FIELD, Part.SWEAT, 31, at)
	one.ball = part(bottom, FIELD, Part.BALL, 30, at - Vector2i(0, 8))
	one.smoke = part(bottom, FIELD, Part.FOE_SMOKE, 30, at - Vector2i(0, 8))
	one.pile = part(bottom, FIELD, Part.FOE_PILE, 29, at + Vector2i(0, 8), 1, true)
	one.puff = part(bottom, FIELD, Part.PUFF, 28, at + Vector2i(0, 8))
	for number: int in Gen4Athletics.TEAM:
		one.mons.append(add_athlete(team * Gen4Athletics.TEAM + number, [bottom] as Array[Gen4Surface], 1, 32))
		one.mons[number].stand(at)
		one.big.append(one.mons[number].half * 2 > Gen4Athlete.SMALL)
		_show_foe(one, number, number == 0)
	one.height = at.y - 8
	_foes.append(one)


func _show_foe(one: Foe, number: int, on: bool) -> void:
	one.mons[number].show(on)
	one.mons[number].shadow.visible = false


func _add_stack(team: int) -> void: ## `ov96_02209F8C`
	var at := Vector2i(STACK.x + STACKS_APART * team, ICON_Y)
	var row: Array[Gen4Sprite] = []
	for mon: Dictionary in run.teams[team]["mons"]:
		row.append(icon(mon, at, 3, 2))
		row[-1].visible = row.size() == 1
	_icons.append(row)
	_balls.append(part(top, BOARD, Look.BALL, 3, at, 2))
	var fives: Array[Gen4Sprite] = []
	for index: int in BLOCKS_OF:
		fives.append(part(top, BOARD, team * 3 + 3, 44 - index, Vector2i(at.x, STACK.y - index * 16) + LEAN, 2))
	_fives.append(fives)
	var stack: Array[Gen4Sprite] = []
	for index: int in STACKED:
		stack.append(part(top, BOARD, team * 3 + 2, 24 - index, Vector2i(at.x, STACK.y - index * 4), 2))
	_stacks.append(stack)


func _add_board() -> void:
	for x: int in FIGURES:
		_figures.append(shared(Shared.SECONDS, Vector2i(x, FIGURES_Y), 2))
	for x: int in DIGITS:
		_clock.append(shared(Shared.DIGITS, Vector2i(x, CLOCK.y), 0))
		_clock[-1].z_index = Gen4Surface.depth(2, 0)
	for one: Gen4Sprite in _figures + _clock:
		one.play(1)
		one.visible = true
	_face = part(bottom, FIELD, Part.FACE, 2, CLOCK, 1, true)
	_switch = part(bottom, FIELD, Part.SWITCH, 2, SWITCH, 1, true)
	_pieces = text_window(bottom, 1, PIECES)
	_pieces.colours(NAME_INK.x, NAME_INK.y, 0)
	_pieces.write(Gen4Font.of(data), data.gen4_text(TEXTS)[PIECES_LINE])


func pens() -> Array[Vector2i]:
	return [PEN]


# --- Playing ---------------------------------------------------------------------------------------------------------

func prepare() -> bool: ## The pile is there before the count.
	game.fill()
	_show_pile()
	return not game.filling


func begin() -> void:
	for one: Gen4Athlete in athletes:
		one.picture.parts[0].speed = Gen4Sprite.SPEED


func play(pad: Gen4Pad) -> bool:
	if game.clock == 0:
		return false
	run.orders += int(pad.touched)
	_show_clock()
	var before: Gen4BlockSmash.State = game.teams[0].state
	var zeal: int = 1 if game.teams[0].eager else -game.teams[0].zeal
	var strengths: Array = game.teams[0].mons.map(func(mon: Gen4BlockSmash.Mon) -> int: return mon.strength)
	game.step()
	_show_pile()
	_show_team(before, strengths)
	_show_zeal(zeal)
	for index: int in _foes.size():
		if _foes[index].turn > 0:
			_step_turn(_foes[index])
		_show_place(_foes[index], _told(index + 1))
	var was_eager: bool = game.teams[0].eager
	game.obey(pad.touch)
	clock = game.clock
	for row: Vector3i in game.events:
		run.did(row.x, row.y, row.z as Gen4AthleticsRun.Did)
	if pad.touched or pad.touch == Gen4Pad.NO_TOUCH:
		_show_switch()
	if game.blow != Gen4BlockSmash.Blow.NONE:
		_show_blow(was_eager)
	if game.teams[0].eager != was_eager:
		_show_eager(not was_eager)
	return true


func halt() -> void:
	var still: Array[Gen4Sprite] = [_fist, _spark, _mon, _zeal, _mon_sweat, _ball, _smoke, _switch, _face]
	still.append_array(_bits + _blocks + _weak + _bench.marks)
	for one: Foe in _foes:
		one.turn = 0
		one.mons[one.shown].look(Gen4Athlete.Way.DOWN, Gen4Athlete.Pace.REST)
		still.append_array([one.pile, one.puff, one.smoke, one.ball, one.sweat, one.zeal])
	for one: Gen4Athlete in athletes:
		still.append(one.picture.parts[0])
	for one: Gen4Sprite in still:
		one.speed = 0.0


func settle() -> void:
	scores[0] = game.teams[0].broken


func settle_rivals() -> void:
	for team: int in range(1, scores.size()):
		scores[team] = game.teams[team].broken


# --- As it is seen -----------------------------------------------------------------------------------------------------

func refresh() -> void:
	for team: int in _past.size():
		_show_stack(team, _told(team))
		_past[team].push_front(_as_told(team))
		_past[team].resize(mini(_past[team].size(), LATE.x))
	_step_shake()


func _as_told(team: int) -> Told:
	var of: Gen4BlockSmash.Team = game.teams[team]
	var out := Told.new()
	out.broken = of.broken
	out.now = of.now
	out.strength = of.mon().strength
	out.zeal = of.zeal
	out.eager = of.eager
	out.changes = of.state == Gen4BlockSmash.State.CHANGES
	return out


func _told(team: int) -> Told:
	return _past[team][mini(LATE.x if team == 0 else LATE.y, _past[team].size()) - 1]


func _put(sprite: Gen4Sprite, at: Vector2i) -> void: ## On the touch screen, as it shakes.
	sprite.position = at - Vector2i(0, _lifted)


func _start(sprite: Gen4Sprite, sequence: int) -> void:
	sprite.play(sequence, true)
	sprite.visible = true


func _show_clock() -> void: ## As the step finds it.
	for place: int in _clock.size():
		_clock[place].play(int(("%02d" % (game.clock / SECOND))[place]) + 1)


func _show_pile() -> void: ## `ov96_0220A840`
	if game.landed:
		sound(Sound.FILLED)
	if game.dropped:
		sound(Sound.DROPS)
		_blocks[game.pile - 1].play(Part.WHOLE, true)
	for index: int in game.blocks.size():
		var block: Gen4BlockSmash.Block = game.blocks[index]
		_put(_blocks[index], block.at)
		_put(_weak[index], block.at + block.mark)
		_blocks[index].visible = index < game.pile
		_weak[index].visible = index < game.pile
	for index: int in game.bits.size():
		_put(_bits[index], game.bits[index].at)
		_bits[index].visible = game.bits[index].flies


func _show_blow(was_eager: bool) -> void: ## `ov96_0220AAEC`
	var broke: bool = game.blow != Gen4BlockSmash.Blow.HELD
	_put(_fist, game.struck)
	_start(_fist, Part.FIST_HARD if was_eager or game.weak else Part.FIST)
	if was_eager or game.weak:
		sound(Sound.HARD)
	sound(Sound.BREAKS if broke else Sound.HOLDS)
	for index: int in game.blocks.size():
		_blocks[index].visible = index < game.pile
		_weak[index].visible = index < game.pile
	for index: int in game.bits.size():
		if game.bits[index].flies and not _bits[index].visible:
			_put(_bits[index], game.bits[index].at)
			_start(_bits[index], _bits[index].sequence)
	if not broke:
		_put(_spark, game.struck)
		_start(_spark, Part.SPARK)
		_show_cracks(game.pile - 1)
	if game.teams[0].state == Gen4BlockSmash.State.STRIKES:
		_mon.play(Motion.STRIKES, true)
	var text: String = "%03d" % game.teams[0].broken
	for place: int in _figures.size():
		_figures[place].play(int(text[place]) + 1)
	if game.weak:
		_shake = Vector3i(SHAKES.x, SHAKES.y, 1)
	elif game.blow == Gen4BlockSmash.Blow.BROKE_ALL or game.teams[0].eager:
		_shake = Vector3i(SHAKES_LESS.x, SHAKES_LESS.y, 1)


func _show_cracks(index: int) -> void:
	var life: int = game.blocks[index].life
	if life <= Gen4BlockSmash.SPLITS_AT.x:
		_blocks[index].play(Part.CRUMBLES, true)
	elif life <= Gen4BlockSmash.SPLITS_AT.y:
		_blocks[index].play(Part.SPLIT, true)
		sounds.append({"kind": "sound", "id": Sound.HOLDS, "pitch": 64 - game.pitch % 128})


func _step_shake() -> void: ## `ov96_0220A660`: the field and its text, but not the line that tells the total; the sprites go the other way, a step later.
	for sprite: Node in bottom.get_children() if _lifted != _moved else []:
		if sprite is Gen4Sprite:
			(sprite as Gen4Sprite).position.y += _lifted - _moved
	_lifted = _moved
	var by: int = _shake.x * _shake.z
	_shake = Vector3i(maxi(_shake.x - _shake.y, 0), _shake.y, -_shake.z)
	if _shake.x == 0:
		by = 0
	_pieces.position.y += by - _moved
	bottom.layer(0).scroll = Vector2i(0, FIELD_ROW if by == 0 else -by)
	_moved = by


# --- The player's three --------------------------------------------------------------------------------------------------

func _show_team(before: Gen4BlockSmash.State, strengths: Array) -> void: ## `ov96_0220B528`; [param strengths] are from before those who wait rest.
	var one: Gen4BlockSmash.Team = game.teams[0]
	if before == Gen4BlockSmash.State.CHANGES:
		_show_change(one.counter if one.state == before else 0)
	elif before == Gen4BlockSmash.State.READY and not game.filling and _mon.finished():
		_mon.play(Motion.WAITS, true)
	if one.state != Gen4BlockSmash.State.CHANGES:
		_is_low = false
		for index: int in one.mons.size():
			_show_strength(index, one, strengths[index] if index != one.now else one.mon().strength)
	if not _mon.finished():
		_put(_zeal, MON + _mon.moved())
		_put(_mon_sweat, MON + _mon.moved() - Vector2i(0, Gen4AthleticsBench.OVER))


func _show_strength(index: int, one: Gen4BlockSmash.Team, strength: int) -> void: ## `ov96_0220BD38`
	var is_now: bool = index == one.now
	var sweat: Gen4Sprite = _mon_sweat if is_now else _bench.marks[int(index != (one.now + 1) % one.mons.size())]
	var pace: float = _hurry(strength, one.mons[index].most)
	sweat.visible = pace > 0.0
	if is_now and strength == 0:
		sweat.play(Part.DOWN)
		if not playing(&"effect"):
			sound(Sound.DOWN)
		return
	sweat.speed = pace if pace > 0.0 else 1.0
	if pace > 0.0:
		sweat.play(Part.SWEAT if is_now else Look.SWEAT)
		_is_low = _is_low or is_now


static func _hurry(strength: int, most: int) -> float: ## `ov96_0220C768`: the pace of its sweat, 0.0 for none.
	var part_left: int = Gen4Fixed.ratio(strength, most) * 100 / Gen4Fixed.ONE
	return ((100 - part_left) * 8192 / 100) / 4096.0 if part_left <= TIRED_FROM else 0.0


func _show_zeal(before: int) -> void: ## `ov96_0220C680`, with what it was: 1 for eager, else below 1 by the zeal.
	var one: Gen4BlockSmash.Team = game.teams[0]
	if game.filling or one.state == Gen4BlockSmash.State.CHANGES:
		return
	if before == 0 or before == 1 and not one.eager:
		_zeal.visible = false
	elif before < 0 and one.zeal >= ZEAL_FROM:
		if not _zeal.visible:
			sound(Sound.ZEAL)
		_burn(_zeal, one.zeal)


static func _burn(sprite: Gen4Sprite, zeal: int) -> void: ## `ov96_0220C8B8`
	sprite.speed = maxi((zeal - ZEAL_FROM) * 4096 / 10, LEAST_PACE) / 4096.0
	sprite.play(Part.ZEAL)
	sprite.visible = true


func _show_eager(on: bool) -> void: ## `ov96_0220C7C4`, `ov96_0220C7FC`
	if on:
		_zeal.speed = 1.0
		_zeal.play(Part.FIRE, true)
		sound(Sound.FIRE)
	else:
		_zeal.visible = false


func _show_switch() -> void: ## `ov96_0220A298`
	if game.called != 0:
		sound(Sound.CALLED if game.called > 0 else Sound.NOT_NOW)
		_switch.play(Part.SWITCHED if game.called > 0 else Part.NOT_NOW)
	elif game.is_open:
		_switch.play(Part.SWITCH_SOON if _is_low else Part.SWITCH)
	else:
		_switch.play(Part.NO_SWITCH)


func _show_change(step_of: int) -> void: ## `ov96_0220B9A8`
	var one: Gen4BlockSmash.Team = game.teams[0]
	match step_of:
		Turn.SMOKE:
			_start(_smoke, Part.SMOKE)
			_bench.tell((one.now + 1) % one.mons.size())
			sound(Sound.SMOKE)
		Turn.BALL:
			_start(_ball, Part.BALL)
			_ball.speed = 0.0
			for sprite: Gen4Sprite in [_mon, _zeal, _mon_sweat]:
				sprite.visible = false
		Turn.MOVED:
			_put(_ball, Vector2i(MON.x, -8))
			sound(Sound.FALLS)
		Turn.DOWN:
			_ball.speed = Gen4Sprite.SPEED
			_smoke.play(Part.SMOKE, true)
			sound(Sound.OPENS)
		Turn.OPEN:
			_ball.visible = false
			_dress(one.now)
	if step_of > Turn.BALL and step_of <= Turn.BALL + RISES.size():
		_put(_ball, Vector2i(MON.x, RISES[step_of - Turn.BALL - 1]))
	elif step_of > Turn.MOVED and step_of <= Turn.DOWN:
		_put(_ball, Vector2i(MON.x, COMES_DOWN[step_of - Turn.MOVED - 1]))
	if step_of > Turn.BALL and step_of <= Turn.MOVED:
		_bench.step((one.now + one.mons.size() - 1) % one.mons.size())


# --- The opponents -------------------------------------------------------------------------------------------------------

func _show_place(one: Foe, told: Told) -> void: ## `ov96_0220C40C`
	if one.shown == told.now:
		_show_state(one, told)
	else:
		one.sweat.visible = false
		one.zeal.visible = false
	if one.broken != told.broken: ## `ov96_0220C0DC`
		one.broken = told.broken
		var gone: int = told.broken % Gen4BlockSmash.FULL_PILE
		one.pile.play(Part.FOE_PILE - gone / 2 if gone > 0 else Part.FOE_FULL)
		_put(one.puff, Vector2i(one.at.x, one.at.y + gone / 2 * 3))
		_start(one.puff, Part.PUFF)
	if one.turn == 0 and one.shown != told.now:
		one.next = told.now
		one.turn = 1
		one.waits = 0


func _show_state(one: Foe, told: Told) -> void: ## `ov96_0220C004`
	if told.eager:
		one.zeal.play(Part.FIRE)
		one.zeal.visible = true
	elif told.zeal >= ZEAL_FROM:
		_burn(one.zeal, told.zeal)
	else:
		one.zeal.visible = false
	var mon: Gen4BlockSmash.Mon = game.teams[one.mons[0].team].mons[told.now]
	var pace: float = _hurry(told.strength, mon.most)
	var how: Gen4Athlete.Pace = Gen4Athlete.Pace.DASH if told.eager else Gen4Athlete.Pace.RUN
	if told.strength == 0:
		one.zeal.visible = false
		how = Gen4Athlete.Pace.REST
	elif pace > 0.0:
		one.sweat.speed = pace
		how = Gen4Athlete.Pace.WALK
	if pace > 0.0:
		_put(one.sweat, one.at - Vector2i(0, 8 + TALL_ONES * int(one.big[one.shown])))
		one.sweat.play(Part.DOWN if told.strength == 0 else Part.SWEAT)
		one.sweat.visible = true
	elif not told.eager:
		one.sweat.visible = false
	one.mons[one.shown].look(Gen4Athlete.Way.DOWN, how)


func _step_turn(one: Foe) -> void: ## `ov96_0220C15C`
	one.waits += 1
	match one.turn:
		1:
			_start(one.smoke, Part.FOE_SMOKE)
			_turn(one)
		2:
			if one.waits >= 2:
				_show_foe(one, one.shown, false)
				_start(one.ball, Part.BALL)
				one.ball.speed = 0.0
				_turn(one)
		3:
			var up: int = (ABOVE - one.height) / 4
			if one.height <= ABOVE or up == 0:
				_turn(one)
			one.height += up
		4:
			if one.waits >= 4:
				_turn(one)
		5:
			one.height += absi(BELOW_TOP - one.height) / 2 + 2
			if one.height >= one.at.y:
				one.height = one.at.y
				one.ball.speed = Gen4Sprite.SPEED
				one.smoke.play(Part.FOE_SMOKE, true)
				_turn(one)
		6:
			if one.waits >= 2:
				one.ball.visible = false
				one.shown = one.next
				_show_foe(one, one.shown, true)
				_turn(one)
		7:
			one.turn = 0
	_put(one.ball, Vector2i(one.at.x, one.height))


func _turn(one: Foe) -> void:
	one.turn += 1
	one.waits = 0


# --- What each team has broken ---------------------------------------------------------------------------------------------

func _show_stack(team: int, told: Told) -> void: ## `ov96_0220A14C`
	var stacked: int = told.broken / BLOCKS_OF
	if stacked > STACKED:
		if not _fives[team][0].visible:
			for one: Gen4Sprite in _fives[team]:
				one.visible = true
			for one: Gen4Sprite in _stacks[team]:
				one.visible = false
		stacked -= STACKED
	for index: int in mini(stacked, STACKED):
		if not _stacks[team][index].visible:
			_start(_stacks[team][index], _stacks[team][index].sequence)
	_balls[team].visible = told.changes
	if told.changes:
		_iconed[team] = told.now
	for index: int in _icons[team].size():
		_icons[team][index].visible = not told.changes and index == _iconed[team]
