class_name Gen4ScriptGold
extends Gen4ScriptCommands
## HeartGold and SoulSilver's own script commands that the whole story uses: the Pokémon walking behind, the
## Pokégear, and the menus of the lower screen. Those that do what a Sinnoh command does share its method.

const SAME: Dictionary[String, String] = {
	"call_std": "call_common_script", "non_npc_msg": "message_instant", "npc_msg": "message", "non_npc_msg_var": "message_var", "npc_msg_var": "message_no_skip",
	"hold_msg": "close_message_without_erasing", "direction_signpost": "draw_signpost_instant_message", "set_signpost_map": "draw_signpost_text_box",
	"trainer_tips": "draw_signpost_scrolling_message", "unused_02a": "set_var_from_value", "menu_init_std_gmm": "init_global_text_menu", "menu_init": "init_local_text_menu",
	"menu_item_add": "add_list_menu_entry", "loto_id_get": "get_jubilife_lottery_trainer_id", "loto_id_search": "check_for_jubilife_lottery_winner",
	"loto_id_set": "randomize_jubilife_lottery",
	"get_party_mon_form3": "get_party_mon_form",
}
const FRIENDS: Array[int] = [97, 0] ## `SPRITE_HEROINE` beside a boy, `SPRITE_HERO` beside a girl.
const CONTACTS: int = 75 ## `NUM_PHONE_CONTACTS`
const BALLS_IN_LAB: Array[Vector3] = [Vector3(8.1875, 0.0, 4.0625), Vector3(8.8125, 0.0, 4.0625), Vector3(8.5, 0.0, 4.5)] ## In tiles.
const BALL_MODEL: int = 0x8D
const FALKNERS_GIFT: int = 0x73 ## `FLAG_GOT_TM51_FROM_FALKNER`
const MET_BOY: int = 0x99 ## `FLAG_MET_PASSERBY_BOY`
const BALL_TAG: int = 40
const LEAGUE_HALL: int = 0x12C
const CENTERS: Array[int] = [ ## `sPokemonCenterMaps`
	0x45, 0x51, 0x9E, 0xA6, 0xA9, 0xB9, 0xE2, 0xEC, 0xF6, 0x125, 0x166, 0x189, 0x197, 0x1AC, 0x1B2, 0x1D2, 0x1DB, 0x1E2, 0x1F5, 0x1FC, 0x1FF, 0x202, 0x210, 0x216,
]

var _talk: Gen4FieldShowsTalk ## Held while it lasts.


func follower() -> Gen4Object:
	return field.crowd.find(Gen4Object.MATE)


func first_able() -> int: ## `GetIdxOfFirstAliveMonInParty_CrashIfNone`
	for slot: int in state.party.size():
		if int(state.party[slot].hp) > 0 and not state.party[slot].egg:
			return slot
	return 0


# --- The Pokémon behind the player -----------------------------------------------------------------------------

func cmd_check_follower_active(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], follower() != null)
	return false


func cmd_check_follower_stowed(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], follower() == null or follower().hidden)
	return false


func cmd_get_follow_poke_party_index(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], first_able())
	return false


func cmd_get_party_lead_alive(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], first_able())
	return false


