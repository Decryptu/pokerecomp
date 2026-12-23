extends GutTest


class Plain extends Gen3MapPopup: # Counts its drawings instead of making them.
	var drawn: int = 0

	func _render() -> Image:
		drawn += 1
		return Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)

	func _section(map: Array) -> int:
		return int(map[1])


func _popup(id: StringName) -> Plain:
	var data := GameData.new()
	data.id = id
	return Plain.new(data)


func _frames_until(popup: Plain, state: Gen3MapPopup.State) -> int:
	for count: int in 400:
		if popup.state == state:
			return count
		popup.frame()
	return -1


func test_slides_in_rests_two_seconds_and_leaves() -> void:
	var popup: Plain = _popup(RomRegistry.RUBY)
	popup.show([0, 3])
	assert_eq(_frames_until(popup, Gen3MapPopup.State.RESTING), 16)
	assert_eq(_frames_until(popup, Gen3MapPopup.State.LEAVING), 121)
	assert_eq(_frames_until(popup, Gen3MapPopup.State.GONE), 16)


func test_a_new_name_waits_for_the_old_one_to_leave() -> void:
	var popup: Plain = _popup(RomRegistry.EMERALD)
	popup.show([0, 3])
	_frames_until(popup, Gen3MapPopup.State.RESTING)
	popup.show([0, 4])
	assert_eq([popup.state, popup.drawn], [Gen3MapPopup.State.LEAVING, 1])
	assert_eq(_frames_until(popup, Gen3MapPopup.State.ENTERING), 20 + 31)
	assert_eq(popup.drawn, 2)


func test_crossing_within_one_place_is_quiet_by_engine() -> void:
	for row: Array in [[RomRegistry.RUBY, 3, true], [RomRegistry.FIRERED, 3, false], [RomRegistry.EMERALD, 3, true], [RomRegistry.EMERALD, Gen3MapPopup.FRONTIER, false]]:
		var popup: Plain = _popup(row[0])
		popup.crossed([0, row[1]], [1, row[1]])
		assert_eq(popup.state != Gen3MapPopup.State.GONE, row[2], "%s over section %d" % [row[0], row[1]])


func test_a_map_that_loads_drops_the_last_name() -> void:
	var popup: Plain = _popup(RomRegistry.EMERALD)
	popup.show([0, 3])
	_frames_until(popup, Gen3MapPopup.State.RESTING)
	popup.arrived([0, 4])
	assert_eq(popup.state, Gen3MapPopup.State.GONE)


func test_the_hide_flag_keeps_it_away() -> void:
	var data := GameData.new()
	data.id = RomRegistry.EMERALD
	var events := Gen3EventData.new(RomRegistry.EMERALD)
	events.flag_set(Gen3MapPopup.HIDE_FLAG)
	var popup := Plain.new(data, events)
	popup.show([0, 3])
	assert_eq(popup.state, Gen3MapPopup.State.GONE)


func test_floors_and_themes() -> void:
	assert_eq([Gen3MapPopup.floor_text(0), Gen3MapPopup.floor_text(3), Gen3MapPopup.floor_text(-2), Gen3MapPopup.floor_text(127)], ["", " 3F", " B2F", " ROOFTOP"])
	assert_eq([Gen3MapPopup.theme_row(58), Gen3MapPopup.theme_row(100), Gen3MapPopup.theme_row(197)], [58, 0, 88])
