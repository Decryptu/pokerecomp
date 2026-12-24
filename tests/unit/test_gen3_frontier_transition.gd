extends Gen3FrontierTest

const Type = Gen3BattleState.Type
const NONE: Array[int] = []


class TransitionCartridge extends FrontierCartridge: # Solid tiles of colour 1, red, wherever the art has any.
	func _runs_of(section: StringName) -> Dictionary:
		if section != &"transition":
			return super(section)
		var out: Dictionary = {}
		for name: String in Gen3TransitionAssets.TABLE:
			var size: Variant = Gen3TransitionAssets.TABLE[name][0]
			var run: PackedByteArray = _blank(size if size is int and size != Gen3Assets.LZ else 0x1800)
			if name.ends_with("_tiles"):
				run.fill(0x11)
			elif name.ends_with("_palette"):
				run.encode_u16(2, 0x1F)
			elif name.ends_with("_map"):
				run = _ones(0x800)
			out[name] = run
		out["squares_map"] = _blank(0x20)
		out["squares_spiral"] = PackedByteArray(range(35))
		out["squares_scatter"] = PackedByteArray(range(64))
		return out

	static func _ones(size: int) -> PackedByteArray:
		var out: PackedByteArray = _blank(size)
		for at: int in range(1, size, 2):
			out[at] = 0xF0
		return out


func _page(name: String) -> Gen3FrontierTransition:
	var data := TransitionCartridge.new()
	data.id = RomRegistry.EMERALD
	return Gen3FrontierTransition.new(data, {"picture": Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3FieldVram.rgba(0x7FFF)), "transition": name})


func _names() -> Array:
	var out: Array = []
	for place: int in Gen3BattleSetup.FRONTIER_TRANSITIONS:
		out.append_array(Gen3BattleSetup.FRONTIER_TRANSITIONS[place].filter(func(name: String) -> bool: return not name in out))
	return out


func test_each_covers_the_field_and_ends_in_black() -> void:
	assert_eq(_names().size(), 13)
	var red: Color = Gen3Canvas.solid(Vector2i.ONE, Gen3FieldVram.rgba(0x1F)).get_pixel(0, 0)
	for name: String in _names():
		var page: Gen3FrontierTransition = _page(name)
		var covered: bool = false
		for frame: int in 300:
			page.frame(NONE, NONE)
			covered = covered or frame % 5 == 0 and page.picture().get_pixel(120, 80) == red
			if page.finished:
				break
		assert_eq([page.finished, covered, page.picture().get_pixel(120, 80)], [true, true, Color.BLACK], name)


func test_circles_come_one_after_the_other_or_together() -> void:
	for row: Array in [["circles_meet", 3], ["circles_even_spiral", 3], ["circles_meet_in_turn", 1], ["circles_even_spiral_in_turn", 1]]:
		var page: Gen3FrontierTransition = _page(row[0])
		while page.view.sprites.is_empty():
			page.frame(NONE, NONE)
		assert_eq(page.view.sprites.size(), row[1], row[0])


func test_the_transition_goes_by_where_the_battle_is() -> void:
	var setup := Gen3BattleSetup.new(Gen3FieldFixture.stand(RomRegistry.EMERALD))
	setup.events.party.assign([Gen3MenuFixture.mon("A", {"level": 50})])
	for place: int in [Type.BATTLE_TOWER, Type.PALACE, Type.DOME, Type.PYRAMID]:
		var seen: Dictionary = {}
		for draw: int in 400:
			seen[setup._facility_transition(Type.TRAINER | place, 50)] = true
		var list: Array = Gen3BattleSetup.FRONTIER_TRANSITIONS.get(place, Gen3BattleSetup.FRONTIER_TRANSITIONS[0])
		assert_eq(seen.size(), list.size())
		assert_true(seen.keys().all(func(name: String) -> bool: return name in list))
	assert_eq([setup._facility_transition(Type.SECRET_BASE, 49), setup._facility_transition(Type.TRAINER_TOWER, 50)], ["pokeballs_trail", "big_pokeball"])
