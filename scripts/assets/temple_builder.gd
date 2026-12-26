class_name TempleBuilder
extends RefCounted
## Pure visual, zero-physics procedural generator for iconic low-poly Nepali
## temples and shrines tailored to each of the 5 chapters.
## All geometry uses lightweight GL Compatibility-safe primitive meshes grounded at y = 0.

const PRAYER_FLAG_COLORS: Array[Color] = [
	Color(0.16, 0.42, 0.82), # Blue (Sky)
	Color(0.95, 0.94, 0.90), # White (Air)
	Color(0.84, 0.20, 0.18), # Red (Fire)
	Color(0.18, 0.62, 0.30), # Green (Water)
	Color(0.94, 0.78, 0.16), # Yellow (Earth)
]


static func build_landmark(
	chapter_city: String,
	mat_stone: Material,
	mat_dark: Material,
	mat_wood: Material,
	mat_roof: Material,
	mat_gold: Material,
	mat_white: Material,
	mat_red: Material
) -> Node3D:
	var root := Node3D.new()
	root.name = "Landmark_%s" % chapter_city.replace(" ", "_")

	match chapter_city:
		"Pokhara":
			_build_pokhara_pagoda(root, mat_stone, mat_dark, mat_wood, mat_roof, mat_gold, mat_red)
		"Dharan":
			_build_dharan_torana_shrine(root, mat_stone, mat_dark, mat_wood, mat_roof, mat_gold, mat_red)
		"Lukla":
			_build_lukla_chorten(root, mat_stone, mat_dark, mat_gold, mat_white, mat_red)
		"Langtang":
			_build_langtang_mani_stupa(root, mat_stone, mat_dark, mat_wood, mat_gold, mat_white, mat_red)
		"Jomsom":
			_build_jomsom_muktinath(root, mat_stone, mat_dark, mat_wood, mat_roof, mat_gold, mat_white, mat_red)
		_:
			_build_default_trail_shrine(root, mat_stone, mat_dark, mat_gold, mat_white, mat_red)

	return root


