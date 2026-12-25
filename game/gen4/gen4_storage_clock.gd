class_name Gen4StorageClock
extends RefCounted

## What moves on the boxes' screens. The games run such movements as tasks of the vertical blank, so
## one is counted in ticks, two of them to a step; a sequence waits for them with [method settled].

signal stepped

const TICKS: int = 2

var _motions: Array[Array] = [] ## `[ticks gone, ticks, what to do on each]`


func play(ticks: int, each: Callable) -> void: ## [param each] is handed 1 to [param ticks]; on one tick more the task finds that it is over.
	_motions.append([0, ticks, each])


func moving() -> bool:
	return not _motions.is_empty()


func step() -> void: ## Whoever waits goes first, so what they start moves on this very step.
	stepped.emit()
	for tick: int in TICKS:
		for motion: Array in _motions.duplicate():
			motion[0] += 1
			if motion[0] <= motion[1]:
				(motion[2] as Callable).call(motion[0])
		_motions = _motions.filter(func(motion: Array) -> bool: return motion[0] <= motion[1])


func steps(count: int) -> void:
	for step_left: int in count:
		await stepped


func settled() -> void: ## Until nothing moves, and the step more on which the games notice.
	await stepped
	while moving():
		await stepped
	await stepped


func until(met: Callable) -> void:
	await stepped
	while not met.call():
		await stepped


func stop() -> void: ## Lets go of every sequence, each of which holds on to the page it runs for.
	_motions.clear()
	for row: Dictionary in stepped.get_connections():
		stepped.disconnect(row["callable"])
