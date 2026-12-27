class_name NdsSramImage
extends RefCounted
## A Nintendo DS cartridge's 512 KiB of flash as the blocks of one sound save.

const SIZE: int = 0x80000
const COPIES: int = 2
const POLYNOMIAL: int = 0x1021

var raw: PackedByteArray
var blocks: Array[PackedByteArray] = []
var copies: Array[int] = [] ## Which copy each block came from.
var refusal: String = ""
static var _table := PackedInt32Array()


func write() -> void: ## The blocks as the next save.
	pass


static func crc(bytes: PackedByteArray, length: int) -> int: ## `MATH_CalcCRC16CCITT`
	if _table.is_empty():
		for index: int in 256:
			var value: int = index << 8
			for bit: int in 8:
				value = (value << 1 ^ (POLYNOMIAL if value & 0x8000 else 0)) & 0xFFFF
			_table.append(value)
	var out: int = 0xFFFF
	for at: int in length:
		out = (out << 8 ^ _table[out >> 8 ^ bytes[at]]) & 0xFFFF
	return out