# ------------------------------------------------------------------------------
# 1. Pokhara: Multi-tiered Pagoda Shrine (Barahi-inspired) with golden gajur
# ------------------------------------------------------------------------------
static func _build_pokhara_pagoda(
	root: Node3D,
	mat_stone: Material,
	mat_dark: Material,
	mat_wood: Material,
	mat_roof: Material,
	mat_gold: Material,
	mat_red: Material
) -> void:
	# Two-tier stone plinth
	_add_box(root, Vector3(0.0, 0.22, 0.0), Vector3(4.6, 0.44, 4.6), mat_stone, Vector3.ZERO, "PlinthLower")
	_add_box(root, Vector3(0.0, 0.56, 0.0), Vector3(3.8, 0.26, 3.8), mat_dark, Vector3.ZERO, "PlinthUpper")

	# Front stone steps
	_add_box(root, Vector3(0.0, 0.12, 2.52), Vector3(1.5, 0.24, 0.48), mat_stone, Vector3.ZERO, "Step1")
	_add_box(root, Vector3(0.0, 0.34, 2.18), Vector3(1.3, 0.22, 0.42), mat_stone, Vector3.ZERO, "Step2")

	# Ground sanctum walls (brick red) + corner wood pillars
	_add_box(root, Vector3(0.0, 1.48, 0.0), Vector3(2.8, 1.60, 2.8), mat_red, Vector3.ZERO, "SanctumBase")
	for sx in [-1.42, 1.42]:
		for sz in [-1.42, 1.42]:
			_add_box(root, Vector3(sx, 1.48, sz), Vector3(0.20, 1.64, 0.20), mat_wood, Vector3.ZERO, "Pillar")

	# Carved doorway + golden lintel on front (+Z)
	_add_box(root, Vector3(0.0, 1.25, 1.43), Vector3(1.02, 1.18, 0.14), mat_wood, Vector3.ZERO, "DoorFrame")
	_add_box(root, Vector3(0.0, 1.20, 1.47), Vector3(0.74, 1.02, 0.10), mat_dark, Vector3.ZERO, "DoorVoid")
	_add_box(root, Vector3(0.0, 1.88, 1.45), Vector3(1.22, 0.16, 0.18), mat_gold, Vector3.ZERO, "DoorLintel")

	# 3-tiered pagoda roofs with tapering cores & golden corner tips
	var tier_y: float = 2.24
	var tier_specs: Array[Dictionary] = [
		{"roof_bot": 2.95, "roof_top": 1.45, "roof_h": 0.62, "core_w": 2.05, "core_h": 0.92, "tip": 2.08},
		{"roof_bot": 2.28, "roof_top": 1.08, "roof_h": 0.56, "core_w": 1.42, "core_h": 0.78, "tip": 1.60},
		{"roof_bot": 1.62, "roof_top": 0.42, "roof_h": 0.58, "core_w": 0.0, "core_h": 0.0, "tip": 1.12},
	]
	for i in range(tier_specs.size()):
		var spec: Dictionary = tier_specs[i]
		var r_bot: float = spec["roof_bot"]
		var r_top: float = spec["roof_top"]
		var r_h: float = spec["roof_h"]
		var c_w: float = spec["core_w"]
		var c_h: float = spec["core_h"]
		var tip: float = spec["tip"]

		# 4-sided pyramid frustum rotated 45 deg forms an authentic square pagoda roof
		_add_cyl(root, Vector3(0.0, tier_y + r_h * 0.5, 0.0), r_top, r_bot, r_h, mat_roof, 4, Vector3(0.0, 45.0, 0.0), "PagodaRoof%d" % (i + 1))

		# Dark timber strut ring under eaves
		_add_box(root, Vector3(0.0, tier_y + 0.02, 0.0), Vector3(r_bot * 1.12, 0.12, r_bot * 1.12), mat_wood, Vector3.ZERO, "EaveTrim%d" % (i + 1))

		# Upturned golden corner ornaments
		for cx in [-tip, tip]:
			for cz in [-tip, tip]:
				_add_box(root, Vector3(cx, tier_y + 0.10, cz), Vector3(0.16, 0.18, 0.16), mat_gold, Vector3(0.0, 45.0, 0.0), "CornerTip")

		if c_h > 0.0:
			_add_box(root, Vector3(0.0, tier_y + r_h + c_h * 0.5 - 0.06, 0.0), Vector3(c_w, c_h, c_w), mat_red, Vector3.ZERO, "TierCore%d" % (i + 1))
			_add_box(root, Vector3(0.0, tier_y + r_h + c_h * 0.5 - 0.06, c_w * 0.5 + 0.03), Vector3(c_w * 0.36, c_h * 0.52, 0.08), mat_dark, Vector3.ZERO, "TierWindow%d" % (i + 1))
			tier_y += r_h + c_h - 0.08
		else:
			tier_y += r_h

	# Golden pinnacle (gajur)
	_add_gajur(root, Vector3(0.0, tier_y - 0.04, 0.0), 1.0, mat_gold)


