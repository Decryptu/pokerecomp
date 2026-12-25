class_name Gen3ContestScene
extends Gen3BattleScene # The appeals' picture: [Gen3BattleStage] with the audience, the judge, the four boxes, and whoever appeals where a battler would stand.

enum Mark { SWIRL, SHOUT, TWO_SHOUTS, FIRST, FOURTH, ANY, STAR } # What the judge's bubble holds, four tiles each.

const SCREEN := Vector2i(240, 160)
const SEATS: int = Gen3ContestEffects.SEATS
const STAR: int = Gen3BattleMons.STAR
const RIVAL: int = Gen3BattleMons.RIVAL
const BOX_BANK: int = 5
const TEXT_BANK: int = 15
const TEXT_SHADOW: int = 8
const NAME_INK: int = 10
const PINK: int = 0x7E3F
const GLOW: int = 0x4BFF # The judge's eye.
const DELIGHT: int = 0x237E
const DARK: int = 12
const AUDIENCE_COLORS: Array[int] = [17, 26]
const AUDIENCE_AT: int = 0x2000
const AUDIENCE_FRAME: int = 0x1000
const AUDIENCE_BEAT: int = 7
const AUDIENCE_CYCLES: int = 9
const BOX_ROWS: int = 5
const HEARTS_AT := Vector2i(22, 2)
const HEARTS_ACROSS: int = 8
const HEART: int = 0x5012
const HEART_BEAT: int = 15
const MOST_HEARTS: int = 16
const STAR_TILE: int = 0x2034
const CIRCLE: int = 0x9080 # The status symbols, two tiles square.
const WAVE: int = 0x9084
const CROSS: int = 0x9086
const SWIRL: int = 0x9088
const SLIDER_AT := Vector2i(180, 36)
const HIDDEN_SLIDER: int = 256
const SLIDER_REACH: int = 56
const SIGN_AT := Vector2i(204, 36)
const BOX_STEP: int = 40
const METER_AT := Vector2i(30, 44)
const METER_AWAY: int = -70
const METER_SPEED: int = 1664
const METER_CELLS: int = 5
const BUBBLE_FRAMES: int = 85
const CURTAIN_SPEED: int = 7
const SYMBOLS_TAG: int = 44000
const SIGNS_TAG: int = 20006
const METER_TAG: int = 44002
const BLINK_TAG: int = 33000
const SMALL := {"shape": 0, "size": 0, "priority": 0}
const BUBBLE := {"shape": 0, "size": 1, "priority": 0}
const SIGN := {"shape": 1, "size": 1, "priority": 0}
const METER := {"shape": 1, "size": 3, "priority": 0}
const JUDGE := {"shape": 0, "size": 3, "priority": 3}
const BLINK := {"shape": 0, "size": 3, "priority": 0, "blend": 1, "affine_mode": 3, "affine": [[[256, 256, 0, 0], [Gen3AffineAnim.END, 0]], [[3, 3, 0, 15], [-3, -3, 0, 15], [3, 3, 0, 15], [-3, -3, 0, 15], [Gen3AffineAnim.END, 0]]]}
const SPINS: Array = [[[256, 256, 0, 0], [Gen3AffineAnim.END, 0]], [[256, 256, 0, 0], [-10, -10, -20, 20], [Gen3AffineAnim.END, 0]], [[56, 56, 0, 0], [10, 10, 20, 20], [Gen3AffineAnim.END, 0]]]
const VANISH: int = 1
const APPEAR: int = 2
const MARK_SOUNDS: Array[int] = [32, 31, 31, 45, 45, 45, 195]
const SE_BOO: int = 22
const SE_CONDITION_LOST: int = 38
const SE_CONDITION_GAINED: int = 91
const SE_HEART: int = 96
const SE_CURTAIN_RISE: int = 97
const SE_CURTAIN_FALL: int = 98
const SE_ICON: int = 99
const SE_TURN: int = 101
const MOVE_CURSE: int = 174
const MOVE_RETURN: int = 216
const COPYING: Array[int] = [144, 272] # Transform and Role Play.
const TWO_TURNS: Array[int] = [13, 76, 130, 143] # Razor Wind, Solar Beam, Skull Bash and Sky Attack.
const GHOST: int = 7
const AT_ITSELF: Array[int] = [2, 0x10] # `MOVE_TARGET_USER_OR_SELECTED` and `MOVE_TARGET_USER`.

