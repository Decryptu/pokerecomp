class_name Gen4PokedexForms
extends Gen4PokedexView

## The forms, or the genders, a species was met in, from the front and from behind (`formmain.c`), and the
## button for the next one (`formsub.c`).

enum Member { MAIN = 33, SUB = 34, PAGE_MAP = 50, SUB_MAP = 58 }
enum Colours { BUTTONS = 11, BOX = 22 }
enum Shape { FRONT, ARROW, BACK } ## Sequences of the box.
const PLACES: Array[Vector2i] = [Vector2i(76, 88), Vector2i(180, 88)]
const FIRST_PLACES: Array[Vector2i] = [Vector2i(72, 88), Vector2i(184, 88)] ## Of Diamond and Pearl, whose name is under the first alone.
const BOX_LOWER := Vector2i(0, 8)
const NAME_MIDDLE: int = 128
const NAME_Y: int = 136
const NAME_SIZE := Vector2i(16, 2)
const ARROW := Vector2i(248, 96)
const SLIDE: int = 16
const ARROW_WAIT: int = 24
const ARROW_SPEED: float = 2.0
const BUTTON := Vector2i(128, 144)
const TOUCHED := Vector2i(240, 80)
const OUTLINE := Vector2i(228, 64)
const BUTTON_ROW: int = 4
const ENTRIES: Dictionary[int, int] = { ## The first of each species' names.
	412: Gen4PokedexText.Entry.PLANT_CLOAK, 413: Gen4PokedexText.Entry.PLANT_CLOAK, 422: Gen4PokedexText.Entry.WEST_SEA, 423: Gen4PokedexText.Entry.WEST_SEA,
	386: Gen4PokedexText.Entry.NORMAL_FORME, 492: Gen4PokedexText.Entry.LAND_FORME, 487: Gen4PokedexText.Entry.ALTERED_FORME, 479: Gen4PokedexText.Entry.ROTOM,
}
const NAMELESS: int = -1

var _places: Array[Vector2i] = PLACES
var _name_middle: int = NAME_MIDDLE
var _looks: Array[Dictionary] = []
var _at: int = 0
var _groups: Array = [] ## What is drawn of the one shown and of the next, each with its place.
var _arrow: Gen4Sprite
var _hidden: int = 0 ## Steps before the arrow is back.
var _moved: int = 0 ## Steps left of a slide.
var _button: Gen4PokedexButton
var _frame: int = 0


