extends GutTest

const OUT_AT: Array[int] = [-1, 3, 2, 2, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0] # By seed; the first is the player.
const LIT := Color8(255, 255, 255)


class DomeCartridge extends Gen3MenuFixture: # On the tree, DOWN leads one place on and RIGHT to a place's match. Each trainer's way is a tile a round, in their own column.
	func _runs_of(section: StringName) -> Dictionary:
		if section != &"dome":
			return super(section)
		var palette: PackedByteArray = _blank(0x200)
		palette.encode_u16(2, 0x7FFF)
		var moves: PackedByteArray = _blank(32 * 5 * 4)
		moves.fill(0xFF)
		for place: int in 32:
			for at: int in 5:
				moves[(place * 5 + at) * 4 + 1] = (place + 1) % 32
				if place < 16:
					moves[(place * 5 + at) * 4 + 3] = 16 + place / 2
		var lines: PackedByteArray = _blank(16 * 35 * 4)
		for rank: int in 16:
			for piece: int in 35:
				var at: int = (rank * 35 + piece) * 4
				lines[at] = rank * 2
				lines[at + 1] = 1 + (0 if piece < 4 else 1 if piece < 11 else 2 if piece < 22 else 3)
				lines[at + 2] = 1
		var full: PackedByteArray = _blank(32)
		full.append_array(_filled(32, 0x11))
		var out: Dictionary = {"palette": palette, "match_palette": _blank(0x20), "text_palette": _blank(0x20), "button_palette": _blank(0x200), "cursor_moves": moves, "ball_places": _blank(62), "line_pieces": lines,
			"tree_tiles": full, "tree_map": _blank(0x800), "line_tiles": _blank(64), "line_down_map": _blank(0x800), "line_up_map": _blank(0x800), "card_tiles": _blank(64), "card_map": _blank(0x2000), "card_back_map": _blank(0x800),
			"buttons": _blank(0x600), "text_title": Gen3Text.encode("TOURNEY")}
		for number: int in 7:
			out["text_win_%d" % number] = Gen3Text.encode("END%d" % number)
		return out

	static func _filled(size: int, value: int) -> PackedByteArray:
		var bytes: PackedByteArray = _blank(size)
		bytes.fill(value)
		return bytes


func _bracket(battle: int) -> Dictionary: # As it stands before [param battle].
	return {"battle": battle, "trainers": range(16).map(func(rank: int) -> Dictionary:
		var gone: bool = OUT_AT[rank] >= 0 and OUT_AT[rank] < battle
		return {"name": "T%d" % rank, "class_name": "CLASS", "picture": 1, "player": rank == 0, "species": [1, 2, 3], "out": gone, "at": OUT_AT[rank] if gone else 0, "forfeited": rank == 8, "move": 0 if rank == 2 else 33,
			"potential": rank, "style": 0, "stats": 0})}


func _open(page: GDScript, options: Dictionary) -> Gen3MenuScreen:
	var data := DomeCartridge.new()
	data.id = RomRegistry.EMERALD
	data.generation = RomRegistry.GEN3
	var out: Gen3MenuScreen = page.new(data, Gen3MenuFixture.events_for(data), options)
	Gen3MenuFixture.settle(out)
	return out


func _press(screen: Gen3Screen, buttons: Array) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, 100)


func _ways(screen: Gen3Screen) -> Array: # How many rounds the line of each but the last seed goes up.
	var image: Image = screen.picture()
	return range(15).map(func(rank: int) -> int: return range(4).filter(func(at: int) -> bool: return image.get_pixel(rank * 16 + 4, (at + 1) * 8 + 4).is_equal_approx(LIT)).size())


func test_the_tree_shows_how_far_each_has_come() -> void:
	assert_eq(_ways(_open(Gen3DomeTreeScreen, {"bracket": _bracket(0)})), [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	assert_eq(_ways(_open(Gen3DomeTreeScreen, {"bracket": _bracket(2)})), [1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0])


func test_between_rounds_the_lines_go_on_by_themselves() -> void:
	var screen: Gen3MenuScreen = _open(Gen3DomeTreeScreen, {"bracket": _bracket(2), "results": true})
	_press(screen, [PokeButton.DOWN])
	assert_eq([_ways(screen), screen.finished], [[1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0], false])
	_press(screen, [PokeButton.A])
	assert_true(screen.finished)


func test_a_trainer_and_a_match_open_from_the_tree_and_the_cursor_returns_to_them() -> void:
	var tree: Gen3DomeTreeScreen = _open(Gen3DomeTreeScreen, {"bracket": _bracket(2)})
	_press(tree, [PokeButton.DOWN, PokeButton.A, PokeButton.DOWN, PokeButton.A])
	assert_eq(tree.cursor, 2)
	_press(tree, [PokeButton.RIGHT, PokeButton.A, PokeButton.DOWN, PokeButton.B])
	assert_eq([tree.cursor, tree.finished], [18, false])
	_press(tree, [PokeButton.B])
	assert_true(tree.finished)


func test_a_trainer_shows_the_matches_they_came_to() -> void:
	for row: Array in [[0, [16, 24, 28]], [3, [17, 24]], [1, [16]]]:
		var card: Gen3DomeCardScreen = _open(Gen3DomeCardScreen, {"bracket": _bracket(2), "place": row[0]})
		var seen: Array = []
		for step: int in 4:
			var before: int = card.spot
			_press(card, [PokeButton.RIGHT])
			if card.spot != before:
				seen.append(card._landing())
		assert_eq(seen, row[1])


func test_a_match_stands_between_its_two_trainers() -> void:
	var card: Gen3DomeCardScreen = _open(Gen3DomeCardScreen, {"bracket": _bracket(2), "place": 24})
	assert_eq(card.rivals(8), [0, 4])
	_press(card, [PokeButton.LEFT, PokeButton.LEFT, PokeButton.UP])
	assert_eq([card.spot, card.place], [0, 24])
	_press(card, [PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.B])
	assert_eq(card.result, {"place": Gen3FrontierDome.ORDER.find(4)})


func test_a_match_says_how_it_was_won() -> void:
	var card: Gen3DomeCardScreen = _open(Gen3DomeCardScreen, {"bracket": _bracket(4), "place": 16})
	assert_eq([card.outcome(0), card.outcome(14), card.outcome(13), card.outcome(8)], ["END3", "END2", "END5", "END1"])
	assert_eq(_open(Gen3DomeCardScreen, {"bracket": _bracket(2), "place": 28}).outcome(12), "END0")


func test_the_next_opponent_is_shown_alone() -> void:
	var card: Gen3DomeCardScreen = _open(Gen3DomeCardScreen, {"bracket": _bracket(1), "rank": 7})
	_press(card, [PokeButton.DOWN, PokeButton.RIGHT])
	assert_eq([card.spot, card.place, card.finished], [0, 4, false])
	_press(card, [PokeButton.A])
	assert_true(card.finished)
