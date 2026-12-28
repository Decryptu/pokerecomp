class_name Gen2ModHost
extends RefCounted

## What a mod is allowed to change, and the only way it gets to change it. A mod
## never touches scene nodes or engine internals: it is handed this host,
## registers what it provides, and is done, reaching only cartridge content
## through [GameData] and live world state through [Gen2WorldAPI].
## Both renderers are replaceable this way, neither requiring 2D, which is why
## the contract is a factory and [method select_view] swaps between them. Mods are
## interpreted GDScript, iOS forbidding JIT and runtime native loading.

## Where installed mods live. Under user:// because a mod is not part of the
## build and must survive an update of it.
const ROOT: String = "user://mods"

## What a `register` asked about its target. See [method retarget_if_same_mod_set].
const READ_GAME: int = 1
const READ_GENERATION: int = 2

## The methods a world renderer has to provide. A registration that is missing
## one is refused at registration, where the mod's name is still in hand, rather
## than failing on the first frame it is asked to draw.
const WORLD_RENDERER_METHODS: Array[String] = [
	"set_world", "set_time_of_day", "refresh", "refresh_animation",
]
const BATTLE_RENDERER_METHODS: Array[String] = [
	"set_battle_data", "set_view", "refresh",
]
## Optional: a renderer answering false gets the screen's rectangle at window
## resolution rather than the 160x144 viewport, which is what a 3D or HD one needs.
const RENDERER_SURFACE_METHOD: String = "uses_hardware_viewport"
## Optional. Called with the native layer's size in window pixels when it is
## created and whenever the window changes it. Only reached by a renderer that
## asked for the native layer. Shared by both renderer kinds.
const RENDERER_RESIZE_METHOD: String = "set_native_size"
## Optional, world renderers only. Called with the screen's [Gen2WorldEffects] when
## the renderer is built. It holds the sprites the engine draws over the map rather
## than as objects, and `offset()`, the earthquake's scroll, which is the
## background's and moves no sprite. A renderer that draws its own effects can ignore it.
const RENDERER_EFFECTS_METHOD: String = "set_effects"
## Optional, world renderers only. Called with the screen's [Gen2WorldActors]
## when the renderer is built. It holds the sprites registered mods put in the
## world, already resolved to the same [Gen2WorldSprite] the map's own objects
## are drawn from, so a renderer draws them with its objects or ignores them.
const RENDERER_ACTORS_METHOD: String = "set_actors"
## Optional, world renderers only. Called with the screen's [Gen2WorldEncounters]
## when the renderer is built. The population itself is drawn through
## [constant RENDERER_ACTORS_METHOD]; what is only here is the shiny pulse, which
## is battle-animation OAM over the map and which a renderer may ignore.
const RENDERER_ENCOUNTERS_METHOD: String = "set_encounters"
## Optional, world renderers only. Called with the screen's [Gen2WorldDrawList]
## when the renderer is built: every sprite the built-in view draws, resolved,
## and the background edits under them. The three above are its sources.
const RENDERER_DRAW_LIST_METHOD: String = "set_draw_list"
## Optional, world renderers only. Read with [constant RENDERER_DRAW_LIST_METHOD]:
## the hardware pixels past the drawn surface the list carries connected rows to.
const RENDERER_DRAW_REACH_METHOD: String = "draw_reach_pixels"
## Optional, world renderers only. Called with one step of a map fade: the palette
## order `DmgToCgbTimePals` applies to every palette on screen, and `FillWhiteBGColor`
## beside it on the way out. The host spends the fade's frames either way, so a
## renderer that ignores this cuts to the new map when the cartridge is at its whitest.
const RENDERER_FADE_METHOD: String = "set_fade"
## Optional, battle renderers only. Called with a [Gen2BattleWorldContext] once
## per battle, before the first [code]set_view[/code], saying where the fight is
## happening: a renderer staging it on the map needs that and one drawing the
## white field ignores it. A battle started outside the world passes null.
const RENDERER_WORLD_CONTEXT_METHOD: String = "set_world_context"
## Optional, world renderers only. Offered every input event the world screen did
## not use, so a renderer can own camera pitch or first person; answering true
## consumes the event. The screen decides first, so a renderer can never take a
## movement or interaction key. Implement this rather than [method Node._input]
## or [method Node._unhandled_input], which race the gameplay keys instead.
const RENDERER_INPUT_METHOD: String = "handle_world_input"
## Optional, battle renderers only. The same seam on the battle side: every event
## [Gen2BattleScreen] did not claim, so a renderer composing its own shot can let
## someone steer it. Answering true consumes the event.
## A [PokeButton] never arrives here, on either side: the screen routes each to its
## owner first (a text box, the forget-move list, ball selection), so what is left
## is pointer and stick motion the screen has no opinion about.
const RENDERER_BATTLE_INPUT_METHOD: String = "handle_battle_input"
## Optional, both renderer kinds. How opaque the screen draws the field of its own
## text box while this renderer is on the native layer, from 0 to 1. The frame's
## lines and the glyphs stay opaque. Only honoured for a renderer that answered
## [constant RENDERER_SURFACE_METHOD] false: one drawing in hardware pixels paints
## the background the box sits on, so a hole would show the window behind it.
const RENDERER_INTERFACE_OPACITY_METHOD: String = "interface_opacity"
## Optional, both renderer kinds. Called with the rectangle the screen's text box
## covers, in hardware pixels, whenever it changes, and with an empty rectangle
## when no box is on screen. A renderer composing around the box reads this
## instead of assuming the standard twenty by six at row twelve.
const RENDERER_TEXT_BOX_METHOD: String = "set_text_box_rect"
## Optional, both renderer kinds. Called when a screen laid out in 160x144 takes
## the picture over the view, and again when it gives it back. A renderer drawing
## in hardware pixels needs nothing; a native-layer one is deliberately not
## covered, the mask cropping a view that already filled the surface, so this is
## how it closes its own surround. `DoBattleTransition` is the case it exists
## for: the wedge closing over a filled window is a shape only that view draws.
const RENDERER_INTERFACE_MASK_METHOD: String = "set_interface_masked"
## Optional, both renderer kinds, and only meaningful on the native layer. Called
## beside [constant RENDERER_RESIZE_METHOD] with the cartridge's own 160x144 screen
## expressed in that layer's pixels. Every hardware-pixel number a renderer is
## handed (the text box's rectangle, first) has to land inside the surface it draws
## on. Framed, that mapping was the surface itself, a whole multiple of 160x144; a
## surface filling the window is not, so this is where the screen is.
const RENDERER_SCREEN_RECT_METHOD: String = "set_screen_rect"
const RENDERER_TONE_METHOD: String = "set_tone" # Optional, Generation 3 only: what a fade and the weather make of every colour, `set_tone(gain: Vector3, lift: Vector3)`.
## The id of the built-in 2D renderer, which is always registered for both
## renderer kinds.
const BUILT_IN_RENDERER: StringName = &"gen2"

## The menus a mod may append an entry to. The cartridge's own entries are not
## registered here: they live in Gen2WorldStartMenu and Gen2WorldPack, which
## build their source list first and then append whatever is registered, so a
## mod can only add and never reorder or remove what the game shipped.
const MENU_START: StringName = &"start_menu"
const MENU_PACK_POCKET: StringName = &"pack_pocket"
const MENU_MART: StringName = &"mart"
const MENU_IDS: Array[StringName] = [MENU_START, MENU_PACK_POCKET, MENU_MART]

## What a start-menu entry may ask the HOST to do, instead of a Callable of its
## own. A mod never receives a screen, so a row that has to open one names the
## opening rather than performing it, and the host applies its own gate on top.
const START_ACTION_OPEN_BILLS_PC: StringName = &"OPEN_BILLS_PC"
const START_ACTION_OPEN_PC: StringName = &"OPEN_PC"
## Opens the registering mod's own [method register_page], which is the one
## screen a mod may put behind a start-menu row.
const START_ACTION_OPEN_MOD_PAGE: StringName = &"OPEN_MOD_PAGE"
const START_ACTIONS: Array[StringName] = [
	START_ACTION_OPEN_BILLS_PC, START_ACTION_OPEN_PC, START_ACTION_OPEN_MOD_PAGE,
]

## The event channels a mod may watch. Both carry the typed dictionaries the
## engine already produces, published where the screen reads them, so a
## subscriber sees exactly the events a player sees and in the same order.
const CHANNEL_WORLD: StringName = &"world"
const CHANNEL_BATTLE: StringName = &"battle"
const CHANNELS: Array[StringName] = [CHANNEL_WORLD, CHANNEL_BATTLE]
## The methods each object registration is checked for. A renderer's are above;
## an actor's and a visible-encounter provider's live on the class that drives
## them. These have no driver class of their own.
const FIELD_MOVE_SOURCE_METHODS: Array[String] = ["allows_field_move"]
const REPEL_PROVIDER_METHODS: Array[String] = ["repel_to_use"]
const CATCH_EXPERIENCE_METHODS: Array[String] = ["awards_catch_experience"]
const BATTLE_INFO_METHODS: Array[String] = ["annotate_battle"]
const SHINY_ROLLS_METHODS: Array[String] = ["shiny_rolls"]
const ROAM_CHANCE_METHODS: Array[String] = ["roam_encounter_chance"]
const WILD_SUBSTITUTE_METHODS: Array[String] = ["substitute_wild"]
const BATTLE_TAKEOVER_METHODS: Array[String] = ["takes_battle", "create_battle"]
## Beside a `finished(result)` signal: the world drives it as it drives its own battle.
const BATTLE_TAKEOVER_NODE_METHODS: Array[String] = ["start", "advance_frame", "handle_button"]
const RUN_BUTTON_METHODS: Array[String] = ["runs_while_held"]
const EXPERIENCE_SCALE_METHODS: Array[String] = ["experience_scale"]
const EXPERIENCE_BYSTANDER_METHODS: Array[String] = ["experience_bystander_share"]

const MAX_BYSTANDER_SHARE: float = 1.0

## A scale is a mod's number and the range is the host's, as with the rolls above.
const MIN_EXPERIENCE_SCALE: float = 0.1
const MAX_EXPERIENCE_SCALE: float = 10.0

## The most DV words the host will draw for one wild, whatever a provider asks
## for. A roll is cheap, but the count is a mod's number and the ceiling is the
## host's: the odds are 1 in 8192 a word, so this is already a shiny about one
## wild in eight.
const MAX_SHINY_ROLLS: int = 1024

## Pocket type numbers 1 to 4 are the cartridge's ITEM, KEY_ITEM, BALL and TM_HM,
## so a registered pocket has to claim a number above them, the same reservation
## [constant Gen2ContentOverlay.FIRST_MOD_NUMBER] makes for content.
const FIRST_MOD_POCKET: int = 5

## The three shapes a registered setting can take: a ladder of values the player
## steps along, a whole number in a range, and a button that does something the
## moment it is pressed. A button stores nothing, having no value to keep.
## A number is not a ladder with every rung written out: a randomizer's seed has
## ten thousand, and four one-digit ladders spend four menu rows on one field.
const OPTION_LADDER: StringName = &"ladder"
const OPTION_NUMBER: StringName = &"number"
const OPTION_BUTTON: StringName = &"button"
const OPTION_KINDS: Array[StringName] = [OPTION_LADDER, OPTION_NUMBER, OPTION_BUTTON]

## Emitted when a registered option's value changes, whichever surface changed
## it. A mod that has to rebuild something on a change connects to this rather
## than reading its options every frame.
signal option_changed(id: StringName, key: StringName, value: Variant)
## Emitted when one of a mod's own registered actions is pressed or released,
## whichever device produced it. See [method register_action].
signal action_changed(id: StringName, key: StringName, pressed: bool)
## Emitted whenever [method select_view] changes the view, whichever surface
## chose it. A live screen rebuilds what it is drawing with on this, which is
## what makes one switch of one host state reach the world, the battle and the
## key that cycles them; nothing a mod registered changes.
signal view_changed(id: StringName)
## Emitted when a field of [method progress] moves, at most once a world pass and
## only where a field actually changed. A mod that awards something on a badge
## being won connects to this; one that has to answer for a save it was installed
## onto reads [method progress_for] in its own `save_activated` instead.
signal progress_changed(progress: Dictionary)

static var _instance: Gen2ModHost = null
## Which mod packs this process has mounted. Static because a resource pack
## cannot be unmounted, so a host rebuilt by [method reset] inherits whatever the
## last one mounted whether it tracks it or not.
static var _mounted_packs: Dictionary = {}

