class_name Gen4MoveEffects
extends RefCounted

## What the scripts of move animations start by number (`sBattleAnimScriptFuncs` and
## `sBattleAnimSpriteFuncs`), alike in the three families. The numbers left out are in no script.

static var _table: Dictionary = {
	4: Gen4MoveEffectMons.rotate, 5: Gen4MoveEffectBodies.strength, 6: Gen4MoveEffectBodies.bulk_up, 7: Gen4MoveEffectImages.double_team, 8: Gen4MoveEffectImages.quick_attack,
	9: Gen4MoveEffectBodies.drill_peck, 10: Gen4MoveEffectMons.submission, 11: Gen4MoveEffectImages.confusion, 12: Gen4MoveEffectBacks.acid_armor, 13: Gen4MoveEffectBodies.growth,
	14: Gen4MoveEffectBodies.meditate, 15: Gen4MoveEffectBodies.teleport, 16: Gen4MoveEffectBodies.flash, 17: Gen4MoveEffectImages.shade_rises, 18: Gen4MoveEffectImages.shade_strikes,
	19: Gen4MoveEffectBodies.splash, 20: Gen4MoveEffectBacks.spite, 22: Gen4MoveEffectImages.minimize, 23: Gen4MoveEffectImages.faint_attack, 24: Gen4MoveEffectBodies.earthquake,
	25: Gen4MoveEffectBodies.playful_hops, 26: Gen4MoveEffectImages.nightmare, 27: Gen4MoveEffectBodies.flail, 28: Gen4MoveEffectBodies.magnitude, 29: Gen4MoveEffectBodies.nod,
	30: Gen4MoveEffectBodies.vital_throw, 31: Gen4MoveEffectBodies.swagger, 32: Gen4MoveEffectImages.memento, 33: Gen4MoveEffectGround.fade, 34: Gen4MoveEffectMons.fade,
	35: Gen4MoveEffectCopies.grow, 36: Gen4MoveEffectMons.shake, 37: Gen4MoveEffectBacks.extrasensory, 38: Gen4MoveEffectCopies.dissolve, 40: Gen4MoveEffectMons.hide,
	41: Gen4MoveEffectBacks.curtain, 42: Gen4MoveEffectMons.stretch, 43: Gen4MoveEffectBodies.startle, 44: Gen4MoveEffectGround.roll, 45: Gen4MoveEffectGround.roll_mud,
	47: Gen4MoveEffectBodies.strike, 48: Gen4MoveEffectBodies.be_struck, 49: Gen4MoveEffectThings.surf, 50: Gen4MoveEffectMons.blink, 51: Gen4MoveEffectMons.move_x,
	52: Gen4MoveEffectMons.move_x_now, 53: Gen4MoveEffectMons.grow_trembling, 55: Gen4MoveEffectBacks.camouflage, 56: Gen4MoveEffectBacks.superpower, 57: Gen4MoveEffectMons.move,
	58: Gen4MoveEffectImages.mimic, 59: Gen4MoveEffectImages.shadow_punch, 60: Gen4MoveEffectMons.revolve, 61: Gen4MoveEffectMons.leave, 62: Gen4MoveEffectMons.to_place,
	63: Gen4MoveEffectCopies.tint, 65: Gen4MoveEffectEmitters.cross, 66: Gen4MoveEffectEmitters.throw, 67: Gen4MoveEffectMons.show_part, 68: Gen4MoveEffectGround.shake,
	69: Gen4MoveEffectCopies.break_up, 70: Gen4MoveEffectImages.role_play, 71: Gen4MoveEffectBodies.snatch, 72: Gen4MoveEffectEmitters.revolve, 73: Gen4MoveEffectEmitters.over_top,
	74: Gen4MoveEffectGround.grey, 75: Gen4MoveEffectCopies.order, 76: Gen4MoveEffectGround.sway, 77: Gen4MoveEffectMons.leave_or_come, 78: Gen4MoveEffectCopies.show,
	79: Gen4MoveEffectBacks.sketch, 80: Gen4MoveEffectBacks.rise, 81: Gen4MoveEffectBacks.fall, 82: Gen4MoveEffectBacks.rise, 83: Gen4MoveEffectBacks.shine,
}
static var _sprites: Dictionary = {
	1: Gen4MoveEffectThings.threads, 2: Gen4MoveEffectThings.kinesis, 3: Gen4MoveEffectThings.trick, 4: Gen4MoveEffectSigns.metronome, 5: Gen4MoveEffectThings.constrict,
	6: Gen4MoveEffectThings.bonemerang, 7: Gen4MoveEffectSigns.scary_face, 8: Gen4MoveEffectSigns.foresight, 9: Gen4MoveEffectSigns.lock_on, 10: Gen4MoveEffectThings.swagger,
	11: Gen4MoveEffectSigns.mean_look, 12: Gen4MoveEffectSigns.torment, 13: Gen4MoveEffectThings.baton_pass, 15: Gen4MoveEffectThings.grudge, 17: Gen4MoveEffectThings.spear,
	18: Gen4MoveEffectSigns.fake_out, 19: Gen4MoveEffectSigns.taunt, 20: Gen4MoveEffectSigns.helping_hand, 21: Gen4MoveEffectSigns.assist, 22: Gen4MoveEffectThings.metal_claw,
	23: Gen4MoveEffectThings.ingrain, 24: Gen4MoveEffectThings.frenzy_plant, 25: Gen4MoveEffectThings.beside, 26: Gen4MoveEffectThings.follow_me, 27: Gen4MoveEffectThings.fissure,
	28: Gen4MoveEffectThings.escape_item,
}

static func of(number: int) -> Callable:
	return _found(_table, number)


static func of_sprite(number: int) -> Callable:
	return _found(_sprites, number)


static func _found(table: Dictionary, number: int) -> Callable:
	if not table.has(number):
		push_warning("No move animation has effect %d." % number)
		return _nothing
	return table[number]


static func _nothing(_m: Gen4MoveAnimation, _a: PackedInt32Array, _sprite: Gen4MoveSprite = null) -> void:
	pass
