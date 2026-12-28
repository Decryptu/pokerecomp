class_name Gen5HatchView
extends Gen5LightsView

## `egg_view.c`: an egg shakes until it breaks in a glare, out of which comes what was in it. Manaphy's has particles and sounds of its own.

const ARCHIVE: StringName = &"egg_demo"
const SPARKS_EYE: float = 4.0
const SPARKS_AT := Vector3(0.0, -0.5, 0.0)
const PLACE := Vector3(0.0, -190.0, -800.0)
const MANAPHY: int = 490
const HATCHES: int = 380 ## Sixtieths of a second after it begins to shake,
const MANAPHY_HATCHES: int = 300
const SHELL: Array = [0, 1, 2] ## and the emitters then.
const MANAPHY_SPARKS: Array = [3, 4]
const SHAKES: int = 1 ## The egg's motion.
const SOUNDS: Dictionary[int, StringName] = {
	10: &"SEQ_SE_EDEMO_05", 15: &"SEQ_SE_EDEMO_05", 20: &"SEQ_SE_EDEMO_01", 85: &"SEQ_SE_EDEMO_05", 90: &"SEQ_SE_EDEMO_05", 109: &"SEQ_SE_EDEMO_01",
	218: &"SEQ_SE_W181_01",
}
const CRACKLES_FROM: int = 150
const CRACKLES_ON: int = 309 ## Without a rest between two from here on.
const CRACKLE_REST: int = 20
const MANAPHY_SOUNDS: Array[StringName] = [&"SEQ_SE_EDEMO_02", &"SEQ_SE_EDEMO_03"]
const MANAPHY_FIRST: int = 10
const BREAKS: int = 5 ## Of the glare's frames, a sixtieth of a second.
const CLOSES: int = -2
const WHITE_FOR: int = 120
const FADE_WAIT: int = 2
const CRIES_AFTER: int = 65

var _egg: Dictionary
var _frame: int = 0
var _rest: int = 0
var _crackling: bool = false


func _init(page: Gen5StoryPage, egg: Dictionary) -> void:
	super(page, ARCHIVE, SPARKS_EYE)
	_egg = egg
	_sparks_at = SPARKS_AT
	_fade_wait = FADE_WAIT
	_events.assign({0: MANAPHY_SPARKS, MANAPHY_HATCHES: SHELL} if _is_manaphy() else {HATCHES: SHELL})
	_place(egg)
	_sprites[0].puppet.held = true


func _is_manaphy() -> bool:
	return int(_egg["species"]) == MANAPHY


func _place(mon: Dictionary) -> void:
	_add_sprite(mon, PLACE, 1.0)


func shake() -> void: ## Until it is gone in the glare.
	var egg: Gen5Puppet = _sprites[0].puppet
	egg.held = false
	egg.play(SHAKES)
	egg.ended = func() -> void: egg.held = true
	_spark_frame = 0
	var last: int = MANAPHY_HATCHES if _is_manaphy() else HATCHES
	while _frame < last:
		await ticked
		_frame += 1
		if _is_manaphy():
			_sound_manaphy()
		else:
			_sound(last)
	egg.held = true
	_fade = Vector3i(0, WHITE, 0)
	_pace = BREAKS
	_page.sound(&"SEQ_SE_TDEMO_011")
	await _faded()
	while _at < _last():
		await ticked
	_pace = 0
	_sprites[0].visible = false


func _sound(last: int) -> void:
	if SOUNDS.has(_frame):
		_page.sound(SOUNDS[_frame])
	if _crackling and not _page.playing(&"effect"):
		_crackling = false
		_rest = CRACKLE_REST if _frame < CRACKLES_ON else 0
	if _frame < CRACKLES_FROM or _frame >= last or _crackling:
		return
	if _rest > 0:
		_rest -= 1
	else:
		_page.sound(&"SEQ_SE_EDEMO_04")
		_crackling = true


func _sound_manaphy() -> void:
	if _frame == MANAPHY_FIRST or _rest == 1 and not _page.playing(&"effect"):
		_page.sound(MANAPHY_SOUNDS[_rest])
		_rest += 1


func show_born(mon: Dictionary) -> void: ## Until it has cried.
	_place(mon)
	_shown = 1
	_sprites[1].visible = false
	_whiten(1, WHITE)
	await wait(WHITE_FOR)
	_sprites[1].visible = true
	_fade = Vector3i(WHITE, 0, 0)
	_pace = CLOSES
	await wait(CRIES_AFTER)
	await cry_of(mon)
