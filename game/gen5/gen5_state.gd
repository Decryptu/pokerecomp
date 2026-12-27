class_name Gen5State
extends Gen4State

## Everything a Generation 5 slot keeps: Generation 4's object with this generation's sizes, so the
## pages and the store that know one know both.

const BAG_POCKETS: int = 5 ## Items, Medicine, TMs and HMs, Berries, Key Items; the free space is only a way to see them.
const PC_BOXES: int = 24


func _init(id: StringName = &"") -> void:
	super(id)
	random = Gen5Random.new()


func pocket_total() -> int:
	return BAG_POCKETS


func box_total() -> int:
	return PC_BOXES


static func from_dict(saved: Dictionary) -> Gen5State:
	return Gen5State.new(StringName(saved.get("game", ""))).filled(saved) as Gen5State


func to_dict() -> Dictionary:
	return super().merged({"seed": str(random.value)}, true) # JSON keeps no whole 64-bit number.
