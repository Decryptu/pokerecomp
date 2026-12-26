class_name Gen4HeartGoldAprijuice
extends RefCounted

## The Apricorn Box and its blender (`unk_02031B0C.s`): how walking makes a juice of what is put in, what a
## juice tastes of and what it does for the Pokéathlon. `state.extra.apricorns` counts by colour, and
## `state.extra.juice` is `{servings, blend, start, last, since, told, value, mild, flavours, received}`.

enum Colour { RED, YELLOW, BLUE, GREEN, PINK, WHITE, BLACK }
enum Told { NOT_YET, YES, READY, CHANGED } ## What the box has to say when it is opened (`sub_02031C00`).
const COLOURS: int = 7
const MOST: int = 99
const IN_BLENDER: int = 5
const SERVINGS: int = 3
const FLAVOURS: int = 5 ## Spicy, sour, dry, bitter, sweet: those of power, stamina, skill, jump and speed.
const FLAVOUR_MOST: int = 63
const SUM_MOST: int = 100
const MILD_MOST: int = 255
const CLASH: int = 10 ## The mildness an apricorn costs that raises neither of the two strongest flavours.
const BLENDED_AFTER: int = 100
const PHASES: Array[int] = [0, 50, 80] ## The steps from which the blender is said to be at 1, 2 and 3.
const MILDER_EVERY: int = 100
const MILDER_A_DAY: int = 10
const EFFECTS: Array[Array] = [ ## `_020F68DE`: by [enum Colour], what it does to each flavour.
	[4, -2, 0, 0, 0], [0, 4, -2, 0, 0], [0, 0, 4, -2, 0], [0, 0, 0, 4, -2], [-2, 0, 0, 0, 4], [-2, -2, -2, -2, -2], [2, 2, 2, 2, 2],
]
const LEVELS: Array[Array] = [[1, 21, 31, 41, 51, 63], [1, 21, 31, 41], [1, 11, 21]] ## `sub_02032588`: how much of the first, second and third taste is said to be more.
const EVEN: int = 5 ## A taste of everything.
const NOTHING: int = 6
const EVEN_WITHIN: int = 12
const EVEN_LEVELS: Array[int] = [0, 8, 21]
const STANDS: Array[Array] = [ ## `_020F6902`: what five trainers have at the stands, their value, mildness and flavours.
	[0, 116, [22, 10, 0, 0, 0]], [150, 120, [0, 20, 14, 0, 0]], [540, 125, [0, 0, 28, 20, 0]], [200, 136, [0, 0, 0, 24, 14]], [150, 104, [12, 0, 0, 0, 20]],
]
const OWN: int = 8 ## The number of the player's juice, after the stands' and the three received.
const PRICES := Vector2i(100, 5000)
const PLEASED: int = 30 ## `ApplyMonMoodModifier`'s seventh.
const MODIFIER_MOST: int = 127


static func count(state: Gen4State, colour: int) -> int:
	return int(state.extra.get("apricorns", {}).get(colour, 0))


static func take(state: Gen4State, colour: int, number: int) -> void:
	state.extra.get_or_add("apricorns", {})[colour] = maxi(count(state, colour) - number, 0)


static func blender(state: Gen4State) -> Dictionary:
	return state.extra.get_or_add("juice", {"servings": 0, "blend": [], "start": 0, "last": 0, "since": 0, "told": Told.NOT_YET,
			"value": 0, "mild": 0, "flavours": [0, 0, 0, 0, 0], "received": []})


# --- Blending --------------------------------------------------------------------------------------------------

static func put(state: Gen4State, colour: int) -> bool: ## `sub_02031C30`; the steps start again with every apricorn.
	var juice: Dictionary = blender(state)
	if juice["blend"].size() >= IN_BLENDER:
		return false
	juice["blend"].append(colour)
	juice["start"] = Gen4FieldRecords.value(state, Gen4HeartGoldPhoneRings.STEPS_WALKED)
	if int(juice["servings"]) == 0:
		juice["last"] = juice["start"]
	juice["since"] = 0
	take(state, colour, 1)
	return true


static func phase(juice: Dictionary) -> int: ## `sub_02031CA0`: 0 with nothing in it.
	return 0 if juice["blend"].is_empty() else _level(PHASES, int(juice["since"]))


static func on_step(state: Gen4State) -> void: ## `sub_02032058`
	if not state.extra.has("juice"):
		return
	var juice: Dictionary = state.extra["juice"]
	if juice["blend"].is_empty() and int(juice["servings"]) == 0:
		return
	var steps: int = Gen4FieldRecords.value(state, Gen4HeartGoldPhoneRings.STEPS_WALKED)
	var walked: int = steps - int(juice["last"])
	if walked >= MILDER_EVERY:
		juice["mild"] = mini(int(juice["mild"]) + (walked / MILDER_EVERY & 0xFF), MILD_MOST)
		juice["last"] = steps - walked % MILDER_EVERY
	if juice["blend"].is_empty():
		return
	juice["since"] = steps - int(juice["start"])
	if int(juice["since"]) >= BLENDED_AFTER:
		juice["told"] = Told.CHANGED if int(juice["servings"]) > 0 else Told.READY
		mix(juice)


static func pass_days(state: Gen4State, days: int) -> void: ## `sub_02031CCC`
	var juice: Dictionary = state.extra.get("juice", {})
	if int(juice.get("servings", 0)) > 0:
		juice["mild"] = mini(int(juice["mild"]) + MILDER_A_DAY * days, MILD_MOST)


static func mix(juice: Dictionary) -> void: ## `sub_02032354`: one apricorn after the other.
	var flavours: Array = juice["flavours"]
	for colour: int in juice["blend"]:
		if _add(flavours, colour):
			juice["mild"] = maxi(int(juice["mild"]) - CLASH, 0)
	juice["servings"] = SERVINGS
	juice["blend"] = []


