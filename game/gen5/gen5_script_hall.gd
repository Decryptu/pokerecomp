class_name Gen5ScriptHall
extends Gen5ScriptCommands
## What the commands of Unova's battle facilities share: picking the Pokémon that enter, the words of an opponent above
## their head, and a battle that nothing but its facility remembers.

var picked: Array = [] ## Places in the party or the Battle Box, in the order of the fight.


func pick(rules: int, from_box: bool, more_rules: Dictionary = {}) -> bool: ## Asks who enters: [member picked] stays empty when they gave up.
	picked = []
	field.ask({"kind": "screen", "screen": "party", "mode": "enter", "rules": rules, "box": from_box}.merged(more_rules), func(answer: Variant) -> void:
		picked = answer if answer is Array else [])
	return hold(func() -> bool: return not field.asking)


func team(from_box: bool) -> Array: ## The Pokémon [method pick] chose.
	var all: Array = state.extra.get("battle_box", []) if from_box else state.party
	return picked.map(func(at: Variant) -> Dictionary: return all[int(at)])


func says(text: String, actor: int, place: Gen5ScriptTalk.Place) -> bool:
	return (host.helper(Gen5ScriptTalk) as Gen5ScriptTalk).say(&"balloon", text, {"actor": actor, "place": place, "frame": Gen5ScriptTalk.Frame.NORMAL})


func fight(setup: Dictionary) -> bool:
	return (host.helper(Gen5ScriptTrainers) as Gen5ScriptTrainers).fight(field.battles.fight.bind(setup))
