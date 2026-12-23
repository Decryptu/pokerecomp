class_name Gen3StorageCursor
extends RefCounted # The PC hand: `SetCursorPosition`'s places, `UpdateCursorPos`' glide and `HandleInput`'s directions.

enum Area { BOX, PARTY, TITLE, BUTTONS }
enum Hand { BOUNCE, STILL, OPEN, FIST }

const PARTY_CANCEL: int = Gen3Mon.PARTY_SIZE
const STEPS: int = 6
const BOUNCE_FRAMES: int = 30
const DEPTH: int = 8 # How far the hand dips to take or leave a Pokémon.
const FIXED: int = 256
const WRAP_DISTANCE: int = 192

var area: Area = Area.BOX
var slot: int = 0
var at := Vector2i.ZERO # The hand sprite's centre.
var dip: int = 0
var hand: Hand = Hand.BOUNCE
var flipped: bool = false
var holding: bool = false # A held Pokémon keeps the fist closed and the button row lower.
var party_return: int = 1 # `cursorPrevHorizPos`.
var _clock: int = 0
var _steps: int = 0
var _flip: int = 0
var _pen := Vector2i.ZERO
var _speed := Vector2i.ZERO
var _to_area: Area = Area.BOX
var _to_slot: int = 0


static func place(to_area: Area, to_slot: int, held: bool = false) -> Vector2i: # `GetCursorCoordsByPos`.
	match to_area:
		Area.BOX: return Vector2i(to_slot % Gen3Storage.COLUMNS * 24 + 100, to_slot / Gen3Storage.COLUMNS * 24 + 32)
		Area.PARTY:
			if to_slot == 0:
				return Vector2i(104, 52)
			return Vector2i(152, 132 if to_slot == PARTY_CANCEL else (to_slot - 1) * 24 + 4)
		Area.TITLE: return Vector2i(162, 12)
	return Vector2i(to_slot * 88 + 120, 8 if held else 14)


func jump(to_area: Area, to_slot: int) -> void:
	area = to_area
	slot = to_slot
	at = place(area, slot, holding)
	flipped = area == Area.BUTTONS


func go(to_area: Area, to_slot: int, wrap: Vector2i = Vector2i.ZERO, flip: bool = false) -> void:
	_to_area = to_area
	_to_slot = to_slot
	_steps = STEPS * (1 if wrap == Vector2i.ZERO else 2)
	_flip = _steps / 2 if flip else 0
	var distance: Vector2i = place(to_area, to_slot, holding) + wrap * WRAP_DISTANCE - at
	_speed = distance * FIXED / _steps
	_pen = at * FIXED
	if not holding:
		hand = Hand.STILL


func moving() -> bool:
	return _steps > 0


func shadowed() -> bool: # The shadow lies on box places only, and leaves as soon as the hand does.
	return area == Area.BOX and (not moving() or _to_area == Area.BOX)


func step() -> bool: # `UpdateCursorPos`; false on the frame the hand is in place.
	if _steps == 0:
		return false
	_steps -= 1
	if _flip > 0:
		_flip -= 1
		if _flip == 0:
			flipped = not flipped
	if _steps > 0:
		_pen += _speed
		at = Vector2i(_pen.x >> 8, _pen.y >> 8)
		if at.x > 256:
			at.x -= 192
		elif at.x < 64:
			at.x += 192
		if at.y > 176:
			at.y -= 192
		elif at.y < -16:
			at.y += 192
		return true
	area = _to_area
	slot = _to_slot
	at = place(area, slot, holding)
	if not holding:
		set_hand(Hand.BOUNCE)
	return false


func animate() -> void:
	_clock += 1


func set_hand(to: Hand) -> void:
	hand = to
	_clock = 0


func frame() -> int: # The sheet's 32x32 cell.
	if hand == Hand.BOUNCE:
		return _clock / BOUNCE_FRAMES & 1
	return 0 if hand == Hand.STILL else int(hand)


func input(repeated: Array[int], pressed: Array[int], sideways_wraps: bool) -> bool: # A direction or START; true when the hand set off.
	match area:
		Area.BOX: return _box_input(repeated, pressed)
		Area.TITLE: return _title_input(repeated)
		Area.BUTTONS: return _button_input(repeated, sideways_wraps)
	return _party_input(repeated)


func _box_input(repeated: Array[int], pressed: Array[int]) -> bool:
	var column: int = slot % Gen3Storage.COLUMNS
	var last: int = Gen3Storage.COLUMNS - 1
	if PokeButton.UP in repeated:
		if slot >= Gen3Storage.COLUMNS:
			go(Area.BOX, slot - Gen3Storage.COLUMNS)
		else:
			go(Area.TITLE, 0)
	elif PokeButton.DOWN in repeated:
		if slot + Gen3Storage.COLUMNS < Gen3Storage.SLOTS:
			go(Area.BOX, slot + Gen3Storage.COLUMNS)
		else:
			go(Area.BUTTONS, column / 3, Vector2i(0, 1), true)
	elif PokeButton.LEFT in repeated:
		go(Area.BOX, slot - 1 if column > 0 else slot + last, Vector2i(0 if column > 0 else -1, 0))
	elif PokeButton.RIGHT in repeated:
		go(Area.BOX, slot + 1 if column < last else slot - last, Vector2i(0 if column < last else 1, 0))
	elif PokeButton.START in pressed:
		go(Area.TITLE, 0)
	return moving()


func _title_input(repeated: Array[int]) -> bool:
	if PokeButton.UP in repeated:
		go(Area.BUTTONS, 0, Vector2i.ZERO, true)
	elif PokeButton.DOWN in repeated:
		go(Area.BOX, 2)
	return moving()


func _button_input(repeated: Array[int], sideways_wraps: bool) -> bool: # Ruby's hand flies off the edge from one button to the other.
	if PokeButton.UP in repeated:
		go(Area.BOX, Gen3Storage.SLOTS - (Gen3Storage.COLUMNS if slot == 0 else 1), Vector2i(0, -1), true)
	elif PokeButton.DOWN in repeated or PokeButton.START in repeated:
		go(Area.TITLE, 0, Vector2i.ZERO, true)
	elif PokeButton.LEFT in repeated:
		go(Area.BUTTONS, slot ^ 1, Vector2i(-1 if slot == 0 and sideways_wraps else 0, 0))
	elif PokeButton.RIGHT in repeated:
		go(Area.BUTTONS, slot ^ 1, Vector2i(1 if slot == 1 and sideways_wraps else 0, 0))
	return moving()


func _party_input(repeated: Array[int]) -> bool: # Right from a side slot, which leaves the party, is the page's.
	if PokeButton.UP in repeated:
		go(Area.PARTY, posmod(slot - 1, PARTY_CANCEL + 1))
	elif PokeButton.DOWN in repeated:
		go(Area.PARTY, (slot + 1) % (PARTY_CANCEL + 1))
	elif PokeButton.LEFT in repeated and slot != 0:
		party_return = slot
		go(Area.PARTY, 0)
	elif PokeButton.RIGHT in repeated and slot == 0:
		go(Area.PARTY, party_return)
	return moving()
