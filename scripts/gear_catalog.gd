class_name GearCatalog
extends RefCounted

# Prices in Rudraksha beads (+2 Rudraksha awarded per level win!)
const FLAG_PRICE: int = 2
const BAG_PRICE: int = 2

# 4-tier Rarity System
const RARITY_DATA: Dictionary = {
	"common": {"label": "Common", "color": Color(0.68, 0.74, 0.82), "order": 0},
	"rare": {"label": "Rare", "color": Color(0.28, 0.68, 1.0), "order": 1},
	"mythic": {"label": "Mythic", "color": Color(0.80, 0.40, 1.0), "order": 2},
	"legendary": {"label": "Legendary", "color": Color(1.0, 0.82, 0.22), "order": 3},
}

const BOOTS_ORDER: Array[String] = [
	"trail_brown", "alpine_black",
	"crimson_summit", "royal_blue", "everest_green",
	"everest_mythic",
	"golden_yeti", "dragon_peak",
]

const BOOTS_DATA: Dictionary = {
	"trail_brown": {"name": "Trail Brown", "color": Color(0.36, 0.20, 0.10), "sole": Color(0.12, 0.12, 0.14), "price": 0, "rarity": "common"},
	"alpine_black": {"name": "Alpine Black", "color": Color(0.14, 0.15, 0.18), "sole": Color(0.28, 0.30, 0.34), "price": 2, "rarity": "common"},
	"crimson_summit": {"name": "Crimson Summit", "color": Color(0.76, 0.16, 0.20), "sole": Color(0.14, 0.14, 0.16), "price": 4, "rarity": "rare"},
	"royal_blue": {"name": "Royal Blue", "color": Color(0.16, 0.34, 0.72), "sole": Color(0.86, 0.90, 0.96), "price": 4, "rarity": "rare"},
	"everest_green": {"name": "Everest Forest", "color": Color(0.14, 0.48, 0.28), "sole": Color(0.14, 0.16, 0.14), "price": 4, "rarity": "rare"},
	"everest_mythic": {"name": "Everest Mythic", "color": Color(0.56, 0.24, 0.88), "sole": Color(0.22, 0.86, 0.96), "price": 8, "rarity": "mythic"},
	"golden_yeti": {"name": "Golden Yeti", "color": Color(0.92, 0.72, 0.16), "sole": Color(0.22, 0.18, 0.12), "price": 12, "rarity": "legendary"},
	"dragon_peak": {"name": "Dragon Peak", "color": Color(0.94, 0.32, 0.14), "sole": Color(1.0, 0.78, 0.20), "price": 12, "rarity": "legendary"},
}

const GLOVES_ORDER: Array[String] = [
	"charcoal_fleece", "crimson_thermal",
	"ice_blue", "snow_white",
	"emerald_pro", "yeti_mythic",
	"summit_gold", "himalayan_crown",
]

const GLOVES_DATA: Dictionary = {
	"charcoal_fleece": {"name": "Charcoal Fleece", "color": Color(0.14, 0.16, 0.20), "price": 0, "rarity": "common"},
	"crimson_thermal": {"name": "Crimson Thermal", "color": Color(0.82, 0.18, 0.22), "price": 2, "rarity": "common"},
	"ice_blue": {"name": "Ice Blue", "color": Color(0.28, 0.68, 0.94), "price": 4, "rarity": "rare"},
	"snow_white": {"name": "Snow White", "color": Color(0.92, 0.95, 0.99), "price": 4, "rarity": "rare"},
	"emerald_pro": {"name": "Emerald Pro", "color": Color(0.16, 0.68, 0.38), "price": 8, "rarity": "mythic"},
	"yeti_mythic": {"name": "Yeti Mythic", "color": Color(0.68, 0.32, 0.94), "price": 8, "rarity": "mythic"},
	"summit_gold": {"name": "Summit Gold", "color": Color(0.96, 0.78, 0.18), "price": 12, "rarity": "legendary"},
	"himalayan_crown": {"name": "Himalayan Crown", "color": Color(1.0, 0.82, 0.22), "price": 12, "rarity": "legendary"},
}

static var _rudraksha_tex: ImageTexture


static func get_rudraksha_icon() -> ImageTexture:
	if _rudraksha_tex != null:
		return _rudraksha_tex
	# Crisp procedural 24x24 Rudraksha bead icon (warm reddish-brown ridged seed!)
	var s: int = 24
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(11.5, 11.5)
	var base := Color(0.58, 0.26, 0.12)
	var dark := Color(0.32, 0.12, 0.05)
	var hi := Color(0.82, 0.44, 0.20)
	for y in range(s):
		for x in range(s):
			var p := Vector2(float(x), float(y)) - c
			var r: float = p.length()
			if r <= 9.6:
				var ang: float = atan2(p.y, p.x)
				var ridge: float = sin(ang * 5.0)
				var col: Color = base
				if ridge < -0.55 or r > 8.6:
					col = dark
				elif p.x < -1.5 and p.y < -1.5 and r < 6.5:
					col = hi
				if r < 1.8:
					col = dark
				img.set_pixel(x, y, col)
	_rudraksha_tex = ImageTexture.create_from_image(img)
	return _rudraksha_tex


static func get_rarity_info(rarity_id: String) -> Dictionary:
	return RARITY_DATA.get(rarity_id, RARITY_DATA["common"])


static func get_boot_info(boot_id: String) -> Dictionary:
	return BOOTS_DATA.get(boot_id, BOOTS_DATA["trail_brown"])


static func get_glove_info(glove_id: String) -> Dictionary:
	return GLOVES_DATA.get(glove_id, GLOVES_DATA["charcoal_fleece"])
