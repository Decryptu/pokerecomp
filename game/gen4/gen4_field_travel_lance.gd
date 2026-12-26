class_name Gen4FieldTravelLance
extends Gen4FieldTravelFly
## Lance leaves the Lake of Rage on his Dragonite (`ov02_022494C4`): the flight of the player, for somebody else.

const LANCE: int = 2 ## Of the figures the bird carries.

var _who: Gen4Object
var _aside := Vector2.ZERO ## From the player, who is in the middle.


func leave(who: Gen4Object, mount: Gen4Object) -> void:
	_who = who
	var apart: Vector3i = who.position - _shows.body().position
	_aside = Vector2(apart.x / 2.0, apart.z) / Gen4Object.UNIT
	var rider: Gen4Sprite = Gen4FieldCutIn.player_sprite(_page, LANCE)
	rider.play(Gen4FieldCutIn.Pose.HIDDEN_BALL)
	rider.position = Gen4FieldCutIn.AFOOT + _aside
	rider.hide()
	mount.hidden = true
	await _shows.ball.take_off(mount)
	await _shows.wait(Gen4FieldCutIn.CALLS)
	fetch(rider)
	while stage != Stage.TAKEN:
		await _shows.ticked
		step()
	_page.sound(&"SEQ_SE_DP_FW019")
	while stage != Stage.GONE:
		await _shows.ticked
		step()
	close()
	rider.queue_free()


func fetch(rider: Gen4Sprite) -> void:
	super(rider)
	_base += _aside
	bird.position += _aside


func _take() -> void:
	var seen: bool = not _shows.body().hidden
	super()
	_shows.body().hidden = not seen
	_who.hidden = true
