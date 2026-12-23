class_name Gen3BattlerView
extends RefCounted # What the screen keeps of one battler: `gBattleSpritesDataPtr`'s rows, its sprite numbers and the engine's last snapshot.

var battler: int = 0
var mon: Dictionary = {} # The snapshot, `species` as a National Dex number.
var present: bool = false
var sprite: int = Gen3BattleStage.MAX_SPRITES # `gBattlerSpriteIds`.
var form: int = 0 # `gBattleMonForms`.
var transform_species: int = 0 # The cartridge's own number, as every species here but [member mon]'s.
var transform_personality: int = 0
var behind_substitute: bool = false
var substitute_sprite: bool = false # The doll is loaded in place of the Pokémon.
var invisible: bool = false
var shadow_sprite: int = Gen3BattleStage.MAX_SPRITES
var healthbox: Gen3Healthbox
var ball_anim_active: bool = false
var special_anim_active: bool = false
var status_anim_active: bool = false
var tried_shiny: bool = false
var finished_shiny: bool = false
var wait_for_cry: bool = false
var summary_shown: bool = false
var low_hp: bool = false
var faded: bool = false # The doll stays translucent behind a move's own animation.


func leave() -> void: # `ClearTemporarySpeciesSpriteData`.
	transform_species = 0
	form = 0
	behind_substitute = false
	substitute_sprite = false
	invisible = false
