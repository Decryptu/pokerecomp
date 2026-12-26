class_name Gen4TradePage
extends Gen4ScenePage

## `trade_sequence/main.c`: a Pokémon goes away in its ball and another comes in its place, seven scenes long. The one that
## came is written in the Pokédex here, and evolves where a trade makes it: whoever opened the page puts it in the party.

const ARCHIVE: StringName = &"demo_trade"
enum Member {
	TUBE = 0, TUBE_END = 1, FLASH_CELLS = 7, FLASH_ANIMATION = 8, FLASH = 9, FLASH_COLOURS = 10, SKY_MAP = 15, SKY = 16, SKY_COLOURS = 17,
	PASSING_MAP = 18, PASSING = 19, PASSING_COLOURS = 20, ROOM_MAP = 21, ROOM = 22, ROOM_COLOURS = 23,
}
enum Flash { OPENS, STILL, CLOSES, SPARKLES }
const BANK: Dictionary = {&"diamond": 311, &"platinum": 350, &"heartgold": 179}
enum Entry { WILL_BE_SENT, FAREWELL, CAME, TAKE_CARE }
const SONGS: Dictionary = {&"heartgold": [&"SEQ_GS_KOUKAN", &"SEQ_ME_SHINKAOME"]} ## The music and the fanfare.
const SONGS_ELSEWHERE: Array[StringName] = [&"SEQ_KOUKAN", &"SEQ_FANFA5"]
const SCENE: int = 3
const NOISE: String = "SEQ_SE_DP_KOUKAN%02d"
const HOURS: Array[int] = [0, 0, 1, 2, 2] ## The colours of the tube and the sky, by [enum Gen4FieldClock.Part].
const PAINTED: int = 2 ## The background behind it all, and its priority.
const FARTHEST: int = 3
const MIDDLE := Vector2i(128, 80)
const STAND := Vector2i(128, 100)
const FLASH_AT := Vector2i(128, 90)
const CENTRE := Vector2i(128, 96)
const SKY_VIEW := Vector3i(6371, 2002, 4432) ## The camera's angle, the half of what it sees, and by how much it looks up to the top screen.
const SKY_LINE: int = 256 ## Of the painting, at the top of the bottom screen.
const PASSING_STEPS: int = 30
const SENT_AT := Vector2i(200, 40) ## Where the middle of a picture is without a scroll.
const RECEIVED_AT := Vector2i(56, 40)
const SENT_WAY := Vector2i(384, 48) ## The scrolls the two go through.
const RECEIVED_WAY := Vector2i(-80, 48)

var given: Dictionary
var got: Dictionary
var _with: String
var _hour: int
var _texts: PackedStringArray
var _view: Gen4TradeView
var _ball: Gen4TradeBall
var _main: Gen4Surface ## The screen that has the models, sprites and texts.
var _box: Gen4Window
var _glowing: bool = false


## [param row]: the records `given` and `got`, the other trainer's name `with`, and the `part` of the day.
func _init(game_data: GameData, game_state: Gen4State, row: Dictionary) -> void:
	super(game_data, game_state)
	given = row["given"]
	got = row["got"]
	_with = row["with"]
	_hour = HOURS[int(row.get("part", Gen4FieldClock.Part.DAY))]
	_texts = data.gen4_text(BANK[family()])
	_view = Gen4TradeView.new(files)
	_ball = Gen4TradeBall.new(self, _view)
	_begin(bottom)


func _play() -> void:
	var songs: Array = SONGS.get(family(), SONGS_ELSEWHERE)
	sounds.append({"kind": "scene", "scene": SCENE, "id": songs[0]})
	await _send()
	await _leave_through_tube()
	await _cross_sky()
	await _pass_each_other()
	await _come_from_sky()
	await _come_out_of_tube()
	await _receive(songs[1])
	Gen4PokedexRecords.own(data, state, got)
	var into: int = Gen4Mon.trade_evolution(data, got)
	if into != 0:
		await visit(Gen4EvolutionPage.new(data, state, got, into, {"reason": &"trade"}))
	finish()


func close() -> void:
	_view.reset()
	_view.free()
	_view = null
	super()


# --- What the scenes share --------------------------------------------------------------------------------------------

func _begin(main: Gen4Surface) -> void:
	mons.clear()
	_view.reset()
	_box = null
	top.clear()
	bottom.clear()
	_main = main
	stage = Gen4Stage.on(main, 1)


func _noise(number: int) -> void:
	sound(StringName(NOISE % number))


func _say(entry: Entry) -> void: ## Whole at once.
	if _box == null:
		_box = text_window(_main, TEXT_LAYER, Gen4Talk.BOX)
		_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
		_box.palette.put(Gen4Font.battle_colours(data))
		_main.set_priority(TEXT_LAYER, 0)
	_box.fill(Gen4Font.PAPER)
	Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(_texts[entry], {0: given["nickname"], 1: got["nickname"], 2: _with})).finish()


func _hush() -> void:
	_box.get_parent().remove_child(_box)
	_box.free()
	_box = null


