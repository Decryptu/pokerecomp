class_name Gen4HeartGoldPhoneRings
extends RefCounted

## The phone that rings while the player walks (`GearPhoneRingManager`, `overlay_2_gear_phone.c`): every ten
## minutes somebody may call, sooner where the story has something to tell.

enum Trigger { EGG_HATCHED, BICYCLE = 2, FULL_BOXES, DEX, EGG_LAID, NEW_POKEMON, NEXT_TEST, OBJECTS, MORE_OBJECTS, MEMORY_LOSS, EVEN_MORE_OBJECTS, PRESENT } ## `CALL_TRIGGER_*`
const CALLS: Array[Vector3i] = [ ## Who calls about each, which script, and whether the phone picks up by itself (`ov02_02253C84`).
	Vector3i(1, 13, 0), Vector3i(1, 7, 0), Vector3i(15, 85, 1), Vector3i(9, 93, 1), Vector3i(2, 0, 0), Vector3i(6, 0, 0), Vector3i(24, 0, 0),
	Vector3i(24, 142, 1), Vector3i(24, 143, 1), Vector3i(24, 144, 1), Vector3i(24, 145, 1), Vector3i(24, 146, 1), Vector3i(0, 27, 0),
]
const RINGS: StringName = &"SEQ_SE_GS_PHONE1"
const PICK_UP: int = 2047 ## The script of a call that cannot wait.
const EVERY: int = 10 ## Minutes.
const CHANCE: int = 50
const LASTS: int = 30 ## Seconds.
const AGAIN: int = 30 ## Frames.
const RECENT: Array[int] = [4, 2, 2] ## How many of each group of contacts are remembered to have called.
const GROUPS: Vector3i = Vector3i(500, 800, 1000)
const KINDS: Array[int] = [
	Gen4HeartGoldPhoneBook.Kind.ANYBODY, Gen4HeartGoldPhoneBook.Kind.BUENA, Gen4HeartGoldPhoneBook.Kind.FRIEND, Gen4HeartGoldPhoneBook.Kind.LEADER, Gen4HeartGoldPhoneBook.Kind.IRWIN,
]
const NOBODY := Vector3i(-1, 0, 0)
const SAFARI_WAITS: int = 180 ## Minutes of play.
const LONGEST_PLAY: int = 59999
const STEPS_WALKED: int = 0 ## Of the records.
const STEPS_BIKED: int = 1 ## `GAME_STAT_STEPS_BIKED`
const BIKED_ENOUGH: int = 1024
const BIKE_SHOP_CALLED: int = 0x984
const BILL_CALLED: int = 0x985
const EGG_CALLS: int = 0x99E ## `FLAG_SYS_SUBSCRIBED_TO_EGG_CALLS`
const KENJIS_DAYS: int = 6
const PASSWORD: int = 0x4033 ## `VAR_BUENAS_PASSWORD_SET`
const PASSWORDS: int = 30

var _field: Gen4Field
var _book: Gen4HeartGoldPhoneBook
var _minutes: int = 0 ## Since the last call, or the last time nobody did.
var _noticed: bool = false
var _calls: Vector3i = NOBODY ## Who, what about ([enum Gen4HeartGoldPhoneScripts.About]) and which script.
var _trigger: int = 0
var _group := Vector2i(-1, 0) ## Of who calls about nothing, and how many are in it.
var _heard: bool = false
var _frame: int = 0
var _spared: bool = false
var _since: int = 0 ## The second it began to ring.


func _init(field: Gen4Field) -> void:
	_field = field
	if field.is_heartgold():
		field.clock.minutes_pass.append(_elapse)


func ringing() -> bool:
	return _calls != NOBODY


func caller() -> String:
	return _phone_book().name_of(_calls.x) if ringing() else ""


func _phone_book() -> Gen4HeartGoldPhoneBook:
	if _book == null:
		_book = Gen4HeartGoldPhoneBook.new(_field.data)
	return _book


func _gear() -> Dictionary:
	return Gen4HeartGoldPhoneBook.gear(_field.state)


func knows(contact: int) -> bool:
	return contact in Gen4HeartGoldPhoneBook.numbers(_field.state)


func trigger(which: Trigger, soon: bool) -> void: ## `sub_02092E14`: [param soon], at the next minute.
	_gear().triggers[which] = 1
	if soon:
		_minutes = maxi(_minutes, EVERY - 1)


func _elapse(minutes: int, _hour: int) -> void: ## `sub_02092E34`: a long time away from the game does not count.
	if not _noticed:
		_noticed = true
		if minutes >= EVERY:
			return
	_minutes += minutes
	_ask_safari()


