class_name Gen4FieldPuzzleClub
extends Gen4FieldPuzzle
## The Colosseum's rooms (`field_comm_manager.c`, `unk_0205A0D8.c`): whoever came along walks to a place, and the battle
## begins once the player has taken theirs.

const PLACES: Dictionary[int, Array] = {1: [Vector2i(4, 7), Vector2i(11, 7)], 3: [Vector2i(4, 6), Vector2i(11, 6), Vector2i(4, 8), Vector2i(11, 8)]} ## By how many came along.
const FIRST: Dictionary[int, int] = {1: 7, 3: 6}
const LINE: int = 11 ## Where everybody comes in.
const MIDDLE: int = 8
const FROM: int = 200 ## Their numbers among the people.
const TEXTS: Dictionary[StringName, int] = {&"diamond": 9, &"platinum": 11, &"heartgold": 14}
const CARD: int = 2 ## By how good it is.
const PICK: int = 13
const WAITS: int = 14
const CALLED_OFF: int = 15
const THEIRS: int = 17
const SURE: int = 18
const PICK_THREE: int = 19
const MIXING: int = 20
const BACK: int = 21
const AGREE: int = 23
const THREE: int = 3
const FLAT_LEVEL: int = 50
const PAUSE: int = 60
const MEETINGS: Dictionary[int, Gen4Journal.Meeting] = {
	Gen4ScriptClub.Mode.SINGLE: Gen4Journal.Meeting.SINGLE, Gen4ScriptClub.Mode.DOUBLE: Gen4Journal.Meeting.DOUBLE, Gen4ScriptClub.Mode.MIX: Gen4Journal.Meeting.MIX,
	Gen4ScriptClub.Mode.MULTI: Gen4Journal.Meeting.MULTI, Gen4ScriptClub.Mode.FLAT: Gen4Journal.Meeting.SINGLE, Gen4ScriptClub.Mode.FLAT_DOUBLE: Gen4Journal.Meeting.DOUBLE,
}

var peers: Array[Gen4Peer] = []
var _fresh: bool = true ## The player was away from the places since the last battle.


func enter() -> void:
	peers = field.club.peers
	var seat: int = 0
	for index: int in peers.size():
		seat += int(seat == int(field.club.seat))
		var row: Dictionary = field.events.objects[0].merged({"id": FROM + index, "gfx": Gen4ScriptNames.chosen_look(peers[index].state), "movement": 0, "trainer": 0, "flag": 0,
			"facing": Gen4Object.Way.NORTH, "x": int(FIRST[peers.size()]) + seat, "z": LINE}, true)
		field.crowd.add(row, field.map)
		seat += 1


func _people() -> Array[Gen4Object]:
	return field.crowd.list.filter(func(who: Gen4Object) -> bool: return who.id >= FROM and who.id < FROM + peers.size())


static func _at(who: Gen4Object) -> Vector2i:
	return Vector2i(who.tile.x, who.tile.z)


func _place_of(who: Gen4Object) -> Vector2i: ## Its own, or the player's where the player took that.
	var all: Array = PLACES[peers.size()]
	if _at(who) in all:
		return _at(who)
	var own: Vector2i = all[who.id - FROM + int(who.id - FROM >= int(field.club.seat))]
	return all[field.club.seat] if own == _at(field.player.body) else own


func step() -> void:
	if not field.idle():
		return
	for who: Gen4Object in _people():
		if who.held and not who.finished():
			continue
		who.release()
		var to: Vector2i = _place_of(who)
		var at: Vector2i = _at(who)
		if at == to:
			if at in PLACES[peers.size()]:
				who.turn(_inwards(at))
			continue
		var ways: Array[int] = []
		if at.y != LINE and at.x != to.x:
			ways.append(Gen4Object.Way.EAST if to.x > at.x else Gen4Object.Way.WEST)
		if at.y != to.y:
			ways.append(Gen4Object.Way.NORTH)
		for way: int in ways: ## Around whoever comes the other way.
			if field.crowd.at(who.ahead(way), who) == null:
				who.order(Gen4ObjectAction.WALK + way)
				break


static func _inwards(at: Vector2i) -> int:
	return Gen4Object.Way.EAST if at.x < MIDDLE else Gen4Object.Way.WEST


func on_idle() -> bool:
	if peers.is_empty():
		return false
	var all: Array = PLACES[peers.size()]
	if _at(field.player.body) not in all:
		_fresh = true
		return false
	if not _fresh or not _people().all(func(who: Gen4Object) -> bool: return _at(who) in all and who.facing == _inwards(_at(who))):
		return false
	_fresh = false
	field.run_task(_meet)
	return true


func talks(who: Gen4Object) -> bool: ## `sub_0205B2D4`
	if who.id < FROM or who.id >= FROM + peers.size():
		return false
	field.run_task(_look_at.bind(peers[who.id - FROM]))
	return true


func _line(number: int, words: Dictionary = {}) -> String:
	return Gen4Text.filled(field.line(TEXTS[field.family], number), words)


func _say(number: int, words: Dictionary = {}) -> void:
	await field.ask({"kind": "say", "text": _line(number, words)})


func _look_at(peer: Gen4Peer) -> void:
	field.crowd.set_paused(true)
	await _say(CARD + Gen4FieldRecords.card_level(peer.data.gen4_files(), peer.state, Gen4Layout.family(peer.data.id)), {0: peer.state.player_name})
	await field.ask({"kind": "wait_press"})
	field.put({"kind": "close_box"})
	await field.warps.fade(true)
	await field.ask({"kind": "screen", "screen": "peer_card", "peer": peer})
	await field.warps.fade(false)
	field.crowd.set_paused(false)


