extends GutTest

const HELD: int = 4 # Frames.
const LEFT: int = 4 # A tile whose left column alone is inked.
const FRAME_H: int = 1 << 22 # `union AnimCmd`'s flips.


func _sheet() -> Gen3TileSheet:
	var tiles := PackedByteArray()
	tiles.resize((LEFT + 1) * GbaTiles.TILE_BYTES)
	for row: int in 8:
		tiles[LEFT * GbaTiles.TILE_BYTES + row * 4] = 1
	return Gen3TileSheet.of_tiles(tiles)


func _sprite(stage: Gen3BattleStage, template: Dictionary) -> Gen3BattleSprite:
	stage.palette.set_color(Gen3Palette.OBJ_OFFSET + 1, 0x1F)
	return stage.sprites[stage.create_sprite(template, _sheet(), 0, 4, 4, 0)]


func _inked(stage: Gen3BattleStage) -> Array[int]: # The columns of the first tile with red in them.
	var out: Array[int] = []
	var shown: Image = stage.picture()
	for x: int in 8:
		if shown.get_pixel(x, 2).r > 0.5:
			out.append(x)
	return out


func test_an_animation_with_no_frame_leaves_the_tile_and_the_flip_its_callback_chose() -> void:
	var stage := Gen3BattleStage.new()
	var sprite: Gen3BattleSprite = _sprite(stage, {"anims": [[Gen3SpriteAnim.END, 0]]})
	sprite.tile = LEFT
	stage.animate_sprites()
	assert_eq(_inked(stage), [0] as Array[int])
	sprite.mirror = Gen3BattleSprite.FLIP_H
	stage.animate_sprites()
	assert_eq(_inked(stage), [7] as Array[int])


func test_a_frame_crosses_its_own_flip_with_the_sprite_s() -> void:
	var stage := Gen3BattleStage.new()
	var sprite: Gen3BattleSprite = _sprite(stage, {"anims": [[LEFT | HELD << 16 | FRAME_H, Gen3SpriteAnim.END, 0]]})
	stage.animate_sprites()
	assert_eq(_inked(stage), [7] as Array[int])
	sprite.h_flip = true
	sprite.start_anim(0)
	stage.animate_sprites()
	assert_eq(_inked(stage), [0] as Array[int])


func test_a_layer_s_window_scrolls_with_it_and_shows_where_it_does() -> void:
	var stage := Gen3BattleStage.new()
	var layer: Gen3BattleLayer = stage.layers[1]
	var blank := PackedByteArray()
	blank.resize(0x800)
	layer.fill(blank, blank)
	layer.visible = true
	layer.windows = [[Gen3Canvas.solid(Vector2i(2, 8), Gen3FieldVram.rgba(0x1F)), Vector2i(4, 0)]]
	assert_eq(_inked(stage), [4, 5] as Array[int])
	layer.x = 3
	assert_eq(_inked(stage), [1, 2] as Array[int])
	stage.window_on = 1
	stage.win_h[0] = 2 << 8 | 240
	stage.win_v[0] = 160
	stage.window_out = 0
	assert_eq(_inked(stage), [2] as Array[int])
