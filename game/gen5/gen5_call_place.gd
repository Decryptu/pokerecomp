class_name Gen5CallPlace
extends RefCounted

## Where someone is who is seen on the sequels' Xtransceiver (`local_tvt_calldata.c`): the picture for a zone, by what a battle there
## would be fought on, and what falls from its sky.

const GRASS: int = 3
const PICTURES: Dictionary[int, Array] = { ## The backgrounds of battles that each stands for; the others are [constant GRASS].
	0: [9, 11, 12, 13, 14, 15, 16, 17], 1: [4, 5], 2: [2, 3], 4: [7], 5: [8], 6: [10],
}
const HOURS: Dictionary[Gen5FieldClock.Part, int] = {Gen5FieldClock.Part.MORNING: 0, Gen5FieldClock.Part.DAY: 0, Gen5FieldClock.Part.EVENING: 1}
const LATE: int = 2


static func of(field: Gen5Field, zone: int) -> Dictionary: ## `{place, sky}`
	return {"place": picture(int(field.header_of(zone).battle_bg)), "sky": sky(Gen5ZoneWeather.of(field, zone))}


static func picture(background: int) -> int:
	for number: int in PICTURES:
		if background in PICTURES[number]:
			return number
	return GRASS


static func sky(weather: int) -> int:
	match weather:
		Gen5ZoneWeather.RAIN, Gen5ZoneWeather.THUNDERSTORM, Gen5ZoneWeather.GUSTY_RAIN:
			return 0
		Gen5ZoneWeather.SANDSTORM, Gen5ZoneWeather.OTHER_SANDSTORM:
			return 1
		Gen5ZoneWeather.FLAKES, Gen5ZoneWeather.BLIZZARD, Gen5ZoneWeather.FLUTTER, Gen5ZoneWeather.DIAMOND_DUST:
			return 2
	return Gen5CallScreen.CLEAR_SKY


static func hour(field: Gen5Field) -> int: ## Day, evening or night.
	return HOURS.get(field.clock.part(), LATE)