# ------------------------------------------------------------------------------
# 2. Dharan: Ornate Temple Gateway Torana & Bell Shrine (Dantakali/Pindeshwor)
# ------------------------------------------------------------------------------
static func _build_dharan_torana_shrine(
	root: Node3D,
	mat_stone: Material,
	mat_dark: Material,
	mat_wood: Material,
	mat_roof: Material,
	mat_gold: Material,
	mat_red: Material
) -> void:
	# Raised courtyard platform & stepped entry
	_add_box(root, Vector3(0.0, 0.18, 0.0), Vector3(5.2, 0.36, 3.0), mat_stone, Vector3.ZERO, "CourtyardBase")
	_add_box(root, Vector3(0.0, 0.09, 1.72), Vector3(2.4, 0.18, 0.46), mat_stone, Vector3.ZERO, "EntryStep")

	# Twin main gateway pillars
	for sx in [-1.55, 1.55]:
		_add_box(root, Vector3(sx, 0.54, 0.0), Vector3(0.68, 0.36, 0.68), mat_dark, Vector3.ZERO, "PillarBase")
		_add_box(root, Vector3(sx, 2.02, 0.0), Vector3(0.42, 2.62, 0.42), mat_red, Vector3.ZERO, "PillarShaft")
		_add_box(root, Vector3(sx, 1.18, 0.0), Vector3(0.50, 0.14, 0.50), mat_gold, Vector3.ZERO, "PillarBandLow")
		_add_box(root, Vector3(sx, 2.86, 0.0), Vector3(0.50, 0.14, 0.50), mat_gold, Vector3.ZERO, "PillarBandHigh")
		_add_box(root, Vector3(sx, 3.38, 0.0), Vector3(0.72, 0.24, 0.72), mat_wood, Vector3.ZERO, "PillarCapital")

	# Lower carved crossbeam (torana lintel)
	_add_box(root, Vector3(0.0, 3.48, 0.0), Vector3(4.35, 0.28, 0.62), mat_wood, Vector3.ZERO, "MainBeam")
	_add_box(root, Vector3(0.0, 3.68, 0.0), Vector3(3.85, 0.14, 0.72), mat_gold, Vector3.ZERO, "ToranaTrim")

	# Ornate semi-circular golden torana arch plate above the gateway
	_add_torus(root, Vector3(0.0, 3.55, 0.0), 0.72, 1.04, mat_gold, 14, 6, Vector3(90.0, 0.0, 0.0), "ToranaArch")
	_add_cyl(root, Vector3(0.0, 3.92, 0.0), 0.65, 1.45, 0.36, mat_red, 4, Vector3(0.0, 45.0, 0.0), "ToranaBacking")

	# Pitched overhanging temple gateway roof
	_add_prism(root, Vector3(0.0, 4.34, 0.0), Vector3(4.75, 0.86, 1.82), mat_roof, Vector3.ZERO, "GatewayRoof")
	_add_box(root, Vector3(0.0, 4.78, 0.0), Vector3(4.55, 0.12, 0.22), mat_gold, Vector3.ZERO, "RidgeBeam")
	_add_gajur(root, Vector3(0.0, 4.82, 0.0), 0.72, mat_gold)

	# Suspended sacred bell (ghanta) in the center archway
	_add_cyl(root, Vector3(0.0, 3.12, 0.0), 0.04, 0.04, 0.56, mat_dark, 6, Vector3.ZERO, "BellChain")
	_add_cyl(root, Vector3(0.0, 2.66, 0.0), 0.16, 0.36, 0.48, mat_gold, 12, Vector3.ZERO, "TempleBell")
	_add_torus(root, Vector3(0.0, 2.43, 0.0), 0.31, 0.38, mat_gold, 12, 6, Vector3.ZERO, "BellRim")
	_add_sphere(root, Vector3(0.0, 2.34, 0.0), 0.10, mat_dark, 8, 5, Vector3.ONE, "BellClapper")

	# Flanking side bell post on right side for extra silhouette richness
	_add_box(root, Vector3(2.22, 0.96, 0.58), Vector3(0.16, 1.24, 0.16), mat_wood, Vector3.ZERO, "SideBellPost")
	_add_box(root, Vector3(2.02, 1.54, 0.58), Vector3(0.56, 0.12, 0.14), mat_wood, Vector3.ZERO, "SideBellArm")
	_add_cyl(root, Vector3(1.88, 1.32, 0.58), 0.08, 0.17, 0.24, mat_gold, 10, Vector3.ZERO, "SmallBell")

	# Twin flanking stone oil-lamp pedestals (diyo pillars)
	for sx in [-2.22, 2.22]:
		_add_box(root, Vector3(sx, 0.72, 1.06), Vector3(0.36, 0.72, 0.36), mat_stone, Vector3.ZERO, "LampPedestal")
		_add_cyl(root, Vector3(sx, 1.14, 1.06), 0.22, 0.12, 0.14, mat_gold, 8, Vector3.ZERO, "LampBowl")


