extends GutTest

const DEALT: Array = [ ## What the cartridge's own generator deals from a seed.
	[4660, [[1, 2, 1, 2, 3, 3, 1, 4, 4], [197, 190, 198, 92]]],
	[77, [[0, 3, 4, 2, 2, 0, 2, 3, 4], [92, 172, 198, 194]]],
]


func _card(value: int) -> Gen4ScratchCard:
	var random := Gen3Random.new()
	random.value = value
	return Gen4ScratchCard.new(random)


func _open(card: Gen4ScratchCard, cell: int) -> void:
	card.begin(cell)
	var film: Rect2i = Gen4ScratchCard.film_of(cell)
	var spots: Array[Vector2i] = []
	for y: int in range(film.position.y, film.end.y, 5):
		for x: int in range(film.position.x, film.end.x, 5):
			spots.append(Vector2i(x, y))
	card.rub(cell, spots)


func _hiding(icons: Array) -> Gen4ScratchCard: # In its first three cells, all open.
	var card: Gen4ScratchCard = _card(1)
	for cell: int in icons.size():
		card.cells[cell] = icons[cell]
		_open(card, cell)
	return card


func test_every_card_hides_two_dittos_and_three_icons() -> void:
	for seed_value: int in 60:
		var cells: Array = Array(_card(seed_value * 977).cells)
		var counts: Array = range(Gen4ScratchCard.ICONS + 1).map(func(icon: int) -> int: return cells.count(icon))
		assert_eq(counts.pop_back(), Gen4ScratchCard.DITTOS)
		counts.sort()
		assert_eq(counts, [0, 2, 2, 3])


func test_one_prize_is_a_nugget_and_the_others_are_berries() -> void:
	for seed_value: int in 60:
		var prizes: Array = Array(_card(seed_value * 977).prizes)
		assert_eq(prizes.count(Gen4ScratchCard.NUGGET), 1)
		for prize: int in prizes:
			assert_eq(prizes.count(prize), 1)
			assert_true(prize == Gen4ScratchCard.NUGGET or prize in Gen4ScratchCard.BERRIES)


func test_the_generator_deals_as_the_cartridge_does() -> void:
	for row: Array in DEALT:
		var card: Gen4ScratchCard = _card(row[0])
		assert_eq([Array(card.cells), Array(card.prizes)], row[1])


func test_only_three_cells_may_be_begun() -> void:
	var card: Gen4ScratchCard = _card(1)
	assert_eq([0, 4, 4, 8, 2, 0].map(card.begin), [true, true, true, true, false, true])
	assert_eq(card.begun, [0, 4, 8] as Array[int])


func test_the_pen_is_over_the_cell_whose_film_it_touches() -> void:
	for cell: int in Gen4ScratchCard.CELLS:
		assert_eq(Gen4ScratchCard.cell_at(Gen4ScratchCard.film_of(cell).get_center()), cell)
	assert_eq(Gen4ScratchCard.cell_at(Vector2i.ZERO), Gen4ScratchCard.NOTHING)
	assert_eq(Gen4ScratchCard.cell_at(Vector2i(95, 30)), Gen4ScratchCard.NOTHING)


func test_a_cell_opens_once_enough_is_bare() -> void:
	var card: Gen4ScratchCard = _card(1)
	card.begin(4)
	assert_false(card.rub(4, [Gen4ScratchCard.film_of(4).get_center()] as Array[Vector2i]))
	assert_eq(card.opened, [] as Array[int])
	_open(card, 4)
	assert_eq(card.opened, [4] as Array[int])
	assert_false(card.rub(4, [Gen4ScratchCard.film_of(4).get_center()] as Array[Vector2i]), "only once")


func test_a_ditto_stands_for_any_icon() -> void:
	for row: Array in [[[2, 2, 2], 2], [[2, Gen4ScratchCard.DITTO, 2], 2], [[Gen4ScratchCard.DITTO, Gen4ScratchCard.DITTO, 1], 1], [[2, 2, 1], Gen4ScratchCard.NOTHING], [[Gen4ScratchCard.DITTO, 0, 3], Gen4ScratchCard.NOTHING], [[3, 3], Gen4ScratchCard.NOTHING]]:
		assert_eq(_hiding(row[0]).winner(), row[1], str(row))
	for row: Array in [[[2, 2], true], [[2, Gen4ScratchCard.DITTO, 1], true], [[0, 1, 1], false], [[1], false]]:
		assert_eq(_hiding(row[0]).has_pair(), row[1], str(row))


func test_a_win_is_a_nugget_or_three_berries() -> void:
	for icon: int in Gen4ScratchCard.ICONS:
		var card: Gen4ScratchCard = _hiding([icon, icon, icon])
		var item: int = card.prizes[icon]
		assert_eq(card.prize(), [item, 1 if item == Gen4ScratchCard.NUGGET else Gen4ScratchCard.MANY])


func test_a_coarse_picture_repeats_its_corners() -> void:
	var image: Image = Image.create_from_data(4, 2, false, Image.FORMAT_R8, [1, 2, 3, 4, 5, 6, 7, 8] as PackedByteArray)
	assert_eq(Gen4ScratchCardsView.coarsened(image, Vector2i.ZERO, 1), image.get_data())
	assert_eq(Gen4ScratchCardsView.coarsened(image, Vector2i.ZERO, 2), [1, 1, 3, 3, 1, 1, 3, 3] as PackedByteArray)
	assert_eq(Gen4ScratchCardsView.coarsened(image, Vector2i(1, 0), 2), [0, 2, 2, 4, 0, 2, 2, 4] as PackedByteArray)
