class_name Gen4Performance
extends RefCounted

## How a Pokémon does in HeartGold's and SoulSilver's Pokéathlon on a given day (`CalcBoxmonPokeathlonStars`).

enum Stat { POWER, STAMINA, SKILL, JUMP, SPEED }
enum Than { SAME, ABOVE, BELOW } ## `STARS_*`: today's stars against the usual ones.
const ARCHIVE: StringName = &"performance"
const BASES: Array[int] = [0, 3, 4, 2, 1] ## By stat, its place in a member: a byte of usual stars, then, from [constant LEAST], the least and the most.
const LEAST: int = 9
const POINTS: Array[int] = [-120, -80, -40, -15, 14, 39, 79, 119] ## The most each number of stars gained takes, from four lost.
const MOST_LOST: int = 4


## A row for each [enum Stat]: `stars` and the `most` it can have, both counted from the first, and
## `than`. The [param day] is of the month; [param juice] is what an Apriblender drink gave each.
static func stars(data: GameData, mon: Dictionary, day: int, juice: Array = []) -> Array[Dictionary]:
	var files: Gen4Files = data.gen4_files()
	var row: PackedByteArray = member(files, int(mon["species"]), int(mon["form"]))
	var out: Array[Dictionary] = []
	for stat: int in Stat.size():
		var place: int = BASES[stat]
		if LEAST + place * 2 + 1 >= row.size():
			out.append({"stars": 0, "most": 0, "than": Than.SAME})
			continue
		var base: int = row[place]
		var points: int = today(files, mon, stat, day) + (int(juice[stat]) if stat < juice.size() else 0)
		var now: int = clampi(base + gained(points), row[LEAST + place * 2], maxi(row[LEAST + place * 2 + 1], row[LEAST + place * 2]))
		out.append({"stars": now, "most": row[LEAST + place * 2 + 1], "than": Than.SAME if now == base else Than.BELOW if now < base else Than.ABOVE})
	return out


static func member(files: Gen4Files, species: int, form: int) -> PackedByteArray:
	var members: PackedByteArray = files.member(&"table/performance_members")
	return files.member(ARCHIVE, (members.decode_u16(species * 2) if species * 2 + 1 < members.size() else 0) + form)


static func today(files: Gen4Files, mon: Dictionary, stat: int, day: int) -> int: ## The nature's points, and from -9 to 9 by the day and a digit of the personality.
	var natures: PackedByteArray = files.member(&"table/performance_natures")
	var at: int = Gen4Mon.nature(mon) * Stat.size() + stat
	var digit: int = int(mon["personality"]) / int(pow(10, stat)) % 10
	var luck: int = (digit + (day + 7 - stat) * (day + stat + 3)) % 10
	return (natures.decode_s8(at) if at < natures.size() else 0) + 2 * luck - 9


static func gained(points: int) -> int: ## `PokeathlonStatScoreToStars`
	for index: int in POINTS.size():
		if points <= POINTS[index]:
			return index - MOST_LOST
	return POINTS.size() - MOST_LOST
