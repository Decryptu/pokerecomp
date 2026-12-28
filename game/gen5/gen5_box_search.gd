class_name Gen5BoxSearch
extends RefCounted
## Whom the boxes of the sequels show in their own colours while it is [member active]: everybody else is grey.

enum About { SPECIES, NATURE, ABILITY, GENDER, ITEM, MARKS }
enum Held { ANY, WITHOUT, WITH }
const BY_NAME: int = 1 ## Of [constant Gen5PokedexSearch.ORDERS].

var active: bool = false
var wanted := PackedInt32Array([0, 0, 0, 0, 0, 0]) ## By [enum About], 0 for no matter what: natures and genders count from 1, markings are bits.


func reset() -> void:
	wanted.fill(0)


func fits(data: GameData, mon: Dictionary) -> bool:
	if not active:
		return true
	var held: Held = Held.WITHOUT if int(mon["item"]) == 0 else Held.WITH
	var own: Array[int] = [mon["species"], int(mon["nature"]) + 1, mon["ability"], Gen4Mon.gender(data, mon) + 1, held]
	for about: int in own.size():
		if wanted[about] != 0 and (bool(mon["egg"]) or own[about] != wanted[about]):
			return false
	return wanted[About.MARKS] & ~int(mon["markings"]) == 0


static func species(data: GameData, dex: Gen5Dex) -> Array[Array]: ## Those that were caught, by the first letter of their names and then by name.
	var files: Gen4Files = data.gen4_files()
	var initials: PackedByteArray = files.unpacked(Gen5PokedexSearch.ARCHIVE, Gen5PokedexSearch.INITIALS)
	var order: PackedByteArray = files.unpacked(Gen5PokedexSearch.ARCHIVE, Gen5PokedexSearch.ORDERS[BY_NAME])
	var out: Array[Array] = _letters()
	for index: int in order.size() / 2:
		var number: int = order.decode_u16(index * 2)
		if dex.has(number, true):
			out[initials[number]].append(number)
	for number: int in files.added:
		if dex.has(number, true):
			var beside: Array = out[initials[number]]
			var at: int = beside.find_custom(func(other: int) -> bool: return String(data.species(other)["name"]) > String(data.species(number)["name"]))
			beside.insert(at if at >= 0 else beside.size(), number)
	return out


static func abilities(data: GameData) -> Array[Array]: ## The same of all abilities.
	var names: PackedStringArray = data.gen4_names(&"ability_names")
	var order: Array = range(1, names.size())
	order.sort_custom(func(one: int, other: int) -> bool: return names[one].naturalnocasecmp_to(names[other]) < 0)
	var out: Array[Array] = _letters()
	for number: int in order:
		out[clampi(names[number].to_upper().unicode_at(0) - "A".unicode_at(0), 0, out.size() - 1)].append(number)
	return out


static func _letters() -> Array[Array]:
	var out: Array[Array] = []
	for letter: int in Gen5PokedexSearch.LETTERS:
		out.append([])
	return out
