class_name Gen5FieldGround
extends Gen4FieldGround
## The ground of the zone being walked. Heights are the cartridge's 20.12 numbers, 16 units a tile.


func _init(archives: Gen4Files, layout: Gen4Matrix) -> void:
	super(archives, layout, Gen4FieldTiles.new(&"", PackedByteArray()))


func loaded(_x: int, _z: int) -> bool:
	return matrix != null


func behaviour(_x: int, _z: int) -> int:
	return 0


func blocked(_x: int, _z: int) -> bool:
	return false


func height(y: int, _x: int, _z: int) -> int:
	return y
