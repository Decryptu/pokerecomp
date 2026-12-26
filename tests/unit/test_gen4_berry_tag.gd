extends GutTest

const SPICY_ALONE: Array = [40, 0, 0, 0, 0]


func _graph() -> Gen4BerryGraph:
	return autofree(Gen4BerryGraph.new()) as Gen4BerryGraph


func _dots(graph: Gen4Pentagon) -> int:
	return graph.pixels.get_data().count(1)


func test_the_size_is_told_in_tenths_of_an_inch() -> void:
	for row: Array in [[20, ["0", "8"]], [50, ["2", "0"]], [128, ["5", "0"]], [254, ["10", "0"]]]:
		assert_eq(Array(Gen4BerryTagPage.inches(row[0])), row[1], str(row[0]))


func test_the_bags_list_moves_under_a_choice_in_the_middle() -> void:
	for row: Array in [
		[[0, 1], 1, 20, [0, 2]], [[0, 5], 1, 20, [1, 5]], [[11, 5], 1, 20, [11, 6]], [[0, 5], 1, 9, [0, 6]],
		[[4, 5], -1, 20, [4, 4]], [[4, 3], -1, 20, [3, 3]], [[0, 3], -1, 20, [0, 2]],
	]:
		assert_eq(Gen4BerryTagPage.place_after(row[0], row[1], row[2]), row[3], str(row))


func test_the_graph_grows_from_its_middle_in_four_steps() -> void:
	var graph: Gen4BerryGraph = _graph()
	graph.grow(SPICY_ALONE, true)
	var sizes: Array[int] = []
	while not graph.settled:
		graph.step()
		sizes.append(_dots(graph))
	assert_eq(sizes.size(), Gen4Pentagon.STEPS + 1)
	var grown: Array[int] = sizes.duplicate()
	grown.sort()
	assert_eq(sizes, grown)
	assert_gt(sizes[-1], sizes[0])


func test_the_graph_goes_on_from_the_shape_it_has() -> void:
	var graph: Gen4BerryGraph = _graph()
	graph.grow(SPICY_ALONE, true)
	while not graph.settled:
		graph.step()
	var before: PackedByteArray = graph.pixels.get_data()
	graph.grow([0, 0, 0, 0, 40])
	assert_false(graph.settled)
	graph.step()
	assert_eq(graph.pixels.get_data(), before)
	while not graph.settled:
		graph.step()
	assert_ne(graph.pixels.get_data(), before)


func test_a_stronger_flavor_reaches_farther() -> void:
	var graph: Gen4BerryGraph = _graph()
	for corner: int in 5:
		var last: float = 0.0
		for strength: int in [0, 10, 40, Gen4Pentagon.MOST]:
			var numbers: Array = [0, 0, 0, 0, 0]
			numbers[corner] = strength
			var tip: Vector2 = graph.shape(numbers)[0 if corner < 3 else 1][[0, 1, 2, 3, 0][corner]]
			var reach: float = tip.distance_to(Vector2(1428, 1410))
			assert_gt(reach, last, "%d at %d" % [corner, strength])
			last = reach


func test_the_shape_stays_within_its_part_of_the_screen() -> void:
	for graph: Gen4Pentagon in [_graph(), autofree(Gen4SummaryGraph.new())]:
		for quad: PackedVector2Array in graph.shape([255, 255, 255, 255, 255]):
			for vertex: Vector2 in quad:
				assert_true(Rect2(graph.origin, graph._area.size).has_point(graph._spot(vertex)), str(vertex))
