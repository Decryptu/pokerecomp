class_name Gen4ScriptSuperContest
extends Gen4ScriptCommands
## The script commands of Sinnoh's Super Contests (`scrcmd_contests.c`); [Gen4SuperContest] is the contest itself. The
## scripts count the contestants by the order they are called up in, the player the last.

const BRIGHT: int = 6 ## `SysTask_DoContestCameraFlash`
const FLASH_FRAMES: int = 4
const TURNS_FASTER: Array[int] = [1, 1, 60, 2, 2, 1, 60, 2, 0, 1, 60, 2, 3, 1, 60, 2, 1, 1, 60, 1, 2, 1, 60, 1, 0, 1, 60, 1, 3, 1, 60, 1, 1, 1, 2, 1, 0, 1, 3, 1, 1, 1, 2, 1, 0, 1, 3, 1] ## `Unk_ov5_021F9B9C`: an action of a movement and how often.
const TURNS_SLOWER: Array[int] = [1, 1, 2, 1, 0, 1, 3, 1, 1, 1, 2, 1, 0, 1, 3, 1, 1, 1, 60, 1, 2, 1, 60, 1, 0, 1, 60, 1, 3, 1, 60, 1, 1, 1, 60, 2, 2, 1, 60, 3, 0, 1, 60, 4, 3, 1, 60, 5, 1, 1] ## `Unk_ov5_021F9C00`

var contest: Gen4SuperContest
var _flashing: bool = false


func _entrant(number: int) -> int: ## `Contestant_EntryNumToID`, and the other way round.
	return Gen4SuperContest.ENTRANTS - 1 - clampi(number, 0, Gen4SuperContest.ENTRANTS - 1)


func _write(slot: int, text: String) -> bool:
	return (host.helper(Gen4ScriptNames) as Gen4ScriptNames).write(slot, text)


func cmd_new_contest(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	contest = Gen4SuperContest.new(field.data, state)
	var now: Dictionary = field.clock.now.call()
	contest.open({
		"rank": values[0], "kind": values[1], "competition": values[2], "slot": values[3], "postgame": field.national_dex() and state.flag(Gen4FieldFlags.CLEARED),
	}, (int(now["hour"]) * 60 + int(now["minute"])) * 60 + int(now.get("second", 0)))
	return false


func cmd_end_contest(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	contest.close(field.header.label)
	contest = null
	return false


func cmd_run_contest_application(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "screen", "screen": "super_contest", "contest": contest, "leaves": true})


func cmd_change_into_contest_attire(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `ov5_021E0E10`: only for the eye, until the next map.
	var body: Gen4Object = field.player.body
	var faster := Gen4ScriptMovement.of(body, PackedInt32Array(TURNS_FASTER))
	var slower := Gen4ScriptMovement.of(body, PackedInt32Array(TURNS_SLOWER))
	host.movements.append(faster)
	return context.wait(func() -> bool:
		if faster.ended and not slower.ended and slower not in host.movements:
			body.gfx = Gen4SuperContest.ATTIRES[state.gender]
			host.movements.append(slower)
		return slower.ended
	)


# --- Who takes part --------------------------------------------------------------------------------------------

func cmd_buffer_judge_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[1], contest.judge_name(values[0]))


func cmd_buffer_contestant_trainer_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[1], contest.entrants[_entrant(values[0])]["trainer"])


func cmd_buffer_contestant_mon_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[1], contest.nickname(_entrant(values[0])))


func cmd_buffer_contest_registration_entry_number(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[1], str(values[0]))


func cmd_buffer_contest_rank(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[0], contest.rank_title())


func cmd_buffer_contest_type(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[0], contest.kind_title())


func cmd_get_contest_registration_entry_num(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _entrant(Gen4SuperContest.PLAYER))
	return false


func cmd_get_contestant_obj_event_gfx(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], contest.entrants[_entrant(values[0])]["people"])
	return false


func cmd_get_contestant_mon_contest_fame(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], contest.entrants[_entrant(values[0])]["fame"])
	return false


func cmd_get_contest_mode(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], contest.mode())
	return false


func cmd_get_contest_info(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var told: Array[int] = [contest.rank, contest.kind, contest.competition, contest.slot]
	for index: int in told.size():
		set_result(values[index], told[index])
	return false


# --- How it ended ----------------------------------------------------------------------------------------------

func cmd_buffer_winning_contestant_trainer_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[0], contest.entrants[contest.winner()]["trainer"])


func cmd_buffer_winning_contestant_mon_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[0], contest.nickname(contest.winner()))


func cmd_get_player_contest_placement(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], contest.places[Gen4SuperContest.PLAYER])
	return false


func cmd_get_winning_contestant_entry_num(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], _entrant(contest.winner()))
	return false


func cmd_check_player_mon_has_ribbon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], contest.has_ribbon())
	return false


func cmd_set_ribbon_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _write(values[0], contest.ribbon_name())


func cmd_get_should_skip_award_ceremony(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], contest.skips_ceremony())
	return false


func cmd_get_first_time_victory_accessory(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var goods: Gen4ScriptGoods = host.helper(Gen4ScriptGoods) as Gen4ScriptGoods
	set_result(values[0], contest.prize(func(accessory: int) -> bool: return goods.fits(accessory, 1)))
	return false


# --- The cameras -----------------------------------------------------------------------------------------------

func cmd_start_contest_camera_flash_task(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_flashing = true
	var frames: int = 0
	for wait: int in contest.flashes(_entrant(values[0])):
		frames += wait + 1
		host.later(frames, field.put.bind({"kind": "flash", "bright": BRIGHT, "frames": FLASH_FRAMES, "sound": &"SEQ_SE_DP_KATI"}))
		frames += FLASH_FRAMES
	host.later(frames + 1, func() -> void: _flashing = false)
	return false


func cmd_wait_for_contest_camera_flash_task(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return context.wait(func() -> bool: return not _flashing)
