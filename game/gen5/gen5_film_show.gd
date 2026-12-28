class_name Gen5FilmShow
extends RefCounted

## A film of Pokéstar Studios from its leader to its credits (`EventPokestar_RunWatch`), one page after the other.

const PLACE := Vector2i(9, 14) ## A battle indoors, and its ground.
const SONG_ENDS: int = 20
const SONG_COMES := Vector2i(30, 60)

var _field: Gen5Field
var _row: Dictionary
var _film: Dictionary
var _pages: Array[Callable] = [_briefing, _battle, _credits]


func _init(field: Gen5Field, row: Dictionary) -> void: ## [param row] as `Gen5ScriptStudio` asks for it.
	_field = field
	_row = row
	_film = (row["made"] as Dictionary).merged({"shown": true, "may_skip": bool(row["may_skip"])})


func title() -> Gen4Page:
	var out := Gen5FilmTitlePage.new(_field.data, int(_film["film"]), _field.state.gender == 1, _star())
	out.sounds.append({"kind": "push_music", "id": 0, "frames": SONG_ENDS})
	return out


func next(result: Dictionary) -> Variant: ## The page that follows the one that gave [param result], or true: a film that was left counts as watched.
	_film["seats"] = result.get("seats", _film.get("seats", 0))
	if not _pages.is_empty() and not result.get("left", false):
		return (_pages.pop_front() as Callable).call()
	_field.put({"kind": "pop_music", "out": SONG_COMES.x, "in": SONG_COMES.y})
	return true


func _star() -> String:
	return Gen4Records.species_name(_field.data, int(_film["party"][0]["species"]))


func _briefing() -> Gen4Page:
	return Gen5FilmBriefingPage.new(_field.data, _field.state, int(_film["film"]), int(_film["audience"]), _star(), bool(_row["may_skip"]))


func _battle() -> Gen4Page:
	var shoot := Gen5Shoot.new(_field.data.gen4_files(), int(_film["film"]), 0)
	var setup: Dictionary = Gen5BattleSetup.of_field(_field, {"setup": {
		"player": (_film["party"] as Array).duplicate(true), "enemy": _row["enemy"], "trainer_a": _row["trainer_a"], "style": 0,
		"background": PLACE.x, "terrain": PLACE.y, "no_experience": true, "no_bag": true, "no_money": true, "no_blackout": true,
		"film": _film, "player_class": shoot.own_class(_field.state.gender == 1),
	}})
	var out := Gen5BattlePage.new(_field.data, _field.state, setup)
	out.sounds.append({"kind": "music", "id": shoot.song()})
	return out


func _credits() -> Gen4Page:
	return Gen5FilmCreditsPage.new(_field.data, _field.state, _film, _row["enemy"], bool(_row["may_skip"]))