var contest: Gen3Contest
var ink := PackedInt32Array() # The text bank's colours.
var sliders: Array[Gen3BattleSprite] = []
var signs: Array[Gen3BattleSprite] = []
var bubble: Gen3BattleSprite
var meter: Gen3BattleSprite
var talk: Image # The general text window's picture, which the page prints on.
var _pictures: Gen3Assets
var _tiles: Array[PackedByteArray] = [] # The interface's with each of the audience's two poses.
var _font: Gen3Font
var _ink_bytes := PackedByteArray()
var _box_colors: Array[PackedByteArray] = []
var _before: Array[int] = [0, 1, 2, 3] # `prevTurnOrder`: whose box each eye flashes in.
var _eyes: Array[Array] = [] # `[level, falling, stopping]` by seat, a level of -1 being out.
var _busy: Dictionary = {}
var _names: Array[Image] = []
var _menu: Image
var _changed: bool = false


func _init(game_data: GameData, rules: Gen3Contest) -> void:
	contest = rules
	super(game_data, {})


func _furnish() -> void: # `SetupContestGraphics`.
	_pictures = data.gen3_assets(&"contest")
	mons.contest = true
	stage.window_on = 3
	for bg: int in [0, 2, 3]:
		stage.layers[bg] = Gen3ContestLayer.new()
	_font = Gen3Font.new(data.gen3_assets(&"ui"), engine)
	for pose: int in 2:
		var tiles: PackedByteArray = _pictures.bytes("tiles").slice(0, AUDIENCE_AT)
		var audience: PackedByteArray = _pictures.bytes("audience_tiles")
		tiles.append_array(audience.slice(pose * AUDIENCE_FRAME, (pose + 1) * AUDIENCE_FRAME))
		tiles.append_array(audience.slice(AUDIENCE_FRAME))
		_tiles.append(tiles)
	_ink_bytes = (_pictures.bytes("text_palette") if engine == &"emerald" else data.gen3_assets(&"ui").bytes("text_palette")).slice(0, 32)
	for index: int in SEATS:
		_ink_bytes.encode_u16((NAME_INK + index) * 2, _ink_bytes.decode_u16(2))
		_box_colors.append(_pictures.bytes("palette").slice((BOX_BANK + index) * 32, (BOX_BANK + index + 1) * 32))
		_before[index] = contest.seats[index].turn
		_eyes.append([-1, false, false])
	_ink_bytes.encode_u16(6, PINK)
	ink = Gen3Canvas.colors(_ink_bytes)
	var words := PackedByteArray()
	words.resize(0x1000)
	stage.layers[0].fill(_tiles[0], words, Vector2i(32, 64))
	stage.layers[2].fill(_tiles[0], _pictures.bytes("map").slice(0, 0x1000), Vector2i(32, 64))
	talk = Image.create_empty(136, 32, false, Image.FORMAT_RGBA8)
	_menu = Image.create_empty(SCREEN.x, SCREEN.y, false, Image.FORMAT_RGBA8)
	names()
	copy_top_boxes()
	_place_sprites()
	stage.create_task(_flash_eyes, 30)


