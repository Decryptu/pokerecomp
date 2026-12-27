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
var taps: Array[PackedByteArray] = [] ## In place of them, for a [Gen4BattleVideo]: what each battler was told, a byte at a time.
var _at: int = 0
var _tapped: Array[int] = [0, 0, 0, 0]
var _runner: int = 0 ## Whose wish to run is asked about.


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
	return Marshalls.raw_to_base64(var_to_bytes([setup, random, answers, taps]).compress(FileAccess.COMPRESSION_DEFLATE))


static func unpacked(kept: String) -> Gen4BattleRecording: ## Null for what is none.
	var bytes: PackedByteArray = Marshalls.base64_to_raw(kept) if kept != "" else PackedByteArray()
	if not bytes.is_empty():
		bytes = bytes.decompress_dynamic(LARGEST, FileAccess.COMPRESSION_DEFLATE)
	var read: Variant = bytes_to_var(bytes) if not bytes.is_empty() else null
	if not read is Array or (read as Array).size() not in [3, 4] or not read[0] is Dictionary:
		return null
	var out := new()
	out.setup = read[0]
	out.random = int(read[1])
	out.answers = read[2]
	out.taps.assign(read[3] if (read as Array).size() == 4 else [])
	return out


func again(who: Gen4State) -> Dictionary: ## The setup that [param who] sees the battle with, from its first answer on.
	_at = 0
	_tapped = [0, 0, 0, 0]
	_runner = 0
	var out: Dictionary = setup.duplicate(true)
	out["options"] = who.options.merged(setup["options"], true)
	out["caught"] = who.dex_caught
	out["seen_again"] = true # Only how loud a Chatot's saying was is kept: `sub_0202FAFC`.
	out["random"] = Gen3Random.new()
	out["random"].value = random
	return out


func answers_to(request: Dictionary) -> bool: ## Whether the next answer was one to such a question.
	if not taps.is_empty():
		_hear(request)
	return _at < answers.size() and answers[_at].slice(0, 2) == Gen4Battle.question(request)


func _hear(request: Dictionary) -> void: ## The next tap, as the answer it was (`BattleSystem_ReadNextRecordedInput`).
	var kind: String = request["kind"]
	var battler: int = _runner if kind == "yes_no" else int(request["battler"])
	var tap: int = taps[battler][_tapped[battler]] if _tapped[battler] < taps[battler].size() else 0
	var given: Dictionary = {}
	match kind:
		"action": given = {"action": Gen4Battle.ACTIONS.find_key(tap)}
		"move": given = {"slot": tap - 1}
		"target": given = {"target": tap - 1}
		"switch": given = {"party": tap - 1}
		"yes_no": given = {"yes": tap == 1}
	_tapped[battler] += 1
	_runner = battler if kind == "action" and tap == Gen4Battle.ACTIONS["run"] else 0
	answers = [[kind, int(request["battler"]), given]] if tap != 0 else []
	_at = 0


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
