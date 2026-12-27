class_name Gen5State
extends Gen4State

## Everything a Generation 5 slot keeps: Generation 4's object with this generation's sizes, so the
## pages and the store that know one know both.

const BAG_POCKETS: int = 5 ## Items, Medicine, TMs and HMs, Berries, Key Items; the free space is only a way to see them.
const PC_BOXES: int = 24
const MOST_MONEY: int = 9999999
const TRAINER_FLAGS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 1420, Gen5Layout.SECOND: 1520} ## The first trainer's.


func _init(id: StringName = &"") -> void:
	super(id)
	random = Gen5Random.new()


func pocket_total() -> int:
	return BAG_POCKETS


func box_total() -> int:
	return PC_BOXES


func trainer_beaten(trainer: int) -> bool:
	return flag(TRAINER_FLAGS[Gen5Layout.family(game)] + trainer)


func set_trainer_beaten(trainer: int, on: bool) -> void:
	set_flag(TRAINER_FLAGS[Gen5Layout.family(game)] + trainer, on)


func owner() -> Dictionary: ## The trainer as their Pokémon remember them.
	return {"ot_name": player_name, "ot_id": trainer_id, "ot_gender": gender}


static func from_dict(saved: Dictionary) -> Gen5State:
	return Gen5State.new(StringName(saved.get("game", ""))).filled(saved) as Gen5State


func to_dict() -> Dictionary:
	return super().merged({"seed": str(random.value)}, true) # JSON keeps no whole 64-bit number.
