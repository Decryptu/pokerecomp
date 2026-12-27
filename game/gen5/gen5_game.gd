class_name Gen5Game
extends Gen4Game
## One Generation 5 game in progress: [Gen4Game] with Unova's overworld.


func enter_field() -> void:
	push(Gen5FieldPage.new(self))
	count_time()
