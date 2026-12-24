class_name Gen3Confetti
extends RefCounted # hall_of_fame.c's paper over the champions, and `DoDomeConfetti`'s over the winner of a tourney on the field.

const KINDS: int = 17
const TIME: int = 180 # Of the Dome's, a piece every third frame.
const EVERY: int = 3
const DOME_FALL: int = 110
const PALETTE_TAG: int = 1001

var pieces: Array[Dictionary] = []
var random: Gen3Random
var fall: int # How far one comes down before it is gone.


func _init(stream: Gen3Random, distance: int = 120) -> void:
	random = stream
	fall = distance


func throw() -> Dictionary: # `CreateHofConfettiSprite`.
	var x: int = random.next() % Gen3Canvas.SIZE.x
	var y: int = -(random.next() % 8)
	var piece: Dictionary = {"at": Vector2i(x, y), "cel": random.next() % KINDS, "extra": 0 if random.next() & 3 else 1, "drop": 0, "sway": 0, "angle": 0}
	pieces.append(piece)
	return piece


func step() -> void:
	pieces = pieces.filter(func(piece: Dictionary) -> bool: return piece["drop"] <= fall)
	for piece: Dictionary in pieces:
		piece["drop"] += 1 + int(piece["extra"])
		piece["sway"] = (random.next() % 4 + 8) * int(Gen3Trig.SINE[int(piece["angle"]) & 0xFF]) / 256
		piece["angle"] += 4


static func place(piece: Dictionary) -> Vector2i:
	return piece["at"] + Vector2i(piece["sway"], piece["drop"])


static func over_field(sprites: Gen3ObjectSprites, stream: Gen3Random) -> void: # Written past the sprites' own OAM, and nothing waits for it.
	var assets: Gen3Assets = sprites.data.gen3_assets(&"hall_of_fame")
	var confetti := Gen3Confetti.new(stream, DOME_FALL)
	var slot: int = sprites.load_effect_palette({"palette_tag": PALETTE_TAG, "palette_bytes": assets.bytes("confetti_palette")})
	var left: Array[int] = [TIME]
	sprites.pics.append({"palette": slot, "step": func(shower: Dictionary) -> bool:
		if left[0] % EVERY == 0 and left[0] != 0:
			confetti.throw()
		confetti.step()
		shower["loose"] = confetti.pieces.map(func(piece: Dictionary) -> Dictionary:
			var at: Vector2i = place(piece)
			return {"x": at.x & 0x1FF, "y": at.y & 0xFF, "flip": Vector2i.ZERO, "priority": 0, "palette": slot, "size": Vector2i(8, 8),
				"tiles": assets.bytes("confetti").slice(int(piece["cel"]) * 32, int(piece["cel"]) * 32 + 32)})
		left[0] = maxi(left[0] - 1, 0)
		return left[0] == 0 and confetti.pieces.is_empty()})
