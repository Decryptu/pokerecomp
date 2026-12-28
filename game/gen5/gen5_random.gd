class_name Gen5Random
extends Gen3Random

## `GFL_RandomLC`: Generation 5's 64-bit generator, of which each draw gives the high half.


func next() -> int:
	return draw() >> 16


func draw() -> int: ## All 32 bits.
	value = value * 0x5D588B656C078965 + 0x269EC3
	return value >> 32 & 0xFFFFFFFF


func below(limit: int) -> int: ## The games' own way to a number under [param limit]: the draw as a fraction of it.
	return draw() * limit >> 32
