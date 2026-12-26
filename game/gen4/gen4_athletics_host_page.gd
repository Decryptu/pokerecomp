class_name Gen4AthleticsHostPage
extends Gen4ScenePage

## What the ceremonies of a Pokéathlon and the standings between its events share: the announcer, the four trainers
## and what is said in the message box, which goes on by itself after a pause.

const GRAPHICS: StringName = &"a/1/5/4"
const PERSON: Array[int] = [9, 10, 11] ## Characters, cells and sequences.
const PEOPLE: StringName = &"mmodel"
const OWN: Array[int] = [99, 100] ## `mmodel` members of the player's two looks.
const ANNOUNCER: int = 189
const TEXTS: int = 309
const PAUSE: int = 20
const TEAMS: int = Gen4AthleticsRun.TEAMS
enum Pose { AWAY = 0, FACING = 11, OWN_FACING = 27 }

var run: Gen4AthleticsRun
var texts: PackedStringArray


func _init(game_state: Gen4State, of: Gen4AthleticsRun) -> void:
	super(of.data, game_state)
	run = of
	texts = data.gen4_text(TEXTS)
	talk.colours = Gen4Font.text_colours(data)


func person(who: int, pose: Pose, at: Vector2i, screen: Gen4Surface, priority: int = 1, order: int = 1) -> Gen4Sprite: ## [param who]: `mmodel` member.
	var out: Gen4Sprite = screen.sprite(Gen4Cells.open(files, GRAPHICS, PERSON[0], PERSON[1], PERSON[2]), 0, at, priority, order)
	out.speed = Gen4Sprite.SPEED
	strike(out, who, pose)
	return out


func strike(sprite: Gen4Sprite, who: int, pose: Pose) -> void: ## `ov96_021EEA94`: a picture of a person of the field.
	var pictures: NdsTexture = NdsTexture.open(files.member(PEOPLE, who))
	var size: Vector2i = pictures.size(pose)
	var cells: Gen4Cells = Gen4Cells.open(files, GRAPHICS, PERSON[0], PERSON[1], PERSON[2]).one_row()
	cells.pixels = Nds2d.image_to_tiles(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, pictures.indices(pose)))
	sprite.change_cells(cells)
	var colours := Gen4Palette.new(Gen4Palette.ROW)
	colours.put(pictures.colours(0, pictures.format(pose), true), 0, Gen4Palette.ROW)
	sprite.palette = colours


func trainer(team: int) -> int:
	return OWN[clampi(state.gender, 0, 1)] if team == 0 else _model(int(run.teams[team]["picture"]))


func _model(graphics: int) -> int: ## The `mmodel` member a map person's pictures are in.
	var rows: PackedByteArray = files.member(&"table/object_sprites")
	for at: int in range(0, rows.size() - 6, 6):
		if rows.decode_u16(at) == graphics:
			return rows.decode_u16(at + 2)
	return ANNOUNCER


func turn(sprite: Gen4Sprite, team: int, to_us: bool) -> void:
	strike(sprite, trainer(team), Pose.AWAY if not to_us else Pose.OWN_FACING if team == 0 else Pose.FACING)


func tell(entry: int, slots: Dictionary = {}) -> void:
	await tell_line(texts[entry], slots)


func tell_line(text: String, slots: Dictionary = {}) -> void:
	await say(Gen4Text.filled(text, slots))
	await wait(PAUSE)


func mon_name(who: Vector2i) -> String: ## A team, and which of its three.
	return run.teams[who.x]["mons"][who.y]["nickname"]


func words(bank: int, entry: int) -> String:
	return data.gen4_text(bank)[entry]
