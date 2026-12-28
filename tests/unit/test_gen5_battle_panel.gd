extends GutTest
## The lower screen of a battle in Unova: who a move reaches, the bars, and the finger of the lesson.


class Cartridge extends GameData:
	func gen4_files() -> Gen4Files:
		return null


class Finger extends Gen5BattleFinger:
	func _open(_page: Gen4Page, _row: int) -> Gen4Cells:
		var out := Gen4Cells.new()
		for times: Array in [[1, 1, 1, 3, 4, 11, 4, 3, 1, 1], [2, 2, 2, 4, 4, 4, 6, 4, 20]]:
			out.sequences.append({"mode": Gen4Sprite.FORWARD_LOOP, "loop": 0, "frames": times.map(func(time: int) -> Dictionary: return {"cell": 0, "time": time})})
		return out


func test_the_far_side_of_three_is_out_of_reach() -> void:
	assert_eq(Gen5PanelButtons.in_order(3), [5, 3, 1, 0, 2, 4] as Array[int])
	assert_eq(Gen5PanelButtons.reached(3, 0, Gen5PanelButtons.Reach.CHOSEN), [5, 3, 2] as Array[int])
	assert_eq(Gen5PanelButtons.reached(3, 2, Gen5PanelButtons.Reach.CHOSEN), [5, 3, 1, 0, 4] as Array[int])
	assert_eq(Gen5PanelButtons.reached(3, 4, Gen5PanelButtons.Reach.FOES_AROUND), [3, 1] as Array[int])
	assert_eq(Gen5PanelButtons.reached(2, 0, Gen5PanelButtons.Reach.USER), [0] as Array[int])


func test_nothing_is_chosen_before_the_pen_comes_down() -> void:
	var buttons: Gen5PanelButtons = Gen5PanelButtons.command(false)
	assert_eq(buttons.touched(Gen4Pad.new()), Gen5PanelButtons.NOWHERE)
	assert_eq(buttons.touched(Gen4Pad.new().step([], [], buttons.areas[Gen5PanelButtons.BAG].get_center())), Gen5PanelButtons.BAG)


func test_all_at_once_are_one_button() -> void:
	var foes: Array[int] = [3, 1]
	var buttons: Gen5PanelButtons = Gen5PanelButtons.targets(2, foes, false)
	assert_eq(buttons.stops.size(), 2, "They, and the way back.")
	assert_eq(buttons.rows[1], buttons.rows[3])
	assert_eq(buttons.enabled, [false, true, false, true, true] as Array[bool])


func test_a_bar_of_few_points_goes_by_pixels() -> void:
	var meter := Gen5Meter.new(48)
	meter.put(20, 20)
	meter.go(10)
	var before: int = meter.filled()
	var steps: int = 0
	while meter.step():
		assert_between(before - meter.filled(), 0, 1)
		before = meter.filled()
		steps += 1
	assert_eq(meter.value(), 10)
	assert_eq(meter.filled(), 24)
	assert_between(steps, 24, 25)


func test_the_contests_are_found_to_be_hidden() -> void:
	for screens: Dictionary in [Gen4BattlePartyLayout.SCREENS, Gen5BattlePartyLayout.screens()]:
		assert_eq(Gen4BattlePartyLayout.contests_among(screens[&"learn"]["buttons"]), 5)
		assert_eq(Gen4BattlePartyLayout.contests_among(screens[&"confirm"]["buttons"]), 1)
		assert_eq(Gen4BattlePartyLayout.contests_among(screens[&"party"]["buttons"]), -1)


func test_the_finger_goes_over_twice_and_then_down() -> void:
	var page := Gen4Page.new(Cartridge.new())
	var finger := Finger.new(page, 0, Gen5BattleFinger.ON_PANEL)
	finger.show(Vector2i(40, 40))
	var ticks: int = 0
	while not finger.pressed and ticks < 500:
		finger.step()
		ticks += 1
	assert_eq(ticks, 60 + 24)
	finger.step()
	assert_false(finger.pressed)
	for tick: int in Gen5BattleFinger.ON_PANEL.y:
		finger.step()
	assert_false(finger.busy())
	page.close()
