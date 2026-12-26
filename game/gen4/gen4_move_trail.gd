class_name Gen4MoveTrail
extends RefCounted

## Images that follow the same path one after the other (`AfterimageContext`), each gone at its end.

var _images: Array[Gen4MoveSprite]
var _paths: Array[Gen4MoveMotion] = []
var _from: Vector2i
var _every: int
var _since: int = 0
var _shown: int = 0
var _swells: bool


func _init(images: Array[Gen4MoveSprite], path: Callable, from: Vector2i, every: int, swells: bool = false) -> void: ## [param path] makes one for each; they move from [param from], or are stretched if [param swells].
	_images = images
	_from = from
	_every = every
	_swells = swells
	for image: Gen4MoveSprite in images:
		image.away = true
		_paths.append(path.call())


func update() -> bool: ## Whether any is still on its way.
	if _since >= _every and _shown < _images.size():
		_images[_shown].away = false
		_shown += 1
		_since = 0
	if _shown < _images.size():
		_since += 1
	var going: bool = _shown < _images.size()
	for index: int in _shown:
		if _paths[index].update():
			going = true
			if _swells:
				_images[index].stretch = _paths[index].at()
			else:
				_images[index].centre = _from + _paths[index].at()
		else:
			_images[index].away = true
	return going
