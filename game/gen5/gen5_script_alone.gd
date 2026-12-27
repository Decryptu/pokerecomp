class_name Gen5ScriptAlone
extends Gen5ScriptCommands
## What the scripts are told of wireless, Wi-Fi and the servers of the time by a console that nobody answers, and the
## commands that only prepare or put away the memory of another.

const ANSWERS: Dictionary[StringName, Array] = {
	&"broadcast_game_beacon": [],
	&"trial_house_work_init": [], &"trial_house_work_delete": [], &"trial_house_set_download_mode": [], &"trial_house_save_data": [],
	&"trial_house_download_examination": [0], &"trial_house_get_examination_type": [0],
	&"tournament_count_downloads": [0], &"tournament_set_download_slot": [], &"tournament_get_download_slot": [0], &"tournament_show_downloads": [0, 0],
	&"tournament_download": [0], &"tournament_dummy": [], &"tournament_check_entry_parties": [0],
}


func more() -> Dictionary:
	var out: Dictionary = {}
	for name: StringName in ANSWERS:
		out[name] = host.answering(ANSWERS[name])
	return out
