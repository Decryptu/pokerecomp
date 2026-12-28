class_name Gen5Rating
extends RefCounted
## What the professor and the assistants say about a Pokédex: up to how many Pokémon which line, and its jingle.

enum Whole { NATIONAL = 1, SEEN, CAUGHT }

const FIRST_JINGLE: int = 1311 ## `SEQ_ME_HYOUKA1`
const LAST_JINGLE: int = 1316
const REGIONAL_JINGLES: Array[int] = [39, 99, 159, 229, 296]
const NATIONAL_JINGLES: Array[int] = [159, 349, 449, 549, 635]
const NO_LINE: int = 5
const LINES: Dictionary = { ## The first line, how far each goes, and the line for all of them.
	Gen5Layout.FIRST: {
		Whole.SEEN: [4, [14, 24, 39, 59, 89, 114, 134, 144, 149], 13],
		Whole.CAUGHT: [21, [29, 49, 69, 89, 104, 119, 134, 144, 149], 30],
		Whole.NATIONAL: [34, [39, 79, 119, 159, 199, 249, 299, 349, 399, 449, 499, 549, 599, 614, 629, 633], 50],
	},
	Gen5Layout.SECOND: {
		Whole.SEEN: [4, [14, 29, 44, 64, 84, 104, 134, 164, 194, 224, 244, 264, 284, 296], 18],
		Whole.CAUGHT: [19, [14, 29, 44, 64, 84, 104, 134, 164, 194, 224, 244, 264, 284, 296], 33],
		Whole.NATIONAL: [44, [49, 104, 164, 229, 289, 344, 394, 444, 494, 529, 559, 579, 599, 614, 629, 635], 60],
	},
}
const REGIONAL_RARITIES: Array[int] = [647, 648, 649, 494] ## Nobody has to find these.
const NATIONAL_RARITIES: Array[int] = [151, 251, 385, 386, 489, 490, 491, 492, 493, 647, 648, 649, 494]


static func of(id: StringName, dex: Gen5Dex, which: Whole) -> Array: ## The line, the number and the jingle.
	if not (LINES[Gen5Layout.FIRST] as Dictionary).has(which):
		return [NO_LINE, 0, FIRST_JINGLE]
	var number: int = found(dex, which, true)
	var lines: Array = LINES[Gen5Layout.family(id)][which]
	if complete(dex, which):
		return [lines[2], number, LAST_JINGLE]
	var steps: Array = lines[1]
	return [int(lines[0]) + mini(steps.bsearch(number), steps.size() - 1), number,
			FIRST_JINGLE + (NATIONAL_JINGLES if which == Whole.NATIONAL else REGIONAL_JINGLES).bsearch(found(dex, which, false))]


static func found(dex: Gen5Dex, which: Whole, all: bool) -> int:
	var numbers: Array = range(1, Gen5Dex.LAST + 1) if which == Whole.NATIONAL else dex.regional()
	var missing: Array = [] if all else NATIONAL_RARITIES if which == Whole.NATIONAL else REGIONAL_RARITIES
	return numbers.filter(func(number: int) -> bool: return number not in missing and dex.has(number, which != Whole.SEEN)).size()


static func complete(dex: Gen5Dex, which: Whole) -> bool: ## Nobody has to find what mods add.
	var numbers: Array = range(1, Gen5Dex.LAST + 1) if which == Whole.NATIONAL else dex.regional()
	var rarities: Array[int] = NATIONAL_RARITIES if which == Whole.NATIONAL else REGIONAL_RARITIES
	return numbers.all(func(number: int) -> bool: return number in rarities or dex.has(number, which != Whole.SEEN))
