class_name Gen5ItemScripts
extends RefCounted
## What lies about in Unova: the script of an item ball or of a hidden item sets two variables, to the item and to how many.

const BALLS: int = 7000
const ENDS: int = 1000 ## How many numbers each kind has.
const ITEM_AT: int = 6 ## Bytes from the start of its script.
const COUNT_AT: int = 12


static func is_ball(script: int) -> bool:
	return script >= BALLS and script < BALLS + ENDS


static func is_hidden(script: int) -> bool:
	return script >= Gen5Events.HIDDEN_SCRIPTS and script < Gen5Events.HIDDEN_SCRIPTS + ENDS


static func place(files: Gen4Files, script: int) -> Vector2i: ## The `scr_seq` member and where in it the item is, -1 for none.
	var found: PackedInt32Array = Gen5Script.located(files, script, {})
	var starts: PackedInt32Array = NdsScript.entries(files.member(&"scr_seq", found[0]))
	return Vector2i(found[0], starts[found[2]] + ITEM_AT) if found[2] < starts.size() else Vector2i(found[0], -1)


static func held(files: Gen4Files, script: int, sites: Gen4WorldCatalog = null) -> Vector2i: ## The item and how many, as [param sites] has them.
	var at: Vector2i = place(files, script)
	var bytes: PackedByteArray = files.member(&"scr_seq", at.x)
	if sites != null:
		bytes = sites.patched(at.x, bytes)
	return Vector2i(bytes.decode_u16(at.y), bytes.decode_u16(at.y + COUNT_AT - ITEM_AT)) if at.y >= 0 and at.y + COUNT_AT <= bytes.size() else Vector2i.ZERO


static func flag(family: StringName, script: int) -> int: ## On once a hidden item has been found.
	return Gen5Events.HIDDEN_FLAGS[family] + script - Gen5Events.HIDDEN_SCRIPTS