var _manifests: Dictionary = {}
## Every mod directory [method discover] saw, refused manifests included.
var _present: Dictionary = {}
var _loaded: Dictionary = {}
## Mod id to the entry object `register` was called on, held so it survives the
## load. See [method load_mod].
var _entries: Dictionary = {}
## The cartridge being played, which is what a mod's `games` declaration is
## checked against. Empty until one is chosen, and an empty target restricts
## nothing: the launcher runs before Play is pressed.
var _target_game: StringName = &""
## Mod id to the [constant READ_GAME] and [constant READ_GENERATION] bits its
## `register` read. See [method retarget_if_same_mod_set].
var _target_reads: Dictionary = {}
var _registering: StringName = &""
var _options: Dictionary = {}
var _actions: Dictionary = {}
var _world_renderers: Dictionary = {}
## Mod id to the world actor it registered. Held for as long as the mod is
## loaded, the way its entry object is: an actor carries the mod's own state
## between frames. See [method register_world_actor].
var _world_actors: Dictionary = {}
## Cells a mod asked the host to pick a hidden item up from. See
## [method request_hidden_item].
var _hidden_item_requests: Array[Vector2i] = []
## `{item, quantity}` a mod asked the host to hand over. See
## [method request_item_gift].
var _item_gift_requests: Array[Dictionary] = []
## `{id, text}` a mod asked the battle to print. See
## [method request_battle_message].
var _battle_message_requests: Array[Dictionary] = []
## [method request_notice]'s queue, spent one per free world frame.
var _notice_requests: Array[Dictionary] = []
## Whether a battle screen is up and printing lines. See
## [method set_battle_messages_open].
var _battle_messages_open: bool = false
var _inventory_source: Callable = Callable()
## Where [method progress] reads the live run from, and the last reading
## [method refresh_progress] compared against.
var _progress_source: Callable = Callable()
var _progress: Dictionary = {}
var _party_source: Callable = Callable()
## The open map's `{cell, item, flag, taken}` rows, for the ask that collapses.
## See [method set_hidden_items_source].
var _hidden_items_source: Callable = Callable()
## Mod id to the visible-encounter provider it registered, held the way an actor
## is. See [method register_visible_encounters].
var _visible_encounters: Dictionary = {}
## Mod id to the provider it registered, each held the way an actor is: the
## registration is the whole contract and the host drives what it was handed.
var _field_move_sources: Dictionary = {}
var _repel_renewals: Dictionary = {}
var _catch_experience: Dictionary = {}
var _battle_info: Dictionary = {}
var _shiny_rolls: Dictionary = {}
var _roam_chances: Dictionary = {}
var _wild_substitutes: Dictionary = {}
var _battle_takeovers: Dictionary = {}
## Roamer and GS Ball asks, `{id, kind, ...}`, spent on an idle world frame.
var _world_requests: Array[Dictionary] = []
var _roamers_source: Callable = Callable()
var _run_buttons: Dictionary = {}
var _experience_scales: Dictionary = {}
## The one BYSTANDER SHARE policy, exclusive for [member _event_mutators]' reason.
var _experience_bystanders: Dictionary = {}
var _battle_renderers: Dictionary = {}
## The one id the player's view is chosen by, read from [Gen2ModState] when the
## host is built and written back whenever it changes. It is a bare id and may
## name a mod that is not installed, not enabled, or that registered only one of
## the two renderer kinds; that is answered where a renderer is asked for rather
## than by refusing it here, so an uninstalled mod costs the player nothing.
var _selected_view: StringName = BUILT_IN_RENDERER
var _menu_entries: Dictionary = {}
## The rows mods add to a party member's own submenu, in registration order. See
## [method register_party_member_menu].
var _party_member_entries: Array = []
## `{kind, build}` per registered stats-screen page, in registration order. See
## [method register_stats_page].
var _stats_pages: Array = []
## [method register_page]'s one page per mod, by the id that registered it.
var _pages: Dictionary = {}
## `{manifest, provider}` per mod told which save is being played, in
## registration order. See [method register_save_lifecycle].
var _save_providers: Array = []
var _subscribers: Dictionary = {}
## One presentation-event mutator per channel. Mutation is exclusive because
## composing two rewrites in load order would make the result depend on which
## mod happened to load first.
var _event_mutators: Dictionary = {}
var _failures: Array = []
## Which battle-annotation refusals have already reached [member _failures].
## `battle_info_placements` runs once a frame off a snapshot, so without this
## one bad placement would append sixty entries a second.
var _battle_info_reported: Dictionary = {}


## The shared host. Created with the built-in renderers already registered, so a
## caller that never loads a mod still goes through the same boundary.
static func instance() -> Gen2ModHost:
	if _instance == null:
		_instance = Gen2ModHost.new()
		## Short because the start menu's VIEW row draws a label in
		## `Gen2StartMenuPage.OPTIONS_VALUE_CELLS` cells: a longer one is cut
		## there and a player picking a view reads the cut, not the name.
		_instance.register_world_renderer(
			BUILT_IN_RENDERER, Gen2WorldRenderer, "GBC 2D"
		)
		_instance.register_battle_renderer(
			BUILT_IN_RENDERER, Gen2BattleRenderer, "GBC 2D"
		)
		## Read before any mod has registered anything, which is the only order
		## available: the id is resolved every time a renderer is asked for, so a
		## view whose mod loads later is picked up and one whose mod is gone
		## falls back without a refusal.
		_instance._selected_view = Gen2ModState.selected_view()
	return _instance


## Discards every loaded mod and returns to the built-in renderers. For tests and
## for a launcher that reloads the mod list.
static func reset() -> void:
	if _instance != null:
		_instance._release()
	_instance = null
	Gen2ContentOverlay.reset()
	Gen2TextOverlay.reset()
	Gen2MoveEffect.reset_registry()
	ModMoveScripts.reset()


## A mod's callable can hold the host that holds it; dropping the instance leaks both.
func _release() -> void:
	for sig: Dictionary in get_signal_list():
		for connection: Dictionary in get_signal_connection_list(sig["name"]):
			disconnect(sig["name"], connection["callable"])
	for property: Dictionary in get_property_list():
		if not int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var value: Variant = get(property["name"])
		if value is Dictionary or value is Array:
			value.clear()
		elif value is Callable:
			set(property["name"], Callable())


## Registers a world renderer under [param id].
## [param script] is instantiated per world, so one registration serves a map
## change, a snapshot restore and a live switch between renderers.
func register_world_renderer(
	id: StringName, script: Script, label: String = ""
) -> Dictionary:
	return _register(_world_renderers, WORLD_RENDERER_METHODS, id, script, label)


func world_renderer_ids() -> Array:
	return _world_renderers.keys()


func world_renderer_label(id: StringName) -> String:
	return _renderer_label(_world_renderers, id)


## Which world renderer the selected view resolves to. A view that registered no
## world renderer leaves the overworld on the built-in one, which is what a mod
## replacing only the battle screen wants.
func selected_world_renderer() -> StringName:
	return _selected_view if _world_renderers.has(_selected_view) else BUILT_IN_RENDERER


func create_world_renderer() -> Node:
	return _create(_world_renderers, selected_world_renderer(), Gen2WorldRenderer)


## Registers a world ACTOR under [param id]: one sprite in the overworld, drawn
## with the map's own objects. [param actor] is an object, not a script, because
## an actor is a pose, not a view: it must be a [RefCounted], never a [Node], and
## must answer [constant Gen2WorldActors.ACTOR_METHODS], a registration missing one
## being refused here where the mod's name is in hand. Two more are OPTIONAL and
## offered only to an actor that defines them. See `docs/MODS.md` for the entry shape.
func register_world_actor(id: StringName, actor: Object) -> Dictionary:
	return _register_provider(
		_world_actors, Gen2WorldActors.ACTOR_METHODS, id, actor, "actor"
	)


## Asks the world screen to pick up the hidden item at [param cell]. A REQUEST and
## never the act: taking one writes the bag, the event flag and the save, and runs
## `hiddenitem`'s own `verbosegiveitem`, none of which a mod may do. Queued rather
## than answered, so an ask inside a battle, a text box or a warp is spent when
## the world can spend it. An ask for a cell already queued, or one whose
## `CheckBGEventFlag` is set, is dropped rather than refused: the pack-full branch
## leaves the flag clear, so asking again has to stay free and correct.
func request_hidden_item(cell: Vector2i) -> void:
	if _hidden_item_requests.has(cell) or _hidden_item_taken(cell):
		return
	_hidden_item_requests.append(cell)


## Whether [param cell]'s own event flag is already set on the open map. False
## with no world open, which is the honest answer for a queue nothing can spend.
func _hidden_item_taken(cell: Vector2i) -> bool:
	if not _hidden_items_source.is_valid():
		return false
	for raw: Variant in _hidden_items_source.call() as Array:
		if raw is not Dictionary:
			continue
		var record: Dictionary = raw
		if Vector2i(record.get("cell", Vector2i.ZERO)) == cell:
			return bool(record.get("taken", false))
	return false


## Drained by [Gen2WorldScreen], once, on the frame it spends them.
func take_hidden_item_requests() -> Array[Vector2i]:
	var out: Array[Vector2i] = _hidden_item_requests
	_hidden_item_requests = []
	return out


## What a drain could not spend this frame, put back in front of anything asked
## for since, so an ask is never lost by the frame it happened to land on.
func requeue_hidden_items(cells: Array[Vector2i]) -> void:
	if cells.is_empty():
		return
	var out: Array[Vector2i] = cells.duplicate()
	## A mod may have asked again on the frame the drain emptied the queue, so
	## the merge collapses the same way an ask does.
	for cell: Vector2i in _hidden_item_requests:
		if not out.has(cell):
			out.append(cell)
	_hidden_item_requests = out


## Asks the world screen to hand [param item] over, [param quantity] of it, through
## `verbosegiveitem`'s own transaction: the bag write, the fanfare, the received
## line, the pocket line and the pack-full branch. A REQUEST and never the act, as
## [method request_hidden_item] is, and queued the same way. An item number the
## cartridge does not know is refused when the queue is spent, not here.
func request_item_gift(item: int, quantity: int = 1) -> void:
	if item <= 0 or quantity <= 0:
		return
	_item_gift_requests.append({"item": item, "quantity": quantity})


func take_item_gift_requests() -> Array[Dictionary]:
	var out: Array[Dictionary] = _item_gift_requests
	_item_gift_requests = []
	return out


## Like [method requeue_hidden_items], for item gifts.
func requeue_item_gifts(gifts: Array[Dictionary]) -> void:
	if gifts.is_empty():
		return
	_item_gift_requests = gifts + _item_gift_requests


## One line's worth of the cartridge's own font, printed in the battle's own box
## with its own pacing and its own press, after the line being shown when the
## request was made. Queued and spent in request order like the other two ask
## methods, but DROPPED where no battle is showing messages rather than held: a
## line about a moment that has passed is worse than no line. Refused rather than
## clipped past [constant Gen2TextBox.STANDARD_COLUMNS], into [method failures].
func request_battle_message(id: StringName, text: String) -> Dictionary:
	var line: String = text.strip_edges()
	if String(id).is_empty():
		return {"ok": false, "reason": &"invalid_provider"}
	if line.is_empty():
		return {"ok": false, "reason": &"empty_battle_message", "detail": String(id)}
	if not _battle_messages_open:
		return {"ok": false, "reason": &"no_battle_showing_messages", "detail": String(id)}
	var width: int = Gen2TextBox.STANDARD_COLUMNS - Gen2TextBox.TEXT_LEFT * 2
	if line.contains("\n") or Gen2Text.encode(line).size() > width:
		var refusal: Dictionary = {
			"ok": false, "reason": &"battle_message_too_long",
			"detail": "%s: %s" % [id, line], "id": id,
		}
		_failures.append(refusal)
		return refusal
	_battle_message_requests.append({"id": id, "text": line})
	return {"ok": true}


## The sounds a notice may ask for, by name, so a mod never names a raw effect
## number and never reaches one the host has not chosen to lend.
## `SFX_SHINE` ($5E) is deliberately absent: the sparkle means a shiny Pokemon
## and nothing else, and a mod firing it for something ordinary teaches a player
## to distrust it. `item` is `SFX_ITEM`, the jingle `FindItemInBallScript` plays,
## and is the default.
const NOTICE_SOUNDS: Dictionary = {
	&"item": 0x01,
	&"key_item": 0x91,
	&"get_badge": 0x9C,
	&"transaction": 0x22,
	&"none": -1,
}
const NOTICE_SOUND_DEFAULT: StringName = &"item"

## How many notices may wait at once. A queue is spent one per free world frame,
## so a mod that asked for a hundred would be drawing banners for a minute; past
## this the ask is refused and the refusal reaches [method failures] by name.
const MAX_NOTICES: int = 8


## Asks the world screen to raise a banner over the map: an icon, a title, a line
## and a sound. A REQUEST and never the act, the way [method request_hidden_item]
## is. Drawn as `PlaceMapNameSign` draws the landmark banner, and held rather than
## dropped while something else owns the world, with
## [constant Gen2WorldAPI.MAP_NAME_SIGN_PASSES] between two. `title` and `line`
## are REFUSED rather than clipped, `icon` is an actor's `sprites()` vocabulary.
func request_notice(id: StringName, notice: Dictionary) -> Dictionary:
	if String(id).is_empty():
		return {"ok": false, "reason": &"invalid_provider"}
	var title: String = String(notice.get("title", "")).strip_edges()
	var line: String = String(notice.get("line", "")).strip_edges()
	if title.is_empty() and line.is_empty():
		return refuse(id, &"empty_notice", String(id))
	for text: String in [title, line]:
		if text.contains("\n") \
			or Gen2Text.encode(text).size() > Gen2MapNameSignPage.NOTICE_COLUMNS:
			return refuse(id, &"notice_line_too_long", "%s: %s" % [id, text])
	var sound: StringName = StringName(notice.get("sound", NOTICE_SOUND_DEFAULT))
	if not NOTICE_SOUNDS.has(sound):
		return refuse(id, &"unknown_notice_sound", "%s: %s" % [id, sound])
	var icon: Variant = notice.get("icon", {})
	if icon is not Dictionary:
		return refuse(id, &"invalid_notice_icon", String(id))
	if _notice_requests.size() >= MAX_NOTICES:
		return refuse(id, &"notice_queue_full", String(id))
	_notice_requests.append({
		"id": id, "title": title, "line": line, "sound": sound,
		"icon": (icon as Dictionary).duplicate(true),
	})
	return {"ok": true}


## Records a refusal in [method failures] under the mod's id and answers it.
func refuse(id: StringName, reason: StringName, detail: String) -> Dictionary:
	var refusal: Dictionary = {
		"ok": false, "reason": reason, "detail": detail, "id": id,
	}
	_failures.append(refusal)
	return refusal


## Drained by [Gen2WorldScreen], one per frame it can spend one on. Empty when
## nothing is queued.
func take_notice_request() -> Dictionary:
	if _notice_requests.is_empty():
		return {}
	return _notice_requests.pop_front()


## The effect number a notice's sound name stands for, or -1 for silence.
static func notice_sound_index(sound: StringName) -> int:
	return int(NOTICE_SOUNDS.get(sound, -1))


## Drained by [Gen2BattleScreen], one line at a time, on the box it prints it in.
## Empty when nothing is queued.
func take_battle_message() -> Dictionary:
	if _battle_message_requests.is_empty():
		return {}
	return _battle_message_requests.pop_front()


## Set by [Gen2BattleScreen] for as long as it is in the tree. A request made
## with no battle up is dropped rather than held, and what a battle left behind
## goes with it: see [method request_battle_message].
func set_battle_messages_open(open: bool) -> void:
	_battle_messages_open = open
	if not open:
		_battle_message_requests.clear()


## Where [method inventory] reads from while a world is open, set by
## [Gen2WorldScreen] and cleared when it closes. An empty Callable is the honest
## default: the launcher and every screen that is not the world have no bag.
func set_inventory_source(source: Callable) -> void:
	_inventory_source = source


## Where [method request_hidden_item] reads the open map's own
## [method Gen2WorldAPI.hidden_items] from, set the same way and for the same
## reason: the flag behind a cell is the world's and a mod is given the copy.
func set_hidden_items_source(source: Callable) -> void:
	_hidden_items_source = source


