class_name Gen5BattleHook
extends RefCounted

## The rules of one ability, held item, move or effect at work in a battle (`BattleEventItem`): which
## moments they answer and what they keep between two of them.

var factor: int = 0 ## `OF_*`.
var id: int = 0 ## The ability's, item's, move's or effect's number.
var mon: int = 0 ## Or the position or side it is on.
var owner: int = 31 ## The Pokémon whose state may silence it.
var level: int = 0 ## Higher ones answer first.
var answers: Dictionary = {} ## `ON_*` to a Callable of the battle, the event, [member mon] and this.
var silences: Callable = Callable() ## Whether it keeps another from answering, see [method Gen5BattleState.is_silenced].
var depth: int = 0
var work: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var active: bool = true
var running: bool = false
var paused: bool = false
var temporary: bool = false
var sleeping: bool = false
var again: bool = false ## Lets it answer while it already does.
var leaving: bool = false
