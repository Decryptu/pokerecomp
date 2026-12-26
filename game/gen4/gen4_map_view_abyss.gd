class_name Gen4MapViewAbyss
extends Node3D

## What is behind the Distortion World: a picture that darkens with the height, and clouds that turn about its middle
## (`InitSkyBackground`, `DistWorldSkyCloudAnimator`). A screen of its own, shown behind the land.

const ARCHIVE: StringName = &"tw_arc_etc"
const TILES: int = 0
const COLOURS: int = 1
const MAP: int = 2
const FIRST_CLOUD: int = 3 ## Cells, characters and animation of each kind after the other.
const CLOUD_COLOURS: int = 24
const CLOUD_ROWS: int = 5
const BACKGROUND: int = 2
const PRIORITY: int = 3
const NIGHT := Color(4 / 31.0, 4 / 31.0, 8 / 31.0)
const CLOUD_NIGHT := Color(6 / 31.0, 6 / 31.0, 8 / 31.0)
const HASTE: int = 0x200 ## By how much their speed changes in a step.
const CIRCLE: int = 360 * NdsFixed.ONE

var _room := SubViewport.new()
var _surface := Gen4Surface.new()
var _data: Gen4FieldPuzzleDistortionData
var _clouds: Array[Dictionary] = [] ## Rows of [method Gen4FieldPuzzleDistortionData.clouds] with their `sprite`, `angle` and `haste`.
var _colours := PackedByteArray()
var _cloud_colours := PackedByteArray()
var _turning: int = 0


func _init(view: Gen4MapView, turning: int) -> void:
	var files: Gen4Files = view.files
	_data = Gen4FieldPuzzleDistortionData.new(files)
	_turning = turning
	_room.size = Gen4Surface.SIZE
	_room.disable_3d = true
	_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_room.add_child(_surface)
	add_child(_room)
	_colours = Nds2d.palette(files.unpacked(ARCHIVE, COLOURS))
	_cloud_colours = Nds2d.palette(files.unpacked(ARCHIVE, CLOUD_COLOURS))
	var picture: Gen4Layer = _surface.layer(BACKGROUND)
	picture.load_tiles(files, ARCHIVE, TILES)
	picture.load_map(files, ARCHIVE, MAP)
	_surface.set_priority(BACKGROUND, PRIORITY)
	for row: Dictionary in _data.clouds():
		var member: int = FIRST_CLOUD + int(row.kind) * 3
		row.sprite = _surface.sprite(Gen4Cells.open(files, ARCHIVE, member + 1, member, member + 2), 0, Vector2i.ZERO, PRIORITY, _clouds.size())
		(row.sprite as Gen4Sprite).scale = Vector2.ONE * float(row.scale)
		row.haste = _data.turning(turning, row.group)
		_clouds.append(row)
	var shown: MeshInstance3D = Gen4MapViewSky.behind(view, _room.get_texture())
	var material := (shown.mesh as QuadMesh).material as ShaderMaterial
	material.set_shader_parameter(&"level", 1.0)
	material.set_shader_parameter(&"part", Vector2.ONE)
	add_child(shown)


func change(dark: int, turning: int) -> void: ## [param dark] of sixteen: `RecalculateSkyBackgroundDarkness`.
	_turning = turning
	_surface.colours.blend(0, Gen4Palette.ROW, NIGHT, dark, _colours)
	_surface.sprite_colours.blend(0, Gen4Palette.ROW * CLOUD_ROWS, CLOUD_NIGHT, dark, _cloud_colours)


func step() -> void: ## `DistWorldSkyCloudAnimator_AnimTick`
	for row: Dictionary in _clouds:
		row.haste = move_toward(row.haste, _data.turning(_turning, row.group), HASTE)
		row.angle = posmod(int(row.angle) + int(row.speed) + int(row.haste), CIRCLE)
		var about: float = deg_to_rad(int(row.angle) / NdsFixed.ONE)
		var sprite: Gen4Sprite = row.sprite
		sprite.position = (Vector2(row.middle) + Vector2.from_angle(about) * float(row.away)).floor()
		sprite.tilt = (int(row.angle) + int(row.turned)) % CIRCLE / NdsFixed.ONE * 65536 / 360
	_surface.flush()
