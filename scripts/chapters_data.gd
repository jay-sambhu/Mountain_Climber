class_name ChaptersData
extends RefCounted

# 8 Real-World Nepal Chapters, 5 Levels Each (40 Levels Total + Level 0 Tutorial)
const TOTAL_CHAPTERS: int = 8
const LEVELS_PER_CHAPTER: int = 5
const TOTAL_LEVELS: int = 40

const CHAPTER_LIST: Array[Dictionary] = [
	{"num": 1, "city": "Pokhara", "region": "Annapurna Trail"},
	{"num": 2, "city": "Dharan", "region": "Eastern Hills"},
	{"num": 3, "city": "Lukla", "region": "Solukhumbu"},
	{"num": 4, "city": "Langtang", "region": "Rasuwa Valley"},
	{"num": 5, "city": "Jomsom", "region": "Mustang Pass"},
	{"num": 6, "city": "Manang", "region": "Annapurna Circuit"},
	{"num": 7, "city": "Dolpo", "region": "Shey Phoksundo"},
	{"num": 8, "city": "Ilam", "region": "Eastern Tea Hills"},
]

const TUTORIAL_CONFIG: Dictionary = {
	"global_num": 0,
	"chapter_num": 0,
	"level_in_chapter": 0,
	"chapter_city": "Tutorial",
	"title": "Tutorial: Practice Trail",
	"start_name": "Training Camp",
	"mid_name": "Stair Practice",
	"end_name": "Tutorial Peak",
	"length": 45,
	"biome": "green",
	"difficulty": "Learn",
	"river_idx": -1,
	"river_name": "",
	"stairs_start": 25.0,
	"stairs_end": 35.0,
	"obstacles": [],
	"obs_interval": 99,
	"obs_speed_mult": 0.6,
	"gaps": false,
	"slope_scale": 0.14,
}


static func get_chapter_info(chapter_num: int) -> Dictionary:
	var idx: int = clampi(chapter_num, 1, TOTAL_CHAPTERS) - 1
	return CHAPTER_LIST[idx]


static func get_global_level(chapter_num: int, level_in_chapter: int) -> int:
	return (clampi(chapter_num, 1, TOTAL_CHAPTERS) - 1) * LEVELS_PER_CHAPTER + clampi(level_in_chapter, 1, LEVELS_PER_CHAPTER)


