class_name Gen4HeartGoldSavings
extends RefCounted

## What the player's mother puts by of every battle's prize, and what she buys with it (`mom_gift.c`).

const MOST: int = 999999
const PART: int = 4 ## She keeps one of so many.
const QUEUE: int = 5 ## Presents waiting to be fetched.
const BERRIES_EVERY: int = 3000
const BERRIES: int = 17 ## Rows of three bytes at the start of the table: which, how many and for how much.
const FIRST_BERRY: int = 149
const GOODS: int = 9 ## Rows of three halves after them: which, from what sum on, and for how much.
const GOODS_AT: int = 52


static func put_by(files: Gen4Files, state: Gen4State, gained: int, below: Callable) -> bool: ## After a battle: whether she has something to tell.
	if not state.flag(Gen4HeartGoldPhoneTalk.SAVES):
		return false
	var gear: Dictionary = Gen4HeartGoldPhoneBook.gear(state)
	var before: int = int(gear.get("savings", 0))
	var share: int = clampi(gained / PART, 0, MOST - before)
	state.money -= share
	gear["savings"] = before + share
	return buy(gear, files.member(&"table/mother_gifts"), before, below)


static func buy(gear: Dictionary, table: PackedByteArray, before: int, below: Callable) -> bool: ## `MomGift_TryEnqueueGiftOnBalanceChange`
	var presents: Array = gear.get_or_add("presents", [])
	var bought: Array = gear.get_or_add("bought", [])
	if presents.size() >= QUEUE:
		return false
	var sum: int = int(gear["savings"])
	var many: int = presents.size()
	for index: int in GOODS:
		var at: int = GOODS_AT + index * 6
		if bought.any(func(one: Variant) -> bool: return int(one) == index):
			continue
		if int(gear["savings"]) < table.decode_u16(at + 2) or presents.size() >= QUEUE:
			break
		bought.append(index)
		presents.append([table.decode_u16(at), 1])
		gear["savings"] = int(gear["savings"]) - table.decode_u16(at + 4)
	if presents.size() > many:
		return true
	if sum / BERRIES_EVERY <= before / BERRIES_EVERY:
		return false
	var berry: int = int(below.call(BERRIES)) * 3
	presents.append([FIRST_BERRY + table[berry], table[berry + 1]])
	gear["savings"] = sum - table[berry + 2]
	return true
