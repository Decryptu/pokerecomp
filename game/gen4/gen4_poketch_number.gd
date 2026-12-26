class_name Gen4PoketchNumber
extends RefCounted
## A number of the watch's calculator (`calculator/value.c`): whole digits, how many of them follow the point, and a
## sign. It has room for ten symbols, the sign and the point among them. The cartridge's odd ends are kept: a product
## with too many places is cut by a wrong length and refused, and a quotient is as long as the last result's sign allows.

const ROOM: int = 10
enum { POINT = 10, MINUS } ## The symbols after the ten digits.

var whole: int = 0
var places: int = 0
var negative: bool = false
var invalid: bool = false


func clear() -> void:
	whole = 0
	places = 0
	negative = false
	invalid = false


func copy(other: Gen4PoketchNumber) -> void:
	whole = other.whole
	places = other.places
	negative = other.negative
	invalid = other.invalid


func append(digit: int, after_point: bool) -> bool: ## Whether there was room. Without the point nothing is added to a number that has places.
	if _length() >= ROOM:
		return false
	if after_point:
		places += 1
	if after_point or places == 0:
		whole = whole * 10 + digit
	return true


func fits() -> bool: ## `CalculatorValue_CanBeDisplayed`
	return not invalid and _length() <= ROOM


func signed_part() -> int: ## What stands before the point.
	return (-1 if negative else 1) * (whole / _ten_to(places))


func symbols() -> PackedInt32Array: ## `CalculatorValue_GetDisplaySymbols`; empty for one that does not fit, which leaves the display as it was.
	var out := PackedInt32Array()
	if invalid:
		return out
	var digits: String = str(whole).pad_zeros(places + 1)
	for index: int in digits.length():
		if places > 0 and index == digits.length() - places:
			out.append(POINT)
		out.append(digits.unicode_at(index) - 48)
	if negative and whole != 0:
		out.insert(0, MINUS)
	return out if out.size() <= ROOM or whole == 0 else PackedInt32Array()


func add(a: Gen4PoketchNumber, b: Gen4PoketchNumber) -> void:
	places = maxi(a.places, b.places)
	var sum: int = a._scaled(places) + b._scaled(places)
	whole = absi(sum)
	negative = sum < 0
	_simplify()


func subtract(a: Gen4PoketchNumber, b: Gen4PoketchNumber) -> void:
	var other := Gen4PoketchNumber.new()
	other.copy(b)
	other.negative = not b.negative
	add(a, other)


func multiply(a: Gen4PoketchNumber, b: Gen4PoketchNumber) -> void:
	negative = a.negative != b.negative
	places = a.places + b.places
	whole = a.whole * b.whole
	_simplify()


func divide(a: Gen4PoketchNumber, b: Gen4PoketchNumber) -> void:
	if b.whole == 0:
		invalid = true
		return
	var most: int = maxi(a.places, b.places)
	var divisor: int = absi(b._scaled(most))
	var rest: int = absi(a._scaled(most))
	whole = rest / divisor
	rest %= divisor
	places = 0
	var before: int = _before_point()
	while rest != 0 and before + 1 + places < ROOM:
		var digit: int = 0
		var sum: int = 0
		for time: int in 10: # Ten times the rest may not fit in 63 bits.
			sum += rest
			if sum >= divisor:
				sum -= divisor
				digit += 1
		rest = sum
		whole = whole * 10 + digit
		places += 1
	negative = a.negative != b.negative


static func _ten_to(power: int) -> int:
	var out: int = 1
	for time: int in power:
		out *= 10
	return out


func _scaled(to: int) -> int:
	return (-whole if negative else whole) * _ten_to(to - places)


func _before_point() -> int: ## `GetLengthLeftOfDecimal`: it stops counting at one digit more than there is room for.
	var count: int = 1
	var power: int = 10
	while count <= ROOM and (whole >= power or whole < 0): # A product over 63 bits is a large number, not a negative one.
		count += 1
		power *= 10
	return (count - places if count > places else 1) + int(negative)


func _length() -> int:
	return _before_point() + (1 + places if places > 0 else 0)


func _simplify() -> void: ## Drops the zeros at the end, then as many places as do not fit.
	while places > 0 and whole % 10 == 0:
		whole /= 10
		places -= 1
	var over: int = _length() - ROOM
	if places > 0 and over > 0 and over <= places:
		whole /= _ten_to(over)
		places -= over
