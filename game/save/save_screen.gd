class_name Gen2SaveScreen
extends Control

## Player-facing save selection for one imported cartridge revision, on the
## launcher's own shell. Original SRAM bytes enter through [Gen2SramAdapter] and
## slots are written through [Gen2SaveStore], so no control knows an offset.

const SCENES: Dictionary = {RomRegistry.GEN3: "res://game/gen3/gen3_game_screen.tscn", RomRegistry.GEN4: "res://game/gen4/gen4_game_screen.tscn", RomRegistry.GEN5: "res://game/gen5/gen5_game_screen.tscn"} # Where one scene is the opening and the world.
const WORLD: String = "res://game/world/world_screen.tscn"
const LOADING: String = "Loading the game..."

## The slots stand beside what is in them until the window is narrower than this.
const PANES_WIDTH: float = 700.0
const SLOTS_WIDTH: float = 330.0
const PLAY_HEIGHT: float = 56.0
const SLOT: StringName = &"slot"

var _palette: Gen2LauncherTheme = null
var _data: GameData = null
var _data_override: GameData = null
var _selected_slot: int = 0
var _new_game_visible: bool = false
var _slots: Array = []
## Which challenge the new-game form has selected. It is fixed for the life of
## the save the form creates, which is why it is asked here and not in Settings.
var _new_game_challenge: StringName = Gen2Rules.CHALLENGE_VANILLA
var _pending_replace_action: StringName = &""
var _pending_import_path: String = ""
var _pending_sav_base: String = ""

var _shell: Gen2LauncherShell = null
var _page: VBoxContainer = null
var _slots_container: VBoxContainer = null
var _slots_pane: Gen2LauncherScroll = null
var _panes: BoxContainer = null
var _play: Gen2LauncherButton = null
var _start: Gen2LauncherButton = null
var _details_box: VBoxContainer = null
var _status_title: String = ""
var _status_detail: String = ""
var _name_input: LineEdit = null
var _export_dialog: Gen2LauncherFilePicker = null
var _slot_import_dialog: Gen2LauncherFilePicker = null
var _file_dialog: Gen2LauncherFilePicker = null
var _card_dialog: Gen2LauncherFilePicker = null
var _sav_base_dialog: Gen2LauncherFilePicker = null
var _sav_export_dialog: Gen2LauncherFilePicker = null
## `MysteryGift`'s own screen, a main-menu row on the cartridge: the exchange
## happens with no file loaded, like its SRAM block outside the checksummed save.
var _mystery_gift: Gen2MysteryGiftScreen = null
var _mystery_gift_hardware: Gen2Screen = null
var _mystery_gift_clock := Gen2WorldAnimation.FrameClock.new()
var _next_scene: String = "" ## Entered once it is loaded.
var _next_flashes: bool = false
var _rehearsal: Node = null ## An `NdsRehearsal`, which the next scene waits for.
var _to_rehearse: int = -1 ## How much there was of it, once it is known.


func _ready() -> void:
	_palette = Gen2LauncherTheme.active()
	_data = _data_override if _data_override != null else _resolve_data()
	if _data != null and _data_override == null:
		ResourceLoader.load_threaded_request(SCENES.get(_data.generation, WORLD)) # While the player picks a slot: a phone takes seconds.
	_build_ui()
	_refresh()
	var input: Gen2InputRuntime = Gen2InputRuntime.instance()
	if input != null and not input.back_requested.is_connected(_on_back_requested):
		input.back_requested.connect(_on_back_requested)


## Test and tooling seam for synthetic caches. Production callers use the
## selected registry game through [GameRuntime].
func set_data(data: GameData) -> void:
	_data_override = data
	_data = data
	if is_inside_tree() and _slots_container != null:
		_refresh()


func select_slot(slot: int) -> bool:
	if slot < 0 or slot >= Gen2SaveStore.MAX_SLOTS:
		return false
	_selected_slot = slot
	_new_game_visible = false
	_refresh()
	return true


## Opens the new-game form for a slot. Existing slots require confirmation
## through the button-driven path, while tests and tools may call this directly.
## Without a slot, an unselected screen falls back to a fresh one, which is the
## only thing a game with no saves at all can mean.
func open_new_game(slot: int = -1) -> bool:
	if slot >= 0 and not select_slot(slot):
		return false
	if slot < 0 and _selected_slot < 0 and not open_new_slot():
		return false
	_open_form()
	return true


## Targets the next unused slot, the "new save slot" action. Fails only when
## every slot number is taken.
func open_new_slot() -> bool:
	if _data == null:
		return false
	var slot: int = Gen2SaveStore.next_free_slot(_data.id, _data.sha1)
	if slot < 0:
		_set_status(&"error", "No new slot is available.", "Delete a save to free one.")
		return false
	_selected_slot = slot
	_open_form()
	return true


func _open_form() -> void:
	_new_game_visible = true
	_dress_cards()
	_refresh_details()
	if is_instance_valid(_start) and _start.is_inside_tree() \
			and not PokeInputDevice.is_pointer(Gen2InputRuntime.instance().device()):
		_start.grab_focus()


## Starts a new game in the selected slot by running the cartridge's own intro.
## Nothing is written: `NewGame` reaches `InitializeWorld` only after `OakSpeech`,
## so the slot is staged on [GameRuntime] and [Gen2IntroScreen] writes it once the
## trainer is named. [param challenge] overrides the form's pick, for a driver.
func create_new_game(label: String = "", challenge: StringName = &"") -> bool:
	if _data == null:
		_set_status(&"error", "New game unavailable.", "No imported cartridge cache is selected.")
		return false
	# Nothing is selected when the game has no saves at all, and a new game is
	# then unambiguously a new slot.
	if _selected_slot < 0:
		_selected_slot = Gen2SaveStore.next_free_slot(_data.id, _data.sha1)
	if _selected_slot < 0:
		_set_status(&"error", "New game was not created.", "Every save slot is in use.")
		return false
	var trimmed: String = label.strip_edges()
	if trimmed.length() > Gen2SaveData.MAX_LABEL:
		_set_status(
			&"error", "New game was not started.",
			"A save name is at most %d characters." % Gen2SaveData.MAX_LABEL,
		)
		return false
	var chosen: StringName = challenge if Gen2Rules.CHALLENGES.has(challenge) \
		else _new_game_challenge
	GameRuntime.begin_new_game(_data.id, _selected_slot, trimmed, chosen)
	_new_game_visible = false
	_enter(SCENES.get(_data.generation, "res://game/world/intro_screen.tscn"))
	return true


