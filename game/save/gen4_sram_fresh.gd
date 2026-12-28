class_name Gen4SramFresh
extends RefCounted
## What a game begun here has not touched yet, once it goes over the save of another: as the cartridge's own new game
## has it, which is an empty block but for the few values below, and not as the player before left it. What came by wireless stays.

const TRAINER_ID_AT: int = 0x14
const NOT_ZERO: Dictionary = {
	"tablet": "", "greetings": [1], "battle_greeting": "040000000105ffff", "completed": [], "trainer_case": {"polish": [140, 140, 140, 140, 140, 140, 140, 140]},
	"field": {"places": {"blackout": 1}, "honey": {"last": -1}}, "dex": {"letters": []}, "mystery_gift": false, "records": {}, "accessories": {}, "backdrops": {},
	"favorite": {"species": 0, "form": 0, "egg": false}, "geonet": {"country": 0, "region": 0, "abroad": false, "seen": []},
	"gear": {"app": 3, "dial": [128, 128], "numbers": [0], "kenji_days": 7, "recent": [[], [], []]},
}
const LISTS: Array[String] = ["records", "accessories", "backdrops", "poffins", "pokeathlon"] ## Where zeroes do not say that there is nothing.


static func fill(row: Dictionary, image: NdsSramImage, data: GameData) -> void:
	var family: StringName = Gen4Layout.family(data.id)
	if image.blocks[Gen4SramImage.Block.NORMAL].decode_u32(int(Gen4SramWorld.ENTRIES[family]["player"]) + TRAINER_ID_AT) == int(row["trainer_id"]):
		return
	var begun := Gen4State.new(data.id)
	begun.extra = NOT_ZERO.duplicate(true)
	begun.extra["mailbox"] = range(Gen4Mail.SLOTS).map(func(_slot: int) -> String: return "")
	begun.extra[Gen4TowerSayings.KEY] = Gen4TowerSayings.kept(begun).hex_encode()
	Gen4Storage.new(data, begun)
	Gen4RecordGroups.new(begun)
	Gen4PoketchRecord.of(begun)
	var blank := Gen4SramImage.new(image.raw, family)
	for block: PackedByteArray in blank.blocks:
		block.fill(0)
	var empty: Dictionary = {"game": String(data.id)}
	Gen4SramAdapter.new().move(empty, blank, data, false)
	for list: String in LISTS:
		empty["extra"].erase(list)
	_complete(begun.extra, empty["extra"])
	_complete(row["extra"], begun.extra)


static func _complete(kept: Dictionary, wanted: Dictionary) -> void:
	for key: Variant in wanted:
		if not kept.has(key):
			kept[key] = wanted[key]
		elif kept[key] is Dictionary and wanted[key] is Dictionary:
			_complete(kept[key], wanted[key])
