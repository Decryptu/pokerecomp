class_name Gen5WorldMods
extends NdsWorldMods
## Mods' actors and wild Pokémon on a map of Unova.

const SHINES: StringName = &"SEQ_SE_FLD_70"

var _view: Gen5MapView


func _init(page: Gen5FieldPage) -> void:
	super(Gen5WorldAPI.new(page.field))
	_view = page.view
	page.field.input.bystanders = pressed
	if encounters.active():
		world.random_seed = page.field.state.random.next()
		page.field.encounters.in_sight = _met


func _field() -> Gen5Field:
	return (world as Gen5WorldAPI).field


func _still() -> bool:
	return _field().crowd.paused


func _shine(person: Gen4MapViewPerson) -> Dictionary:
	_view.effects.shine(person)
	return {"kind": "sound", "id": SHINES}


func _show(key: String, row: Dictionary, white: int) -> void:
	var look: int = (row["sprite"] as Gen2WorldSprite).icon_number & ~Gen5WorldAPI.SHINY
	var person: Gen4MapViewPerson = _bodies.get(key)
	var who: Gen5Actor = person.who if person != null else Gen5Actor.new()
	_place(who, row)
	who.gfx = look
	if person == null:
		person = Gen5MapViewPerson.new(_view, who, look)
		_bodies[key] = person
	var picture: int = int(row["frame"]) + (RIGHT_PICTURES if who.facing == Gen4Object.Way.EAST else 0)
	if look >= Gen4MapViewSheet.ICONS and person.sprite.animation != picture:
		person.sprite.play(picture)
	person.step(look, false)
	if person.sprite.white != white:
		person.sprite.white = white


func _met(at: Vector2i) -> Dictionary: ## The battle against whoever stands on that square; empty for nobody.
	var request: Dictionary = encounters.battle_request_at(at)
	if request.is_empty():
		return {}
	var values: Dictionary = request["values"]
	var kind: int = maxi(_field().encounters.kind_at(_field().player.body.under), Gen5Wild.Kind.GRASS)
	var maker := Gen5Wild.new(_field(), _field().encounters.table, kind as Gen5Wild.Kind, true)
	var form: int = world.form_of({"species": values["pokemon"], "personality": values["personality"]})
	return {"visible_encounter": request["visible_encounter"], "method": maker.method(),
		"wild": [maker.create(int(values["pokemon"]), int(values["level"]), form, {"personality": values["personality"], "ivs": values["ivs"]})]}