# ------------------------------------------------------------------------------
# 3. Lukla: Himalayan Buddhist Gompa / Chorten Stupa with prayer eyes
# ------------------------------------------------------------------------------
static func _build_lukla_chorten(
	root: Node3D,
	mat_stone: Material,
	mat_dark: Material,
	mat_gold: Material,
	mat_white: Material,
	mat_red: Material
) -> void:
	# Three-stepped square whitewashed plinth
	_add_box(root, Vector3(0.0, 0.20, 0.0), Vector3(4.2, 0.40, 4.2), mat_stone, Vector3.ZERO, "BaseTier1")
	_add_box(root, Vector3(0.0, 0.54, 0.0), Vector3(3.4, 0.28, 3.4), mat_white, Vector3.ZERO, "BaseTier2")
	_add_box(root, Vector3(0.0, 0.80, 0.0), Vector3(2.8, 0.24, 2.8), mat_white, Vector3.ZERO, "BaseTier3")

	# Red decorative waist band beneath the dome
	_add_cyl(root, Vector3(0.0, 1.06, 0.0), 1.38, 1.38, 0.28, mat_red, 14, Vector3.ZERO, "RedBand")

	# Iconic white dome (bumpa)
	_add_sphere(root, Vector3(0.0, 1.24, 0.0), 1.34, mat_white, 16, 8, Vector3(1.0, 0.92, 1.0), "StupaDome")
	# Small golden lotus collar ring
	_add_torus(root, Vector3(0.0, 2.40, 0.0), 0.54, 0.68, mat_gold, 14, 6, Vector3.ZERO, "LotusCollar")

	# Square harmika box with Buddha prayer eyes on all 4 faces
	var harmika_y: float = 2.76
	_add_box(root, Vector3(0.0, harmika_y, 0.0), Vector3(1.14, 0.66, 1.14), mat_white, Vector3.ZERO, "Harmika")
	_add_box(root, Vector3(0.0, harmika_y + 0.36, 0.0), Vector3(1.28, 0.12, 1.28), mat_gold, Vector3.ZERO, "HarmikaCap")
	_add_box(root, Vector3(0.0, harmika_y - 0.30, 0.0), Vector3(1.22, 0.10, 1.22), mat_red, Vector3.ZERO, "HarmikaBaseTrim")

	_add_buddha_eyes_all_sides(root, Vector3(0.0, harmika_y + 0.02, 0.0), 0.58, mat_white, mat_dark, mat_red)

	# 13-step golden spire (chhatravali) represented cleanly with tapered discs
	var spire_y: float = harmika_y + 0.44
	var steps: int = 7
	for s in range(steps):
		var t: float = float(s) / float(steps - 1)
		var r: float = lerpf(0.52, 0.16, t)
		_add_cyl(root, Vector3(0.0, spire_y + float(s) * 0.22 + 0.10, 0.0), r * 0.88, r, 0.18, mat_gold, 10, Vector3.ZERO, "SpireRing%d" % s)

	# Top canopy & sun-moon finial
	var top_y: float = spire_y + float(steps) * 0.22 + 0.04
	_add_cyl(root, Vector3(0.0, top_y, 0.0), 0.28, 0.12, 0.12, mat_gold, 10, Vector3.ZERO, "Canopy")
	_add_sphere(root, Vector3(0.0, top_y + 0.22, 0.0), 0.14, mat_gold, 10, 6, Vector3.ONE, "FinialOrb")
	_add_cyl(root, Vector3(0.0, top_y + 0.44, 0.0), 0.015, 0.07, 0.32, mat_gold, 8, Vector3.ZERO, "FinialTip")

	# Small front offering niche
	_add_box(root, Vector3(0.0, 0.72, 1.56), Vector3(0.92, 0.58, 0.36), mat_red, Vector3.ZERO, "OfferingNiche")
	_add_box(root, Vector3(0.0, 0.74, 1.76), Vector3(0.46, 0.32, 0.08), mat_gold, Vector3.ZERO, "NicheFrame")


