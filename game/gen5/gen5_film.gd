class_name Gen5Film
extends Sprite2D

## A film as the cartridge keeps it, a member for each picture of 256 by 192 dots of fifteen bits, fifteen of them a second. The next one is unpacked
## beside the game while one is seen.

const STEPS: int = 2 ## Of a page, for each picture.
const SIZE := Vector2i(256, 192)
const BANDS: Dictionary = {&"opening_frames": Vector2i(11, 170)} ## The first line on the screen and how many, of a film that does not fill it.
const DOTS: String = """
shader_type canvas_item;
void fragment() {
	ivec2 bytes = ivec2(texelFetch(TEXTURE, ivec2(UV / TEXTURE_PIXEL_SIZE), 0).rg * 255.0 + 0.5);
	int dot = bytes.x | bytes.y << 8;
	COLOR = vec4(vec3(ivec3(dot, dot >> 5, dot >> 10) & ivec3(31)) / 31.0, 1.0);
}
"""

var length: int
var _files: Gen4Files
var _archive: StringName
var _next: int = 0
var _waited: int = 0
var _task: int = -1
var _picture: Image
var _lines: int


func _init(files: Gen4Files, archive: StringName, pictures: int) -> void:
	_files = files
	_archive = archive
	length = mini(pictures, files.count(archive))
	centered = false
	var band: Vector2i = BANDS.get(archive, Vector2i(0, SIZE.y))
	_lines = band.y
	position.y = band.x
	var program := Shader.new()
	program.code = DOTS
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = program
	_ask()


func _ask() -> void:
	if _next < length:
		_task = WorkerThreadPool.add_task(_unpack.bind(_files.member(_archive, _next)))


func _unpack(stored: PackedByteArray) -> void:
	var dots: PackedByteArray = NdsCompression.unpacked(stored)
	dots.resize(SIZE.x * _lines * 2)
	_picture = Image.create_from_data(SIZE.x, _lines, false, Image.FORMAT_RG8, dots)


func _settle() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func step() -> bool: ## Whether it goes on.
	_waited -= 1
	if _waited > 0:
		return true
	_settle()
	if _next >= length:
		return false
	if texture == null:
		texture = ImageTexture.create_from_image(_picture)
	else:
		(texture as ImageTexture).update(_picture)
	_next += 1
	_waited = STEPS
	_ask()
	return true


func _exit_tree() -> void:
	_settle()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_settle()
