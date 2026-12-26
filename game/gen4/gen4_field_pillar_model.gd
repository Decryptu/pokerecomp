class_name Gen4FieldPillarModel
extends RefCounted

## A model that a scene of the Spear Pillar puts on the map (`Easy3DObject`). The scene moves its animations on by
## itself (`Easy3DAnim`), all at the same frame.

var prop := Gen4MapViewProp.new()
var frame: float = 0.0
var frames: int = 0


func _init(view: Gen4MapView, archive: StringName, member: int, movements: Array[int] = []) -> void:
	var made: Gen4MapViewModel = Gen4MapViewModel.open(view.atlas, member, view.files.member(archive, member), -1, false)
	for movement: int in movements:
		var file: PackedByteArray = view.files.member(archive, movement)
		var kind: NdsModelAnimation = NdsModelAnimation.parse(file)
		made.animations.append(file)
		made.model.whole = made.model.whole or kind != null and kind.kind == NdsModelAnimation.SHOWN
		Gen4FieldShowsBoat.let_fade(made.model, kind)
	made.finish()
	prop.setup(view.atlas, member, made)
	view.atlas.commit()
	prop.stand(view)
	if not movements.is_empty():
		prop.play_files(made.animations, NdsModelPlayer.FOREVER)
		frames = prop.frames()


func twin(view: Gen4MapView) -> Gen4MapViewProp: ## Another copy, for a model that nothing animates.
	var out := Gen4MapViewProp.new()
	out.setup(view.atlas, prop.number, prop.model)
	out.stand(view)
	return out


func forward() -> bool: ## `Easy3DAnim_Update`: true once it is over.
	frame = minf(frame + 1.0, frames)
	prop.seek(mini(int(frame), frames - 1))
	return frame == frames


func turn(speed: float) -> void: ## `Easy3DAnim_UpdateLooped`, whose turn backwards is made good only once.
	frame = fmod(frame + speed, frames) if speed > 0.0 else frame + speed + (frames if frame + speed < 0.0 else 0)
	prop.seek(int(frame))
