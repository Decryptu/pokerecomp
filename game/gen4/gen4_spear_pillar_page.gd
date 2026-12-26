class_name Gen4SpearPillarPage
extends Gen4EndingPage

## Platinum's scene at the Spear Pillar (`SpearPillarCutscene_Main`): Dialga and Palkia called, the lake's three coming
## after them, and the shadow that ends it. In the last two the bottom screen has the models and the text.

const BANK: int = 234
const TEXT_LAYER: int = 3
const DEGREE: int = 65535 / 360
const LIGHT_WAYS: Array[Vector3] = [Vector3(0.0, -0.70710678, -0.70710678), Vector3(-0.49877, -0.86621, 0.02685)]
const LIGHT_COLOURS: Array[Vector3] = [Vector3(31, 31, 31), Vector3(23, 23, 25)]
const EDGES: Array[Vector3i] = [Vector3i(2, 2, 2), Vector3i(10, 10, 10)]

var view: Gen4CutsceneView
var sky: Gen4SpearPillarSky
var target := Vector3i.ZERO ## Of the camera, in 4096ths.
var _angle: int = 0
var _models: Array[Gen4SpearPillarModel] = []
var _stage: Gen4SpearPillarStage
var _talk: Gen4Talk
var _texts: PackedStringArray


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	_texts = data.gen4_text(BANK)
	view = Gen4CutsceneView.over(top, 1)
	view.outline(EDGES)
	view.carry(top.layer(TEXT_LAYER))
	_talk = Gen4Talk.new(self, state.options)
	_talk.layer = TEXT_LAYER


func _play() -> void:
	sounds.append({"kind": "two_cries", "on": true})
	for stage: GDScript in [Gen4SpearPillarArrival, Gen4SpearPillarGuardians, Gen4SpearPillarGiratina]:
		view.clear()
		view.brightness = 0
		_models.clear()
		_stage = stage.new(self)
		await _stage.run()
	_stage = null
	sounds.append({"kind": "two_cries", "on": false})
	finish()


func step(now: Gen4Pad) -> void:
	view.point(target, Vector2i(_angle, 0))
	view.step()
	super(now)


func _step_scene() -> void:
	_talk.step(pad)
	if _stage != null:
		_stage.step()
	for model: Gen4SpearPillarModel in _models:
		model.step()


# --- What the stages ask for -----------------------------------------------------------------------------------------

func act(model: int, movements: Array[int] = [], at: Vector3 = Vector3.ZERO) -> Gen4SpearPillarModel:
	var out := Gen4SpearPillarModel.new(view.act(files, Gen4SpearPillarStage.ARCHIVE, model, movements, at))
	_models.append(out)
	view.light(LIGHT_WAYS, LIGHT_COLOURS)
	return out


func look_from(at: Vector3i, eye: Dictionary, only_height: bool = false) -> void: ## [param at] in units; with [param only_height], the rest stays where the stage before left it.
	target = Vector3i(target.x, at.y * NdsFixed.ONE, target.z) if only_height else at * NdsFixed.ONE
	_angle = eye[&"angle"]
	view.aim(target, eye[&"distance"], Vector2i(_angle, 0), eye[&"half_view"], eye[&"clip"])


func pan(steps: int, way: Vector3i, degrees: int = 0) -> void: ## `CameraPan_Update`: on its last step only the angle moves.
	var goal: int = _angle + DEGREE * degrees
	for left: int in range(steps - 1, -1, -1):
		await stepped
		if left > 0:
			_angle += DEGREE * degrees / steps
			target += way * NdsFixed.ONE / steps
	_angle = goal


func show_below(member: Dictionary, swing: int) -> void: ## The models go to the bottom screen and the sky comes on the top one.
	if view.get_parent() != bottom:
		bottom.clear()
		view.reparent(bottom, false)
	var last: Gen4SpearPillarSky = sky
	sky = Gen4SpearPillarSky.new(self, member, swing)
	if last != null:
		sky.keep_glow(last)
	view.carry(top.layer(TEXT_LAYER))


func tell(text: int) -> void:
	_talk.say(Gen4Text.filled(_texts[text], {0: state.player_name}))


func heard() -> void: ## Until it was read.
	await stepped
	while _talk.printing():
		await stepped
	hush()


func say(text: int, gone: bool = true) -> void:
	tell(text)
	await stepped
	while _talk.printing():
		await stepped
	if gone:
		hush()


func hush() -> void:
	_talk.close_box()
