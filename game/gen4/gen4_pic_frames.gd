class_name Gen4PicFrames
extends Gen4PicMotion

## A front picture going through its frames where it stands (`PokemonSpriteTaskAnim_Tick`), without the script that shakes it.


func _init(data: GameData, species: int, shown: Gen4Sprite, back: bool = false) -> void:
	super(data, species, shown, back)
	_ended = true


func _apply() -> void:
	pass
