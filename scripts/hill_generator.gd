extends Node3D

signal checkpoint_reached(camp_name: String, spawn_pos: Vector3)
signal summit_reached

const SEGMENT_LENGTH: float = 5.0
const PATH_WIDTH: float = 10.5
const TREE_BUILDER = preload("res://scripts/assets/tree_builder.gd")
const TEMPLE_BUILDER = preload("res://scripts/assets/temple_builder.gd")
const RIVER_BUILDER = preload("res://scripts/assets/river_builder.gd")
const BRIDGE_STAIRS_BUILDER = preload("res://scripts/assets/bridge_stairs_builder.gd")
const GRAPHICS_PRESETS = preload("res://scripts/assets/graphics_presets.gd")
var visible_near: float = 20.0
var visible_far: float = 78.0
var visible_side: float = 44.0
var use_ultra_props: bool = false
var backdrop_node: Node3D

const LEVEL_CONFIGS: Dictionary = {
	0: {
		"title": "Tutorial: Practice Trail",
		"start_name": "Training Camp",
		"mid_name": "Stair Practice",
		"end_name": "Tutorial Peak",
		"length": 45,
		"biome": "green",
		"difficulty": "Tutorial",
		"river_idx": -1,
		"river_name": "",
		"stairs_start": 25.0,
		"stairs_end": 35.0,
		"obstacles": [],
		"obs_interval": 99,
		"obs_speed_mult": 0.6,
		"gaps": false,
		"slope_scale": 0.14,
	},
	1: {
		"title": "Level 1: Pokhara to Nayapul",
		"start_name": "Pokhara",
		"mid_name": "Birethanti",
		"end_name": "Nayapul",
		"length": 100,
		"biome": "green",
		"difficulty": "Easy",
		"river_idx": 9,
		"river_name": "Modi Khola",
		"stairs_start": -1,
		"stairs_end": -1,
		"obstacles": ["slider"],
		"obs_interval": 6,
		"obs_speed_mult": 0.78,
		"gaps": false,
		"slope_scale": 0.14,
	},
	2: {
		"title": "Level 2: Nayapul to Ulleri",
		"start_name": "Nayapul",
		"mid_name": "Tirkhedhunga",
		"end_name": "Ulleri",
		"length": 125,
		"biome": "mixed",
		"difficulty": "Easy-Med",
		"river_idx": -1,
		"river_name": "",
		"stairs_start": 45.0,
		"stairs_end": 105.0,
		"obstacles": ["slider"],
		"obs_interval": 5,
		"obs_speed_mult": 0.92,
		"gaps": true,
		"slope_scale": 0.21,
	},
	3: {
		"title": "Level 3: Ulleri to Ghorepani",
		"start_name": "Ulleri",
		"mid_name": "Banthanti",
		"end_name": "Ghorepani",
		"length": 150,
		"biome": "rocky",
		"difficulty": "Medium",
		"river_idx": -1,
		"river_name": "",
		"stairs_start": 80.0,
		"stairs_end": 115.0,
		"obstacles": ["slider", "spinner"],
		"obs_interval": 4,
		"obs_speed_mult": 1.0,
		"gaps": true,
		"slope_scale": 0.23,
	},
	4: {
		"title": "Level 4: Ghorepani to Tadapani",
		"start_name": "Ghorepani",
		"mid_name": "Deurali Pass",
		"end_name": "Tadapani",
		"length": 175,
		"biome": "alpine",
		"difficulty": "Hard",
		"river_idx": 16,
		"river_name": "Kimrong Khola",
		"stairs_start": 105.0,
		"stairs_end": 145.0,
		"obstacles": ["spinner", "pendulum"],
		"obs_interval": 4,
		"obs_speed_mult": 1.12,
		"gaps": true,
		"slope_scale": 0.25,
	},
	5: {
		"title": "Level 5: Tadapani to Poon Hill",
		"start_name": "Tadapani",
		"mid_name": "Upper Ridge",
		"end_name": "Poon Hill",
		"length": 200,
		"biome": "snow",
		"difficulty": "Master",
		"river_idx": -1,
		"river_name": "",
		"stairs_start": 50.0,
		"stairs_end": 95.0,
		"obstacles": ["slider", "spinner", "pendulum"],
		"obs_interval": 3,
		"obs_speed_mult": 1.22,
		"gaps": true,
		"slope_scale": 0.28,
	},
}

var current_level: int = 1
var current_config: Dictionary = LEVEL_CONFIGS[1]
var level_container: Node3D
var segments: Array[Dictionary] = []
var activated_checkpoints: Dictionary = {}
var checkpoint_lanterns: Dictionary = {}
var water_ribbons: Array[MeshInstance3D] = []
var water_time: float = 0.0
var summit_triggered: bool = false
var _last_vis_dist: float = -999.0
var _last_vis_look_z: float = -999.0
var selected_flag_id: String = "nepal"

