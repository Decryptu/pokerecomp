extends GutTest

const PAPER: int = 0x001F # Red, and the graph's green, as the cartridge writes them.
const GREEN: int = 0x03E0
const LONG: int = 200 # A condition drawn 30 pixels long, one drawn 32, and one drawn 10.
const FLAT: int = 210
const SHORT: int = 20
const LIT: int = 90 # Frames until a page is lit and its graph still.
const PALETTES: Array[String] = ["text_palette", "marks_palette", "ball_palette", "sparkle_palette", "list_palette", "list_ink", "back_palette", "list_marks"]

var data: Cartridge
var events: Gen3EventData


class Cartridge extends Gen3MenuFixture:
	func species(number: int) -> Dictionary:
		var colors: Array = []
		colors.resize(16)
		colors.fill(0)
		return super(number).merged({"palette": {"normal": colors, "shiny": colors}})


func before_each() -> void:
	_cartridge(RomRegistry.EMERALD)


func _cartridge(game: StringName) -> void:
	data = Cartridge.new()
	data.id = game
	data.generation = RomRegistry.GEN3
	data.sections[&"condition"] = Gen3Assets.from_runs(_runs(game == RomRegistry.RUBY))
	data.sections[&"pokenav"] = Gen3Assets.from_runs({"header_palette": Gen3MenuFixture._blank(0x40), "title_palette": Gen3MenuFixture._blank(0x100), "list_palette": Gen3MenuFixture._blank(0x20),
		"text_help_mons": Gen3Text.encode("A"), "text_help_mon": Gen3Text.encode("A"), "text_help_marking": Gen3Text.encode("A"), "header_map": Gen3MenuFixture._blank(0x800), "help_map": Gen3MenuFixture._blank(0x800)})
	data.sections[&"storage"] = Gen3Assets.from_runs({"marks_menu_palette": Gen3MenuFixture._blank(0x20)})
	events = Gen3MenuFixture.events_for(data)


func _runs(ruby: bool) -> Dictionary: # Ruby's page and graph share their tiles, from 0x280 on.
	var lengths: PackedByteArray = Gen3MenuFixture._blank(0x100)
	lengths[LONG] = 30
	lengths[FLAT] = Gen3ConditionGraph.FLAT_CUTE
	lengths[SHORT] = 10
	var solid: PackedByteArray = Gen3MenuFixture._blank(0x40)
	for at: int in range(0x20, 0x40):
		solid[at] = 0x11
	var runs: Dictionary = {"lengths": lengths, "tiles": solid, "map": _map(2, 0x281) if ruby else _map(1), "palette": _colors(PAPER), "graph_tiles": solid, "graph_map": _map(3, 0x281) if ruby else _map(3), "graph_palette": _colors(GREEN),
		"number_map": Gen3MenuFixture._blank(0x48), "list_box": Gen3MenuFixture._blank(0x48), "list_map": _map(0), "back_map": _map(0, 0), "text_party": Gen3Text.encode("IN PARTY"), "text_number": Gen3Text.encode("No.")}
	for name: String in PALETTES:
		runs[name] = Gen3MenuFixture._blank(0x40)
	return runs


func _map(bank: int, tile: int = 1) -> PackedByteArray: # The solid tile everywhere.
	var cells: Array = []
	cells.resize(32 * 20)
	cells.fill(tile | bank << 12)
	return Gen3MenuFixture._halves(cells)


func _colors(first: int) -> PackedByteArray:
	return Gen3MenuFixture._halves([0, first, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])


func _mon(name: String, cool: int, more: Dictionary = {}) -> Dictionary:
	return Gen3MenuFixture.mon(name, {"contest": [cool, SHORT, SHORT, SHORT, SHORT, 0]}.merged(more, true))


func _names(rows: Array[Dictionary]) -> Array:
	return rows.map(func(row: Dictionary) -> String: return row["mon"]["nickname"])


func _corners(contest: Array) -> Array[Vector2i]:
	return Gen3ConditionGraph.corners(contest + [0], data.gen3_assets(&"condition").bytes("lengths"))


func _open(options: Dictionary) -> Gen3StepScreen:
	var screen: Gen3StepScreen = Gen3GamePages.make(&"condition", data, events, options)
	Gen3MenuFixture.settle(screen, LIT)
	return screen