func _place_sprites() -> void:
	var symbols: int = sprite_palette(SYMBOLS_TAG, _pictures.bytes("symbol_palette"))
	bubble = _sprite(BUBBLE, _pictures.bytes("symbols"), symbols, Vector2i(96, 10), 29)
	bubble.invisible = true
	for seat: Gen3Contestant in contest.seats:
		var slider: Gen3BattleSprite = _sprite(SMALL, _pictures.bytes("slider_heart"), symbols, SLIDER_AT + Vector2i(0, BOX_STEP * seat.turn), 1)
		slider.affine.anims = SPINS
		sliders.append(slider)
	var board: int = sprite_palette(SIGNS_TAG, _pictures.bytes("sprite_palette"))
	var from: int = -26 if engine == &"ruby" else -28
	for seat: Gen3Contestant in contest.seats:
		var plate: Gen3BattleSprite = _sprite(SIGN, _pictures.bytes("next_turn"), board, SIGN_AT + Vector2i(0, BOX_STEP * seat.turn), 0)
		plate.subsprites = [[Vector2i(from, -4), Vector2i(32, 8), 0], [Vector2i(from + 32, -4), Vector2i(32, 8), 4]]
		plate.invisible = true
		signs.append(plate)
	meter = _sprite(METER, _pictures.bytes("applause"), sprite_palette(METER_TAG, _pictures.bytes("sprite_palette")), METER_AT, 1)
	meter.invisible = true
	stage.palette.load(_pictures.bytes("judge_palette").slice(0, 32), Gen3Palette.OBJ_OFFSET + 16)
	_sprite(JUDGE, _pictures.bytes("judge"), 1, Vector2i(112, 36), 30)


func _sprite(template: Dictionary, tiles: PackedByteArray, bank: int, at: Vector2i, subpriority: int) -> Gen3BattleSprite:
	return stage.sprites[stage.create_sprite(template, Gen3TileSheet.of_tiles(tiles.duplicate()), bank, at.x, at.y, subpriority)]


func load_backdrop() -> void: # `LoadContestBgAfterMoveAnim`.
	var audience: Gen3BattleLayer = stage.layers[3]
	audience.fill(_tiles[0], _pictures.bytes("audience_map").slice(0, 0x800), Vector2i(32, 32))
	stage.palette.load(_pictures.bytes("palette"), 0)
	stage.palette.load(_ink_bytes, TEXT_BANK * 16)
	stage.palette.set_color(0, 0)
	_load_boxes()


func _load_boxes() -> void:
	for index: int in SEATS:
		stage.palette.load(_box_colors[index], (BOX_BANK + contest.seats[index].turn) * 16)


func picture() -> Image:
	return stage.picture()


func frame() -> void: # `CB2_ContestMain`, which copies the tilemaps written to once a frame.
	super()
	flush()


func flush() -> void:
	if _changed:
		stage.layers[0].changed()
		_changed = false


func is_busy(what: StringName) -> bool: # With `hearts`, `bubble`, `meter`, `applause`, `audience`, `spin`, `sliders`, `star` or `box`.
	if what == &"sliders":
		return sliders.any(func(slider: Gen3BattleSprite) -> bool: return slider.callback.is_valid())
	return bool(_busy.get(what, false))


func _put(tile: int, area: Rect2i, step: int = 0) -> void:
	(stage.layers[0] as Gen3ContestLayer).put(tile, area, step)
	_changed = true


func _put_symbol(tile: int, seat: Gen3Contestant) -> void:
	_put(tile, Rect2i(20, seat.turn * BOX_ROWS + 2, 2, 1), signi(tile))
	_put(tile + 16 if tile != 0 else 0, Rect2i(20, seat.turn * BOX_ROWS + 3, 2, 1), signi(tile))


func text(target: Image, at: Vector2i, words: Variant, color: int, style: StringName, shadow: int = TEXT_SHADOW) -> void:
	_font.draw(target, at, words, PackedInt32Array([ink[color], ink[shadow]]), style)


func font() -> Gen3Font:
	return _font


func names() -> void: # `DrawContestantWindows`.
	var ruby: bool = engine == &"ruby"
	var style: StringName = Gen3Font.SMALL if ruby else Gen3Font.NARROW
	var rows: Array = [[talk, Vector2i(8, 120)], [_menu, Vector2i(0, SCREEN.y)]]
	for index: int in SEATS:
		var seat: Gen3Contestant = contest.seats[index]
		var shown := Image.create_empty(96, 16, false, Image.FORMAT_RGBA8)
		var owner: PackedByteArray = Gen3Text.encode("/" + seat.trainer)
		var right: int = 56 if ruby else mini(96 - _font.width(owner, style), 55)
		text(shown, Vector2i(right, 0 if ruby else 1), owner, NAME_INK + index, style)
		text(shown, Vector2i(5, 0 if ruby else 1), seat.nickname, NAME_INK + index, style)
		rows.append([shown, Vector2i(144, seat.turn * BOX_STEP)])
		if seat.turn < 2:
			rows.append([shown, Vector2i(144, SCREEN.y + seat.turn * BOX_STEP)])
	stage.layers[0].windows = rows


