class_name Gen4SramGifts
extends RefCounted
## `MysteryGift`, as [Gen4Gifts] keeps it. Its own checksum follows, but for Diamond and Pearl.

const AT: Dictionary[StringName, int] = {&"diamond": 0xA6D0, &"platinum": 0xB4C0, &"heartgold": 0x9D3C}


static func run(block: Gen4SramBlock, data: GameData, family: StringName, extra: Dictionary) -> String:
	var at: int = AT[family]
	var size: int = Gen4Gifts.SIZES[family]
	if not block.writing:
		var kept: PackedByteArray = block.bytes.slice(at, at + size)
		if kept.count(0) < size:
			extra[Gen4Gifts.KEY] = Marshalls.raw_to_base64(kept)
			if Gen4Gifts.new(data, extra).had(Gen4Gifts.UNLOCKED):
				extra["mystery_gift"] = true
		return ""
	if not extra.has(Gen4Gifts.KEY) and not extra.has("mystery_gift"):
		return ""
	var gifts := Gen4Gifts.new(data, extra)
	if extra.get("mystery_gift", false):
		gifts.bytes[Gen4Gifts.UNLOCKED / 8] |= 1 << Gen4Gifts.UNLOCKED % 8
	for index: int in size:
		block.bytes[at + index] = gifts.bytes[index]
	if family != &"diamond":
		block.put(at + size, 2, Gen4SramImage.crc(gifts.bytes, size))
	return ""