# Shared lightweight materials
var mat_trail: StandardMaterial3D
var mat_trail_stone: StandardMaterial3D
var mat_grass: StandardMaterial3D
var mat_grass_dark: StandardMaterial3D
var mat_rock: StandardMaterial3D
var mat_rock_dark: StandardMaterial3D
var mat_snow: StandardMaterial3D
var mat_trunk: StandardMaterial3D
var mat_wood_cap: StandardMaterial3D
var mat_plank: StandardMaterial3D
var mat_leaf_1: StandardMaterial3D
var mat_leaf_2: StandardMaterial3D
var mat_leaf_3: StandardMaterial3D
var mat_iron: StandardMaterial3D
var mat_cp_inactive: StandardMaterial3D
var mat_cp_active: StandardMaterial3D
var mat_pole: StandardMaterial3D
var mat_water: StandardMaterial3D
var mat_water_deep: StandardMaterial3D
var mat_foam: StandardMaterial3D
var mat_blossom: StandardMaterial3D
var mat_temple_gold: StandardMaterial3D
var mat_temple_roof: StandardMaterial3D
var mat_temple_red: StandardMaterial3D
var mat_temple_white: StandardMaterial3D
var mat_selected_flag: StandardMaterial3D


static func get_level_config(level_num: int) -> Dictionary:
	var chapters = load("res://scripts/chapters_data.gd")
	return chapters.get_level_config(level_num)


func _ready() -> void:
	_create_materials()
	set_selected_flag(selected_flag_id)
	_build_himalayan_backdrop()
	build_level(current_level)


func _process(delta: float) -> void:
	water_time += delta
	for streak in water_ribbons:
		if not is_instance_valid(streak) or not streak.is_visible_in_tree():
			continue
		if streak.has_meta("base_x"):
			var bx: float = float(streak.get_meta("base_x"))
			var by: float = float(streak.get_meta("base_y"))
			var spd: float = float(streak.get_meta("flow_speed"))
			var ph: float = float(streak.get_meta("wave_phase"))
			if streak.get_meta("is_foam", false) and streak.get_meta("is_boulder_crest", false):
				streak.position.x = bx
				streak.position.y = by + sin(water_time * spd * 1.4 + ph) * 0.04
				streak.scale.x = 1.0 + sin(water_time * spd * 1.8 + ph) * 0.12
			else:
				streak.position.x = bx + fmod(water_time * spd + ph, 5.0) - 2.5
				streak.position.y = by + sin(water_time * 3.2 + ph) * 0.045
		else:
			streak.position.x = fmod(water_time * 3.2, 6.0) - 3.0


func _make_mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _create_materials() -> void:
	mat_trail = _make_mat(Color(0.50, 0.39, 0.27), 0.95)
	mat_trail_stone = _make_mat(Color(0.53, 0.51, 0.47), 0.92)
	mat_grass = _make_mat(Color(0.24, 0.48, 0.25), 0.92)
	mat_grass_dark = _make_mat(Color(0.18, 0.38, 0.20), 0.95)
	mat_rock = _make_mat(Color(0.45, 0.46, 0.49), 0.94)
	mat_rock_dark = _make_mat(Color(0.32, 0.33, 0.36), 0.96)
	mat_snow = _make_mat(Color(0.92, 0.95, 0.99), 0.80)
	mat_trunk = _make_mat(Color(0.36, 0.23, 0.13), 0.95)
	mat_wood_cap = _make_mat(Color(0.68, 0.50, 0.30), 0.88)
	mat_plank = _make_mat(Color(0.56, 0.36, 0.20), 0.90)
	mat_leaf_1 = _make_mat(Color(0.14, 0.33, 0.18), 0.92)
	mat_leaf_2 = _make_mat(Color(0.17, 0.40, 0.21), 0.90)
	mat_leaf_3 = _make_mat(Color(0.22, 0.46, 0.25), 0.88)
	mat_iron = _make_mat(Color(0.22, 0.23, 0.26), 0.55, 0.65)
	mat_cp_inactive = _make_mat(Color(0.95, 0.45, 0.14), 0.4)
	mat_cp_inactive.emission_enabled = true
	mat_cp_inactive.emission = Color(0.95, 0.45, 0.14)
	mat_cp_inactive.emission_energy_multiplier = 0.8
	mat_cp_active = _make_mat(Color(0.16, 0.90, 0.38), 0.4)
	mat_cp_active.emission_enabled = true
	mat_cp_active.emission = Color(0.16, 0.90, 0.38)
	mat_cp_active.emission_energy_multiplier = 1.0
	mat_pole = _make_mat(Color(0.86, 0.88, 0.91), 0.48, 0.38)

	mat_water = _make_mat(Color(0.14, 0.56, 0.88, 0.84), 0.14, 0.12)
	mat_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_water_deep = _make_mat(Color(0.06, 0.26, 0.52, 0.94), 0.18, 0.08)
	mat_water_deep.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_foam = _make_mat(Color(0.88, 0.97, 1.0, 0.76), 0.30)
	mat_foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_blossom = _make_mat(Color(0.88, 0.16, 0.28), 0.80)
	mat_temple_gold = _make_mat(Color(0.96, 0.78, 0.18), 0.32, 0.65)
	mat_temple_roof = _make_mat(Color(0.46, 0.22, 0.14), 0.82)
	mat_temple_red = _make_mat(Color(0.74, 0.16, 0.14), 0.84)
	mat_temple_white = _make_mat(Color(0.93, 0.91, 0.88), 0.86)

	mat_selected_flag = StandardMaterial3D.new()
	mat_selected_flag.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_selected_flag.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_selected_flag.alpha_scissor_threshold = 0.5
	mat_selected_flag.roughness = 0.72