## Imports an original SRAM file into the selected project slot. A failed
## import never reaches [Gen2SaveStore.save], so the previous slot remains.
func import_sav_path(path: String, slot: int = -1) -> bool:
	if _data == null:
		_set_status(&"error", "Save import unavailable.", "No imported cartridge cache is selected.")
		return false
	if slot >= 0 and not select_slot(slot):
		return false
	if not FileAccess.file_exists(path):
		_set_status(&"error", "Save import failed.", "The selected file could not be opened.")
		return false
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if raw.is_empty():
		_set_status(&"error", "Save import failed.", "The selected file is empty.")
		return false
	var imported: Dictionary = Gen2SramAdapter.import_bytes(
		_data.id, _data.sha1, _selected_slot, raw, _data
	)
	if not imported["ok"]:
		_set_status(&"error", "Save import rejected.", String(imported["message"]))
		return false
	var save: Gen2SaveData = imported["save"]
	var result: Dictionary = Gen2SaveStore.save(save, _data)
	if not result["ok"]:
		_set_status(&"error", "Save import failed.", String(result["message"]))
		return false
	GameRuntime.reload_selected_save()
	_new_game_visible = false
	_refresh()
	_set_status(
		&"success",
		"Save imported into slot %d." % (_selected_slot + 1),
		"The cartridge copy was %s and passed validation." % String(imported["copy"]),
	)
	return true


func _request_sav_export() -> void:
	_confirm(
		"Export slot %d as a .sav" % (_selected_slot + 1),
		"First choose your cartridge save for this game: the .sav your emulator or flash cart uses. "
			+ "This slot is written into a copy of it, and the original is not changed. "
			+ "Then choose where to save the new file.",
		"Choose cartridge save",
		func() -> void: _sav_base_dialog.show_picker(Vector2i(900, 600)),
	)


func _on_sav_base_chosen(path: String) -> void:
	if _patched_sav(path).is_empty():
		return
	_pending_sav_base = path
	_set_status(&"info", "Now choose where to save the new .sav.", path.get_file())
	_sav_export_dialog.current_file = export_file_name().get_basename() + ".sav"
	_sav_export_dialog.show_picker(Vector2i(900, 600))


## The selected slot patched into a copy of the cartridge save at [param base_path]; a refusal writes nothing.
func export_sav_path(base_path: String, path: String) -> bool:
	var patched: PackedByteArray = _patched_sav(base_path)
	if patched.is_empty():
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_set_status(&"error", "The save was not exported.", "The file could not be written.")
		return false
	file.store_buffer(patched)
	file.close()
	_set_status(&"success", "Exported slot %d as a cartridge save." % (_selected_slot + 1), path)
	return true


func _patched_sav(base_path: String) -> PackedByteArray:
	if _data == null:
		_set_status(&"error", "Save export unavailable.", "No imported cartridge cache is selected.")
		return PackedByteArray()
	var loaded: Dictionary = Gen2SaveStore.load_result(_data.id, _data.sha1, _selected_slot, _data)
	if not loaded["ok"]:
		_set_status(&"error", "The save was not exported.", String(loaded["message"]))
		return PackedByteArray()
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(base_path)
	if raw.is_empty():
		_set_status(&"error", "The save was not exported.", "The cartridge save to start from could not be read.")
		return PackedByteArray()
	var exported: Dictionary = Gen2SramAdapter.export_bytes(loaded["save"], raw, _data)
	if not exported["ok"]:
		_set_status(&"error", "The save was not exported.", String(exported["message"]))
		return PackedByteArray()
	return exported["raw"]


func save_screen_snapshot() -> Dictionary:
	return {
		"game_id": String(_data.id) if _data != null else "",
		"selected_slot": _selected_slot,
		"new_game": _new_game_visible,
		# Whether the name form is actually on screen, which is not the same
		# question as whether it was asked for: a details pane that refused to
		# draw leaves the flag up and the form absent.
		"new_game_form": is_instance_valid(_name_input),
		"status": _status_title,
		"detail": _status_detail,
		"slots": _slots.duplicate(true),
	}


func _keeps_own_state() -> bool: # Whose saves the party screen, Mystery Gift and the challenge modes do not read.
	return _data != null and RomRegistry.keeps_own_state(_data.generation)


func _resolve_data() -> GameData:
	if GameRuntime.has_selected_game():
		return GameRuntime.selected_data()
	return GameData.open_any()


