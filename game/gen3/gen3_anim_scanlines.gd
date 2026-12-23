class_name Gen3AnimScanlines
extends RefCounted # `scanline_effect.c`: one register written anew on every line from two buffers that swap each frame.

const BUFFER: int = 960
const LINES: int = 160
const WAVE: int = 320 # Where [method wave] keeps its curve in the first buffer.
const STOPPING: int = 3

var lines: Array[PackedInt32Array] = []
var source: int = 0 # `srcBuffer`: the one being written.
var state: int = 0
var task: int = Gen3BattleTask.NONE
var _stage: Gen3BattleStage
var _register: int = 0
var _wide: bool = false


func _init(stage: Gen3BattleStage) -> void:
	_stage = stage
	clear()


func clear() -> void: # `ScanlineEffect_Clear`.
	lines = [PackedInt32Array(), PackedInt32Array()]
	for buffer: int in 2:
		lines[buffer].resize(BUFFER)
	stop()


func begin(register: int, wide: bool) -> void: # `ScanlineEffect_SetParams`; [param wide] writes the horizontal and the vertical offset.
	_show(PackedInt32Array(), PackedInt32Array())
	_register = register
	_wide = wide
	source = 0
	state = 1


func stop() -> void: # `ScanlineEffect_Stop`.
	_show(PackedInt32Array(), PackedInt32Array())
	state = 0
	if task != Gen3BattleTask.NONE:
		_stage.destroy_task(task)
		task = Gen3BattleTask.NONE


func wave(from: int, to: int, frequency: int, amplitude: int, delay: int, register: int, scrolled: bool) -> int: # `ScanlineEffect_InitWave`; [param register] counts from `REG_BG0HOFS`.
	clear()
	begin(Gen3AnimLibrary.BG0HOFS + register, false)
	var length: int = maxi(256 / maxi(frequency, 1), 1)
	for line: int in LINES * 2:
		lines[0][WAVE + line] = Gen3AnimLibrary.SINE[line * frequency & 0xFF] * amplitude / 256
	for line: int in range(from, mini(to, LINES)):
		lines[0][line] = lines[0][WAVE + line - from]
		lines[1][line] = lines[0][WAVE + line - from]
	var clock: Array[int] = [0, delay]
	task = _stage.create_task(func(_id: int) -> void:
		var scroll: int = _scroll(register) if scrolled else 0
		for line: int in range(from, mini(to, LINES)):
			lines[source][line] = lines[0][WAVE + clock[0] + line - from] + scroll
		clock[1] -= 1
		if clock[1] < 0:
			clock[1] = delay
			clock[0] = (clock[0] + 1) % length, 0)
	return task


func _scroll(register: int) -> int:
	var layer: Gen3BattleLayer = _stage.layers[register >> 2 & 3]
	return layer.x if register & 2 == 0 else layer.y


func transfer() -> void: # `ScanlineEffect_InitHBlankDmaTransfer`, at the vertical blank.
	if state == 0:
		return
	if state == STOPPING:
		stop()
		return
	var shown: PackedInt32Array = lines[source]
	source ^= 1
	if not _wide:
		_show(shown.slice(0, LINES), shown.slice(0, LINES))
		return
	var across := PackedInt32Array()
	var down := PackedInt32Array()
	for line: int in LINES:
		across.append(shown[line * 2])
		down.append(shown[line * 2 + 1])
	_show(across, down)


func _show(across: PackedInt32Array, down: PackedInt32Array) -> void:
	if _register == Gen3AnimLibrary.BLDALPHA:
		_stage.alpha_lines = across
	elif _register >= Gen3AnimLibrary.BG0HOFS and _register <= Gen3AnimLibrary.BG3VOFS:
		var layer: Gen3BattleLayer = _stage.layers[(_register - Gen3AnimLibrary.BG0HOFS) >> 2]
		if _wide or _register & 2 == 0:
			layer.lines = across
		if _wide or _register & 2 != 0:
			layer.columns = down