## `{gender, form, personality, entry}` of each look of [param species] the player knows.
static func looks(game_data: GameData, known: Gen4State, species: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if Gen4PokedexRecords.has_forms(game_data.id, species):
		for form: int in Gen4PokedexRecords.forms(game_data.id, known, species):
			var entry: int = Gen4PokedexText.Entry.ONE_FORM if species == Gen4PokedexRecords.UNOWN else ENTRIES.get(species, NAMELESS - form) + form
			var gender: int = Gen4PokedexRecords.gender(game_data, known, species) if species != Gen4PokedexRecords.PICHU else mini(form, Gen4Mon.GENDER_FEMALE)
			out.append({"gender": gender, "form": Gen4PokedexRecords.drawn(species, form), "personality": 0, "entry": entry})
		return out
	var personality: int = Gen4PokedexRecords.spinda(known) if species == Gen4PokedexRecords.SPINDA else 0
	for second: bool in [false, true]:
		var gender: int = Gen4PokedexRecords.gender(game_data, known, species, second)
		if gender != Gen4PokedexRecords.NONE:
			var entry: int = {Gen4Mon.GENDER_MALE: Gen4PokedexText.Entry.MALE, Gen4Mon.GENDER_FEMALE: Gen4PokedexText.Entry.FEMALE}.get(gender, NAMELESS)
			out.append({"gender": gender, "form": 0, "personality": personality, "entry": entry})
	return out


func open_top() -> void:
	open_page(top, order.national, Gen4PokedexText.say(data, Gen4PokedexText.Entry.INFO + Gen4PokedexTabs.Tab.FORMS))
	top.background(3, Member.MAIN, Member.PAGE_MAP)
	if Gen4Layout.family(data.id) == &"diamond":
		_places = FIRST_PLACES
		_name_middle = FIRST_PLACES[0].x
	_looks = looks(data, state, order.current())
	_at = 0
	_groups = [_group(0), _group(1)]
	_place(0)
	_arrow = top.sprite(Gen4PokedexArt.FORM_BOX, Colours.BOX, Shape.ARROW, ARROW)
	_arrow.playing = true
	_arrow.speed = ARROW_SPEED
	_arrow.visible = _looks.size() > 1


func _group(ahead: int) -> Array: ## `[node, place]` of the boxes, the pictures and the name, in place.
	var out: Array = []
	var look: Dictionary = _looks[(_at + ahead) % _looks.size()]
	for side: int in 2:
		out.append(top.sprite(Gen4PokedexArt.FORM_BOX, Colours.BOX, [Shape.FRONT, Shape.BACK][side], _places[side] + BOX_LOWER, 32))
		var shown: Dictionary = look.merged({"species": order.current(), "face": [Gen4Pics.Face.FRONT, Gen4Pics.Face.BACK][side]})
		var lower: int = Gen4Pics.height(data, shown, Gen4Pics.Face.BACK) if side == 1 else 0
		out.append(top.picture(order.current(), _places[side] + Vector2i(0, lower), shown, 10 + side))
	var name: Gen4Window = top.words(Colours.BOX, 0, NAME_SIZE)
	if int(look["entry"]) >= 0:
		name.write_centred(top.font(), Gen4PokedexText.say(data, int(look["entry"])), 0)
	name.position = Vector2(_name_middle - NAME_SIZE.x * Nds2d.TILE / 2, NAME_Y)
	out.append(name)
	return out.map(func(node: Node2D) -> Array: return [node, node.position])


func _place(shift: int) -> void: ## [param shift] pixels to the left.
	for index: int in 2:
		for part: Array in _groups[index]:
			(part[0] as Node2D).position = (part[1] as Vector2) + Vector2(index * Gen4Surface.SIZE.x - shift, 0)


func _next() -> void: ## `FormMain_NextForm`
	if _moved > 0 or _looks.size() < 2:
		return
	_at = (_at + 1) % _looks.size()
	_moved = SLIDE
	_hidden = ARROW_WAIT
	_arrow.visible = false
	page.sound(&"SEQ_SE_DP_DENSI06")


func _slide() -> void:
	if _hidden > 0:
		_hidden -= 1
		_arrow.visible = _hidden == 0
	if _moved == 0:
		return
	_moved -= 1
	_place(Gen4Surface.SIZE.x * (SLIDE - _moved) / SLIDE)
	if _moved == 0:
		top.remove(_groups[0].map(func(part: Array) -> Node: return part[0]))
		_groups = [_groups[1], _group(1)]
		_place(0)


# The touch screen.


func open_bottom() -> void:
	bottom.background(2, Member.SUB, Member.SUB_MAP)
	var shown: Gen4Sprite = bottom.sprite(Gen4PokedexArt.NEXT_BUTTONS, Colours.BUTTONS, 2, BUTTON, 31)
	var text: String = Gen4PokedexText.say(data, Gen4PokedexText.Entry.ANOTHER_FORM)
	var words: Gen4Window = bottom.words(Colours.BUTTONS, BUTTON_ROW, NAME_SIZE)
	words.position = BUTTON + Vector2i(-bottom.font().text_width(text) / 2, -8)
	words.write(bottom.font(), text)
	_button = Gen4PokedexButton.new(shown, Rect2i(BUTTON - TOUCHED / 2, TOUCHED), words, Vector2i(BUTTON_ROW, 1))
	_frame = 0


func step(pad: Gen4Pad) -> void:
	var key: bool = tabs.body and tabs.by_keys == 2 and pad.down(PokeButton.A)
	_button.step(pad, key)
	if key or _button.pen in [Gen4PokedexButton.Pen.DOWN, Gen4PokedexButton.Pen.HELD]:
		_next()
	if _button.sprite.frame != _frame:
		_frame = _button.sprite.frame
		colour_button(_frame, BUTTON_ROW)
	if tabs.body:
		tabs.point(BUTTON, OUTLINE)
	_slide()
