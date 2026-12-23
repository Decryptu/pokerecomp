class_name Gen3GamePages
extends RefCounted # The pages a game can open, by the names its models and other pages call them.


static func make(page: StringName, data: GameData, events: Gen3EventData, options: Dictionary) -> Gen3Screen: # Null for a page this port lacks.
	match page:
		&"party": return Gen3PartyScreen.new(data, events, options)
		&"bag": return Gen3BagScreen.new(data, events, options)
		&"summary": return Gen3SummaryScreen.new(data, events, options)
		&"mart": return Gen3MartScreen.new(data, events, options)
		&"relearner": return Gen3MoveRelearnerScreen.new(data, events, options)
		&"storage": return Gen3StorageScreen.new(data, events, options)
		&"region_map": return Gen3RegionMapScreen.new(data, events, options)
		&"pokedex": return Gen3DexScreen.new(data, events, options)
		&"pokenav": return Gen3PokenavScreen.new(data, events, options)
		&"match_call", &"trainers_eyes": return Gen3MatchCallScreen.new(data, events, options)
		&"trainer_card": return Gen3TrainerCardScreen.new(data, events, options)
		&"player_pc": return Gen3PlayerPcScreen.new(data, events, options)
		&"item_pc": return Gen3ItemPcScreen.new(data, events, options)
		&"pokenav": return Gen3PokenavScreen.new(data, events, options)
		&"mail": return Gen3MailScreen.new(data, options)
		&"berry_tag": return Gen3BerryTagScreen.new(data, events, options)
		&"easy_chat": return Gen3EasyChatScreen.new(data, events, options)
		&"clock": return Gen3WallClockScreen.new(data, options)
		&"option": return Gen3OptionScreen.new(data, options)
		&"save": return Gen3SavePrompt.new(data, options)
		&"starter": return Gen3StarterScreen.new(data, options)
	return _scene(page, data, options)


static func _scene(page: StringName, data: GameData, options: Dictionary) -> Gen3Screen: # Those that play out by themselves around one Pokémon or team.
	match page:
		&"naming": return Gen3NamingScreen.new(data, options)
		&"evolution": return Gen3EvolutionScreen.new(data, options["mon"], int(options["species"]), options)
		&"egg_hatch": return Gen3EggHatchScreen.new(data, options["mon"], options)
		&"trade": return Gen3TradeScreen.new(data, options["sent"], options["received"], options)
		&"credits": return Gen3CreditsScreen.new(data, options)
		&"hall_of_fame": return Gen3HallOfFameScreen.new(data, options)
		&"battle": return Gen3BattleScreen.new(data, options)
		&"hall_of_fame_records": return Gen3HallOfFameRecords.new(data, options)
	return null