func _ask_safari() -> void: ## `sub_02092E54`: Baoba calls after three hours of play.
	var state: Gen4State = _field.state
	var stage: int = state.variable(Gen4HeartGoldPhoneScripts.SAFARI_STAGE)
	var safari: Dictionary = state.extra.get("safari", {})
	var level: int = int(safari.get("unlocked", 0))
	if stage < 3 or level >= Gen4HeartGoldPhoneScripts.MOST_SAFARI or (stage > 3 and (stage < 6 or not Gen4HeartGoldPhoneScripts.national(state))):
		return
	if range(Trigger.NEXT_TEST, Trigger.PRESENT).any(func(which: int) -> bool: return _gear().triggers.has(which)):
		return
	var played: int = state.play_seconds / 60
	var waited: bool = played - int(safari.get("since", 0)) >= SAFARI_WAITS
	if waited or played >= LONGEST_PLAY:
		trigger(safari_call(stage, level, waited), true)


func end_safari() -> void: ## The days that passed during a game of the Safari Zone.
	_tell_news(Gen4SafariAreas.new(_field.files, _field.state).end())


func _tell_news(looked: bool) -> void: ## Who is new there is something Baoba calls about.
	if looked and (_field.state.extra["safari"]["news"] as Array).is_empty():
		_gear().triggers.erase(Trigger.NEW_POKEMON)
	elif looked:
		trigger(Trigger.NEW_POKEMON, false)


static func safari_call(stage: int, level: int, waited: bool) -> Trigger:
	if stage == 3:
		return Trigger.NEXT_TEST
	if level == 3:
		return Trigger.EVEN_MORE_OBJECTS
	if not waited:
		return Trigger.MEMORY_LOSS
	return Trigger.OBJECTS if level == 0 else Trigger.MORE_OBJECTS


# --- What the story has to tell --------------------------------------------------------------------------------

func walked() -> void: ## `PlayerAvatar_IncrementStepsRecord` and `ov01_021E7A98`.
	if not _field.is_heartgold():
		return
	Gen4FieldRecords.add(_field.state, STEPS_WALKED)
	if _field.player.ride == Gen4FieldPlayer.Ride.BIKE:
		Gen4FieldRecords.add(_field.state, STEPS_BIKED)
	Gen4HeartGoldAprijuice.on_step(_field.state)


func on_step() -> void: ## `FieldSystem_UpdateBikeShop`
	if not _field.is_heartgold() or _field.player.ride != Gen4FieldPlayer.Ride.BIKE:
		return
	if not _field.state.flag(BIKE_SHOP_CALLED) and not _gear().triggers.has(Trigger.BICYCLE) and Gen4FieldRecords.value(_field.state, STEPS_BIKED) >= BIKED_ENOUGH:
		trigger(Trigger.BICYCLE, true)


func hatched(mon: Dictionary) -> void: ## `sub_02093134`
	if _field.is_heartgold() and Gen4ScriptJohto.from_togepi_egg(_field.state, mon):
		trigger(Trigger.EGG_HATCHED, true)
		_field.state.set_flag(Gen4HeartGoldPhoneScripts.HATCHED)


func egg_laid() -> void: ## `sub_0209316C`
	var state: Gen4State = _field.state
	if _field.is_heartgold() and knows(Gen4HeartGoldPhoneBook.DAY_CARE_MAN) and (state.flag(EGG_CALLS) or not state.flag(Gen4HeartGoldPhoneScripts.DAY_CARE_CALLS)):
		trigger(Trigger.EGG_LAID, true)


func caught() -> void: ## `sub_02093070`, `sub_020930C4`: Bill hears of full boxes, and Oak of every fifty species.
	if not _field.is_heartgold():
		return
	if knows(Gen4HeartGoldPhoneBook.BILL) and not _field.state.flag(BILL_CALLED) and not _field.has_room():
		trigger(Trigger.FULL_BOXES, true)
	var fifties: int = mini(Gen4FieldRecords.count(_field.files, _field.state.dex_caught, false) / 50, 9)
	if fifties > 0 and knows(Gen4HeartGoldPhoneBook.OAK) and not _field.state.flag(Gen4HeartGoldPhoneScripts.ALL_DONE + fifties):
		trigger(Trigger.DEX, false)


func save_up(gained: int) -> void: ## `sub_0205230C`
	if Gen4HeartGoldSavings.put_by(_field.files, _field.state, gained, _field.below):
		trigger(Trigger.PRESENT, true)


func new_day(days: int) -> void: ## `sub_0202F294`: Kenji goes back to his training. `Save_VarsFlags_UpdateBuenasPasswordSet`
	var gear: Dictionary = _gear()
	var kenji: int = Gen4HeartGoldPhoneBook.KENJI
	gear["kenji_ready"] = false
	Gen4HeartGoldPhoneBook.promise(_field.state, kenji, 0)
	Gen4HeartGoldPhoneBook.seek(_field.state, kenji, false)
	var left: int = int(gear.get("kenji_days", 0))
	gear["kenji_days"] = left - days if left >= days else _field.below(KENJIS_DAYS) + 1
	Gen4HeartGoldAprijuice.pass_days(_field.state, days)
	_tell_news(Gen4SafariAreas.new(_field.files, _field.state).pass_days(days))
	var word: int = _field.below(PASSWORDS)
	_field.state.set_variable(PASSWORD, (word + int(word == _field.state.variable(PASSWORD))) % PASSWORDS)


