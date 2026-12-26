class_name Gen4TransitionLeader
extends Gen4TransitionEffect

## The gym leaders of Platinum (`EncounterEffect_GymLeader`), and HeartGold's with its rival
## (`ov115_0225F220`): a banner in the gym's colours sweeps in, and the leader on it, dark until the
## screen flashes and the name is there.

const FIRST: int = 12 ## `ENCEFF_CUTIN_LEADER_ROARK`, then in the order of the badges' members; Falkner in HeartGold.
const LAST: int = 19
const JOHTO_LAST: int = 28 ## After Johto's eight leaders come Kanto's, then the rival.
const LEADERS: int = 8
const BANNERS: int = 15 ## The first's palette, tiles and map; the others' follow.
const JOHTO_BANNERS: int = 20 ## The tiles come first there. The leaders of Kanto have the same eight.
const BANNER_FILES: int = 3
const PORTRAITS: Dictionary[StringName, int] = {&"platinum": 55, &"heartgold": 63} ## Palette, tiles, cells and animations.
const PORTRAIT_FILES: int = 4
const PORTRAIT_ROW: int = 0
const VERSUS_ROW: int = 1
const DIM: int = 14 ## Sixteenths of black over a portrait before the flash, and over the field after it.
const HEIGHT: float = 66.0
const FROM: float = 272.0
const TO: float = 214.0


func play(kind: int) -> void:
	leaves = WHITE
	leaves_below = WHITE
	var who: Dictionary = foe()
	var name: Gen4Window = label(who["name"], Vector2(TO - 92.0, 80.0), Vector2i(16, 2))
	var files: int = PORTRAITS[family] + (kind - FIRST) * PORTRAIT_FILES
	var leader: Gen4Sprite = sprite([files + 1, files + 2, files + 3], files, Vector2(FROM, HEIGHT), false, PORTRAIT_ROW)
	var versus := Gen4TransitionVersus.new(self, Vector2(72.0, 74.0), VERSUS_ROW)
	portray(PORTRAIT_ROW, files, who["class"], DIM)
	await ticked
	await after_flash(WHITE, WHITE, 1)
	await ticked
	sweep(banner(_banner_files(kind - FIRST), 8, 30), 6)
	while not gone:
		await ticked
	await wait(11)
	while not versus.step():
		await ticked
	await ticked
	leader.visible = true
	var across: Gen4Tween = Gen4Tween.curved(FROM, TO, -64.0, 4)
	await follow([across], func() -> void: leader.position.x = floorf(across.at()))
	await wait(11)
	await light(0, WHITE, 3)
	portray(PORTRAIT_ROW, files, who["class"], 0)
	veil(Color(0.0, 0.0, 0.0, DIM / 16.0))
	name.visible = true
	await ticked
	await light(WHITE, 0, 3)
	await wait(27)
	await ticked
	await wipe_away(0, 15, true)
	await ticked


func _banner_files(number: int) -> Array[int]:
	if family != &"heartgold":
		var own: int = BANNERS + number * BANNER_FILES
		return [own, own + 1, own + 2]
	var first: int = JOHTO_BANNERS + (LEADERS if number == JOHTO_LAST - FIRST else number % LEADERS) * BANNER_FILES
	return [first + 1, first, first + 2]
