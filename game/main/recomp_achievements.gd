class_name PokeRecompAchievements
extends RefCounted

const SDK_VERSION: int = 1
const RETRY_MS: int = 2000
const QUEUE_MAX: int = 2048

const JOHTO_BADGES: Array[StringName] = [
	&"zephyr_badge", &"hive_badge", &"plain_badge", &"fog_badge",
	&"mineral_badge", &"storm_badge", &"glacier_badge", &"rising_badge",
]
const KANTO_BADGES: Array[StringName] = [
	&"boulder_badge", &"cascade_badge", &"thunder_badge", &"rainbow_badge",
	&"soul_badge", &"marsh_badge", &"volcano_badge", &"earth_badge",
]
const REGION_BADGES: Dictionary = {
	&"hoenn": [
		&"stone_badge", &"knuckle_badge", &"dynamo_badge", &"heat_badge",
		&"balance_badge", &"feather_badge", &"mind_badge", &"rain_badge",
	],
	&"kanto": KANTO_BADGES,
	&"sinnoh": [
		&"coal_badge", &"forest_badge", &"cobble_badge", &"fen_badge",
		&"relic_badge", &"mine_badge", &"icicle_badge", &"beacon_badge",
	],
	&"unova": [
		&"trio_badge", &"basic_badge", &"insect_badge", &"bolt_badge",
		&"quake_badge", &"jet_badge", &"freeze_badge", &"legend_badge",
	],
	&"later_unova": [
		&"basic_badge", &"toxic_badge", &"insect_badge", &"bolt_badge",
		&"quake_badge", &"jet_badge", &"legend_badge", &"wave_badge",
	],
}
const REGION_OF: Dictionary = {
	RomRegistry.FIRERED: &"kanto", RomRegistry.LEAFGREEN: &"kanto",
	RomRegistry.DIAMOND: &"sinnoh", RomRegistry.PEARL: &"sinnoh", RomRegistry.PLATINUM: &"sinnoh",
	RomRegistry.HEARTGOLD: &"johto", RomRegistry.SOULSILVER: &"johto",
	RomRegistry.BLACK: &"unova", RomRegistry.WHITE: &"unova",
	RomRegistry.BLACK2: &"later_unova", RomRegistry.WHITE2: &"later_unova",
}
const REGIONAL_DEX: Dictionary = {
	&"hoenn": 200, &"kanto": 150, &"sinnoh": 150,
	&"johto": 254, &"unova": 152, &"later_unova": 297,
}
const FULL_DEX: Dictionary = {
	RomRegistry.GEN1: 150, RomRegistry.GEN2: 251,
	RomRegistry.GEN3: 386, RomRegistry.GEN4: 493, RomRegistry.GEN5: 649,
}

var _session: String = ""
var _test_mode: bool = false
var _active: bool = false
var _frame: int = 0
var _uds: StreamPeerUDS = null
var _tcp: StreamPeerTCP = null
var _pipe: FileAccess = null
var _tcp_key: String = ""
var _tcp_authed: bool = false
var _queue: PackedStringArray = PackedStringArray()
var _retry_at: int = 0
var _game_id: StringName = &""
var _earned: Dictionary = {}


func start() -> void:
	_session = OS.get_environment("RL_SESSION").strip_edges()
	var test_env: String = OS.get_environment("RL_ACH_TEST").strip_edges()
	_test_mode = _session.is_empty() and not test_env.is_empty()
	_active = not _session.is_empty() or _test_mode
	if not _active:
		return
	if not _session.is_empty():
		_connect_session()


func is_active() -> bool:
	return _active


func tick() -> void:
	if not _active:
		return
	_frame += 1
	if _session.is_empty():
		return
	_poll_transport()
	_flush_queue()


func on_save_activated(game_id: StringName, save: Gen2SaveData, data: GameData) -> void:
	_game_id = game_id
	_earned.clear()
	if not _active or save == null or game_id.is_empty():
		return
	_send({"t": "save_loaded", "frame": _frame})
	var progress: Dictionary = Gen2ModProgress.of_save(save, data)
	for event_id: StringName in evaluate(game_id, progress):
		_earned[event_id] = true
		_send({"t": "event", "name": String(event_id), "frame": _frame, "earlier": true})


func on_save_deactivated() -> void:
	_earned.clear()


