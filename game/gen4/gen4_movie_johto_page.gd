class_name Gen4MovieJohtoPage
extends Gen4MoviePage

## HeartGold's and SoulSilver's opening movie (`IntroMovie_Main`), which a touch ends as well as a button, and which
## leaves white screens behind.


func _init(game_data: GameData) -> void:
	super(game_data, [Gen4MovieJohtoNotices, Gen4MovieJohtoMeadow, Gen4MovieJohtoLands, Gen4MovieJohtoRival, Gen4MovieJohtoStarters, Gen4MovieJohtoEnd])
	swapped = true
	left_as = WHITE
	rests = {631: 3, 879: 8, 1628: 3, 1872: 2}
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = DARK


func _is_stopped(pad: Gen4Pad) -> bool:
	return super(pad) or pad.touched
