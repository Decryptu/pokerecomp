@abstract class_name Gen4TransitionEffect
extends RefCounted

## What the pictures before a battle are made of (`overlay005/encounter_effect.c`). An effect is a
## coroutine that goes on at each [signal ticked], as its task does in every frame; those it starts
## take their first turn a frame later, as tasks do. [signal settled] is the frame's end, where the
## games touch the hardware, and what is started before it still hears it.

signal ticked
signal settled

const ARCHIVE: StringName = &"field_encounteffect"
const DARK: int = Gen4Page.DARK
const WHITE: int = Gen4Page.WHITE
const LINES: int = Gen4Surface.SIZE.y
const EDGE: int = Gen4Surface.SIZE.x - 1 ## As far right as a hardware window goes.
const WHOLE_TURN: int = 0xFFFF
const CLASS_FILES: Dictionary[StringName, int] = {&"diamond": 2, &"platinum": 5, &"heartgold": 5} ## Of `trfgra` for each class of trainer.
const CLASS_COLOURS: int = 1
const TEXT_COLOURS: Dictionary[StringName, int] = {&"platinum": 11, &"heartgold": 16}
const GRAINY: String = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D colours : filter_nearest;
uniform int first = 0;
uniform int grain = 1;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 from = UV - vec2(ivec2(at) % grain) * TEXTURE_PIXEL_SIZE;
	int index = min(from.x, from.y) < 0.0 ? 0 : int(texture(TEXTURE, from).r * 255.0 + 0.5);
	COLOR.rgb = texelFetch(colours, ivec2(index + first, 0), 0).rgb;
	COLOR.a = index == 0 ? 0.0 : 1.0;
}
"""

static var _grainy: Shader

var page: Gen4Page
var family: StringName
var battle: Dictionary
var top: Gen4Surface
var view: Gen4MapView ## The field behind the top screen; null where it is something else.
var lens := Gen4TransitionLens.new()
var curtain := Gen4TransitionCurtain.new()
var colours := Gen4Palette.new() ## The sprites'.
var done: bool = false
var leaves: int = DARK ## The colour the top screen is left in.
var leaves_below: int = DARK
var flashed: bool = false ## The last [method flash] is over.
var gone: bool = false ## Nothing is left of the screen a [method slice], a [method split] or a [method wipe] took away.
var _slices: Gen4Tween
var _thick: int = 0
var _nodes: Array[Node2D] = []
var _seen_from: Array = []


func _init(over: Gen4Page, setup: Dictionary) -> void:
	page = over
	family = Gen4Layout.family(page.data.id)
	battle = setup
	top = over.top
	view = over.scenes[0] as Gen4MapView
	if view != null:
		_seen_from = [view.camera.distance, view.camera.angles, view.camera.half_view]
	put(lens)
	put(curtain)


@abstract func play(kind: int) -> void ## To the frame in which the task tells the field it is done.


func start(kind: int) -> void: ## The first turn of its task, which is nobody's [method step].
	_go(kind)
	settled.emit()


func _go(kind: int) -> void:
	await play(kind)
	done = true


func step() -> void:
	ticked.emit()
	settled.emit()
	colours.flush()


func put(node: Node2D) -> Node2D: ## On the top screen until the effect is over.
	_nodes.append(node)
	top.add_child(node)
	return node


## The screens are left all of one colour, and everything else as it was before.
func finish() -> void:
	ticked.emit() # A loop that runs as long as the effect does sees that it is over.
	top.brightness = leaves
	page.bottom.brightness = leaves_below
	top.cover([])
	for node: Node2D in _nodes:
		node.queue_free()
	_nodes.clear()
	if view != null:
		view.camera.set_distance(_seen_from[0])
		view.camera.set_angles(_seen_from[1])
		view.camera.set_half_view(_seen_from[2])


func wait(frames: int) -> void:
	for frame: int in frames:
		await ticked


func beside(tweens: Array[Gen4Tween], show: Callable) -> void: ## From this very frame on, after its caller's turn in each: the caller hears of the end a frame late.
	var first: bool = true
	while true:
		for tween: Gen4Tween in tweens:
			tween.step()
		show.call()
		if tweens[0].done:
			return
		if first:
			await settled
		first = false
		await ticked


func follow(tweens: Array[Gen4Tween], show: Callable) -> void: ## From the next frame on, until the first of them is there.
	while not tweens[0].done:
		await ticked
		for tween: Gen4Tween in tweens:
			tween.step()
		show.call()


## `EncounterEffect_Flash`: the top screen goes to a colour and back, while the bottom one goes dark or white for good.
func flash(colour: int, below: int = DARK, times: int = 2) -> void:
	flashed = false
	_dim_bottom(below)
	await settled # It comes after its caller from here on, who hears of its end a frame late.
	await ticked
	for way: int in times * 2:
		await ticked
		var fade: Gen4Tween = Gen4Tween.whole(0, colour, 3) if way % 2 == 0 else Gen4Tween.whole(colour, 0, 3)
		await follow([fade], func() -> void: top.brightness = fade.value)
	await ticked
	flashed = true


func _dim_bottom(to: int) -> void:
	var fade: Gen4Tween = Gen4Tween.whole(0, to, 8)
	await follow([fade], func() -> void: page.bottom.brightness = fade.value)


func after_flash(colour: int, below: int = DARK, times: int = 2) -> void: ## A flash that nothing else goes on under.
	flash(colour, below, times)
	while not flashed:
		await ticked


func light(from: int, to: int, steps: int) -> void: ## The top screen's brightness, from the next frame on.
	var fade: Gen4Tween = Gen4Tween.whole(from, to, steps)
	await follow([fade], func() -> void: top.brightness = fade.value)


func wipe(type: int, steps: int, white: bool = false) -> void: ## `StartScreenFade` of the top screen, as [method Gen4Page.wipe] times it.
	gone = false
	var last: int = Gen4Wipe.last(type, steps)
	for step_of: int in last + 2:
		var at: int = mini(step_of, last)
		if type == 0:
			top.brightness = Gen4Wipe.brightness(0, WHITE if white else DARK, at, steps)
		else:
			top.cover(Gen4Wipe.covered(type, at, steps), Color.WHITE if white else Color.BLACK)
		if step_of <= last:
			await settled
	gone = true


func wipe_away(type: int, steps: int, white: bool = false) -> void: ## [method wipe], and the wait for its end.
	wipe(type, steps, white)
	while not gone:
		await ticked


func pull(by: float, rate: float, steps: int) -> Gen4Tween: ## The camera's distance on its way, for [method look_from].
	var from: float = view.camera.distance if view != null else 0.0
	return Gen4Tween.curved(from, from + by, rate, steps)


func look_from(distance: Gen4Tween) -> void:
	if view != null:
		view.camera.set_distance(distance.at())


## `EncounterEffect_ScreenSlice`: bands [param thick] lines high go apart, one to the left and the next to the right. Asked
## again on the way it takes the new numbers (`ScreenSliceEffect_Modify`).
func slice(thick: int, steps: int, from: float, to: float, rate: float) -> void:
	var running: bool = _slices != null and not gone
	_slices = Gen4Tween.curved(from, to, rate, steps)
	_thick = thick
	if running:
		return
	gone = false
	await settled
	while not _slices.done:
		await settled
		_slices.step()
		_show_slices()
	await settled
	_hide_all()


func _show_slices() -> void:
	var moved := PackedInt32Array()
	moved.resize(LINES)
	var parts: Array[Rect2i] = []
	var off: int = _slices.value >> NdsFixed.SHIFT
	for line: int in range(0, LINES, _thick):
		var left: int = off if line / _thick % 2 == 0 else -_slices.value >> NdsFixed.SHIFT
		var tall: int = mini(_thick, LINES - line)
		for each: int in tall:
			moved[line + each] = left
		parts.append(Rect2i(EDGE - absi(off), line, 1 + absi(off), tall) if left >= 0 else Rect2i(0, line, 1 + absi(off), tall))
	lens.shift(moved)
	top.cover(parts)


func _hide_all() -> void:
	top.cover([Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)])
	gone = true


## `EncounterEffect_ScreenSplit`: the upper half is taken away to the left and the lower one to the right, both getting lower.
func split(steps: int, rate: float) -> void:
	gone = false
	var across: Gen4Tween = Gen4Tween.curved(0, EDGE, rate, steps)
	var down: Gen4Tween = Gen4Tween.curved(0, LINES / 2, rate, steps)
	await settled
	while not across.done:
		await settled
		across.step()
		down.step()
		var x: int = across.value >> NdsFixed.SHIFT
		var tall: int = LINES / 2 - (down.value >> NdsFixed.SHIFT)
		top.cover([Rect2i(EDGE - x, 0, 1 + x, tall), Rect2i(0, tall, EDGE + 1, LINES - 2 * tall), Rect2i(0, LINES - tall, x, tall), Rect2i(EDGE, LINES - tall, 1, tall)])
	await settled
	_hide_all()


func banner(files: Array, tall: int, by: int, from_left: bool = false) -> Gen4TransitionBanner: ## [param files] are its palette, its tiles and its map; [param by] is how far it runs in each frame.
	var out := Gen4TransitionBanner.new()
	out.tall = tall
	out.from_left = from_left
	out.z_index = Gen4Surface.plane(3, 0) + 5
	_draw_on(out, files)
	_run(out, by)
	return out


func backdrop(files: Array, height: int, tiles: Vector2i = Vector2i(32, 32)) -> Gen4Layer: ## Another background from the same three files, hidden until it is wanted; [param height] is its `z_index`, [param tiles] the size of its map.
	var out := Gen4Layer.new()
	out.resize(tiles.x, tiles.y)
	out.z_index = height
	out.visible = false
	_draw_on(out, files)
	out.palette.flush()
	return out


func _draw_on(out: Gen4Layer, files: Array) -> void:
	out.palette = Gen4Palette.new()
	out.palette.load(page.files, ARCHIVE, files[0])
	out.load_tiles(page.files, ARCHIVE, files[1])
	out.load_map(page.files, ARCHIVE, files[2])
	put(out)


func veil(colour: Color) -> void: ## Over the 3D scene and what is behind it, under all else.
	var shade := Polygon2D.new()
	shade.polygon = PackedVector2Array([Vector2.ZERO, Vector2(Gen4Surface.SIZE.x, 0), Vector2(Gen4Surface.SIZE), Vector2(0, LINES)])
	shade.color = colour
	shade.z_index = Gen4Surface.plane(3, 0)
	put(shade)


func _run(strip: Gen4TransitionBanner, by: int) -> void:
	while not done:
		await ticked
		strip.scroll = Vector2i((strip.scroll.x + by) % (Gen4Surface.SIZE.x * 2), 0)


func sweep(strip: Gen4TransitionBanner, steps: int) -> void: ## `ov5_021DED20`: lets it in.
	gone = false
	var edge: Gen4Tween = Gen4Tween.whole(0, EDGE, steps) if strip.from_left else Gen4Tween.whole(EDGE, 0, steps)
	await settled
	strip.open_to(edge.value)
	while not edge.done:
		await settled
		edge.step()
		strip.open_to(edge.value)
	await settled
	strip.open_whole()
	gone = true


## `ScreenScrollManager_ScrollX`: a wave of [param turns] on the screen, [param height] pixels each way, that runs down it until
## the effect ends, [param speed] hundredths of a line a frame. [param paired] sends every other pair of lines the other way
## (`ScreenShakeEffect_InvertBuffer`).
func wave(turns: int, height: int, paired: bool = false, speed: int = 800) -> void:
	var table := PackedInt32Array()
	for line: int in LINES:
		table.append(NdsFixed.times(NdsFixed.sine(0xFFFF / LINES * turns * line), height * NdsFixed.ONE) >> NdsFixed.SHIFT)
	var at: int = 0
	while not done:
		await ticked
		var moved := PackedInt32Array()
		for line: int in LINES:
			var off: int = table[(at / 100 + line) % LINES]
			moved.append(-off if paired and line / 2 % 2 == 1 else off)
		lens.shift(moved)
		at = (at + speed) % (LINES * 100)


## A sprite of the effects' own archive: [param members] are its characters, its cells and its animations, [param colours_of] its palette, put in [param row].
func sprite(members: Array, colours_of: int, at: Vector2, shown: bool = false, row: int = 0, priority: int = 0, order: int = 0, rows: int = 1) -> Gen4Sprite:
	colours.load(page.files, ARCHIVE, colours_of, row, rows)
	var out: Gen4Sprite = show(Gen4Cells.open(page.files, ARCHIVE, members[0], members[1], members[2]), row, priority, order)
	out.position = at
	out.visible = shown
	return out


func show(cells: Gen4Cells, row: int, priority: int = 0, order: int = 0) -> Gen4Sprite: ## Hidden until it is wanted.
	var out := Gen4Sprite.new()
	out.palette = colours
	out.row = row
	out.visible = false
	out.z_index = Gen4Surface.plane(priority, 0) + Gen4Surface.SPRITES + 40 - order
	out.show_cells(cells)
	put(out)
	return out


func animate(moving: Gen4Sprite, speed: float) -> void: ## `Sprite_SetAnimateFlag` and `Sprite_SetAnimSpeed`, until the effect is over.
	moving.speed = speed
	while not done:
		moving.step()
		await ticked


func dress(row: int, trainer_class: int, dark: int) -> void: ## `EncounterEffect_BlendTrainerSpritePltt`: the colours a trainer has in battle.
	tint(row, &"trfgra", trainer_class * CLASS_FILES[family] + CLASS_COLOURS, dark)


func portray(row: int, files: int, trainer_class: int, dark: int) -> void: ## Someone's picture among these: HeartGold keeps to the palette it has here, the first of [param files].
	if family == &"heartgold":
		tint(row, ARCHIVE, files, dark)
	else:
		dress(row, trainer_class, dark)


func tint(row: int, archive: StringName, member: int, dark: int) -> void: ## A palette, [param dark] sixteenths of the way to black.
	var own := Gen4Palette.new()
	own.load(page.files, archive, member, row, 1)
	colours.blend(row * Gen4Palette.ROW, Gen4Palette.ROW, Color.BLACK, dark, own.bytes)


func foe() -> Dictionary:
	return Gen4BattleSetup.trainer(page.data, battle, int(battle.get("trainer_a", 0)))


func label(text: String, at: Vector2, tiles: Vector2i) -> Gen4Window: ## A line of text over the pictures of a trainer.
	var out := Gen4Window.new(tiles)
	out.palette = Gen4Palette.new(Gen4Palette.ROW)
	out.palette.load(page.files, ARCHIVE, TEXT_COLOURS[family], 0, 1)
	out.position = at
	out.z_index = Gen4Surface.plane(0, 1)
	out.visible = false
	out.colours(1, 2, 0)
	out.write(Gen4Font.of(page.data), text)
	put(out)
	return out


static func turn(sprite_of: Gen4Sprite, angle: int) -> void: ## `Sprite_SetAffineZRotation`, clockwise.
	sprite_of.rotation = (angle & 0xFFFF) * TAU / 65536.0


func coarsen(sprite_of: Gen4Sprite, size: int) -> void: ## `G2_SetOBJMosaicSize`: a pixel of every [param size] and one is shown, across and down.
	var paint: ShaderMaterial = sprite_of.material
	if paint.shader != _grainy or _grainy == null:
		if _grainy == null:
			_grainy = Shader.new()
			_grainy.code = GRAINY
		paint = ShaderMaterial.new()
		paint.shader = _grainy
		paint.set_shader_parameter(&"colours", colours.texture)
		paint.set_shader_parameter(&"first", sprite_of.row * Gen4Palette.ROW)
		sprite_of.material = paint
	paint.set_shader_parameter(&"grain", size + 1)


static func see_through(sprite_of: Gen4Sprite, sixteenths: int) -> void: ## `G2_ChangeBlendAlpha`
	sprite_of.modulate.a = sixteenths / 16.0