func on_progress_changed(progress: Dictionary) -> void:
	if not _active or _game_id.is_empty():
		return
	for event_id: StringName in evaluate(_game_id, progress):
		if _earned.has(event_id):
			continue
		_earned[event_id] = true
		_send({"t": "event", "name": String(event_id), "frame": _frame})


func mark_casual(reason: String) -> void:
	if not _active:
		return
	_send({"t": "casual", "reason": reason})


static func evaluate(game_id: StringName, progress: Dictionary) -> Array[StringName]:
	if progress.is_empty():
		return []
	var gen: int = RomRegistry.generation_for(game_id)
	var out: Array[StringName] = []
	_eval_badges(out, game_id, gen, int(progress.get(&"badges", 0)))
	_eval_story(out, game_id, gen, progress)
	_eval_milestones(out, game_id, gen, progress)
	return out


static func _eval_badges(
	out: Array[StringName], game_id: StringName, gen: int, mask: int
) -> void:
	if gen == RomRegistry.GEN1:
		for i: int in 8:
			if (mask & (1 << (8 + i))) != 0:
				out.append(KANTO_BADGES[i])
		if (mask & 0xFF00) == 0xFF00:
			out.append(&"kanto_cleared")
		return
	if gen == RomRegistry.GEN2 or game_id in [RomRegistry.HEARTGOLD, RomRegistry.SOULSILVER]:
		for i: int in 8:
			if (mask & (1 << i)) != 0:
				out.append(JOHTO_BADGES[i])
		if (mask & 0x00FF) == 0x00FF:
			out.append(&"johto_cleared")
		for i: int in 8:
			if (mask & (1 << (8 + i))) != 0:
				out.append(KANTO_BADGES[i])
		if (mask & 0xFFFF) == 0xFFFF:
			out.append(&"kanto_cleared")
		return
	var badges: Array = REGION_BADGES.get(_region_of(game_id), REGION_BADGES[&"hoenn"])
	for i: int in badges.size():
		if (mask & (1 << i)) != 0:
			out.append(badges[i])
	if (mask & 0xFF) == 0xFF:
		out.append(&"region_cleared")


static func _eval_story(
	out: Array[StringName], game_id: StringName, gen: int, progress: Dictionary
) -> void:
	if bool(progress.get(&"hall_of_fame", false)):
		out.append(&"champion")
	var has_red: bool = gen == RomRegistry.GEN2 or game_id in [RomRegistry.HEARTGOLD, RomRegistry.SOULSILVER]
	if has_red and bool(progress.get(&"beat_red", false)):
		out.append(&"mt_silver")
	if gen == RomRegistry.GEN2 and int(progress.get(&"unown_caught", 0)) >= 26:
		out.append(&"unown")
	if game_id == RomRegistry.EMERALD:
		var symbols: int = int(progress.get(&"frontier_symbols", 0))
		if symbols >= 7:
			out.append(&"silver_symbols")
		if symbols >= 14:
			out.append(&"gold_symbols")


static func _eval_milestones(
	out: Array[StringName], game_id: StringName, gen: int, progress: Dictionary
) -> void:
	var caught: int = int(progress.get(&"caught_count", 0))
	if caught >= 1:
		out.append(&"first_catch")
	if caught >= 100:
		out.append(&"hundred_caught")
	if caught >= int(FULL_DEX.get(gen, 9999)):
		out.append(&"pokedex")
	if gen >= RomRegistry.GEN3:
		var reg: StringName = _region_of(game_id)
		var wanted: int = 210 if game_id == RomRegistry.PLATINUM else int(REGIONAL_DEX.get(reg, 200))
		if int(progress.get(&"regional_caught_count", 0)) >= wanted:
			out.append(&"regional_dex")
		if bool(progress.get(&"national_dex", false)):
			out.append(&"national_dex")
	if int(progress.get(&"party_count", 0)) >= 6:
		out.append(&"full_party")
	if int(progress.get(&"highest_level", 0)) >= 100:
		out.append(&"level_100")
	if int(progress.get(&"shiny_count", 0)) >= 1:
		out.append(&"shiny")
	if int(progress.get(&"money", 0)) >= 100000:
		out.append(&"rich")
	if gen != RomRegistry.GEN5 and int(progress.get(&"coins", 0)) >= 1000:
		out.append(&"high_roller")
	if int(progress.get(&"play_hours", 0)) >= 24:
		out.append(&"one_day")


