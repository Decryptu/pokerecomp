extends GutTest

const LIT: int = 90 # Frames until a page is lit.
const LAND: int = 26
const SAID: int = 7 # What the save's second gift is.
const PALETTES: Array[String] = ["list_palette", "list_ink", "palette", "text_palette", "back_palette", "icon_palettes"]
const MAPS: Array[String] = ["list_map", "map", "back_map"]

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
	var runs: Dictionary = {"icons": Gen3MenuFixture._blank(0x80), "list_box": Gen3MenuFixture._blank(0x48), "text_ribbons": Gen3Text.encode("RIBBONS").slice(0, 7)}
	for ribbon: int in Gen3Ribbons.FIRST_GIFT:
		for line: int in 2:
			runs["ribbon_%d_%d" % [ribbon, line]] = Gen3Text.encode("R%d" % (ribbon * 2 + line))
	for line: int in 2:
		runs["gift_%d_%d" % [SAID - 1, line]] = Gen3Text.encode("G%d" % line)
	for name: String in PALETTES:
		runs[name] = Gen3MenuFixture._blank(0xA0)
	for name: String in MAPS:
		runs[name] = Gen3MenuFixture._blank(0x500)
	data.sections[&"ribbons"] = Gen3Assets.from_runs(runs)
	data.sections[&"pokenav"] = Gen3Assets.from_runs({"header_palette": Gen3MenuFixture._blank(0x40), "title_palette": Gen3MenuFixture._blank(0x100), "list_palette": Gen3MenuFixture._blank(0x20),
		"text_help_winners": Gen3Text.encode("A"), "text_help_ribbons": Gen3Text.encode("A"), "text_help_ribbon": Gen3Text.encode("A"), "header_map": Gen3MenuFixture._blank(0x800), "help_map": Gen3MenuFixture._blank(0x800)})
	events = Gen3MenuFixture.events_for(data)


func _mon(name: String, ribbons: Dictionary, more: Dictionary = {}) -> Dictionary:
	return Gen3MenuFixture.mon(name, {"ribbons": ribbons}.merged(more, true))


func _open(options: Dictionary = {}) -> Gen3PokenavMonList:
	var screen: Gen3PokenavMonList = Gen3GamePages.make(&"ribbons", data, events, options)
	Gen3MenuFixture.settle(screen, LIT)
	return screen


func _page(options: Dictionary = {}) -> Gen3RibbonScreen: # The first winner's, on its own.
	var screen := Gen3RibbonScreen.new(data, events, options.merged({"rows": Gen3PokenavMons.new(data, events).winners()}))
	Gen3MenuFixture.settle(screen, LIT)
	return screen


func test_a_contest_gives_a_ribbon_for_every_rank_up_to_the_best() -> void:
	var ribbons := Gen3Ribbons.new(_mon("ONE", {"champion": 1, "cool": 3, "tough": 1, "effort": 1, "land": 1}))
	assert_eq(ribbons.won, [0, 1, 2, 3, 17, 24] as Array[int])
	assert_eq(ribbons.gifts, [LAND] as Array[int])
	assert_eq(ribbons.cells().size(), 7)


func test_choosing_goes_from_row_to_row_and_stops_at_the_ends() -> void:
	var ribbons := Gen3Ribbons.new(_mon("ONE", {"champion": 1, "cool": 4, "beauty": 4, "cute": 2, "land": 1}))
	assert_false(ribbons.move(Vector2i.LEFT))
	assert_false(ribbons.move(Vector2i.UP))
	for step: int in 8:
		assert_true(ribbons.move(Vector2i.RIGHT))
	assert_false(ribbons.move(Vector2i.RIGHT), "the row ends after nine")
	assert_true(ribbons.move(Vector2i.DOWN))
	assert_eq(ribbons.at(ribbons.position), 10, "a shorter row gives its last")
	assert_true(ribbons.move(Vector2i.DOWN))
	assert_eq(ribbons.at(ribbons.position), LAND, "the empty third row is passed over")
	assert_false(ribbons.move(Vector2i.DOWN))
	assert_true(ribbons.move(Vector2i.UP))
	assert_eq(ribbons.at(ribbons.position), 9)


func test_gifts_alone_are_chosen_at_once() -> void:
	var ribbons := Gen3Ribbons.new(_mon("ONE", {"land": 1, "world": 1}))
	assert_eq(ribbons.at(ribbons.position), LAND)
	assert_false(ribbons.move(Vector2i.UP))
	assert_true(ribbons.move(Vector2i.RIGHT))


func test_winners_are_listed_by_how_many_they_have() -> void:
	events.party.assign([_mon("ONE", {"effort": 1}), _mon("NONE", {}), _mon("EGG", {"effort": 1}, {"egg": true})])
	Gen3Storage.of(data, events).put(3, 3, _mon("MOST", {"cool": 4}))
	var screen: Gen3PokenavMonList = _open()
	assert_eq(screen.rows.map(func(row: Dictionary) -> Array: return [row["mon"]["nickname"], row["value"]]), [["MOST", 4], ["ONE", 1]])


func test_the_page_turns_to_other_winners_and_the_list_follows() -> void:
	for game: StringName in [RomRegistry.EMERALD, RomRegistry.RUBY]:
		_cartridge(game)
		events.party.assign([_mon("ONE", {"cool": 3}), _mon("TWO", {"cool": 2}), _mon("THREE", {"cool": 1})])
		var screen: Gen3PokenavMonList = _open()
		Gen3MenuFixture.step(screen, PokeButton.A, LIT)
		Gen3MenuFixture.step(screen, PokeButton.DOWN)
		assert_not_null(screen.picture())
		Gen3MenuFixture.step(screen, PokeButton.B, LIT)
		assert_false(screen.finished, str(game))
		assert_eq(screen.list.selected(), 1, str(game))
		Gen3MenuFixture.step(screen, PokeButton.B)
		assert_true(screen.finished, str(game))


func test_a_chosen_ribbon_has_two_lines_until_it_is_left() -> void:
	events.party.assign([_mon("ONE", {"champion": 1, "cool": 1})])
	var page: Gen3RibbonScreen = _page()
	assert_eq(page.lines.size(), 0)
	Gen3MenuFixture.step(page, PokeButton.A)
	assert_eq(page.lines, [Gen3Text.encode("R0"), Gen3Text.encode("R1")] as Array[PackedByteArray])
	Gen3MenuFixture.step(page, PokeButton.RIGHT)
	assert_eq(page.lines, [Gen3Text.encode("R2"), Gen3Text.encode("R3")] as Array[PackedByteArray])
	Gen3MenuFixture.step(page, PokeButton.B)
	assert_false(page.finished or page.chosen)
	assert_eq(page.lines.size(), 0)
	Gen3MenuFixture.step(page, PokeButton.B)
	assert_eq(page.result, {"action": "close", "index": 0})


func test_a_gift_says_what_the_save_calls_it() -> void:
	events.party.assign([_mon("ONE", {"land": 1})])
	var page: Gen3RibbonScreen = _page({"gifts": [0, SAID]})
	Gen3MenuFixture.step(page, PokeButton.A)
	assert_eq(page.lines, [Gen3Text.encode("G0"), Gen3Text.encode("G1")] as Array[PackedByteArray])
	page = _page()
	Gen3MenuFixture.step(page, PokeButton.A)
	assert_eq(page.lines.size(), 0, "nothing without a number")