static func _add(flavours: Array, colour: int) -> bool: ## Whether it clashes with what is there.
	var strongest: Array[int] = order(flavours)
	var clashes: bool = false
	var cut: int = 0 ## The flavour that pays for a juice that would be too strong.
	var most: int = 0
	var sum: int = 0
	for flavour: int in FLAVOURS:
		var before: int = int(flavours[flavour])
		var gain: int = EFFECTS[colour][flavour]
		if gain > 0 and flavour != strongest[0] and flavour != strongest[1] and int(flavours[strongest[0]]) != 0 and int(flavours[strongest[1]]) != 0:
			clashes = true
		var now: int = clampi(before + gain, 0, FLAVOUR_MOST)
		if (colour == Colour.BLACK or now <= before) and now > most:
			most = now
			cut = flavour
		flavours[flavour] = now
		sum += now
	if colour != Colour.WHITE and sum > SUM_MOST:
		flavours[cut] = int(flavours[cut]) - (sum - SUM_MOST)
	return clashes


# --- Tasting ---------------------------------------------------------------------------------------------------

static func order(flavours: Array) -> Array[int]: ## The strongest first, the lower number before its equals.
	var out: Array[int] = [0, 1, 2, 3, 4]
	out.sort_custom(func(a: int, b: int) -> bool: return a < b if int(flavours[a]) == int(flavours[b]) else int(flavours[a]) > int(flavours[b]))
	return out


static func strength(flavours: Array) -> int:
	return mini(flavours.reduce(func(sum: int, more: Variant) -> int: return sum + int(more), 0), SUM_MOST)


static func tastes(flavours: Array) -> Array[Vector3i]: ## `sub_02031DA0`: three of a flavour, [constant EVEN] or [constant NOTHING], how much of it is said, and its strength.
	var strongest: Array[int] = order(flavours)
	var number: int = flavours.reduce(func(sum: int, more: Variant) -> int: return sum + int(int(more) != 0), 0)
	var out: Array[Vector3i] = []
	for place: int in LEVELS.size():
		var value: int = int(flavours[strongest[place]])
		out.append(Vector3i(strongest[place], _level(LEVELS[place], value), value) if place < number else Vector3i(NOTHING, 0, 0))
	if number < FLAVOURS - 1:
		return out
	if out[0].z - int(flavours[strongest[3]]) <= EVEN_WITHIN:
		return [Vector3i(EVEN, _level(EVEN_LEVELS, out[0].z), out[0].z), Vector3i(NOTHING, 0, out[1].z), Vector3i(NOTHING, 0, out[2].z)]
	if number == FLAVOURS:
		out[2] = Vector3i(EVEN, 1, out[2].z)
	else:
		out[2] = Vector3i(strongest[4], _level(LEVELS[2], int(flavours[strongest[4]])), int(flavours[strongest[4]]))
	return out


static func _level(least: Array, value: int) -> int:
	return least.reduce(func(sum: int, more: int) -> int: return sum + int(value >= more), 0)


static func named(flavours: Array) -> int: ## `sub_02032004`: a name for each strongest flavour, from the one of no flavour on.
	return order(flavours)[0] + 1 if strength(flavours) > 0 else 0


static func served(state: Gen4State, number: int) -> Dictionary: ## `sub_02031CEC`: `{value, mild, flavours}` of a stand's juice, a received one or [constant OWN]; empty without it.
	if number < STANDS.size() or number > OWN:
		var row: Array = STANDS[number if number < STANDS.size() else 0]
		return {"value": row[0], "mild": row[1], "flavours": row[2]}
	var juice: Dictionary = blender(state)
	if number == OWN:
		return juice if int(juice["servings"]) > 0 else {}
	var received: Array = juice["received"]
	var at: int = number - STANDS.size()
	return received[at] if at < received.size() and strength(received[at]["flavours"]) > 0 else {}


static func price(juice: Dictionary) -> int:
	return clampi(int(juice["value"]) / 10 + 2 * strength(juice["flavours"]), PRICES.x, PRICES.y)


# --- Drinking --------------------------------------------------------------------------------------------------

static func drink(state: Gen4State, mon: Dictionary, number: int) -> void: ## `ov58_022379C0`: what it changes stays with the Pokémon while it is in the party.
	var juice: Dictionary = served(state, number)
	mon["aprijuice"] = modifiers(juice["flavours"], int(juice["mild"]))
	mon["mood"] = clampi(int(mon.get("mood", 0)) + PLEASED, -Gen4Mon.MAX_MOOD, Gen4Mon.MAX_MOOD)
	if number != OWN:
		return
	juice["servings"] = int(juice["servings"]) - 1
	if int(juice["servings"]) == 0:
		juice.merge({"value": 0, "mild": 0, "flavours": [0, 0, 0, 0, 0], "start": 0, "last": 0, "since": 0}, true)


static func modifiers(flavours: Array, mild: int) -> Array[int]:
	var strongest: Array[int] = order(flavours)
	var tasted: Array[Vector3i] = tastes(flavours)
	var out: Array[int] = [0, 0, 0, 0, 0]
	out[strongest[0]] = tasted[0].z * 3 / 2 + (10 if tasted[0].z > 0 else 0)
	out[strongest[1]] = tasted[1].z * 3 / 2
	var share: float = 0.1 if mild == MILD_MOST else 0.2 if mild >= 200 else 1.0 - 0.1 * (mild / 25)
	out[strongest[4]] -= int(float(tasted[0].z + tasted[1].z) * share)
	for flavour: int in FLAVOURS:
		out[flavour] = clampi(out[flavour], -MODIFIER_MOST, MODIFIER_MOST)
	return out