static func _region_of(game_id: StringName) -> StringName:
	return REGION_OF.get(game_id, &"hoenn")


func _send(msg: Dictionary) -> void:
	var line: String = JSON.stringify(msg) + "\n"
	if _test_mode:
		print("[RL_ACH] %s" % line.strip_edges())
		return
	if _queue.size() < QUEUE_MAX:
		_queue.append(line)
	_flush_queue()


func _hello_line() -> String:
	return JSON.stringify({
		"t": "hello",
		"sdk": SDK_VERSION,
		"console": "",
		"memory": false,
		"game": "pokerecomp",
		"version": PokeAppVersion.VERSION,
	}) + "\n"


func _connect_session() -> void:
	_close_transport()
	_retry_at = Time.get_ticks_msec() + RETRY_MS
	if _session.begins_with("tcp:"):
		_connect_tcp(_session.trim_prefix("tcp:"))
		return
	if OS.get_name() == "Windows":
		var path: String = _session if _session.begins_with("\\\\.\\pipe\\") else "\\\\.\\pipe\\%s" % _session
		_pipe = FileAccess.open(path, FileAccess.READ_WRITE)
		if _pipe != null:
			_push_hello()
		return
	var peer := StreamPeerUDS.new()
	if peer.connect_to_host(_session) == OK:
		_uds = peer
		_push_hello()


func _connect_tcp(spec: String) -> void:
	var sep: int = spec.find(":")
	if sep <= 0:
		return
	var port: int = int(spec.substr(0, sep))
	var key: String = spec.substr(sep + 1)
	if port <= 0 or port > 65535 or key.is_empty():
		return
	var peer := StreamPeerTCP.new()
	if peer.connect_to_host("127.0.0.1", port) == OK:
		_tcp = peer
		_tcp_key = key
		_tcp_authed = false


func _push_hello() -> void:
	var next: PackedStringArray = PackedStringArray([_hello_line()])
	next.append_array(_queue)
	_queue = next


func _poll_transport() -> void:
	if _uds != null:
		_uds.poll()
		var st: int = _uds.get_status()
		if st == StreamPeerSocket.STATUS_ERROR or st == StreamPeerSocket.STATUS_NONE:
			_close_transport()
		elif st == StreamPeerSocket.STATUS_CONNECTED and _uds.get_available_bytes() > 0:
			_uds.get_data(_uds.get_available_bytes())
	elif _tcp != null:
		_tcp.poll()
		var st: int = _tcp.get_status()
		if st == StreamPeerSocket.STATUS_ERROR or st == StreamPeerSocket.STATUS_NONE:
			_close_transport()
		elif st == StreamPeerSocket.STATUS_CONNECTED:
			if not _tcp_authed:
				_tcp.put_data((_tcp_key + "\n").to_utf8_buffer())
				_tcp_authed = true
				_push_hello()
			if _tcp.get_available_bytes() > 0:
				_tcp.get_data(_tcp.get_available_bytes())
	elif _pipe == null and Time.get_ticks_msec() >= _retry_at:
		_connect_session()


func _flush_queue() -> void:
	while not _queue.is_empty():
		var data: PackedByteArray = _queue[0].to_utf8_buffer()
		var ok: bool = _write_bytes(data)
		if not ok:
			break
		_queue.remove_at(0)


func _write_bytes(data: PackedByteArray) -> bool:
	if _uds != null:
		if _uds.get_status() != StreamPeerSocket.STATUS_CONNECTED:
			return false
		if _uds.put_data(data) != OK:
			_close_transport()
			return false
		return true
	if _tcp != null:
		if _tcp.get_status() != StreamPeerSocket.STATUS_CONNECTED or not _tcp_authed:
			return false
		if _tcp.put_data(data) != OK:
			_close_transport()
			return false
		return true
	if _pipe != null:
		_pipe.store_buffer(data)
		_pipe.flush()
		return true
	return false


func _close_transport() -> void:
	if _uds != null:
		_uds.disconnect_from_host()
		_uds = null
	if _tcp != null:
		_tcp.disconnect_from_host()
		_tcp = null
	_tcp_authed = false
	if _pipe != null:
		_pipe.close()
		_pipe = null
