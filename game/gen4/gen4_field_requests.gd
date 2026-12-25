class_name Gen4FieldRequests
extends RefCounted
## What [Gen4Field] and its scripts ask of the page: every kind of row [method Gen4Field.take] gives, with its keys.
## A key marked `?` is not always there. A kind in [constant ANSWERS] keeps the field waiting until
## [method Gen4Field.answer]; the others go on by themselves.

const KEYS: Dictionary[String, String] = {
	"map": "map matrix weather? camera? again?", ## Another land, or the same one after a full screen (`again`).
	"zone": "map weather", ## A step onto another map of the same land.
	"weather": "weather",
	"place_name": "map",
	"hide_place_name": "",
	"step": "", ## The player reached another square.
	"poison": "",
	"start_menu": "",
	"title": "", ## Back to the title screen.

	"open_box": "",
	"say": "text instant? auto? fixed? font?", ## Not waited for when `instant`.
	"close_box": "keep?",
	"hush": "", ## The box stays, without its arrow.
	"wait_mark": "on",
	"notice": "text", ## A message outside any script.
	"sign": "type picture",
	"slide": "up",
	"yes_no": "",
	"choose": "rows x? y? at cancel right? across? list? wide? helps? place? top? touch?", ## `rows` are `[text, value]`.
	"lower_menu": "on", ## HeartGold's touch screen buttons.
	"purse": "what x y amount", ## `money`, `coins`, `points`, `athlete_points` or `savings`.
	"close_purse": "what",
	"amount": "most saves", ## How much money goes to mother, or comes back.
	"shards": "x y costs",
	"close_shards": "",
	"floor": "x y title floor", ## The lift's.
	"save_info": "map",
	"close_save_info": "",
	"picture": "species gender form personality",
	"picture_moves": "",
	"wait_picture": "",
	"close_picture": "",

	"fade": "out steps frames type white",
	"camera_shake": "across down frames times",
	"camera_shift": "by",
	"camera_zoom": "nearer",
	"cut_in": "slot fly?", ## The Pokémon that uses a move on the map.
	"warp_effect": "out",
	"travel": "how out", ## Fly, Teleport, Dig, an Escape Rope or a Warp Panel.
	"field_effect": "effect object? x? z? from_x? from_z? tall? still? mud? at? ground? shake? what?",
	"emote": "object emote",
	"prop_add": "tag model at",
	"prop_animation": "tag model block index animation ended?", ## [method Gen4FieldProps.done] when it is over.
	"prop_rest": "tag",
	"prop_remove": "tag",
	"sweet_scent": "",
	"honey_tree": "shakes",
	"fishing": "state rod",
	"boat": "way",
	"lookout": "stops",
	"binoculars": "",
	"cinematic": "what part",
	"phone_rings": "on caller",
	"poketch": "on",
	"journal": "event about",

	"battle": "setup effect",
	"black_out": "text",
	"party": "how slot? rank? type?",
	"bag": "berries",
	"naming": "what mon?", ## `pokemon`, `rival` or `tablet`.
	"mart": "what stock",
	"save": "",
	"screen": "screen slot? moves? reminds? learning? given? got? with? part? again? red? item? caller? about? script? mode? many? give? wall? page? dex? machine? photo? which? theme? item?",
	"follower_talk": "species slot",

	"sound": "id",
	"stop_sound": "id",
	"adjust_sound": "id volume",
	"player_volume": "player volume",
	"cry": "species",
	"fanfare": "id",
	"music": "id",
	"scene": "scene id",
	"field_music": "id",
	"stop_music": "",
	"pause_music": "",
	"resume_music": "",
	"fade_out_music": "frames volume?",
	"fade_in_music": "frames volume from_silence",
	"fade_to_music": "id frames fade_in",
}

const NOTHING: String = "null, once it is over"
const ANSWERS: Dictionary[String, String] = {
	"start_menu": "null, or what was chosen: {script}, {item}, {slot, move} or {slot, fly}",
	"say": "null, once it was read",
	"notice": "null, once it was read",
	"yes_no": "1 for yes, 0 for no",
	"choose": "the row's value, -2 for B; [value, top, at] with `place`",
	"amount": "the sum, 0 for none",
	"wait_picture": NOTHING,
	"cut_in": NOTHING,
	"warp_effect": NOTHING,
	"travel": NOTHING,
	"sweet_scent": NOTHING,
	"boat": NOTHING,
	"lookout": NOTHING,
	"binoculars": NOTHING,
	"cinematic": NOTHING,
	"follower_talk": NOTHING,
	"battle": "the results of the battle, its evolutions already shown",
	"black_out": NOTHING,
	"party": "the slot, {slot, summary}, or -1",
	"bag": "the item, 0 for none",
	"naming": "the text, empty for none",
	"mart": "how many purchases were made",
	"save": "whether it was saved",
	"screen": "what it chose: a species for `starter`, a move's place for `choose_move`, a slot, or null",
}
