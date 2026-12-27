class_name Gen5MapViewSheet
extends Gen4MapViewSheet
## What a person's or thing's code looks like, for [Gen5ActorSprite]s to share: a card with one picture a frame of its
## animations, in the colours that the area gives people, or a small model.

enum Kind { NOTHING, CARD, MODEL }

const CARD_LOOK: int = NdsEdgeLines.BESIDE.x << 24 | 0x1F8001 ## The first light alone, solid, in the fog, and outlined all around as the hardware does it.
const HALF: float = 7.0
const BIG: Array[float] = [2.0, 1.0, 4.0] ## Times that, for pictures of 32, 16 and 64 texels.
const SHADOW_MEMBER: int = 47 ## Of `fldeff`.
const SHADOW_SIDE: float = 16.0
const SHADOW_LOOK: int = 0x02138001 ## Nineteen of 31, a polygon number of its own.

var scripts: Array[PackedInt32Array] = []
var looks: Dictionary = {} ## See [method Gen5ActorLooks.of].
var stretch: float = 1.0 ## How big its card is, in [constant BIG].
var _by_face := PackedInt32Array()


static func of(files: Gen4Files, record: Dictionary, motions_known: Gen5ActorMotions, colours: PackedByteArray) -> Gen5MapViewSheet: ## Null when it shows nothing.
	var out := Gen5MapViewSheet.new()
	out.looks = record
	out.shadow = int(record.shadow)
	out.tracks = record.feet
	out.mirrored = record.mirrored
	if record.kind == Kind.MODEL:
		return out if out._load_model(files, &"mmodel", record.model) else null
	var textures: NdsTexture = NdsTexture.open(files.member(&"mmodel", record.model)) if record.kind == Kind.CARD else null
	if textures == null or textures.count() == 0:
		return null
	textures.cards = true
	out.scripts = motions_known.of(record.animations)
	out._lay(textures, colours)
	return out


func _lay(textures: NdsTexture, colours: PackedByteArray) -> void:
	flat = true
	texture_set = atlas.add_set(textures)
	_by_face = textures.by_place()
	stretch = BIG[clampi(looks.size, 0, BIG.size() - 1)]
	var side: float = HALF * stretch
	var normal := Vector3(colours.decode_s32(0), colours.decode_s32(4), colours.decode_s32(8)).normalized()
	model = NdsModelCard.new(Rect2(-side, 0.0, side * 2.0, side * 2.0), {
		"texture": textures.textures.names[_by_face[0]], "palette": textures.palettes.names[0], "size": textures.size(_by_face[0]),
		"attributes": CARD_LOOK | NdsModelAtlas.FRONT,
	}, normal)
	var scene := PackedInt32Array()
	for kind: int in 4:
		scene.append(colours.decode_u16(12 + kind * 6) | colours.decode_u16(14 + kind * 6) << 5 | colours.decode_u16(16 + kind * 6) << 10)
	atlas.set_scene_colours(scene)
	atlas.set_parameter(&"faces", true)
	atlas.set_parameter(&"steady", true)


static func shade(files: Gen4Files) -> Gen5MapViewSheet: ## Everybody's shadow, lying on the ground.
	var out := Gen5MapViewSheet.new()
	var textures: NdsTexture = NdsTexture.open(files.member(&"fldeff", SHADOW_MEMBER))
	if textures == null:
		return null
	out.texture_set = out.atlas.add_set(textures)
	out.model = NdsModelCard.new(Rect2(-SHADOW_SIDE / 2.0, -SHADOW_SIDE / 2.0, SHADOW_SIDE, SHADOW_SIDE), {
		"texture": textures.textures.names[0], "palette": textures.palettes.names[0], "size": textures.size(0),
		"attributes": SHADOW_LOOK | NdsModelAtlas.FRONT, "ambient": 0x4210,
	}, Vector3.UP, true)
	return out


func picture(face: int) -> int: ## Which texture a frame is, as they lie one behind the other.
	return _by_face[clampi(face, 0, _by_face.size() - 1)]
