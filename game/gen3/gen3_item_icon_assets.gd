class_name Gen3ItemIconAssets
extends RefCounted # Provider `item_icons`: `icon_%d` and `palette_%d` by item number, for the games whose menus show items. Ruby and Sapphire have none.

const TABLE: Dictionary = {}
const ICONS: Array[Array] = [[0, 0], [0, 0], [0x3D4304, 376], [0x3D4140, 376], [0x614410, 378]] # `gItemIconTable` or `sItemIconTable` in [Gen3Assets]' game order, and its entries; the last is the "return" arrow.
const CELLS: int = 3


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	for index: int in int(ICONS[game][1]):
		for part: int in 2:
			var run: PackedByteArray = Gen3Assets.pointed(rom, ICONS[game][0], index * 2 + part, Gen3Assets.LZ)
			if run.is_empty():
				return "item icon %d leaves the dump." % index
			put.call("%s_%d" % [["icon", "palette"][part], index], run, 0)
	return ""


static func icon(data: GameData, item: int) -> Image: # 24x24, or null in a game without them. An unknown item shows the question mark of item 0.
	var assets: Gen3Assets = data.gen3_assets(&"item_icons")
	if assets == null or not assets.has("icon_0"):
		return null
	var index: int = item if assets.has("icon_%d" % item) else 0
	return Gen3Canvas.tiles(assets.bytes("icon_%d" % index), Gen3Canvas.colors(assets.bytes("palette_%d" % index)), CELLS)
