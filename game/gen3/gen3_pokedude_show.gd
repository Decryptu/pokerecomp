class_name Gen3PokedudeShow
extends Gen3Screen # What the Poké Dude shows of a bag: its own page over a bag of his, worked by buttons nobody presses. Options: `show`, and in battle his `party` and who of it is `active`. B is out of the lesson.

const ITEMS: Dictionary = {13: 1, 14: 1, 366: 1, 364: 1, 4: 5, 3: 1, 8: 1}
const MACHINES: Array[int] = [289, 291, 297, 323] # TM01, TM03, TM09 and TM35.
const ANTIDOTE: int = 14
const BAG_PACE: int = 102 # Frames between two buttons.
const PARTY_PACE: int = 80
const SHOWS: Dictionary = { # The pages of each, and what is pressed on them.
	"register": [["bag", BAG_PACE, [PokeButton.RIGHT, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A]]],
	"machines": [["bag", BAG_PACE, [PokeButton.RIGHT, PokeButton.DOWN, PokeButton.A, PokeButton.A]], ["case", BAG_PACE, []]],
	"status": [["bag", BAG_PACE, [PokeButton.DOWN, PokeButton.A, PokeButton.A]], ["medicine", PARTY_PACE, [PokeButton.A]]],
	"catching": [["bag", BAG_PACE, [PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.DOWN, PokeButton.DOWN, PokeButton.UP, PokeButton.UP, PokeButton.A, PokeButton.A]]],
	"switch": [["party", PARTY_PACE, [PokeButton.RIGHT, PokeButton.A, PokeButton.A]]],
}

var data: GameData
var options: Dictionary
var his: Gen3EventData # The stand-in for the player's save, which is never touched.
var page: Gen3MenuScreen
var _pages: Array = []
var _clock: int = 0
var _over: bool = false


func _init(game_data: GameData, events: Gen3EventData, screen_options: Dictionary = {}) -> void:
	data = game_data
	options = screen_options
	his = Gen3EventData.new(events.game)
	for name: String in ["player_name", "rival_name", "gender", "options", "random", "trainer_id"]:
		his.set(name, events.get(name))
	his.bag = Gen3Bag.new(data, his)
	for item: int in ITEMS:
		his.bag.add(item, ITEMS[item])
	for mon: Dictionary in options.get("party", []):
		if not mon.is_empty():
			his.party.append(mon)
	_pages = (SHOWS[options.get("show", "register")] as Array).duplicate()
	_turn_page()


func _turn_page() -> void:
	_clock = 0
	var fights: Dictionary = options.merged({"mode": "battle"})
	match String(_pages[0][0]):
		"case":
			for item: int in MACHINES:
				his.bag.add(item, 1)
			page = Gen3PokedudeCase.new(data, his, options.merged({"page": &"tm_case", "pocket": &"machines"}))
		"party": page = Gen3PartyScreen.new(data, his, fights)
		"medicine": page = Gen3PartyScreen.new(data, his, fights.merged({"mode": "battle_item", "item": ANTIDOTE}, true))
		_: page = HisBag.new(data, his, fights if options.has("party") else options)


func frame(_held: Array[int], pressed: Array[int]) -> void:
	if finished:
		return
	var keys: Array[int] = []
	if page.fade == 0 and not _over:
		if PokeButton.B in pressed:
			_over = true
			page.leave({"action": "quit"})
		else:
			keys = _press(pressed)
	page.frame(keys, keys)
	sounds.append_array(page.take_sounds())
	if page.finished:
		_pages.pop_front()
		if _over or _pages.is_empty():
			finish({"action": "quit" if _over else "done"})
		else:
			_turn_page()


func _press(pressed: Array[int]) -> Array[int]: # The next button once its time has come, or the player's own where the page asks for them.
	var script: Array = _pages[0][2]
	if script.is_empty():
		return pressed
	var keys: Array[int] = []
	var pace: int = _pages[0][1]
	if _clock > 0 and _clock % pace == 0 and _clock / pace <= script.size():
		keys.append(script[_clock / pace - 1])
	_clock += 1
	return keys


func nested() -> Gen3Screen:
	return page


func picture() -> Image:
	return page.picture()


class HisBag extends Gen3BagScreen: # The TM CASE he opens is a page of its own.
	func _open_container(_container: StringName) -> void:
		leave({"action": "open"})
