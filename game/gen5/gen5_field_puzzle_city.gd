class_name Gen5FieldPuzzleCity
extends Gen5FieldPuzzle
## Black City and White Forest as [Gen5City] has them today: the houses, who lives there, and in the forest's grass the
## Pokémon that came with them.

const VIEW: int = 24 ## The camera's setting, the same for any number of people.
const WAYS: Dictionary[Gen5Wild.Kind, Gen5City.Way] = {
	Gen5Wild.Kind.GRASS: Gen5City.Way.GRASS, Gen5Wild.Kind.DARK: Gen5City.Way.DARK, Gen5Wild.Kind.SURF: Gen5City.Way.WATER,
}

var city: Gen5City
var _steps: int = 0


func enter() -> void:
	city = Gen5City.new(field.data, field.state)
	city.welcome()
	var blocks := Gen5CityBlocks.new(field.files, city, field.state.trainer_id)
	blocks.build(field.ground.matrix)
	blocks.shut_doors(field.events)
	field.ground.enter(field.ground.matrix, field.header.type)
	field.header["camera"] = VIEW
	for row: Dictionary in city.rows():
		field.crowd.add_row(row)


func on_step() -> bool: ## `FIELD_ENCOUNT_CheckWfbcEncount`
	_steps += 1
	var chance: int = floori((_steps - 1) * sqrt(city.people().size()) * 4.0)
	if not city.forest or field.powers.wild_rate(chance) <= field.below(100):
		return false
	var kind: int = field.encounters.kind_at(field.player.body.under)
	var who: Vector2i = city.brought(WAYS[kind]) if WAYS.has(kind) else Vector2i.ZERO
	if who == Vector2i.ZERO:
		return false
	_steps = 0
	var wild := Gen5Wild.new(field, PackedByteArray(), Gen5Wild.Kind.GRASS, false)
	field.encounters.fight({"wild": [wild.create(who.x, who.y, 0)], "dark_grass": kind == Gen5Wild.Kind.DARK})
	return true
