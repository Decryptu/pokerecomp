class_name Gen4DiplomaPage
extends Gen4Page

## A finished Pokédex's certificate, or HeartGold's for a Pokémon with all its Shiny Leaves,
## coming down from one screen to the other (`diploma.c`, `certificates_app.c`).

enum Kind { REGION, NATIONAL, LEAVES }
enum Phase { STILL, DOWN, OVER }

const ARCHIVE: StringName = &"syoujyou"
const BANKS: Dictionary = {&"diamond": 1, &"platinum": 1, &"heartgold": 4}
const PAPER_LAYER: int = 1
const TEXT_LAYER: int = 0
const BEHIND_LAYER: int = 3
const TEXT_ROW: int = 2
const HOLD: int = 60
const PACE: int = 4
const NAME: int = 0
const MAKER: int = 3
const TEXTS: Array = [[NAME, 1], [NAME, 2], [4, 5]]
const PLACES: Array = [[Vector2i(48, 32), Vector2i(64, 64)], [Vector2i(48, 32), Vector2i(64, 64)], [Vector2i(0, 36), Vector2i(0, 56)]]
const MAKER_AT := Vector2i(138, 144)
const PAIR_AT: Array[Vector2i] = [Vector2i(116, 180), Vector2i(140, 180)] ## The feet of the player and of the Pokémon.
const PLAYERS: Array[int] = [69, 70] ## In `mmodel`, as [constant FOLLOWERS].
const FOLLOWERS: int = 297
const PLAYER_PICTURE: int = 27 ## The 21st in the file, whose list names some twice.
const FOLLOWER_PICTURE: int = 2

var state: Gen4State
var _kind: Kind
var _phase: Phase = Phase.STILL
var _held: int = 0
var _down: int = 0
var _pairs: Array[Gen4Sprite] = [] ## Two on each screen.


func _init(game_data: GameData, game_state: Gen4State, kind: Kind) -> void:
	super(game_data)
	state = game_state
	_kind = kind
	var kinds: int = 3 if Gen4Layout.family(data.id) == &"heartgold" else 2 ## The archive holds as many of each file.
	for screen: Gen4Surface in [top, bottom]:
		screen.layer(BEHIND_LAYER).load_tiles(files, ARCHIVE, kinds + kind)
		screen.layer(BEHIND_LAYER).load_map(files, ARCHIVE, kinds * 5 + kind)
		screen.layer(PAPER_LAYER).resize(32, 64)
		screen.layer(PAPER_LAYER).load_tiles(files, ARCHIVE, kind)
		screen.layer(PAPER_LAYER).load_map(files, ARCHIVE, kinds * 4 + kind)
		screen.layer(PAPER_LAYER).repaint(Rect2i(0, 0, 32, 24), 1)
		screen.colours.load(files, ARCHIVE, kinds * 3 + kind, 0, 1)
		screen.colours.load(files, ARCHIVE, kinds * 2 + kind, 1, 1)
		screen.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW)
		_write(screen)
		if kind == Kind.LEAVES:
			_stand(screen)
	_place()
	fade(DARK, 0)


func _write(screen: Gen4Surface) -> void:
	var font: Gen4Font = Gen4Font.of(data)
	var texts: PackedStringArray = data.gen4_text(BANKS[Gen4Layout.family(data.id)])
	var leader: Dictionary = Gen4FieldFollower.leader(state.party)
	var words: Dictionary = {0: state.player_name, 1: leader.get("nickname", "")}
	var window: Gen4Window = screen.window(TEXT_LAYER, Rect2i(0, 0, 32, 24), TEXT_ROW)
	window.colours(1, 2, 0)
	for index: int in 2:
		var at: Vector2i = PLACES[_kind][index]
		window.write(font, Gen4Text.filled(texts[TEXTS[_kind][index]], words), at.x, at.y)
	if _kind != Kind.LEAVES:
		window.write(font, texts[MAKER], MAKER_AT.x, MAKER_AT.y)


func _stand(screen: Gen4Surface) -> void: ## The player and who walks behind them, as they are on the maps.
	var leader: Dictionary = Gen4FieldFollower.leader(state.party)
	var members: Array[int] = [PLAYERS[state.gender], FOLLOWERS + Gen4FieldFollower.picture(data, leader)]
	for index: int in members.size():
		var textures: NdsTexture = NdsTexture.open(files.member(&"mmodel", members[index]))
		var number: int = [PLAYER_PICTURE, FOLLOWER_PICTURE][index]
		var size: Vector2i = textures.size(number)
		var palette: int = int(index == 1 and Gen4Mon.is_shiny(leader))
		var colours: PackedByteArray = textures.colours(palette, textures.format(number), true)
		for colour: int in Gen4Palette.ROW:
			screen.sprite_colours.set_colour((TEXT_ROW + index) * Gen4Palette.ROW + colour, Color8(colours[colour * 4], colours[colour * 4 + 1], colours[colour * 4 + 2]))
		var sprite: Gen4Sprite = screen.sprite(Gen4Cells.picture(textures.indices(number), size.x, size.y), 0, PAIR_AT[index], 0, index)
		sprite.row = TEXT_ROW + index
		_pairs.append(sprite)


func _place() -> void: ## The bottom screen shows what is a screen's height further down.
	for screen: int in 2:
		var surface: Gen4Surface = [top, bottom][screen]
		var up: int = _down - Gen4Surface.SIZE.y * screen
		surface.layer(PAPER_LAYER).scroll.y = -up
		surface.layer(TEXT_LAYER).position.y = up
		for index: int in _pairs.size() / 2:
			var sprite: Gen4Sprite = _pairs[screen * 2 + index]
			sprite.position.y = PAIR_AT[index].y + up + sprite.cells.offset(0).y


func step(pad: Gen4Pad) -> void:
	match _phase:
		Phase.STILL when not fading():
			_held += 1
			if _held > HOLD:
				_phase = Phase.DOWN
		Phase.DOWN:
			_down = mini(_down + PACE, Gen4Surface.SIZE.y)
			_place()
			if _down == Gen4Surface.SIZE.y:
				_phase = Phase.OVER
		Phase.OVER when pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched:
			leave()