func _paint_room(surface: Gen4Surface) -> void:
	surface.colours.load(files, ARCHIVE, Member.ROOM_COLOURS, 0, 1)
	surface.layer(PAINTED).load_tiles(files, ARCHIVE, Member.ROOM)
	surface.layer(PAINTED).load_map(files, ARCHIVE, Member.ROOM_MAP)


func _paint_sky() -> void: ## One painting behind both screens.
	for surface: Gen4Surface in [top, bottom]:
		var sky: Gen4Layer = surface.layer(FARTHEST)
		surface.colours.load(files, ARCHIVE, Member.SKY_COLOURS, 0, 1, _hour)
		sky.resize(32, 64)
		sky.load_tiles(files, ARCHIVE, Member.SKY)
		sky.load_map(files, ARCHIVE, Member.SKY_MAP)
		sky.scroll.y = SKY_LINE if surface == bottom else 0


func _flash(which: Flash, at: Vector2i, priority: int) -> Gen4Sprite:
	_main.sprite_colours.load(files, ARCHIVE, Member.FLASH_COLOURS)
	var out: Gen4Sprite = _main.sprite(Gen4Cells.open(files, ARCHIVE, Member.FLASH, Member.FLASH_CELLS, Member.FLASH_ANIMATION), which, at, priority)
	out.speed = Gen4Sprite.SPEED
	return out


func _until_over(sprite: Gen4Sprite) -> void:
	while not sprite.finished():
		await stepped


func _until_still() -> void:
	while _ball.busy or fading():
		await stepped


func _glow(from: int, to: int, steps: int) -> void: ## `BrightnessAnimState_Task`: the models to white, or back.
	_glowing = true
	for index: int in range(1, steps + 1):
		var now: int = from + (to - from) * index / steps
		_whiten(now)
		await stepped
	_glowing = false


func _whiten(now: int) -> void:
	_view.bright = now
	for mon: Gen4BattleMon in mons:
		mon.actor.palette.blend(0, Gen4Palette.ROW, Color.WHITE, now, mon.colours())


func _show_mon(record: Dictionary) -> Gen4BattleMon:
	var out: Gen4BattleMon = add_mon(record, MIDDLE)
	out.centre.y += out.picture_y
	return out


func _change_screen(to: Gen4Surface, tip: int) -> void:
	_main = to
	_view.move_to(to)
	_view.tip(tip)


# --- Away -------------------------------------------------------------------------------------------------------------

func _send() -> void: ## `send_phase.c`
	_paint_room(top)
	_paint_room(bottom)
	var mon: Gen4BattleMon = _show_mon(given)
	_view.move_to(bottom, 1)
	_view.aim(0)
	_view.edged = false
	_view.at = Vector3i(0, 108544, 473088)
	_view.turned.y = 0xF000
	fade(DARK, 0, 16)
	await lit()
	_flash(Flash.STILL, STAND, 2)
	await wait(12)
	_say(Entry.WILL_BE_SENT)
	await wait(61)
	if not bool(given["egg"]):
		greet(mon)
	_say(Entry.FAREWELL)
	await wait(61)
	_hush()
	await wait(21)
	_noise(1)
	await _glow(0, 16, 6)
	mon.hidden = true
	await _until_over(_flash(Flash.OPENS, FLASH_AT, 1))
	_view.shown = true
	_glow(16, 0, 8)
	_ball.bounce()
	while _ball.busy and _ball.bounces < 2:
		await stepped
	fade(0, DARK, 24)
	await _until_still()


func _leave_through_tube() -> void: ## `tube_phase.c`
	_begin(bottom)
	var tube := Gen4TradeTube.new(self, Member.TUBE, _hour, bottom)
	tube.stand(-256, 0)
	_view.move_to(bottom)
	_view.aim(60384)
	_view.at = Vector3i(0, -227328, 0)
	_view.size = 7168
	tube.shine(1)
	tube.zoom(1152, NdsFixed.ONE, Vector2(128, 144))
	fade(DARK, 0, 8)
	while fading() or tube.coming:
		await stepped
	await wait(10)
	_ball.appear(0, Gen4TradeView.SOLID, 24)
	_ball.leave_tube()
	await _until_still()
	_view.move_to(top)
	_view.aim(0, Gen4TradeView.HALF_OF_VIEW, true)
	_view.size = 0x2000
	_ball.rise_in_tube()
	await wait(3)
	tube.dim()
	while tube.shining:
		await stepped
	tube.rush()
	await wait(40)
	_noise(10)
	await _until_still()
	fade(0, WHITE, 4)
	await lit()
	tube.stop()


func _cross_sky() -> void: ## `ball_flyby_phase.c`
	_begin(bottom)
	_paint_sky()
	_view.move_to(bottom)
	_view.aim(SKY_VIEW.x, SKY_VIEW.y)
	fade(WHITE, 0, 3)
	await wait(12)
	_noise(6)
	_ball.fly_off(_change_screen.bind(top, SKY_VIEW.z))
	await _until_still()
	_noise(7)
	await _until_over(_flash(Flash.SPARKLES, CENTRE, 0))
	fade(0, WHITE, 16)
	await lit()


