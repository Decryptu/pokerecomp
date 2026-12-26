class_name Gen4AthleticsCoursePage
extends Gen4ScenePage

## A whole course of the Pokéathlon (`PokeathlonCourse`): the three Pokémon, the ceremonies and between them each
## event, told before and counted after. Answers what the script asks, or `{}` if nobody was chosen.

## The pages of the events there are; a course is run without its others, and not at all without any.
static var pages: Dictionary[int, GDScript] = {0: Gen4HurdleDashPage, 1: Gen4PennantCapturePage, 6: Gen4RelayRunPage, 3: Gen4BlockSmashPage, 4: Gen4DiscCatchPage, 5: Gen4LampJumpPage, 8: Gen4SnowThrowPage, 9: Gen4GoalRollPage}

enum Music { EVENT = 0x471, LAST_EVENT }
const MINUTE: int = 60000

var _course: int
var _advanced: bool


func _init(game_state: Gen4State, game_data: GameData, course: int, advanced: bool) -> void:
	super(game_data, game_state)
	_course = clampi(course, 0, Gen4Athletics.COURSES - 1)
	_advanced = advanced


static func events(course: int) -> Array:
	return Gen4Athletics.EVENTS_OF[course].filter(func(event: int) -> bool: return pages.has(event))


func _play() -> void:
	if events(_course).is_empty():
		finish()
		return
	var chosen: Dictionary = await visit(Gen4AthleticsTeamPage.new(state, data, _course, _advanced))
	if chosen.is_empty():
		finish()
		return
	var began: int = Time.get_ticks_msec()
	var mons: Array[Dictionary] = []
	mons.assign(chosen["mons"].map(func(where: Vector2i) -> Dictionary: return Gen4AthleticsTeamPage.find(state, where)))
	var run := Gen4AthleticsRun.new(state, data, _course, _advanced, mons, int(Time.get_date_dict_from_system()["day"]))
	run.events.assign(events(_course))
	await visit(Gen4AthleticsCeremonyPage.new(state, run, false))
	for index: int in run.events.size():
		await visit(Gen4AthleticsBriefPage.new(state, run, index))
		music(Music.EVENT if index < run.events.size() - 1 else Music.LAST_EVENT)
		await visit(pages[run.events[index]].new(state, run, run.events[index]))
		await visit(Gen4AthleticsStandingsPage.new(state, run, index))
	await visit(Gen4AthleticsCeremonyPage.new(state, run, true))
	var book := Gen4Athletics.new(state)
	book.count(Gen4Athletics.Counter.MINUTES, (Time.get_ticks_msec() - began) / MINUTE)
	finish(run.keep(book))
