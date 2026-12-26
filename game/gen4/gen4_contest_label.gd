class_name Gen4ContestLabel
extends Gen4Window
## A text a contest writes on sprites (`ov17_0223F1E8`, `sub_020127E8`), which can stand on any pixel.

const TALL: int = 2 ## Tiles.
const LIFT: int = 8 ## The sprites' own middle is this much under where they are put.

var wide: int = 0 ## Of the text itself, in pixels.


## [param at] is as the cartridge has it, [param inks] the ink, the shadow and the paper; [param rank] is the priority and the order
## of [method Gen4Surface.depth].
static func on(surface: Gen4Surface, data: GameData, text: String, at: Vector2i, how: Dictionary) -> Gen4ContestLabel:
	var font: Gen4Font = Gen4Font.of(data, how.get("font", Gen4Font.SYSTEM))
	var width: int = font.text_width(text)
	var out := Gen4ContestLabel.new(Vector2i(maxi(ceili(width / float(Nds2d.TILE)), 1), TALL))
	var inks: Vector3i = how["inks"]
	out.wide = width
	out.palette = surface.sprite_colours
	out.row = how["row"]
	out.z_index = Gen4Surface.depth(how.get("priority", 0), how.get("order", 0))
	out.fill(0)
	out.colours(inks.x, inks.y, inks.z)
	out.write(font, text)
	surface.add_child(out)
	out.put(at, how.get("centred", false))
	return out


func put(at: Vector2i, centred: bool = false) -> void:
	position = at - Vector2i(wide / 2 if centred else 0, LIFT)
