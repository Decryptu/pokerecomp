class_name Gen4FieldShowsTrees
extends RefCounted

## Trees that move by themselves: honey trees with somebody in them (`honey_tree.c`).

const LOOK_EVERY: int = 16 ## Steps; a tree is two screens away when its block comes.

var _page: Gen4FieldPage
var _step: int = 0
var _shaking: Dictionary[Gen4MapViewProp, int] = {}


func _init(page: Gen4FieldPage) -> void:
	_page = page


func forget() -> void: ## Another map is shown.
	_shaking.clear()
	_step = 0


func step() -> void: ## `DoTreeShakingAnimation`
	_step += 1
	if _step % LOOK_EVERY != 1 or _page.field.is_heartgold() or int(_page.field.header.get("matrix", -1)) != 0:
		return
	for prop: Gen4MapViewProp in _page.view.props():
		if prop.number == Gen4FieldFeatures.HONEY_TREE and not _shaking.has(prop):
			var shakes: int = _page.field.honey.shakes(_map_of(prop))
			if shakes > 0:
				_page.view.play_prop_animation(prop, shakes - 1, NdsModelPlayer.FOREVER)
			_shaking[prop] = shakes


func calm() -> void: ## `HoneyTree_StopShaking`
	for prop: Gen4MapViewProp in _shaking:
		if _map_of(prop) == _page.field.map:
			prop.rest()


func _map_of(prop: Gen4MapViewProp) -> int:
	var block := Vector2i((Vector2(prop.position.x, prop.position.z) / Gen4MapView.BLOCK).floor())
	return _page.field.ground.matrix.header(block.x, block.y, _page.field.map)
