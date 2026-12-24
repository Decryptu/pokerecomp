class_name Gen3GamePages
extends RefCounted # The pages a game can open, by the names its models and other pages call them.

static var LIVED: Dictionary = { # Made of the cartridge, the save's own data and the options.
	&"party": Gen3PartyScreen, &"bag": Gen3BagScreen, &"summary": Gen3SummaryScreen, &"mart": Gen3MartScreen, &"relearner": Gen3MoveRelearnerScreen,
	&"storage": Gen3StorageScreen, &"region_map": Gen3RegionMapScreen, &"pokedex": Gen3DexScreen, &"pokenav": Gen3PokenavScreen,
	&"match_call": Gen3MatchCallScreen, &"trainers_eyes": Gen3MatchCallScreen, &"trainer_card": Gen3TrainerCardScreen, &"player_pc": Gen3PlayerPcScreen, &"decoration": Gen3DecorationScreen,
	&"item_pc": Gen3ItemPcScreen, &"berry_tag": Gen3BerryTagScreen, &"easy_chat": Gen3EasyChatScreen, &"ribbons": Gen3PokenavMonList, &"diploma": Gen3DiplomaScreen,
	&"pokeblock_case": Gen3PokeblockCase, &"berry_blender": Gen3BerryBlenderScreen, &"cable_car": Gen3CableCarScreen,
	&"roulette": Gen3RouletteScreen, &"roulette_offer": Gen3RouletteOffer,
	&"battle_records": Gen3BattleRecordsScreen, &"teachy_tv": Gen3TeachyTvScreen, &"pokedude_show": Gen3PokedudeShow,
	&"contest": Gen3ContestScreen, &"contest_results": Gen3ContestResults, &"contest_painting": Gen3ContestPainting,
	&"mods": Gen3ModScreen, &"dome_tree": Gen3DomeTreeScreen, &"dome_card": Gen3DomeCardScreen, &"rental_select": Gen3RentalSelectScreen, &"rental_swap": Gen3RentalSwapScreen,
}
static var SHOWN: Dictionary = { # Made of the cartridge and the options alone.
	&"mail": Gen3MailScreen, &"clock": Gen3WallClockScreen, &"option": Gen3OptionScreen, &"save": Gen3SavePrompt, &"starter": Gen3StarterScreen,
	&"naming": Gen3NamingScreen, &"credits": Gen3CreditsScreen, &"hall_of_fame": Gen3HallOfFameScreen, &"battle": Gen3BattleScreen,
	&"transition": Gen3FrontierTransition, &"hall_of_fame_records": Gen3HallOfFameRecords, &"rayquaza_scene": Gen3RayquazaScreen, &"seagallop": Gen3SeagallopScreen,
	&"map_transition": Gen3MapTransition,
}


static func make(page: StringName, data: GameData, events: Gen3EventData, options: Dictionary) -> Gen3Screen: # Null for a page this port lacks.
	if LIVED.has(page):
		return (LIVED[page] as GDScript).new(data, events, options)
	if SHOWN.has(page):
		return (SHOWN[page] as GDScript).new(data, options)
	match page:
		&"evolution": return Gen3EvolutionScreen.new(data, options["mon"], int(options["species"]), options)
		&"egg_hatch": return Gen3EggHatchScreen.new(data, options["mon"], options)
		&"condition": return Gen3ConditionScreen.for_mode(data, events, options)
		&"trade": return Gen3TradeScreen.new(data, options["sent"], options["received"], options)
		&"slot_machine": return (Gen3KantoSlotScreen if data.id in [&"firered", &"leafgreen"] else Gen3HoennSlotScreen).new(data, events, options)
	return null
