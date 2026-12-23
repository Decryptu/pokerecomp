class_name Gen3DewfordTrend
extends RefCounted # dewford_trend.c: the phrases Hoenn talks about, the trendiest first, kept as `trends` in [member Gen3EventData.easy_chat].

const COUNT: int = 5
const DAILY: int = 5 # How much trendiness a day moves.
const CONDITIONS: int = 10
const HOBBIES: int = 13
const LIFESTYLE: int = 12
const CHANGED_FLAG: Dictionary = {&"ruby": 0x833, &"emerald": 0x893}

var chat: Gen3EasyChat
var events: Gen3EventData
var rows: Array = [] # `words`, `now`, `most`, whether it is `rising`, and `rand`, drawn once for whoever wants a number that lasts as long as the phrase.


func _init(data: GameData, event_data: Gen3EventData) -> void: # `InitDewfordTrend`, the first time anyone asks.
	events = event_data
	chat = Gen3EasyChat.new(data, events)
	if not events.easy_chat.has("trends"):
		var made: Array = []
		for at: int in COUNT:
			var first: int = chat.random_word(CONDITIONS)
			var second: int = chat.random_word(LIFESTYLE if events.random.next() & 1 != 0 else HOBBIES)
			made.append(_seeded([first, second], events.random.next() & 1 != 0))
		_sort(events, made)
		events.easy_chat["trends"] = made
	rows = events.easy_chat["trends"]


func words(at: int = 0) -> Array:
	return rows[at]["words"].map(func(word: Variant) -> int: return int(word))


func text(at: int = 0) -> String: # `BufferTrendyPhraseString`.
	return chat.lines(words(at), 2, 1)[0]


func boring() -> bool: # `IsTrendyPhraseBoring`.
	return int(rows[0]["now"]) - int(rows[1]["now"]) <= 1 and not rows[0]["rising"] and rows[1]["rising"]


func painting() -> int: # `GetDewfordHallPaintingNameIndex`.
	return (words()[0] + words()[1]) & 7


func seed_number() -> int: # What the slot machines are ordered by.
	return int(rows[0]["now"]) + int(rows[0].get("rand", 0))


static func rand_of(from: Gen3EventData) -> int: # `dewfordTrends[0].rand`, 0 until anyone asks.
	return int(from.easy_chat["trends"][0].get("rand", 0)) if from.easy_chat.has("trends") else 0


func submit(phrase: Array) -> bool: # `TrySetTrendyPhrase`: whether [param phrase] is what everyone says from now on.
	for at: int in rows.size():
		if words(at) == phrase:
			return false
	var flag: int = CHANGED_FLAG[chat.engine]
	if not events.flag_get(flag):
		events.flag_set(flag)
		rows[0]["words"] = phrase.duplicate()
		return true
	var row: Dictionary = _seeded(phrase.duplicate(), true)
	var place: int = 0
	while place < COUNT - 1 and not _beats(events, row, rows[place]):
		place += 1
	rows.insert(place, row)
	rows.resize(COUNT)
	return place == 0


static func pass_days(from: Gen3EventData, days: int) -> void: # `UpdateDewfordTrendPerDay`.
	var trends: Array = from.easy_chat.get("trends", [])
	if days == 0 or trends.is_empty():
		return
	for row: Dictionary in trends:
		_age(row, days * DAILY)
	_sort(from, trends)


static func _age(row: Dictionary, amount: int) -> void: # Down to nothing, up to its most, and down again.
	var now: int = int(row["now"])
	if not row["rising"]:
		if now >= amount & 0xFFFF:
			row["now"] = now - amount
			row["rising"] = now == amount
			return
		amount -= now
		now = 0
	var most: int = int(row["most"])
	now += amount
	row["rising"] = now != most
	if now & 0xFFFF > most:
		row["rising"] = now / most & 1 == 0
		now = now % most if row["rising"] else most - now % most
	row["now"] = now


func _seeded(phrase: Array, rising: bool) -> Dictionary: # `SeedTrendRng`.
	var most: int = events.random.next() % 98
	if most > 50:
		most = events.random.next() % 98
		if most > 80:
			most = events.random.next() % 98
	var now: int = events.random.next() % (most + 1) + 30
	return {"words": phrase, "now": now, "most": most + 30, "rising": rising, "rand": events.random.next()}


static func _sort(from: Gen3EventData, trends: Array) -> void:
	for at: int in trends.size():
		for other: int in range(at + 1, trends.size()):
			if _beats(from, trends[other], trends[at]):
				var row: Dictionary = trends[at]
				trends[at] = trends[other]
				trends[other] = row


static func _beats(from: Gen3EventData, one: Dictionary, other: Dictionary) -> bool: # `CompareTrends`.
	for name: String in ["now", "most"]:
		if int(one[name]) != int(other[name]):
			return int(one[name]) > int(other[name])
	return from.random.next() & 1 != 0