## The live world's own `{item: quantity}`, the copy a [method register_repel_renewal]
## provider is handed, and empty when no world is open. Read only, and a copy:
## writing the bag is the host's. One narrow accessor rather than a handle on
## [Gen2WorldAPI], because a non-renderer mod is deliberately given no world at all.
func inventory() -> Dictionary:
	if not _inventory_source.is_valid():
		return {}
	var bag: Variant = _inventory_source.call()
	return (bag as Dictionary).duplicate(true) if bag is Dictionary else {}


## Where [method progress] reads the live run from, set by [Gen2WorldScreen] and
## cleared when it closes, the way [method set_inventory_source] is.
func set_progress_source(source: Callable) -> void:
	_progress_source = source
	if not source.is_valid():
		_progress = {}


## What the run being played has achieved: badges, the Hall of Fame, the dex counts,
## what is kept, money, coins, the play timer. `{}` with no world open. A copy, and
## read only: every field is state the host owns. See [Gen2ModProgress] for the
## fields and for why an absent one is absent rather than zero.
func progress() -> Dictionary:
	if not _progress_source.is_valid():
		return {}
	var reading: Variant = _progress_source.call()
	return (reading as Dictionary).duplicate(true) if reading is Dictionary else {}


func set_party_source(source: Callable) -> void:
	_party_source = source


## A copy of the live [method Gen2ModProgress.party_of], `[]` with no world open.
func party() -> Array:
	if not _party_source.is_valid():
		return []
	var rows: Variant = _party_source.call()
	return (rows as Array).duplicate(true) if rows is Array else []


## The same off a save rather than off the world, which is what a
## `save_activated` callback has: the slot has been chosen and no world exists
## yet. This is the reading that lets a mod installed onto a save already played
## award what that save has.
func progress_for(save: Gen2SaveData, data: GameData = null) -> Dictionary:
	return Gen2ModProgress.of_save(save, data)


## Re-reads the live run and emits [signal progress_changed] where a field moved.
## Called by [Gen2WorldScreen] once a world pass. Nothing is read while nothing is
## connected: walking the party and every box is the expensive half of a reading,
## and a build with no mod watching must not pay for it.
func refresh_progress() -> void:
	if not _progress_source.is_valid() or not progress_changed.has_connections():
		return
	var reading: Variant = _progress_source.call()
	var next: Dictionary = reading as Dictionary if reading is Dictionary else {}
	if not Gen2ModProgress.differs(next, _progress):
		return
	_progress = next.duplicate(true)
	progress_changed.emit(_progress.duplicate(true))


func world_actor_ids() -> Array:
	return _world_actors.keys()


## Every registered actor, in registration order, which is the order two standing
## on one row are drawn in.
func world_actors() -> Array:
	return _world_actors.values()


