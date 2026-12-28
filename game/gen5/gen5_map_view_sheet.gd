class_name Gen5MapViewSheet
extends Gen4MapViewSheet
## What the code of a person or thing looks like, shared by [Gen5ActorSprite]s: a card with a picture a frame, or a small model.

enum Kind { NOTHING, CARD, MODEL }

const CARD_LOOK: int = NdsEdgeLines.BESIDE.x << 24 | 0x1F8001 ## The first light alone, solid, in the fog, and outlined all around.
const HALF: float = 7.0
const BIG: Array[float] = [2.0, 1.0, 4.0] ## Times that, for pictures of 32, 16 and 64 texels.
const SHADOW_MEMBER: int = 47 ## Of `fldeff`.
const LYING: float = 16.0 ## The side of shadows and tracks.
const SHADOW_LOOK: int = 0x02138001 ## Nineteen of 31, a polygon number of its own.
const GRASS_LOOK: int = 0x001F8001
const PAPER: Array[int] = [0x7FFF, 0x4210, 0x4210, 0] ## What effects' cards are made of.

var scripts: Array[PackedInt32Array] = []
var looks: Dictionary = {} ## See [method Gen5ActorLooks.of].
var stretch: float = 1.0 ## How big its card is, in [constant BIG].
var lead := Vector2(1.0, 0.0) ## Times that of people, and more.
var _by_face := PackedInt32Array()


static func of(files: Gen4Files, record: Dictionary, motions_known: Gen5ActorMotions, colours: PackedByteArray) -> Gen5MapViewSheet:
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


static func of_icon(data: GameData, look: int, colours: PackedByteArray) -> Gen5MapViewSheet: ## A party icon, [param look] as [method Gen5WorldAPI.look] has it; its animations are its pictures.
	var species: int = look & Gen5WorldAPI.SPECIES
	var form: int = look >> Gen5WorldAPI.FORM_SHIFT & Gen5WorldAPI.FORMS
	var gender: int = int(look & Gen5WorldAPI.FEMALE != 0)
	var egg: bool = look & Gen5WorldAPI.EGG != 0
	var textures: Gen4IconTexture = Gen4IconTexture.made(
		Gen5Pics.icon(data, species, gender, form, egg), Gen5Pics.icon_colours(data), Gen5Pics.icon_row(data, species, gender, form, egg))
	textures.cards = true
	var out := Gen5MapViewSheet.new()
	out.looks = {"kind": Kind.CARD, "motion": Gen5MapViewPerson.Motion.NONE, "size": 0, "aside": Vector3i.ZERO}
	out.shadow = 1
	for picture_of: int in textures.count():
		out.scripts.append(PackedInt32Array([1 << 16 | picture_of]))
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
	out._cut(textures, Vector2.ONE * LYING, SHADOW_LOOK, Vector3.UP, true)
	return out


static func effect(files: Gen4Files, first: bool, kind: int, toward: Vector3) -> Gen5MapViewSheet:
	var out := Gen5MapViewSheet.new()
	var row: Dictionary = Gen5MapViewEffect.look_of(kind)
	out.lead = row.get("lead", out.lead)
	if row.has("model"):
		for clip: int in row.get("clips", []):
			out.clips.append(files.member(&"fldeff", Gen5MapViewEffect.member(clip, first)))
		out.loops = row.get("loops", 1)
		if not out._load_model(files, &"fldeff", Gen5MapViewEffect.member(row.model, first)):
			return null
		for clip: PackedByteArray in out.clips:
			out.model.expect(clip)
		for material: Dictionary in out.model.materials if row.get("bright", false) else []:
			material["attributes"] = int(material["attributes"]) & ~NdsModelAtlas.FOG
		return out
	var textures: NdsTexture = NdsTexture.open(files.member(&"fldeff", row.card))
	if textures == null:
		return null
	textures.cards = true
	out.flat = true
	out._by_face = textures.by_place()
	out.texture_set = out.atlas.add_set(textures)
	out.scripts = [row.script]
	out._cut(textures, Vector2.ONE * float(row.side), row.get("look", GRASS_LOOK), toward if row.lies else Vector3.BACK, row.lies)
	return out


func _cut(textures: NdsTexture, size: Vector2, look: int, normal: Vector3, lies: bool) -> void: ## A card about its middle.
	var first: int = _by_face[0] if not _by_face.is_empty() else 0
	model = NdsModelCard.new(Rect2(-size / 2.0, size), {
		"texture": textures.textures.names[first], "palette": textures.palettes.names[0], "size": textures.size(first), "attributes": look | NdsModelAtlas.FRONT,
	}, normal, lies)
	atlas.set_scene_colours(PackedInt32Array(PAPER))
	atlas.set_parameter(&"faces", not lies)


func picture(face: int) -> int: ## Which texture a frame is, as they lie one behind the other.
	return _by_face[clampi(face, 0, _by_face.size() - 1)]
