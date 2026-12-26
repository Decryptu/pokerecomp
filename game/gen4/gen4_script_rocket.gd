class_name Gen4ScriptRocket
extends Gen4ScriptCommands
## The script commands of Team Rocket's hideout and of Lance at the Lake of Rage (`scrcmd_pokemon_misc.c`).

const TRAPS: Array[Array] = [ ## `ov02_02253264`: the model and its animations, and the sound.
	[10, [11], &"SEQ_SE_GS_DENKI_TRAP"],
	[3, [4, 5], &"SEQ_SE_GS_DOKU_TRAP"],
	[6, [7, 8, 9], &"SEQ_SE_GS_IWA_TRAP"],
]
const TRAP: int = 60 ## Tags.
const CABLE: int = 61
const CABLES: Array[int] = [149, 152, 153] ## `ov03_0225945C`: from each Electrode to the machine.
const BEATEN: int = 0x96B ## The first Electrode's flag.


func cmd_hg_2c4(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov02_022460AC`: the floor goes off under the player.
	field.run_task(_go_off.bind(TRAPS[values[0]]))
	return true


func _go_off(trap: Array) -> void:
	var at: Vector3 = Vector3(field.player.body.position) / Gen4Object.UNIT
	var animations := PackedInt32Array(trap[1])
	put({"kind": "model_add", "tag": TRAP, "archive": Gen4FieldGoldShows.ARCHIVE, "model": trap[0], "animations": animations, "at": at})
	field.sound(trap[2])
	await field.wait(Gen4MapViewModels.length(field.files, Gen4FieldGoldShows.ARCHIVE, animations) + 1)


func cmd_hg_2c5(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `ov02_022462E8`: a Persian saw the player.
	return ask(context, {"kind": "alarm"})


func cmd_hg_2c6(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `ov03_02256BA8`
	for cable: int in CABLES.size():
		if field.props.hold(field.ground, [CABLES[cable]], CABLE + cable):
			field.props.play(CABLE + cable, int(state.flag(BEATEN + cable)), &"", 0)
	return false


func cmd_hg_307(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov02_022469B4`: Lance flies off on his Dragonite.
	var who: Gen4Object = field.crowd.find(values[0])
	var mount: Gen4Object = field.crowd.find(values[1])
	return false if who == null or mount == null else ask(context, {"kind": "departure", "object": who, "mount": mount})
