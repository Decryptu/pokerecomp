class_name Gen4ScriptGyms
extends Gen4ScriptCommands
## The script commands of the gyms of Johto and Kanto, whose moving parts [Gen4FieldFeatures] runs. One left in a save
## from before its mechanism was kept has none, and its commands then do nothing.


func _begin(what: StringName) -> bool:
	field.features.begin(what)
	return false


func _here() -> Gen4FieldPuzzle:
	return field.features.puzzle


func _work(which: int = 0) -> bool: ## Something moves before the script goes on.
	field.run_task(field.features.press.bind(which))
	return true


# --- Johto -----------------------------------------------------------------------------------------------------

func cmd_violet_gym_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"violet")


func cmd_violet_gym_elevator(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _work()


func cmd_azalea_gym_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"azalea")


func cmd_azalea_gym_spinarak(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return _work(values[0])


func cmd_azalea_gym_switch(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var azalea := _here() as Gen4FieldPuzzleJohtoAzalea
	if azalea != null:
		field.run_task(azalea.flip.bind(values[0]))
	return true


func cmd_ecruteak_gym_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"ecruteak")


func cmd_bind_ecruteak_gym_candle_to_trainer_sprite(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Every trainer's script has this and the next two.
	var ecruteak := _here() as Gen4FieldPuzzleJohtoEcruteak
	if ecruteak != null and not field.approaching.is_empty():
		ecruteak.carry(field.approaching[0].who)
	return false


func cmd_unbind_ecruteak_gym_candle_from_trainer_sprite(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var ecruteak := _here() as Gen4FieldPuzzleJohtoEcruteak
	if ecruteak != null:
		ecruteak.put_down()
	return false


func cmd_extinguish_ecruteak_gym_candle(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var ecruteak := _here() as Gen4FieldPuzzleJohtoEcruteak
	if ecruteak == null:
		return true
	var beaten: Gen4Object = host.target
	if values[0] == 0:
		beaten = field.approaching[0].who if not field.approaching.is_empty() else null
	field.run_task(ecruteak.put_out.bind(beaten))
	return true


func cmd_cianwood_gym_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"cianwood")


func cmd_cianwood_gym_turn_winch(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var cianwood := _here() as Gen4FieldPuzzleJohtoCianwood
	var turns: bool = cianwood != null and cianwood.can_shut()
	set_result(values[0], turns)
	return _work() if turns else true


func cmd_blackthorn_gym_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"blackthorn")


# --- Kanto -----------------------------------------------------------------------------------------------------

func cmd_vermilion_gym_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"vermilion")


func cmd_vermilion_gym_lock_action(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var vermilion := _here() as Gen4FieldPuzzleJohtoVermilion
	if vermilion != null:
		field.run_task(vermilion.set_gate.bind(values[0], values[1] == 0))
	return true


func cmd_vermilion_gym_can_check(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var vermilion := _here() as Gen4FieldPuzzleJohtoVermilion
	set_result(values[1], vermilion.search(values[0]) if vermilion != null else Gen4FieldPuzzleJohtoVermilion.Found.NOTHING)
	return false


func cmd_resample_vermilion_gym_cans(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var vermilion := _here() as Gen4FieldPuzzleJohtoVermilion
	if vermilion != null:
		vermilion.hide_switches()
	return false


func cmd_fuchsia_gym_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"fuchsia")


func cmd_viridian_gym_init(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return _begin(&"viridian")