func set_selected_flag(flag_id: String) -> void:
	selected_flag_id = flag_id
	if mat_selected_flag == null:
		return
	var flag_lib = load("res://scripts/flag_library.gd")
	mat_selected_flag.albedo_texture = flag_lib.get_flag_texture(flag_id)


func build_level(level_num: int) -> void:
	var chapters = load("res://scripts/chapters_data.gd")
	current_level = clampi(level_num, 0, chapters.TOTAL_LEVELS)
	current_config = chapters.get_level_config(current_level)

	if level_container != null:
		level_container.queue_free()
	level_container = Node3D.new()
	level_container.name = "Level_%d" % current_level
	add_child(level_container)

	segments.clear()
	activated_checkpoints.clear()
	checkpoint_lanterns.clear()
	water_ribbons.clear()
	summit_triggered = false
	_last_vis_dist = -999.0
	_last_vis_look_z = -999.0

	_build_hill()


func _path_x(dist: float) -> float:
	var lv_in_ch: int = int(current_config.get("level_in_chapter", 1))
	var amp: float = 3.2 + float(lv_in_ch) * 0.72
	return sin(dist * 0.045) * amp + sin(dist * 0.10) * 1.4


func _path_y(dist: float) -> float:
	if dist <= 0.0:
		return 0.0
	var lv_in_ch: int = int(current_config.get("level_in_chapter", 1))
	var s: float = float(current_config["slope_scale"])
	var total_len: float = float(current_config["length"])
	var mid_rise: float = smoothstep(total_len * 0.25, total_len * 0.52, dist) * (2.5 + float(lv_in_ch) * 0.8)
	var upper_rise: float = smoothstep(total_len * 0.62, total_len * 0.94, dist) * (3.0 + float(lv_in_ch) * 1.1)
	return dist * s + mid_rise + upper_rise + sin(dist * 0.075) * 0.55


func get_start_position() -> Vector3:
	return Vector3(0.0, 1.2, 2.5)


func get_path_point(dist: float) -> Vector3:
	var clamped_d: float = clampf(dist, 0.0, float(current_config.get("length", 100)))
	return Vector3(_path_x(clamped_d), _path_y(clamped_d), -clamped_d)


func get_total_length() -> float:
	return float(current_config.get("length", 100))


func get_start_camp_name() -> String:
	return str(current_config["start_name"])


func get_end_camp_name() -> String:
	return str(current_config["end_name"])


func _build_himalayan_backdrop() -> void:
	backdrop_node = Node3D.new()
	backdrop_node.name = "MountainBackdrop"
	add_child(backdrop_node)

	var peaks: Array[Dictionary] = [
		{"pos": Vector3(-75, -18, -140), "r": 58.0, "h": 115.0},
		{"pos": Vector3(82, -16, -165), "r": 64.0, "h": 128.0},
		{"pos": Vector3(-110, -10, -245), "r": 74.0, "h": 152.0},
		{"pos": Vector3(95, -8, -260), "r": 70.0, "h": 148.0},
		{"pos": Vector3(-42, 0, -355), "r": 80.0, "h": 175.0},
		{"pos": Vector3(48, 2, -370), "r": 84.0, "h": 182.0},
		{"pos": Vector3(0, 8, -420), "r": 95.0, "h": 215.0},
	]

	for i in range(peaks.size()):
		var p: Dictionary = peaks[i]
		var peak_root := Node3D.new()
		peak_root.position = p["pos"]
		var r: float = p["r"]
		var h: float = p["h"]

		var base := MeshInstance3D.new()
		var base_cyl := CylinderMesh.new()
		base_cyl.top_radius = r * 0.34
		base_cyl.bottom_radius = r
		base_cyl.height = h * 0.68
		base_cyl.radial_segments = 6
		base_cyl.material = mat_rock_dark if (i % 2 == 0) else mat_rock
		base.mesh = base_cyl
		base.position = Vector3(0.0, h * 0.34, 0.0)
		base.rotation.y = float(i) * 0.7
		peak_root.add_child(base)

		var cap := MeshInstance3D.new()
		var cap_cyl := CylinderMesh.new()
		cap_cyl.top_radius = 0.0
		cap_cyl.bottom_radius = r * 0.36
		cap_cyl.height = h * 0.38
		cap_cyl.radial_segments = 6
		cap_cyl.material = mat_snow
		cap.mesh = cap_cyl
		cap.position = Vector3(0.0, h * 0.68 + h * 0.16, 0.0)
		cap.rotation.y = float(i) * 0.7
		peak_root.add_child(cap)

		backdrop_node.add_child(peak_root)


