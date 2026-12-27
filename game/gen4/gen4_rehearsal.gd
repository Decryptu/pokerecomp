class_name Gen4Rehearsal
extends NdsRehearsal
## The programs of Generation 4.

const NUMBERS: Array[int] = [1, 3, 8] ## Of the translucent parts of Johto's models, beside 0.


static func for_game(game: StringName, begins: bool) -> NdsRehearsal: ## All 3D ones of a game, for a screen that says it is loading; with those of its opening when it [param begins].
	var out := Gen4Rehearsal.new()
	var johto: bool = Gen4Layout.family(game) == &"heartgold"
	out._add_scenes()
	out._add_grounds()
	out._add(Gen4MapViewSky.program(), _corner())
	if johto:
		out._add(Gen4MapViewLamp.program(), _corner())
	if begins:
		out._add(Gen4StarterView.program(), _corner())
		if johto:
			out._add_blends()
	return _if_needed(out)


static func for_movie(jointed: bool) -> NdsRehearsal: ## [param jointed]: its models have joints, and its pictures blend into one another.
	var out := Gen4Rehearsal.new()
	out._add_scenes()
	out._add_models(jointed)
	if jointed:
		out._add_blends()
	return _if_needed(out)


static func before(page: Gen4MoviePage, jointed: bool) -> NdsRehearsal:
	var out: NdsRehearsal = for_movie(jointed) if DisplayServer.get_name() != "headless" else null
	if out != null:
		page.top.add_child(out)
	return out


func _add_scenes() -> void: ## What a [Gen4Stage] draws with, and the lines around models.
	_add(NdsEdgeLines.program(true), _corner())
	_add_particles()
	_add(Gen4Stage.program(), _corner())
	_add(Gen4Stage.mixer(), ColorRect.new())


func _add_blends() -> void:
	for number: int in NUMBERS:
		_add(Gen4ModelBody.program(NdsModelShader.program(NdsModelMesh.BLENDED, true), number), _corner())
	_add(Gen4Afterimage.mixer(), ColorRect.new())
