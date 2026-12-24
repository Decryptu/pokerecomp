class_name Gen3NewGame
extends RefCounted # new_game.c: what a fresh save starts with, and the first map: the moving truck, or the player's room in Pallet Town.

const MONEY: int = 3000
const POTION: int = 13
const TRUCK := Vector2i(25, 40)
const PALLET_ROOM: Array[int] = [4, 1, 6, 6] # Map, then the cell.
const RECORDS: Dictionary = { # The size records' vars and `DEFAULT_MAX_SIZE`.
	&"ruby": {0x4047: 0x8100, 0x404F: 0x8100}, &"emerald": {0x4047: 0x8000, 0x404F: 0x8000}, &"firered": {0x403D: 0, 0x4040: 0},
}


static func events(data: GameData, names: Dictionary, options: Dictionary = {}) -> Gen3EventData: # `NewGameInitData`; [param names] is [Gen3NewGameScreen]'s answer.
	var out := Gen3EventData.new(data.id)
	out.random.value = randi()
	out.player_name = String(names.get("player_name", ""))
	out.gender = int(names.get("gender", 0))
	out.rival_name = String(names.get("rival_name", ""))
	out.options.merge(options, true)
	out.trainer_id = Gen3Mon.random_long(out.random)
	out.bag = Gen3Bag.new(data, out)
	out.bag.money = MONEY
	out.bag.pc_add(POTION, 1)
	var engine: StringName = Gen3FieldInput.ENGINES[data.id]
	for variable: int in RECORDS[engine]:
		out.var_set(variable, RECORDS[engine][variable])
	return out


static func first_map(data: GameData) -> Vector2i:
	return Vector2i(PALLET_ROOM[0], PALLET_ROOM[1]) if Gen3FieldInput.ENGINES[data.id] == &"firered" else TRUCK


static func open(data: GameData, saved: Gen3EventData) -> Gen3FieldScreen: # `CB2_NewGame`.
	var kanto: bool = Gen3FieldInput.ENGINES[data.id] == &"firered"
	var target: Dictionary = Gen3Warp.record(PALLET_ROOM[0], PALLET_ROOM[1], -1, PALLET_ROOM[2], PALLET_ROOM[3]) if kanto else Gen3Warp.record(TRUCK.x, TRUCK.y, -1)
	var field: Gen3FieldScreen = Gen3FieldScreen.open(data, target["group"], target["number"], Vector2i.ZERO, 1, saved.gender,
		Gen3PlayerAvatar.Flag.ON_FOOT, -1, saved)
	if field == null:
		return null
	Gen3RenewableItems.take_all(data, saved)
	field.host.run_native("new_game")
	field.enter(target)
	if kanto:
		field.warp.arrive()
	else:
		field.vram.palette.faded.fill(0)
		var ride := Gen3TruckRide.new(field)
		field.scene = func(requests: Array) -> bool: return ride.step(requests) # A bare method would not keep the ride alive.
	return field


static func enter(data: GameData, saved: Gen3EventData, target: Dictionary) -> Gen3FieldScreen: # `CB2_ContinueSavedGame` once `UseContinueGameWarp` answers.
	var field: Gen3FieldScreen = Gen3FieldScreen.open(data, int(target["group"]), int(target["number"]), Vector2i.ZERO, 1, saved.gender,
		Gen3PlayerAvatar.Flag.ON_FOOT, -1, saved)
	if field != null:
		field.enter(target)
		field.warp.arrive()
	return field