func _build_hill() -> void:
	var total_len: int = int(current_config["length"])
	var mid_dist: int = int(total_len / 2 / 5) * 5
	var biome: String = str(current_config["biome"])
	var river_idx: int = int(current_config["river_idx"])
	var river_name: String = str(current_config["river_name"])
	var stairs_start: float = float(current_config["stairs_start"])
	var stairs_end: float = float(current_config["stairs_end"])
	var obs_types: Array = current_config["obstacles"]
	var obs_interval: int = int(current_config["obs_interval"])
	var obs_speed_mult: float = float(current_config["obs_speed_mult"])
	var allow_gaps: bool = bool(current_config["gaps"])

	# Start base platform (widened for player + 7 fellow AI climbers!)
	var start_mat: Material = mat_snow if biome == "snow" else (mat_rock if biome == "rocky" else mat_grass)
	var start_node := _make_box_body(Vector3(0.0, -0.5, 2.0), Vector3(14.5, 1.0, 11.5), Vector3.ZERO, start_mat)
	start_node.name = "StartCamp"
	var base_boulder := _make_rock_cluster(1.05, mat_rock, mat_rock_dark)
	base_boulder.position = Vector3(-4.2, 0.35, 3.8)
	start_node.add_child(base_boulder)
	if biome != "snow":
		var base_tree := _make_pine_tree(1.15, biome == "alpine", 999)
		base_tree.position = Vector3(4.1, 0.45, 3.2)
		start_node.add_child(base_tree)

	# Deep sloped rock/cliff skirt beneath StartCamp pad so it reads as a grounded peak
	var start_skirt := MeshInstance3D.new()
	var start_skirt_cyl := CylinderMesh.new()
	start_skirt_cyl.top_radius = 7.4
	start_skirt_cyl.bottom_radius = 15.5
	start_skirt_cyl.height = 18.0
	start_skirt_cyl.radial_segments = 8
	start_skirt_cyl.material = mat_rock_dark if (biome in ["snow", "alpine", "rocky"]) else mat_grass_dark
	start_skirt.mesh = start_skirt_cyl
	start_skirt.position = Vector3(0.0, -9.5, 0.0)
	start_skirt.rotation.y = PI * 0.125
	start_node.add_child(start_skirt)

	var start_pole := _make_mesh_box(Vector3(-3.8, 2.2, -1.6), Vector3(0.16, 4.4, 0.16), Vector3.ZERO, mat_pole)
	start_node.add_child(start_pole)
	start_node.add_child(_make_flag_mesh(Vector3(-3.0, 3.65, -1.6), Vector2(1.55, 1.05)))

	# Solid stone foundation terrace directly beneath StartCamp temple (top flush with pad local top y = +0.5)
	var temple_foundation := _make_box_body(Vector3(-7.4, -4.5, 0.5), Vector3(7.4, 10.0, 7.4), Vector3(0.0, 0.65, 0.0), mat_rock_dark)
	temple_foundation.name = "TempleFoundation"
	start_node.add_child(temple_foundation)
	var temple_plinth := _make_mesh_box(Vector3(-7.4, 0.44, 0.5), Vector3(7.8, 0.14, 7.8), Vector3(0.0, 0.65, 0.0), mat_trail_stone)
	start_node.add_child(temple_plinth)

	# Authentic Nepali Temple / Gompa landmark matching this Chapter's city!
	var start_temple: Node3D = TEMPLE_BUILDER.build_landmark(
		str(current_config.get("chapter_city", "Pokhara")),
		mat_trail_stone, mat_rock_dark, mat_trunk, mat_temple_roof,
		mat_temple_gold, mat_temple_white, mat_temple_red
	)
	start_temple.position = Vector3(-7.4, 0.5, 0.5)
	start_temple.rotation.y = 0.65
	start_node.add_child(start_temple)

	var start_sign := Label3D.new()
	start_sign.text = str(current_config["start_name"]).to_upper()
	start_sign.font_size = 56
	start_sign.position = Vector3(0.0, 3.8, -2.5)
	start_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	start_node.add_child(start_sign)

	level_container.add_child(start_node)
	segments.append({"node": start_node, "dist": 0.0})

	var num_segments: int = int(total_len / SEGMENT_LENGTH)
	var obs_counter: int = 0
	for i in range(num_segments):
		var d0: float = i * SEGMENT_LENGTH
		var d1: float = (i + 1) * SEGMENT_LENGTH
		var dm: float = (d0 + d1) * 0.5
		var p0 := Vector3(_path_x(d0), _path_y(d0), -d0)
		var p1 := Vector3(_path_x(d1), _path_y(d1), -d1)
		var mid: Vector3 = (p0 + p1) * 0.5

		var seg_root := Node3D.new()
		seg_root.name = "HillSeg_%03d" % int(d1)
		seg_root.position = mid

		var dir_vec: Vector3 = p1 - p0
		var seg_len: float = dir_vec.length() + 0.7
		var horiz_len: float = Vector2(dir_vec.x, dir_vec.z).length()
		var yaw: float = atan2(-dir_vec.x, -dir_vec.z)
		var slope_pitch: float = atan2(dir_vec.y, horiz_len)

		var side_mat: Material = mat_grass
		var slope_deep_mat: Material = mat_grass_dark
		var trail_mat: Material = mat_trail
		if biome == "snow":
			side_mat = mat_snow
			slope_deep_mat = mat_rock_dark
			trail_mat = mat_rock
		elif biome == "alpine":
			side_mat = mat_snow if dm >= total_len * 0.5 else mat_rock
			slope_deep_mat = mat_rock_dark
			trail_mat = mat_trail_stone
		elif biome == "rocky":
			side_mat = mat_rock
			slope_deep_mat = mat_rock_dark
			trail_mat = mat_trail_stone
		elif biome == "mixed":
			side_mat = mat_rock if dm >= total_len * 0.45 else mat_grass
			slope_deep_mat = mat_rock_dark if dm >= total_len * 0.45 else mat_grass_dark
			trail_mat = mat_trail_stone if dm >= total_len * 0.45 else mat_trail

		var is_cp: bool = (int(d1) == mid_dist)
		var is_river: bool = (river_idx >= 0) and (i == river_idx)
		var is_gap: bool = allow_gaps and (not is_cp) and (not is_river) and (i >= 7) and (i % 11 == 0) and (d1 < total_len - 12)
		var is_stairs: bool = (not is_cp) and (not is_river) and (not is_gap) and (stairs_start >= 0.0) and (dm >= stairs_start) and (dm <= stairs_end) and (i % 2 == 1)

		var yaw_basis := Basis(Vector3.UP, yaw)
		if is_river:
			_build_khola_bridge(seg_root, yaw, river_name)
		elif is_gap:
			var stone_left := _make_box_body(yaw_basis * Vector3(-0.9, -0.35, 1.0), Vector3(2.5, 0.75, 2.2), Vector3(0.0, yaw, 0.0), mat_rock)
			var stone_right := _make_box_body(yaw_basis * Vector3(0.9, 0.15, -1.0), Vector3(2.5, 0.75, 2.2), Vector3(0.0, yaw, 0.0), mat_rock_dark)
			seg_root.add_child(stone_left)
			seg_root.add_child(stone_right)
		elif is_stairs:
			_build_stone_stairs(seg_root, dir_vec, seg_len, slope_pitch, yaw, side_mat, slope_deep_mat)
		else:
			var rot := Vector3(slope_pitch, yaw, 0.0)
			var trail := _make_box_body(Vector3(0.0, -0.45, 0.0), Vector3(PATH_WIDTH, 0.9, seg_len), rot, trail_mat)
			seg_root.add_child(trail)
			_add_mountain_shoulders(seg_root, seg_len, slope_pitch, yaw, side_mat, slope_deep_mat)

		# Scenic trees & boulders
		if not is_gap and not is_river:
			var side_sign: float = -1.0 if (i % 2 == 0) else 1.0
			var prop_x: float = side_sign * (PATH_WIDTH * 0.5 + 1.9 + float(i % 3) * 0.45)
			if biome != "snow":
				var tree_scale: float = 0.85 + float(i % 4) * 0.14
				var snowy: bool = (biome == "alpine") and (dm >= total_len * 0.45)
				var tree := _make_pine_tree(tree_scale, snowy, i)
				var shoulder_top_y: float = -1.7 + 0.75 / cos(0.48) - (absf(prop_x) - 7.6) * tan(0.48) - 0.25
				tree.position = yaw_basis * Vector3(prop_x, shoulder_top_y, 0.0)
				tree.rotation.y = yaw + float(i) * 1.1
				seg_root.add_child(tree)
			if i % 2 == 1:
				var opp_x: float = -side_sign * (PATH_WIDTH * 0.5 + 1.7)
				var rock_cluster := _make_rock_cluster(0.75 + float(i % 3) * 0.18, mat_rock, mat_rock_dark)
				var opp_shoulder_y: float = -1.7 + 0.75 / cos(0.48) - (absf(opp_x) - 7.6) * tan(0.48) - 0.08
				rock_cluster.position = yaw_basis * Vector3(opp_x, opp_shoulder_y, 0.0)
				rock_cluster.rotation.y = yaw + float(i) * 0.8
				seg_root.add_child(rock_cluster)

		# Level-specific obstacle mix!
		var near_mid: bool = (abs(int(d0) - mid_dist) <= 5) or (abs(int(d1) - mid_dist) <= 5)
		if (not obs_types.is_empty()) and (not is_cp) and (not is_river) and (not is_gap) and (not is_stairs) and (not near_mid) and (dm >= 14.0) and (dm < total_len - 12.0):
			if (i % obs_interval) == 1:
				var obs_script = load("res://scripts/obstacle.gd")
				var obs := Node3D.new()
				obs.set_script(obs_script)
				obs.position = Vector3(0.0, 0.0, 0.0)
				var kind: String = str(obs_types[obs_counter % obs_types.size()])
				obs_counter += 1
				if kind == "slider":
					obs.setup_slider(0.78, mat_rock, mat_rock_dark, 2.0 * obs_speed_mult, 4.0, float(i))
				elif kind == "spinner":
					obs.setup_spinner(PATH_WIDTH - 0.5, mat_trunk, mat_wood_cap, mat_iron, 1.55 * obs_speed_mult, float(i))
				else:
					obs.setup_pendulum(PATH_WIDTH + 0.8, mat_plank, mat_rock_dark, mat_iron, 1.75 * obs_speed_mult, float(i))
				seg_root.add_child(obs)

		# Clear floating 3D guide signs in Level 0 (Tutorial Trail)
		if current_level == 0:
			var tut_text: String = ""
			if i == 0:
				tut_text = "MOVE: W / A / S / D  or  ARROW KEYS"
			elif i == 2:
				tut_text = "CAMERA: Move Mouse to Look Around"
			elif i == 3:
				tut_text = "JUMP: Press SPACE"
			elif i == 5:
				tut_text = "SIDI / STAIRS: Hold SHIFT + W / UP"
			if not tut_text.is_empty():
				var sign_lbl := Label3D.new()
				sign_lbl.text = tut_text
				sign_lbl.font_size = 42
				sign_lbl.position = Vector3(0.0, 2.7, 0.0)
				sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				sign_lbl.modulate = Color(1.0, 0.92, 0.30)
				seg_root.add_child(sign_lbl)

		level_container.add_child(seg_root)
		segments.append({"node": seg_root, "dist": dm})

		if is_cp:
			var cp_pos := Vector3(_path_x(d1), _path_y(d1), -d1)
			var cp_node := _build_checkpoint(str(current_config["mid_name"]), cp_pos)
			level_container.add_child(cp_node)
			segments.append({"node": cp_node, "dist": d1})

	var summit_pos := Vector3(_path_x(total_len), _path_y(total_len), -total_len)
	var summit_node := _build_summit(str(current_config["end_name"]), summit_pos, biome == "snow")
	level_container.add_child(summit_node)
	segments.append({"node": summit_node, "dist": float(total_len)})


