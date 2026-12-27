class_name Gen5Rehearsal
extends NdsRehearsal
## The programs of Generation 5: its places, its battles and their creatures, and the veil of its weather.


static func for_game(_game: StringName, _begins: bool) -> NdsRehearsal:
	var out := Gen5Rehearsal.new()
	out._add_grounds()
	out._add(NdsEdgeLines.program(true), _corner())
	out._add_particles()
	out._add(Gen5MapViewVeil.program(), _corner())
	for before: bool in [false, true]:
		out._add(Gen5Backcloth.program(before), _corner())
	for clear: bool in [false, true]:
		out._add(Gen5Fighter.program(Gen5Fighter.CLEAR if clear else Gen5Fighter.SOLID, clear), _corner())
	out._add(Gen5Fighter.program(Gen5Fighter.SHADE, true), _corner())
	return _if_needed(out)
