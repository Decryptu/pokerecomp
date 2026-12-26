class_name Gen4Actor
extends Gen4Sprite

## A `PokemonSprite`, or another flat picture that stands on a [Gen4Stage] at a depth of its own: a sprite
## whose every property counts there as on a flat screen, and that can also fade out, lean back, show
## only a part of itself or be seen in coarse squares.

const FULL: int = 31

var body: MeshInstance3D ## What the stage renders in its place.
var depth: int = 0 ## `zCenter`: the higher the nearer.
var solid: int = FULL ## Its alpha.
var shown: bool = true
var lean := Vector2.ZERO ## Turns about X and Y, in radians.
var part := Rect2i() ## Of the picture, or all of it when empty (`PokemonSprite_SetPartialDraw`).
var grain: int = 1 ## The size of a mosaic's squares.
var _shown_cell: int = -1


func _init(from: Gen4Cells = null, with: Gen4Palette = null) -> void:
	palette = with
	if from != null:
		show_cells(from)


func show_cells(resource: Gen4Cells, number: int = 0) -> void:
	super(resource, number)
	_shown_cell = -1


func show_body() -> void:
	var paint: ShaderMaterial = body.material_override
	var now: Dictionary = _current()
	var image: Image = cells.image(now["cell"]) if cells != null else null
	body.visible = shown and solid > 0 and image != null
	if not body.visible:
		return
	if _shown_cell != int(now["cell"]) or not part.size == Vector2i.ZERO:
		_shown_cell = now["cell"]
		paint.set_shader_parameter(&"picture", ImageTexture.create_from_image(image.get_region(part) if part.has_area() else image))
	palette.flush()
	paint.set_shader_parameter(&"colours", palette.texture)
	var corner := Vector2(cells.offset(now["cell"])) + Vector2(part.position)
	var size := Vector2(part.size if part.has_area() else image.get_size())
	var stand: Transform2D = transform * _leaning() * Transform2D(0.0, Vector2(-1.0 if flip_x else 1.0, -1.0 if flip_y else 1.0), 0.0, Vector2.ZERO)
	var origin: Vector2 = stand * corner
	if stand.x.abs() != Vector2.RIGHT or stand.y.abs() != Vector2.DOWN:
		origin += CORNER - WITHIN
	paint.set_shader_parameter(&"across", Vector4(stand.x.x * size.x, stand.y.x * size.y, origin.x, 0.0))
	paint.set_shader_parameter(&"down", Vector4(stand.x.y * size.x, stand.y.y * size.y, origin.y, 0.0))
	paint.set_shader_parameter(&"depth", -depth / Gen4Stage.DEEPEST)
	paint.set_shader_parameter(&"solid", solid / float(FULL))
	paint.set_shader_parameter(&"grain", float(grain))


func _leaning() -> Transform2D: ## What is left on a flat screen of turning about X, then Y.
	if lean == Vector2.ZERO:
		return Transform2D.IDENTITY
	var turned: Basis = Basis(Vector3.RIGHT, lean.x) * Basis(Vector3.UP, lean.y)
	return Transform2D(Vector2(turned.x.x, turned.x.y), Vector2(turned.y.x, turned.y.y), Vector2.ZERO)
