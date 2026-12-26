class_name Gen4BattleRecording
extends RefCounted

## A battle kept to be seen again (`unk_0202F1D4.c`): what it began with, its random value and every answer it was given.
## The engine draws from no other source, so the same battle comes of them.

const LEFT_OUT: Array[String] = ["random", "caught", "options", "storage_full", "box", "free_box", "box_names"]
const OPTIONS: Array[String] = ["frame", "battle_style"] ## The others are those of whoever watches (`sub_0202FAFC`).
const LARGEST: int = 1 << 20 ## Bytes, for what is read back.

var setup: Dictionary = {}
var random: int = 0
var answers: Array = [] ## As [member Gen4Battle.answers].
var _at: int = 0


static func begin(from: Dictionary) -> Gen4BattleRecording: ## To be called before the battle has begun, which changes its parties.
	var out := new()
	for key: String in from:
		if key not in LEFT_OUT:
			out.setup[key] = from[key]
	out.setup = out.setup.duplicate(true)
	var options: Dictionary = from.get("options", {})
	out.setup["options"] = {}
	for key: String in OPTIONS:
		out.setup["options"][key] = options.get(key, 0)
	if from.get("random") != null:
		out.random = (from["random"] as Gen3Random).value
	return out


func packed() -> String:
	return Marshalls.raw_to_base64(var_to_bytes([setup, random, answers]).compress(FileAccess.COMPRESSION_DEFLATE))


static func unpacked(kept: String) -> Gen4BattleRecording: ## Null for what is none.
	var bytes: PackedByteArray = Marshalls.base64_to_raw(kept) if kept != "" else PackedByteArray()
	if not bytes.is_empty():
		bytes = bytes.decompress_dynamic(LARGEST, FileAccess.COMPRESSION_DEFLATE)
	var read: Variant = bytes_to_var(bytes) if not bytes.is_empty() else null
	if not read is Array or (read as Array).size() != 3 or not read[0] is Dictionary:
		return null
	var out := new()
	out.setup = read[0]
	out.random = int(read[1])
	out.answers = read[2]
	return out


func again(who: Gen4State) -> Dictionary: ## The setup that [param who] sees the battle with, from its first answer on.
	_at = 0
	var out: Dictionary = setup.duplicate(true)
	out["options"] = who.options.merged(setup["options"], true)
	out["caught"] = who.dex_caught
	out["random"] = Gen3Random.new()
	out["random"].value = random
	return out


func answers_to(request: Dictionary) -> bool: ## Whether the next answer was one to such a question.
	return _at < answers.size() and answers[_at].slice(0, 2) == Gen4Battle.question(request)


func next() -> Dictionary:
	_at += 1
	return answers[_at - 1][2]


func team(pairs: bool) -> Array[Array]: ## `[species, form]` of the player's side, then of the other one, as `sub_0202F510` lists them.
	var out: Array[Array] = []
	var partner: Dictionary = setup.get("partner", {})
	for party: Array in [setup["player"], partner.get("party", []), setup["enemy"], setup.get("enemy_b", [])] if pairs else [setup["player"], setup["enemy"]]:
		var most: int = Gen4State.MOST_PARTY / (2 if pairs else 1)
		for index: int in most:
			var mon: Dictionary = party[index] if index < party.size() else {}
			out.append([0, 0] if mon.is_empty() or bool(mon.get("egg", false)) else [int(mon["species"]), int(mon.get("form", 0))])
	return out