func _meet() -> void:
	field.crowd.set_paused(true)
	field.player.stop(_inwards(_at(field.player.body)))
	var mode: int = field.club.mode
	var cup: int = field.club.cup
	var threes: bool = mode == Gen4ScriptClub.Mode.MIX or mode == Gen4ScriptClub.Mode.MULTI
	var mine: Array = field.state.party.filter(func(mon: Dictionary) -> bool: return not mon.get("egg", false))
	if threes or cup != Gen4LinkRules.FREE:
		mine = await _entered(Gen4LinkRules.new(field.data, cup, THREE), mode == Gen4ScriptClub.Mode.MIX)
	if not mine.is_empty():
		var teams: Array = []
		for peer: Gen4Peer in peers:
			var party: Array = peer.state.party.filter(func(mon: Dictionary) -> bool: return not mon.get("egg", false))
			teams.append((Gen4LinkRules.new(peer.data, cup, THREE).team_of(party) if threes or cup != Gen4LinkRules.FREE else party).duplicate(true))
		mine = mine.duplicate(true)
		if mode != Gen4ScriptClub.Mode.MIX or await _mixed(mine, teams[0]):
			await _fight(mode, mine, teams)
	field.crowd.set_paused(false)


func _entered(rules: Gen4LinkRules, mixes: bool) -> Array:
	await _say(PICK_THREE if mixes else PICK)
	await field.warps.fade(true)
	var slots: Variant = await field.ask({"kind": "screen", "screen": "entry", "count": rules.size, "allowed": rules.fits, "check": _refusal.bind(rules),
		"limit": 0 if rules.cup == Gen4LinkRules.FREE else rules.value(Gen4LinkRules.Rule.TOTAL)})
	await field.warps.fade(false)
	if not slots is Array or (slots as Array).is_empty():
		await _call_off()
		return []
	field.put({"kind": "close_box"})
	return (slots as Array).map(func(slot: int) -> Dictionary: return field.state.party[slot])


func _call_off() -> void:
	await _say(CALLED_OFF)
	await field.wait(PAUSE)
	field.put({"kind": "close_box"})


static func _refusal(team: Array, rules: Gen4LinkRules) -> int:
	match rules.fault(team):
		Gen4LinkRules.Fault.TOO_HIGH: return Gen4PartyPage.Entry.TOO_HIGH
		Gen4LinkRules.Fault.SAME_POKEMON: return Gen4PartyPage.Entry.IDENTICAL
		Gen4LinkRules.Fault.SAME_ITEMS: return Gen4PartyPage.Entry.SAME_ITEMS
		Gen4LinkRules.Fault.LEGENDS: return Gen4PartyPage.Entry.LEGENDS
		Gen4LinkRules.Fault.SOUL_DEW: return Gen4PartyPage.Entry.SOUL_DEW
	return 0


func _mixed(mine: Array, theirs: Array) -> bool: ## Each side chooses one of the other's, and those two change hands for the battle.
	await _say(MIXING)
	while true:
		await _say(THEIRS)
		var names: PackedStringArray = field.data.gen4_names(&"species_names")
		var rows: Array = range(theirs.size()).map(func(at: int) -> Array: return [names[int(theirs[at]["species"])], at])
		rows.append([_line(BACK), Gen4List.CANCEL])
		var wish: Variant = await field.ask({"kind": "choose", "rows": rows, "x": 21, "y": 9, "at": 0, "cancel": true})
		if not wish is int or int(wish) < 0:
			await _call_off()
			return false
		await _say(SURE, {1: names[int(theirs[wish]["species"])]})
		if int(await field.ask({"kind": "choose", "rows": [[_line(AGREE), 1], [_line(BACK), Gen4List.CANCEL]], "x": 21, "y": 13, "at": 0, "cancel": true})) == 1:
			var given: int = field.state.random.next() % mine.size()
			var got: Dictionary = theirs[wish]
			theirs[wish] = mine[given]
			mine[given] = got
			field.put({"kind": "close_box"})
			return true
	return false


func _fight(mode: int, mine: Array, teams: Array) -> void:
	if mode >= Gen4ScriptClub.Mode.FLAT:
		for mon: Dictionary in mine + teams[0]:
			_flatten(mon)
	var side: bool = field.player.body.tile.x < MIDDLE
	var foes: Array = []
	var mate: int = -1
	for who: Gen4Object in _people():
		if (who.tile.x < MIDDLE) == side:
			mate = who.id - FROM
		else:
			foes.append(who.id - FROM)
	var against: Array = foes.map(func(index: int) -> Gen4Peer: return peers[index])
	if mode == Gen4ScriptClub.Mode.MULTI:
		await field.battles.link(against, mine, foes.map(func(index: int) -> Array: return teams[index]), Gen4BattleIds.BATTLE_TYPE_TRAINER_WITH_AI_PARTNER, peers[mate], teams[mate])
	else:
		await field.battles.link(against, mine, teams, Gen4BattleIds.BATTLE_TYPE_DOUBLES if mode in [Gen4ScriptClub.Mode.DOUBLE, Gen4ScriptClub.Mode.FLAT_DOUBLE] else 0)
	var names: Array[String] = []
	names.assign(against.map(func(peer: Gen4Peer) -> String: return peer.state.player_name))
	Gen4Journal.join(field.state, MEETINGS[mode], names, field.battles.linked() << 2)


func _flatten(mon: Dictionary) -> void: ## Down to level 50, for the battle.
	if int(mon["level"]) <= FLAT_LEVEL:
		return
	mon["level"] = FLAT_LEVEL
	Gen4Mon.refresh_stats(field.data, mon)
	Gen4Mon.heal(field.data, mon)
