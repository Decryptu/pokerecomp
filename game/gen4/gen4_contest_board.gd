class_name Gen4ContestBoard
extends RefCounted
## The board on which a full contest's points grow (`ov17_02250B00`, `ov17_02250D28`): a row for each contestant, the
## last one of them at the top, and the band in which the winner is shown.

const GROUND := Vector3i(27, 25, 39) ## Files: tiles, map and colours.
const BAND_MAP: int = 26
const TEXT_COLOURS := Vector2i(36, 13) ## The file, and the row here.
const NAMES: int = 0 ## Backgrounds.
const BAND: int = 2
const FLOOR: int = 3
const NAMES_PRIORITY: int = 2
const NICKNAME := Rect2i(6, 1, 8, 3)
const TRAINER := Rect2i(16, 1, 8, 3)
const APART: int = 4 ## Tiles between two rows.
const NAME_AT := Vector2i(0, 3)
const COLOURS := Vector2i(10, 4) ## Sprites' files and how many rows.
const ICON_ROW: int = 4
const BAR_COLOURS := Vector3i(11, 7, 1) ## The file, its row here and how many.
const ICON_AT := Vector2i(28, 20)
const ICON_RANK := Vector2i(3, 100) ## Priority and order, as of all that follow.
const ICON_BOUNCES: int = 1
const PLACE := Vector3i(84, 83, 82)
const PLACE_AT := Vector2i(232, 13)
const PLACE_ROW: int = 3
const BAR := Vector3i(87, 86, 85)
const BAR_AT := Vector2i(48, 32)
const BAR_RANK := Vector2i(3, 110)
const PIECE: int = 16 ## Pixels of a bar's piece, which has a picture for each length.
const MIDDLE: int = 96
const HALF: int = 48 ## Of the band, once it is open.
const OPENING: int = 4 ## Lines a step, up and down.

var _surface: Gen4Surface
var _art: Gen4ContestArt
var _icons: Array[Gen4Sprite] = []
var _bars: Dictionary[Vector2i, Array] = {} ## By part and row: the pieces.


static func row_of(contestant: int) -> int:
	return Gen4SuperContest.ENTRANTS - 1 - contestant


func _init(contest: Gen4SuperContest, art: Gen4ContestArt, surface: Gen4Surface) -> void:
	_surface = surface
	_art = art
	art.tiles(surface.layer(FLOOR), GROUND.x)
	art.map(surface.layer(FLOOR), GROUND.y)
	art.tiles(surface.layer(BAND), GROUND.x)
	art.map(surface.layer(BAND), BAND_MAP)
	surface.set_priority(BAND, 1)
	_open_band(0)
	art.colours(surface.colours, GROUND.z)
	art.colours(surface.colours, TEXT_COLOURS.x, TEXT_COLOURS.y, 1)
	surface.set_priority(NAMES, NAMES_PRIORITY)
	art.sprite_colours(surface.sprite_colours, COLOURS.x, 0, COLOURS.y)
	surface.sprite_colours.put(Gen4Pics.icon_colours(contest.data), ICON_ROW * Gen4Palette.ROW)
	art.sprite_colours(surface.sprite_colours, BAR_COLOURS.x, BAR_COLOURS.y, BAR_COLOURS.z)
	for contestant: int in Gen4SuperContest.ENTRANTS:
		_add_row(contest, contestant)


func _add_row(contest: Gen4SuperContest, contestant: int) -> void:
	var down: int = row_of(contestant)
	_write(contest.data, NICKNAME, down, contest.nickname(contestant))
	_write(contest.data, TRAINER, down, contest.entrants[contestant]["trainer"])
	var mon: Dictionary = contest.entrants[contestant]["mon"]
	var species: int = int(mon["species"])
	var form: int = int(mon.get("form", 0))
	var icon: Gen4Sprite = _surface.sprite(Gen4Pics.icon(contest.data, species, form), ICON_BOUNCES, _on_row(ICON_AT, down), ICON_RANK.x, ICON_RANK.y)
	icon.row = ICON_ROW + Gen4Pics.icon_row(contest.data, species, form)
	_icons.append(icon)


func _write(data: GameData, area: Rect2i, down: int, text: String) -> void:
	var window: Gen4Window = _surface.window(NAMES, Rect2i(area.position + Vector2i(0, down * APART), area.size), TEXT_COLOURS.y)
	window.fill(0)
	window.colours(1, 2, 0)
	window.write(Gen4Font.of(data, Gen4Font.SYSTEM), text, NAME_AT.x, NAME_AT.y)


static func _on_row(at: Vector2i, down: int) -> Vector2i:
	return at + Vector2i(0, down * APART * Nds2d.TILE)


func step() -> void:
	for icon: Gen4Sprite in _icons:
		icon.step()


func show_place(contestant: int, place: int) -> void: ## `ov17_0225131C`
	_art.sprite(_surface, PLACE, _on_row(PLACE_AT, row_of(contestant)), PLACE_ROW, ICON_RANK, place)


## `ov17_022513F4`: the bar of one [param part] of the contest, [param length] pixels long and [param from] pixels after
## the row's start.
func draw_bar(contestant: int, part: int, from: int, length: int) -> void:
	var down: int = row_of(contestant)
	var pieces: Array = _bars.get_or_add(Vector2i(part, down), [])
	while pieces.size() * PIECE < length:
		pieces.append(_art.sprite(_surface, BAR, _on_row(BAR_AT, down) + Vector2i(from + pieces.size() * PIECE, 0), BAR_COLOURS.y, BAR_RANK))
	for index: int in pieces.size():
		(pieces[index] as Gen4Sprite).play(picture_of(part, mini(length - index * PIECE, PIECE)))


static func picture_of(part: int, length: int) -> int: ## Of a piece so many pixels long.
	return part * PIECE + length


func widen_band(steps: int) -> bool: ## `ov17_022515F4`: whether it is all open after so many [param steps].
	var half: int = mini(steps * OPENING, HALF)
	_open_band(half)
	return half == HALF


func _open_band(half: int) -> void:
	_surface.layer(BAND).shown = Rect2i(0, MIDDLE - half, Gen4Surface.SIZE.x, half * 2)