# ------------------------------------------------------------------------------
# 4. Langtang: Mani Stone Wall + Sacred White Stupa with colorful flag rope
# ------------------------------------------------------------------------------
static func _build_langtang_mani_stupa(
	root: Node3D,
	mat_stone: Material,
	mat_dark: Material,
	mat_wood: Material,
	mat_gold: Material,
	mat_white: Material,
	mat_red: Material
) -> void:
	# Mani stone wall positioned on the left (-X) side
	var wall_x: float = -1.35
	_add_box(root, Vector3(wall_x, 0.52, 0.0), Vector3(3.1, 1.04, 0.88), mat_stone, Vector3.ZERO, "ManiWallCore")
	_add_box(root, Vector3(wall_x, 1.12, 0.0), Vector3(3.28, 0.16, 1.04), mat_dark, Vector3.ZERO, "ManiWallCap")
	_add_prism(root, Vector3(wall_x, 1.32, 0.0), Vector3(3.18, 0.26, 0.92), mat_stone, Vector3.ZERO, "ManiWallRidge")

	# Carved engraved mani stone tablets along both sides of the wall
	for i in range(4):
		var tx: float = wall_x - 1.05 + float(i) * 0.70
		var tilt: float = -4.0 if (i % 2 == 0) else 3.0
		_add_box(root, Vector3(tx, 1.28, 0.30), Vector3(0.48, 0.34, 0.10), mat_white, Vector3(-18.0, 0.0, tilt), "ManiTabletF%d" % i)
		_add_box(root, Vector3(tx, 1.28, -0.30), Vector3(0.48, 0.34, 0.10), mat_stone, Vector3(18.0, 0.0, -tilt), "ManiTabletB%d" % i)
		_add_box(root, Vector3(tx, 0.62, 0.46), Vector3(0.50, 0.32, 0.06), mat_dark, Vector3.ZERO, "ManiRelief%d" % i)

	# Tall wooden prayer-flag pole at far left end of mani wall
	var pole_x: float = -2.95
	_add_box(root, Vector3(pole_x, 0.28, 0.0), Vector3(0.56, 0.56, 0.56), mat_stone, Vector3.ZERO, "PoleBase")
	_add_cyl(root, Vector3(pole_x, 2.25, 0.0), 0.05, 0.09, 3.9, mat_wood, 8, Vector3.ZERO, "PrayerFlagPole")
	_add_gajur(root, Vector3(pole_x, 4.18, 0.0), 0.38, mat_gold)

	# Graceful sacred white stupa on the right (+X) side
	var sx: float = 1.65
	_add_box(root, Vector3(sx, 0.18, 0.0), Vector3(2.4, 0.36, 2.4), mat_stone, Vector3.ZERO, "StupaBase1")
	_add_box(root, Vector3(sx, 0.48, 0.0), Vector3(1.9, 0.24, 1.9), mat_white, Vector3.ZERO, "StupaBase2")
	_add_cyl(root, Vector3(sx, 0.72, 0.0), 0.84, 0.84, 0.22, mat_red, 12, Vector3.ZERO, "StupaRedBand")
	_add_sphere(root, Vector3(sx, 0.88, 0.0), 0.82, mat_white, 14, 7, Vector3(1.0, 0.94, 1.0), "StupaDome")
	_add_box(root, Vector3(sx, 1.84, 0.0), Vector3(0.72, 0.44, 0.72), mat_white, Vector3.ZERO, "StupaHarmika")
	_add_box(root, Vector3(sx, 2.08, 0.0), Vector3(0.82, 0.10, 0.82), mat_gold, Vector3.ZERO, "StupaHarmikaCap")
	_add_buddha_eyes_all_sides(root, Vector3(sx, 1.86, 0.0), 0.37, mat_white, mat_dark, mat_red)
	_add_gajur(root, Vector3(sx, 2.14, 0.0), 1.08, mat_gold)

	# Colorful sagging prayer-flag rope from the wooden pole to the stupa finial
	_add_flag_rope(
		root,
		Vector3(pole_x, 3.85, 0.0),
		Vector3(sx, 3.05, 0.0),
		0.65,
		mat_dark,
		11
	)


