class_name Gen3PcPage
extends Gen3MenuScreen # What the player's PC and its item list share: the field behind, its dialogue box, and a scrolled list with its arrows. Option `backdrop` is the field's picture.

const ROW: int = 16

var box: Gen3MenuBox
var list: Gen3ListMenu
var talking: bool = false # The field's dialogue box is up.
var arrows: Dictionary = {} # The centres of the list's `up` and `down` arrows, empty while they are hidden.
var _images: Dictionary = {}


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	options = options.duplicate()
	options.merge(events.options)
	box = Gen3MenuBox.new(data, engine, int(options.get("frame", 0)))
	fade = 0


func draw(canvas: Gen3Canvas) -> void:
	if options.get("backdrop") != null:
		canvas.draw(options["backdrop"], Vector2i.ZERO)
	if talking:
		box.dialogue(canvas, "")


func draw_over(canvas: Gen3Canvas) -> void:
	if arrows.is_empty():
		return
	if list.above():
		draw_arrow(canvas, "up", arrows["up"])
	if list.below():
		draw_arrow(canvas, "down", arrows["down"])


func draw_arrow(canvas: Gen3Canvas, direction: String, at: Vector2i) -> void:
	var arrow: Image = image("arrow_%s" % direction, Gen3BagView.arrow_image.bind(data.gen3_assets(&"bag_ui"), direction))
	var sway: int = Gen3BagView.arrow_sway(clock, engine)
	canvas.draw(arrow, at - arrow.get_size() / 2 + Vector2i(0, sway if direction == "up" else -sway))


func image(key: String, made: Callable) -> Image:
	if not _images.has(key):
		_images[key] = made.call()
	return _images[key]


func tell(message: String, then: Callable) -> void: # `DisplayItemMessageOnField`: at the player's text speed, then [param then].
	talking = true
	say(message, then, _dialogue_area(), &"none")


func show_line(message: String) -> void: # A dialogue text at once.
	talking = true
	var window: Gen3MenuWindow = open(&"message", _dialogue_area(), &"none")
	window.text(Vector2i(0, metrics["message_top"]), message, window.ink, Gen3Font.NORMAL, metrics["line"])


func hush() -> void:
	talking = false
	close(&"message")


func _dialogue_area() -> Rect2i:
	return Gen3FieldMessage.ENGINES[engine]["window"]


func step_list() -> bool: # UP and DOWN over [member list]; true when the cursor moved.
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	if step == 0 or not list.move(step):
		return false
	sound("select")
	return true


func page_options(more: Dictionary) -> Dictionary: # What the player set, for a page opened from this one.
	var out: Dictionary = {"frame": options.get("frame", 0), "text_speed": options.get("text_speed", 1), "gender": events.gender}
	out.merge(more, true)
	return out


func hosted(name: StringName, more: Dictionary) -> Gen3Screen: # Option `open_screen`'s page for [param name], `func(name: StringName, options: Dictionary) -> Gen3Screen`; null when the host has none.
	var opener: Callable = options.get("open_screen", Callable())
	return opener.call(name, page_options(more)) if opener.is_valid() else null
