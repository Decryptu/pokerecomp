class_name Gen4BattleSongs
extends RefCounted

## The song a beaten trainer leaves behind, by class.

const SINNOH: Dictionary = {
	&"SEQ_WINTGYM": [62, 64, 74, 75, 76, 77, 78, 79], &"SEQ_PL_WINBRAIN": [97, 99, 100, 101, 102], &"SEQ_WINCHAMP": [69],
	&"SEQ_WINGINGA": [72, 73, 87, 88, 89], &"SEQ_WINAKAGI": [86], &"SEQ_WINTENNO": [65, 66, 67, 68],
}
const JOHTO: Dictionary = {
	&"SEQ_GS_WIN3": [66, 67, 70, 72, 73, 74, 75, 76, 86, 87, 88, 89, 98, 103, 104, 105, 106, 107, 108, 110, 112], &"SEQ_GS_WINBRAIN": [97, 99, 100, 101, 102],
}


static func victory(family: StringName, trainer_class: int) -> StringName:
	var johto: bool = family == &"heartgold"
	var songs: Dictionary = JOHTO if johto else SINNOH
	for song: StringName in songs:
		if trainer_class in songs[song]:
			return song
	return &"SEQ_GS_WIN1" if johto else &"SEQ_WINTRAIN"
