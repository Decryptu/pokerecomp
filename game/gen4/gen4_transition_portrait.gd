class_name Gen4TransitionPortrait
extends Gen4TransitionEffect

## Diamond and Pearl's gym leaders, Elite Four and Champion (`ov05_021EB764`, `ov05_021EBCD8`): the
## pictures the battle has, twice their size, dark until the screen flashes.

const LEADERS: int = 12 ## `ENCEFF_CUTIN_LEADER_ROARK`
const FOUR: int = 20
const LAST: int = 24
const STOPS: Dictionary[int, float] = {14: 192.0, 16: 192.0} ## Where a leader comes to rest (`ov05_021F7938`), 176 for the others.
const LEFT_COLUMNS: Array[int] = [14] ## Whose picture is cut from its very edge, not from its second tile.
const BANNER: Array[int] = [11, 12, 13]
const STRIPS: Array[int] = [14, 18, 19, 20, 21] ## Palettes, by trainer.
const STRIP: Array[int] = [15, 16, 17]
const STRIP_COLOURS: int = 12
const TILT: Array[int] = [1500, 1500, 1500, 1500, 3000] ## What the camera is lowered by (`ov05_021F7910`), and in how many frames.
const TILT_FRAMES: Array[int] = [15, 15, 15, 15, 30]
const PIECE: int = 64 ## What is shown of a picture, in pixels across and down.
const DIM: int = 10
const OWN_ROW: int = 0
const FOE_ROW: int = 1
const STRIP_ROW: int = 4
const OWN_PLACE := Vector2(46.0, 114.0)
const FOE_PLACE := Vector2(208.0, 68.0)
const BEHIND := Vector2(16.0, 36.0) ## Where a strip is from its trainer; the other way across for the foe's.


func play(kind: int) -> void:
	leaves = WHITE
	leaves_below = WHITE
	if kind < FOUR:
		await _leader(kind)
	else:
		await _champion(kind - FOUR)
	await ticked


func _picture(trainer_class: int, row: int, order: int, column: int = 1) -> Gen4Sprite: ## `ov05_021E4014`
	var whole: PackedByteArray = Gen4Pics.pixels(page.data, &"trfgra", trainer_class * 2)
	var piece := PackedByteArray()
	for line: int in PIECE:
		var from: int = line * Gen4Pics.WIDTH * 2 + column * Nds2d.TILE
		piece.append_array(whole.slice(from, from + PIECE))
	var out: Gen4Sprite = show(Gen4Cells.picture(piece, PIECE, PIECE), row, 0, order)
	out.scale = Vector2(2.0, 2.0)
	dress(row, trainer_class, DIM)
	return out


func _leader(kind: int) -> void:
	var who: int = int(foe()["class"])
	var leader: Gen4Sprite = _picture(who, FOE_ROW, 0, 0 if kind in LEFT_COLUMNS else 1)
	_let_in(leader, Rect2(0.0, 4.0, EDGE, 94.0))
	await ticked
	await after_flash(WHITE, WHITE, 1)
	await ticked
	sweep(banner(BANNER, 11, -15, true), 11)
	while not gone:
		await ticked
	await wait(11)
	var across: Gen4Tween = Gen4Tween.curved(-32.0, STOPS.get(kind, 176.0), 64.0, 4)
	leader.position = Vector2(-32.0, 68.0)
	leader.visible = true
	await follow([across], func() -> void: leader.position.x = floorf(across.at()))
	await _light_up(who, FOE_ROW)
	await wait(27)
	await ticked
	await wipe_away(0, 15, true)


func _let_in(picture: Gen4Sprite, area: Rect2) -> void: ## `ov05_021E49F0`: window 0, outside which there are no sprites.
	var frame := Node2D.new()
	frame.z_index = picture.z_index
	picture.z_index = 0
	put(frame)
	picture.reparent(frame)
	RenderingServer.canvas_item_set_custom_rect(frame.get_canvas_item(), true, area)
	RenderingServer.canvas_item_set_clip(frame.get_canvas_item(), true)


func _light_up(trainer_class: int, row: int) -> void: ## White for a moment, and the picture has its own colours.
	await ticked
	await light(0, WHITE, 3)
	dress(row, trainer_class, 0)
	await ticked
	await light(WHITE, 0, 3)


func _champion(number: int) -> void:
	var girl: int = int(battle.get("player_gender", 0))
	var who: int = int(foe()["class"])
	var own: Array[Gen4Sprite] = [_picture(girl, OWN_ROW, 0), _strip(number, 0)]
	var other: Array[Gen4Sprite] = [_picture(who, FOE_ROW, 1), _strip(number, 1)]
	await ticked
	await after_flash(WHITE, WHITE, 1)
	await ticked
	await _come_in(own, Gen4Tween.curved(-80.0, OWN_PLACE.x, 64.0, 6), OWN_PLACE.y, BEHIND)
	await _light_up(girl, OWN_ROW)
	await ticked
	await _come_in(other, Gen4Tween.curved(336.0, FOE_PLACE.x, -64.0, 6), FOE_PLACE.y, _other_side(BEHIND))
	await _light_up(who, FOE_ROW)
	await ticked
	await _tilt(TILT[number], TILT_FRAMES[number])
	await ticked
	var close: Gen4Tween = pull(-250.0, 0.0, 30)
	var apart: Gen4Tween = Gen4Tween.curved(0.0, 96.0, 0.0, 30)
	wipe(0, 30, true)
	while not gone:
		await ticked
		close.step()
		look_from(close)
		apart.step()
		_place(own, OWN_PLACE + Vector2(-apart.at(), apart.at()), BEHIND)
		_place(other, FOE_PLACE + Vector2(apart.at(), -apart.at()), _other_side(BEHIND))


static func _other_side(from: Vector2) -> Vector2:
	return Vector2(-from.x, from.y)


func _strip(number: int, side: int) -> Gen4Sprite:
	var out: Gen4Sprite = sprite(STRIP, STRIPS[number], Vector2.ZERO, false, STRIP_ROW, 0, 2 + side, STRIP_COLOURS)
	out.play(side)
	return out


static func _place(pair: Array[Gen4Sprite], at: Vector2, behind: Vector2) -> void:
	pair[0].position = at.floor()
	pair[1].position = (at + behind).floor()


func _come_in(pair: Array[Gen4Sprite], across: Gen4Tween, height: float, behind: Vector2) -> void:
	_place(pair, Vector2(across.at(), height), behind)
	for each: Gen4Sprite in pair:
		each.visible = true
	animate(pair[1], 1.0)
	await follow([across], func() -> void: _place(pair, Vector2(across.at(), height), behind))


func _tilt(by: int, frames: int) -> void:
	var angles: Vector3 = view.camera.angles if view != null else Vector3.ZERO
	var lower: Gen4Tween = Gen4Tween.whole(0, by, frames)
	await follow([lower], func() -> void:
		if view != null:
			view.camera.set_angles(angles + Vector3(lower.value * Gen4MapViewCamera.TURN, 0.0, 0.0)))
