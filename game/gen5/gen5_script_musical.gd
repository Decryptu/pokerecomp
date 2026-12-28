class_name Gen5ScriptMusical
extends Gen5ScriptCommands
## The commands of the Musical Theater (`script_command_musical.c`), and the way through a show from page to page.

enum Asks { SHOWS, WINS, LAST, MOST, PROGRAM, CHOOSE, HAS_WORN, HAS_PHOTO, LEAST, FIRST_MOST, SECOND, MAY_JOIN, MAY_JOIN_MON, IS_DRESSED, HAS_SENT, HAS_PROP,
	PLACE = 30, HIGHEST, LOWEST, POINTS, ENTRY = 35, KIND, RANKED, BEST_KIND, LOOK }
enum Words { SHOW_SENT, PROP, TITLE, AUDIENCE, STYLE, OWNER, PERFORMER, SUMMARY, PROP_WITH_ARTICLE }
enum Gift { OPINION, WORDS, WORDS_WITH_PROP, HAS_PROP, PROP }
enum Tells { DRESS = 3, STAGE = 4, END = 5 }

const SHOW: int = 0
const PHOTO: int = 2
const ROOM: Vector3i = Vector3i(8, 0, 12)
const HALL: Vector3i = Vector3i(14, 0, 12)
const BACK: Dictionary[StringName, int] = {Gen5Layout.FIRST: 10444, Gen5Layout.SECOND: 10454} ## The script in the hall.
const ZONE: int = 77 ## The theater, before its dressing room.
const APART: int = 2 ## Squares between two places of the dressing room.
const OPINIONS: Array[int] = [24, 15, 45, 12, 0]
const COMMENT: int = 5
const COMMENT_WITH_PROP: int = 15
const NAMES_FROM: int = 3
const SHOWS: int = 0x72 ## Of [Gen5Counts].
const BEST_SHOWS: int = 0x73
const POINTS: int = 0x76
const SONG_ENDS: int = 30
const SONG_COMES: int = 60

var show: Gen5MusicalShow
var _musical: Gen5Musical


func musical() -> Gen5Musical:
	if _musical == null or _musical.record != state.extra.get(Gen5Musical.RECORD):
		_musical = Gen5Musical.new(field.files, state)
	return _musical


func get_musical_comm(_values: PackedInt32Array) -> int: ## Nothing goes on with anybody else.
	return 0


