class_name Gen4Passwords
extends RefCounted
## The four words of the easy chat system that somebody in a Pokémon Center knows what to do with
## (`wallpaper_passwords.c`): four bytes as steps through a list of words, mixed with the player's ID.

const WRONG: int = -1
const SPUN: int = 5
const DIAMOND_SPUN: int = -7
const MARK: int = 6
const PAPERS: int = 8
const DIAMOND_GROUPS: Array[Gen4Words.Group] = [ ## Whose words are Diamond's and Pearl's list; Platinum brought a file of its own.
	Gen4Words.Group.STATUS, Gen4Words.Group.TRAINER, Gen4Words.Group.PEOPLE, Gen4Words.Group.LIFESTYLE, Gen4Words.Group.FEELINGS,
]


static func gift(data: GameData, trainer_id: int, words: Array[int]) -> int: ## A wallpaper from 0, or from 8 on one of HeartGold's Eggs.
	if Gen4Layout.family(data.id) != &"diamond":
		var steps: Array[int] = _steps(data.gen4_files().member(&"pms_aikotoba", 0).to_int32_array(), words, SPUN, 1)
		if steps.is_empty() or steps[1] << 8 | steps[2] != trainer_id & 0xFFFF or steps[0] >> 4 != MARK or steps[3] != (steps[0] + steps[1]) * steps[2] & 0xFF:
			return WRONG
		return steps[0] & 0xF
	var list := PackedInt32Array()
	for group: Gen4Words.Group in DIAMOND_GROUPS:
		list.append_array(Gen4Words.of_group(data, group))
	var tries: Array = [[]]
	for word: int in words: ## Any of the words written alike will do.
		var longer: Array = []
		for begun: Array in tries:
			for same: int in Gen4Words.alike(data, word):
				longer.append(begun + [same])
		tries = longer
	for chosen: Array in tries:
		var steps: Array[int] = _steps(list, chosen, DIAMOND_SPUN, -1)
		if not steps.is_empty() and steps[0] < PAPERS and steps[1] << 8 | steps[2] == trainer_id & 0xFFFF:
			return steps[0]
	return WRONG


static func _steps(list: PackedInt32Array, words: Array, spun: int, way: int) -> Array[int]: ## None if a word is not listed, or too far from the one before.
	var steps: Array[int] = []
	var before: int = 0
	for word: int in words:
		var place: int = list.find(word)
		var step: int = posmod(place - before, list.size())
		if place < 0 or step > 0xFF:
			return []
		steps.append(step)
		before = place
	steps = _spun(steps, spun)
	var last: int = steps.pop_back()
	steps = _spun(steps.map(func(value: int) -> int: return value ^ (last >> 4 | last & 0xF0)), (last & 0xF) * way)
	return [steps[0], steps[1] ^ steps[0], steps[2] ^ steps[0], last]


static func _spun(values: Array, times: int) -> Array[int]: ## Turned right as one number, or left if [param times] is below nought.
	var size: int = values.size() * 8
	times = posmod(times, size)
	var number: int = values.reduce(func(sum: int, value: int) -> int: return sum << 8 | value, 0)
	number = (number >> times | number << size - times) & (1 << size) - 1
	var out: Array[int] = []
	out.assign(range(values.size()).map(func(index: int) -> int: return number >> (values.size() - 1 - index) * 8 & 0xFF))
	return out