func copy_top_boxes() -> void: # `SwapMoveDescAndContestTilemaps`: the two boxes that stay in sight over the moves.
	for bg: int in [0, 2]:
		var layer: Gen3BattleLayer = stage.layers[bg]
		for at: int in 0x280:
			layer.map[0x500 + at] = layer.map[at]
		layer.changed()


func clear_talk() -> void: # `ContestClearGeneralTextWindow`.
	talk.fill(Color(0, 0, 0, 0))


func show_page(moves: bool) -> void:
	for bg: int in [0, 2]:
		stage.layers[bg].y = SCREEN.y if moves else 0
	for index: int in SEATS:
		if contest.seats[index].turn > 1:
			sliders[index].x = HIDDEN_SLIDER if moves else SLIDER_AT.x


func fill_hearts(who: Gen3Contestant, appeal: int, change: int) -> void: # `UpdateAppealHearts`.
	var from: int = clampi(appeal / 10, -MOST_HEARTS, MOST_HEARTS)
	var delta: int = clampi((appeal + change) / 10, -MOST_HEARTS, MOST_HEARTS) - from
	var task: Gen3BattleTask = stage.tasks[stage.create_task(_fill_heart, 20)]
	task.data[0] = absi(from)
	task.data[1] = delta
	task.data[2] = 1 if from > 0 or from == 0 and delta > 0 else -1
	task.data[3] = contest.seats.find(who)
	_busy[&"hearts"] = true


func _fill_heart(id: int) -> void: # `Task_UpdateAppealHearts`.
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[10] += 1
	if task.data[10] < HEART_BEAT:
		return
	task.data[10] = 0
	var way: int = signi(task.data[1])
	if way == 0:
		stage.destroy_task(id)
		_busy[&"hearts"] = false
		return
	var grows: bool = task.data[0] == 0 or way == task.data[2]
	var place: int = task.data[0] if grows else task.data[0] - 1
	task.data[0] += 1 if grows else -1
	task.data[1] -= way
	var tile: int = HEART + task.data[3] * 0x1000 + (0 if way > 0 else 2)
	_put(tile if grows else 0, Rect2i(HEARTS_AT + Vector2i(place % HEARTS_ACROSS, contest.seats[task.data[3]].turn * BOX_ROWS + place / HEARTS_ACROSS), Vector2i.ONE))
	if way > 0:
		sound(SE_HEART)
		sounds.append({"kind": "pitch", "pitch": place * 256, "first": true})
	else:
		sound(SE_BOO)
	if place == 0 and not grows:
		task.data[2] = -task.data[2]


func stars(who: Gen3Contestant) -> bool: # `UpdateConditionStars`: whether its condition has just changed.
	if who.mood == Gen3Contestant.Mood.SAME:
		return false
	_draw_stars(who)
	sound(SE_CONDITION_GAINED if who.mood == Gen3Contestant.Mood.GAINED else SE_CONDITION_LOST)
	who.mood = Gen3Contestant.Mood.SAME
	return true


func _draw_stars(who: Gen3Contestant) -> void:
	var lit: int = who.condition / 10
	_put(STAR_TILE, Rect2i(19, who.turn * BOX_ROWS + 2, 1, lit))
	_put(0, Rect2i(19, who.turn * BOX_ROWS + 2 + lit, 1, 3 - lit))


func status(who: Gen3Contestant) -> bool: # `DrawStatusSymbol`.
	var tile: int = 0
	if who.resistant or who.immune or who.jam_safety != 0 or who.jam_reduction != 0:
		tile = CIRCLE
	elif who.nervous:
		tile = WAVE
	elif who.out():
		tile = CROSS
	_put_symbol(tile, who)
	return tile != 0


func statuses() -> void:
	for seat: Gen3Contestant in contest.seats:
		status(seat)


