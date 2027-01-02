class_name Nds2d
extends RefCounted

## The Nintendo DS' two-dimensional files, decoded to plain bytes: characters (NCGR) and bitmaps to
## one palette index a pixel, palettes (NCLR) to RGBA, screens (NSCR), cells (NCER) and their
## animations (NANR).

const TILE: int = 8
const TILE_PIXELS: int = 64
const BLOCK: int = 0x10 ## Every file opens with a sixteen byte header, then its first block.
const FLIP_X: int = 0x400 ## A screen entry: the tile in the low ten bits, two flips, four bits of palette.
const FLIP_Y: int = 0x800
const OBJECT_SIZES: Array = [
	[Vector2i(8, 8), Vector2i(16, 16), Vector2i(32, 32), Vector2i(64, 64)],
	[Vector2i(16, 8), Vector2i(32, 8), Vector2i(32, 16), Vector2i(64, 32)],
	[Vector2i(8, 16), Vector2i(8, 32), Vector2i(16, 32), Vector2i(32, 64)],
]


static func characters(file: PackedByteArray) -> Dictionary: ## `{pixels, deep, width, height, bitmap, mapping}`, the size in tiles, 0 when the file gives none.
	if file.size() < 0x30:
		return {"pixels": PackedByteArray(), "deep": false, "width": 0, "height": 0, "bitmap": false, "mapping": 0}
	var deep: bool = file.decode_u32(0x1C) == 4
	var length: int = file.decode_u32(0x28)
	var data: PackedByteArray = file.slice(0x30, 0x30 + length)
	var across: int = file.decode_u16(0x1A)
	var down: int = file.decode_u16(0x18)
	return {
		"pixels": data if deep else nibbles(data), "deep": deep, "width": 0 if across == 0xFFFF else across, "height": 0 if down == 0xFFFF else down,
		"bitmap": file.decode_u32(0x24) & 0xFF != 0, "mapping": file.decode_u32(0x20),
	}