func _build_ui() -> void:
	theme = _palette.control_theme()
	_shell = Gen2LauncherShell.create(_palette)
	add_child(_shell)

	_page = Gen2LauncherUI.column(Gen2LauncherUI.GAP_MD)
	var head: HBoxContainer = Gen2LauncherUI.row(Gen2LauncherUI.GAP_MD)
	_page.add_child(head)
	var save_title: Label = Gen2LauncherUI.title(
		_palette, "Saves"
	)
	save_title.name = "SaveScreenTitle"
	head.add_child(save_title)
	head.add_child(Gen2LauncherUI.spacer())
	var game_title: Label = Gen2LauncherUI.muted(
		_palette, _data.title() if _data != null else "No cartridge selected"
	)
	game_title.name = "SaveScreenGameTitle"
	# The expanding spacer otherwise squeezes a wrapping label to one character per line.
	game_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	game_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	game_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(game_title)

	_panes = BoxContainer.new()
	_panes.add_theme_constant_override("separation", Gen2LauncherUI.GAP_LG)
	_panes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(_panes)
	_slots_pane = Gen2LauncherScroll.create()
	_panes.add_child(_slots_pane)
	_slots_container = Gen2LauncherUI.column(Gen2LauncherUI.GAP_SM)
	_slots_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots_pane.content().add_child(_slots_container)

	var details: Gen2LauncherScroll = Gen2LauncherScroll.create()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panes.add_child(details)
	_details_box = Gen2LauncherUI.page_column(details)
	_page.resized.connect(_shape)
	_slots_container.minimum_size_changed.connect(_shape)
	_shape()

	_shell.add_page(&"saves", "Saves", &"save", _page)

	_file_dialog = _picker(
		"Choose an original cartridge save",
		FileDialog.FILE_MODE_OPEN_FILE,
		PackedStringArray(["*.sav; Cartridge save", "*; All files"]),
	)
	_file_dialog.file_selected.connect(_on_file_selected)
	_card_dialog = _picker("Choose a Wonder Card", FileDialog.FILE_MODE_OPEN_FILE, PackedStringArray(["*.pcd, *.wc4, *.pgt; Wonder Card", "*; All files"]))
	_card_dialog.file_selected.connect(receive_card)
	_export_dialog = _picker(
		"Export this save slot",
		FileDialog.FILE_MODE_SAVE_FILE,
		PackedStringArray(["*.json; pokerecomp save"]),
	)
	_export_dialog.file_selected.connect(_export_selected_slot)
	_export_dialog.handed_off.connect(_on_export_handed_off)
	_slot_import_dialog = _picker(
		"Import a pokerecomp save",
		FileDialog.FILE_MODE_OPEN_FILE,
		PackedStringArray(["*.json; pokerecomp save"]),
	)
	_slot_import_dialog.file_selected.connect(_import_slot_file)
	_sav_base_dialog = _picker(
		"Choose the cartridge save to write into",
		FileDialog.FILE_MODE_OPEN_FILE,
		PackedStringArray(["*.sav; Cartridge save", "*; All files"]),
	)
	_sav_base_dialog.file_selected.connect(_on_sav_base_chosen)
	_sav_export_dialog = _picker(
		"Export this slot as a cartridge save",
		FileDialog.FILE_MODE_SAVE_FILE,
		PackedStringArray(["*.sav; Cartridge save"]),
	)
	_sav_export_dialog.file_selected.connect(func(path: String) -> void:
		export_sav_path(_pending_sav_base, path)
	)
	_sav_export_dialog.handed_off.connect(_on_export_handed_off)


func _shape() -> void:
	var beside: bool = _page.size.x >= PANES_WIDTH
	_panes.vertical = not beside
	_slots_pane.size_flags_horizontal = Control.SIZE_FILL if beside else Control.SIZE_EXPAND_FILL
	_slots_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL if beside else Control.SIZE_FILL
	_slots_pane.custom_minimum_size = Vector2(SLOTS_WIDTH, 0.0) if beside else Vector2(0.0, minf(
		_slots_pane.content().get_combined_minimum_size().y, _page.size.y * 0.36
	))


func _show_hints() -> void:
	_shell.set_hints([
		{"action": &"ui_cancel", "label": "Cancel", "run": cancel_new_game}
			if _new_game_visible else
		{"action": &"ui_cancel", "label": "Shelf", "run": _back_to_launcher},
	])


func _picker(
	title: String, mode: FileDialog.FileMode, filters: PackedStringArray
) -> Gen2LauncherFilePicker:
	var dialog: Gen2LauncherFilePicker = Gen2LauncherUI.file_picker(_palette, title, mode, filters)
	add_child(dialog)
	return dialog


func _refresh() -> void:
	if _data == null:
		_set_status(
			&"error",
			"No cartridge cache is ready.",
			"Return to the shelf and import a supported dump.",
		)
		return
	_slots = Gen2SaveStore.slots_for(_data.id, _data.sha1, _data)
	# Slots are created on demand, so a slot number is no longer its own index
	# in this list and a game with no saves has no selectable slot at all.
	if _row_for(_selected_slot).is_empty():
		_selected_slot = int(_slots[0]["slot"]) if not _slots.is_empty() else -1
	_refresh_slot_cards()
	_refresh_details()


func _refresh_slot_cards() -> void:
	var held: Control = get_viewport().gui_get_focus_owner()
	var refocus: bool = held != null and _slots_container.is_ancestor_of(held)
	Gen2LauncherUI.clear(_slots_container)
	for row: Dictionary in _slots:
		var card: Gen2LauncherCard = _slot_card(row)
		_slots_container.add_child(card)
		if refocus and int(row["slot"]) == _selected_slot:
			card.grab_focus()

	var add: Gen2LauncherButton = Gen2LauncherButton.create(
		_palette, "New slot", Gen2LauncherButton.Variant.ROW, &"plus"
	)
	add.pressed.connect(func() -> void: open_new_slot())
	_slots_container.add_child(add)