func unnerved() -> void: # `DrawUnnervedSymbols`.
	for seat: Gen3Contestant in contest.seats:
		if seat.unnerved and not seat.out():
			_put_symbol(SWIRL, seat)
			sound(SE_ICON)


func judge(mark: Mark) -> void: # `DoJudgeSpeechBubble`.
	bubble.tile = mark * 4
	bubble.data[1] = 0
	bubble.invisible = false
	bubble.callback = _hold_bubble
	_busy[&"bubble"] = true
	sound(MARK_SOUNDS[mark])


func _hold_bubble(sprite: Gen3BattleSprite) -> void:
	sprite.data[1] += 1
	if sprite.data[1] > BUBBLE_FRAMES:
		sprite.invisible = true
		sprite.callback = Callable()
		_busy[&"bubble"] = false


func next_turns(shown: bool) -> void: # `ShowHideNextTurnGfx`.
	var ruby: bool = engine == &"ruby"
	var bytes: int = 64 if ruby else 32
	for index: int in SEATS:
		var seat: Gen3Contestant = contest.seats[index]
		signs[index].invisible = not shown or seat.turn_sign == 0
		if not signs[index].invisible:
			var number: PackedByteArray = _pictures.bytes("next_turn_numbers").slice(seat.next_turn * bytes, (seat.next_turn + 1) * bytes) if seat.turn_sign == 1 else _pictures.bytes("next_turn_random")
			signs[index].sheet.write(5 if ruby else 6, number)
			signs[index].y = SIGN_AT.y + BOX_STEP * seat.turn


func spin_sliders(way: int) -> void: # `AnimateSliderHearts`: [constant VANISH] or [constant APPEAR].
	for slider: Gen3BattleSprite in sliders:
		slider.affine_mode = Gen3BattleSprite.AFFINE_NORMAL
		slider.start_affine(way)
		if way == APPEAR:
			slider.animate()
			slider.invisible = false
	var task: Gen3BattleTask = stage.tasks[stage.create_task(_wait_spin, 5)]
	task.data[0] = way
	_busy[&"spin"] = true


func _wait_spin(id: int) -> void:
	if not sliders[0].affine.ended:
		return
	for slider: Gen3BattleSprite in sliders:
		slider.invisible = slider.invisible or stage.tasks[id].data[0] == VANISH
		slider.affine_mode = 0
	stage.destroy_task(id)
	_busy[&"spin"] = false


func move_sliders() -> void: # `UpdateHeartSliders`.
	for index: int in SEATS:
		sliders[index].invisible = false
		sliders[index].data[1] = clampi(contest.seats[index].total / 10 * 2, 0, SLIDER_REACH)
		sliders[index].callback = _move_slider


func _move_slider(sprite: Gen3BattleSprite) -> void:
	if sprite.x2 == sprite.data[1]:
		sprite.callback = Callable()
	else:
		sprite.x2 += signi(sprite.data[1] - sprite.x2)


func slide_meter(inward: bool) -> void: # `SlideApplauseMeterIn` and `Out`.
	if not inward and meter.invisible:
		return
	meter.x2 = METER_AWAY if inward else 0
	meter.invisible = false
	var task: Gen3BattleTask = stage.tasks[stage.create_task(_slide_meter, 10)]
	task.data[0] = 1 if inward else -1
	_busy[&"meter"] = true


func _slide_meter(id: int) -> void:
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[10] += METER_SPEED
	meter.x2 = clampi(meter.x2 + task.data[0] * (task.data[10] >> 8), METER_AWAY, 0)
	task.data[10] &= 0xFF
	if meter.x2 == (0 if task.data[0] > 0 else METER_AWAY):
		meter.invisible = task.data[0] < 0
		_busy[&"meter"] = false
		stage.destroy_task(id)


func show_applause() -> void: # `ShowAndUpdateApplauseMeter`.
	stage.create_task(_show_applause, 5)
	_busy[&"applause"] = true


func _show_applause(id: int) -> void:
	var task: Gen3BattleTask = stage.tasks[id]
	if task.data[10] == 0:
		slide_meter(true)
		task.data[10] = 1
	elif is_busy(&"meter"):
		return
	else:
		task.data[11] += 1
		if task.data[11] > 21:
			update_meter()
			_busy[&"applause"] = false
			stage.destroy_task(id)


