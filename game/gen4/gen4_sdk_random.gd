class_name Gen4SdkRandom
extends RefCounted
## The two generators of the console's own library, which the Underground draws from: `MATH_Rand32`, and `MATH_Rand16`
## with half the state.

const WIDE_FACTOR: int = 0x5D588B656C078965
const FACTOR: int = 0x5D588B65
const STEP: int = 0x269EC3
const WORD: int = 0xFFFFFFFF

var state: int = 0
var _narrow: bool


func _init(from: int, narrow: bool = false) -> void:
	state = from & WORD if narrow else from
	_narrow = narrow


func below(bound: int) -> int:
	if _narrow:
		state = (state * FACTOR + STEP) & WORD
		return (state >> 16) * bound >> 16
	state = state * WIDE_FACTOR + STEP
	return (state >> 32 & WORD) * bound >> 32


static func stir(value: int) -> int: ## `ARNG_Next`
	return (value * 0x6C078965 + 1) & WORD