func test_a_search_puts_the_highest_first_and_equals_share_a_rank() -> void:
	events.party.assign([_mon("LOW", 1), _mon("EVEN", 50), _mon("EGG", 255, {"egg": true})])
	Gen3Storage.of(data, events).put(2, 4, _mon("BOXED", 50))
	Gen3Storage.of(data, events).put(0, 0, _mon("BEST", 99))
	var rows: Array[Dictionary] = Gen3PokenavMons.new(data, events).search(0)
	assert_eq(_names(rows), ["BEST", "EVEN", "BOXED", "LOW"])
	assert_eq(rows.map(func(row: Dictionary) -> int: return row["rank"]), [1, 2, 2, 4])


func test_ruby_looks_through_the_boxes_before_the_party() -> void:
	_cartridge(RomRegistry.RUBY)
	events.party.assign([_mon("EVEN", 50)])
	Gen3Storage.of(data, events).put(2, 4, _mon("BOXED", 50))
	assert_eq(_names(Gen3PokenavMons.new(data, events).search(0)), ["BOXED", "EVEN"])


func test_every_corner_is_as_far_out_as_its_condition() -> void:
	var points: Array[Vector2i] = _corners([LONG, LONG, LONG, LONG, LONG])
	var middle: Vector2i = Gen3ConditionGraph.CENTER
	assert_eq(points[Gen3ConditionGraph.COOL], middle - Vector2i(0, 30))
	assert_eq(points[Gen3ConditionGraph.BEAUTY].y, points[Gen3ConditionGraph.TOUGH].y)
	assert_gt(points[Gen3ConditionGraph.BEAUTY].x, middle.x)
	assert_lt(points[Gen3ConditionGraph.SMART].x, middle.x)
	assert_gt(points[Gen3ConditionGraph.CUTE].y, middle.y)
	var near: Vector2i = _corners([LONG, SHORT, LONG, LONG, LONG])[Gen3ConditionGraph.BEAUTY]
	assert_lt(near.x, points[Gen3ConditionGraph.BEAUTY].x)


func test_a_shape_moves_in_steps_and_ends_exactly() -> void:
	var to: Array[Vector2i] = _corners([LONG, LONG, SHORT, FLAT, LONG])
	assert_eq(Gen3ConditionGraph.between(Gen3ConditionGraph.EMPTY, to, 0), Gen3ConditionGraph.EMPTY)
	assert_eq(Gen3ConditionGraph.between(Gen3ConditionGraph.EMPTY, to, Gen3ConditionGraph.STEPS - 1), to)
	var half: Vector2i = Gen3ConditionGraph.between(Gen3ConditionGraph.EMPTY, to, 5)[Gen3ConditionGraph.COOL]
	assert_eq(half, Gen3ConditionGraph.CENTER - Vector2i(0, 15))


func test_each_line_is_filled_between_the_edges_only() -> void:
	for contest: Array in [[LONG, LONG, LONG, LONG, LONG], [SHORT, LONG, FLAT, SHORT, LONG], [LONG, SHORT, SHORT, FLAT, SHORT], [0, LONG, 0, LONG, 0]]:
		var points: Array[Vector2i] = _corners(contest)
		var ys: Array = points.map(func(point: Vector2i) -> int: return point.y)
		var xs: Array = points.map(func(point: Vector2i) -> int: return point.x)
		var sides: Array[PackedInt32Array] = Gen3ConditionGraph.lines(points)
		for row: int in Gen3ConditionGraph.ROWS:
			for side: PackedInt32Array in sides:
				var start: int = side[row * 2]
				var end: int = side[row * 2 + 1]
				if start == 0 and end == 0:
					continue
				assert_between(row + Gen3ConditionGraph.TOP, int(ys.min()), int(ys.max()), str(contest))
				assert_true(start < end and start >= int(xs.min()) and end <= int(xs.max()) + 1, str(contest))
		var middle: int = (Gen3ConditionGraph.CENTER.y - Gen3ConditionGraph.TOP) * 2
		if int(contest[Gen3ConditionGraph.COOL]) != 0:
			assert_eq([sides[0][middle], sides[1][middle + 1]], [Gen3ConditionGraph.CENTER.x, Gen3ConditionGraph.CENTER.x], "the halves meet")


