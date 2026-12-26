class_name Gen4MovieSparkles
extends RefCounted

## Sparkles that an opening movie scatters by its own random numbers. Each is there for a few steps, sinking or not; the
## next one that gets its sprite goes on in the sequence where it stopped.


class Sparkle extends RefCounted:
	var sprites: Array[Gen4Sprite] = [] ## One for each screen.
	var at := Vector2i.ZERO
	var left: int = 0 ## Steps.


var shown: bool = true
var life: int
var sink: int ## Pixels a step.
var _tops: Array[int] = [] ## Of each screen, on which line it begins.
var _all: Array[Sparkle] = []
var _random: Gen3Random


func _init(random: Gen3Random, steps: int, down: int = 0) -> void:
	_random = random
	life = steps
	sink = down


func add(sprites: Array[Gen4Sprite], tops: Array[int]) -> void: ## One more there can be.
	var sparkle := Sparkle.new()
	sparkle.sprites = sprites
	_all.append(sparkle)
	_tops = tops
	_show(sparkle)


func scatter(most: int, area: Rect2i) -> void:
	for number: int in most:
		for sparkle: Sparkle in _all:
			if sparkle.left == 0:
				sparkle.left = life
				sparkle.at.x = area.position.x + _random.next() % area.size.x
				sparkle.at.y = area.position.y + _random.next() % area.size.y
				_show(sparkle)
				break


func step() -> void:
	for sparkle: Sparkle in _all:
		if sparkle.left > 0:
			sparkle.left -= 1
			sparkle.at.y += sink
			_show(sparkle)


func _show(sparkle: Sparkle) -> void:
	for index: int in sparkle.sprites.size():
		var sprite: Gen4Sprite = sparkle.sprites[index]
		sprite.visible = shown and sparkle.left > 0
		sprite.speed = Gen4Sprite.SPEED if sparkle.left > 0 else 0.0
		sprite.position = sparkle.at - Vector2i(0, _tops[index])
