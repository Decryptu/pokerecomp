class_name NdsSoundOutput
extends RenderedOutput
## The DS's sound driver on the speakers, one of its steps at a time.

const STEP_USEC: int = 5210
const STEPS_MIN: int = 10 ## 52 ms.
const STEPS_MAX: int = 22
const STEPS_MORE: int = 3
const LONGEST_STEP: float = 0.0053 ## Seconds, over any step's own.

var render: Callable ## Answers a step's samples; called on the thread.


func _init() -> void:
	_step_usec = STEP_USEC
	_steps = STEPS_MIN
	_steps_max = STEPS_MAX
	_steps_more = STEPS_MORE


func _prepare() -> float:
	var rate: float = AudioServer.get_mix_rate()
	_silence.resize(int(rate * STEP_USEC / 1000000.0))
	_room = ceili(LONGEST_STEP * rate)
	return rate


func _render(_heard: bool) -> PackedVector2Array:
	return render.call()