# ------------------------------------------------------------------------------
# 5. Jomsom: Mustang-style stone temple shrine (Muktinath-inspired)
# ------------------------------------------------------------------------------
static func _build_jomsom_muktinath(
	root: Node3D,
	mat_stone: Material,
	mat_dark: Material,
	mat_wood: Material,
	mat_roof: Material,
	mat_gold: Material,
	mat_white: Material,
	mat_red: Material
) -> void:
	# Elevated courtyard terrace with front steps
	_add_box(root, Vector3(0.0, 0.24, 0.0), Vector3(4.8, 0.48, 4.4), mat_stone, Vector3.ZERO, "Terrace")
	_add_box(root, Vector3(0.0, 0.12, 2.46), Vector3(2.0, 0.24, 0.56), mat_stone, Vector3.ZERO, "CourtStep1")
	_add_box(root, Vector3(0.0, 0.32, 2.16), Vector3(1.7, 0.22, 0.44), mat_stone, Vector3.ZERO, "CourtStep2")

	# Low stone courtyard parapet walls + Mustang dark capstones
	for sx in [-1.92, 1.92]:
		_add_box(root, Vector3(sx, 0.72, 1.95), Vector3(0.96, 0.48, 0.38), mat_stone, Vector3.ZERO, "Parapet")
		_add_box(root, Vector3(sx, 1.00, 1.95), Vector3(1.06, 0.10, 0.46), mat_dark, Vector3.ZERO, "ParapetCap")
		# Small sacred brass spout accents (nod to Muktinath's 108 water spouts)
		_add_cyl(root, Vector3(sx, 0.76, 2.16), 0.06, 0.06, 0.20, mat_gold, 8, Vector3(90.0, 0.0, 0.0), "Spout")

	# Main fortified Mustang whitewashed stone shrine body
	_add_box(root, Vector3(0.0, 1.72, -0.35), Vector3(3.15, 2.48, 2.75), mat_white, Vector3.ZERO, "ShrineBody")

	# Corner stone pilasters for crisp architectural weight
	for cx in [-1.58, 1.58]:
		for cz in [-1.72, 1.02]:
			_add_box(root, Vector3(cx, 1.72, cz), Vector3(0.28, 2.52, 0.28), mat_stone, Vector3.ZERO, "CornerPilaster")

	# Traditional Mustang dark-red earthen frieze band near roofline
	_add_box(root, Vector3(0.0, 2.76, -0.35), Vector3(3.30, 0.34, 2.90), mat_red, Vector3.ZERO, "MustangBand")

	# Recessed carved timber entrance & upper window
	_add_box(root, Vector3(0.0, 1.38, 1.04), Vector3(1.22, 1.56, 0.18), mat_wood, Vector3.ZERO, "EntryFrame")
	_add_box(root, Vector3(0.0, 1.28, 1.10), Vector3(0.84, 1.32, 0.12), mat_dark, Vector3.ZERO, "EntryVoid")
	_add_box(root, Vector3(0.0, 2.22, 1.05), Vector3(1.42, 0.16, 0.22), mat_gold, Vector3.ZERO, "EntryLintel")

	# Wooden overhanging pitched roof with ridge beam & golden finials
	_add_prism(root, Vector3(0.0, 3.52, -0.35), Vector3(3.96, 1.16, 3.56), mat_roof, Vector3.ZERO, "PitchedRoof")
	_add_box(root, Vector3(0.0, 4.10, -0.35), Vector3(3.86, 0.14, 0.26), mat_wood, Vector3.ZERO, "RoofRidge")

	# Center & side golden finials
	_add_gajur(root, Vector3(0.0, 4.16, -0.35), 0.90, mat_gold)
	_add_gajur(root, Vector3(-1.18, 4.14, -0.35), 0.45, mat_gold)
	_add_gajur(root, Vector3(1.18, 4.14, -0.35), 0.45, mat_gold)


