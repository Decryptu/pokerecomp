class_name Gen3Wording
extends RefCounted # One [Gen3Assets] section's texts as mods name them: a text by its run, a list's by `run.index`. The run of [method Gen2ModHost.patch_text] is the section.

const PREFIX: String = "text_" # What most runs that hold a text start with, and no name does.
const LETTER_SHARE: int = 4 # A run of tiles can read as texts too, but not with a letter in every few bytes.

var _game: StringName
var _run: StringName
var _overlay: Gen2TextOverlay
var _slots: Array
var _written: Dictionary = {}
var _revision: int = -1


func _init(game: StringName, run: StringName, overlay: Gen2TextOverlay) -> void:
	_game = game
	_run = run
	_overlay = overlay
	_slots = slots(game, run)


static func slots(game: StringName, run: StringName) -> Array: # The tokens `$FD xx` stands for, by code.
	if run != &"battle":
		return Gen3Text.placeholders(game)
	return Gen3BattleText.TOKENS[Gen3FieldInput.ENGINES[game]].map(func(token: String) -> String: return token.to_upper())


static func world(game: StringName, overlay: Gen2TextOverlay, offset: int, own: PackedByteArray) -> PackedByteArray: # A map script's text, named by its ROM offset in bank 0.
	var text: Variant = overlay.wording(Gen2TextOverlay.RUN_WORLD).get(Gen2TextOverlay.world_name(0, offset))
	return own if text == null else Gen3Text.encode(text, slots(game, Gen2TextOverlay.RUN_WORLD))


func over(name: String, own: PackedByteArray) -> PackedByteArray: # [param own] with what mods wrote over it.
	if _overlay == null or _overlay.is_empty():
		return own
	if _revision != _overlay.revision:
		_revision = _overlay.revision
		_written = {}
	if not _written.has(name):
		_written[name] = _over(name.trim_prefix(PREFIX), own)
	return _written[name]


func _over(name: String, own: PackedByteArray) -> PackedByteArray:
	var texts: Dictionary = _overlay.wording(_run)
	if texts.has(name):
		return Gen3Text.encode(texts[name], _slots)
	var rows: Array = []
	for key: String in texts:
		if key.get_basename() == name and key.get_extension().is_valid_int():
			rows = _rows(own) if rows.is_empty() else rows
			var index: int = int(key.get_extension())
			if index >= 0 and index < rows.size():
				rows[index] = Gen3Text.encode(texts[key], _slots)
	var out := PackedByteArray()
	for row: PackedByteArray in rows:
		out.append_array(row)
	return own if rows.is_empty() else out


func texts(assets: Gen3Assets) -> Dictionary: # Every text of the section by its name, as the cartridge has it.
	var out: Dictionary = {}
	for run: String in assets.names():
		var bytes: PackedByteArray = assets.own(run)
		var rows: Array = _rows(bytes)
		if rows.is_empty() or not run.begins_with(PREFIX) and not _is_written(bytes):
			continue
		var name: String = run.trim_prefix(PREFIX)
		for index: int in rows.size():
			out[name if rows.size() == 1 else "%s.%d" % [name, index]] = Gen3Text.decode_filled(_game, rows[index], func(code: int) -> String:
				return "<%s>" % _slots[code] if code < _slots.size() else "<$FD %02X>" % code)
	return out


func _rows(bytes: PackedByteArray) -> Array: # The texts of a run, each with its EOS; none where it is anything else.
	var out: Array = []
	var at: int = 0
	while at < bytes.size():
		var width: int = Gen3Text.span(_game, bytes, at, bytes.size() - at)
		if width < 1:
			return []
		out.append(bytes.slice(at, at + width))
		at += width
	return out


func _is_written(bytes: PackedByteArray) -> bool:
	var letters: int = 0
	for code: int in bytes:
		letters += int(code >= Gen3Text.UPPER_A and code < Gen3Text.LOWER_A + Gen3Text.LETTERS)
	return letters * LETTER_SHARE >= bytes.size()
