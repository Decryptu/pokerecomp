class_name Gen4SpearPillarModel
extends RefCounted

## A model of the Spear Pillar's cutscene and how its animations play (`CutsceneModel_Update`). People have a sheet of
## poses for one, which they are put through step by step (`PoseSequence_UpdateMovement`).

enum Pose { BACK = 1, NORTH = 5, SOUTH = 6, PUSHED = 9 }
const SHEET: Dictionary[int, Array] = { ## The pictures of a pose, [constant BEAT] frames each.
	Pose.BACK: [1, 2, 3, 2], Pose.NORTH: [0, 0, 0, 0], Pose.SOUTH: [4, 4, 4, 4], Pose.PUSHED: [0, 0, 0, 0],
}
const BEAT: int = 4
const BEATS: int = 4

var actor: Gen4CutsceneView.Actor
var playing: bool = false
var looping: bool = false
var together: bool = false ## Every animation, and not just the first.
var second: bool = false ## The second one plays along once,
var second_loops: bool = false ## or over and over.
var speed: float = 1.0
var _poses: Array[Vector3] = [] ## A pose, how many times, and how far north a step of it goes.
var _left: int = 0
var _beat: int = 0


func _init(shown: Gen4CutsceneView.Actor) -> void:
	actor = shown


func play() -> void:
	actor.shown = true
	playing = true


func strike(poses: Array[Vector3]) -> void:
	playing = true
	_poses = poses.duplicate()
	_left = int(poses[0].y)


func step() -> void:
	if not playing:
		return
	var over: bool = false
	if not _poses.is_empty():
		_walk()
	elif looping:
		actor.films[0].turn(speed)
	else:
		for film: Gen4CutsceneView.Film in (actor.films if together else actor.films.slice(0, 1)):
			over = film.forward(speed)
	if second_loops:
		actor.films[1].turn(speed)
	if second:
		actor.films[1].forward(speed)
	if over:
		playing = false


func _walk() -> void:
	var now: Vector3 = _poses[0]
	if _beat == BEATS:
		_beat = 0
		_left -= 1
		if _left == 0:
			_poses.pop_front()
			playing = not _poses.is_empty()
			_left = int(_poses[0].y) if playing else 0
	elif _beat > 0 or _left != int(now.y):
		actor.at -= Vector3(0.0, 0.0, now.z)
	if playing:
		_turn_picture(int(_poses[0].x))


func _turn_picture(pose: int) -> void:
	var film: Gen4CutsceneView.Film = actor.films[0]
	var next: float = film.frame + speed
	if int(next) == int(film.frame):
		film.frame = next
	else:
		film.frame = SHEET[pose][_beat] * BEAT
		_beat += 1