func update_meter() -> void: # `UpdateApplauseMeter`.
	var cells: PackedByteArray = _pictures.bytes("applause_meter")
	for cell: int in METER_CELLS:
		var from: int = 64 if cell < contest.applause else 0
		meter.sheet.write(17 + cell, cells.slice(from, from + 32))
		meter.sheet.write(25 + cell, cells.slice(from + 32, from + 64))
	if contest.applause >= METER_CELLS:
		stage.create_task(_overflow, 10)


func _overflow(id: int) -> void: # `Task_ApplauseOverflowAnimation`: a full meter shines until it is emptied.
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[4] += -1 if task.data[3] != 0 else 1
	var color: int = Gen3Palette.OBJ_OFFSET + meter.palette * 16 + 8
	stage.palette.blend(color, 1, task.data[4], 0x7FFF)
	if task.data[4] == 0 or task.data[4] == 16:
		task.data[3] ^= 1
		if contest.applause < METER_CELLS:
			stage.palette.blend(color, 1, 0, 0)
			stage.destroy_task(id)


func light(pleased: bool, back: bool = false) -> void: # `BlendAudienceBackground`.
	var level: int = contest.applause * 3 if pleased else DARK
	var task: Gen3BattleTask = stage.tasks[stage.create_task(_light, 10)]
	task.data[0] = DELIGHT if pleased else 0
	task.data[1] = level if back else 0
	task.data[2] = 0 if back else level


func _light(id: int) -> void:
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[1] += signi(task.data[2] - task.data[1])
	for color: int in AUDIENCE_COLORS:
		stage.palette.blend(color, 1, task.data[1], task.data[0])
	if task.data[1] == task.data[2]:
		stage.destroy_task(id)


func cheer() -> void: # `AnimateAudience`.
	stage.create_task(_cheer, 15)
	_busy[&"audience"] = true


func _cheer(id: int) -> void:
	var task: Gen3BattleTask = stage.tasks[id]
	task.data[10] += 1
	if task.data[10] <= AUDIENCE_BEAT:
		return
	task.data[10] = 0
	task.data[11] += 1
	stage.layers[3].tiles = _tiles[task.data[11] & 1]
	stage.layers[3].changed()
	if task.data[11] == AUDIENCE_CYCLES * 2:
		_busy[&"audience"] = false
		stage.destroy_task(id)


func watch(who: Gen3Contestant) -> void: # `StartStopFlashJudgeAttentionEye`.
	var eye: Array = _eyes[contest.seats.find(who)]
	if who.watched:
		eye.assign([0, false, false])
	else:
		eye[2] = true


func _flash_eyes(_id: int) -> void: # `Task_FlashJudgeAttentionEye`, and `Task_StopFlashJudgeAttentionEye`, which waits for the dark.
	for index: int in SEATS:
		var eye: Array = _eyes[index]
		if eye[0] >= 0:
			eye[0] += -1 if eye[1] else 1
			if eye[0] == 16 or eye[0] == 0:
				eye[1] = not eye[1]
			_shine(index, eye[0])
		if eye[2] and eye[0] <= 0:
			eye.assign([-1, false, false])
			_shine(index, 0)


func _shine(index: int, level: int) -> void:
	stage.palette.blend((BOX_BANK + _before[index]) * 16 + 6, 2, level, GLOW)


func blink(who: Gen3Contestant) -> void: # `CreateContestantBoxBlinkSprites` and `BlinkContestantBox`.
	var index: int = contest.seats.find(who)
	stage.palette.load(_box_colors[index], Gen3Palette.OBJ_OFFSET + sprite_palette(BLINK_TAG, _box_colors[index]) * 16)
	var pair: Array[Gen3BattleSprite] = []
	for half: int in 2:
		var part: Gen3BattleSprite = _sprite(BLINK, _box_tiles(Vector2i(19 + half * 8, who.turn * BOX_ROWS)), sprite_palette(BLINK_TAG, _box_colors[index]), Vector2i(184 + half * 64, who.turn * BOX_STEP + 32), 29)
		part.start_affine(1)
		pair.append(part)
	pair[0].data[0] = pair[1].id
	pair[0].callback = _blink
	stage.set_blend(0, Gen3BattleStage.ALPHA)
	stage.set_alpha(7, 9)
	_busy[&"box"] = true
	sound(SE_TURN)


