class_name JacketCatalog
extends RefCounted

# Prices in Rudraksha beads (+2 Rudraksha awarded per level win!)
const JACKET_ORDER: Array[String] = [
	"sherpa_red", "everest_cobalt", "annapurna_saffron",
	"alpine_olive", "yeti_gold", "glacier_white",
]

const JACKET_DATA: Dictionary = {
	"sherpa_red": {
		"name": "Sherpa Red",
		"main_color": Color(0.80, 0.16, 0.16),
		"trim_color": Color(0.18, 0.18, 0.22),
		"zipper_color": Color(0.95, 0.78, 0.20),
		"price": 0,
	},
	"everest_cobalt": {
		"name": "Everest Cobalt",
		"main_color": Color(0.14, 0.36, 0.78),
		"trim_color": Color(0.10, 0.14, 0.24),
		"zipper_color": Color(0.92, 0.56, 0.16),
		"price": 2,
	},
	"annapurna_saffron": {
		"name": "Annapurna Saffron",
		"main_color": Color(0.92, 0.46, 0.10),
		"trim_color": Color(0.22, 0.18, 0.16),
		"zipper_color": Color(0.95, 0.86, 0.32),
		"price": 2,
	},
	"alpine_olive": {
		"name": "Alpine Olive",
		"main_color": Color(0.28, 0.38, 0.22),
		"trim_color": Color(0.16, 0.18, 0.14),
		"zipper_color": Color(0.86, 0.42, 0.18),
		"price": 4,
	},
	"yeti_gold": {
		"name": "Yeti Gold",
		"main_color": Color(0.94, 0.74, 0.16),
		"trim_color": Color(0.20, 0.18, 0.14),
		"zipper_color": Color(0.14, 0.16, 0.20),
		"price": 6,
	},
	"glacier_white": {
		"name": "Glacier White",
		"main_color": Color(0.92, 0.95, 0.98),
		"trim_color": Color(0.24, 0.44, 0.68),
		"zipper_color": Color(0.86, 0.24, 0.22),
		"price": 4,
	},
}

const PANT_ORDER: Array[String] = [
	"slate_dark", "khaki_trek", "navy_alpine",
	"forest_cargo", "snow_grey",
]

const PANT_DATA: Dictionary = {
	"slate_dark": {"name": "Slate Dark", "color": Color(0.20, 0.22, 0.26), "price": 0},
	"khaki_trek": {"name": "Khaki Trek", "color": Color(0.58, 0.50, 0.34), "price": 2},
	"navy_alpine": {"name": "Navy Alpine", "color": Color(0.14, 0.22, 0.38), "price": 2},
	"forest_cargo": {"name": "Forest Cargo", "color": Color(0.20, 0.34, 0.24), "price": 4},
	"snow_grey": {"name": "Snow Grey", "color": Color(0.66, 0.70, 0.75), "price": 6},
}


static func get_jacket_info(id: String) -> Dictionary:
	return JACKET_DATA.get(id, JACKET_DATA["sherpa_red"])


static func get_pant_info(id: String) -> Dictionary:
	return PANT_DATA.get(id, PANT_DATA["slate_dark"])