func _build_stone_stairs(seg_root: Node3D, dir_vec: Vector3, seg_len: float, slope_pitch: float, yaw: float, top_mat: Material, deep_mat: Material) -> void:
	BRIDGE_STAIRS_BUILDER.build_detailed_stairs(seg_root, dir_vec, seg_len, slope_pitch, yaw, mat_trail_stone, mat_rock, mat_rock_dark)
	_add_mountain_shoulders(seg_root, seg_len, slope_pitch, yaw, top_mat, deep_mat)


func _build_khola_bridge(seg_root: Node3D, yaw: float, river_name: String) -> void:
	# True 3D mountain river (khola) with terraced canyon banks, wet boulders & animated ripples!
	var anim_meshes: Array[MeshInstance3D] = RIVER_BUILDER.build_3d_river(
		seg_root, yaw, 140.0, mat_water, mat_water_deep, mat_foam, mat_rock, mat_rock_dark
	)
	for m in anim_meshes:
		water_ribbons.append(m)

	# Authentic Nepali Jholunge Pool (Himalayan suspension bridge with towers, cables & prayer flags!)
	BRIDGE_STAIRS_BUILDER.build_suspension_bridge(
		seg_root, yaw, mat_plank, mat_trunk, mat_iron, mat_rock_dark, mat_temple_red, mat_temple_gold
	)

	var label := Label3D.new()
	label.text = river_name
	label.font_size = 46
	label.position = Vector3(0.0, 4.35, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.65, 0.92, 1.0)
	seg_root.add_child(label)


