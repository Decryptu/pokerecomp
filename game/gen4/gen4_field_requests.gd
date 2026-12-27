class_name Gen4FieldRequests
extends RefCounted
## What [Gen4Field] and its scripts ask of the page: every kind of row [method Gen4Field.take] gives, with its keys.
## A key marked `?` is not always there. A kind in [constant ANSWERS] keeps the field waiting until
## [method Gen4Field.answer]; the others go on by themselves.

const KEYS: Dictionary[String, String] = {
	"map": "map matrix weather? camera? again?", ## Another land, or the same one after a full screen (`again`).
	"zone": "map weather", ## A step onto another map of the same land.
	"weather": "weather at_once?",
	"place_name": "map",
	"hide_place_name": "",
	"place_picture": "map part", ## What is seen before one of Johto's caves, by [enum Gen4FieldClock.Part].
	"place_picture_goes": "", ## It fades over the map.
	"step": "", ## The player reached another square.
	"poison": "",
	"start_menu": "",
	"title": "", ## Back to the title screen.

	"open_box": "",
	"say": "text instant? auto? fixed? font?", ## Not waited for when `instant`.
	"close_box": "keep?",
	"hush": "", ## The box stays, without its arrow.
	"wait_mark": "on",
	"notice": "text keep?", ## A message outside any script; with `keep` its box stays, and only A goes on.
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
	"carving": "wall", ## What the Ruins of Alph have written on a wall, until A.
	"cup": "area lines", ## A Colosseum cup's rules, until `close_purse`.
	"wait_press": "",
	"athlete_data": "part", ## A third of the Pokéathlon's Data Cards, until a press.

	"fade": "out steps frames type white",
	"flash": "bright frames sound", ## A camera's, down from `bright` sixteenths of white.
	"camera_shake": "across down frames times",
	"camera_shift": "by",
	"camera_zoom": "nearer",
	"camera_late": "on", ## Whether it follows the player's height some steps late, as it does unless told.
	"camera_lean": "angles distance? half_view? clip?", ## The Distortion World's, in 65536ths of a turn.
	"edges": "colours", ## What edges are drawn in there, as [method NdsEdgeLines.paint] takes them.
	"abyss": "dark? turning?", ## What is behind that world, `dark` sixteenths of it, its clouds [enum Gen4FieldPuzzleDistortionSky.Turning]; none without them.
	"mount": "angles? orbit? south? bob?", ## What the player surfs on is held so, on that world's waterfall; as it swims without them.
	"floor_show": "map lands at at_once?", ## One of its floors: a matrix's lands with their corner, in tiles. [method Gen4MapView.add_floor].
	"floor_hide": "map",
	"camera_keep": "", ## Where the ones below count from, and what `camera_back` gives back.
	"camera_go": "offset angle half_view distance clip", ## Turned by nothing but `angle`, down or up.
	"camera_path": "offset angle half_view distance frames clip?",
	"camera_back": "frames",
	"camera_roll": "turns frames",
	"leaves": "on",
	"cut_in": "slot fly? mate?", ## The Pokémon that uses a move on the map; the one behind the player, if it flies off itself.
	"warp_effect": "out",
	"travel": "how out mate?", ## Fly, Teleport, Dig, an Escape Rope or a Warp Panel; the Pokémon that goes along.
	"alarm": "", ## The red light of Team Rocket's hideout.
	"departure": "object mount", ## Lance's, on his Dragonite.
	"field_effect": "effect object? x? z? from_x? from_z? tall? still? mud? at? ground? shake? what? white? by?",
	"emote": "object emote", ## 0 seen, 1 seen again, then a following Pokémon's fourteen feelings.
	"prop_add": "tag model at turn? moves? bright? number?", ## With `moves` the model and those animations are members of `fldeff`, out of the fog when `bright`, of the polygon `number` if it is not -1.
	"prop_place": "tag block index at? turn? stretch? shown? pace? alpha?", ## What changes of it, in units, 65536ths of a turn, pictures a frame and 31sts.
	"prop_animation": "tag model block index animations of? loops? reversed? ended?", ## None: it stands as it was made. [method Gen4FieldProps.done] when all are over, never with `loops` 0.
	"prop_rest": "tag block? index? bare?", ## Its last picture stays unless `bare`.
	"prop_remove": "tag",
	"model_add": "tag archive model animations at loops? stays? shown? plays? span? size? faces? over?", ## Outside the land, until all its animations have played `loops` times, 0 for ever; `span` are the pictures it goes round in. With `faces` it stands up before the camera, and `over` is the [Gen4Object] that `at` is counted from.
	"model_set": "tag shown? plays? stays? span? size? at?",
	"model_remove": "tag",
	"lamps": "models", ## Props that lift the fog behind them.
	"light": "number", ## The land's, by another file than the area's.
	"fog": "colour slope offset table people lead? clip? spares?", ## Over the land alone without `people`, who are drawn `lead` nearer; `spares` are the sprites it leaves alone.
	"sweet_scent": "",
	"honey_tree": "shakes",
	"fishing": "state rod",
	"boat": "way",
	"lookout": "stops",
	"binoculars": "",
	"cinematic": "what part leaves?", ## `leaves`: the field is taken down for it.
	"pillar": "part", ## A scene over the Spear Pillar is begun, or asked for: see [Gen4FieldPillarShows].
	"underground_way": "how", ## The player's own picture, `sink`, `land`, `rise` or `emerge`: see [Gen4UndergroundHole]; the wipes `leave` and `arrive` of a Secret Base.
	"underground_map": "on", ## The upper screen down there.
	"underground_line": "text", ## One it tells.
	"underground_menu": "",
	"underground_list": "rows area? helps? prices? price_title? title? title_area? place? arrows? moves? moved? dull? silent? stays? stays_for?", ## See [Gen4UndergroundList]: `[text, value]`, what is told of each, its price, the pocket whose things SELECT moves about and who is told of it, and the values chosen without a sound or until the next list.
	"underground_record": "lines", ## `[text, x, y]` in a window over the lower screen, until A or B.
	"underground_decorate": "", ## The Secret Base, until the player is done: see [Gen4UndergroundDecorating].
	"underground_trap": "trap with", ## Its number, and rows of models that the flash shows; until its effect lets go of the player, or begins on the map.
	"scene_light": "to", ## The map alone gets lighter or darker, by sixteenths.
	"touch_radar": "at",
	"mining": "wall", ## The [Gen4Mining] to dig into.
	"poketch": "", ## The watch takes the place of the closed cover.

	"battle": "setup effect",
	"voyage": "by way hour", ## By `&"train"` or `&"ship"`, out of Johto or back.
	"bug_catch": "mon kept", ## The Bug-Catching Contest's: which of the two stays; the first catch is only shown.
	"black_out": "text",
	"party": "how slot? rank? type?",
	"bag": "berries",
	"naming": "what mon?", ## `pokemon`, `rival` or `tablet`.
	"mart": "what stock",
	"save": "",
	"screen": "screen slot? moves? reminds? learning? given? got? with? part? again? red? item? caller? about? script? mode? many? give? wall? page? dex? machine? photo? which? peer? theme? item? picture? room? contest? course? advanced? refused? left? at?",

	"sound": "id with_song? for_ever?",
	"stop_sound": "id frames?",
	"move_volume": "volume frames id?",
	"adjust_sound": "id volume",
	"player_volume": "player volume",
	"cry": "species form? variation? own?",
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
	"underground_list": "[value, place], the value -2 for B",
	"underground_record": NOTHING,
	"underground_decorate": NOTHING,
	"underground_trap": NOTHING,
	"choose": "the row's value, -2 for B; [value, top, at] with `place`",
	"amount": "the sum, 0 for none",
	"wait_picture": NOTHING,
	"carving": NOTHING,
	"cup": NOTHING,
	"wait_press": NOTHING,
	"athlete_data": NOTHING,
	"cut_in": NOTHING,
	"warp_effect": NOTHING,
	"travel": NOTHING,
	"alarm": NOTHING,
	"departure": NOTHING,
	"sweet_scent": NOTHING,
	"boat": NOTHING,
	"lookout": NOTHING,
	"binoculars": NOTHING,
	"cinematic": NOTHING,
	"pillar": "1, once the scene it asks for is over",
	"battle": "the results of the battle, its evolutions already shown",
	"bug_catch": "whether the new one is kept",
	"voyage": NOTHING,
	"black_out": NOTHING,
	"party": "the slot, {slot, summary}, or -1",
	"bag": "the item, 0 for none",
	"naming": "the text, empty for none",
	"mart": "how many purchases were made",
	"save": "whether it was saved",
	"underground_way": NOTHING,
	"underground_map": NOTHING,
	"underground_menu": "a row of [Gen4UndergroundMenu], or `close`",
	"touch_radar": NOTHING,
	"mining": NOTHING,
	"poketch": NOTHING,
	"screen": "what it chose: a species for `starter`, a move's place for `choose_move`, a slot, what a Pokéathlon came to, or null",
}
