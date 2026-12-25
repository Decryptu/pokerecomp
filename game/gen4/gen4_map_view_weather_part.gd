class_name Gen4MapViewWeatherPart
extends RefCounted

## One thing a weather is made of: what falls, its fog, its picture. All of a weather's parts rise
## together, hold until it is told to stop, then sink together (`UnkStruct_ov5_021DB4B8.unk_BA2`).


func begin(_fogged: bool) -> void: ## From nothing; [param _fogged] when another weather's fog is still there.
	pass


func full() -> void: ## From nothing to all of it at once.
	pass


func rise() -> bool: ## A step on the way up, true once it is there. Asked again until every part is.
	return true


func hold() -> void: ## A step at its height.
	pass


func leave(_keep_fog: bool) -> void: ## Starts sinking; the next weather takes over the fog with [param _keep_fog].
	pass


func sink() -> bool: ## A step on the way down, true once nothing is left.
	return true


func finished() -> bool: ## Asked once all of them have sunk: whether nothing is left on the screen.
	return true


func pass_step() -> void: ## After any of these: what moves by itself.
	pass


func drop() -> void:
	pass
