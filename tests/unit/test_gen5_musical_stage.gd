extends GutTest

## The rules of a Musical's stage, which no cartridge is needed for.

var _heard: Array[StringName]


func _stage(points: Array, own: int = 0) -> Gen5MusicalStage:
	var cast: Array[Gen5MusicalPerformer] = []
	for place: int in points.size():
		var who := Gen5MusicalPerformer.new()
		who.points = points[place]
		who.at.x = 160.0 + place * 64.0
		var prop := Gen5MusicalPerformer.Prop.new()
		prop.place = 7
		prop.effect = Gen5MusicalPerformer.Effect.SPIN
		who.props.append(prop)
		cast.append(who)
	var out := Gen5MusicalStage.new(cast, own, [9, 6, 3, 2])
	_heard = []
	out.heard.connect(func(id: StringName) -> void: _heard.append(id))
	return out


func _run(stage: Gen5MusicalStage, frames: int) -> void:
	for frame: int in frames:
		stage.tick()
		for who: Gen5MusicalPerformer in stage.performers:
			who.tick()
		stage.settle()


func test_a_used_prop_wins_points_after_its_time_in_the_light() -> void:
	var stage: Gen5MusicalStage = _stage([10, 10, 10, 10])
	stage.use(0, 7)
	_run(stage, 1)
	assert_eq(stage.lit, 0)
	_run(stage, Gen5MusicalStage.LIT_FOR)
	assert_eq(stage.lit, Gen5MusicalStage.NOBODY)
	assert_eq(stage.performers[0].bonus, 9)
	assert_eq(stage.performers[0].liked, [7] as Array[int])
	assert_false(stage.performers[0].has_ready(7))
	assert_has(_heard, &"SEQ_SE_MSCL_10")


func test_who_steps_into_anothers_light_wins_nothing() -> void:
	var stage: Gen5MusicalStage = _stage([10, 10, 10, 10])
	stage.use(0, 7)
	_run(stage, 20)
	stage.use(1, 7)
	_run(stage, 400)
	assert_eq(stage.performers[0].bonus + stage.performers[1].bonus, 0)


func test_the_audience_looks_at_the_best_unless_there_is_one_light() -> void:
	var stage: Gen5MusicalStage = _stage([10, 30, 30, 20])
	stage.settle()
	assert_eq(stage.cheered, [1, 2] as Array[int])
	assert_eq(stage.best(), 2)
	stage.light(0, Vector3(300.0, 100.0, 0.0))
	stage.settle()
	assert_eq(stage.gazed_at, 0)
	stage.focus(3)
	stage.settle()
	assert_eq(stage.cheered, [3] as Array[int])


func test_the_view_follows_the_players_own_once_the_curtain_was_up() -> void:
	var stage: Gen5MusicalStage = _stage([1, 1, 1, 1], 3)
	_run(stage, 20)
	assert_eq(stage.scroll, Gen5MusicalStage.HALF)
	stage.curtain = Gen5MusicalStage.OPEN
	_run(stage, 60)
	assert_eq(stage.scroll, 160 + 3 * 64 - Gen5MusicalStage.HALF)


func test_the_line_up_counts_from_the_best() -> void:
	assert_eq(Gen5MusicalDirector.ranks_about(2, [160.0, 224.0, 288.0, 352.0]), [-2, -1, 0, 1] as Array[int])


func test_the_seats_are_shared_by_the_points() -> void:
	var seats: Array[int] = Gen5MusicalSeats.share([30, 30, 0, 0], 60)
	assert_eq(seats.count(0), 30)
	assert_eq(seats.count(1), 30)
