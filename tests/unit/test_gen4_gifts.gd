extends Gen4FieldTest

const FITS: int = 0x4001
const LINE: int = 0x4002
const BANK: int = 0x4003
const POTION: int = 17


func _gift(kind: Gen4Gifts.Kind, first: int = 0, second: int = 0) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(Gen4Gifts.GIFT)
	out.encode_u16(0, kind)
	out.encode_u32(4, first)
	out.encode_u32(8, second)
	return out


func _card(gift: PackedByteArray, number: int, games: int, ways: int) -> PackedByteArray:
	var out: PackedByteArray = gift.duplicate()
	out.resize(Gen4Gifts.CARD)
	out.encode_u32(0x14C, games)
	out.encode_u16(0x150, number)
	out[0x152] = ways
	return out


func test_a_card_is_taken_once_and_by_the_games_it_names() -> void:
	const PLATINUM: int = 1 << 12
	var gifts := Gen4Gifts.new(cartridge(RomRegistry.PLATINUM, [[["end"]]]), {})
	var item: PackedByteArray = _gift(Gen4Gifts.Kind.ITEM, POTION)
	var told := func(file: PackedByteArray) -> int: return gifts.receive(file, 9000)
	assert_eq(told.call(item.slice(1)), Gen4Gifts.Refusal.NOT_A_CARD)
	assert_eq(told.call(_gift(Gen4Gifts.Kind.POKEMON)), Gen4Gifts.Refusal.NOT_A_CARD, "Nobody is in it.")
	assert_eq(told.call(_card(item, 5, 1 << 10, 0)), Gen4Gifts.Refusal.OTHER_GAME)
	assert_eq(told.call(_card(item, 5, PLATINUM, Gen4Gifts.ONCE | Gen4Gifts.IS_KEPT | Gen4Gifts.IS_HANDED)), Gen4Gifts.Refusal.NONE)
	assert_eq(told.call(_card(item, 5, PLATINUM, Gen4Gifts.ONCE)), Gen4Gifts.Refusal.HAD_BEFORE)
	assert_eq([gifts.first(), gifts.kind(0), gifts.data(0).decode_u32(0), gifts.had(5), gifts.had(6)], [0, Gen4Gifts.Kind.ITEM, POTION, true, false])
	assert_eq([gifts.bytes.decode_u16(0x920), gifts.bytes.decode_s32(0x920 + 0x354)], [Gen4Gifts.Kind.ITEM, 9000])
	for index: int in Gen4Gifts.GIFTS - 1:
		assert_eq(told.call(item), Gen4Gifts.Refusal.NONE)
	assert_eq(told.call(item), Gen4Gifts.Refusal.NO_ROOM)


func test_the_delivery_man_hands_over_what_waits() -> void:
	var give := func(act: int, more: Array = []) -> Array: return ["mystery_gift_give", act] + more
	var on: Gen4Field = field(cartridge(RomRegistry.PLATINUM, [
		[give.call(0), give.call(3, [FITS]), give.call(5, [BANK, LINE]), give.call(4), give.call(8), ["end"]],
		[give.call(0), give.call(1, [FITS]), give.call(7), ["end"]],
	]))
	var gifts := Gen4Gifts.new(on.data, {})
	gifts.receive(_gift(Gen4Gifts.Kind.MEMBER_CARD), 0)
	gifts.receive(_gift(Gen4Gifts.Kind.COSMETIC, Gen4ScriptGifts.Look.ACCESSORY, 3), 0)
	gifts.receive(_gift(Gen4Gifts.Kind.OAKS_LETTER), 0)
	gifts.keep(on.state.extra)
	var lines: Array = []
	for index: int in 3:
		on.scripts.start(1)
		run(on)
		lines.append([on.state.variable(FITS), on.state.variable(LINE)])
	assert_eq(lines, [[1, 14], [1, 12], [1, 15]])
	assert_eq(on.state.variable(0x4043), 0x1209, "New Moon Island may be reached.")
	assert_eq(on.state.extra["accessories"], {3: 1})
	assert_eq([on.state.variable(0x4044), on.state.variable(0x4057)], [0x1112, 1], "And Flower Paradise.")
	on.scripts.start(2)
	run(on)
	assert_eq(on.state.variable(FITS), 0, "Nothing more.")
	on.close()


func test_a_cartridge_save_keeps_what_waits() -> void:
	for id: StringName in [RomRegistry.DIAMOND, RomRegistry.PLATINUM, RomRegistry.HEARTGOLD]:
		var data: GameData = cartridge(id, [[["end"]]])
		var family: StringName = Gen4Layout.family(id)
		var gifts := Gen4Gifts.new(data, {})
		gifts.receive(_gift(Gen4Gifts.Kind.ITEM, POTION), 0)
		var extra: Dictionary = {"mystery_gift": true}
		gifts.keep(extra)
		var bytes := PackedByteArray()
		bytes.resize(0xF628)
		var write := Gen4SramBlock.new(data, bytes, true)
		assert_eq(Gen4SramGifts.run(write, data, family, extra), "")
		var at: int = {&"diamond": 0xA6D0, &"platinum": 0xB4C0, &"heartgold": 0x9D3C}[family]
		var first: int = at + (0x12C if family == &"diamond" else 0x100)
		assert_eq([write.bytes[at + 0xFF], write.bytes.decode_u16(first), write.bytes.decode_u32(first + 4)], [0x80, 3, POTION])
		assert_eq(write.bytes.decode_u32(at + 0x100), 0xEDB88320 if family == &"diamond" else 0x30003)
		var back: Dictionary = {}
		Gen4SramGifts.run(Gen4SramBlock.new(data, write.bytes, false), data, family, back)
		assert_true(back["mystery_gift"])
		assert_eq(Gen4Gifts.new(data, back).data(0).decode_u32(0), POTION)
