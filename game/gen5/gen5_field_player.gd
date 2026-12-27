class_name Gen5FieldPlayer
extends RefCounted
## The player in the field: what they ride, and where the pad takes them.

enum Form { WALK, BIKE, SURF, DIVE }

var body: Gen5Actor
var _crowd: Gen5Actors
var _form: Form = Form.WALK


func _init(who: Gen5Actor, others: Gen5Actors) -> void:
	body = who
	body.id = Gen4Object.PLAYER
	body.persistent = true
	_crowd = others
	_crowd.player = body
	_crowd.adopt(body)


func form() -> Form: ## `FieldPlayer_GetExState`
	return _form


func change(to: Form) -> void:
	_form = to


func special(_sequence: int) -> void: ## `FieldPlayer_SetSpecialSequence`: scripts wait for [method form_ready].
	pass


func form_ready() -> bool:
	return true


func custom_form() -> bool: ## `FieldPlayer_CheckFormModel`
	return false


func in_front() -> Gen4Object: ## Whom the player looks at.
	return _crowd.at(body.ahead(body.facing), body)


func to_dict() -> Dictionary:
	return {"form": _form, "rail": [body.line, body.front, body.side] if body.rail else []}


func restore(row: Dictionary) -> void:
	_form = int(row.get("form", Form.WALK)) as Form
