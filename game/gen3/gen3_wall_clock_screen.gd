class_name Gen3WallClockScreen
extends Gen3MenuScreen # wallclock.c. Options: `mode` "set" or "view", `gender`, `time` ({`hours`, `minutes`}, or a Callable giving them each frame), `frame`. It finishes with `action` "set" or "close" and the `hours` and `minutes` shown.

const MIDDLE := Vector2i(120, 80)
const FIRST_HOUR: int = 10
const PLATES: Array[int] = [128, 132] # The first tile of AM's and of PM's plate.
const PLATE_RADIUS: int = 30
const LABEL := Rect2i(24, 16, 6, 2)
const QUESTION := Rect2i(3, 17, 24, 2)
const ANSWERS := Rect2i(24, 9, 5, 4)

var hours: int = FIRST_HOUR
var minutes: int = 0
var minute_angle: int = 0
var hour_angle: int = 0
var plates: Array[int] = [90, 45] # Each plate's degrees around the middle; the one at 90 shows through the face.
var viewing: bool = false
var _direction: int = 0
var _speed: int = 0
var _images: Dictionary = {}


func _init(game_data: GameData, screen_options: Dictionary = {}) -> void:
	super(game_data, Gen3EventData.new(game_data.id), screen_options)
	viewing = String(options.get("mode", "set")) == "view"
	if viewing:
		_read_time()
		plates.assign([135, 90] if hours >= 12 else [90, 45])
	_point()
	fade_in(_run_view if viewing else _run_set)


func _read_time() -> void: # `InitClockWithRtc`.
	var given: Variant = options.get("time", {})
	var time: Dictionary = given.call() if given is Callable else given
	hours = int(time.get("hours", 0))
	minutes = int(time.get("minutes", 0))


func _point() -> void:
	minute_angle = minutes * 6
	hour_angle = hours % 12 * 30 + minutes / 10 * 5


func _run_view() -> void:
	_read_time()
	_point()
	if PokeButton.A in pressed or PokeButton.B in pressed:
		_leave("close")


func _run_set() -> void: # `Task_SetClock_HandleInput`: a minute is six degrees, in one to six frames.
	if minute_angle % 6 != 0:
		_move_hand()
		return
	_point()
	if PokeButton.A in pressed:
		_ask()
		return
	_direction = 1 if PokeButton.RIGHT in held else (-1 if PokeButton.LEFT in held else 0)
	if _direction == 0:
		_speed = 0
		return
	_speed = mini(_speed + 1, 0xFF)
	_move_hand()
	var time: int = posmod(hours * 60 + minutes + _direction, 24 * 60)
	hours = time / 60
	minutes = time % 60


func _move_hand() -> void:
	minute_angle = posmod(minute_angle + _direction * degrees_at(_speed), 360)


static func degrees_at(speed: int) -> int: # `CalcMinHandDelta`: how far the hand goes a frame once [param speed] minutes went by.
	return 6 if speed > 60 else (3 if speed > 30 else (2 if speed > 10 else 1))


func _ask() -> void: # The answer starts on NO.
	var window: Gen3MenuWindow = open(&"message", QUESTION)
	window.text(Vector2i(0, metrics["message_top"]), words("clock_correct"))
	choose(&"yes_no", ANSWERS, [words("yes"), words("no")], func(row: int) -> void:
		if row == 0:
			_leave("set")
			return
		windows.clear()
		task(_run_set), {"wrap": false, "cursor": 1})


func _leave(action: String) -> void:
	leave({"action": action, "hours": hours, "minutes": minutes})


func animate() -> void: # `SpriteCB_AMIndicator` and `SpriteCB_PMIndicator`.
	for plate: int in 2:
		plates[plate] = _swung(plates[plate], 90 - plate * 45, hours >= 12)


static func _swung(angle: int, first: int, afternoon: bool) -> int: # A plate leaves slowly and arrives fast, 45 degrees from [param first].
	var past: int = angle - first
	if afternoon:
		return angle + (0 if past >= 45 else (5 if past >= 15 else 1))
	return angle - (0 if past <= 0 else (5 if past <= 30 else 1))


func draw(canvas: Gen3Canvas) -> void:
	var assets: Gen3Assets = data.gen3_assets(&"wall_clock")
	var face_palette: PackedByteArray = assets.bytes("palette_%d" % int(options.get("gender", 0)))
	canvas.fill(Rect2i(Vector2i.ZERO, canvas.image.get_size()), Gen3Canvas.colors(face_palette, true)[0])
	for plate: int in [0, 1]:
		var way := Vector2(cos(deg_to_rad(plates[plate])), sin(deg_to_rad(plates[plate]))) * PLATE_RADIUS
		canvas.draw(_image("plate_%d" % plate, _sprite.bind(PLATES[plate], 4, 2)), MIDDLE - Vector2i(8, 8) + Vector2i(way))
	canvas.draw(_image("face", func() -> Image: return Gen3Canvas.tilemap(assets.bytes("face_tiles"), assets.bytes("face_view" if viewing else "face_set"), Gen3Canvas.colors(face_palette), Vector2i(30, 20), {"stride": 32})), Vector2i.ZERO)
	if assets.has("label_palette"):
		canvas.draw(_image("label", _label), LABEL.position * 8)
	_draw_hand(canvas, 0, minute_angle)
	_draw_hand(canvas, 1, hour_angle)


func _draw_hand(canvas: Gen3Canvas, hand: int, angle: int) -> void:
	var offsets: PackedByteArray = data.gen3_assets(&"wall_clock").bytes("hand_offsets")
	var turned: Image = _image("hand_%d_%d" % [hand, angle], func() -> Image: return Gen3Canvas.rotated(_sprite(hand * 64, 64, 8), -deg_to_rad(angle)))
	canvas.draw(turned, MIDDLE - Vector2i(32, 32) + Vector2i(offsets.decode_s8(angle * 2), offsets.decode_s8(angle * 2 + 1)))


func _sprite(first: int, count: int, columns: int) -> Image: # Every sprite keeps the boy's colours.
	var assets: Gen3Assets = data.gen3_assets(&"wall_clock")
	return Gen3Canvas.tiles(assets.bytes("hands"), Gen3Canvas.colors(assets.bytes("palette_0")), columns, first, count)


func _label() -> Image: # Emerald prints the button's word; the others have it in the face.
	var palette: PackedInt32Array = Gen3Canvas.colors(data.gen3_assets(&"wall_clock").bytes("label_palette"), true)
	var word: String = words("clock_cancel" if viewing else "clock_confirm")
	var label := Gen3Canvas.new(Gen3Canvas.CLEAR, LABEL.size * 8)
	label.fill(Rect2i(0, 1, font.width(word), 15), palette[1])
	font.draw(label.image, Vector2i(0, 1), word, pair(palette, [2, 3]))
	return label.image


func _image(key: String, made: Callable) -> Image:
	if not _images.has(key):
		_images[key] = made.call()
	return _images[key]