func _add_mountain_shoulders(parent: Node3D, seg_len: float, slope_pitch: float, yaw: float, top_mat: Material, deep_mat: Material) -> void:
	var left_upper := _make_mesh_box(Vector3(-7.6, -1.7, 0.0), Vector3(6.2, 1.5, seg_len + 0.6), Vector3(slope_pitch, yaw, 0.48), top_mat)
	var right_upper := _make_mesh_box(Vector3(7.6, -1.7, 0.0), Vector3(6.2, 1.5, seg_len + 0.6), Vector3(slope_pitch, yaw, -0.48), top_mat)
	parent.add_child(left_upper)
	parent.add_child(right_upper)

	var left_cliff := _make_mesh_box(Vector3(-12.2, -6.2, 0.0), Vector3(9.5, 6.5, seg_len + 0.9), Vector3(slope_pitch, yaw, 0.62), deep_mat)
	var right_cliff := _make_mesh_box(Vector3(12.2, -6.2, 0.0), Vector3(9.5, 6.5, seg_len + 0.9), Vector3(slope_pitch, yaw, -0.62), deep_mat)
	parent.add_child(left_cliff)
	parent.add_child(right_cliff)


func _make_flag_mesh(pos: Vector3, size: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = mat_selected_flag
	mi.mesh = quad
	mi.position = pos
	return mi


func _make_pine_tree(scale_factor: float, snowy: bool, seed_index: int = -1) -> Node3D:
	# Mix in Nepal's national tree (Laliguras / Rhododendron) on non-snowy hills!
	if not snowy:
		var rng := RandomNumberGenerator.new()
		rng.seed = current_level * 1000 + (seed_index if seed_index >= 0 else 0)
		if rng.randf() < 0.24:
			return TREE_BUILDER.make_rhododendron_tree(scale_factor * 0.92, mat_trunk, mat_leaf_1, mat_blossom)
	return TREE_BUILDER.make_pine_tree(scale_factor, snowy, mat_trunk, mat_leaf_1, mat_leaf_2, mat_leaf_3, mat_snow, use_ultra_props)


func _make_rock_cluster(size_factor: float, main_mat: Material, dark_mat: Material) -> Node3D:
	var cluster := Node3D.new()
	cluster.scale = Vector3(size_factor, size_factor, size_factor)

	var main_rock := MeshInstance3D.new()
	var s1 := SphereMesh.new()
	s1.radius = 0.85
	s1.height = 1.45
	s1.radial_segments = 6
	s1.rings = 3
	s1.material = main_mat
	main_rock.mesh = s1
	main_rock.rotation = Vector3(0.2, 0.5, 0.15)
	cluster.add_child(main_rock)

	var side_rock := MeshInstance3D.new()
	var s2 := SphereMesh.new()
	s2.radius = 0.52
	s2.height = 0.9
	s2.radial_segments = 6
	s2.rings = 3
	s2.material = dark_mat
	side_rock.mesh = s2
	side_rock.position = Vector3(0.55, -0.2, 0.25)
	side_rock.rotation = Vector3(-0.3, 0.9, 0.2)
	cluster.add_child(side_rock)

	return cluster


func _build_checkpoint(camp_name: String, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Checkpoint_%s" % camp_name
	root.position = pos

	var pad := _make_box_body(Vector3(0.0, -0.45, 0.0), Vector3(12.6, 0.9, 6.0), Vector3.ZERO, mat_trail_stone)
	root.add_child(pad)

	var pole_l := _make_mesh_box(Vector3(-3.0, 2.1, 0.0), Vector3(0.18, 4.2, 0.18), Vector3.ZERO, mat_pole)
	var pole_r := _make_mesh_box(Vector3(3.0, 2.1, 0.0), Vector3(0.18, 4.2, 0.18), Vector3.ZERO, mat_pole)
	root.add_child(pole_l)
	root.add_child(pole_r)

	var cp_rope := _make_mesh_box(Vector3(0.0, 3.92, 0.0), Vector3(6.0, 0.06, 0.06), Vector3.ZERO, mat_trunk)
	root.add_child(cp_rope)

	root.add_child(_make_flag_mesh(Vector3(-2.12, 3.35, 0.0), Vector2(1.65, 1.1)))

	var lantern := MeshInstance3D.new()
	var ls := SphereMesh.new()
	ls.radius = 0.28
	ls.height = 0.56
	ls.radial_segments = 8
	ls.rings = 4
	ls.material = mat_cp_inactive
	lantern.mesh = ls
	lantern.position = Vector3(3.0, 4.35, 0.0)
	root.add_child(lantern)
	checkpoint_lanterns[camp_name] = lantern

	var label := Label3D.new()
	label.text = camp_name.to_upper()
	label.font_size = 64
	label.position = Vector3(0.0, 4.4, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(label)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.2, 3.6, 3.4)
	col.shape = box
	col.position = Vector3(0.0, 1.8, 0.0)
	area.add_child(col)
	var spawn_pt: Vector3 = pos + Vector3(0.0, 1.3, 0.0)
	area.body_entered.connect(func(body: Node): _on_checkpoint_entered(body, camp_name, spawn_pt))
	root.add_child(area)

	return root


func _build_summit(end_name: String, pos: Vector3, snowy: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Summit_%s" % end_name
	root.position = pos

	var pad := _make_box_body(Vector3(0.0, -0.5, -3.5), Vector3(17.5, 1.0, 12.5), Vector3.ZERO, mat_snow if snowy else mat_trail_stone)
	root.add_child(pad)

	# Deep sloped rock/cliff skirt beneath Summit pad so it reads as a grounded mountain peak
	var summit_skirt := MeshInstance3D.new()
	var summit_skirt_cyl := CylinderMesh.new()
	summit_skirt_cyl.top_radius = 8.9
	summit_skirt_cyl.bottom_radius = 19.5
	summit_skirt_cyl.height = 22.0
	summit_skirt_cyl.radial_segments = 8
	summit_skirt_cyl.material = mat_rock_dark
	summit_skirt.mesh = summit_skirt_cyl
	summit_skirt.position = Vector3(0.0, -12.0, -3.5)
	summit_skirt.rotation.y = PI * 0.125
	root.add_child(summit_skirt)

	var pole := _make_mesh_box(Vector3(0.0, 2.9, -4.5), Vector3(0.24, 5.8, 0.24), Vector3.ZERO, mat_pole)
	root.add_child(pole)

	root.add_child(_make_flag_mesh(Vector3(1.25, 4.95, -4.5), Vector2(2.4, 1.6)))

	var cairn := _make_rock_cluster(1.15, mat_rock, mat_rock_dark)
	cairn.position = Vector3(-2.6, 0.35, -4.2)
	root.add_child(cairn)

	var label := Label3D.new()
	label.text = "%s!" % end_name.to_upper()
	label.font_size = 76
	label.position = Vector3(0.0, 6.4, -4.5)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.9, 0.3)
	root.add_child(label)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(11.0, 4.0, 7.8)
	col.shape = box
	col.position = Vector3(0.0, 2.0, -4.0)
	area.add_child(col)
	area.body_entered.connect(_on_summit_entered)
	root.add_child(area)

	return root


func spawn_confetti_burst(center_pos: Vector3) -> void:
	# Colorful paper/plastic party popper confetti bursts (GL Compatibility friendly!)
	var colors: Array[Color] = [
		Color(1.0, 0.22, 0.28),
		Color(1.0, 0.86, 0.16),
		Color(0.20, 0.82, 1.0),
		Color(0.25, 0.96, 0.45),
		Color(1.0, 0.45, 0.88),
	]
	for side in [-1.0, 1.0]:
		var particles := CPUParticles3D.new()
		particles.position = center_pos + Vector3(side * 1.8, 0.8, 0.0)
		particles.amount = 34
		particles.lifetime = 2.6
		particles.one_shot = true
		particles.explosiveness = 0.92
		particles.direction = Vector3(-side * 0.28, 1.0, 0.0).normalized()
		particles.spread = 38.0
		particles.initial_velocity_min = 6.5
		particles.initial_velocity_max = 11.5
		particles.gravity = Vector3(0.0, -7.8, 0.0)
		particles.angular_velocity_min = -260.0
		particles.angular_velocity_max = 260.0
		particles.scale_amount_min = 0.8
		particles.scale_amount_max = 1.4

		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[randi() % colors.size()]
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.35
		mat.vertex_color_use_as_albedo = true

		var grad := Gradient.new()
		grad.colors = PackedColorArray([colors[0], colors[1], colors[2], colors[3], colors[4]])
		particles.color_initial_ramp = _make_color_ramp(colors)

		var paper := BoxMesh.new()
		paper.size = Vector3(0.18, 0.03, 0.28)
		paper.material = mat
		particles.mesh = paper

		level_container.add_child(particles)
		particles.emitting = true


func _make_color_ramp(colors: Array[Color]) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray(colors)
	return g


func _on_checkpoint_entered(body: Node, camp_name: String, spawn_pos: Vector3) -> void:
	if body.name != "Player":
		return
	if activated_checkpoints.get(camp_name, false):
		return
	activated_checkpoints[camp_name] = true
	if checkpoint_lanterns.has(camp_name):
		var lantern: MeshInstance3D = checkpoint_lanterns[camp_name]
		var sm := lantern.mesh as SphereMesh
		if sm:
			sm.material = mat_cp_active
	checkpoint_reached.emit(camp_name, spawn_pos)


func _on_summit_entered(body: Node) -> void:
	if body.name != "Player" or summit_triggered:
		return
	summit_triggered = true
	summit_reached.emit()


func set_render_tier(tier: int, is_portrait: bool) -> void:
	var names: Array[String] = ["low", "med", "high", "ultra"]
	var t_name: String = names[clampi(tier, 0, 3)]
	var preset: Dictionary = GRAPHICS_PRESETS.get_preset(t_name, is_portrait)
	visible_far = float(preset["visible_far"])
	visible_near = float(preset["visible_near"])
	visible_side = float(preset["visible_side"])
	use_ultra_props = bool(preset["use_ultra_props"])
	_last_vis_dist = -999.0
	_last_vis_look_z = -999.0


func update_visibility(player_pos: Vector3, look_dir: Vector3 = Vector3(0.0, 0.0, -1.0), force: bool = false) -> void:
	var player_dist: float = max(0.0, -player_pos.z)
	var look_z: float = -look_dir.z
	if (not force) and abs(player_dist - _last_vis_dist) < 1.5 and abs(look_z - _last_vis_look_z) < 0.14:
		return
	_last_vis_dist = player_dist
	_last_vis_look_z = look_z

	var ahead_range: float
	var behind_range: float
	if look_z >= 0.25:
		ahead_range = visible_far
		behind_range = visible_near
	elif look_z <= -0.25:
		ahead_range = visible_near
		behind_range = visible_far
	else:
		ahead_range = visible_side
		behind_range = visible_side

	for entry in segments:
		var node: Node3D = entry["node"]
		if not is_instance_valid(node):
			continue
		var d: float = entry["dist"]
		var in_range: bool = (d >= player_dist - behind_range) and (d <= player_dist + ahead_range)
		node.visible = in_range


func reset_progress() -> void:
	activated_checkpoints.clear()
	summit_triggered = false
	_last_vis_dist = -999.0
	_last_vis_look_z = -999.0
	for camp_name in checkpoint_lanterns.keys():
		var lantern: MeshInstance3D = checkpoint_lanterns[camp_name]
		if is_instance_valid(lantern):
			var sm := lantern.mesh as SphereMesh
			if sm:
				sm.material = mat_cp_inactive


func _make_box_body(pos: Vector3, size: Vector3, rot: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation = rot

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mesh.mesh = bm
	body.add_child(mesh)

	return body


func _make_mesh_box(pos: Vector3, size: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.position = pos
	mesh.rotation = rot
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mesh.mesh = bm
	return mesh
