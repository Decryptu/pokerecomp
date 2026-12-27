class_name Gen5PartyFormChange
extends Gen4PartyFormChange

## `plist_demo.c`: what a Pokémon changes its form under on Unova's party screen, and Kyurem's joining
## and parting with a dragon, which happen behind a white screen.

const ARCHIVE: StringName = &"plist_gra"
enum Change { GIRATINA, SHAYMIN, THERIAN, KYUREM, WITH_RESHIRAM, WITH_ZEKROM, WITHOUT_RESHIRAM, WITHOUT_ZEKROM }
const SPARKS_HERE: Dictionary[Change, Array] = { ## As [constant Gen4PartyFormChange.SPARKS], the frames being steps.
	Change.GIRATINA: [27, [0, 1, 2], 32, &"SEQ_SE_SYS_04"], Change.SHAYMIN: [32, [0, 1], 19, &"SEQ_SE_SYS_05"],
	Change.THERIAN: [33, [0, 1, 2], 12, &"SEQ_SE_SW_TOROS_FORM"], Change.KYUREM: [30, [0, 1, 2, 3], 55, &""],
	Change.WITH_RESHIRAM: [31, [0, 1, 2], 55, &"SEQ_SE_SW_KYUREM_02"], Change.WITH_ZEKROM: [34, [0, 1, 2], 55, &"SEQ_SE_SW_KYUREM_01"],
	Change.WITHOUT_RESHIRAM: [28, [0, 1, 2, 3, 4, 5], 65, &"SEQ_SE_SW_KYUREM_03"],
	Change.WITHOUT_ZEKROM: [29, [0, 1, 2, 3, 4, 5], 65, &"SEQ_SE_SW_KYUREM_03"],
}
const FIRST_SHAYMIN: int = 28 ## The first pair's file.
const JOINED: StringName = &"SEQ_SE_SW_KYUREM_04"
const VIEW := Vector2(6.7368, 5.0525) ## The camera's extent, from the corner of the screen.
const DEPTH: float = 128.0
const UNIT: float = 38.0 ## Pixels.
const ICON := Vector2i(24, 28) ## In a plate.

var _partner: int = -1 ## Kyurem's, or where it goes.
var _change: Change
var _whitened := Callable()


## [param whitened] changes the party, while nothing is seen of it.
func _init(page: Gen4PartyPage, then: Callable, partner: int = -1, change: Change = Change.KYUREM, whitened: Callable = Callable()) -> void:
	_partner = partner
	_change = change
	_whitened = whitened
	super(page, then)
	_clock = LIT_AFTER - 1


func _sparks_of(mon: Dictionary) -> Array:
	if not _whitened.is_valid():
		_change = {Gen4Mon.GIRATINA: Change.GIRATINA, Gen4Mon.SHAYMIN: Change.SHAYMIN}.get(int(mon["species"]), Change.THERIAN)
	var out: Array = SPARKS_HERE[_change].duplicate()
	if _change == Change.SHAYMIN and Gen5Layout.family(_page.data.id) == Gen5Layout.FIRST:
		out[0] = FIRST_SHAYMIN
	return out


func _place(slot: int) -> Vector3:
	var at := Vector2(_page.panels.place(slot) * Nds2d.TILE + ICON) / UNIT
	return Vector3(at.x, at.y, DEPTH / 2.0)


func _light() -> void:
	var lens: Projection = Projection.create_orthogonal(0.0, VIEW.x, VIEW.y, 0.0, 1.0, DEPTH) * Projection(Transform3D(Basis(), Vector3(0.0, 0.0, -DEPTH)))
	_stage = Gen4Stage.on(_page.stage)
	if _change in [Change.WITH_RESHIRAM, Change.WITH_ZEKROM]:
		_light_file(ARCHIVE, SPARKS_HERE[Change.KYUREM], _place(_page.panels.switching), lens)
		_particles = _light_file(ARCHIVE, _sparks, _place(_partner), lens)
	else:
		_particles = _light_file(ARCHIVE, _sparks, _place(_page.panels.at), lens)
	_page.sound(_sparks[3])


func _shine() -> void:
	_stage.step()
	if not _whitened.is_valid():
		super()
	elif _clock - LIT_AFTER == int(_sparks[2]):
		if _partner >= 0:
			_page.sound(JOINED)
		_page.fade(0, Gen4Page.WHITE, 6, 1, _change_party, [_page.stage] as Array[Gen4Surface])


func _change_party() -> void:
	_stage.queue_free()
	_stage = null
	_whitened.call()
	_page.sounds.append({"kind": "cry", "species": int(_page.mon()["species"]), "form": int(_page.mon()["form"])})
	_page.fade(Gen4Page.WHITE, 0, 6, 1, Callable(), [_page.stage] as Array[Gen4Surface])
