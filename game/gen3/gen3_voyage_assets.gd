class_name Gen3VoyageAssets
extends RefCounted # The rides between two maps: seagallop.c's ferry, cable_car.c's car and ss_anne.c's wake and smoke, by [Gen3Assets]' `voyage` section.

const TABLE: Dictionary = {
	"water_tiles": [0x520, 0, 0, 0x468CF8, 0x4685E4, 0],
	"water_palette": [0x20, 0, 0, 0x469218, 0x468B04, 0],
	"water_west": [0x800, 0, 0, 0x469238, 0x468B24, 0],
	"water_east": [0x800, 0, 0, 0x469A38, 0x469324, 0],
	"ferry": [0x500, 0, 0, 0x46A238, 0x469B24, 0],
	"ferry_palette": [0x20, 0, 0, 0x46A738, 0x46A024, 0],
	"ferry_wake": [0x600, 0, 0, 0x46A758, 0x46A044, 0],
	"liner_wake": [0x200, 0, 0, 0x479898, 0x479184, 0],
	"liner_smoke": [0x200, 0, 0, 0x479A98, 0x479384, 0],
	"ground_map": [Gen3Assets.LZ, 0x40183C, 0x401898, 0, 0, 0x5CD67C],
	"trees_map": [Gen3Assets.LZ, 0x401994, 0x4019F0, 0, 0, 0x5CD7D4],
	"mountains_map": [Gen3Assets.LZ, 0x401B18, 0x401B74, 0, 0, 0x5CD958],
	"pylon_top": [0x14, 0x401CDC, 0x401D38, 0, 0, 0x5CDB1C],
	"pylon_pole": [Gen3Assets.LZ, 0x401CF0, 0x401D4C, 0, 0, 0x5CDB30],
	"hill_tiles": [Gen3Assets.LZ, 0xE7EC3C, 0xE7EC3C, 0, 0, 0xDBA5B8],
	"hill_palette": [0x80, 0xE7EB9C, 0xE7EB9C, 0, 0, 0xDBA518],
	"car_palette": [0x20, 0xE7EC1C, 0xE7EC1C, 0, 0, 0xDBA598],
	"car": [Gen3Assets.LZ, 0xE80614, 0xE80614, 0, 0, 0xDBBF90],
	"door": [Gen3Assets.LZ, 0xE80914, 0xE80914, 0, 0, 0xDBC290],
	"cable": [Gen3Assets.LZ, 0xE80944, 0xE80944, 0, 0, 0xDBC2C0],
}
