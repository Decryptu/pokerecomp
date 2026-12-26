class_name Gen4DressUp
extends RefCounted
## A Pokemon and the accessories put around it (`ov22_022578F4.c`): those that touch it, itself among them, and those that
## do not, each list from the nearest to the farthest.

const ROOM := Rect2i(138, 18, 108, 125) ## Where it stands on the lower screen.
const BESIDE_DEPTH: int = 8 ## How much deeper what does not touch it lies.
const PHOTO_SHIFT := Vector2i(-64, 40) ## From the lower screen to a photo.
const CONTEST_MOST: Array[int] = [5, 10, 15, 20] ## Accessories, by rank.
const FREE_MOST: int = 10

var mon: Gen4DressUpPiece
var most: int = 0
var count: int = 0
var on_mon: Array[Gen4DressUpPiece] = []
var beside: Array[Gen4DressUpPiece] = []
var backdrop: int = 0


func _init(of_mon: Gen4DressUpPiece, how_many: int) -> void:
	mon = of_mon
	mon.shown = true
	most = how_many
	on_mon = [mon]
	settle()


func settle() -> void: ## `ov22_02257B10`: the depths, each piece behind the one before.
	var depth: int = -1
	for piece: Gen4DressUpPiece in on_mon:
		piece.depth = depth
		depth -= 1
	depth -= BESIDE_DEPTH
	for piece: Gen4DressUpPiece in beside:
		piece.depth = depth
		depth -= 1


func find(pen: Vector2i) -> Gen4DressUpPiece: ## `ov22_02257C20`: the nearest one under the pen.
	for piece: Gen4DressUpPiece in on_mon + beside:
		if piece.under(pen):
			return piece
	return null


func lift(piece: Gen4DressUpPiece) -> void:
	on_mon.erase(piece)
	beside.erase(piece)
	if piece.kind == Gen4DressUpPiece.Kind.ACCESSORY:
		count -= 1
	settle()


func put(piece: Gen4DressUpPiece) -> bool: ## `ov22_02257A5C`: in front of all the others, unless there are enough already.
	if count >= most:
		return false
	(on_mon if _touches_mon(piece) else beside).push_front(piece)
	count += 1
	settle()
	return true


func put_mon() -> void: ## `ov22_022579D8`: behind what it wears.
	on_mon.append(mon)
	settle()


func _touches_mon(piece: Gen4DressUpPiece) -> bool: ## `ov22_02257DEC`
	return piece.points().any(func(point: Vector2i) -> bool: return Rect2i(Vector2i.ZERO, Gen4Surface.SIZE - Vector2i.ONE).has_point(point) and mon.opaque(point - mon.at))


func move_mon(to: Vector2i) -> void: ## `ov22_02258DAC`: once lifted, with all it wears, none of which may leave the room.
	var box := Rect2i(to + mon.inset, mon.area().size)
	_carry(to + _back(box))
	var back := Vector2i.ZERO
	for piece: Gen4DressUpPiece in on_mon:
		var by: Vector2i = _back(piece.area())
		back = Vector2i(by.x if absi(by.x) > absi(back.x) else back.x, by.y if absi(by.y) > absi(back.y) else back.y)
	_carry(mon.at + back)


static func _back(box: Rect2i) -> Vector2i: ## How far [param box] is to go back into the room.
	var out := Vector2i.ZERO
	for axis: int in 2:
		var before: int = ROOM.position[axis] - box.position[axis]
		var after: int = box.end[axis] - ROOM.end[axis]
		if before > 0:
			out[axis] = before
		elif after > 0:
			out[axis] = -after
	return out


func _carry(to: Vector2i) -> void: ## `ov22_02259074`
	var by: Vector2i = to - mon.at
	mon.at = to
	for piece: Gen4DressUpPiece in on_mon:
		piece.at += by


# --- The photo -------------------------------------------------------------------------------------------------

func worn() -> Array[Gen4DressUpPiece]: ## `ov22_02256F38`: all the accessories, those on the Pokemon first.
	return (on_mon + beside).filter(func(piece: Gen4DressUpPiece) -> bool: return piece.kind == Gen4DressUpPiece.Kind.ACCESSORY)


func held_fast() -> Array[Gen4DressUpPiece]: ## `ov22_0225768C`: only those that touch it, or touch one that does.
	var pieces: Array[Gen4DressUpPiece] = worn()
	var fast: Array[Gen4DressUpPiece] = on_mon.filter(func(piece: Gen4DressUpPiece) -> bool: return piece.kind == Gen4DressUpPiece.Kind.ACCESSORY)
	var next: int = 0
	while next < fast.size():
		for piece: Gen4DressUpPiece in pieces:
			if piece not in fast and fast[next].points().any(piece.rect().has_point):
				fast.append(piece)
		next += 1
	return pieces.filter(func(piece: Gen4DressUpPiece) -> bool: return piece in fast)


func photograph(photo: Gen4ContestPhoto, pieces: Array[Gen4DressUpPiece], shift: Vector2i = PHOTO_SHIFT) -> void:
	photo.at = mon.at + mon.size / 2 + shift
	photo.depth = mon.depth
	photo.worn.clear()
	for piece: Gen4DressUpPiece in pieces:
		photo.worn.append({"id": piece.id, "x": piece.at.x + shift.x, "y": piece.at.y + shift.y, "depth": piece.depth})
	photo.backdrop = backdrop
