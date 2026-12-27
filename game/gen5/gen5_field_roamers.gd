class_name Gen5FieldRoamers
extends RefCounted
## The Pokémon that wander over the region (`save_data_encounter.c`): a story or a script wakes each of them once, by its number.

enum Mood { ASLEEP, AWAKE, GONE }

var memory: Dictionary ## A number to its [enum Mood], and what else is kept of it.


func _init(field: Gen5Field) -> void:
	memory = field.memory.get_or_add("roamers", {})


func mood(which: int) -> Mood:
	return int((memory.get(str(which), {}) as Dictionary).get("mood", Mood.ASLEEP)) as Mood


func wake(which: int) -> void:
	if mood(which) == Mood.ASLEEP:
		memory[str(which)] = {"mood": Mood.AWAKE}
