class_name Gen4FieldPuzzleJohto
extends Gen4FieldPuzzle
## What the mechanisms of HeartGold's gyms share (`field/gymmick/*.c`): the Pokémon behind the player comes along.

const PROP: int = 60 ## The first tag of a puzzle's own props.


func companion() -> Gen4Object: ## Null without one. In its ball it is moved all the same.
	return field.follower.body()


func companion_settles() -> void: ## `ov01_02205A60`: it comes up to the player first.
	var mate: Gen4Object = companion()
	if mate == null:
		return
	var paused: bool = mate.paused
	mate.paused = false
	await field.ticked
	while mate.walking or not mate.finished():
		await field.ticked
	mate.paused = paused


func riders() -> Array[Gen4Object]: ## The player, and whoever follows.
	var out: Array[Gen4Object] = [field.player.body]
	if companion() != null:
		out.append(companion())
	return out


func order(actions: int) -> void: ## All of [method riders] do the same, one step, until all have.
	for who: Gen4Object in riders():
		who.order(actions)
	while riders().any(func(who: Gen4Object) -> bool: return not who.finished()):
		await field.ticked


static func units(length: float) -> int: ## As the positions of [Gen4Object].
	return roundi(length * Gen4Object.UNIT)


static func spot(position: Vector3i) -> Vector3: ## The other way round, for a prop.
	return Vector3(position) / Gen4Object.UNIT