static func get_level_config(global_level: int) -> Dictionary:
	if global_level <= 0:
		return TUTORIAL_CONFIG

	var g: int = clampi(global_level, 1, TOTAL_LEVELS)
	var ch: int = ((g - 1) / LEVELS_PER_CHAPTER) + 1
	var lv: int = ((g - 1) % LEVELS_PER_CHAPTER) + 1

	var routes: Dictionary = {
		# Chapter 1: Pokhara (Annapurna)
		1: ["Pokhara", "Birethanti", "Nayapul", "green", 9, "Modi Khola"],
		2: ["Nayapul", "Tirkhedhunga", "Ulleri", "mixed", -1, ""],
		3: ["Ulleri", "Banthanti", "Ghorepani", "rocky", -1, ""],
		4: ["Ghorepani", "Deurali Pass", "Tadapani", "alpine", 14, "Kimrong Khola"],
		5: ["Tadapani", "Upper Ridge", "Poon Hill", "snow", -1, ""],
		# Chapter 2: Dharan (Eastern Hills)
		6: ["Dharan Bazar", "Pindeshwor", "Bijayapur", "green", -1, ""],
		7: ["Bijayapur", "Baguwa", "Sardu Khola", "green", 11, "Sardu Khola"],
		8: ["Sardu Khola", "Panchakanya", "Tindhara", "mixed", -1, ""],
		9: ["Tindhara", "Manggadh", "Chinde Danda", "rocky", -1, ""],
		10: ["Chinde Danda", "Namje", "Bhedetar", "alpine", -1, ""],
		# Chapter 3: Lukla (Solukhumbu / Everest)
		11: ["Lukla", "Chheplung", "Phakding", "mixed", 10, "Dudh Koshi"],
		12: ["Phakding", "Toktok", "Monjo", "rocky", -1, ""],
		13: ["Monjo", "Larja Bridge", "Namche Bazar", "alpine", 12, "Bhote Koshi"],
		14: ["Namche Bazar", "Sanasa", "Tengboche", "alpine", -1, ""],
		15: ["Tengboche", "Gorak Shep", "Kala Patthar", "snow", -1, ""],
		# Chapter 4: Langtang (Rasuwa)
		16: ["Syabrubesi", "Bamboo", "Lama Hotel", "green", 10, "Langtang Khola"],
		17: ["Lama Hotel", "Riverside", "Ghoda Tabela", "mixed", -1, ""],
		18: ["Ghoda Tabela", "Thyangsyap", "Langtang Village", "rocky", -1, ""],
		19: ["Langtang Village", "Mundu", "Kyanjin Gompa", "alpine", 13, "Lirung Stream"],
		20: ["Kyanjin Gompa", "North Slope", "Tserko Ri", "snow", -1, ""],
		# Chapter 5: Jomsom (Mustang)
		21: ["Jomsom", "Eklebhatti", "Kagbeni", "rocky", 11, "Kali Gandaki"],
		22: ["Kagbeni", "Jharkot", "Muktinath", "rocky", -1, ""],
		23: ["Muktinath", "Chongur", "Ranipauwa", "alpine", -1, ""],
		24: ["Ranipauwa", "High Camp", "Thorong Phedi", "snow", -1, ""],
		25: ["Thorong Phedi", "Ridge Crest", "Thorong La Pass", "snow", -1, ""],
		# Chapter 6: Manang (Annapurna Circuit)
		26: ["Chame", "Dhukur Pokhari", "Pisang", "mixed", 11, "Marsyangdi"],
		27: ["Pisang", "Ghyaru", "Braga", "rocky", -1, ""],
		28: ["Braga", "Ngawal", "Manang", "rocky", -1, ""],
		29: ["Manang", "Gunsang", "Yak Kharka", "alpine", -1, ""],
		30: ["Yak Kharka", "Base Camp", "Tilicho Lake", "snow", -1, ""],
		# Chapter 7: Dolpo (Shey Phoksundo)
		31: ["Dunai", "Sulighat", "Chhepka", "green", -1, ""],
		32: ["Chhepka", "Rechi", "Jharana", "mixed", 12, "Phoksundo Khola"],
		33: ["Jharana", "Waterfall Trail", "Ringmo", "rocky", -1, ""],
		34: ["Ringmo", "Lake Shore", "Shey Phoksundo", "alpine", -1, ""],
		35: ["Shey Phoksundo", "Kang La", "Shey Gompa", "snow", -1, ""],
		# Chapter 8: Ilam (Eastern Tea Hills)
		36: ["Kanyam", "Tea Garden", "Fikkal", "green", -1, ""],
		37: ["Fikkal", "Antu Danda", "Shree Antu", "green", -1, ""],
		38: ["Shree Antu", "Jasbire", "Mai Pokhari", "mixed", 11, "Mai Khola"],
		39: ["Mai Pokhari", "Gairibas", "Kalpokhari", "rocky", -1, ""],
		40: ["Kalpokhari", "Bikhaybhanjyang", "Sandakpur", "alpine", -1, ""],
	}

	var r: Array = routes[g]
	var start_n: String = str(r[0])
	var mid_n: String = str(r[1])
	var end_n: String = str(r[2])
	var biome: String = str(r[3])
	var river_idx: int = int(r[4])
	var river_name: String = str(r[5])
	var ch_info: Dictionary = get_chapter_info(ch)

	# Progressive difficulty scaling across chapters & levels
	var length_m: int = 95 + (ch - 1) * 15 + (lv - 1) * 15
	var slope_s: float = 0.14 + float(ch - 1) * 0.02 + float(lv - 1) * 0.02
	var speed_mult: float = 0.78 + float(ch - 1) * 0.10 + float(lv - 1) * 0.08
	var allow_gaps: bool = (lv >= 2 or ch >= 3)
	var diff_names: Array[String] = ["Easy", "Easy-Med", "Medium", "Hard", "Master"]
	var diff: String = diff_names[lv - 1]

	var obs: Array[String] = ["slider"]
	var obs_int: int = 6
	var stairs_s: float = -1.0
	var stairs_e: float = -1.0

	if lv == 1:
		obs = ["slider"]
		obs_int = 6 if ch <= 2 else 5
	elif lv == 2:
		obs = ["slider"]
		obs_int = 5
		stairs_s = float(length_m) * 0.35
		stairs_e = float(length_m) * 0.78
	elif lv == 3:
		obs = ["slider", "spinner"]
		obs_int = 4
		stairs_s = float(length_m) * 0.50
		stairs_e = float(length_m) * 0.74
	elif lv == 4:
		obs = ["spinner", "pendulum"]
		obs_int = 4
		stairs_s = float(length_m) * 0.55
		stairs_e = float(length_m) * 0.80
	else:
		obs = ["slider", "spinner", "pendulum"]
		obs_int = 3
		stairs_s = float(length_m) * 0.28
		stairs_e = float(length_m) * 0.52

	return {
		"global_num": g,
		"chapter_num": ch,
		"level_in_chapter": lv,
		"chapter_city": str(ch_info["city"]),
		"title": "%s L%d: %s to %s" % [ch_info["city"], lv, start_n, end_n],
		"start_name": start_n,
		"mid_name": mid_n,
		"end_name": end_n,
		"length": length_m,
		"biome": biome,
		"difficulty": diff,
		"river_idx": river_idx,
		"river_name": river_name,
		"stairs_start": stairs_s,
		"stairs_end": stairs_e,
		"obstacles": obs,
		"obs_interval": obs_int,
		"obs_speed_mult": speed_mult,
		"gaps": allow_gaps,
		"slope_scale": slope_s,
	}
