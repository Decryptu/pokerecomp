class_name Gen4Ending
extends RefCounted

## Which pages end each family's games.


static func hall(data: GameData, state: Gen4State) -> Gen4Page: ## The ceremony for a new Champion.
	return Gen4HeartGoldHallOfFamePage.new(data, state) if Gen4Layout.family(data.id) == &"heartgold" else Gen4HallOfFamePage.new(data, state)


static func records(data: GameData, state: Gen4State) -> Gen4Page: ## What a PC keeps of the ceremonies.
	return Gen4HeartGoldHallOfFameRecordsPage.new(data, state) if Gen4Layout.family(data.id) == &"heartgold" else Gen4HallOfFameRecordsPage.new(data, state)


static func credits(data: GameData, state: Gen4State, row: Dictionary) -> Gen4Page: ## `again` when the games were won before. Those after Red are the same.
	var again: bool = row.get("again", false)
	match Gen4Layout.family(data.id):
		&"diamond":
			return Gen4DiamondCreditsPage.new(data, state, again)
		&"heartgold":
			return Gen4HeartGoldCreditsPage.new(data, state, again)
	return Gen4PlatinumCreditsPage.new(data, state, again)