# ------------------------------------------------------------------------------
# Fallback trail shrine (used for Tutorial or unknown chapter names)
# ------------------------------------------------------------------------------
static func _build_default_trail_shrine(
	root: Node3D,
	mat_stone: Material,
	mat_dark: Material,
	mat_gold: Material,
	mat_white: Material,
	mat_red: Material
) -> void:
	_add_box(root, Vector3(0.0, 0.20, 0.0), Vector3(2.4, 0.40, 2.4), mat_stone, Vector3.ZERO, "TrailBase")
	_add_box(root, Vector3(0.0, 0.56, 0.0), Vector3(1.6, 0.32, 1.6), mat_white, Vector3.ZERO, "TrailTier")
	_add_cyl(root, Vector3(0.0, 0.80, 0.0), 0.72, 0.72, 0.18, mat_red, 10, Vector3.ZERO, "TrailBand")
	_add_sphere(root, Vector3(0.0, 0.96, 0.0), 0.68, mat_white, 12, 6, Vector3(1.0, 0.92, 1.0), "TrailDome")
	_add_box(root, Vector3(0.0, 1.68, 0.0), Vector3(0.58, 0.34, 0.58), mat_dark, Vector3.ZERO, "TrailHarmika")
	_add_gajur(root, Vector3(0.0, 1.88, 0.0), 0.78, mat_gold)


# ------------------------------------------------------------------------------
# Shared architectural micro-builders
# ------------------------------------------------------------------------------
static func _add_gajur(parent: Node3D, pos: Vector3, scale_f: float, mat_gold: Material) -> void:
	var g := Node3D.new()
	g.name = "Gajur"
	g.position = pos
	g.scale = Vector3.ONE * scale_f
	parent.add_child(g)

	_add_box(g, Vector3(0.0, 0.06, 0.0), Vector3(0.46, 0.12, 0.46), mat_gold, Vector3.ZERO, "GajurBase")
	_add_torus(g, Vector3(0.0, 0.16, 0.0), 0.16, 0.24, mat_gold, 10, 5, Vector3.ZERO, "GajurLotus")
	_add_sphere(g, Vector3(0.0, 0.34, 0.0), 0.18, mat_gold, 10, 6, Vector3(1.0, 1.1, 1.0), "GajurBell")
	_add_cyl(g, Vector3(0.0, 0.74, 0.0), 0.02, 0.12, 0.58, mat_gold, 8, Vector3.ZERO, "GajurSpire")
	_add_sphere(g, Vector3(0.0, 1.06, 0.0), 0.06, mat_gold, 8, 5, Vector3.ONE, "GajurTip")


static func _add_buddha_eyes_all_sides(
	parent: Node3D,
	center: Vector3,
	half_size: float,
	mat_white: Material,
	mat_dark: Material,
	mat_red: Material
) -> void:
	var dirs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.0, half_size), "rot": Vector3.ZERO},
		{"pos": Vector3(0.0, 0.0, -half_size), "rot": Vector3(0.0, 180.0, 0.0)},
		{"pos": Vector3(half_size, 0.0, 0.0), "rot": Vector3(0.0, 90.0, 0.0)},
		{"pos": Vector3(-half_size, 0.0, 0.0), "rot": Vector3(0.0, -90.0, 0.0)},
	]
	var eye_scale: float = half_size / 0.58
	for d in dirs:
		var face := Node3D.new()
		face.position = center + d["pos"]
		face.rotation_degrees = d["rot"]
		face.scale = Vector3.ONE * eye_scale
		parent.add_child(face)

		for ex in [-0.20, 0.20]:
			# Dark brow / outline & pupil
			_add_box(face, Vector3(ex, 0.14, 0.02), Vector3(0.24, 0.045, 0.03), mat_dark, Vector3.ZERO, "Brow")
			_add_box(face, Vector3(ex, 0.06, 0.015), Vector3(0.22, 0.09, 0.025), mat_white, Vector3.ZERO, "Sclera")
			_add_box(face, Vector3(ex, 0.06, 0.025), Vector3(0.09, 0.08, 0.025), mat_dark, Vector3.ZERO, "Pupil")
		# Third eye (urna)
		_add_sphere(face, Vector3(0.0, 0.18, 0.025), 0.042, mat_red, 6, 4, Vector3.ONE, "ThirdEye")
		# Ek (Nepali numeral 1) nose glyph
		_add_box(face, Vector3(0.0, -0.09, 0.022), Vector3(0.045, 0.18, 0.025), mat_dark, Vector3.ZERO, "NoseStem")
		_add_box(face, Vector3(0.02, -0.17, 0.022), Vector3(0.09, 0.04, 0.025), mat_dark, Vector3.ZERO, "NoseHook")


