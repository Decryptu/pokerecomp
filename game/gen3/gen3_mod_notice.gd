class_name Gen3ModNotice
extends Gen3MapPopup # [method Gen2ModHost.request_notice]'s two lines, in the window that slides in with a map's name.

const HEIGHT: int = 40
const ICON: int = 32
const MARGIN: int = 8

var _notice: Dictionary = {}


func tell(notice: Dictionary) -> void:
	_notice = notice
	_offset = HEIGHT
	_print()


func _print() -> void:
	_picture = _render()
	_offset = HEIGHT
	state = State.ENTERING


func _render() -> Image:
	var box := Gen3MenuBox.new(_data, _engine, int(_events.options["frame"]))
	var icon: Image = icon_image(_data, _notice["icon"])
	var left: int = MARGIN + (ICON if icon != null else 0)
	var room: int = 0
	for key: String in ["title", "line"]:
		room = maxi(room, box.font.width(_notice[key], Gen3Font.NARROW))
	var cells: int = ceili((left - MARGIN + room) / 8.0)
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i((cells + 2) * 8, HEIGHT))
	box.window(canvas, Rect2i(1, 0, cells, 4))
	if icon != null:
		canvas.image.blend_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), Vector2i(MARGIN + (ICON - icon.get_width()) / 2 - 4, (ICON - icon.get_height()) / 2))
	box.font.draw(canvas.image, Vector2i(left, 0), _notice["title"], box.ink, Gen3Font.NARROW)
	box.font.draw(canvas.image, Vector2i(left, 16), _notice["line"], box.ink, Gen3Font.NARROW)
	return canvas.image


static func icon_image(data: GameData, asked: Dictionary) -> Image: # `badge` counts from 0, `species` is a national number.
	if asked.has("badge"):
		return Gen3TrainerCardScreen.badge_picture(data, clampi(int(asked["badge"]), 0, Gen3TrainerCard.BADGES - 1))
	if asked.has("species") and not data.species(int(asked["species"])).is_empty():
		return Gen3Pictures.icon(data, {"species": int(asked["species"])})
	return null