func _slot_card(row: Dictionary) -> Gen2LauncherCard:
	var slot: int = int(row["slot"])
	var card: Gen2LauncherCard = Gen2LauncherCard.create(
		_palette, Gen2LauncherTheme.RADIUS_SM, 16, 10
	)
	card.make_focusable()
	card.set_meta(SLOT, slot)
	card.activated.connect(_on_slot_pressed.bind(slot))
	card.focus_entered.connect(_show_slot.bind(slot))

	var column: VBoxContainer = Gen2LauncherUI.column(2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var top: HBoxContainer = Gen2LauncherUI.row(Gen2LauncherUI.GAP_SM)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var label: String = String(row.get("label", ""))
	var heading: Label = Gen2LauncherUI.body(
		_palette, label if not label.is_empty() else "Slot %d" % (slot + 1)
	)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.clip_text = true
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(heading)
	if not bool(row["valid"]):
		var state: Label = Gen2LauncherUI.caption(_palette, _slot_state(row))
		state.add_theme_color_override("font_color", _slot_state_color(row))
		top.add_child(state)
	column.add_child(Gen2LauncherUI.muted(
		_palette, _slot_message(row) if label.is_empty()
			else "Slot %d  ·  %s" % [slot + 1, _slot_message(row)]
	))
	_dress(card)
	return card


func _dress_cards() -> void:
	for child: Node in _slots_container.get_children():
		if child is Gen2LauncherCard:
			_dress(child)


func _dress(card: Gen2LauncherCard) -> void:
	var here: bool = int(card.get_meta(SLOT)) == _selected_slot
	card.add_theme_stylebox_override("panel", _palette.padded(_palette.box(
		_palette.accent_wash(0.20) if here else _palette.with_alpha(_palette.text, 0.05),
		Gen2LauncherTheme.RADIUS_SM, _palette.accent if here else Color(0, 0, 0, 0)
	), 16, 10))


## Standing on a slot shows it. The cards are kept, since the ring is on one.
func _show_slot(slot: int) -> void:
	if slot == _selected_slot and not _new_game_visible:
		return
	_selected_slot = slot
	_new_game_visible = false
	_dress_cards()
	_refresh_details()


func _on_slot_pressed(slot: int) -> void:
	_show_slot(slot)
	if is_instance_valid(_play) and not PokeInputDevice.is_pointer(
		Gen2InputRuntime.instance().device()
	):
		_play.grab_focus()


func _refresh_details() -> void:
	if _details_box == null:
		return
	_show_hints()
	Gen2LauncherUI.clear(_details_box)
	_play = null
	_start = null
	# The pane's own controls go with it. A detached child is deleted at the end
	# of the frame rather than here, so a reference kept past the rebuild would
	# still answer `is_instance_valid` and report a form that is off screen.
	_name_input = null
	if _data == null or _selected_slot < 0:
		return
	# A slot targeted for a new game has no row yet, since slots_for answers only
	# what is on disk. Describing it as empty is what lets the form open on it;
	# bailing here is what kept the "New slot" button from doing anything.
	var row: Dictionary = _row_for(_selected_slot)
	if row.is_empty():
		row = Gen2SaveStore.empty_slot_row(_selected_slot)

	var body: VBoxContainer = Gen2LauncherUI.column(Gen2LauncherUI.GAP_MD)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details_box.add_child(body)

	var head: HBoxContainer = Gen2LauncherUI.row(Gen2LauncherUI.GAP_MD)
	body.add_child(head)
	var heading: Label = Gen2LauncherUI.title(_palette, "Slot %d" % (_selected_slot + 1))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(heading)
	var state: Label = Gen2LauncherUI.caption(_palette, _slot_state(row))
	state.add_theme_color_override("font_color", _slot_state_color(row))
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	state.visible = not bool(row["valid"])
	head.add_child(state)

	if _new_game_visible:
		_build_new_game_form(body)
		return

	var save: Gen2SaveData = _load_selected_save()
	if save != null:
		body.add_child(Gen2LauncherUI.muted(_palette, _facts(save)))
		var over: bool = Gen2Nuzlocke.run_over(save.nuzlocke)
		## A Nuzlocke that lost its last Pokemon is finished. The slot is still a
		## file to look at, export or delete; it is not a game to walk back into.
		if not over:
			_play = _action(
				"Continue", Gen2LauncherButton.Variant.PRIMARY, &"", _continue_selected
			)
			_play.custom_minimum_size.y = PLAY_HEIGHT
			body.add_child(_play)
		var save_actions: HFlowContainer = Gen2LauncherUI.actions()
		body.add_child(save_actions)
		if _keeps_own_state():
			if _data.generation == RomRegistry.GEN4 and Gen4State.from_dict(save.gen4).has_national_dex(): # As the cartridge's own menu has it.
				save_actions.add_child(_action("Migrate", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_migration))
				if Gen4Layout.family(_data.id) != &"heartgold":
					save_actions.add_child(_action("GBA slot", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_lower_slot))
			if _data.generation == RomRegistry.GEN4:
				save_actions.add_child(_action("Wonder Card", Gen2LauncherButton.Variant.NEUTRAL, &"", _card_dialog.show_picker.bind(Vector2i(900, 600))))
			save_actions.add_child(_action("Import .sav", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_import))
			save_actions.add_child(_action("Replace", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_new_game))
			_add_state_summary(body, save)
			_add_slot_management(body)
			return
		save_actions.add_child(_action("Party", Gen2LauncherButton.Variant.NEUTRAL, &"", _open_party))
		## `MainMenu_GetWhichMenu`: the row is on the menu once
		## `sNumDailyMysteryGiftPartnerIDs` is no longer -1, which is the byte a
		## save wrote rather than the one Carrie cleared, so it appears on the
		## session after the explanation rather than during it.
		if Gen2MysteryGift.menu_row_unlocked(save.mystery_gift):
			save_actions.add_child(_action(
				"Mystery Gift", Gen2LauncherButton.Variant.NEUTRAL, &"",
				_open_mystery_gift
			))
		save_actions.add_child(_action("Import .sav", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_import))
		save_actions.add_child(_action("Replace", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_new_game))
		_add_party_summary(body, save)
		_add_nuzlocke_summary(body, save)
		_add_slot_management(body)
		return

	body.add_child(Gen2LauncherUI.muted(_palette, _slot_message(row)))
	var actions: HFlowContainer = Gen2LauncherUI.actions()
	body.add_child(actions)
	actions.add_child(_action("New game", Gen2LauncherButton.Variant.PRIMARY, &"plus", _request_new_game))
	actions.add_child(_action("Import .sav", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_import))
	# Renaming, exporting or deleting a slot with no file behind it can only
	# report failure, so a free slot is offered none of it.
	if bool(row["exists"]):
		_add_slot_management(body)


## Who is playing, under what, for how long. The resets are what a shiny hunt
## costs, and a number the cartridge could not keep.
func _facts(save: Gen2SaveData) -> String:
	var facts := PackedStringArray([save.player_name])
	facts.append("%d:%02d played" % [save.game_time.hours, save.game_time.minutes])
	if not _keeps_own_state():
		facts.append(_challenge_title(save))
	if save.reset_count > 0:
		facts.append("%d reset%s" % [save.reset_count, "" if save.reset_count == 1 else "s"])
	return "  ·  ".join(facts)


## Naming, export, deletion and the editor: the slot as a file, kept below the play actions.
func _add_slot_management(body: VBoxContainer) -> void:
	body.add_child(Gen2LauncherUI.caption(_palette, "Manage this slot"))
	var name_row: HFlowContainer = Gen2LauncherUI.actions()
	body.add_child(name_row)
	var name_input := LineEdit.new()
	name_input.placeholder_text = "Slot name"
	name_input.max_length = Gen2SaveData.MAX_LABEL
	name_input.text = String(_row_for(_selected_slot).get("label", ""))
	name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	## A wrapping row gives a child its minimum width rather than the line, so
	## the field says how wide it wants to be and drops the button under it when
	## the page cannot hold both.
	name_input.custom_minimum_size = Vector2(220, 0)
	name_row.add_child(name_input)
	name_row.add_child(_action("Rename", Gen2LauncherButton.Variant.NEUTRAL, &"", func() -> void:
		_rename_slot(name_input.text)
	))

	var file_row: HFlowContainer = Gen2LauncherUI.actions()
	body.add_child(file_row)
	file_row.add_child(_action("Edit save", Gen2LauncherButton.Variant.NEUTRAL, &"settings", _open_editor))
	file_row.add_child(_action("Export", Gen2LauncherButton.Variant.NEUTRAL, &"", func() -> void:
		# A suggested name, which the system dialogs offer for editing and which
		# is the whole name on a machine that browses without a keyboard.
		_export_dialog.current_file = export_file_name()
		_export_dialog.show_picker(Vector2i(900, 600))
	))
	file_row.add_child(_action("Import", Gen2LauncherButton.Variant.NEUTRAL, &"", func() -> void:
		_slot_import_dialog.show_picker(Vector2i(900, 600))
	))
	file_row.add_child(_action("Export .sav", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_sav_export))
	file_row.add_child(_action("Delete", Gen2LauncherButton.Variant.DANGER, &"trash", _request_delete))


func _action(
	label: String, variant: Gen2LauncherButton.Variant, glyph: StringName, handler: Callable
) -> Gen2LauncherButton:
	var button: Gen2LauncherButton = Gen2LauncherButton.create(_palette, label, variant, glyph)
	button.pressed.connect(handler)
	return button


func _rename_slot(label: String) -> void:
	if _data == null:
		return
	var result: Dictionary = Gen2SaveStore.rename_slot(
		_data.id, _data.sha1, _selected_slot, label, _data
	)
	if not result["ok"]:
		_set_status(&"error", "The slot was not renamed.", String(result["message"]))
		return
	_set_status(&"success", "Renamed slot %d." % (_selected_slot + 1), label)
	_refresh()


func _request_delete() -> void:
	if not _slot_exists():
		return
	_confirm(
		"Delete slot %d?" % (_selected_slot + 1),
		"This cannot be undone.",
		"Delete",
		_delete_selected_slot,
		true,
	)


## A modal card rather than an OS dialog, so a confirmation looks the same on
## every platform the launcher runs on.
func _confirm(
	title: String, message: String, action: String, handler: Callable, destroys: bool = false
) -> void:
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.question(_palette, title)
	sheet.body().add_child(Gen2LauncherUI.muted(_palette, message))
	var confirm: Gen2LauncherButton = Gen2LauncherButton.create(
		_palette, action, Gen2LauncherButton.Variant.DANGER if destroys
			else Gen2LauncherButton.Variant.PRIMARY
	)
	confirm.pressed.connect(func() -> void:
		sheet.close()
		handler.call()
	)
	sheet.add_action(confirm)
	sheet.open(self)


func _delete_selected_slot() -> void:
	if _data == null or not Gen2SaveStore.delete_slot(_data.id, _data.sha1, _selected_slot):
		_set_status(&"error", "The slot was not deleted.", "Nothing was removed.")
		return
	_set_status(&"info", "Deleted slot %d." % (_selected_slot + 1), "")
	_selected_slot = -1
	GameRuntime.reload_selected_save()
	_refresh()


## What an exported slot is called: the cartridge, the slot and the label the
## player gave it, with anything a file system might refuse taken out.
func export_file_name() -> String:
	var parts := PackedStringArray()
	if _data != null:
		parts.append(String(_data.id))
	parts.append("slot-%d" % (_selected_slot + 1))
	var label: String = String(_row_for(_selected_slot).get("label", "")).strip_edges()
	if not label.is_empty():
		parts.append(label)
	return "%s.json" % "-".join(parts).to_lower().replace(" ", "-").validate_filename()


func _export_selected_slot(path: String) -> void:
	var result: Dictionary = Gen2SaveStore.export_slot(
		_data.id, _data.sha1, _selected_slot, path
	)
	if not result["ok"]:
		_set_status(&"error", "The save was not exported.", String(result["message"]))
		return
	_set_status(&"success", "Exported slot %d." % (_selected_slot + 1), path)


func _on_export_handed_off(destination: String) -> void:
	if destination.is_empty():
		_set_status(&"error", "The save was not exported.", "No place to save it was chosen.")
		return
	_set_status(&"success", _status_title, destination)


func _import_slot_file(path: String) -> void:
	var result: Dictionary = Gen2SaveStore.import_slot(path, _data)
	if not result["ok"]:
		_set_status(&"error", "That save was not imported.", String(result["message"]))
		return
	_selected_slot = int(result["slot"])
	_set_status(&"success", "Imported into slot %d." % (_selected_slot + 1), path)
	_refresh()


func _open_editor() -> void:
	if _data == null or not GameRuntime.select_save_slot(_data.id, _selected_slot):
		_set_status(&"error", "The editor could not open.", "Select a readable slot first.")
		return
	get_tree().change_scene_to_file.call_deferred("res://game/save/save_editor_screen.tscn")


## The launcher names the save file and nothing else. The trainer is named in
## the game, on the cartridge's own naming screen, which the intro reaches after
## Oak's speech.
func _build_new_game_form(body: VBoxContainer) -> void:
	body.add_child(Gen2LauncherUI.muted(
		_palette, "Name this save file. Your trainer name is chosen in the game."
	))
	_name_input = LineEdit.new()
	_name_input.placeholder_text = "Slot name (optional)"
	_name_input.max_length = Gen2SaveData.MAX_LABEL
	_name_input.custom_minimum_size = Vector2(0, Gen2LauncherUI.TOUCH_TARGET)
	body.add_child(Gen2LauncherUI.caption(_palette, "Save name"))
	body.add_child(_name_input)
	if not _keeps_own_state():
		_build_challenge_field(body)
	var actions: HFlowContainer = Gen2LauncherUI.actions()
	body.add_child(actions)
	_start = _action("Start game", Gen2LauncherButton.Variant.PRIMARY, &"check", _create_from_form)
	actions.add_child(_start)
	actions.add_child(_action("Import .sav", Gen2LauncherButton.Variant.NEUTRAL, &"", _request_import))
	actions.add_child(_action("Cancel", Gen2LauncherButton.Variant.NEUTRAL, &"", cancel_new_game))


## The one choice this screen makes that the game itself cannot take back. It is
## here rather than in Settings because it belongs to the run: a Nuzlocke that
## could be switched off after a death would not be one.
func _build_challenge_field(body: VBoxContainer) -> void:
	var titles: Array = []
	for challenge: StringName in Gen2Rules.CHALLENGES:
		titles.append(Gen2Rules.challenge_title(challenge))
	var detail: Label = Gen2LauncherUI.muted(_palette, "")
	var generation: int = _data.generation if _data != null else RomRegistry.GEN2
	body.add_child(Gen2LauncherUI.choice(
		_palette, &"sparkle", "Mode", titles,
		maxi(Gen2Rules.CHALLENGES.find(_new_game_challenge), 0),
		func(index: int) -> void:
			_new_game_challenge = Gen2Rules.CHALLENGES[index]
			detail.text = Gen2Rules.challenge_detail(_new_game_challenge, generation)
	))
	detail.text = Gen2Rules.challenge_detail(_new_game_challenge, generation)
	body.add_child(detail)
	body.add_child(Gen2LauncherUI.muted(
		_palette, "This is fixed once the game starts and cannot be changed later."
	))


## What the run is played under, as the launcher spells it. A slot written
## before the challenge existed has no rules block and reads as the cartridge's
## own game, which is what it was.
func _challenge_title(save: Gen2SaveData) -> String:
	return Gen2Rules.challenge_title(
		save.run_rules.challenge if save.run_rules != null else Gen2Rules.CHALLENGE_VANILLA
	)


func _add_nuzlocke_summary(body: VBoxContainer, save: Gen2SaveData) -> void:
	if save.run_rules == null or not save.run_rules.is_nuzlocke():
		return
	var areas: Variant = save.nuzlocke.get("areas", {})
	var graveyard: Variant = save.nuzlocke.get("graveyard", [])
	var area_count: int = (areas as Dictionary).size() if areas is Dictionary else 0
	var lost: Array = graveyard as Array if graveyard is Array else []
	body.add_child(Gen2LauncherUI.caption(_palette, "Nuzlocke"))
	if Gen2Nuzlocke.run_over(save.nuzlocke):
		var verdict: Label = Gen2LauncherUI.body(
			_palette, "This run is over. %d area%s met, %d lost." % [
				area_count, "" if area_count == 1 else "s", lost.size(),
			]
		)
		verdict.add_theme_color_override("font_color", _palette.error)
		body.add_child(verdict)
	else:
		body.add_child(Gen2LauncherUI.muted(
			_palette, "%d area%s met, %d lost." % [
				area_count, "" if area_count == 1 else "s", lost.size(),
			]
		))
	if lost.is_empty():
		return
	var names: PackedStringArray = PackedStringArray()
	for entry: Variant in lost:
		if entry is Dictionary:
			names.append("%s Lv.%d" % [
				Gen2Nuzlocke.grave_name(_data, entry as Dictionary),
				int((entry as Dictionary).get("level", 1)),
			])
	body.add_child(Gen2LauncherUI.muted(_palette, ", ".join(names)))


func _add_state_summary(body: VBoxContainer, save: Gen2SaveData) -> void:
	if RomRegistry.is_ds(_data.generation):
		var heading: String = "%d badges  ·  %s" % [Gen4State.from_dict(save.gen4).badge_count(), String(_data.world_map_header(0, int(save.gen4["place"]["map"])).get("name", ""))]
		body.add_child(Gen2LauncherUI.muted(_palette, heading))
	var names: Array = (save.gen4 if RomRegistry.is_ds(_data.generation) else save.gen3["events"] as Dictionary).get("party", []).map(func(mon: Dictionary) -> String:
		return "Egg" if bool(mon["egg"]) else "%s Lv.%d" % [mon["nickname"], int(mon["level"])])
	body.add_child(Gen2LauncherUI.muted(_palette, "No Pokémon yet" if names.is_empty() else ", ".join(names)))


func _add_party_summary(body: VBoxContainer, save: Gen2SaveData) -> void:
	body.add_child(Gen2LauncherUI.caption(_palette, "Party"))
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", Gen2LauncherUI.GAP_SM)
	grid.add_theme_constant_override("v_separation", Gen2LauncherUI.GAP_SM)
	body.add_child(grid)
	for index: int in save.party.size():
		var mon: Gen2SaveMon = save.party[index]
		var cell: Gen2LauncherCard = Gen2LauncherCard.well(
			_palette, Gen2LauncherTheme.RADIUS_SM, 12
		)
		cell.custom_minimum_size = Vector2(196, 0)
		grid.add_child(cell)
		var column: VBoxContainer = Gen2LauncherUI.column(1)
		cell.add_child(column)
		var battle_mon: Gen2BattleMon = Gen2SaveBattleAdapter.to_battle_mon(_data, mon)
		column.add_child(Gen2LauncherUI.body(_palette, Gen2SaveMon.display_name(mon, _data)))
		column.add_child(Gen2LauncherUI.muted(_palette, "Lv.%d   HP %d/%d   %s" % [
			mon.level, mon.hp, battle_mon.max_hp(), _status_name(mon.status)
		]))
	if save.party.is_empty():
		grid.add_child(Gen2LauncherUI.tag(_palette, "No Pokémon yet"))


func _request_new_game() -> void:
	if _slot_exists():
		_pending_replace_action = &"new_game"
		_pending_import_path = ""
		_confirm(
			"Replace slot %d?" % (_selected_slot + 1),
			"The save in it is overwritten by a new game.",
			"Replace",
			_on_replace_confirmed,
			true,
		)
		return
	open_new_game()


func _request_import() -> void:
	_file_dialog.show_picker(Vector2i(900, 600))


func _on_file_selected(path: String) -> void:
	if _slot_exists():
		_pending_replace_action = &"import"
		_pending_import_path = path
		_confirm(
			"Replace slot %d?" % (_selected_slot + 1),
			"The save in it is overwritten by this cartridge save.",
			"Replace",
			_on_replace_confirmed,
			true,
		)
		return
	import_sav_path(path)


func _on_replace_confirmed() -> void:
	var action: StringName = _pending_replace_action
	var path: String = _pending_import_path
	_pending_replace_action = &""
	_pending_import_path = ""
	if action == &"new_game":
		open_new_game()
	elif action == &"import":
		import_sav_path(path)


func _create_from_form() -> void:
	# The field belongs to a details pane that is rebuilt whole, so the reference
	# outlives the node it points at.
	if is_instance_valid(_name_input):
		create_new_game(_name_input.text, _new_game_challenge)


## Closes the new-game form, leaving the slot it was opened on selected.
func cancel_new_game() -> void:
	_new_game_visible = false
	_refresh_details()


func _request_migration() -> void: # MIGRATE FROM: any Generation 3 slot may stand in for the Game Boy Advance's cartridge.
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.create(_palette, "Migrate Pokémon from")
	var found: bool = false
	for id: StringName in RomRegistry.ids_of_generation(RomRegistry.GEN3):
		var from: GameData = GameData.open(id)
		for row: Dictionary in Gen2SaveStore.slots_for(id, from.sha1, from) if from != null else []:
			if not bool(row["valid"]):
				continue
			found = true
			var name: String = "%s: slot %d, %s" % [RomRegistry.title_for(id), int(row["slot"]) + 1, String(row["label"]) if String(row["label"]) != "" else String(row["player_name"])]
			sheet.body().add_child(_action(name, Gen2LauncherButton.Variant.ROW, &"", func() -> void:
				sheet.close()
				migrate_from(id, int(row["slot"]))))
	if found:
		sheet.open(self)
	else:
		sheet.free()
		_set_status(&"error", "Nobody can migrate.", "There is no Generation 3 save to take Pokémon from.")


func _request_lower_slot() -> void: # What a Game Boy Advance cartridge in the DS does to Sinnoh's wild Pokémon.
	var sheet: Gen2LauncherSheet = Gen2LauncherSheet.create(_palette, "Game Boy Advance slot")
	var now: StringName = StringName(str(_load_selected_save().gen4["extra"].get("gba", "")))
	var games: Array[StringName] = RomRegistry.ids_of_generation(RomRegistry.GEN3).filter(func(id: StringName) -> bool: return GameData.open(id) != null)
	for id: StringName in [&""] + games:
		var title: String = "Nothing" if id == &"" else RomRegistry.title_for(id)
		sheet.body().add_child(_action(title, Gen2LauncherButton.Variant.ROW, &"check" if id == now else &"", func() -> void:
			sheet.close()
			put_in_lower_slot(id)))
	sheet.open(self)


func put_in_lower_slot(game_id: StringName) -> void:
	var save: Gen2SaveData = _load_selected_save()
	save.gen4["extra"]["gba"] = String(game_id)
	Gen2SaveStore.save(save, _data)
	GameRuntime.reload_selected_save()
	_set_status(&"success", "Game Boy Advance slot", "%s is in it." % ("Nothing" if game_id == &"" else RomRegistry.title_for(game_id)))


func receive_card(path: String) -> void: # The file stands for what a cartridge got over the air; a mart's delivery man has the gift.
	var save: Gen2SaveData = _load_selected_save()
	if save == null:
		return
	var gifts: RefCounted = Gen4Code.of(&"gen4/gen4_gifts").new(_data, save.gen4["extra"])
	var refusal: int = gifts.receive(FileAccess.get_file_as_bytes(path), floori(Time.get_unix_time_from_system() - Gen4Migration.EPOCH) / Gen4Migration.DAY)
	if gifts.REFUSALS.has(refusal):
		_set_status(&"error", "No gift was received.", gifts.REFUSALS[refusal])
		return
	gifts.keep(save.gen4["extra"])
	Gen2SaveStore.save(save, _data)
	GameRuntime.reload_selected_save()
	_set_status(&"success", "A gift was received.", "The delivery man in any Poké Mart has it.")


func migrate_from(game_id: StringName, slot: int) -> void:
	Gen2GameRuntime.instance().pending_migration = {"game": game_id, "slot": slot}
	_continue_selected()


func _enter(scene: String, flashes: bool = false) -> void: ## Leaves for [param scene], after what is left of its loading.
	ResourceLoader.load_threaded_request(scene)
	_next_scene = scene
	_next_flashes = flashes
	set_process(true)


func _follow_loading() -> void:
	if ResourceLoader.load_threaded_get_status(_next_scene) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if _status_title != LOADING:
			_set_status(&"busy", LOADING, "")
		return
	if _data != null and RomRegistry.is_ds(_data.generation) and _rehearses():
		return
	set_process(false)
	if _next_flashes:
		await _shell.flash(false)
	get_tree().change_scene_to_packed.call_deferred(ResourceLoader.load_threaded_get(_next_scene))


func _rehearses() -> bool: ## The 3D programs of a DS game are compiled here, where a wait is expected.
	if _to_rehearse < 0:
		_rehearsal = Gen4Code.part(&"rehearsal", _data.generation).for_game(_data.id, not _next_flashes)
		_to_rehearse = _rehearsal.left() if _rehearsal != null else 0
		if _rehearsal != null:
			_set_status(&"busy", LOADING, "")
			add_child(_rehearsal)
	if _rehearsal == null or not _rehearsal.goes_on():
		return false
	_shell.toast().set_progress(true, 100.0 * (_to_rehearse - _rehearsal.left()) / _to_rehearse)
	return true


func _continue_selected() -> void:
	if not _next_scene.is_empty():
		return
	var save: Gen2SaveData = _load_selected_save()
	if _data == null or save == null:
		return
	## The same refusal the missing button expresses, at the seam a test or a
	## driver reaches: a finished Nuzlocke is never opened again.
	if Gen2Nuzlocke.run_over(save.nuzlocke):
		_set_status(&"error", "This run is over.", "A Nuzlocke that wiped cannot be continued.")
		return
	if not GameRuntime.select_save_slot(_data.id, _selected_slot):
		_set_status(
			&"error",
			"Could not select save slot.",
			"The selected cartridge is not in the registry.",
		)
		return
	Gen2LauncherAudio.play(&"power")
	_enter(SCENES.get(_data.generation, WORLD), true)


## `MainMenu_MysteryGift`: `UpdateTime`, the day countdown, and then the
## screen. The partner is the first other occupied slot of the same cartridge,
## which is `IR_SENDER`'s Game Boy here; no other slot is nobody in the window,
## and the exchange times out the way the routine does with one console.
func _open_mystery_gift() -> void:
	var save: Gen2SaveData = _load_selected_save()
	if _data == null or save == null or _mystery_gift != null:
		return
	var random := RandomNumberGenerator.new()
	var host := Gen2MysteryGiftScreen.new()
	host.set_context(
		_data, save, _mystery_gift_transport(save, random),
		_mystery_gift_dex_caught(save), _mystery_gift_day(save), random
	)
	host.closed.connect(_close_mystery_gift.bind(save))
	_mystery_gift = host
	_mystery_gift_hardware = Gen2Screen.host_for(self, _mystery_gift_hardware)
	_mystery_gift_hardware.display(host)
	set_process(true)


## The other slot's own block, staged the moment the window opens: the roll is
## that save's rather than this one's, which is what makes the item it offers
## its own.
func _mystery_gift_transport(
	save: Gen2SaveData, random: RandomNumberGenerator
) -> Gen2MysteryGiftTransport:
	for slot: int in Gen2SaveStore.occupied_slots(_data.id, _data.sha1):
		if slot == save.slot:
			continue
		var loaded: Dictionary = Gen2SaveStore.load_result(
			_data.id, _data.sha1, slot, _data
		)
		if not bool(loaded.get("ok", false)):
			continue
		var peer: Gen2SaveData = loaded["save"] as Gen2SaveData
		return Gen2MysteryGiftTransport.to_save(
			peer, _mystery_gift_dex_caught(peer), random
		)
	return Gen2MysteryGiftTransport.new()


## `wCurDay` as the RTC has it now: the slot's own, moved on by the real time
## since it was written. One with no world yet is day zero, where a game starts.
func _mystery_gift_day(save: Gen2SaveData) -> int:
	var world: Gen2WorldSnapshot = save.world
	if world == null:
		return 0
	return int(Gen2WorldClock.catch_up(
		world.world_day, world.world_hour, world.world_minute, world.world_clock_stamp,
		-1.0, world.world_cur_day,
	)["cur_day"])


## `CountSetBits` over `wPokedexCaught`, which is what a partner's block carries
## and nothing here reads back. A slot with no world has caught nothing.
func _mystery_gift_dex_caught(save: Gen2SaveData) -> int:
	if save.world == null or save.world.world_state == null:
		return 0
	return save.world.world_state.caught_count()


func _close_mystery_gift(save: Gen2SaveData) -> void:
	var host: Gen2MysteryGiftScreen = _mystery_gift
	_mystery_gift = null
	if host != null:
		Gen2Screen.drop(host)
	set_process(false)
	## The section is the file's, so a gift that arrived is written back before
	## the screen is forgotten.
	Gen2SaveStore.save(save, _data)
	_refresh()


func _process(delta: float) -> void:
	if not _next_scene.is_empty():
		_follow_loading()
	if _mystery_gift == null:
		return
	for _frame: int in _mystery_gift_clock.tick(delta):
		_mystery_gift.advance_frame()


func _unhandled_input(event: InputEvent) -> void:
	if _mystery_gift == null:
		return
	var button: int = PokeButton.pressed_in(event)
	if button == PokeButton.NONE:
		return
	get_viewport().set_input_as_handled()
	_mystery_gift.handle_button(button)


func _open_party() -> void:
	if _data == null or _load_selected_save() == null:
		return
	if not GameRuntime.select_save_slot(_data.id, _selected_slot):
		_set_status(
			&"error",
			"Could not select save slot.",
			"The selected cartridge is not in the registry.",
		)
		return
	get_tree().change_scene_to_file.call_deferred("res://game/save/party_screen.tscn")


func _on_back_requested() -> void:
	for node: Node in find_children("", "Gen2LauncherFilePicker", true, false):
		var picker := node as Gen2LauncherFilePicker
		if picker.visible:
			picker.hide()
			return
	var sheets: Array[Node] = find_children("", "Gen2LauncherSheet", true, false)
	if not sheets.is_empty():
		(sheets[sheets.size() - 1] as Gen2LauncherSheet).close()
		return
	if _new_game_visible:
		cancel_new_game()
		return
	_back_to_launcher()


## The same transition the launcher opened this screen with, walked the other
## way: both ends carry a shell, so the sheet is handed over the scene change.
func _back_to_launcher() -> void:
	await _shell.flash()
	get_tree().change_scene_to_file.call_deferred("res://game/main/main.tscn")


## The listed row for a slot number, or an empty dictionary when that slot has
## no save. [member _slots] holds only occupied slots, so this is a search
## rather than an index.
func _row_for(slot: int) -> Dictionary:
	if slot < 0:
		return {}
	for row: Dictionary in _slots:
		if int(row["slot"]) == slot:
			return row
	return {}


func _load_selected_save() -> Gen2SaveData:
	var row: Dictionary = _row_for(_selected_slot)
	if _data == null or row.is_empty() or not row["valid"]:
		return null
	var result: Dictionary = Gen2SaveStore.load_result(_data.id, _data.sha1, _selected_slot, _data)
	return result["save"] if result["ok"] else null


func _slot_exists() -> bool:
	var row: Dictionary = _row_for(_selected_slot)
	return not row.is_empty() and bool(row["exists"])


func _slot_state(row: Dictionary) -> String:
	if not row["exists"]:
		return "Empty"
	if not row["valid"]:
		return "Unreadable"
	return "Run over" if bool(row.get("run_over", false)) else "Ready"


func _slot_message(row: Dictionary) -> String:
	if not row["exists"]:
		return "No player data in this slot."
	if not row["valid"]:
		return String(row["message"])
	if bool(row.get("run_over", false)):
		return "This Nuzlocke ended."
	return String(row["player_name"])


func _slot_state_color(row: Dictionary) -> Color:
	if not row["exists"]:
		return _palette.muted
	if not row["valid"] or bool(row.get("run_over", false)):
		return _palette.error
	return _palette.success


func _status_name(status: int) -> String:
	var status_name: StringName = Gen2Status.name_of(status)
	return "OK" if status_name.is_empty() else String(status_name).to_upper()


func _set_status(kind: StringName, title: String, detail: String) -> void:
	_status_title = title
	_status_detail = detail
	if kind == &"error":
		Gen2LauncherAudio.play(&"error")
	if _shell != null:
		_shell.toast().show_message(kind, title, detail)


## A reset lands here: nothing is behind the chord left to reset.
func claim_soft_reset() -> bool:
	return true