static func nibbles(data: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(data.size() * 2)
	var at: int = 0
	for value: int in data:
		out[at] = value & 15
		out[at + 1] = value >> 4
		at += 2
	return out


static func palette(file: PackedByteArray) -> PackedByteArray: ## Four bytes a colour, all opaque: index 0 is left to whoever draws.
	if file.size() < 0x28:
		return PackedByteArray()
	return colours(file, 0x28, clampi(file.decode_u32(0x14) - 0x18, 0, file.size() - 0x28) / 2) # By the section: the palette's own size is often 0 or what is missing from 512.


static func colours(data: PackedByteArray, at: int, count: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(count * 4)
	for index: int in count:
		out.encode_u32(index * 4, rgba(data.decode_u16(at + index * 2)))
	return out


static func rgba(colour: int) -> int: ## A 15-bit colour as the little endian word of an RGBA8 pixel.
	var red: int = colour & 31
	var green: int = colour >> 5 & 31
	var blue: int = colour >> 10 & 31
	return 0xFF000000 | (blue << 3 | blue >> 2) << 16 | (green << 3 | green >> 2) << 8 | (red << 3 | red >> 2)


static func screen(file: PackedByteArray) -> Dictionary: ## `{width, height, entries}` in tiles, as the file orders them.
	var out := PackedInt32Array()
	if file.size() < 0x24:
		return {"width": 0, "height": 0, "entries": out}
	var size: int = mini(file.decode_u32(0x20), file.size() - 0x24)
	var affine: bool = file.decode_u16(0x1E) == 1
	out.resize(size if affine else size / 2)
	for index: int in out.size():
		out[index] = file[0x24 + index] if affine else file.decode_u16(0x24 + index * 2)
	return {"width": file.decode_u16(0x18) / TILE, "height": file.decode_u16(0x1A) / TILE, "entries": out}


static func cells(file: PackedByteArray) -> Dictionary: ## `{mapping, cells, sources}`; a cell is its objects in drawing order, first on top.
	var out: Array[Array] = []
	if file.size() < 0x30:
		return {"mapping": 0, "cells": out, "sources": PackedInt32Array()}
	var table: int = BLOCK + 8 + file.decode_u32(0x1C)
	var count: int = file.decode_u16(0x18)
	var stride: int = 16 if file.decode_u16(0x1A) & 1 != 0 else 8
	var objects: int = table + count * stride
	for index: int in count:
		var row: int = table + index * stride
		var list: Array[Dictionary] = []
		for number: int in file.decode_u16(row):
			list.append(object(file, objects + file.decode_u32(row + 4) + number * 6))
		out.append(list)
	return {"mapping": file.decode_u32(0x20), "cells": out, "sources": _sources(file, count)}


static func _sources(file: PackedByteArray, count: int) -> PackedInt32Array: ## `NNSG2dVramTransferData`: the byte each cell's own characters begin at. Empty when all share them.
	var out := PackedInt32Array()
	if file.decode_u32(0x24) == 0:
		return out
	var table: int = BLOCK + 8 + file.decode_u32(0x24)
	var rows: int = table + file.decode_u32(table + 4)
	for index: int in count:
		out.append(file.decode_u32(rows + index * 8))
	return out


static func object(data: PackedByteArray, at: int) -> Dictionary: ## The three attribute words of one hardware sprite.
	var first: int = data.decode_u16(at)
	var second: int = data.decode_u16(at + 2)
	var third: int = data.decode_u16(at + 4)
	var affine: bool = first & 0x100 != 0
	var shape: int = mini(first >> 14, 2)
	return {
		"y": (first & 0xFF) - (256 if first & 0x80 != 0 else 0), "x": (second & 0x1FF) - (512 if second & 0x100 != 0 else 0),
		"size": OBJECT_SIZES[shape][second >> 14], "deep": first & 0x2000 != 0, "double": affine and first & 0x200 != 0, "hidden": not affine and first & 0x200 != 0,
		"flip_x": not affine and second & 0x1000 != 0, "flip_y": not affine and second & 0x2000 != 0,
		"blend": first >> 10 & 3, "tile": third & 0x3FF, "priority": third >> 10 & 3, "palette": third >> 12,
	}


static func frames(file: PackedByteArray) -> Array[Dictionary]: ## Sequences: `{mode, loop, frames: [{cell, time, x, y, turn, scale_x, scale_y}]}`.
	var out: Array[Dictionary] = []
	if file.size() < 0x30:
		return out
	var base: int = BLOCK + 8
	var sequences: int = base + file.decode_u32(0x1C)
	var rows: int = base + file.decode_u32(0x20)
	var contents: int = base + file.decode_u32(0x24)
	for index: int in file.decode_u16(0x18):
		var at: int = sequences + index * 16
		var kind: int = file.decode_u16(at + 4)
		var list: Array[Dictionary] = []
		for number: int in file.decode_u16(at):
			var row: int = rows + file.decode_u32(at + 12) + number * 8
			list.append(_frame(file, contents + file.decode_u32(row), kind, file.decode_u16(row + 4)))
		out.append({"mode": file.decode_u32(at + 8), "loop": file.decode_u16(at + 2), "frames": list})
	return out


static func bodies(file: PackedByteArray) -> Array[Dictionary]: ## A multi-cell file's: `{tracks, nodes: [{track, sequence, x, y, goes_on}]}`, where nodes of one track play one animation.
	var out: Array[Dictionary] = []
	if file.size() < 0x30:
		return out
	var base: int = BLOCK + 8
	var nodes: int = base + file.decode_u32(base + 8)
	for index: int in file.decode_u16(base):
		var row: int = base + file.decode_u32(base + 4) + index * 8
		var list: Array[Dictionary] = []
		for at: int in range(nodes + file.decode_u32(row + 4), nodes + file.decode_u32(row + 4) + file.decode_u16(row) * 8, 8):
			list.append({
				"sequence": file.decode_u16(at), "x": file.decode_s16(at + 2), "y": file.decode_s16(at + 4),
				"goes_on": file[at + 6] & 15 == 1, "track": file[at + 7],
			})
		out.append({"tracks": file.decode_u16(row + 2), "nodes": list})
	return out


static func marks(file: PackedByteArray) -> Array[PackedInt32Array]: ## What an animation's `UAAT` block says of each frame of each sequence, for the games' own use.
	var out: Array[PackedInt32Array] = []
	var at: int = file.decode_u32(0x2C) if file.size() >= 0x30 else 0
	if at == 0:
		return out
	var base: int = BLOCK + 16 + at
	for index: int in file.decode_u16(base):
		var sequence: int = base + file.decode_u32(base + 4) + index * 12
		var row := PackedInt32Array()
		for frame: int in file.decode_u16(sequence):
			row.append(file.decode_u32(base + file.decode_u32(base + file.decode_u32(sequence + 8) + frame * 4)))
		out.append(row)
	return out


static func _frame(file: PackedByteArray, at: int, kind: int, time: int) -> Dictionary:
	var out: Dictionary = {"cell": file.decode_u16(at), "time": time, "x": 0, "y": 0, "turn": 0, "scale_x": 1.0, "scale_y": 1.0}
	if kind == 1:
		out.merge({
			"turn": file.decode_u16(at + 2), "scale_x": file.decode_s32(at + 4) / 4096.0, "scale_y": file.decode_s32(at + 8) / 4096.0,
			"x": file.decode_s16(at + 12), "y": file.decode_s16(at + 14),
		}, true)
	elif kind == 2:
		out.merge({"x": file.decode_s16(at + 4), "y": file.decode_s16(at + 6)}, true)
	return out


static func tiles_to_image(pixels: PackedByteArray, across: int, first: int = 0, count: int = -1) -> Image: ## Tiles laid out [param across] to a row, one byte a pixel.
	var total: int = pixels.size() / TILE_PIXELS - first
	if count >= 0:
		total = mini(total, count)
	var down: int = maxi(ceili(float(total) / across), 1)
	var out := PackedByteArray()
	out.resize(across * down * TILE_PIXELS)
	var stride: int = across * TILE
	for tile: int in total:
		var from: int = (first + tile) * TILE_PIXELS
		var to: int = (tile / across * stride + tile % across) * TILE
		for row: int in TILE:
			for column: int in TILE:
				out[to + column] = pixels[from + column]
			from += TILE
			to += stride
	return Image.create_from_data(stride, down * TILE, false, Image.FORMAT_R8, out)


static func image_to_tiles(image: Image) -> PackedByteArray: ## An image of indices as [method Gen4Layer.put_tiles] takes them.
	var pixels: PackedByteArray = image.get_data()
	var stride: int = image.get_width()
	var height: int = image.get_height()
	var out := PackedByteArray()
	out.resize(stride * height)
	var write: int = 0
	for top: int in range(0, height, TILE):
		for left: int in range(0, stride, TILE):
			for row: int in TILE:
				var from: int = (top + row) * stride + left
				for column: int in TILE:
					out[write + column] = pixels[from + column]
				write += TILE
	return out