## Registers a VISIBLE ENCOUNTER provider under [param id]: a bounded population
## of wild Pokemon standing on the map, met by walking into one, instead of the
## roll a step takes. [param provider] is an object, not a script, as an actor is: it
## must be a [RefCounted], never a [Node], and must answer
## [constant Gen2WorldEncounters.PROVIDER_METHODS]. The provider owns its population
## and nothing else, and while one is registered a step's roll meets only a roamer.
func register_visible_encounters(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(
		_visible_encounters, Gen2WorldEncounters.PROVIDER_METHODS, id, provider
	)


## The one shape every object registration takes: an id, a [RefCounted] that is
## never a [Node], the methods the host will call on it, and one claim per id.
## [param noun] names the thing in the refusal, so an actor is refused as an
## actor and a provider as a provider.
func _register_provider(
	registry: Dictionary, methods: Array[String], id: StringName, provider: Object,
	noun: String = "provider"
) -> Dictionary:
	if String(id).is_empty() or provider == null:
		return {"ok": false, "reason": StringName("invalid_%s" % noun)}
	if provider is Node:
		return {
			"ok": false, "reason": StringName("%s_is_a_node" % noun), "detail": String(id),
		}
	var missing: Array[String] = []
	for method: String in methods:
		if not provider.has_method(method):
			missing.append(method)
	if not missing.is_empty():
		return {
			"ok": false, "reason": StringName("%s_missing_methods" % noun),
			"detail": "%s: %s" % [id, ", ".join(missing)],
		}
	if registry.has(id):
		return {
			"ok": false, "reason": StringName("duplicate_%s" % noun), "detail": String(id),
		}
	registry[id] = provider
	return {"ok": true, "id": id}


func visible_encounter_ids() -> Array:
	return _visible_encounters.keys()


func visible_encounter_providers() -> Array:
	return _visible_encounters.values()


## Registers an alternate FIELD MOVE SOURCE under [param id]: a read-only policy
## saying that an HM's own field move may be used without a party member who knows
## it. [param provider] answers [constant FIELD_MOVE_SOURCE_METHODS]'
## `allows_field_move(move)`, one question per move, and that is all a mod decides.
## Which item teaches which move, whether the badge is in hand, whether the tile in
## front allows it and everything the move then does are the host's.
func register_field_move_source(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(
		_field_move_sources, FIELD_MOVE_SOURCE_METHODS, id, provider
	)


func field_move_source_ids() -> Array:
	return _field_move_sources.keys()


## Whether any registered provider allows [param move] to come from its HM.
## Static and null-safe, as [method publish] is: every field move asks it.
static func allows_item_field_move(move: int) -> bool:
	if _instance == null:
		return false
	for provider: Object in _instance._field_move_sources.values():
		if bool(provider.call("allows_field_move", move)):
			return true
	return false


## Registers a REPEL RENEWAL provider under [param id]: `repel_to_use(context)`
## takes `{"inventory": bag, "repels": {item: steps}}` and answers the Repel to
## offer when an active one runs out, or 0. The transaction is the host's.
func register_repel_renewal(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(_repel_renewals, REPEL_PROVIDER_METHODS, id, provider)


func repel_renewal_ids() -> Array:
	return _repel_renewals.keys()


## The item the first provider to answer would spend, or 0.
func repel_renewal_item(bag: Dictionary, repels: Dictionary) -> int:
	for provider: Object in _repel_renewals.values():
		var context: Dictionary = {"inventory": bag.duplicate(true), "repels": repels.duplicate(true)}
		var item: int = int(provider.call("repel_to_use", context))
		if item > 0 and repels.has(item) and int(bag.get(item, 0)) > 0:
			return item
	return 0


## Registers a SHINY ROLLS provider under [param id]: how many DV words the host
## draws for one wild before it settles, which is the later games' charm. The host
## keeps the first [method Gen2Stats.is_shiny] accepts and otherwise the last, and
## clamps to [constant MAX_SHINY_ROLLS]; 0 and 1 both mean one roll.
## [code]context[/code] carries the encounter but not the bag, [method inventory]
## being live. Two providers COMPOSE ADDITIVELY rather than by load order.
func register_shiny_rolls(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(_shiny_rolls, SHINY_ROLLS_METHODS, id, provider)


func shiny_rolls_ids() -> Array:
	return _shiny_rolls.keys()


## The cartridge's own roll plus what every provider adds past it, clamped, or 1
## when none does. Static and null-safe the way [method allows_item_field_move]
## is: it is read where a wild is built, which runs with no host in a test and in
## every tool.
static func shiny_roll_count(context: Dictionary) -> int:
	if _instance == null:
		return 1
	var rolls: int = 1
	for provider: Object in _instance._shiny_rolls.values():
		rolls += maxi(0, int(provider.call("shiny_rolls", context.duplicate(true))) - 1)
	return clampi(rolls, 1, MAX_SHINY_ROLLS)


## `roam_encounter_chance(context)` answers `CheckEncounterRoamMon`'s `cp 100`.
func register_roam_encounter_chance(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(_roam_chances, ROAM_CHANCE_METHODS, id, provider)


func roam_encounter_chance_ids() -> Array:
	return _roam_chances.keys()


## Static and null-safe for the reason [method shiny_roll_count] is.
static func roam_encounter_chance(context: Dictionary, cartridge: int) -> int:
	if _instance == null or _instance._roam_chances.is_empty():
		return cartridge
	var best: int = 0
	for provider: Object in _instance._roam_chances.values():
		best = maxi(best, int(provider.call("roam_encounter_chance", context.duplicate(true))))
	return clampi(best, 0, 256)


func register_wild_substitute(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(_wild_substitutes, WILD_SUBSTITUTE_METHODS, id, provider)


func wild_substitute_ids() -> Array:
	return _wild_substitutes.keys()


static func has_wild_substitutes() -> bool:
	return _instance != null and not _instance._wild_substitutes.is_empty()


## The first answer naming a species, tagged with its provider's id.
static func substitute_wild(context: Dictionary) -> Dictionary:
	if _instance == null:
		return {}
	for id: StringName in _instance._wild_substitutes:
		var answer: Variant = _instance._wild_substitutes[id].call(
			"substitute_wild", context.duplicate(true)
		)
		if answer is Dictionary and (answer as Dictionary).has("species"):
			var out: Dictionary = (answer as Dictionary).duplicate(true)
			out["id"] = id
			return out
	return {}


func register_battle_takeover(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(_battle_takeovers, BATTLE_TAKEOVER_METHODS, id, provider)


func battle_takeover_ids() -> Array:
	return _battle_takeovers.keys()


static func has_battle_takeovers() -> bool:
	return _instance != null and not _instance._battle_takeovers.is_empty()


## The first claim and the Node it built, or `{}`; a Node short of the contract
## is refused and the fight stays the cartridge's.
static func take_battle(context: Dictionary) -> Dictionary:
	if _instance == null:
		return {}
	for id: StringName in _instance._battle_takeovers:
		var provider: Object = _instance._battle_takeovers[id]
		if not bool(provider.call("takes_battle", context.duplicate(true))):
			continue
		var node: Variant = provider.call("create_battle")
		var missing: Array[String] = []
		for method: String in BATTLE_TAKEOVER_NODE_METHODS:
			if not node is Node or not (node as Node).has_method(method):
				missing.append(method)
		if node is Node and not (node as Node).has_signal("finished"):
			missing.append("finished")
		if missing.is_empty():
			return {"id": id, "node": node}
		if node is Node:
			(node as Node).free()
		_instance.refuse(id, &"invalid_battle_takeover", ", ".join(missing))
		return {}
	return {}


func set_roamers_source(source: Callable) -> void:
	_roamers_source = source


## The live `wRoamMon` slots as copies, `[]` with no world open.
func roamers() -> Array:
	if not _roamers_source.is_valid():
		return []
	var slots: Variant = _roamers_source.call()
	return (slots as Array).duplicate(true) if slots is Array else []


## A REQUEST for an empty roam slot, spent when the world is idle.
func request_roamer(id: StringName, slot: int, species: int, level: int) -> Dictionary:
	if slot < 0 or slot >= Gen2WorldState.ROAM_SLOTS or species <= 0 \
		or level < 1 or level > Gen2Layout.MAX_LEVEL:
		return {"ok": false, "reason": &"invalid_roamer", "detail": String(id)}
	_world_requests.append({
		"id": id, "kind": &"roamer", "slot": slot, "species": species, "level": level,
	})
	return {"ok": true}


## A gift through the same party/box transaction as a script's `givepoke`.
func request_pokemon_gift(
	id: StringName, species: int, level: int, tag: StringName = &""
) -> Dictionary:
	if species <= 0 or level < 1 or level > Gen2Layout.MAX_LEVEL:
		return {"ok": false, "reason": &"invalid_pokemon_gift"}
	_world_requests.append({
		"id": id, "kind": &"pokemon_gift", "species": species, "level": level, "tag": tag,
	})
	return {"ok": true}


## Opt into the GS Ball chain; the requesting mod chooses its prerequisites.
func request_gs_ball(id: StringName) -> Dictionary:
	_world_requests.append({"id": id, "kind": &"gs_ball"})
	return {"ok": true}


func take_world_requests() -> Array[Dictionary]:
	var out: Array[Dictionary] = _world_requests
	_world_requests = []
	return out


func refuse_world_request(request: Dictionary, reason: StringName) -> void:
	refuse(request.get("id", &""), reason, str(request.get("slot", request["kind"])))


## Registers a CATCH EXPERIENCE policy for [param manifest]'s own run: whether a
## successful wild capture awards the caught Pokemon's experience. Save bound the
## way [method register_save_lifecycle] is, and `awards_catch_experience()` is
## read every capture rather than once. See `docs/MODS.md`.
func register_catch_experience(manifest: PokeModManifest, provider: Object) -> Dictionary:
	if not _owns_manifest(manifest):
		return {"ok": false, "reason": &"unknown_mod_save_owner"}
	return _register_provider(
		_catch_experience, CATCH_EXPERIENCE_METHODS, manifest.id, provider
	)


func catch_experience_ids() -> Array:
	return _catch_experience.keys()


## Whether a capture should award experience right now. Static and null-safe for
## the reason [method allows_item_field_move] is.
static func awards_catch_experience() -> bool:
	if _instance == null:
		return false
	for provider: Object in _instance._catch_experience.values():
		if bool(provider.call("awards_catch_experience")):
			return true
	return false


## Registers a RUN BUTTON policy under [param id]: `runs_while_held()` is the
## mod's switch and nothing else. Not save bound; see `docs/MODS.md`.
func register_run_button(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(_run_buttons, RUN_BUTTON_METHODS, id, provider)


func run_button_ids() -> Array:
	return _run_buttons.keys()


## A provider says so and B is down. Static and null-safe for the same reason
## [method allows_item_field_move] is.
static func run_button_held() -> bool:
	return runs_while_held() and PokeButton.held(PokeButton.B)


static func runs_while_held() -> bool:
	return _instance != null and _instance._run_buttons.values().any(func(provider: Object) -> bool: return bool(provider.call("runs_while_held")))


## Registers an EXPERIENCE SCALE policy for [param manifest]'s own run, save
## bound for the reason [method register_catch_experience] is.
func register_experience_scale(manifest: PokeModManifest, provider: Object) -> Dictionary:
	if not _owns_manifest(manifest):
		return {"ok": false, "reason": &"unknown_mod_save_owner"}
	return _register_provider(
		_experience_scales, EXPERIENCE_SCALE_METHODS, manifest.id, provider
	)


func experience_scale_ids() -> Array:
	return _experience_scales.keys()


## Every scale MULTIPLIED together, which is the join a scale has, and clamped. A
## negative, a NAN or an infinity is not a number and is dropped.
static func experience_scale() -> float:
	if _instance == null:
		return 1.0
	var scale: float = 1.0
	for provider: Object in _instance._experience_scales.values():
		var answered: float = float(provider.call("experience_scale"))
		if not is_finite(answered) or answered < 0.0:
			continue
		scale *= answered
	return clampf(scale, MIN_EXPERIENCE_SCALE, MAX_EXPERIENCE_SCALE)


## Registers the one BYSTANDER SHARE policy, save bound the way
## [method register_experience_scale] is. See `docs/MODS.md`.
func register_experience_bystanders(manifest: PokeModManifest, provider: Object) -> Dictionary:
	if not _owns_manifest(manifest):
		return {"ok": false, "reason": &"unknown_mod_save_owner"}
	if not _experience_bystanders.is_empty() and not _experience_bystanders.has(manifest.id):
		return {
			"ok": false, "reason": &"duplicate_experience_bystanders",
			"detail": "%s: claimed by %s" % [manifest.id, _experience_bystanders.keys()[0]],
		}
	return _register_provider(
		_experience_bystanders, EXPERIENCE_BYSTANDER_METHODS, manifest.id, provider
	)


func experience_bystander_ids() -> Array:
	return _experience_bystanders.keys()


## A fraction of a participant's award; 0.0 is the cartridge, and so is anything
## that is not a number. Static and null-safe as [method experience_scale] is.
static func experience_bystander_share(context: Dictionary) -> float:
	if _instance == null or _instance._experience_bystanders.is_empty():
		return 0.0
	var provider: Object = _instance._experience_bystanders.values()[0]
	var answered: float = float(
		provider.call("experience_bystander_share", context.duplicate(true))
	)
	if not is_finite(answered):
		return 0.0
	return clampf(answered, 0.0, MAX_BYSTANDER_SHARE)


## Registers a BATTLE INFORMATION provider under [param id]: read-only annotations
## drawn on the hardware interface over whichever battle renderer is selected.
## `annotate_battle(snapshot)` answers placements on the 20x18 tile grid off
## [method Gen2BattleScreen.info_snapshot]. See `docs/MODS.md`.
func register_battle_info(id: StringName, provider: Object) -> Dictionary:
	return _register_provider(_battle_info, BATTLE_INFO_METHODS, id, provider)


func battle_info_ids() -> Array:
	return _battle_info.keys()


## Every provider's placements for [param snapshot], validated and with
## overlapping ownership refused rather than resolved by load order: a cell a
## later provider claims after an earlier one is dropped and reported, so which
## mod loaded first cannot decide what a player sees. This runs once a frame, so
## each distinct refusal is recorded once rather than sixty times a second.
func battle_info_placements(
	snapshot: Dictionary, grid := Vector2i(Gen2BattleAnnotations.COLUMNS, Gen2BattleAnnotations.ROWS), measure := Callable()
) -> Array:
	var out: Array = []
	var claimed: Dictionary = {}
	for id: StringName in _battle_info:
		var answered: Variant = (_battle_info[id] as Object).call(
			"annotate_battle", snapshot.duplicate(true)
		)
		if answered is not Array:
			continue
		for raw: Variant in answered as Array:
			if raw is not Dictionary:
				continue
			var checked: Dictionary = Gen2BattleAnnotations.validated(raw as Dictionary, grid, measure)
			if not bool(checked["ok"]):
				_report_battle_info_refusal(
					id, &"battle_info_placement_refused",
					"%s: %s at %s" % [
						id, checked["reason"], raw.get("at", "no cell"),
					]
				)
				continue
			var placement: Dictionary = checked["placement"]
			var cells: Array = Gen2BattleAnnotations.cells(placement)
			var taken: StringName = &""
			for cell: Vector2i in cells:
				if claimed.has(cell) and StringName(claimed[cell]) != id:
					taken = StringName(claimed[cell])
					break
			if taken != &"":
				_report_battle_info_refusal(
					id, &"battle_info_cells_taken",
					"%s: %s owns %s" % [id, taken, cells[0]]
				)
				continue
			for cell: Vector2i in cells:
				claimed[cell] = id
			out.append(placement)
	return out


## One entry per distinct refusal, however many frames it survives.
func _report_battle_info_refusal(id: StringName, reason: StringName, detail: String) -> void:
	var key: String = "%s|%s" % [reason, detail]
	if _battle_info_reported.has(key):
		return
	_battle_info_reported[key] = true
	_failures.append({"ok": false, "reason": reason, "detail": detail, "id": id})


## Registers a battle renderer under [param id]. See
## [method register_world_renderer]; the same registration rules apply.
func register_battle_renderer(
	id: StringName, script: Script, label: String = ""
) -> Dictionary:
	return _register(_battle_renderers, BATTLE_RENDERER_METHODS, id, script, label)


func battle_renderer_ids() -> Array:
	return _battle_renderers.keys()


func battle_renderer_label(id: StringName) -> String:
	return _renderer_label(_battle_renderers, id)


func selected_battle_renderer() -> StringName:
	return _selected_view if _battle_renderers.has(_selected_view) else BUILT_IN_RENDERER


func create_battle_renderer() -> Node:
	return _create(_battle_renderers, selected_battle_renderer(), Gen2BattleRenderer)


## Every id that registered a renderer of either kind, built-in first and the
## rest in registration order. This is the list a player chooses a view from:
## one entry per view, not one per surface.
func view_ids() -> Array[StringName]:
	var out: Array[StringName] = [BUILT_IN_RENDERER]
	for id: StringName in _world_renderers:
		if id != BUILT_IN_RENDERER:
			out.append(id)
	for id: StringName in _battle_renderers:
		if id != BUILT_IN_RENDERER and not out.has(id):
			out.append(id)
	return out


## What [param id] draws, as `{world, battle}`. Both false is an id that
## registered nothing, which is every id the player has no view for.
func view_surfaces(id: StringName) -> Dictionary:
	return {"world": _world_renderers.has(id), "battle": _battle_renderers.has(id)}


func view_label(id: StringName) -> String:
	var label: String = _renderer_label(_world_renderers, id)
	return label if not label.is_empty() else _renderer_label(_battle_renderers, id)


## The id the player's view is chosen by, whether or not its mod is loaded.
## [method selected_world_renderer] and [method selected_battle_renderer] are
## what a surface actually draws with.
func selected_view() -> StringName:
	return _selected_view


## Chooses the view, by mod id, for both surfaces at once: whichever of the two
## renderer kinds [param id] registered is used and the built-in one keeps the other.
## Registering both under one id is how a mod says the two are one view of one world,
## and this is the only thing that ever selects either. Persisted per installation.
## A live screen rebuilds on [signal view_changed], so the launcher's page, the start
## menu's row and the key that cycles views are one path rather than three.
func select_view(id: StringName) -> Dictionary:
	if id != BUILT_IN_RENDERER and not _world_renderers.has(id) \
		and not _battle_renderers.has(id):
		return {"ok": false, "reason": &"unknown_renderer", "detail": String(id)}
	var changed: bool = _selected_view != id
	_selected_view = id
	if not Gen2ModState.set_selected_view(id):
		return {"ok": false, "reason": &"view_not_written", "detail": String(id)}
	if changed:
		view_changed.emit(id)
	return {"ok": true, "id": id}


## Adds one entry to [param menu]. [param entry] needs a `label`; the start menu
## takes an optional `handler` Callable the screen calls when the entry is chosen,
## a pack pocket needs a `pocket` type number at or above
## [constant FIRST_MOD_POCKET], and a mart entry names an `item`, an optional
## `price` and an optional `available(mart)` Callable. An entry without a handler
## still appears, marked unavailable, which is what every unimplemented cartridge
## entry already does.
func register_menu_entry(menu: StringName, id: StringName, entry: Dictionary) -> Dictionary:
	if not MENU_IDS.has(menu):
		return {"ok": false, "reason": &"unknown_menu", "detail": String(menu)}
	if String(id).is_empty():
		return {"ok": false, "reason": &"invalid_menu_entry", "detail": String(menu)}
	var label: String = String(entry.get("label", ""))
	if label.is_empty():
		return {"ok": false, "reason": &"menu_entry_missing_label", "detail": String(id)}
	var registered: Dictionary = {"kind": id, "label": label}
	var refusal: Dictionary = _fill_menu_entry(menu, id, entry, registered)
	if not refusal.is_empty():
		return refusal
	var entries: Array = _menu_entries.get(menu, [])
	for existing: Dictionary in entries:
		if StringName(existing.get("kind", &"")) == id:
			return {"ok": false, "reason": &"duplicate_menu_entry", "detail": String(id)}
	entries.append(registered)
	_menu_entries[menu] = entries
	return {"ok": true, "id": id}


func _fill_menu_entry(
	menu: StringName, id: StringName, entry: Dictionary, registered: Dictionary
) -> Dictionary:
	if menu == MENU_PACK_POCKET:
		return _fill_pocket_entry(id, entry, registered)
	if menu == MENU_MART:
		return _fill_mart_entry(id, entry, registered)
	return _fill_start_entry(id, entry, registered)


func _fill_pocket_entry(
	id: StringName, entry: Dictionary, registered: Dictionary
) -> Dictionary:
	var pocket: int = int(entry.get("pocket", 0))
	if pocket < FIRST_MOD_POCKET:
		return {"ok": false, "reason": &"reserved_pocket", "detail": String(id)}
	registered["pocket"] = pocket
	return {}


func _fill_mart_entry(
	id: StringName, entry: Dictionary, registered: Dictionary
) -> Dictionary:
	var item: int = int(entry.get("item", 0))
	if item <= 0:
		return {"ok": false, "reason": &"invalid_mart_item", "detail": String(id)}
	registered["item"] = item
	if entry.has("price"):
		var price: int = int(entry["price"])
		if price < 0:
			return {"ok": false, "reason": &"invalid_mart_price", "detail": String(id)}
		registered["price"] = price
	if entry.has("available"):
		var available: Variant = entry["available"]
		if not available is Callable or not (available as Callable).is_valid():
			return {"ok": false, "reason": &"invalid_mart_filter", "detail": String(id)}
		registered["available"] = available
	return {}


func _fill_start_entry(
	id: StringName, entry: Dictionary, registered: Dictionary
) -> Dictionary:
	var action: StringName = StringName(entry.get("action", &""))
	if String(action).is_empty():
		var handler: Variant = entry.get("handler", null)
		registered["available"] = handler is Callable and (handler as Callable).is_valid()
		if bool(registered["available"]):
			registered["handler"] = handler
	elif not START_ACTIONS.has(action):
		return {"ok": false, "reason": &"unknown_menu_action", "detail": String(action)}
	else:
		registered["action"] = action
		registered["available"] = true
		## Which page the row opens, for a mod with more than one row: the
		## row's own id otherwise, which is the mod's id in every example.
		if action == START_ACTION_OPEN_MOD_PAGE:
			registered["page"] = StringName(entry.get("page", id))
	if entry.has("visible"):
		var visible: Variant = entry["visible"]
		if not visible is Callable or not (visible as Callable).is_valid():
			return {"ok": false, "reason": &"invalid_menu_visibility", "detail": String(id)}
		registered["visible"] = visible
	return {}


## Adds one row to the PARTY MEMBER submenu, the box a party slot opens. Unlike
## [method register_menu_entry] a row here is about a SLOT, so both halves are
## Callables taking the one-based slot: the label so a mod can say something
## different on the slot it owns, and the handler so it knows which was chosen.
## Outside battle only: a battle's party list is a switch, and a row that ran a mod's
## field action mid-turn would be world state changing while the turn owns it.
func register_party_member_menu(id: StringName, entry: Dictionary) -> Dictionary:
	if String(id).is_empty():
		return {"ok": false, "reason": &"invalid_party_menu_entry"}
	var label: Variant = entry.get("label", null)
	var handler: Variant = entry.get("handler", null)
	for pair: Array in [["label", label], ["handler", handler]]:
		if not pair[1] is Callable or not (pair[1] as Callable).is_valid():
			return {
				"ok": false, "reason": &"party_menu_entry_missing_callable",
				"detail": "%s: %s" % [id, pair[0]],
			}
	for existing: Dictionary in _party_member_entries:
		if StringName(existing["kind"]) == id:
			return {"ok": false, "reason": &"duplicate_party_menu_entry", "detail": String(id)}
	_party_member_entries.append({"kind": id, "label": label, "handler": handler})
	return {"ok": true, "id": id}


## The mod rows for [param slot], one-based, each `{kind, label, handler}` with
## the label already resolved. Empty inside a battle. A label callable answering
## an empty string drops its own row, which is how a mod shows one conditionally.
func party_member_entries(slot: int, in_battle: bool = false) -> Array:
	var out: Array = []
	if in_battle or slot < 1:
		return out
	for entry: Dictionary in _party_member_entries:
		var label: String = String((entry["label"] as Callable).call(slot))
		if label.is_empty():
			continue
		out.append({"kind": entry["kind"], "label": label, "handler": entry["handler"]})
	return out


## Adds one page to the stats screen, after the cartridge's pink, green and blue.
## [param entry] carries a `build(page)` Callable taking
## [method Gen2MonStatsScreen.snapshot] and answering placements on the screen's
## own tile grid, `{"text", "at"}` for a string, `right` true where it ends at that
## cell, and `{"divider"}` for a vertical rule. `area` is the cells a page has, and
## an optional `title` is what Generation 3 heads it with. The ceiling is
## [constant Gen2StatsScreenPage.MAX_PAGES], past which they reach the front pic.
func register_stats_page(id: StringName, entry: Dictionary) -> Dictionary:
	if String(id).is_empty():
		return {"ok": false, "reason": &"invalid_stats_page"}
	var build: Variant = entry.get("build", null)
	if not build is Callable or not (build as Callable).is_valid():
		return {
			"ok": false, "reason": &"stats_page_missing_callable", "detail": String(id),
		}
	for existing: Dictionary in _stats_pages:
		if StringName(existing["kind"]) == id:
			return {"ok": false, "reason": &"duplicate_stats_page", "detail": String(id)}
	if Gen2StatsScreenPage.NUM_PAGES + _stats_pages.size() + 1 > Gen2StatsScreenPage.MAX_PAGES:
		return {"ok": false, "reason": &"stats_pages_full", "detail": String(id)}
	_stats_pages.append({"kind": id, "build": build, "title": String(entry.get("title", ""))})
	return {"ok": true, "id": id}


## The registered stats pages, in registration order, which is the order they are
## turned to after the blue page.
func stats_pages() -> Array:
	return _stats_pages.duplicate()


## A screen of the mod's own, listed and drawn by the host: [param entry] carries
## a `title` and a `rows` Callable answering an Array of
## `{label, detail, icon, locked}`. The host draws it with the screen's own font
## and frame, so a mod needs no node, renderer or art of its own, and `icon` is
## [method request_notice]'s vocabulary. A `MENU_START` entry registered under the
## same id naming [constant START_ACTION_OPEN_MOD_PAGE] opens it, `after_credits`
## opens it behind THE END too. One page per mod, refused by name for a second.
func register_page(id: StringName, entry: Dictionary) -> Dictionary:
	if String(id).is_empty():
		return {"ok": false, "reason": &"invalid_mod_page"}
	var rows: Variant = entry.get("rows", null)
	if rows is not Callable or not (rows as Callable).is_valid():
		return {"ok": false, "reason": &"mod_page_missing_callable", "detail": String(id)}
	if _pages.has(id):
		return {"ok": false, "reason": &"duplicate_mod_page", "detail": String(id)}
	_pages[id] = {
		"id": id,
		"title": String(entry.get("title", "")),
		"rows": rows,
		"after_credits": bool(entry.get("after_credits", false)),
	}
	return {"ok": true, "id": id}


func page_ids() -> Array:
	return _pages.keys()


func credits_page_ids() -> Array:
	return _pages.keys().filter(func(id: StringName) -> bool:
		return bool((_pages[id] as Dictionary)["after_credits"]))


## [param id]'s page as `{id, title}`, or `{}` where nothing registered one. The
## Callable is deliberately not handed out: [method page_rows] is how a screen
## asks, so the host stays the one caller of a mod's function.
func page(id: StringName) -> Dictionary:
	if not _pages.has(id):
		return {}
	var entry: Dictionary = _pages[id]
	return {"id": entry["id"], "title": entry["title"]}


## What [param id]'s page lists now, asked fresh: a page is a view of state the
## mod holds and is answered when it is drawn rather than when it is registered.
## Every row is normalised here, so a screen never sees a shape a mod invented:
## a row with no `label` is dropped, `icon` is a Dictionary or absent, and
## `locked` is a bool. An answer that is not an Array is no rows at all.
func page_rows(id: StringName) -> Array:
	if not _pages.has(id):
		return []
	var answered: Variant = ((_pages[id] as Dictionary)["rows"] as Callable).call()
	if answered is not Array:
		return []
	var out: Array = []
	for raw: Variant in answered as Array:
		if raw is not Dictionary:
			continue
		var row: Dictionary = raw
		var label: String = String(row.get("label", "")).strip_edges()
		if label.is_empty():
			continue
		var icon: Variant = row.get("icon", {})
		out.append({
			"label": label,
			"detail": String(row.get("detail", "")).strip_edges(),
			"icon": (icon as Dictionary).duplicate(true) if icon is Dictionary else {},
			"locked": bool(row.get("locked", false)),
		})
	return out


## Every entry registered for [param menu], in registration order. The callers
## append these to their own source list rather than the other way round.
func menu_entries(menu: StringName) -> Array:
	var entries: Array = _menu_entries.get(menu, [])
	return entries.duplicate(true)


## The start-menu entries [code]context[/code] leaves visible, in registration order.
## An entry that registered no `visible` predicate is always listed. One that did
## is asked with a copy of the context, so deciding whether to appear cannot
## change the menu being built; answering false leaves the row ABSENT rather than
## refused, as the cartridge's own gated rows are. The host's own gate runs after
## the predicate, so a mod cannot show a row the game would refuse.
func start_menu_entries(context: Dictionary) -> Array:
	var out: Array = []
	for entry: Dictionary in menu_entries(MENU_START):
		var visible: Variant = entry.get("visible", null)
		if visible is Callable and not bool((visible as Callable).call(context.duplicate(true))):
			continue
		if not _start_action_allowed(entry, context):
			continue
		out.append(entry)
	return out


## The host's own gate on an allow-listed action, asked after the mod's
## predicate. `PC_CheckPartyForPokemon` is the whole of what Bill's PC has, and a
## row that would open a page the mod never registered is absent rather than
## present and dead.
func _start_action_allowed(entry: Dictionary, context: Dictionary) -> bool:
	var action: StringName = StringName(entry.get("action", &""))
	if action in [START_ACTION_OPEN_BILLS_PC, START_ACTION_OPEN_PC] and bool(context.get("challenge", false)):
		return false # Generation 3's battle halls, whose party is a loan.
	if action == START_ACTION_OPEN_BILLS_PC:
		return int(context.get("party_count", 0)) > 0
	## `PC_CheckPartyForPokemon`; Generation 1's machine refuses nothing.
	if action == START_ACTION_OPEN_PC:
		return generation() == RomRegistry.GEN1 or int(context.get("party_count", 0)) > 0
	if action == START_ACTION_OPEN_MOD_PAGE:
		return _pages.has(StringName(entry.get("page", entry.get("kind", &""))))
	return true


## The extra shelf rows available in this mart, after source rows with the same
## item and earlier registrations have claimed their position. A filter sees a
## deep copy, so deciding where a row appears cannot alter the transaction.
func mart_entries(mart: Dictionary) -> Array:
	var out: Array = []
	var claimed: Dictionary = {}
	for raw: Variant in mart.get("items", []) as Array:
		claimed[int(raw) if not raw is Dictionary else int((raw as Dictionary).get("item", 0))] = true
	for entry: Dictionary in _menu_entries.get(MENU_MART, []) as Array:
		var item: int = int(entry["item"])
		if claimed.has(item):
			continue
		var available: Variant = entry.get("available", null)
		if available is Callable and not bool((available as Callable).call(mart.duplicate(true))):
			continue
		var row: Dictionary = {"item": item}
		if entry.has("price"):
			row["price"] = int(entry["price"])
		out.append(row)
		claimed[item] = true
	return out


## One setting the player can change: a ladder of values, a number in a range or a
## button, chosen by `kind` and defaulting to [constant OPTION_LADDER]. A ladder
## needs a `key`, a `label` and a non-empty `values` array; `labels` names each
## rung and defaults to the values themselves, and `default` is the rung used
## until the player picks. A toggle is a two-rung ladder and
## [constant OPTION_NUMBER] takes a range. A mod describes a setting rather than
## drawing one, so the MODS entry and the launcher's page cannot disagree.
func register_option(id: StringName, spec: Dictionary) -> Dictionary:
	var key: StringName = StringName(spec.get("key", &""))
	if String(id).is_empty() or String(key).is_empty():
		return {"ok": false, "reason": &"invalid_option", "detail": String(id)}
	var label: String = String(spec.get("label", ""))
	if label.is_empty():
		return {"ok": false, "reason": &"option_missing_label", "detail": _option_name(id, key)}
	var kind: StringName = StringName(spec.get("kind", OPTION_LADDER))
	if not OPTION_KINDS.has(kind):
		return {"ok": false, "reason": &"unknown_option_kind", "detail": String(kind)}
	if kind == OPTION_BUTTON:
		return _register_button_option(id, key, label, spec)
	if kind == OPTION_NUMBER:
		return _register_number_option(id, key, label, spec)
	var values: Array = spec.get("values", []) as Array
	if values.is_empty():
		return {"ok": false, "reason": &"option_missing_values", "detail": _option_name(id, key)}
	var labels: Array = spec.get("labels", []) as Array
	if labels.is_empty():
		labels = []
		for value: Variant in values:
			labels.append(str(value))
	elif labels.size() != values.size():
		return {"ok": false, "reason": &"option_labels_mismatch", "detail": _option_name(id, key)}
	var rows: Array = _options.get(id, [])
	for existing: Dictionary in rows:
		if StringName(existing.get("key", &"")) == key:
			return {"ok": false, "reason": &"duplicate_option", "detail": _option_name(id, key)}
	var fallback: int = maxi(_value_index(values, spec.get("default", values[0])), 0)
	rows.append({
		"key": key, "label": label, "kind": OPTION_LADDER, "values": values.duplicate(),
		"labels": _strings(labels), "default": fallback,
	})
	_options[id] = rows
	return {"ok": true, "id": id, "key": key}


## A setting that is a press rather than a ladder: "recentre the camera now" has
## no values and nothing to persist, so it stores nothing and only emits.
func _register_button_option(
	id: StringName, key: StringName, label: String, spec: Dictionary
) -> Dictionary:
	var rows: Array = _options.get(id, [])
	for existing: Dictionary in rows:
		if StringName(existing.get("key", &"")) == key:
			return {"ok": false, "reason": &"duplicate_option", "detail": _option_name(id, key)}
	rows.append({
		"key": key, "label": label, "kind": OPTION_BUTTON,
		"press_label": String(spec.get("press_label", "Go")),
		"values": [], "labels": [], "default": 0,
	})
	_options[id] = rows
	return {"ok": true, "id": id, "key": key}


## A setting that is one whole number rather than a list of them. [param spec]
## takes [code]minimum[/code], [code]maximum[/code], an optional
## [code]step[/code] the two surfaces move by, and an optional
## [code]default[/code], clamped into the range as registered.
func _register_number_option(
	id: StringName, key: StringName, label: String, spec: Dictionary
) -> Dictionary:
	var minimum: int = int(spec.get("minimum", 0))
	var maximum: int = int(spec.get("maximum", 0))
	if maximum < minimum:
		return {"ok": false, "reason": &"option_range_inverted", "detail": _option_name(id, key)}
	var rows: Array = _options.get(id, [])
	for existing: Dictionary in rows:
		if StringName(existing.get("key", &"")) == key:
			return {"ok": false, "reason": &"duplicate_option", "detail": _option_name(id, key)}
	rows.append({
		"key": key, "label": label, "kind": OPTION_NUMBER,
		"minimum": minimum, "maximum": maximum,
		"step": maxi(int(spec.get("step", 1)), 1),
		"default": clampi(int(spec.get("default", minimum)), minimum, maximum),
		"values": [], "labels": [],
	})
	_options[id] = rows
	return {"ok": true, "id": id, "key": key}


## Presses a button-kind setting. Nothing is stored: what a press means is the
## mod's, and [signal option_changed] carries a null value to say so.
func press_option(id: StringName, key: StringName) -> Dictionary:
	var row: Dictionary = _option_row(id, key)
	if row.is_empty():
		return {"ok": false, "reason": &"unknown_option", "detail": _option_name(id, key)}
	if StringName(row.get("kind", OPTION_LADDER)) != OPTION_BUTTON:
		return {"ok": false, "reason": &"option_is_not_a_button", "detail": _option_name(id, key)}
	option_changed.emit(id, key, null)
	return {"ok": true, "id": id, "key": key}


## The ids that registered at least one option, in registration order. Both
## surfaces list these: a mod that registered none has nothing to show and is
## deliberately absent rather than shown with an empty page.
func option_mod_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _options:
		ids.append(id)
	return ids


## One level of the MODS entry: `{kind: &"category" | &"mod", label, id}`, categories first.
func option_menu(path: Array) -> Array:
	var categories: Array = []
	var named: Dictionary = {}
	var mods: Array = []
	for id: StringName in option_mod_ids():
		var manifest: PokeModManifest = _manifests.get(id)
		var at: Array[String] = []
		if manifest != null:
			at = manifest.menu_path
		if at.size() < path.size() or not _menu_path_under(at, path):
			continue
		if at.size() == path.size():
			mods.append({
				"kind": &"mod", "label": manifest.name if manifest != null else String(id),
				"id": id,
			})
		elif not named.has(at[path.size()].to_lower()):
			named[at[path.size()].to_lower()] = true
			categories.append({"kind": &"category", "label": at[path.size()], "id": &""})
	return categories + mods


static func _menu_path_under(at: Array[String], path: Array) -> bool:
	for index: int in path.size():
		if at[index].to_lower() != String(path[index]).to_lower():
			return false
	return true


## One mod's settings, in registration order, as
## `{key, label, values, labels, default, index, value}` per row. `index` and
## `value` are the live choice; the rest is what was registered.
func options(id: StringName) -> Array:
	var out: Array = []
	for row: Dictionary in _options.get(id, []) as Array:
		if StringName(row.get("kind", OPTION_LADDER)) == OPTION_BUTTON:
			out.append({
				"key": row["key"], "label": row["label"], "kind": OPTION_BUTTON,
				"press_label": row["press_label"],
				"values": [], "labels": [], "default": 0, "index": 0, "value": null,
			})
			continue
		if StringName(row.get("kind", OPTION_LADDER)) == OPTION_NUMBER:
			out.append({
				"key": row["key"], "label": row["label"], "kind": OPTION_NUMBER,
				"minimum": row["minimum"], "maximum": row["maximum"], "step": row["step"],
				"values": [], "labels": [], "default": row["default"],
				"index": 0, "value": _stored_number(id, row),
			})
			continue
		var index: int = _stored_index(id, row)
		out.append({
			"key": row["key"], "label": row["label"], "kind": OPTION_LADDER,
			"values": (row["values"] as Array).duplicate(),
			"labels": (row["labels"] as Array).duplicate(),
			"default": row["default"], "index": index, "value": row["values"][index],
		})
	return out


## What [param key] is currently set to, which is the registered default until
## the player changes it, and null when nothing registered that key.
func option(id: StringName, key: StringName) -> Variant:
	var row: Dictionary = _option_row(id, key)
	if row.is_empty():
		return null
	match StringName(row.get("kind", OPTION_LADDER)):
		OPTION_NUMBER:
			return _stored_number(id, row)
		OPTION_BUTTON:
			return null
	return (row["values"] as Array)[_stored_index(id, row)]


## Which rung of the ladder [param key] is on, and -1 when nothing registered it
## or when it is not a ladder.
func option_index(id: StringName, key: StringName) -> int:
	var row: Dictionary = _option_row(id, key)
	if row.is_empty() or StringName(row.get("kind", OPTION_LADDER)) != OPTION_LADDER:
		return -1
	return _stored_index(id, row)


## Sets [param key] to [param value], which has to be one of the registered
## values. Persisted immediately, the way the cartridge's own OPTION menu commits
## each press, and [signal option_changed] follows the write.
func set_option(id: StringName, key: StringName, value: Variant) -> Dictionary:
	var row: Dictionary = _option_row(id, key)
	if row.is_empty():
		return {"ok": false, "reason": &"unknown_option", "detail": _option_name(id, key)}
	if StringName(row.get("kind", OPTION_LADDER)) == OPTION_NUMBER:
		return _store_number(id, key, row, int(value))
	var index: int = _value_index(row["values"] as Array, value)
	if index < 0:
		return {"ok": false, "reason": &"invalid_option_value", "detail": _option_name(id, key)}
	return set_option_index(id, key, index)


## The same by rung rather than by value, which is what a menu stepping left and
## right has in hand. A number setting has no rungs; set it with
## [method set_option] or [method adjust_option].
func set_option_index(id: StringName, key: StringName, index: int) -> Dictionary:
	var row: Dictionary = _option_row(id, key)
	if row.is_empty():
		return {"ok": false, "reason": &"unknown_option", "detail": _option_name(id, key)}
	if StringName(row.get("kind", OPTION_LADDER)) != OPTION_LADDER:
		return {"ok": false, "reason": &"option_is_not_a_ladder", "detail": _option_name(id, key)}
	var values: Array = row["values"] as Array
	if index < 0 or index >= values.size():
		return {"ok": false, "reason": &"invalid_option_value", "detail": _option_name(id, key)}
	if not PokeModOptions.store(id, key, values[index]):
		return {"ok": false, "reason": &"option_not_written", "detail": PokeModOptions.PATH}
	option_changed.emit(id, key, values[index])
	return {"ok": true, "id": id, "key": key, "index": index, "value": values[index]}


## One step either way, whatever kind the setting is: a ladder wraps to the next
## rung, a number moves by its own step and stops at either end. What a menu
## pressing left and right has in hand, so neither surface has to branch on the
## kind to move a value.
func adjust_option(id: StringName, key: StringName, delta: int) -> Dictionary:
	var row: Dictionary = _option_row(id, key)
	if row.is_empty():
		return {"ok": false, "reason": &"unknown_option", "detail": _option_name(id, key)}
	match StringName(row.get("kind", OPTION_LADDER)):
		OPTION_BUTTON:
			return {"ok": false, "reason": &"option_is_a_button", "detail": _option_name(id, key)}
		OPTION_NUMBER:
			return _store_number(
				id, key, row, _stored_number(id, row) + signi(delta) * int(row["step"])
			)
	var values: Array = row["values"] as Array
	return set_option_index(
		id, key, wrapi(_stored_index(id, row) + signi(delta), 0, maxi(values.size(), 1))
	)


## Writes a number setting, clamped into the range as registered now. Out of
## range is clamped rather than refused: a stored 9999 under a maximum a later
## version lowered is the same question [method _stored_index] answers for a
## ladder, and a menu holding right must stop at the end rather than fail.
func _store_number(
	id: StringName, key: StringName, row: Dictionary, value: int
) -> Dictionary:
	var clamped: int = clampi(value, int(row["minimum"]), int(row["maximum"]))
	if not PokeModOptions.store(id, key, clamped):
		return {"ok": false, "reason": &"option_not_written", "detail": PokeModOptions.PATH}
	option_changed.emit(id, key, clamped)
	return {"ok": true, "id": id, "key": key, "index": 0, "value": clamped}


## The stored number resolved against the range as registered now, which is what
## [method _stored_index] does for a ladder.
func _stored_number(id: StringName, row: Dictionary) -> int:
	var stored: Variant = PokeModOptions.value(id, StringName(row["key"]))
	if stored is not float and stored is not int:
		return int(row["default"])
	return clampi(int(stored), int(row["minimum"]), int(row["maximum"]))


## Declares a control of the mod's own, in the shape [method register_option] uses
## for a setting: a `key`, a `label` and a `default` in [PokeInputActions]'
## binding shape, so a mod's action binds by key, pad button or stick and is
## rebound by the same controls card. A default on one of the cartridge's buttons
## is dropped and reported, since the screen claims those first and such a binding
## would never fire.
func register_action(id: StringName, action: Dictionary) -> Dictionary:
	var key: StringName = StringName(action.get("key", &""))
	if String(id).is_empty() or String(key).is_empty():
		return {"ok": false, "reason": &"invalid_action", "detail": String(id)}
	var label: String = String(action.get("label", ""))
	if label.is_empty():
		return {"ok": false, "reason": &"action_missing_label", "detail": _option_name(id, key)}
	var rows: Array = _actions.get(id, [])
	for existing: Dictionary in rows:
		if StringName(existing.get("key", &"")) == key:
			return {"ok": false, "reason": &"duplicate_action", "detail": _option_name(id, key)}
	var scheme: Dictionary = _control_scheme()
	var defaults: Array = []
	var taken: Array[String] = []
	for row: Variant in action.get("default", []) as Array:
		if row is not Dictionary:
			continue
		# Through the same clamp the options file uses, so a declared binding and
		# a stored one are the same shape and can be compared at all.
		var binding: Dictionary = PokeInputActions.sanitize_binding(row as Dictionary)
		if binding.is_empty():
			continue
		var button: int = PokeInputActions.button_bound_to(scheme, binding)
		if button != PokeButton.NONE:
			taken.append("%s is %s" % [
				PokeInputActions.describe(binding), PokeButton.label(button)
			])
			continue
		defaults.append(binding.duplicate())
	if not taken.is_empty():
		_failures.append({
			"ok": false, "reason": &"action_default_taken",
			"detail": "%s: %s" % [_option_name(id, key), ", ".join(taken)],
			"id": id,
		})
	rows.append({
		"key": key, "label": label, "default": defaults,
		"name": PokeInputActions.mod_action_name(id, key),
	})
	_actions[id] = rows
	return {"ok": true, "id": id, "key": key, "dropped": taken.size()}


## Every registered action, in registration order, as `{id, key, label, name,
## default}`. [Gen2InputRuntime] installs these and the controls card lists them.
func actions() -> Array:
	var out: Array = []
	for id: StringName in _actions:
		for row: Dictionary in _actions[id] as Array:
			out.append({
				"id": id, "key": row["key"], "label": row["label"],
				"name": row["name"], "default": (row["default"] as Array).duplicate(true),
			})
	return out


## Whether a mod's action is held right now, whatever is holding it: a key, a
## pad button, a stick past the deadzone or a finger on the on-screen pad. The
## poll a camera wants; [signal action_pressed] is the edge.
func action_held(id: StringName, key: StringName) -> bool:
	var name: StringName = PokeInputActions.mod_action_name(id, key)
	return InputMap.has_action(name) and Input.is_action_pressed(name)


## The same as a magnitude, 0 to 1. A stick bound to an action answers its travel
## past the deadzone, so a camera bound to the right stick moves at the rate the
## player is pushing it; a key answers 0 or 1.
func action_strength(id: StringName, key: StringName) -> float:
	var name: StringName = PokeInputActions.mod_action_name(id, key)
	return Input.get_action_strength(name) if InputMap.has_action(name) else 0.0


## A signed named axis from two registered actions. Opposing inputs cancel, the
## same rule [method Input.get_axis] applies to the cartridge's own directions.
func action_axis(id: StringName, negative: StringName, positive: StringName) -> float:
	return action_strength(id, positive) - action_strength(id, negative)


## Two named axes as one vector, limited to the unit circle so diagonals do not
## move a camera faster than either axis alone.
func action_vector(
	id: StringName,
	negative_x: StringName, positive_x: StringName,
	negative_y: StringName, positive_y: StringName
) -> Vector2:
	return Vector2(
		action_axis(id, negative_x, positive_x),
		action_axis(id, negative_y, positive_y)
	).limit_length()


## The registered action an event has just pressed or released, as
## `{id, key, pressed}`, or an empty dictionary. A screen asks this with what it
## did not claim, which is what keeps a mod's key out of a menu.
func action_in(event: InputEvent) -> Dictionary:
	for row: Dictionary in actions():
		var name: StringName = row["name"]
		if event.is_action_pressed(name):
			return {"id": row["id"], "key": row["key"], "pressed": true}
		if event.is_action_released(name):
			return {"id": row["id"], "key": row["key"], "pressed": false}
	return {}


## Announces an action to whoever subscribed. Called by the screen that offered
## the event, so a mod hears its own control rather than an [InputEvent].
func emit_action(id: StringName, key: StringName, pressed: bool) -> void:
	action_changed.emit(id, key, pressed)


## The live control scheme, or the stock one when no runtime owns it yet, which
## is every headless run.
static func _control_scheme() -> Dictionary:
	var runtime: Gen2InputRuntime = Gen2InputRuntime.instance()
	if runtime == null:
		return PokeInputActions.defaults()
	var scheme: Dictionary = runtime.scheme()
	return scheme if not scheme.is_empty() else PokeInputActions.defaults()


func _option_row(id: StringName, key: StringName) -> Dictionary:
	for row: Dictionary in _options.get(id, []) as Array:
		if StringName(row["key"]) == key:
			return row
	return {}


## The stored choice resolved against the ladder as it is registered now, so a
## value left by an older version of the mod falls back to the default instead of
## selecting nothing.
func _stored_index(id: StringName, row: Dictionary) -> int:
	var stored: Variant = PokeModOptions.value(id, StringName(row["key"]))
	if stored == null:
		return int(row["default"])
	var index: int = _value_index(row["values"] as Array, stored)
	return index if index >= 0 else int(row["default"])


## Which rung carries [param value], or -1. Two numbers of the same magnitude
## match whatever their type, because a value read back out of JSON is a float
## where the registration wrote an int.
static func _value_index(values: Array, value: Variant) -> int:
	for index: int in values.size():
		var candidate: Variant = values[index]
		if candidate is float or candidate is int:
			if (value is float or value is int) and is_equal_approx(
				float(candidate), float(value)
			):
				return index
		elif typeof(candidate) == typeof(value) and candidate == value:
			return index
	return -1


static func _strings(values: Array) -> Array[String]:
	var out: Array[String] = []
	for value: Variant in values:
		out.append(String(value))
	return out


static func _option_name(id: StringName, key: StringName) -> String:
	return "%s/%s" % [id, key]


## Adds a species, move, item or trainer class the cartridge does not have.
## [param number] has to be at or above [method first_content_number], and [param row] is a partial
## row: whatever it leaves out comes from the kind's defaults. Everything a
## species carries is on that row, so a defined Pokémon's learnset, evolutions
## and TM compatibility are fields rather than separate registrations.
func register_content(
	kind: StringName, id: StringName, number: int, row: Dictionary
) -> Dictionary:
	return Gen2ContentOverlay.shared().define(kind, id, number, row)


## Changes named fields of a row the cartridge does have: a move's power, a
## species' types, an item's price. Dictionary fields merge, so patching one stat
## leaves the other five alone.
func patch_content(
	kind: StringName, id: StringName, number: int, fields: Dictionary
) -> Dictionary:
	if kind == Gen2ContentOverlay.KIND_ENCOUNTER and number >= 0:
		var method: StringName = Gen2ContentOverlay.encounter_method(number)
		var field: String = Gen2WorldEncounter.patch_error(fields, method, generation())
		if not field.is_empty():
			return {
				"ok": false, "reason": &"invalid_encounter_patch",
				"detail": "%s %d:%d %s" % [method, (number >> 8) & 0xFF, number & 0xFF, field],
			}
	return Gen2ContentOverlay.shared().patch(kind, id, number, fields)


## Drops [param id]'s patches of [param kind], or all of them, keeping its definitions.
func clear_patches(id: StringName, kind: StringName = &"") -> void:
	Gen2ContentOverlay.shared().clear_patches(id, kind)


## Rewrites one named box, by the pair [method GameData.text] reads it under.
func patch_text(id: StringName, run: StringName, name: String, text: String) -> Dictionary:
	return Gen2TextOverlay.shared().patch(run, name, id, text)


## Rewrites one map dialogue, whose key is packed here.
func patch_world_text(id: StringName, bank: int, address: int, text: String) -> Dictionary:
	return Gen2TextOverlay.shared().patch(
		Gen2TextOverlay.RUN_WORLD, Gen2TextOverlay.world_name(bank, address), id, text
	)


## Changes one attacking/defending type pair. A matchup is an exception row,
## not separately numbered content, so its collision-free key is packed here
## and the caller keeps speaking in type ids.
func patch_type_matchup(
	id: StringName, attacking: Variant, defending: Variant, fields: Dictionary
) -> Dictionary:
	var number: int = Gen2ContentOverlay.matchup_number(PokeContentWords.type(attacking, generation()), PokeContentWords.type(defending, generation()))
	if number < 0:
		return {
			"ok": false, "reason": &"invalid_type_matchup",
			"detail": "%s against %s" % [attacking, defending],
		}
	return Gen2ContentOverlay.shared().patch(
		Gen2ContentOverlay.KIND_MATCHUP, id, number, fields
	)


## One map's [method GameData.world_encounter] row under one of
## [constant Gen2ContentOverlay.ENCOUNTER_METHODS]. `slots` and `rates` replace
## whole at the cartridge's own count; a map this cartridge lacks changes nothing.
func patch_encounter(
	id: StringName, method: StringName, group: int, number: int, fields: Dictionary, variant: int = 0
) -> Dictionary:
	var wide: bool = RomRegistry.generation_for(Gen2ContentOverlay.shared().game) >= RomRegistry.GEN4
	var at: int = Gen2ContentOverlay.encounter_number(method, group, number, variant, wide)
	if at < 0:
		return {
			"ok": false, "reason": &"unknown_encounter_method",
			"detail": "%s %d:%d" % [method, group, number],
		}
	return patch_content(Gen2ContentOverlay.KIND_ENCOUNTER, id, at, fields)


func patch_fishing_group(id: StringName, group: int, fields: Dictionary) -> Dictionary:
	return Gen2ContentOverlay.shared().patch(Gen2ContentOverlay.KIND_FISHING, id, group, fields)


## One treemon SET, by the set number [method GameData.treemon_set_for_map]
## answers: Headbutt and Rock Smash draw from the same table and differ only in
## which map list names the set. `common` and `rare` are arrays and replace
## whole; each row is `{species, level, percent}` and the percent is the roll.
func patch_treemon_set(id: StringName, set_index: int, fields: Dictionary) -> Dictionary:
	return Gen2ContentOverlay.shared().patch(
		Gen2ContentOverlay.KIND_TREEMON, id, set_index, fields
	)


## One `ContestMons` row by index. Name `species`, `min_level` or `max_level`;
## `percent` is both the choice roll's weight and part of what the judging reads,
## so leaving it out leaves the contest scoring exactly as the cartridge has it.
func patch_bug_contest_mon(id: StringName, index: int, fields: Dictionary) -> Dictionary:
	return Gen2ContentOverlay.shared().patch(
		Gen2ContentOverlay.KIND_BUG_CONTEST, id, index, fields
	)


## One roaming mon by index. Name `species` or `level`; `map_group` and
## `map_number` are where it currently is, which is live state the roamer's own
## movement writes and a patch must not pin.
func patch_roaming_mon(id: StringName, index: int, fields: Dictionary) -> Dictionary:
	return Gen2ContentOverlay.shared().patch(
		Gen2ContentOverlay.KIND_ROAMING, id, index, fields
	)


## One of the day/night fishing substitutions, by index. A rod entry whose
## species byte is zero defers to these, and its own `threshold` is the bite and
## stays with the entry rather than moving here.
func patch_fishing_time_group(id: StringName, index: int, fields: Dictionary) -> Dictionary:
	return Gen2ContentOverlay.shared().patch(
		Gen2ContentOverlay.KIND_FISHING_TIME, id, index, fields
	)


## One [Gen2WorldCatalog] site, by the stable id the catalog gave it: how a mod
## reaches a starter, a gift, a static battle, a trade, a prize, a ground item, a
## badge or a shop. Name only the field that moves, `species` and `level`, `item`
## and `quantity`, `price`, `mart` or `badge`. The site still runs the cartridge's
## own script, so its completion flag, dialogue, inventory transaction and battle
## flow are untouched. An id no cartridge site carries changes nothing; read the
## ids from `GameData.catalog().rows(kind)` rather than computing one.
func patch_check(id: StringName, check_id: int, fields: Dictionary) -> Dictionary:
	if check_id < 0:
		return {"ok": false, "reason": &"not_a_check_id", "detail": str(check_id)}
	return Gen2ContentOverlay.shared().patch(
		Gen2ContentOverlay.KIND_CHECK, id, check_id, fields
	)


## Whether [param patches] leaves the game finishable, WITHOUT installing any of
## them; the same shape [method patch_check] takes one row at a time. Answers
## `{ok, reached, critical, missing}`, and on a failure `missing` names the check
## that could not be reached and the one requirement of it that never became
## satisfiable, so a generator retries against a reason. Deterministic. See
## [Gen2WorldProgression] for what the proof does and does not cover.
func validate_placement(data: GameData, patches: Dictionary) -> Dictionary:
	return Gen2WorldProgression.validate(data, patches)


## The check ids [param patches] reaches with [param held]'s items and badges in hand
## from the start, for an assumed fill. See [method Gen2WorldProgression.reachable].
func reachable_checks(
	data: GameData, patches: Dictionary, held: Dictionary = {"items": [], "badges": []}
) -> Dictionary:
	return Gen2WorldProgression.reachable(data, patches, held)


## The overlay every opened [GameData] reads through, for a launcher listing what
## a mod changed before the player starts.
func content_overlay() -> Gen2ContentOverlay:
	return Gen2ContentOverlay.shared()


func text_overlay() -> Gen2TextOverlay:
	return Gen2TextOverlay.shared()


## Watches one of [constant CHANNELS]. [param handler] is called with each event
## dictionary as it reaches the screen showing it.
## Reading only. A subscriber is handed a copy of the event after the channel's
## optional presentation mutator has run.
func subscribe(channel: StringName, id: StringName, handler: Callable) -> Dictionary:
	if not CHANNELS.has(channel):
		return {"ok": false, "reason": &"unknown_channel", "detail": String(channel)}
	if String(id).is_empty():
		return {"ok": false, "reason": &"invalid_subscriber", "detail": String(channel)}
	if not handler.is_valid():
		return {"ok": false, "reason": &"invalid_subscriber_handler", "detail": String(id)}
	var handlers: Dictionary = _subscribers.get(channel, {})
	if handlers.has(id):
		return {"ok": false, "reason": &"duplicate_subscriber", "detail": String(id)}
	handlers[id] = handler
	_subscribers[channel] = handlers
	return {"ok": true, "id": id}


func unsubscribe(channel: StringName, id: StringName) -> void:
	(_subscribers.get(channel, {}) as Dictionary).erase(id)


## Exclusively claims a channel's presentation-event rewrite. The battle turn or
## world script has already committed its state when these events reach the
## screen, so this may change text, animation and other presentation fields but
## not gameplay outcomes. The event's routing key (`type` or `status`) cannot be
## changed, which keeps a rewrite from turning one screen operation into another.
func register_event_mutator(
	channel: StringName, id: StringName, handler: Callable
) -> Dictionary:
	if not CHANNELS.has(channel):
		return {"ok": false, "reason": &"unknown_channel", "detail": String(channel)}
	if String(id).is_empty():
		return {"ok": false, "reason": &"invalid_event_mutator", "detail": String(channel)}
	if not handler.is_valid():
		return {"ok": false, "reason": &"invalid_event_mutator_handler", "detail": String(id)}
	if _event_mutators.has(channel):
		var owner: StringName = StringName((_event_mutators[channel] as Dictionary).get("id", &""))
		return {
			"ok": false, "reason": &"duplicate_event_mutator",
			"detail": "%s: %s and %s" % [channel, owner, id],
		}
	_event_mutators[channel] = {"id": id, "handler": handler}
	return {"ok": true, "id": id}


func unregister_event_mutator(channel: StringName, id: StringName) -> void:
	var registered: Dictionary = _event_mutators.get(channel, {})
	if StringName(registered.get("id", &"")) == id:
		_event_mutators.erase(channel)


## Hands [param event] through the optional presentation rewrite and then to
## every watcher. Returns the effective event for the screen to consume.
## Static and null-safe on the instance, because this sits on the path every
## battle event and every world result takes: a game with no mods must not build
## a host, or copy an event, to publish to nobody.
static func publish(channel: StringName, event: Dictionary) -> Dictionary:
	if _instance == null:
		return event
	var effective: Dictionary = event
	var registration: Dictionary = _instance._event_mutators.get(channel, {})
	var mutator: Variant = registration.get("handler", null)
	if mutator is Callable and (mutator as Callable).is_valid():
		var candidate: Variant = (mutator as Callable).call(event.duplicate(true))
		if candidate is Dictionary and _same_event_kind(channel, event, candidate as Dictionary):
			effective = (candidate as Dictionary).duplicate(true)
	var handlers: Dictionary = _instance._subscribers.get(channel, {})
	for id: StringName in handlers.keys():
		var handler: Callable = handlers[id]
		if handler.is_valid():
			handler.call(effective.duplicate(true))
	return effective


static func _same_event_kind(
	channel: StringName, original: Dictionary, candidate: Dictionary
) -> bool:
	var key: String = "type" if channel == CHANNEL_BATTLE else "status"
	if not original.has(key):
		return not candidate.has(key)
	return candidate.has(key) and candidate[key] == original[key]


## Adds a move effect, as the list of commands a move carrying [param effect]
## runs. See [Gen2MoveEffect] for the lists the cartridge's own effects use and
## [Gen2EffectCommands] for the steps one is built from; [Gen3MoveScripts] is
## Generation 3's, [Gen4MoveScripts] Generation 4's and [Gen5MoveScripts] 5's.
func register_move_effect(id: StringName, effect: int, commands: Array) -> Dictionary:
	if RomRegistry.is_ds(generation()):
		return Gen4Code.part(&"move_scripts", generation()).register_effect(id, effect, commands, target_game())
	if generation() == RomRegistry.GEN3:
		return Gen3MoveScripts.register_effect(id, effect, commands, Gen3FieldInput.ENGINES[target_game()])
	return Gen2MoveEffect.register_effect(id, effect, commands)


## Adds a step a move effect's list can name, as a Callable taking the [Gen2Turn],
## the [Gen3Battle], the [Gen4Battle] or what a [Gen5Battle] tells its rules.
## The engine's own names are refused.
func register_effect_command(id: StringName, command: StringName, handler: Callable) -> Dictionary:
	if RomRegistry.is_ds(generation()):
		return Gen4Code.part(&"move_scripts", generation()).register_command(id, command, handler)
	if generation() == RomRegistry.GEN3:
		return Gen3MoveScripts.register_command(id, command, handler)
	return Gen2MoveEffect.register_command(id, command, handler)


func _register(
	registry: Dictionary, methods: Array[String], id: StringName, script: Script,
	label: String,
) -> Dictionary:
	if String(id).is_empty() or script == null:
		return {"ok": false, "reason": &"invalid_renderer"}
	var probe: Object = script.new()
	if probe == null:
		return {"ok": false, "reason": &"renderer_not_instantiable", "detail": String(id)}
	var missing: Array[String] = []
	for method: String in methods:
		if not probe.has_method(method):
			missing.append(method)
	var is_node: bool = probe is Node
	if probe is RefCounted:
		probe = null
	elif probe is Node:
		(probe as Node).free()
	if not is_node:
		return {"ok": false, "reason": &"renderer_not_a_node", "detail": String(id)}
	if not missing.is_empty():
		return {
			"ok": false, "reason": &"renderer_missing_methods",
			"detail": "%s: %s" % [id, ", ".join(missing)],
		}
	# Two mods claiming one renderer id is a conflict a player wants named, the
	# same way two claiming a menu entry id is. Silently keeping the last loaded
	# would leave the earlier mod installed, listed and drawing nothing.
	if registry.has(id):
		return {"ok": false, "reason": &"duplicate_renderer", "detail": String(id)}
	registry[id] = {
		"script": script,
		"label": label if not label.is_empty() else String(id),
	}
	return {"ok": true, "id": id}


func _renderer_label(registry: Dictionary, id: StringName) -> String:
	return String((registry.get(id, {}) as Dictionary).get("label", ""))


func _create(registry: Dictionary, selected: StringName, fallback_script: Script) -> Node:
	var entry: Dictionary = registry.get(selected, {})
	var script: Variant = entry.get("script", null)
	if script is Script:
		var node: Object = (script as Script).new()
		if node is Node:
			return node as Node
	return fallback_script.new()


## Which of the screen's two layers [param renderer] is drawn on. See
## [constant RENDERER_SURFACE_METHOD]; not answering means hardware pixels, so a
## renderer written before this existed keeps the layer it was written for.
## Shared by both renderer kinds.
static func renderer_uses_hardware_viewport(renderer: Node) -> bool:
	if renderer == null or not renderer.has_method(RENDERER_SURFACE_METHOD):
		return true
	return bool(renderer.call(RENDERER_SURFACE_METHOD))


## [constant RENDERER_DRAW_LIST_METHOD] and [constant RENDERER_DRAW_REACH_METHOD].
static func renderer_set_draw_list(renderer: Node, list: RefCounted) -> void: # A [Gen2WorldDrawList] or a [Gen3WorldDrawList].
	if renderer == null or list == null:
		return
	if renderer.has_method(RENDERER_DRAW_LIST_METHOD):
		renderer.call(RENDERER_DRAW_LIST_METHOD, list)
	var reach: Variant = renderer.call(RENDERER_DRAW_REACH_METHOD) \
		if renderer.has_method(RENDERER_DRAW_REACH_METHOD) else 0
	list.set(&"reach_pixels", maxi(0, int(reach)) if reach is int or reach is float else 0)


static func renderer_call(renderer: Node, method: String, arguments: Array) -> void: # For one of the optional methods.
	if renderer != null and renderer.has_method(method):
		renderer.callv(method, arguments)


## Offers [param event] to a world [param renderer], returning whether it was
## consumed. See [constant RENDERER_INPUT_METHOD]; a renderer that does not take
## input leaves every event where it was.
static func renderer_handles_input(renderer: Node, event: InputEvent) -> bool:
	return _renderer_takes_input(renderer, RENDERER_INPUT_METHOD, event)


## The same for a battle renderer. See [constant RENDERER_BATTLE_INPUT_METHOD].
static func renderer_handles_battle_input(renderer: Node, event: InputEvent) -> bool:
	return _renderer_takes_input(renderer, RENDERER_BATTLE_INPUT_METHOD, event)


## How opaque [param renderer] wants the screen's own text box field drawn. See
## [constant RENDERER_INTERFACE_OPACITY_METHOD]; a renderer that does not ask,
## and every renderer drawing in hardware pixels, gets the cartridge's solid 1.0.
static func renderer_interface_opacity(renderer: Node) -> float:
	if renderer == null or not renderer.has_method(RENDERER_INTERFACE_OPACITY_METHOD):
		return 1.0
	if renderer_uses_hardware_viewport(renderer):
		return 1.0
	return clampf(float(renderer.call(RENDERER_INTERFACE_OPACITY_METHOD)), 0.0, 1.0)


## Tells [param renderer] where the screen's text box is, in hardware pixels. See
## [constant RENDERER_TEXT_BOX_METHOD]; a renderer that does not ask is not
## called.
static func renderer_set_text_box_rect(renderer: Node, rect: Rect2i) -> void:
	if renderer == null or not renderer.has_method(RENDERER_TEXT_BOX_METHOD):
		return
	renderer.call(RENDERER_TEXT_BOX_METHOD, rect)


## Tells [param renderer] that a screen laid out in the hardware's own 160x144
## has taken the picture, or given it back. See
## [constant RENDERER_INTERFACE_MASK_METHOD]; a renderer that does not ask is not
## called.
static func renderer_set_interface_masked(renderer: Node, masked: bool) -> void:
	if renderer == null or not renderer.has_method(RENDERER_INTERFACE_MASK_METHOD):
		return
	renderer.call(RENDERER_INTERFACE_MASK_METHOD, masked)


## Tells [param renderer] where the hardware's 160x144 screen sits inside the
## layer it draws on. See [constant RENDERER_SCREEN_RECT_METHOD]; a renderer that
## does not ask is not called.
static func renderer_set_screen_rect(renderer: Node, rect: Rect2i) -> void:
	if renderer == null or not renderer.has_method(RENDERER_SCREEN_RECT_METHOD):
		return
	renderer.call(RENDERER_SCREEN_RECT_METHOD, rect)


static func _renderer_takes_input(renderer: Node, method: String, event: InputEvent) -> bool:
	if renderer == null or event == null or not renderer.has_method(method):
		return false
	return bool(renderer.call(method, event))


## Reads every installed mod's manifest without running any of them. The
## launcher lists these; refusals are kept so it can say why one is absent.
func discover(root: String = ROOT) -> Array:
	_manifests = {}
	_failures = []
	_present = {}
	_battle_info_reported = {}
	var directory: DirAccess = DirAccess.open(root)
	if directory == null:
		return []
	directory.list_dir_begin()
	var name: String = directory.get_next()
	while name != "":
		if directory.current_is_dir() and not name.begins_with("."):
			_present[StringName(name)] = true
			var result: Dictionary = PokeModManifest.read("%s/%s" % [root, name])
			if bool(result.get("ok", false)):
				var manifest: PokeModManifest = result["manifest"]
				if _manifests.has(manifest.id):
					_failures.append(_dependency_refusal(
						manifest, &"duplicate_mod_id", String(manifest.id)
					))
				else:
					_manifests[manifest.id] = manifest
			else:
				result["directory"] = name
				_failures.append(result)
		name = directory.get_next()
	directory.list_dir_end()
	return _manifests.values()


## What the last [method discover] accepted, without discovering again. A second
## discover would drop the load failures recorded after it.
func manifests() -> Array:
	return _manifests.values()


## Every directory the last [method discover] walked, which is the question
## [method Gen2ModInstaller.install_zip] asks before it refuses one as already
## installed. A copy whose manifest was refused is in here and not in
## [method manifests], and the launcher has to be able to replace or remove it.
func present_ids() -> Dictionary:
	return _present.duplicate()


func failures() -> Array:
	return _failures.duplicate(true)


## Names the cartridge about to be played, before [method load_discovered] runs.
## Set by GameRuntime when a game is chosen; a host that is never told keeps
## every mod, which is what the launcher wants while nothing is selected.
func set_target_game(game_id: StringName) -> void:
	_target_game = game_id
	Gen2ContentOverlay.shared().game = game_id


func first_content_number() -> int: # The lowest number [method register_content] takes on the target game's generation.
	return Gen2ContentOverlay.first_mod_number(generation())


func target_game() -> StringName:
	_note_target_read(READ_GAME)
	return _target_game


## `RomRegistry.GEN1` or `GEN2` of the target game; 0 with none chosen.
func generation() -> int:
	_note_target_read(READ_GENERATION)
	return RomRegistry.generation_for(_target_game)


func _note_target_read(bit: int) -> void:
	if _registering != &"":
		_target_reads[_registering] = int(_target_reads.get(_registering, 0)) | bit


## Retargets the live registrations when the cartridge filter selects exactly
## the same enabled manifests and no `register` read an answer the new target
## changes: one that read [method generation] with no cartridge chosen
## registered for generation 0. Entry scripts can be expensive, so an
## unchanged set is not rerun on Play.
func retarget_if_same_mod_set(game_id: StringName) -> bool:
	var generation_changes: bool = (
		RomRegistry.generation_for(_target_game) != RomRegistry.generation_for(game_id)
	)
	for raw_manifest: Variant in _manifests.values():
		var manifest: PokeModManifest = raw_manifest
		if not Gen2ModState.is_enabled(manifest.id):
			continue
		if manifest.supports_game(_target_game) != manifest.supports_game(game_id):
			return false
		var reads: int = int(_target_reads.get(manifest.id, 0))
		if reads & READ_GAME and _target_game != game_id:
			return false
		if reads & READ_GENERATION and generation_changes:
			return false
	set_target_game(game_id)
	return true


## A mod may read and replace only its own slot namespace. The exact manifest
## object handed to register() is the capability; inventing another object with
## the same id grants nothing.
func read_save_data(manifest: PokeModManifest, save: Gen2SaveData) -> Dictionary:
	if not _owns_manifest(manifest) or save == null:
		return {}
	return save.mod_data(manifest.id)


func write_save_data(
	manifest: PokeModManifest, save: Gen2SaveData, value: Dictionary
) -> Dictionary:
	if not _owns_manifest(manifest):
		return {"ok": false, "reason": &"unknown_mod_save_owner"}
	if save == null:
		return {"ok": false, "reason": &"missing_mod_save"}
	return save.set_mod_data(manifest.id, value)


## Checked at registration. See [method register_save_lifecycle].
const SAVE_LIFECYCLE_METHODS: Array[String] = [
	"save_created", "save_activated", "save_deactivated",
]


## Registers a provider told which save is being played, so a mod can hold a run
## rather than an installation. [param manifest] is the object `register()` was
## handed and it is the capability: the host keeps it beside the provider, so a
## callback reaches [method read_save_data] for its OWN namespace and no other
## mod's. [param provider] answers [constant SAVE_LIFECYCLE_METHODS]. The host
## drops every lifecycle mod's overlay contributions before a `save_activated`
## runs, so two slots cannot leak patches into one another; see `docs/MODS.md`.
func register_save_lifecycle(manifest: PokeModManifest, provider: Object) -> Dictionary:
	if not _owns_manifest(manifest):
		return {"ok": false, "reason": &"unknown_mod_save_owner"}
	if provider == null or provider is Node:
		return {"ok": false, "reason": &"invalid_save_provider", "detail": String(manifest.id)}
	var missing: Array[String] = []
	for method: String in SAVE_LIFECYCLE_METHODS:
		if not provider.has_method(method):
			missing.append(method)
	if not missing.is_empty():
		return {
			"ok": false, "reason": &"save_provider_missing_methods",
			"detail": "%s: %s" % [manifest.id, ", ".join(missing)],
		}
	for entry: Dictionary in _save_providers:
		if (entry["manifest"] as PokeModManifest).id == manifest.id:
			return {"ok": false, "reason": &"duplicate_save_provider", "detail": String(manifest.id)}
	_save_providers.append({"manifest": manifest, "provider": provider})
	return {"ok": true, "id": manifest.id}


func save_lifecycle_ids() -> Array:
	var out: Array = []
	for entry: Dictionary in _save_providers:
		out.append((entry["manifest"] as PokeModManifest).id)
	return out


## A save that has just been made, before it is written or played. A provider
## snapshots whatever its run is built from into its own namespace here; there is
## nothing to clear, since the save carries no run yet.
## The installation's mod settings are copied onto the save first, so the run
## records what it was created with and a later change to the installation cannot
## reach back into it. See [method PokeModOptions.bind_run].
func created_save(save: Gen2SaveData) -> void:
	if save != null:
		save.run_options = PokeModOptions.snapshot(_options.keys())
	for entry: Dictionary in _save_providers:
		entry["provider"].call("save_created", save)


## The save about to be played, or null for a DEVELOPMENT run: one started without
## a selected slot, which has no namespace to read and must not be handed an
## invented save to write into. Every lifecycle mod's overlay contributions are
## dropped first, so the callbacks that follow all start from the cartridge. The
## save's own mod settings are bound before any callback; a slot written before
## that snapshot existed adopts the installation once, here.
func activate_save(save: Gen2SaveData) -> void:
	_clear_save_overlays()
	if save == null:
		PokeModOptions.unbind_run()
	else:
		if save.run_options.is_empty():
			save.run_options = PokeModOptions.snapshot(_options.keys())
		PokeModOptions.bind_run(save.run_options)
	for entry: Dictionary in _save_providers:
		entry["provider"].call("save_activated", save)


## The save was closed. The overlay is cleared after, not before, so nothing is
## left patched by a run nobody is playing.
func deactivate_save() -> void:
	for entry: Dictionary in _save_providers:
		entry["provider"].call("save_deactivated")
	_clear_save_overlays()
	PokeModOptions.unbind_run()


func _clear_save_overlays() -> void:
	var overlay: Gen2ContentOverlay = Gen2ContentOverlay.shared()
	var wording: Gen2TextOverlay = Gen2TextOverlay.shared()
	for entry: Dictionary in _save_providers:
		var id: StringName = (entry["manifest"] as PokeModManifest).id
		overlay.clear_owner(id)
		wording.clear_owner(id)


func _owns_manifest(manifest: PokeModManifest) -> bool:
	return manifest != null and _manifests.get(manifest.id) == manifest


## Runs each discovered mod's entry script, which registers what it provides.
## A mod that will not load is reported and skipped: one broken mod must not
## stop the others, and it must not stop the game starting. A mod the player
## switched off is skipped silently and is not a failure, and a mod for another
## cartridge is a recorded refusal the launcher can show.
func load_discovered() -> Array:
	## Idempotent, because a second call is not additive: every entry script
	## would run again and [method load_mod] would replace the object the first
	## registration's callables are bound to, so the follower's party row and
	## every other bound callable would then be called on a freed instance. A
	## caller that wants a fresh load resets the host first, which is what
	## [method Gen2GameRuntime.reload_mods] does.
	if not _loaded.is_empty():
		var already: Array = _loaded.keys()
		already.sort()
		return already
	var loaded: Array = []
	var pending: Array[StringName] = []
	var failed: Dictionary = {}
	for raw_id: Variant in _manifests:
		var id := StringName(raw_id)
		if not Gen2ModState.is_enabled(id):
			continue
		var manifest: PokeModManifest = _manifests[id]
		if not manifest.supports_game(_target_game):
			_failures.append(_dependency_refusal(
				manifest, &"incompatible_game", RomRegistry.title_for(_target_game)
			))
			continue
		pending.append(id)
	pending.sort()

	# Refuse unsatisfied declarations before running any entry code.
	for id: StringName in pending.duplicate():
		var manifest: PokeModManifest = _manifests[id]
		for raw_dependency: Variant in manifest.dependencies:
			var dependency := StringName(raw_dependency)
			if not _manifests.has(dependency):
				_failures.append(_dependency_refusal(
					manifest, &"missing_dependency", String(dependency)
				))
				failed[id] = true
				pending.erase(id)
				break
			if not Gen2ModState.is_enabled(dependency):
				_failures.append(_dependency_refusal(
					manifest, &"dependency_disabled", String(dependency)
				))
				failed[id] = true
				pending.erase(id)
				break
			var installed: PokeModManifest = _manifests[dependency]
			var wanted: String = String(manifest.dependencies[raw_dependency])
			if not PokeModVersion.matches(installed.version, wanted):
				_failures.append(_dependency_refusal(
					manifest, &"incompatible_dependency",
					"%s %s (installed %s)" % [dependency, wanted, installed.version]
				))
				failed[id] = true
				pending.erase(id)
				break

	while not pending.is_empty():
		var progressed: bool = false
		for id: StringName in pending.duplicate():
			var manifest: PokeModManifest = _manifests[id]
			var waiting: bool = false
			var broken: StringName = &""
			for raw_dependency: Variant in manifest.dependencies:
				var dependency := StringName(raw_dependency)
				if failed.has(dependency):
					broken = dependency
					break
				if not loaded.has(dependency):
					waiting = true
			if broken != &"":
				_failures.append(_dependency_refusal(
					manifest, &"dependency_failed", String(broken)
				))
				failed[id] = true
				pending.erase(id)
				progressed = true
				continue
			if waiting:
				continue
			var result: Dictionary = load_mod(manifest)
			if bool(result.get("ok", false)):
				loaded.append(id)
			else:
				_failures.append(result)
				failed[id] = true
			pending.erase(id)
			progressed = true
		if not progressed:
			for id: StringName in pending:
				var manifest: PokeModManifest = _manifests[id]
				_failures.append(_dependency_refusal(
					manifest, &"dependency_cycle", String(id)
				))
			break
	return loaded


func _dependency_refusal(
	manifest: PokeModManifest, reason: StringName, detail: String
) -> Dictionary:
	return {
		"ok": false, "reason": reason, "detail": detail,
		"id": manifest.id, "directory": manifest.directory,
	}


## Refusals carry the id as well as the reason, because a manifest that parsed
## is only reported by whatever the caller can name it with: without this the
## launcher and the startup warning both say "?".
func load_mod(manifest: PokeModManifest) -> Dictionary:
	if manifest.packed():
		var mounted: Dictionary = _mount_pack(manifest)
		if not bool(mounted.get("ok", false)):
			return mounted
	var path: String = manifest.entry_path()
	if not FileAccess.file_exists(path):
		return _refuse_load(manifest, &"missing_entry_script", path)
	var script: Variant = load(path)
	if not script is Script:
		return _refuse_load(manifest, &"entry_not_a_script", path)
	var mod: Object = (script as Script).new()
	if mod == null or not mod.has_method("register"):
		return _refuse_load(manifest, &"entry_has_no_register", path)
	_registering = manifest.id
	mod.call("register", self, manifest)
	_registering = &""
	# Kept for as long as the mod is loaded. A Callable does not keep a
	# RefCounted alive, so an entry that connects to option_changed and is then
	# dropped has connected a signal to an object about to be collected; holding
	# it here is what makes `register` the whole contract. Dropped by reset(),
	# so a reload does not leave the last load listening.
	_entries[manifest.id] = mod
	_loaded[manifest.id] = manifest.version
	return {"ok": true, "id": manifest.id}


## The object whose `register` ran for [param id], or null. A mod does not need
## this; a launcher or a test asking what is loaded does.
func mod_entry(id: StringName) -> Object:
	return _entries.get(id, null)


## Every mod whose entry script ran, as `id` and `version` pairs in id order.
## What a save records so a crash report or a replay can name what was loaded.
func loaded_mods() -> Array:
	var out: Array = []
	var ids: Array = _loaded.keys()
	ids.sort()
	for id: StringName in ids:
		out.append({"id": String(id), "version": String(_loaded[id])})
	return out


## Mounts a mod's own resource pack, once per run.
## `replace_files` is false, so a pack only adds paths and never lands on one the
## game ships. The engine has no unmount, which is why a reload remounts nothing
## and the set is kept on the host rather than the manifest.
func _mount_pack(manifest: PokeModManifest) -> Dictionary:
	if _mounted_packs.has(manifest.id):
		return {"ok": true, "id": manifest.id}
	var path: String = manifest.pack_path()
	if not FileAccess.file_exists(path):
		return _refuse_load(manifest, &"missing_mod_pack", path)
	if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(path), false):
		return _refuse_load(manifest, &"mod_pack_unreadable", path)
	_mounted_packs[manifest.id] = true
	return {"ok": true, "id": manifest.id}


func _refuse_load(manifest: PokeModManifest, reason: StringName, path: String) -> Dictionary:
	return {
		"ok": false, "reason": reason, "detail": path,
		"id": manifest.id, "directory": manifest.directory,
	}
