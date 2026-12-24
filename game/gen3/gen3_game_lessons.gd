class_name Gen3GameLessons
extends RefCounted # `teachy_tv.c`'s comings and goings: the set, the battles and the bags its lessons turn to, and back to where it was switched on.

var game: Gen3Game
var _registered: bool = false
var _then := Callable()
var _place := Vector2i.ZERO


func _init(session: Gen3Game, registered: bool, then: Callable) -> void: # [param then] is called once the set is off again.
	game = session
	_registered = registered
	_then = Gen3Game.kept(then)


func watch(more: Dictionary = {}) -> void:
	game.push(game.open(&"teachy_tv", {"registered": _registered, "place": _place}.merged(more)), _seen)


func _seen(answer: Dictionary) -> void:
	_place = answer.get("place", Vector2i.ZERO)
	var lesson: int = int(answer.get("lesson", -1))
	match String(answer.get("action", "")):
		"battle": _stage(lesson, answer["picture"])
		"bag": game.push(game.open(&"pokedude_show", {"show": "machines" if lesson == Gen3TeachyTvScreen.Lesson.TMS else "register"}), func(shown: Dictionary) -> void:
			watch({} if shown.get("action", "") == "quit" else {"lesson": lesson}))
		_:
			game.music.play_map()
			_then.call()


func _stage(lesson: int, picture: Image) -> void: # `TeachyTvSetupBattle…`: the wild song over the set's own picture.
	var setup: Dictionary = Gen3BattleSetup.new(game.field).lesson(lesson)
	game.music.take({"kind": "battle_song", "id": setup["music"]})
	game.push(game.open(&"transition", {"picture": picture, "ground": picture, "transition": setup["transition"]}), func(_done: Dictionary) -> void:
		game.push(game.open(&"battle", setup), func(answer: Dictionary) -> void:
			watch({} if int(answer.get("outcome", 0)) == Gen3TrainerBattle.Outcome.DREW else {"lesson": lesson})))