func test_sheen_adds_sparkles_and_the_most_shine_together() -> void:
	assert_eq([0, 28, 29, 254, 255].map(Gen3ConditionGraph.sparkles), [0, 0, 1, 8, 9])
	assert_eq(Gen3ConditionScreen.sparkles(1, 1), [Vector2i(0, 0)] as Array[Vector2i])
	assert_eq(Gen3ConditionScreen.sparkles(1, 17), [Vector2i(0, 3), Vector2i(1, 0)] as Array[Vector2i])
	assert_eq(Gen3ConditionScreen.sparkles(1, 60).size(), 0)
	assert_eq(Gen3ConditionScreen.sparkles(9, 1).size(), 10)


func test_the_party_ends_in_cancel_and_goes_round() -> void:
	events.party.assign([_mon("ONE", LONG), _mon("EGG", 0, {"egg": true}), _mon("TWO", SHORT)])
	var screen: Gen3ConditionScreen = _open({"mode": &"party"})
	assert_eq(_names(screen.rows), ["ONE", "TWO"])
	Gen3MenuFixture.step(screen, PokeButton.A)
	assert_false(screen.finished, "A does nothing on a Pokémon")
	Gen3MenuFixture.step(screen, PokeButton.UP)
	assert_eq(screen.index, 2)
	Gen3MenuFixture.step(screen, PokeButton.DOWN)
	assert_eq(screen.index, 0)
	Gen3MenuFixture.step(screen, PokeButton.UP)
	Gen3MenuFixture.step(screen, PokeButton.A)
	assert_true(screen.finished)
	assert_eq(screen.result["action"], "close")


func test_the_graph_shows_over_the_page_and_shrinks_away() -> void:
	for game: StringName in [RomRegistry.EMERALD, RomRegistry.RUBY]:
		_cartridge(game)
		events.party.assign([_mon("ONE", LONG, {"contest": [LONG, LONG, LONG, LONG, LONG, 0]})])
		var screen: Gen3StepScreen = _open({"mode": &"party"})
		var inside: Vector2i = Gen3ConditionGraph.CENTER - Vector2i(0, 20)
		var outside: Vector2i = Gen3ConditionGraph.CENTER - Vector2i(0, 33)
		assert_gt(screen.picture().get_pixelv(inside).g, 0.5, str(game))
		assert_eq(screen.picture().get_pixelv(outside).g, 0.0, str(game))
		Gen3MenuFixture.step(screen, PokeButton.DOWN)
		assert_eq(screen.picture().get_pixelv(inside).g, 0.0, str(game))


func test_a_search_opens_the_graph_and_comes_back_to_whom_it_showed() -> void:
	events.party.assign([_mon("ONE", 90), _mon("TWO", 80), _mon("THREE", 70)])
	var screen: Gen3PokenavMonList = _open({"mode": &"search", "category": 0})
	assert_eq(screen.titles, ["condition", "cool"] as Array[String])
	Gen3MenuFixture.step(screen, PokeButton.DOWN)
	assert_eq(screen.list.selected(), 1)
	Gen3MenuFixture.step(screen, PokeButton.A, LIT)
	Gen3MenuFixture.step(screen, PokeButton.DOWN, LIT)
	Gen3MenuFixture.step(screen, PokeButton.DOWN, LIT)
	Gen3MenuFixture.step(screen, PokeButton.B, LIT)
	assert_false(screen.finished)
	assert_eq(screen.list.selected(), 2)
	Gen3MenuFixture.step(screen, PokeButton.B)
	assert_true(screen.finished)


func test_marks_are_kept_by_ok_alone() -> void:
	var mon: Dictionary = _mon("ONE", 90, {"markings": 1})
	events.party.assign([mon])
	var screen: Gen3StepScreen = _open({"mode": &"search", "category": 0})
	Gen3MenuFixture.step(screen, PokeButton.A, LIT)
	for button: int in [PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.B]:
		Gen3MenuFixture.step(screen, button)
	assert_eq(int(mon["markings"]), 1)
	for button: int in [PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.UP, PokeButton.UP, PokeButton.UP, PokeButton.A]:
		Gen3MenuFixture.step(screen, button)
	assert_eq(int(mon["markings"]), 2)
