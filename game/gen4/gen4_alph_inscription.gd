class_name Gen4AlphInscription
extends RefCounted

## The word on the wall of the Ruins of Alph that says what opens it, in the Unown's letters over the
## field until A (`OpenAlphHiddenRoom`).

const ARCHIVE: StringName = &"demo_legend"
const BANK: int = 198
enum Member { COLOURS = 15, TILES, MAP }
const LAYER: int = 1
const AREA := Rect2i(9, 10, 14, 2)
const INKS := Vector3i(15, 14, 9) ## The letters, their shadow, the slab.

var _page: Gen4FieldPage
var _shown: bool = false ## Since a step before this one: the press that asked for it does not close it.


func _init(page: Gen4FieldPage, wall: int) -> void:
	_page = page
	var slab: Gen4Layer = page.top.layer(LAYER)
	page.top.colours.load(page.files, ARCHIVE, Member.COLOURS, 0, 1)
	slab.load_tiles(page.files, ARCHIVE, Member.TILES)
	slab.load_map(page.files, ARCHIVE, Member.MAP)
	page.top.set_priority(LAYER, 0)
	var words: Gen4Window = page.top.window(LAYER, AREA, 0)
	words.colours(INKS.x, INKS.y, INKS.z)
	words.fill(INKS.z)
	words.write_centred(Gen4Font.of(page.data, Gen4Font.UNOWN), page.data.gen4_text(BANK)[wall])
	page.sound(&"SEQ_SE_DP_SELECT")


func gone(pad: Gen4Pad) -> bool: ## Asked every step.
	if _shown and pad.hit(PokeButton.A):
		_page.sound(&"SEQ_SE_DP_SELECT")
		_page.top.drop(LAYER)
		return true
	_shown = true
	return false
