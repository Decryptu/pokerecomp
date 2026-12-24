class_name Gen3StorageItems
extends RefCounted # MOVE ITEMS: held items lifted, given and swapped with the hand (`SetMenuTexts_Item`, `Task_TakeItemForMoving` and what follows).

const DIRECTIONS: Dictionary = {PokeButton.UP: Vector2i.UP, PokeButton.DOWN: Vector2i.DOWN, PokeButton.LEFT: Vector2i.LEFT, PokeButton.RIGHT: Vector2i.RIGHT}
const SMALL: int = 128
const LARGE: int = 256
const TO_HAND := Vector2i(-10, -21) # Sixteenths of a pixel a frame.
const FLIGHT: int = 12
const HAND_AT := Vector2i(4, 8)
const DESCRIPTION: Dictionary = {&"firered": [Rect2i(0, 12, 25, 8), Vector2i(2, 0)], &"emerald": [Rect2i(0, 13, 21, 7), Vector2i(4, 0)]}

var held: int = 0
var actions: Dictionary = {&"take": _take, &"bag": _to_bag, &"info": _inform, &"give": _give, &"switch": _switch}
var _data: GameData
var _services_bag: Gen3Bag
var _icons: Array[Dictionary] = [] # {item, at in sixteenths, speed, scale, grow, left, swing, hand, ends}.
var _pointed: Dictionary = {}
var _described: String = ""
var _slid: int = 0
var _cache: Dictionary = {}


func _init(data: GameData, page: Gen3StorageScreen) -> void:
	_data = data
	_services_bag = page.bag()


func entries(page: Gen3StorageScreen) -> Array:
	var mon: Dictionary = page.pointed()
	if mon.is_empty() or bool(mon.get("egg", false)):
		return []
	var item: int = int(mon["item"])
	var mail: bool = Gen3StorageRules.is_mail(item)
	if held != 0:
		if mail:
			return []
		return [&"give" if item == 0 else &"switch", &"cancel"]
	if item == 0:
		return [&"give", &"cancel"]
	return [&"info", &"cancel"] if mail else [&"take", &"bag", &"info", &"cancel"]


func announce(page: Gen3StorageScreen) -> void:
	var item: int = int(page.pointed()["item"])
	if held != 0:
		item = held
	if item == 0:
		page.say("give_to_mon", String(page.pointed()["nickname"]))
	else:
		page.say("is_selected", _name(item))


func _name(item: int) -> String:
	return String(_data.item(item).get("name", ""))


func point(page: Gen3StorageScreen) -> void: # The item of the Pokémon under the hand pops up on its corner.
	hide()
	var item: int = int(page.pointed().get("item", 0))
	if item != 0:
		_pointed = _sprite(item, _corner(page), 88)
		_animate(_pointed, 5, 8)


func hide() -> void:
	if not _pointed.is_empty():
		_animate(_pointed, -5, 8, true)
		_pointed = {}


static func _corner(page: Gen3StorageScreen) -> Vector2i:
	if page.in_party():
		return Vector2i(116, 76) if page.cursor.slot == 0 else Vector2i(164, page.cursor.slot * 24 + 4)
	return Gen3StorageView.box_place(page.cursor.slot) + Vector2i(12, 12)


func _sprite(item: int, at: Vector2i, scale: int) -> Dictionary:
	var sprite: Dictionary = {"item": item, "at": at * 16, "speed": Vector2i.ZERO, "scale": scale, "grow": 0, "left": 0, "swing": 0, "hand": false, "ends": false}
	_icons.append(sprite)
	return sprite


static func _animate(sprite: Dictionary, grow: int, frames: int, ends: bool = false) -> void:
	sprite.merge({"grow": grow, "left": frames, "ends": ends}, true)


func step() -> void:
	for sprite: Dictionary in _icons:
		if int(sprite["left"]) > 0:
			sprite["left"] = int(sprite["left"]) - 1
			sprite["scale"] = int(sprite["scale"]) + int(sprite["grow"])
			sprite["at"] = (sprite["at"] as Vector2i) + (sprite["speed"] as Vector2i)
	_icons = _icons.filter(func(sprite: Dictionary) -> bool: return int(sprite["left"]) > 0 or not bool(sprite["ends"]))


func _settled() -> bool:
	return _icons.all(func(sprite: Dictionary) -> bool: return int(sprite["left"]) == 0)


func draw(canvas: Gen3Canvas, cursor: Gen3StorageCursor) -> void:
	for sprite: Dictionary in _icons:
		var center: Vector2i = (sprite["at"] as Vector2i) / 16
		var left: int = int(sprite["left"])
		if bool(sprite["hand"]) and left == 0:
			center = cursor.at + HAND_AT + Vector2i(0, cursor.dip)
		center.x += roundi(sin((FLIGHT - left) * PI / 16) * 16) * int(sprite["swing"]) if left > 0 else 0
		var scale: int = int(sprite["scale"])
		Gen3Scene.centered(canvas, _picture(int(sprite["item"]), scale), center)


func _picture(item: int, scale: int) -> Image:
	var key: int = item << 9 | scale
	if not _cache.has(key):
		var whole: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		whole.blit_rect(Gen3ItemIconAssets.icon(_data, item), Rect2i(0, 0, 24, 24), Vector2i.ZERO)
		_cache[key] = Gen3Trig.sized(whole, Vector2i(scale, scale))
	return _cache[key]


