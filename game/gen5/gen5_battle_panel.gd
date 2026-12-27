class_name Gen5BattlePanel
extends RefCounted

var _page: Gen4Page


func _init(page: Gen4Page) -> void:
	_page = page


func ask(request: Dictionary) -> Dictionary:
	var view: Gen5BattleView = (_page as Gen5BattlePage).view
	view.talk.show(request.get("text", ""))
	if request["kind"] == "move":
		return {"slot": 0}
	if request["kind"] == "switch":
		return {"party": request["order"][1]} if request.has("order") else {"party": 1}
	if request["kind"] == "yes_no":
		return {"yes": false}
	await (_page as Gen5BattlePage).answered()
	return {"action": "fight"}


func tick(_pad: Gen4Pad) -> void:
	pass


func close() -> void:
	pass
