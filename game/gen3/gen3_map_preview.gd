class_name Gen3MapPreview
extends RefCounted # map_preview_screen.c's `Task_RunMapPreviewScreenForest`: the picture of a forest or a hideout, laid over the map just entered until it thins out.

enum State { LOADING, DARK, LIGHTING, SHOWN, THINNING, DONE }

const FIRST: int = Gen3MapTransition.PICTURE_BANK * 16
const BANKS: int = 3 * 16
const FULL: int = 16

var state: State = State.LOADING
var _section: int
var _screen: WeakRef
var _kept: PackedByteArray # What the message windows had in the picture's palettes.
var _duration: int
var _timer: int = 0
var _shares := Vector2i(FULL, 0) # `BLDALPHA`: the picture's and the map's.
var _image: Image
var _shown := PackedByteArray()


func _init(screen: Gen3FieldScreen, section: int) -> void: # `MapPreview_StartForestTransition`.
	_screen = weakref(screen)
	_section = section
	_duration = Gen3MapTransition.duration(screen.host.objects.events.first_visit)
	var palette: Gen3Palette = screen.vram.palette
	_kept = palette.unfaded.slice(FIRST * 2, (FIRST + BANKS) * 2)
	palette.load(screen.data.gen3_assets(&"region_map").bytes("preview_palette_%d" % section), FIRST)


func step() -> bool: # True once it is gone.
	var screen: Gen3FieldScreen = _screen.get_ref()
	match state:
		State.LOADING:
			state = State.DARK
		State.DARK:
			screen.vram.palette.faded.fill(0)
			screen.weather.fade_screen(Gen3FieldWeather.Fade.FROM_BLACK, 0)
			state = State.LIGHTING
		State.LIGHTING:
			if screen.weather.is_not_fading_in():
				state = State.SHOWN
		State.SHOWN:
			_timer += 1
			if _timer > _duration:
				_timer = 0
				state = State.THINNING
		State.THINNING:
			_thin()
		State.DONE:
			screen.vram.palette.load(_kept, FIRST)
			return true
	return false


func _thin() -> void: # The map comes up a step, the picture goes down one, and a frame of rest.
	match _timer:
		0: _shares.y = mini(_shares.y + 1, FULL)
		1: _shares.x = maxi(_shares.x - 1, 0)
	_timer = (_timer + 1) % 3
	if _shares == Vector2i(0, FULL):
		state = State.DONE


func draw(image: Image) -> void:
	if state == State.DONE:
		return
	var screen: Gen3FieldScreen = _screen.get_ref()
	var colors: PackedByteArray = screen.vram.palette.faded.slice(FIRST * 2, (FIRST + BANKS) * 2)
	if _image == null or colors != _shown:
		_shown = colors
		_image = Gen3MapTransition.art(screen.data, _section, colors)
	if _shares == Vector2i(FULL, 0):
		image.blend_rect(_image, Rect2i(Vector2i.ZERO, _image.get_size()), Vector2i.ZERO)
		return
	var canvas := Gen3Canvas.new()
	canvas.image = image
	canvas.add(Gen3Canvas.glow(_image, _shares.x, mini(_shares.y, FULL - 1)), Rect2i(Vector2i.ZERO, image.get_size()))
