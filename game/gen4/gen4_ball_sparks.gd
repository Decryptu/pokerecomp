class_name Gen4BallSparks
extends RefCounted

## The particles around a Poké Ball: the burst it opens with, or the seals of its capsule, and
## the flash that takes a Pokémon in. Also the one that crosses the screen as a battle opens.

const PIXEL: float = 172.0 / 4096.0 ## The size of one in the particles' world.
const TABLE: StringName = &"ball_effects"
const ROW_BYTES: int = 36
const BALLS: int = 2 ## Columns before the captures, before the pictures.
const CAPTURES: int = 5
const LAST_ITEM: int = 16 ## Balls are numbered as the items are, and go on from [constant JOHTO_ITEMS].
const JOHTO_ITEMS: int = 492
const PARK: int = 0xFF + 17 ## Thrown things that are no item.
const MUD: int = 0xFF + 18
const BAIT: int = 0xFF + 19
const POKE_BALL: int = 3 ## The row of anything else.
const PLACES: Array[Vector3] = [ ## `WORLD_POS_TYPE_NORMAL` of the flat camera, by battler type.
	Vector3(-2.5, -1.5625, 0.0156), Vector3(2.5, 0.75, -1.2812), Vector3(-3.75, -1.5312, 0.0156),
	Vector3(3.3125, 0.7188, -1.2812), Vector3(-1.8438, -1.6875, -0.25), Vector3(1.6875, 1.0, -1.793),
]
const ASIDE: Array[Vector2] = [Vector2(10, 16), Vector2(-5, 7), Vector2(2, 20), Vector2(-4, 7), Vector2(2, 20), Vector2(-6, 3)] ## Pixels left and down of those.
const SEALS_ABOUT := Vector2(190, 70) ## The middle of a capsule.
const SEALS_UP: int = 30
const LETTERS: Array[int] = [50, 77]
const LETTER_WAIT: int = 8
const RINGS: Array[int] = [0, 8, 14, 20] ## How long a seal waits, by how far from the middle it is.
const RING: int = 20
const FAR: int = 56


static func row_of(files: Gen4Files, ball: int) -> int:
	var last: int = Gen4Tables.of(files, TABLE).size() / ROW_BYTES - 1
	if ball >= PARK and ball <= BAIT:
		return last - 3 + ball - PARK
	return ball - 1 if ball > 0 and ball < last - 1 else POKE_BALL


static func last_row(files: Gen4Files) -> int: ## The white flash of a Pokémon called back.
	return Gen4Tables.of(files, TABLE).size() / ROW_BYTES - 1


static func ball_of(item: int) -> int:
	return item - JOHTO_ITEMS + LAST_ITEM + 1 if item >= JOHTO_ITEMS else item


static func _word(files: Gen4Files, group: int, row: int, width: int, column: int) -> int:
	var table: PackedByteArray = Gen4Tables.of(files, TABLE)
	return table.decode_s32((table.size() / ROW_BYTES * group + row * width + column) * 4)


static func pictures(files: Gen4Files, row: int) -> Array[int]: ## Members of `batt_obj`: characters, colours, cells, animation.
	var out: Array[int] = []
	for column: int in 4:
		out.append(_word(files, CAPTURES, row, 4, column))
	return out


## Plays [param kinds] of a particle file, or all of them, until the last is out.
static func shoot(view: Gen4BattleView, archive: StringName, member: int, kinds: Array[int] = [], at: Vector3 = Vector3.ZERO) -> void:
	var file: NdsParticleFile = NdsParticleFile.open(view.page.files.unpacked(archive, member))
	if file == null:
		return
	var particles := NdsParticles.new(file, randi())
	for kind: int in file.kinds.size():
		if kinds.is_empty() or kind in kinds:
			particles.emit(kind, at)
	var shown: NdsParticleView = view.stage.add_particles(particles)
	while not particles.emitters.is_empty():
		await view.stepped
	view.stage.remove_particles(shown)


static func _on_screen(at: Vector2) -> Vector3:
	return Vector3((at.x - 129) * PIXEL, (100 - at.y) * PIXEL, 0)


## As a ball at [param at] takes a Pokémon in; [param caught] for the stars of one that will not get out again.
static func take_in(view: Gen4BattleView, row: int, at: Vector2, caught: bool = false) -> void:
	var files: Gen4Files = view.page.files
	var stars: int = _word(files, BALLS, row, 3, 1)
	var kinds: Array[int] = [stars]
	if not caught:
		kinds.assign(range(_word(files, BALLS, row, 3, 2)).filter(func(kind: int) -> bool: return kind != stars))
	await shoot(view, &"ball_particle", _word(files, BALLS, row, 3, 0), kinds, _on_screen(at))


static func open(view: Gen4BattleView, battler: int, look: Dictionary) -> void: ## `BallCapsuleSealEffect`.
	var files: Gen4Files = view.page.files
	var type: int = view.type_of(battler)
	var at: Vector3 = PLACES[type] - Vector3(ASIDE[type].x, ASIDE[type].y, 0) * PIXEL
	var seals: Array = look.get("seals", [])
	if seals.is_empty():
		var row: int = row_of(files, int(look.get("ball", 0)))
		var kinds: Array[int] = []
		kinds.assign(range(_word(files, 0, row, 2, 1)))
		await shoot(view, &"ball_particle", _word(files, 0, row, 2, 0), kinds, at)
		return
	await view.stepped # A task for each seal, which first runs in the next step.
	var left: Array[int] = [seals.size()]
	for seal: Array in seals:
		_open_seal(view, _word(files, 0, last_row(files), 2, 0) + Gen4Seals.burst(int(seal[0])), int(seal[0]), Vector2(seal[1], seal[2]), at, left)
	while left[0] > 0:
		await view.stepped


static func _open_seal(view: Gen4BattleView, member: int, kind: int, place: Vector2, at: Vector3, left: Array[int]) -> void:
	for count: int in _seal_wait(kind, place):
		await view.stepped
	var from: Vector2 = place - SEALS_ABOUT
	await shoot(view, &"ball_particle", member, [0], at + Vector3(from.x, SEALS_UP - from.y, 0) * PIXEL)
	left[0] -= 1


static func _seal_wait(kind: int, place: Vector2) -> int:
	if kind >= LETTERS[0] and kind <= LETTERS[1]:
		return LETTER_WAIT
	var away: int = int(place.distance_to(SEALS_ABOUT))
	return RINGS[RINGS.size() - 1 if away >= FAR else mini((away + 1) / RING, RINGS.size() - 1)]
