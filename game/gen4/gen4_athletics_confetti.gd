class_name Gen4AthleticsConfetti
extends RefCounted

## What falls through both screens once the winner of a Pokéathlon is known (`ov96_021ED054` to `ov96_021ED1D0`).

const MOST: int = 15
const LOOKS: Array = [[13, 14, 15, 11], [16, 17, 18, 0]] ## Characters, cells, sequences and the first of the two kinds, by screen.
const COLOURS: int = 12
const LOW: int = 224 ## Where one leaves a screen for the next.

var _surfaces: Array[Gen4Surface]
var _cells: Array[Gen4Cells] = []
var _colours: Gen4Palette
var _random: Gen3Random
var _pieces: Array[Dictionary] = []
var _next: int = 0


func _init(page: Gen4Page, random: Gen3Random) -> void:
	_surfaces = [page.top, page.bottom]
	_random = random
	_colours = Gen4Palette.new()
	_colours.load(page.files, Gen4AthleticsHostPage.GRAPHICS, COLOURS)
	for look: Array in LOOKS:
		_cells.append(Gen4Cells.open(page.files, Gen4AthleticsHostPage.GRAPHICS, look[0], look[1], look[2]))


func step() -> void:
	_next -= 1
	if _next < 0:
		for index: int in mini(_random.next() % 2 + 2, MOST - _pieces.size()):
			_pieces.append({
				"at": Vector2(_random.next() % 256, 0), "falls": (_random.next() % 5) / 2.0 + 1.5, "sways": (_random.next() % 2 + 0.1) / 2.0,
				"turns": _random.next() % 5 + 1, "for": 0, "screen": 0, "kind": _random.next() % 2, "sprite": null,
			})
			_show(_pieces[-1])
		_next = _random.next() % 8 + 4
	for piece: Dictionary in _pieces:
		piece["at"] += Vector2(sin(deg_to_rad(int(piece["turns"]) * int(piece["for"]))) * float(piece["sways"]), piece["falls"])
		piece["for"] += _random.next() % 2
		if piece["at"].y > LOW:
			piece["at"].y = 0.0
			piece["screen"] += 1
			_show(piece)
		if piece["sprite"] != null:
			(piece["sprite"] as Gen4Sprite).position = Vector2(piece["at"]).floor()
	_pieces = _pieces.filter(func(piece: Dictionary) -> bool: return piece["sprite"] != null)


func _show(piece: Dictionary) -> void:
	if piece["sprite"] != null:
		(piece["sprite"] as Gen4Sprite).queue_free()
		piece["sprite"] = null
	var screen: int = piece["screen"]
	if screen < _surfaces.size():
		var sprite: Gen4Sprite = _surfaces[screen].sprite(_cells[screen], int(LOOKS[screen][3]) + int(piece["kind"]), Vector2i(piece["at"]), 0 if screen == 1 else 1, 0)
		sprite.palette = _colours
		sprite.speed = Gen4Sprite.SPEED
		piece["sprite"] = sprite
