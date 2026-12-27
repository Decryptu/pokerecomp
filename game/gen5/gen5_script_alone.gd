class_name Gen5ScriptAlone
extends Gen5ScriptCommands
## What the scripts are told of wireless, Wi-Fi and the servers of the time by a console that nobody answers, and the
## commands that only prepare or put away the memory of another.

const ANSWERS: Dictionary[StringName, Array] = {
	&"trial_house_work_init": [], &"trial_house_work_delete": [], &"trial_house_set_download_mode": [], &"trial_house_save_data": [],
	&"trial_house_download_examination": [0], &"trial_house_get_examination_type": [0],
}


func more() -> Dictionary:
	var out: Dictionary = {}
	for name: StringName in ANSWERS:
		out[name] = host.answering(ANSWERS[name])
	return out
