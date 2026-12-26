class_name Gen4CreditsHome
extends RefCounted

## The four pictures of Twinleaf Town that Platinum's credits end on (`twinleaf.c`), each melting into the next.

const MAP: int = 86
const TILES: Array[int] = [87, 95]
const COUNT: int = 4
const LAYERS := Vector2i(2, 3)
const FADE_IN: int = 24
const FADE_OUT: int = 32
const LASTS: int = 27
const MELT: int = 16

var _page: Gen4CreditsPage: ## Which owns the scene, so that the scene must not keep it.
	get:
		return _owner.get_ref()
var _owner: WeakRef
var _picture: int = 0
var _time: int = 0
var _melting: int = 0
var _begun: bool = false
var _leaving: bool = false


func _init(page: Gen4CreditsPage) -> void:
	_owner = weakref(page)
	_show(0)


func _layer(picture: int) -> int:
	return LAYERS[picture % 2]


func _show(picture: int) -> void: ## Under the one before it.
	Gen4CreditsMemories.show(_page, _layer(picture), 3, MAP, TILES[_page.state.gender] + picture, COUNT, Vector2i.ZERO)


func run() -> bool:
	if not _begun:
		_begun = true
		_page.darken(Gen4CreditsPage.BLACK, Gen4CreditsPage.NORMAL, FADE_IN)
	elif _leaving:
		return _page.darkened()
	elif _melting > 0:
		_melt()
	elif _time <= LASTS:
		_time += 1
	elif _picture == COUNT - 1:
		_leaving = true
		_page.darken(Gen4CreditsPage.NORMAL, Gen4CreditsPage.BLACK, FADE_OUT)
	else:
		_page.bottom.set_priority(_layer(_picture), 2)
		_show(_picture + 1)
		_melting = MELT
	return false


func _melt() -> void:
	_melting -= 1
	_page.bottom.layer(_layer(_picture)).modulate.a = _melting / float(MELT)
	if _melting == 0:
		_page.bottom.drop(_layer(_picture))
		_picture += 1
		_time = 0


func close() -> void:
	_page.bottom.drop(LAYERS.x)
	_page.bottom.drop(LAYERS.y)
