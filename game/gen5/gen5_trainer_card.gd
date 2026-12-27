class_name Gen5TrainerCard
extends RefCounted
## What the trainer card counts.

const FULL_POWER: int = 30


static func stars(dex: Gen5Dex, state: Gen4State) -> int: ## The League, the Pokédex, then what each pair of games asks for.
	var feats: Dictionary = state.extra.get("feats", {})
	return int(state.flag(Gen5ScriptProgress.HALL_OF_FAME)) + int(Gen5Rating.complete(dex, Gen5Rating.Whole.NATIONAL)) \
			+ int(int(feats.get("white_power", 0)) >= FULL_POWER and int(feats.get("black_power", 0)) >= FULL_POWER) \
			+ int(feats.get("tournament", false)) + int(feats.get("films", false))