func _fly(sprite: Dictionary, to_hand: bool, swing: int = 0) -> void:
	var speed: Vector2i = TO_HAND if to_hand else -TO_HAND
	sprite.merge({"speed": speed, "hand": to_hand, "swing": swing, "scale": SMALL if to_hand else LARGE}, true)
	_animate(sprite, 10 if to_hand else -10, FLIGHT)


func _land(page: Gen3StorageScreen, hand: Gen3StorageCursor.Hand) -> bool: # Waits for the icons, sets their final size, and shows the Pokémon again.
	if not _settled():
		return false
	for sprite: Dictionary in _icons:
		sprite["scale"] = LARGE if bool(sprite["hand"]) else SMALL
	page.cursor.set_hand(hand)
	page.cursor.holding = held != 0
	var shown: Dictionary = page.pointed()
	page.shown = shown
	return true


func _hand_sprite() -> Dictionary:
	for sprite: Dictionary in _icons:
		if bool(sprite["hand"]):
			return sprite
	return {}


func _take(page: Gen3StorageScreen) -> void:
	page.message = PackedByteArray()
	page.cursor.set_hand(Gen3StorageCursor.Hand.OPEN)
	var mon: Dictionary = page.pointed()
	held = int(mon["item"])
	mon["item"] = 0
	_fly(_pointed, true)
	_pointed = {}
	page.run([_land.bind(page, Gen3StorageCursor.Hand.FIST)])


func _give(page: Gen3StorageScreen) -> void:
	page.message = PackedByteArray()
	if held == 0:
		_give_from_bag(page)
		return
	page.cursor.set_hand(Gen3StorageCursor.Hand.OPEN)
	var item: int = held
	page.pointed()["item"] = held
	held = 0
	_pointed = _hand_sprite()
	_pointed["at"] = (_corner(page) * 16) + TO_HAND * FLIGHT
	_fly(_pointed, false)
	page.run([_land.bind(page, Gen3StorageCursor.Hand.BOUNCE), page.call_once(page.say.bind("item_is_held", _name(item))), page.wait_message])


func _switch(page: Gen3StorageScreen) -> void:
	page.message = PackedByteArray()
	page.cursor.set_hand(Gen3StorageCursor.Hand.OPEN)
	var mon: Dictionary = page.pointed()
	var item: int = int(mon["item"])
	mon["item"] = held
	held = item
	var given: Dictionary = _hand_sprite()
	given["at"] = (_corner(page) * 16) + TO_HAND * FLIGHT
	_fly(_pointed, true, 1)
	_fly(given, false, -1)
	_pointed = given
	page.run([_land.bind(page, Gen3StorageCursor.Hand.FIST), page.call_once(page.say.bind("changed_item", _name(item))), page.wait_message])


func _to_bag(page: Gen3StorageScreen) -> void:
	var mon: Dictionary = page.pointed()
	var item: int = int(mon["item"])
	if not _services_bag.add(item, 1):
		page.refuse("bag_full")
		return
	mon["item"] = 0
	hide()
	page.run([_settled, page.call_once(page.say.bind("placed_in_bag", _name(item))), page.wait_message, page.call_once(page.refresh.bind(false))])


func _give_from_bag(page: Gen3StorageScreen) -> void:
	page.visit(&"bag", {"location": &"pc_box"}, func(answer: Dictionary) -> void:
		var item: int = int(answer.get("item", 0))
		if item != 0 and _services_bag.remove(item, 1):
			page.pointed()["item"] = item
			page.refresh(false)
			page.after_fade(page.say.bind("item_is_held", _name(item))))


func stow(page: Gen3StorageScreen) -> void: # `Task_CloseBoxWhileHoldingItem`.
	page.play("select")
	page.say("put_in_bag", _name(held))
	page.ask(0, func(yes: bool) -> void:
		page.message = PackedByteArray()
		if not yes:
			return
		if not _services_bag.add(held, 1):
			page.say("bag_full")
			page.run([page.wait_message])
			return
		var sprite: Dictionary = _hand_sprite()
		sprite.merge({"at": (page.cursor.at + HAND_AT) * 16, "hand": false}, true)
		_animate(sprite, -5, 16, true)
		held = 0
		page.run([_land.bind(page, Gen3StorageCursor.Hand.BOUNCE)]))


func _inform(page: Gen3StorageScreen) -> void: # `Task_ShowItemInfo`.
	page.message = PackedByteArray()
	_described = String(_data.item(int(page.pointed()["item"])).get("description", ""))
	var width: int = (DESCRIPTION[page.engine][0] as Rect2i).size.x
	page.play("win_open")
	page.run([_slide.bind(1, width), func() -> bool:
		if page.dismissed():
			page.play("win_open")
			return true
		return false, _slide.bind(-1, 0), page.call_once(func() -> void: _described = "")])


func _slide(by: int, to: int) -> bool:
	_slid += by
	return _slid == to


func draw_description(canvas: Gen3Canvas, art: Gen3StorageArt) -> void:
	if _slid == 0:
		return
	var area: Rect2i = DESCRIPTION[art.engine][0]
	var whole := Gen3Canvas.new(Gen3Canvas.CLEAR, area.size * 8 + Vector2i(8, 8))
	art.item_window(whole, area.size)
	art.font.draw(whole.image, DESCRIPTION[art.engine][1] + Vector2i(0, 8), _described, art.item_ink)
	canvas.draw(whole.image, Vector2i((_slid - area.size.x) * 8, area.position.y * 8 - 8))