func _box_tiles(from: Vector2i) -> PackedByteArray: # `CopySpriteTiles` of a box's half, whose last three rows stay blank.
	var out := PackedByteArray()
	out.resize(64 * GbaTiles.TILE_BYTES)
	for cell: int in BOX_ROWS * 8:
		var word: int = stage.layers[2].word_at(from + Vector2i(cell % 8, cell / 8)) if from.x + cell % 8 < 32 else 0
		for row: int in 8:
			var pixels: int = _tiles[0].decode_u32((word & 0x3FF) * GbaTiles.TILE_BYTES + (7 - row if word & Gen3Canvas.VFLIP != 0 else row) * 4)
			if word & Gen3Canvas.HFLIP != 0:
				var turned: int = 0
				for pixel: int in 8:
					turned |= (pixels >> pixel * 4 & 15) << (28 - pixel * 4)
				pixels = turned
			out.encode_u32((cell * 8 + row) * 4, pixels)
	return out


func _blink(sprite: Gen3BattleSprite) -> void:
	var other: Gen3BattleSprite = stage.sprites[sprite.data[0]]
	if sprite.invisible:
		stage.reset_blend()
		_busy[&"box"] = false
		stage.destroy_sprite(other)
		stage.destroy_sprite(sprite)
	elif sprite.affine.ended and other.affine.ended:
		sprite.invisible = true
		other.invisible = true


func bring_in(who: Gen3Contestant) -> void: # `CreateContestantSprite`, from the right.
	var star: Gen3BattleSprite = mons.enter(STAR, who.row())
	mons.aim({})
	star.invisible = false
	star.x2 = 120
	star.callback = _slide_in
	_busy[&"star"] = true


func _slide_in(sprite: Gen3BattleSprite) -> void:
	if sprite.x2 != 0:
		sprite.x2 -= 2
		return
	sprite.data[7] += 1
	if sprite.data[7] == 31:
		sprite.data[7] = 0
		sprite.callback = Callable()
		_busy[&"star"] = false


func send_out() -> void:
	mons.sprite(STAR).callback = _slide_out
	_busy[&"star"] = true


func _slide_out(sprite: Gen3BattleSprite) -> void:
	sprite.x2 -= 6
	if sprite.x + sprite.x2 < -32:
		mons.leave(STAR)
		_busy[&"star"] = false


func perform(who: Gen3Contestant, turn: int) -> void: # `SetMoveSpecificAnimData` and `DoMoveAnim`.
	var types: Array = data.species(who.species).get("types", [])
	mons.aim(contest.seats[who.target].row() if who.move in COPYING else {})
	var target: int = STAR if int(data.move(who.move).get("target", 0)) in AT_ITSELF else RIVAL
	vm.launch(&"move", Gen3BattleAnimAssets.shown_as(data, who.move), {"attacker": STAR, "target": target, "friendship": 255 if who.move == MOVE_RETURN else 0,
		"turn": int(who.move == MOVE_CURSE and not GHOST in types or turn != 0)})


func hang_curtain() -> void: # `SetBgForCurtainDrop`.
	var curtain: Gen3BattleLayer = stage.layers[1]
	curtain.fill(_tiles[0], _pictures.bytes("curtain_map").slice(0, 0x800), Vector2i(32, 64))
	curtain.x = SCREEN.x
	curtain.y = SCREEN.y
	_set_depths(0, 1)


func drop_curtain(raised: bool = true) -> void:
	stage.layers[1].x = 0
	stage.layers[1].y = SCREEN.y if raised else 0
	if raised:
		sound(SE_CURTAIN_FALL)


func fall() -> bool: # Whether the curtain is down.
	stage.layers[1].y = maxi(stage.layers[1].y - CURTAIN_SPEED, 0)
	return stage.layers[1].y == 0


