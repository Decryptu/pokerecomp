extends GutTest

## The manual's list of buttons: how it scrolls for the pad.


class Rows:
	extends Gen5ManualList

	func _init(count: int) -> void:
		_items = range(count).map(func(index: int) -> Array: return [str(index), false])
		_slider = Gen4Sprite.new()
		by_pen = false

	func _fill() -> void:
		pass


func _after(rows: Rows, button: int, times: int = 1) -> Vector2i:
	for index: int in times:
		rows._move(Gen4Pad.new().step([button], [button]))
	return Vector2i(rows.scroll, rows.cursor)


func _rows(count: int) -> Rows:
	var out := Rows.new(count)
	autofree(out._slider)
	return out


func test_down_scrolls_once_the_cursor_is_at_the_bottom() -> void:
	var rows: Rows = _rows(8)
	assert_eq(_after(rows, PokeButton.DOWN, 5), Vector2i(0, 5))
	assert_eq(_after(rows, PokeButton.DOWN), Vector2i(1, 6))
	assert_eq(_after(rows, PokeButton.DOWN, 2), Vector2i(0, 0), "after the last comes the first")
	assert_eq(_after(rows, PokeButton.UP), Vector2i(2, 7))


func test_sides_turn_a_page() -> void:
	var rows: Rows = _rows(20)
	_after(rows, PokeButton.DOWN, 2)
	assert_eq(_after(rows, PokeButton.RIGHT, 2), Vector2i(12, 14))
	assert_eq(_after(rows, PokeButton.RIGHT), Vector2i(14, 19))
	assert_eq(_after(rows, PokeButton.LEFT, 4), Vector2i(0, 0))


func test_a_short_list_does_not_scroll() -> void:
	var rows: Rows = _rows(3)
	assert_eq(_after(rows, PokeButton.RIGHT), Vector2i(0, 2))
	assert_eq(_after(rows, PokeButton.LEFT), Vector2i(0, 0))


func test_the_slider_follows_the_list() -> void:
	var rows: Rows = _rows(58)
	assert_eq(rows._slider_y(), Gen5ManualList.SLIDER.y)
	for scroll: int in rows._last_scroll() + 1:
		rows.scroll = scroll
		assert_eq(rows._scroll_at(rows._edge(scroll)), scroll)
	assert_eq(rows._slider_y(), Gen5ManualList.SLIDER.z)