func cmd_follow_mon_face_player(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var who: Gen4Object = follower()
	if who != null:
		who.face(Gen4Object.opposite(field.player.body.facing))
	return false


func cmd_toggle_following_pokemon_movement(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if follower() != null:
		follower().paused = values[0] != 0
	return false


func cmd_following_pokemon_movement(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if follower() != null:
		field.crowd.set_movement(follower(), values[0])
	return true


func cmd_wait_following_pokemon_movement(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var who: Gen4Object = follower()
	return who == null or context.wait(func() -> bool: return not who.walking)


func cmd_set_follow_mon_inhibit_state(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.memory["follower_kept_in"] = values[0] != 0
	return false


func cmd_add_follower_mood(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.follower.please((values[0] ^ 0x80) - 0x80)
	return false


func cmd_revert_shaymin(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `ov02_022523B4`
	field.run_task(field.follower.change_form)
	return true


func cmd_follow_mon_interact(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `FieldSystem_FollowMonInteract`
	_talk = Gen4FieldShowsTalk.new(field)
	field.run_task(_talk.talk)
	return true


func cmd_hg_254(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov01_022055DC`: whether it fills more than its square.
	set_result(values[0], follower().data[1] >> 8 & 15 if follower() != null else 0)
	return false


func cmd_hg_255(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(field.follower.feel.bind(0))
	return true


func cmd_hg_256(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Every script gives 1.
	field.run_task(field.follower.swap)
	return true


func cmd_hg_257(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(field.follower.hop_in)
	return true


func cmd_hg_2d8(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.follower.glow.bind(values[0], values[1]))
	return true


func cmd_hg_2db(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(field.follower.swell)
	return true


func cmd_hg_2dd(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov02_02250780`
	set_result(values[1], int(values[0] in Gen4Mon.types(field.data, state.party[first_able()])))
	return false


func cmd_hg_33d(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ScrCmd_829`
	set_result(values[0], int(follower() != null and not follower().hidden and field.follower.beside()))
	return false


func cmd_hg_2de(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.follower.hop.bind(values[0]))
	return true


func cmd_hg_258(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(field.follower.go_in.bind(false))
	return true


func cmd_hg_25d(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ov01_02205720`: on that side of the player, looking that way.
	if follower() != null:
		var side: Vector2i = Gen4Object.STEPS[values[0]] if values[0] < Gen4Object.STEPS.size() else Vector2i.ZERO
		field.follower.stand(field.player.body.tile + Vector3i(side.x, 0, side.y), values[1])
	return false


func cmd_hg_25e(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if follower() != null:
		field.follower.call_back(true)
		field.follower.pops = true
	return false


func cmd_hg_25f(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if follower() != null:
		field.follower.stand(field.player.body.tile, Gen4Object.Way.SOUTH)
	return false


func cmd_hg_260(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if follower() != null:
		field.follower.let_out()
	return false


func cmd_hg_261(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `sub_020659CC`: it stops where it is.
	if follower() != null:
		field.follower.stand(follower().tile, follower().facing)
	return true


func cmd_update_daycare_mon_objects(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## `ScrCmd_UpdateDaycareMonObjects`: the guests stroll in the yard.
	field.follower.show_guests()
	return false


# --- The Pokégear ----------------------------------------------------------------------------------------------

func gear() -> Dictionary: ## `{cards, numbers, triggers, maps}`
	return state.extra.get_or_add("gear", {"cards": 0, "numbers": [], "triggers": {}, "maps": 0})


func cmd_register_pokegear_card(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## 1 the map, 2 the radio, else the phone.
	gear()["cards"] = int(gear().cards) | 1 << (values[0] if values[0] in [1, 2] else 0)
	return false


func cmd_register_gear_number(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	if values[0] < CONTACTS and not _knows(values[0]):
		(gear().numbers as Array).append(values[0])
	return false


func _knows(number: int) -> bool:
	return (gear().numbers as Array).any(func(own: Variant) -> bool: return int(own) == number)


func cmd_check_registered_phone_number(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], _knows(values[0]))
	return false


func cmd_set_phone_call_trigger(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.rings.trigger(values[0] as Gen4HeartGoldPhoneRings.Trigger, values[1] != 0)
	return false


func cmd_unset_phone_call_trigger(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	gear().triggers.erase(values[0])
	return false


func cmd_set_phone_call(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.rings.call_by(values[0], values[1] as Gen4HeartGoldPhoneScripts.About, values[2])
	return true


func cmd_run_phone_call(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(field.ask.bind({"kind": "screen", "screen": "phone"}))
	return true


func cmd_get_phone_book_rematch(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], Gen4HeartGoldPhoneBook.new(field.data).rematch(state, values[0], Gen4HeartGoldPhoneBook.hour_of(field.clock.hour())))
	return false


func cmd_set_map_unlock_level(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	gear()["maps"] = values[0]
	return false


func cmd_radio_music_is_playing(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[1], int(field.memory.get("radio_song", 0)) == values[0])
	return false


# --- People and Pokémon ----------------------------------------------------------------------------------------

func cmd_get_friend_sprite(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	set_result(values[0], FRIENDS[mini(state.gender, 1)])
	return true


func cmd_give_mon(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## The fifth operand would choose the ability; 0 leaves it to the Pokémon.
	set_result(values[5], (host.helper(Gen4ScriptParty) as Gen4ScriptParty).give(values[0], values[1], values[2], values[3]))
	return false


func cmd_get_player_state(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `PLAYER_STATE_*`: on foot, on the bicycle, on the water, in the uniform.
	set_result(values[0], field.player.ride)
	return false


func cmd_get_map_kind(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## 1 a Pokémon Center, 2 the hall before the League.
	set_result(values[1], 1 if values[0] in CENTERS else (2 if values[0] == LEAGUE_HALL else 0))
	return false


func cmd_rocket_costume_flag_action(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	state.set_flag(Gen4FieldFlags.COSTUME, values[0] != 0)
	return false


func cmd_place_starter_balls_in_elms_lab(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Fewer as the others are taken.
	var left: int = 3
	if state.flag(FALKNERS_GIFT):
		left = 0
	elif state.flag(MET_BOY):
		left = 1
	elif not state.party.is_empty():
		left = 2
	for ball: int in left:
		field.props.add(BALL_TAG + ball, BALL_MODEL, BALLS_IN_LAB[ball])
	return false


func cmd_buffer_party_mon_species_name_indef(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var names := host.helper(Gen4ScriptNames) as Gen4ScriptNames
	return names.write(values[0], names.of(&"species_names_with_articles", int(names.mon_in(values[1]).get("species", 0))))


func cmd_set_hall_of_fame_seen_flag(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	state.set_flag(Gen4FieldFlags.NO_SURF_SONG, true)
	return false


func cmd_whirlpool(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(field.moves.whirl.bind(field.player.body.facing, values[0]))
	return true


func cmd_nop_var490(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return false


func cmd_script_overlay_cmd(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Loads code on the cartridge.
	return false


func cmd_sys_set_sleep_flag(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return false


# --- The lower screen ------------------------------------------------------------------------------------------

func cmd_touchscreen_menu_hide(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "lower_menu", "on": false})
	return true


func cmd_touchscreen_menu_show(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "lower_menu", "on": true})
	return true


func cmd_menu_exec(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return (host.helper(Gen4ScriptTalk) as Gen4ScriptTalk).show(context, {"list": true, "touch": true})