func _pass_each_other() -> void: ## `wormhole_phase.c`
	_begin(top)
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.load(files, ARCHIVE, Member.PASSING_COLOURS, 0, 1)
		surface.layer(FARTHEST).load_tiles(files, ARCHIVE, Member.PASSING)
		surface.layer(FARTHEST).load_map(files, ARCHIVE, Member.PASSING_MAP)
	var sent: Array[Gen4Sprite] = [_picture(given, top, 1), _picture(given, bottom, 1)]
	var received: Gen4Sprite = _picture(got, top, 2)
	received.flip_x = not bool(Gen4Mon.record(data, int(got["species"]), int(got["form"])).get("no_flip", false))
	fade(WHITE, 0, 8)
	await lit()
	for index: int in range(1, PASSING_STEPS + 1):
		var up: int = SENT_WAY.x + (SENT_WAY.y - SENT_WAY.x) * index / PASSING_STEPS
		sent[0].position = SENT_AT + Vector2i(0, up)
		sent[1].position = SENT_AT + Vector2i(0, up - Gen4Surface.SIZE.y)
		received.position = RECEIVED_AT + Vector2i(0, RECEIVED_WAY.x + (RECEIVED_WAY.y - RECEIVED_WAY.x) * index / PASSING_STEPS)
		await stepped
	_noise(3)
	fade(0, WHITE, 16)
	await lit()


func _picture(record: Dictionary, surface: Gen4Surface, priority: int) -> Gen4Sprite: ## Out of sight.
	var drawn: Array = Gen4SummaryRules.picture(data, record)
	var out: Gen4Sprite = surface.sprite(drawn[0], 0, Vector2i(0, -Gen4Surface.SIZE.y), priority)
	out.palette = Gen4Palette.new(Gen4Palette.ROW)
	out.palette.put(drawn[1])
	return out


# --- And back ---------------------------------------------------------------------------------------------------------

func _come_from_sky() -> void: ## `receive_ball_phase.c`
	_begin(top)
	_paint_sky()
	_view.move_to(top)
	_view.aim(SKY_VIEW.x, SKY_VIEW.y)
	_view.tip(SKY_VIEW.z)
	fade(WHITE, 0, 8)
	await lit()
	await _until_over(_flash(Flash.SPARKLES, CENTRE, 1))
	_noise(5)
	_ball.fly_in(_change_screen.bind(bottom, -SKY_VIEW.z))
	await _until_still()
	fade(0, WHITE, 16)
	await lit()


func _come_out_of_tube() -> void: ## `pokemon_reveal_phase.c`
	_begin(top)
	var tube := Gen4TradeTube.new(self, Member.TUBE_END, _hour, top)
	tube.stand(-384, -192)
	top.layer(Gen4TradeTube.LIGHTS).scroll.y = 67
	_view.move_to(top)
	_view.aim(0, Gen4TradeView.HALF_OF_VIEW, true)
	_view.at = Vector3i(0, 140 * NdsFixed.ONE, 0)
	_view.size = 0x2000
	_view.shown = true
	_ball.whirl()
	fade(WHITE, 0, 8)
	await lit()
	_ball.lower(50 * NdsFixed.ONE, 16)
	await wait(9)
	await tube.slide(384, 20)
	await _until_still()
	tube.shine(-1)
	await wait(31)
	await _ball.appear(Gen4TradeView.SOLID, 0, 40)
	tube.dim()
	while tube.shining:
		await stepped
	tube.zoom(NdsFixed.ONE, 1024, Vector2(128, 56))
	await wait(14)
	fade(0, DARK, 8)
	while fading() or tube.coming:
		await stepped
	_ball.whirling = false
	tube.stop()


func _receive(fanfare: StringName) -> void: ## `receive_phase.c`. The bottom screen stays dark.
	_begin(top)
	_paint_room(top)
	var mon: Gen4BattleMon = _show_mon(got)
	mon.hidden = true
	_view.move_to(top, 1)
	_view.aim(0)
	_view.edged = false
	_view.at = Vector3i(0, 77824, 491520)
	_view.turned.y = 0xF000
	fade(DARK, 0, 16, 1, Callable(), [top])
	await lit()
	_flash(Flash.STILL, STAND, 2)
	_ball.strike(_glow.bind(0, 16, 4))
	while _ball.busy or _glowing:
		await stepped
	_view.shown = false
	_flash(Flash.CLOSES, FLASH_AT, 1)
	await wait(11)
	mon.hidden = false
	await _glow(16, 0, 6)
	if not bool(got["egg"]):
		greet(mon)
	await wait(43)
	_say(Entry.CAME)
	sounds.append({"kind": "fanfare", "id": fanfare})
	await _hear_out(60)
	_say(Entry.TAKE_CARE)
	await _hear_out(60)
	_hush()
	await wait(11)
	fade(0, DARK, 16, 1, Callable(), [top])
	await lit()


func _hear_out(steps: int) -> void:
	await wait(steps)
	while playing(&"fanfare"):
		await stepped