func rise() -> bool:
	stage.layers[1].y += CURTAIN_SPEED
	return stage.layers[1].y > SCREEN.y


func strike_curtain() -> void: # `UpdateContestantBoxOrder`.
	stage.layers[1].clear()
	stage.layers[1].x = 0
	stage.layers[1].y = 0
	_set_depths(1, 0)


func _set_depths(curtain: int, rest: int) -> void:
	stage.layers[1].priority = curtain
	for sprite: Gen3BattleSprite in sliders + signs:
		sprite.priority = rest
	if rest == 1:
		show_boxes(false)


func show_boxes(front: bool) -> void:
	for bg: int in [0, 2]:
		stage.layers[bg].priority = 0 if front else 1


func new_round() -> void: # `Task_ResetForNextRound`, the turns being the next round's.
	for index: int in SEATS:
		var seat: Gen3Contestant = contest.seats[index]
		_before[index] = seat.turn
		_put(0, Rect2i(HEARTS_AT + Vector2i(0, index * BOX_ROWS), Vector2i(HEARTS_ACROSS, 2)))
		_draw_stars(seat)
		sliders[index].y = SLIDER_AT.y + BOX_STEP * seat.turn
	_load_boxes()
	names()
	next_turns(true)


func draw_moves(summary: Gen3SummaryFacts, choice: int) -> void: # `Task_ShowMoveSelectScreen` and `PrintContestMoveDescription`.
	var who: Gen3Contestant = contest.seats[Gen3Contest.PLAYER]
	var ruby: bool = engine == &"ruby"
	_menu.fill(Color(0, 0, 0, 0))
	for slot: int in who.moves.size():
		if who.moves[slot] != 0:
			var tint: Vector2i = _move_ink(who, who.moves[slot])
			text(_menu, Vector2i(4 if ruby else 13, 88 + slot * 16 + int(not ruby)), String(data.move(who.moves[slot])["name"]), tint.x, Gen3Font.NORMAL if ruby else Gen3Font.NARROW, tint.y)
	var move: int = who.moves[choice]
	var facts: Vector2i = summary.contest(move)
	var tile: int = [0x4040, 0x4045, 0x404A, 0x406A, 0x408A][facts.y]
	_put(tile, Rect2i(11, 31, 5, 1), 1)
	_put(tile + 16, Rect2i(11, 32, 5, 1), 1)
	for jam: int in 2:
		var full: int = mini(summary.hearts(move, jam == 1), HEARTS_ACROSS)
		_put([0x5012, 0x5014][jam], Rect2i(21, 31 + jam, full, 1))
		_put([0x5035, 0x5036][jam], Rect2i(21 + full, 31 + jam, HEARTS_ACROSS - full, 1))
	text(_menu, Vector2i(128, 88 + int(not ruby)), "/", 15, Gen3Font.NORMAL)
	text(_menu, Vector2i(88, 120 + int(not ruby)), summary.text("contest_text", facts.x), 15, Gen3Font.NORMAL)
	_draw_arrow(choice)


func _draw_arrow(choice: int) -> void: # Ruby has its menu cursor's box instead.
	if engine == &"ruby":
		var cursor: Image = Gen3BattleBox.cursor(assets.bytes("menu_cursor"), 72)
		_menu.blend_rect(cursor, Rect2i(Vector2i.ZERO, cursor.get_size()), Vector2i(3, 88 + choice * 16))
		return
	var desk: Gen3ContestLayer = stage.layers[2]
	for slot: int in 4:
		for row: int in 2:
			desk.put(55 + row * 2 if slot == choice else 11, Rect2i(0, 31 + slot * 2 + row, 2, 1), 1)
	desk.changed()


func _move_ink(who: Gen3Contestant, move: int) -> Vector2i: # A name's colour and its shadow's: what would complete a combo, and what would bore.
	if who.last_move != 0 and who.combines() and who.watched and contest.combo(who.last_move, move):
		return Vector2i(3, 2)
	return Vector2i(8 if who.last_move == move and contest.effect_of(move) != Gen3ContestEffects.UNBORING else 15, TEXT_SHADOW)
