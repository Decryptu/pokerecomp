class_name Gen5BallGauge
extends RefCounted

## A party's six balls on their bar, before a trainer sends someone out (`btlv_b_gauge.c`): they slide
## in past their places, one after the other, and come back to them.

enum Ball { NONE, WELL, FAINTED, AILING }
const MEMBERS := Vector4i(0x1CB, 0x1CD, 0x1CE, 0x1CC) ## Characters, cells, motion and colours, in the sequels' `batt_obj`.
const COUNT: int = 6
const BALLS: Array[Vector2i] = [Vector2i(166, 112), Vector2i(90, 40)] ## By side.
const BARS: Array[Vector2i] = [Vector2i(184, 120), Vector2i(56, 48)]
const ROLLING: Array[Array] = [[9, 3, 5, 4], [9, 0, 2, 1]] ## Sequences by side and [enum Ball],
const RESTING: Array[int] = [9, 6, 8, 7]
const BAR: Array[int] = [11, 10]
const AWAY: int = 128
const APART: int = 15
const PACE := Vector2i(12, 16) ## A ball's and the bar's.
const PAST: int = 2
const LATER: int = 6

class Piece:
	var sprite: Gen4Sprite
	var rest: int
	var past: int
	var pace: int
	var wait: int
	var after: int ## Its sequence once it is there.
	var there: bool = false


var busy: bool = true
var _pieces: Array[Piece] = []
var _back: bool = false


func _init(page: Gen4Page, side: int, balls: Array, sounds: Callable) -> void:
	var files: Gen4Files = page.data.gen4_files()
	var sequel: bool = Gen5Layout.family(page.data.id) == Gen5Layout.SECOND
	var cells: Gen4Cells = Gen4Cells.open(files, &"batt_obj", Gen5Arena.member(sequel, MEMBERS.x), Gen5Arena.member(sequel, MEMBERS.y), Gen5Arena.member(sequel, MEMBERS.z))
	var colours := Gen4Palette.new()
	colours.put(Nds2d.palette(files.unpacked(&"batt_obj", Gen5Arena.member(sequel, MEMBERS.w))))
	var way: int = 1 if side == 0 else -1
	for index: int in COUNT:
		var state: int = balls[index] if index < balls.size() else Ball.NONE
		_add(page.top, cells, colours, ROLLING[side][state], BALLS[side] + Vector2i(index * APART * way, 0), way, PACE.x)
		_pieces[-1].past = _pieces[-1].rest - PAST * (index + 1) * way
		_pieces[-1].wait = (index + 1) * LATER
		_pieces[-1].after = RESTING[state]
	_add(page.top, cells, colours, BAR[side], BARS[side], way, PACE.y)
	sounds.call(&"SEQ_SE_TB_START")


func _add(surface: Gen4Surface, cells: Gen4Cells, colours: Gen4Palette, sequence: int, at: Vector2i, way: int, pace: int) -> void:
	var piece := Piece.new()
	piece.sprite = surface.sprite(cells, sequence, at + Vector2i(AWAY * way, 0), 0, _pieces.size())
	piece.sprite.palette = colours
	piece.rest = at.x
	piece.past = at.x
	piece.pace = -pace * way
	piece.after = sequence
	_pieces.append(piece)


func tick(sounds: Callable) -> void: ## A sixtieth of a second. [param sounds] plays one.
	var moves: bool = false
	for piece: Piece in _pieces:
		piece.sprite.advance(1.0)
		if busy:
			moves = (_return(piece) if _back else _roll(piece, sounds)) or moves
	if busy and not moves:
		busy = not _back
		_back = true


func _roll(piece: Piece, sounds: Callable) -> bool:
	if piece.wait > 0:
		piece.wait -= 1
		return true
	if piece.there:
		return false
	piece.sprite.position.x = move_toward(piece.sprite.position.x, piece.past, absi(piece.pace))
	if int(piece.sprite.position.x) == piece.past:
		piece.there = true
		piece.sprite.play(piece.after)
		if piece != _pieces[-1]:
			sounds.call(&"SEQ_SE_TB_KARA" if piece.after == RESTING[Ball.NONE] else &"SEQ_SE_TB_KON")
	return true


func _return(piece: Piece) -> bool:
	if int(piece.sprite.position.x) == piece.rest:
		return false
	piece.sprite.position.x = move_toward(piece.sprite.position.x, piece.rest, PAST)
	return true


func close() -> void:
	for piece: Piece in _pieces:
		piece.sprite.queue_free()
