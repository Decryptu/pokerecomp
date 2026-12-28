class_name Gen5MoviePage
extends Gen5StoryPage

## What a cartridge of Unova shows before its title (`game_boot_proc.c`, `cdemo_main.c`): who made it, then its films. A, B or START ends a film,
## and the last one's end is the page's.

const TITLES: StringName = &"titledemo"
const NOTICES: StringName = &"copyright"
const LOGO: Array = [&"cdemo_gflogo", 151, &"SEQ_BGM_GF_LOGO", 0, 42] ## An archive, its pictures, a song, and the frames before and after.
const FILMS: Dictionary[StringName, Array] = {
	Gen5Layout.FIRST: [LOGO, [&"opening_frames", 670, &"SEQ_BGM_TITLE", 80, 20], [&"cdemo_openingsw", 174, &"SEQ_BGM_TITLE01", 0, 0]],
	Gen5Layout.SECOND: [LOGO, [&"cdemo_openingsw", 626, &"SEQ_BGM_TITLE01", 0, 0]],
}
const SHOWN: int = 90
const PAUSE: int = 30
const SLOWNESS: int = 2
const CUT: int = 8 ## Frames of a song nobody waits for.

var _skips: bool = false


func _tell() -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.load(files, TITLES, 11)
		paint(surface, 1, TITLES, 12, 13 if surface == top else 14)
	await _show_notice(WHITE)
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.load(files, NOTICES, 0)
		paint(surface, 1, NOTICES, 1 if surface == top else 3, 2 if surface == top else 4)
	await _show_notice(DARK)
	for surface: Gen4Surface in [top, bottom]:
		surface.clear()
		surface.brightness = 0
	for row: Array in FILMS[Gen5Layout.family(data.id)]:
		await _show_film(row)
	finish({"skipped": _skips})


func _show_notice(from: int) -> void:
	shade(from, 0, SLOWNESS)
	await shaded()
	for index: int in SHOWN / 2:
		await stepped
		if from == WHITE and _is_stopped():
			break
	shade(0, DARK, SLOWNESS)
	await shaded()
	await wait(PAUSE)


func _is_stopped() -> bool:
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.hit(PokeButton.START)


func _show_film(row: Array) -> void:
	_skips = false
	title_music(row[2])
	for index: int in int(row[3]) / 2:
		await stepped
		if _is_stopped():
			_skips = true
			break
	var film := Gen5Film.new(files, row[0], row[1])
	top.add_child(film)
	while not _skips and film.step():
		await stepped
		_skips = _is_stopped()
	film.queue_free()
	if not _skips:
		await wait(int(row[4]))
	sounds.append({"kind": "stop_music", "frames": CUT if _skips else 0})
	await wait(CUT)
