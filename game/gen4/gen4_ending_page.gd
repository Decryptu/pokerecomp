class_name Gen4EndingPage
extends Gen4Page

## What the pages of a game's end share: each is told in [method _play], which waits on [signal stepped],
## and moves by the screen's own sixtieths as the tasks of `SysTask_ExecuteOnVBlank` do.

signal stepped ## Another 30 Hz step has begun.
signal ticked ## A vertical blank, [constant TICKS] to a step and after what the step does.

const TICKS: int = 2 ## Vertical blanks to a step.
const SCAN: int = 0x30 ## Where a trainer's scrambled picture starts in its file.

var state: Gen4State
var pad := Gen4Pad.new() ## This step's.
var _started: bool = false


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	top.brightness = DARK
	bottom.brightness = DARK


func _play() -> void: ## From the first step to [method Gen4Page.finish].
	pass


func _step_scene() -> void: ## What goes on whatever is waited for.
	pass


func _tick_scene() -> void: ## The same, sixty times a second.
	pass


func step(now: Gen4Pad) -> void:
	pad = now
	if _started:
		stepped.emit()
	else:
		_started = true
		_play()
	_step_scene()
	for tick: int in TICKS:
		_tick_scene()
		ticked.emit()


func wait(steps: int) -> void:
	for index: int in steps:
		await stepped


func wait_ticks(ticks: int) -> void:
	for tick: int in ticks:
		await ticked


func lit() -> void: ## Until no fade runs.
	while fading():
		await stepped


func pressed() -> bool: ## A or B, as the ceremonies end with.
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.B)


func stand(picture: Array, at: Vector2i, priority: int, order: int) -> Gen4Sprite: ## `[cells, colours]` on the top screen, with a palette of its own.
	var out: Gen4Sprite = top.sprite(picture[0], 0, at, priority, order)
	out.palette = Gen4Palette.new(Gen4Palette.ROW)
	out.palette.put(picture[1])
	return out


static func player_picture(from: GameData, gender: int) -> Array: ## `[cells, colours]` of the player as a trainer: the first two classes.
	var family: StringName = Gen4Layout.family(from.id)
	var count: int = Gen4TransitionEffect.CLASS_FILES[family]
	var scan: PackedByteArray = from.gen4_files().unpacked(&"trfgra", gender * count + (0 if family == &"diamond" else count - 1))
	return [
		Gen4Pics.frames(Nds2d.nibbles(Gen4Pics.decrypted(scan.slice(SCAN, SCAN + Gen4Pics.PIXELS / 2), family != &"platinum"))),
		Nds2d.palette(from.gen4_files().unpacked(&"trfgra", gender * count + 1)),
	]


func slide(ticks: int, show: Callable) -> void: ## [param show] is told how much of the way, 0.0 to 1.0, has gone by after each step.
	for tick: int in range(TICKS, ticks + TICKS, TICKS):
		show.call(minf(tick / float(ticks), 1.0))
		await stepped


static func between(from: int, to: int, part: float) -> int: ## `HallOfFameMovement_Run`, in whole pixels.
	return floori(lerpf(from, to, part))


func party_words() -> Dictionary: ## The slots of the line under the team: who, number, hours and minutes.
	return {0: state.player_name, 1: "%05d" % (state.trainer_id & 0xFFFF), 2: str(state.play_seconds / 3600), 3: "%02d" % (state.play_seconds / 60 % 60)}