func cmd_musical_select_mon(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	return ask({"kind": "screen", "screen": "party", "mode": "select"}, [values[0], values[1]])


func cmd_musical_call_dress_up(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(_dress.bind(values[0], false))
	return true


func _dress(slot: int, for_show: bool) -> void:
	var worn: Variant = await field.ask({"kind": "screen", "screen": "dress_up", "slot": slot, "show": for_show, "props": musical().record.props,
			"fresh": musical().record.fresh, "worn": musical().record.worn})
	musical().record["fresh"] = []
	musical().wear(worn if worn is Array else [])


func cmd_musical_call(_context: Gen5ScriptContext, values: PackedInt32Array) -> bool:
	if values[1] == PHOTO:
		return ask({"kind": "screen", "screen": "musical_photo", "photo": musical().record.photo, "keep": false})
	if values[1] == SHOW:
		field.run_task(_play.bind(values[0]))
		host.leave()
	return true


func _play(slot: int) -> void: ## `MusicalEvent_Callback`
	var mon: Dictionary = state.party[slot]
	show = Gen5MusicalShow.new(field.files, musical(), field.below)
	show.cast(_own(mon), field.data.gen4_names(&"performer_names"), field.data.gen4_names(&"performer_owners"))
	await field.change_zone(&"plain", {"zone": ZONE + 1, "at": ROOM + Vector3i(show.own_place() * APART, 0, 0), "facing": Gen4Object.Way.NORTH})
	await host.within(Tells.DRESS)
	await _leave(true)
	await _dress(slot, true)
	await _leave(false)
	show.performers[show.own_place()]["worn"] = musical().record.worn
	await host.within(Tells.STAGE)
	await _leave(true)
	await _stage()
	await _leave(false)
	_count(mon)
	await host.within(Tells.END)
	await field.change_zone(&"plain", {"zone": ZONE, "at": HALL, "facing": Gen4Object.Way.SOUTH})
	show = null
	await host.within(BACK[field.family])


func _leave(on: bool) -> void: ## `MusicalEvent_LeaveField` and `MusicalEvent_ReturnToField`, with the field's music.
	if on:
		field.put({"kind": "push_music", "id": 0, "frames": SONG_ENDS})
		await field.wait(SONG_ENDS / 2)
	await field.ask({"kind": "field_away", "on": on})
	if not on:
		field.put({"kind": "pop_music", "out": 0, "in": SONG_COMES})


func _own(mon: Dictionary) -> Dictionary:
	return {"species": int(mon.species), "form": int(mon.get("form", 0)), "sex": Gen5Mon.gender_of(field.data, int(mon.species), int(mon.personality)),
		"shiny": Gen5Mon.is_shiny(mon),
		"personality": int(mon.personality), "name": mon.nickname, "owner": state.player_name, "look": 0, "worn": [], "liked": [], "use": 0, "points": 0,
		"kinds": [0, 0, 0, 0]}


func _stage() -> void:
	show.judge()
	var liked: Variant = await field.ask({"kind": "screen", "screen": "musical_stage", "program": show.program, "title": show.title,
			"performers": show.performers, "own": show.own_place(), "each": show.each, "points": show.points})
	show.like(liked if liked is Array else [])
	show.rank()
	var taken: Dictionary = show.photo(field.clock.now.call())
	if await field.ask({"kind": "screen", "screen": "musical_photo", "photo": taken, "keep": true}):
		musical().record["photo"] = taken


func _count(mon: Dictionary) -> void:
	var won: bool = show.finish()
	Gen5Mon.adjust_friendship(field.data, mon, Gen5Mon.Friendship.CONTEST_WIN, field.header.label, state.random, field.powers.friendship())
	Gen5Counts.add(field.family, state, SHOWS)
	if won:
		Gen5Counts.add(field.family, state, BEST_SHOWS)
	Gen5Counts.add(field.family, state, POINTS, show.points_at(show.own_place()))


func get_musical_get_info(values: PackedInt32Array) -> int:
	if values[0] >= Asks.PLACE:
		return _of_show(values[0] as Asks, values[1]) if show != null else 0
	var kept: Dictionary = musical().record
	match values[0]:
		Asks.SHOWS:
			return int(kept.shows)
		Asks.WINS:
			return int(kept.wins)
		Asks.LAST:
			return int(kept.last)
		Asks.MOST:
			return musical().most(false)
		Asks.PROGRAM:
			return int(kept.program)
		Asks.CHOOSE:
			kept["program"] = values[1]
		Asks.HAS_WORN:
			return int(musical().most(true) != Gen5Musical.Kind.NONE)
		Asks.HAS_PHOTO:
			return int(not kept.photo.is_empty())
		Asks.LEAST:
			return musical().least()
		Asks.FIRST_MOST:
			return musical().most(true)
		Asks.SECOND:
			return musical().second()
		Asks.MAY_JOIN:
			return state.party.filter(Gen5Musical.may_join).size()
		Asks.MAY_JOIN_MON:
			return int(Gen5Musical.may_join(state.party[values[1]]))
		Asks.IS_DRESSED:
			return int(not kept.worn.is_empty())
		Asks.HAS_PROP:
			return int(musical().has(values[1]))
	return 0


func _of_show(what: Asks, about: int) -> int:
	match what:
		Asks.PLACE:
			return show.own_place()
		Asks.HIGHEST:
			return show.points_at(show.ranking[0])
		Asks.LOWEST:
			return show.points_at(show.ranking[-1])
		Asks.POINTS:
			return show.points_at(about)
		Asks.ENTRY:
			return show.entry_at(about)
		Asks.KIND:
			return show.top_kind()
		Asks.RANKED:
			return show.ranking[about]
		Asks.BEST_KIND:
			return show.best_kind(about)
		Asks.LOOK:
			return int(show.performers[about]["look"])
	return 0


func get_musical_get_audience_gift(values: PackedInt32Array) -> int:
	var gift: Array = musical().record.gifts[values[0]]
	match values[1]:
		Gift.OPINION:
			return OPINIONS[int(gift[0])]
		Gift.WORDS:
			return values[0] + COMMENT
		Gift.WORDS_WITH_PROP:
			return values[0] + COMMENT_WITH_PROP
		Gift.HAS_PROP:
			return int(int(gift[1]) >= 0)
	return maxi(int(gift[1]), 0)


func do_musical_clear_audience_gift(values: PackedInt32Array) -> void:
	musical().record.gifts[values[0]][1] = -1


func do_musical_add_prop(values: PackedInt32Array) -> void:
	musical().add(values[0])


func get_musical_is_prop_owned(values: PackedInt32Array) -> int:
	return int(musical().has(values[0]))


func get_musical_get_owned_prop_count(_values: PackedInt32Array) -> int: ## Only whether it is all of them.
	return int(musical().record.props.size() == Gen5Musical.PROPS)


func do_word_musical_info(values: PackedInt32Array) -> void: ## What, the place of the word and about whom.
	var about: int = values[2]
	if show == null and values[0] in [Words.TITLE, Words.OWNER, Words.PERFORMER]: # Nobody is on the stage.
		return
	match values[0]:
		Words.SHOW_SENT:
			host.names[values[1]] = ""
		Words.PROP:
			host.names[values[1]] = host.word(&"prop_names", about + NAMES_FROM)
		Words.PROP_WITH_ARTICLE:
			host.names[values[1]] = host.word(&"prop_names_with_articles", about + NAMES_FROM)
		Words.TITLE:
			host.names[values[1]] = show.title
		Words.AUDIENCE:
			host.names[values[1]] = host.word(&"musical_words", about)
		Words.STYLE:
			host.names[values[1]] = host.word(&"musical_words", about + Gen5Musical.STYLES)
		Words.OWNER:
			host.names[values[1]] = show.performers[about]["owner"]
		Words.PERFORMER:
			host.names[values[1]] = show.performers[about]["name"]
		Words.SUMMARY:
			var said: Array[int] = musical().summary()
			for slot: int in said.size():
				host.names[slot] = host.word(&"musical_words", said[slot])
