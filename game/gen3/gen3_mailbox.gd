class_name Gen3Mailbox
extends RefCounted # The PC's letters, `struct Mail`'s slots past the party's, kept in [member Gen3EventData.mailbox] without gaps.

const SLOTS: int = 10
const WORDS: int = 9
const NO_WORD: int = 0xFFFF # `EC_EMPTY_WORD`.


static func letter(item: int, name: String, trainer_id: int, species: int = 0, words: Array = []) -> Dictionary: # A row: `item`, `name`, `trainer_id`, the `species` its icon shows and nine easy chat `words`.
	var filled: Array = words.slice(0, WORDS)
	while filled.size() < WORDS:
		filled.append(NO_WORD)
	return {"item": item, "name": name, "trainer_id": trainer_id, "species": species, "words": filled}


static func send(events: Gen3EventData, mon: Dictionary) -> bool: # `TakeMailFromMon2`: a held letter goes to the PC, unless that is full.
	if events.mailbox.size() >= SLOTS:
		return false
	events.mailbox.append(mon.get("mail", letter(int(mon["item"]), events.player_name, events.trainer_id, int(mon["species"]))))
	mon.erase("mail")
	mon["item"] = 0
	return true


static func give(mon: Dictionary, row: Dictionary) -> void: # `GiveMailToMon2`; the letter itself leaves the box with [method remove].
	mon["item"] = int(row["item"])
	mon["mail"] = row.duplicate(true)


static func remove(events: Gen3EventData, at: int) -> void:
	events.mailbox.remove_at(at)
