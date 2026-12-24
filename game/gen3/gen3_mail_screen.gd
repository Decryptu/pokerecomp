class_name Gen3MailScreen
extends Gen3MenuScreen # mail.c's letter. Options: `letter` ([method Gen3Mailbox.letter]'s row), or `mon` for the one it holds, or `item` for a sheet nobody has written on; `gender`. A or B closes it.

const FIRST_MAIL: int = 121 # `ITEM_ORANGE_MAIL`.
const BEAD: int = 6
const DREAM: int = 9
const COLUMNS: int = 2 # The ninth word is alone on its line.
const ROWS: int = 5
const LINE: int = 16
const PAPER_TILE: int = 1 # What the layer under the picture is filled with.
const GENDER_ENTRY: int = 10 # The two colours the player's gender picks.
const GENDER_COLORS: Array = [[0x6ACD, 0x51A5], [0x45FC, 0x38D4]]
const ICONS: Dictionary = {BEAD: Vector2i(96, 128), DREAM: Vector2i(40, 128)} # The designs that show who carries them.
const WORDS_AT: Dictionary = {&"ruby": Vector2i(24, 32), &"firered": Vector2i(32, 35), &"emerald": Vector2i(46, 24)}
const EMERALD_WORDS: Array[int] = [11, 9, 5, 8, 9, 5, 9, 13, 9, 9, 15, 5] # How much lower each design's words start.
const RUBY_SIGNATURES: Array[Vector2i] = [Vector2i(120, 120), Vector2i(120, 120), Vector2i(128, 120), Vector2i(120, 120), Vector2i(120, 120), Vector2i(128, 120),
	Vector2i(128, 120), Vector2i(120, 120), Vector2i(120, 120), Vector2i(120, 120), Vector2i(120, 128), Vector2i(120, 120)]
const FIRERED_SIGNATURES: Array[Vector2i] = [Vector2i(128, 120), Vector2i(134, 123), Vector2i(136, 120), Vector2i(134, 120), Vector2i(132, 123), Vector2i(138, 120),
	Vector2i(140, 120), Vector2i(140, 126), Vector2i(136, 120), Vector2i(134, 120), Vector2i(136, 128), Vector2i(136, 120)]
const EMERALD_SIGNATURES: Array[Vector2i] = [Vector2i(88, 7), Vector2i(96, 10), Vector2i(104, 12), Vector2i(96, 5), Vector2i(96, 10), Vector2i(112, 9),
	Vector2i(104, 12), Vector2i(104, 13), Vector2i(96, 9), Vector2i(96, 9), Vector2i(104, 17), Vector2i(96, 9)] # The width it is centred in and its row.
const EMERALD_SIGNATURE := Vector2i(120, 112)

var letter: Dictionary
var design: int
var written: bool # `hasText`.
var _sheet: Image


func _init(game_data: GameData, screen_options: Dictionary = {}) -> void:
	super(game_data, Gen3EventData.new(game_data.id), screen_options)
	help_for = Gen3HelpTopics.Context.PC_MAILBOX if options.get("pc_away", false) else Gen3HelpTopics.Context.BEDROOM_MAILBOX # Any letter takes the last PC's.
	var mon: Dictionary = options.get("mon", {})
	letter = options.get("letter", mon.get("mail", {}))
	written = not letter.is_empty()
	design = int(letter.get("item", options.get("item", mon.get("item", 0)))) - FIRST_MAIL
	if design < 0 or design >= Gen3MailAssets.DESIGNS:
		design = 0
		written = false
	fade_in(_run)


func _run() -> void:
	if PokeButton.A in pressed or PokeButton.B in pressed:
		leave({})


func draw(canvas: Gen3Canvas) -> void:
	if _sheet == null:
		_sheet = _drawn()
	canvas.draw(_sheet, Vector2i.ZERO)


func _drawn() -> Image: # Nothing on it moves.
	var assets: Gen3Assets = data.gen3_assets(&"mail")
	var palette: PackedInt32Array = Gen3Canvas.colors(assets.bytes("palette_%d" % design))
	for shade: int in 2:
		palette[GENDER_ENTRY + shade] = Gen3FieldVram.rgba(GENDER_COLORS[clampi(setting("gender"), 0, 1)][shade])
	var tiles: PackedByteArray = assets.bytes("tiles_%d" % design)
	var page := Gen3Canvas.new()
	var paper: Image = Gen3Canvas.tiles(tiles, palette, 1, PAPER_TILE, 1)
	for at: int in 30 * 20:
		page.draw(paper, Vector2i(at % 30, at / 30) * 8)
	page.draw(Gen3Canvas.tilemap(tiles, assets.bytes("map_%d" % design), palette, Vector2i(30, 20), {"stride": 32}), Vector2i.ZERO)
	if written:
		_write(page.image)
		_draw_icon(page)
	return page.image


func _write(page: Image) -> void: # `PrintMailText`: a line without words leaves no gap.
	var colors_at: int = design * Gen3MailAssets.ROW_BYTES + Gen3MailAssets.COLORS_AT
	var rows: PackedByteArray = data.gen3_assets(&"mail").bytes("rows")
	var ink := PackedInt32Array([Gen3FieldVram.rgba(rows.decode_u16(colors_at)), Gen3FieldVram.rgba(rows.decode_u16(colors_at + 2))])
	var at: Vector2i = WORDS_AT[engine] + Vector2i(0, EMERALD_WORDS[design] if engine == &"emerald" else 0)
	for line: String in Gen3EasyChat.new(data).lines(letter["words"], COLUMNS, ROWS):
		if not line.strip_edges(true, false).is_empty() and not line.begins_with(" "):
			font.draw(page, at, line, ink)
			at.y += LINE
	var signature: String = words("mail_from") + String(letter["name"])
	font.draw(page, _signature_at(signature), signature, ink)


func _signature_at(signature: String) -> Vector2i:
	if engine != &"emerald":
		return RUBY_SIGNATURES[design] if engine == &"ruby" else FIRERED_SIGNATURES[design]
	return EMERALD_SIGNATURE + Vector2i((EMERALD_SIGNATURES[design].x - font.width(signature)) / 2, EMERALD_SIGNATURES[design].y)


func _draw_icon(page: Gen3Canvas) -> void:
	var species: int = int(letter.get("species", 0))
	if ICONS.has(design) and species > 0:
		page.draw(Gen3Pictures.icon(data, {"species": species}), ICONS[design] - Vector2i(16, 16))