# --- Who calls -------------------------------------------------------------------------------------------------

func asks() -> bool: ## `ov02_02251F20`, of a player who stands still with nothing else to do. Whether a script began.
	if ringing() or _minutes < EVERY or not _field.header["calls_in"]:
		return false
	var which: int = _due()
	if which >= 0:
		_trigger = which
		call_by(CALLS[which].x, Gen4HeartGoldPhoneScripts.About.TRIGGER, CALLS[which].y)
		if CALLS[which].z != 0:
			spare()
			_field.run_script(PICK_UP)
			return true
		_ring()
	elif _field.below(100) > CHANCE or not _someone():
		_minutes = 0
	return false


func _due() -> int: ## `ov02_02252218`: one of what the story has to tell, or -1.
	var out: Array[int] = []
	for which: int in CALLS.size():
		var who: int = CALLS[which].x
		if not _gear().triggers.has(which):
			continue
		if knows(who) if who == Gen4HeartGoldPhoneBook.DAY_CARE_MAN else _phone_book().map(who) != _field.map:
			out.append(which)
	return out[_field.below(out.size())] if not out.is_empty() else -1


func _someone() -> bool: ## `ov02_02251FDC`: one of a third of those the player knows, whom nobody has heard from for a while.
	var drawn: int = _field.below(GROUPS.z)
	var group: int = 0 if drawn < GROUPS.x else 1 if drawn < GROUPS.y else 2
	var book: Gen4HeartGoldPhoneBook = _phone_book()
	var all: Array[int] = Gen4HeartGoldPhoneBook.numbers(_field.state).filter(func(who: int) -> bool: return book.group(who) == group and book.kind(who) in KINDS)
	var recent: Array = _recent(group)
	if recent.size() == all.size():
		recent.clear()
	var free: Array[int] = all.filter(func(who: int) -> bool: return not recent.any(func(one: Variant) -> bool: return int(one) == who) and _can_call(who))
	if free.is_empty():
		return false
	_group = Vector2i(group, all.size())
	call_by(free[_field.below(free.size())], Gen4HeartGoldPhoneScripts.About.ANYTHING, 0)
	_ring()
	return true


func _can_call(who: int) -> bool:
	var book: Gen4HeartGoldPhoneBook = _phone_book()
	if book.map(who) == _field.map:
		return false
	if who == Gen4HeartGoldPhoneBook.BUENA:
		return not Gen4HeartGoldPhoneScripts.airs(_field.clock.hour()) and not _field.state.flag(Gen4HeartGoldPhoneScripts.TAKEOVER)
	return book.map(who) != Gen4HeartGoldPhoneScripts.PARK or not _field.state.flag(Gen4HeartGoldPhoneScripts.CONTEST)


func _recent(group: int) -> Array:
	return (_gear().get_or_add("recent", [[], [], []]) as Array)[group]


static func remember(recent: Array, most: int, group: int, who: int) -> void: ## `sub_0202AB18`: [param group] is how many could call.
	if recent.size() >= most:
		if group == most + 1:
			recent.clear()
		else:
			recent.pop_front()
	recent.append(who)


# --- The ringing -----------------------------------------------------------------------------------------------

func call_by(who: int, about: Gen4HeartGoldPhoneScripts.About, script_number: int) -> void: ## `GearPhoneRingManager_SetCallerParams`
	_calls = Vector3i(who, about, script_number)
	_since = 0


func _ring() -> void:
	_heard = true
	_frame = 0


func step() -> void:
	if not ringing():
		return
	if _heard:
		if _frame == 0:
			if _field.sounds(&"effect"):
				_frame = AGAIN / 2
			else:
				_field.sound(RINGS)
		_frame = (_frame + 1) % AGAIN
	if _field.frame % Gen4Field.CLOCK_EVERY == 0 and _field.idle():
		_wear_off()


func _wear_off() -> void: ## `GearPhoneRingManager_HandleTimeAdvance`
	var now: int = Time.get_unix_time_from_datetime_dict(_field.clock.now.call())
	if _since == 0:
		_since = now
	elif now < _since or now - _since > LASTS:
		stop()


func spare() -> void: ## What begins on this step leaves it ringing.
	_spared = true


func interrupt() -> void: ## Something began.
	if not _spared:
		stop()
	_spared = false


func stop() -> void: ## `GearPhoneRingManager_ResetIfActive`: nobody answered, or something else is done.
	if ringing():
		_calls = NOBODY
		_heard = false
		_minutes = 0


func take() -> Vector3i: ## The Pokégear is opened: who calls, what about and which script, or [constant NOBODY].
	var out: Vector3i = _calls
	if out.y == Gen4HeartGoldPhoneScripts.About.TRIGGER:
		_gear().triggers.erase(_trigger)
	elif ringing() and out.y == Gen4HeartGoldPhoneScripts.About.ANYTHING:
		remember(_recent(_group.x), RECENT[_group.x], _group.y, out.x)
	stop()
	return out
