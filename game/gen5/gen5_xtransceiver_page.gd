class_name Gen5XtransceiverPage
extends Gen5StoryPage

## A call that the story makes on the Xtransceiver (`local_tvt_sys.c`, `local_tvt_scriptmode.c`): a small script says who is on the
## line and who talks when. The first pair's name a place, the sequels' the zone each is in.

enum { END, TALK, WAIT, SOUND, HUSH } ## A script's commands.
const COMMAND: int = 4
const FADE: int = 3
const AFTER: int = 30 ## The sequels' line stays up a little, and closes with a sound.
const HANG_UP: StringName = &"SEQ_SE_SYS_72"
const FIRST_SCRIPT: int = 62 ## Members of `local_tvt`, from the call numbered 1 on.
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 191, Gen5Layout.SECOND: 384}
const BY_GENDER: Array[int] = [6, 9] ## The sequels' two strangers: these for a girl, and the next for a boy.
const UNKNOWN_NAME: int = 8
const NAMED: int = 9

var _field: Gen5Field
var _call: int
var _screen: Gen5CallScreen
var _is_first: bool


func _init(field: Gen5Field, call: int, other_colours: bool = false) -> void:
	super(field.data)
	_field = field
	_call = call
	_is_first = field.family == Gen5Layout.FIRST
	_screen = Gen5CallScreen.new(self, field.state, Gen5CallPlace.hour(field), other_colours and not _is_first)


func step(now: Gen4Pad) -> void:
	super(now)
	_screen.step(now)


func _tell() -> void:
	var script: PackedByteArray = files.unpacked(Gen5CallFace.ARCHIVE, FIRST_SCRIPT + _call) if _is_first else files.unpacked(&"local_tvt_script", _call - 1)
	var texts: PackedStringArray = data.gen4_text(TEXTS[_field.family] + _call)
	_screen.show(_people(script))
	fade(DARK, 0, FADE)
	await shaded()
	var at: int = Gen5CallScreen.FACES * (2 if _is_first else 3)
	while at < script.size() and script[at] != END:
		await _obey(script[at], script[at + 1], script[at + 2], texts)
		at += COMMAND
	if _is_first:
		_screen.talk.close_box()
	else:
		await wait(AFTER)
		sound(HANG_UP)
	leave({}, DARK, FADE)


func _obey(command: int, face: int, value: int, texts: PackedStringArray) -> void:
	match command:
		TALK:
			await _say(face, texts[value])
		WAIT:
			await wait(value)
		SOUND:
			sound(value)
		HUSH:
			while playing(&"effect"):
				await stepped


func _say(face: int, text: String) -> void:
	_screen.say(face, text)
	while _screen.talk.busy():
		await stepped
	_screen.quiet()


func _people(script: PackedByteArray) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index: int in Gen5CallScreen.FACES:
		var how: Dictionary = {"person": script[index]}
		if _is_first:
			how["place"] = script[Gen5CallScreen.FACES + index]
		else:
			how.merge(Gen5CallPlace.of(_field, script.decode_u16(Gen5CallScreen.FACES + index * 2)))
			if script[index] in BY_GENDER and _field.state.gender != 1:
				how["person"] += 1
			elif script[index] == Gen5CallScreen.STRANGER:
				how["name"] = _strangers_name()
		out.append(how)
	var is_pair: bool = script[2] == Gen5CallScreen.NOBODY and script[3] == Gen5CallScreen.NOBODY
	return out.slice(0, Gen5CallScreen.PAIR) if is_pair else out


func _strangers_name() -> int:
	return NAMED + int(_field.state.gender != 1) if Gen5CallBook.knows(_field.state, Gen5CallBook.Person.STRANGER) else UNKNOWN_NAME