static func _add_flag_rope(
	parent: Node3D,
	p_start: Vector3,
	p_end: Vector3,
	sag: float,
	mat_rope: Material,
	count: int
) -> void:
	var prev: Vector3 = p_start
	for i in range(1, count + 1):
		var t: float = float(i) / float(count)
		var curr: Vector3 = p_start.lerp(p_end, t)
		curr.y -= sin(t * PI) * sag

		# Rope segment
		var seg_vec: Vector3 = curr - prev
		var seg_len: float = seg_vec.length()
		if seg_len > 0.001:
			var seg_mid: Vector3 = (prev + curr) * 0.5
			var seg_dir: Vector3 = seg_vec / seg_len
			var rope_mi := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.028, 0.028, seg_len)
			rope_mi.mesh = box
			rope_mi.material_override = mat_rope
			rope_mi.position = seg_mid
			var up_vec: Vector3 = Vector3.UP if absf(seg_dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
			rope_mi.basis = Basis.looking_at(seg_dir, up_vec)
			parent.add_child(rope_mi)

		# Hanging prayer flag cloth square
		if i < count:
			var col: Color = PRAYER_FLAG_COLORS[(i - 1) % PRAYER_FLAG_COLORS.size()]
			var flag_mat := StandardMaterial3D.new()
			flag_mat.albedo_color = col
			flag_mat.roughness = 0.85
			flag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

			var flag_mi := MeshInstance3D.new()
			var fbox := BoxMesh.new()
			fbox.size = Vector3(0.32, 0.36, 0.02)
			flag_mi.mesh = fbox
			flag_mi.material_override = flag_mat
			flag_mi.position = curr + Vector3(0.0, -0.20, 0.0)
			flag_mi.rotation_degrees = Vector3(0.0, float((i % 3) - 1) * 8.0, 0.0)
			parent.add_child(flag_mi)

		prev = curr


# ------------------------------------------------------------------------------
# Lightweight GL Compatibility primitive helpers (zero physics)
# ------------------------------------------------------------------------------
static func _add_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	name_str: String = ""
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not name_str.is_empty():
		mi.name = name_str
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _add_cyl(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	radial_seg: int = 12,
	rot_deg: Vector3 = Vector3.ZERO,
	name_str: String = ""
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not name_str.is_empty():
		mi.name = name_str
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = height
	mesh.radial_segments = radial_seg
	mesh.rings = 1
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _add_sphere(
	parent: Node3D,
	pos: Vector3,
	radius: float,
	mat: Material,
	radial_seg: int = 12,
	rings: int = 6,
	scale_v: Vector3 = Vector3.ONE,
	name_str: String = ""
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not name_str.is_empty():
		mi.name = name_str
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = radial_seg
	mesh.rings = rings
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_v
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _add_prism(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	name_str: String = ""
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not name_str.is_empty():
		mi.name = name_str
	var mesh := PrismMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _add_torus(
	parent: Node3D,
	pos: Vector3,
	inner_r: float,
	outer_r: float,
	mat: Material,
	rings: int = 12,
	ring_seg: int = 6,
	rot_deg: Vector3 = Vector3.ZERO,
	name_str: String = ""
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not name_str.is_empty():
		mi.name = name_str
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_r
	mesh.outer_radius = outer_r
	mesh.rings = rings
	mesh.ring_segments = ring_seg
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi
