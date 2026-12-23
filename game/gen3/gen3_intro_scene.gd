class_name Gen3IntroScene
extends Gen3Scene # What the scenes of the opening share: the `intro` section, its sprites and `gIntroFrameCounter`.

var assets: Gen3Assets
var counter: int = 0


func _init(game_data: GameData) -> void:
	super(game_data)
	assets = data.gen3_assets(&"intro")


func cel(name: String, palette: String, columns: int, first: int = 0, count: int = -1) -> Image: # One of a sheet's sprites.
	return cached(["cel", name, palette, columns, first], func() -> Image:
		return Gen3Canvas.tiles(assets.bytes(name), colors_of(palette, assets), columns, first, count))


func layer(name: String, tiles: String, palette: String, size: Vector2i, options: Dictionary = {}) -> Image: # One of the section's text BGs.
	var from: Dictionary = {"assets": assets, "stride": size.x}
	from.merge(options, true)
	return map_image(name, tiles, colors_of(palette, assets), size, from)


func backdrop(palette: String) -> int: # The colour behind every layer, a palette's first.
	return colors_of(palette, assets, true)[0]


static func grown(canvas: Gen3Canvas, sprite: Image, at: Vector2i, size: int) -> void: # An affine sprite [param size] 256ths as large, cut where its double-sized box ends.
	var full: Vector2i = sprite.get_size() * size / 256
	if full.x < 1 or full.y < 1:
		return
	var box := Vector2i(mini(full.x, sprite.get_width() * 2), mini(full.y, sprite.get_height() * 2))
	canvas.draw(Gen3Canvas.scaled(sprite, full), at - box / 2, Rect2i((full - box) / 2, box))
