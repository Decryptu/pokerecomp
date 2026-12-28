class_name Gen4WorldMods
extends NdsWorldMods
## Mods' actors and wild Pokémon on a Generation 4 map.

const SHINES: StringName = &"SEQ_SE_DP_KIRAKIRA"

var _view: Gen4MapView
var _effects: Gen4MapViewEffects


func _init(page: Gen4FieldPage) -> void:
	super(Gen4WorldAPI.new(page.field))
	_view = page.view
	_effects = page.effects
	page.field.input.bystanders = pressed
	if encounters.active():
		var random: Gen3Random = page.field.state.random
		world.random_seed = random.next() << 16 | random.next()
		page.field.encounters.in_sight = _met


func _field() -> Gen4Field:
	return (world as Gen4WorldAPI).field


func _still() -> bool:
	return _field().crowd.paused


func _shine(person: Gen4MapViewPerson) -> Dictionary:
	_effects.shine(person)
	return {"kind": "sound", "id": SHINES}


func _show(key: String, row: Dictionary, white: int) -> void:
	var number: int = (row["sprite"] as Gen2WorldSprite).icon_number
	var graphics: int = number & ~Gen4WorldAPI.SHINY
	var person: Gen4MapViewPerson = _bodies.get(key)
	var who: Gen4Object = person.who if person != null else Gen4Object.new()
	_place(who, row)
	who.gfx = graphics
	who.data[2] = int(number & Gen4WorldAPI.SHINY != 0)
	if person == null:
		person = Gen4MapViewPerson.new(_view, who, graphics)
		_bodies[key] = person
	person.step(graphics, false)
	person.sprite.shiny = who.data[2] != 0
	person.sprite.white = white
	if graphics >= Gen4MapViewSheet.ICONS:
		person.sprite.seek(int(row["frame"]) + (RIGHT_PICTURES if who.facing == Gen4Object.Way.EAST else 0))


func _met(at: Vector2i) -> Dictionary: ## Who stands on that square, `{mon, visible_encounter}`; empty for nobody.
	var request: Dictionary = encounters.battle_request_at(at)
	if request.is_empty():
		return {}
	var values: Dictionary = request["values"]
	var wild: Gen4FieldWild = _field().encounters.wild
	wild.method = Gen4FieldWild.METHODS[maxi(_field().encounters.kind_here(), Gen4FieldWild.Kind.GRASS)]
	return {"visible_encounter": request["visible_encounter"],
		"mon": wild.create(int(values["pokemon"]), int(values["level"]), {"personality": values["personality"], "ivs": values["ivs"],
			"form": world.form_of({"species": values["pokemon"], "personality": values["personality"]})})}
