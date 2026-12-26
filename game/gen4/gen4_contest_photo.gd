class_name Gen4ContestPhoto
extends RefCounted
## A Pokemon as it stood dressed up for the judges (`ContestPhoto`, `src/image_clips.c`): where it stands, the
## accessories around it, each with its depth, and what is behind them.

const ACCESSORIES: int = 20
const MIDDLE := Vector2i(128, 141) ## `Pokemon_GetDefaultPhotoPosition`, to which the height of the picture is added.
const BEHIND: int = -1
const OUTFIT_ROW: int = 4 ## In an opponent's outfit: accessory, x, y and depth.
const OUTFIT_COUNT: int = 80
const OUTFIT_DEPTH: int = 81
const OUTFIT_BACKDROP: int = 82

var rank: int = 0
var mon: Dictionary = {}
var at := MIDDLE
var depth: int = BEHIND
var worn: Array[Dictionary] = [] ## `{id, x, y, depth}`, in the order of their places.
var backdrop: int = 0
var trainer: String = ""
var gender: int = 0


func stand(data: GameData, of_mon: Dictionary, of_rank: int) -> void: ## `Contest_InitPhotosWithoutAccessories`
	mon = {}
	for value: String in ["species", "form", "personality", "ot_id", "nickname"]:
		mon[value] = of_mon.get(value, 0)
	rank = of_rank
	at = MIDDLE + Vector2i(0, Gen4Pics.height(data, of_mon, Gen4Pics.Face.FRONT, true))
	depth = BEHIND
	worn.clear()
	backdrop = 0


func wear(outfit: PackedByteArray) -> void: ## `Contest_InitOpponentPhotos`
	depth = outfit.decode_s8(OUTFIT_DEPTH)
	backdrop = outfit[OUTFIT_BACKDROP]
	for slot: int in outfit[OUTFIT_COUNT]:
		var row: int = slot * OUTFIT_ROW
		add(outfit[row], Vector2i(outfit[row + 1], outfit[row + 2]), outfit.decode_s8(row + 3))


func add(accessory: int, place: Vector2i, how_deep: int) -> void: ## `ContestPhoto_SetAccessory`: nothing is worn at the Pokemon's own depth or behind it.
	worn.append({"id": accessory, "x": place.x, "y": place.y, "depth": maxi(how_deep, depth + 1)})


func to_dict() -> Dictionary:
	return {
		"rank": rank, "mon": mon.duplicate(), "x": at.x, "y": at.y, "depth": depth, "worn": worn.duplicate(true), "backdrop": backdrop, "trainer": trainer,
		"gender": gender,
	}


static func from_dict(kept: Dictionary) -> Gen4ContestPhoto:
	var out := Gen4ContestPhoto.new()
	out.rank = int(kept["rank"])
	out.mon = kept["mon"]
	out.at = Vector2i(int(kept["x"]), int(kept["y"]))
	out.depth = int(kept["depth"])
	out.worn.assign(kept["worn"])
	out.backdrop = int(kept["backdrop"])
	out.trainer = str(kept["trainer"])
	out.gender = int(kept["gender"])
	return out
