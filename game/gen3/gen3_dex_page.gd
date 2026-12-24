class_name Gen3DexPage
extends RefCounted # One page of [Gen3DexScreen], which owns the steps, the fade and the buttons.

var screen: Gen3DexScreen:
	get:
		return _screen.get_ref()
var dex: Gen3Dex
var _screen: WeakRef # The screen owns its pages.
var _data: GameData
var _events: Gen3EventData


func _init(owner: Gen3DexScreen) -> void:
	_screen = weakref(owner)
	dex = owner.dex
	_data = owner._data
	_events = owner._events


func compose() -> Image:
	return Gen3Canvas.new().image


func over(_canvas: Gen3Canvas) -> void: # What the fade leaves lit.
	pass


func animate() -> void:
	pass


func idle() -> void:
	pass


func art(name: String, make: Callable) -> Image: # Kept by the screen under [param name] once made.
	return screen.art(name, make)


func map(tiles: String, name: String, palette: String, options: Dictionary = {}) -> Image: # A whole BG layer of the provider's runs.
	return art("%s/%s" % [name, palette], func() -> Image:
		return Gen3Canvas.tilemap(dex.assets.bytes(tiles), dex.assets.bytes(name), Gen3Canvas.colors(dex.assets.bytes(palette)), options.get("size", Vector2i(30, 20)), {"stride": 32}))


func cry(national: int) -> void:
	screen.sounds.append({"kind": "cry", "species": national, "mode": 0})
