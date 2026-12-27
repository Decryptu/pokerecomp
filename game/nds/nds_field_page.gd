class_name NdsFieldPage
extends Gen4Page
## What shows an [NdsField] on both screens: each of its rows goes to the speaker, or to the method named after its kind
## of whoever has one, and what it asks is answered here.

var unanswered: Dictionary = {} ## Kinds of rows met that nothing here shows, and how often.
var _hands: Array[Object] = [] ## Who may have a method for a row.
var _heeded: Dictionary = {} ## The row that is being taken.
var _tasks: Array[Callable] = [] ## Asked every step until they answer true.
var _until := Callable() ## What an asking row waits for; its value answers the field once it is not null.


func _asker() -> NdsField:
	return null


func _heard() -> Array[String]: ## The kinds of rows that are the speaker's.
	return []


func stands_free() -> bool: ## Nothing is open and the player may walk.
	return false


func ask_reset(_then: Callable) -> void: ## The question before the first reset by buttons; [param _then] is given the answer.
	pass


func heed(row: Dictionary) -> void: ## One that the field put.
	_heeded = row
	_take(row)


func _take(row: Dictionary) -> void:
	var kind: String = row["kind"]
	if kind in _heard():
		sounds.append(row)
		return
	for hand: Object in _hands:
		if hand.has_method("on_" + kind):
			hand.call("on_" + kind, row)
			return
	lacks(kind)


func lacks(what: String) -> void: ## Nothing here shows it: the field goes on without.
	unanswered[what] = int(unanswered.get(what, 0)) + 1
	if _waits():
		answer()


func _waits() -> bool: ## The field asks by the row being taken, and nobody is at it yet: its people go on meanwhile and put rows of their own.
	var asker: NdsField = _asker()
	return asker.asking and not _until.is_valid() and (asker.question.is_empty() or is_same(asker.question, _heeded))


func answer(value: Variant = null) -> void: ## Of the row the field asked last.
	_until = Callable()
	_asker().answer(value)


func until(told: Callable) -> void: ## [param told] is asked every step for the answer, null while there is none.
	_until = told


func _step_answer() -> void:
	if _asker().asking and _until.is_valid():
		var told: Variant = _until.call()
		if told != null:
			answer(told)


func add_task(task: Callable) -> void: ## Asked every step until it answers true.
	_tasks.append(task)


func _step_tasks() -> void:
	_tasks = _tasks.filter(func(task: Callable) -> bool: return not task.call())
