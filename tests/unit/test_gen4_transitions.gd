extends GutTest

const LONGEST: int = 400


func _page(id: StringName) -> Gen4Page: ## With nothing of a cartridge.
	var data := GameData.new()
	data.id = id
	var page := Gen4Page.new(data)
	autofree(page.top)
	autofree(page.bottom)
	return page


func _length(page: Gen4Page, kind: int, each: Callable = Callable()) -> int:
	var transition := Gen4BattleTransition.new(page, kind)
	var frames: int = 0
	while not transition.done and frames < LONGEST:
		transition.step()
		frames += 1
		if each.is_valid():
			each.call()
	return frames


func test_a_number_starts_where_it_is_and_is_there_a_step_after_the_last() -> void:
	for tween: Gen4Tween in [Gen4Tween.whole(0, 16, 4), Gen4Tween.straight(0.0, 16.0, 4), Gen4Tween.curved(0.0, 16.0, 1.0, 4)]:
		var seen: Array[int] = []
		while not tween.done:
			tween.step()
			seen.append(tween.value)
		assert_eq(seen.size(), 5)
		assert_eq(seen[0], 0)
		assert_eq(tween.at() if seen[-1] > 16 else float(tween.value), 16.0)
	var curve: Gen4Tween = Gen4Tween.curved(0.0, 16.0, 1.0, 4)
	curve.step()
	curve.step()
	assert_eq(curve.at(), 1.75, "a step at the first rate, and half of what bends it")


func test_the_ways_into_a_wild_battle_last_as_long_as_the_games() -> void:
	var lengths: Dictionary[StringName, Dictionary] = {
		&"platinum": {0: 40, 1: 40, 2: 37, 3: 37, 4: 39, 5: 39}, &"heartgold": {0: 54, 1: 54, 4: 54, 5: 54},
	}
	for id: StringName in lengths:
		for kind: int in lengths[id]:
			var page: Gen4Page = _page(id)
			var nodes: int = page.top.get_child_count()
			assert_eq(_length(page, kind), lengths[id][kind], "%s %d" % [id, kind])
			assert_eq([page.top.brightness, page.bottom.brightness], [Gen4Page.DARK, Gen4Page.DARK])
			var kept: Array[Node] = page.top.get_children().filter(func(child: Node) -> bool: return not child.is_queued_for_deletion())
			assert_eq(kept.size(), nodes, "%s %d leaves nothing behind" % [id, kind])


func test_the_screen_flashes_white_for_the_stronger_and_black_for_the_weaker() -> void:
	for row: Array in [[&"platinum", 0, Gen4Page.DARK], [&"platinum", 1, Gen4Page.WHITE], [&"heartgold", 0, Gen4Page.WHITE], [&"heartgold", 1, Gen4Page.DARK]]:
		var page: Gen4Page = _page(row[0])
		var full: Array[int] = [0]
		_length(page, row[1], func() -> void: full[0] += int(page.top.brightness == row[2] and page.bottom.brightness != 0))
		assert_gte(full[0], 2, "%s %d twice" % [row[0], row[1]])


func test_every_block_of_johtos_goes_dark_once() -> void:
	for pairs: Array[Vector2i] in [Gen4TransitionJohto._rows(true), Gen4TransitionJohto._rows(false), Gen4TransitionJohto._diagonals(true), Gen4TransitionJohto._diagonals(false)]:
		var cells: Array[int] = []
		for pair: Vector2i in pairs:
			cells.append_array([pair.x, pair.y])
		cells.sort()
		assert_eq(cells, Array(range(48), TYPE_INT, &"", null))
	assert_eq(Gen4TransitionJohto._diagonals(true).slice(0, 5), [Vector2i(0, 1), Vector2i(2, 8), Vector2i(9, 3), Vector2i(16, 10), Vector2i(4, 17)] as Array[Vector2i])
