extends Node3D

signal checkpoint_reached(meters: int, spawn_pos: Vector3)
signal summit_reached

const TOTAL_LENGTH: int = 300
const SEGMENT_LENGTH: float = 5.0
const CHECKPOINT_INTERVAL: int = 50
const PATH_WIDTH: float = 6.5
const VISIBLE_NEAR: float = 20.0
const VISIBLE_FAR: float = 88.0
const VISIBLE_SIDE: float = 48.0

const CAMP_NAMES: Dictionary = {
	0: "Pokhara",
	50: "Nayapul",
	100: "Ulleri",
	150: "Ghorepani",
	200: "Tadapani",
	250: "Deurali",
	300: "Poon Hill",
}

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
var mat_foam: StandardMaterial3D
var mat_selected_flag: StandardMaterial3D


static func get_camp_name(meters: int) -> String:
	return str(CAMP_NAMES.get(meters, "Camp"))


func _ready() -> void:
	_create_materials()
	set_selected_flag(selected_flag_id)
	_build_himalayan_backdrop()
	_build_hill()


func _process(delta: float) -> void:
	water_time += delta
	# Subtle river flow shimmer on visible khola foam streaks
	var flow_x: float = fmod(water_time * 3.2, 6.0) - 3.0
	for streak in water_ribbons:
		if streak.is_visible_in_tree():
			streak.position.x = flow_x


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

	mat_water = _make_mat(Color(0.16, 0.54, 0.86, 0.86), 0.18, 0.08)
	mat_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_foam = _make_mat(Color(0.86, 0.96, 1.0, 0.72), 0.35)
	mat_foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Shared Asian country flag material (updated live from Base Camp Store!)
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


func _path_x(dist: float) -> float:
	return sin(dist * 0.042) * 5.8 + sin(dist * 0.095) * 1.8


func _path_y(dist: float) -> float:
	if dist <= 0.0:
		return 0.0
	var base: float = dist * 0.21
	var ridge_1: float = smoothstep(15.0, 50.0, dist) * 3.2
	var ridge_2: float = smoothstep(65.0, 100.0, dist) * 4.5
	var ridge_3: float = smoothstep(120.0, 150.0, dist) * 4.2
	var ridge_4: float = smoothstep(170.0, 200.0, dist) * 5.0
	var ridge_5: float = smoothstep(225.0, 295.0, dist) * 8.5
	var wave: float = sin(dist * 0.075) * 0.65
	return base + ridge_1 + ridge_2 + ridge_3 + ridge_4 + ridge_5 + wave


func get_start_position() -> Vector3:
	return Vector3(0.0, 1.2, 2.5)


func _build_himalayan_backdrop() -> void:
	var backdrop := Node3D.new()
	backdrop.name = "MountainBackdrop"
	add_child(backdrop)

	var peaks: Array[Dictionary] = [
		{"pos": Vector3(-75, -18, -140), "r": 58.0, "h": 115.0},
		{"pos": Vector3(82, -16, -165), "r": 64.0, "h": 128.0},
		{"pos": Vector3(-110, -10, -245), "r": 74.0, "h": 152.0},
		{"pos": Vector3(95, -8, -260), "r": 70.0, "h": 148.0},
		{"pos": Vector3(-42, 0, -355), "r": 80.0, "h": 175.0},
		{"pos": Vector3(48, 2, -370), "r": 84.0, "h": 182.0},
		{"pos": Vector3(0, 8, -420), "r": 95.0, "h": 215.0},
		{"pos": Vector3(-135, -12, -340), "r": 78.0, "h": 165.0},
		{"pos": Vector3(140, -10, -350), "r": 82.0, "h": 170.0},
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

		backdrop.add_child(peak_root)


func _build_hill() -> void:
	# Start base camp: Pokhara
	var start_node := _make_box_body(
		Vector3(0.0, -0.5, 2.0),
		Vector3(10.5, 1.0, 10.5),
		Vector3.ZERO,
		mat_grass
	)
	start_node.name = "Start_Pokhara"
	var base_boulder := _make_rock_cluster(1.05, mat_rock, mat_rock_dark)
	base_boulder.position = Vector3(-4.2, 0.35, 3.8)
	start_node.add_child(base_boulder)
	var base_tree := _make_pine_tree(1.15, false)
	base_tree.position = Vector3(4.1, 0.45, 3.2)
	start_node.add_child(base_tree)

	# Starting flag showing selected Asian country
	var start_pole := _make_mesh_box(Vector3(-3.8, 2.2, -1.6), Vector3(0.16, 4.4, 0.16), Vector3.ZERO, mat_pole)
	start_node.add_child(start_pole)
	var start_flag := _make_flag_mesh(Vector3(-3.0, 3.65, -1.6), Vector2(1.55, 1.05))
	start_node.add_child(start_flag)

	var start_sign := Label3D.new()
	start_sign.text = "POKHARA"
	start_sign.font_size = 56
	start_sign.position = Vector3(0.0, 3.8, -2.5)
	start_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	start_node.add_child(start_sign)

	add_child(start_node)
	segments.append({"node": start_node, "dist": 0.0})

	var num_segments: int = int(TOTAL_LENGTH / SEGMENT_LENGTH)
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
		var is_steep: bool = dir_vec.y >= 1.45

		var side_mat: Material = mat_grass
		var slope_deep_mat: Material = mat_grass_dark
		var trail_mat: Material = mat_trail
		if dm >= 200.0:
			side_mat = mat_snow
			slope_deep_mat = mat_rock_dark
			trail_mat = mat_rock
		elif dm >= 100.0:
			side_mat = mat_rock
			slope_deep_mat = mat_rock_dark
			trail_mat = mat_trail_stone

		var is_cp: bool = (int(d1) % CHECKPOINT_INTERVAL == 0) and (int(d1) < TOTAL_LENGTH)
		var is_river: bool = (i == 7) or (i == 36)
		var is_gap: bool = (not is_cp) and (not is_river) and (i >= 11) and (i % 15 == 0) and (d1 < TOTAL_LENGTH - 12)
		# Iconic stone stairs around Ulleri (70–125m) and other steep ukalos
		var is_stairs: bool = (not is_cp) and (not is_river) and (not is_gap) and (is_steep or (dm >= 70.0 and dm <= 125.0)) and (i % 2 == 1)

		if is_river:
			_build_khola_bridge(seg_root, yaw, "Modi Khola" if i == 7 else "Kimrong Khola")
		elif is_gap:
			var stone_left := _make_box_body(Vector3(-0.9, -0.35, 1.0), Vector3(2.5, 0.75, 2.2), Vector3(0.0, yaw, 0.0), mat_rock)
			var stone_right := _make_box_body(Vector3(0.9, 0.15, -1.0), Vector3(2.5, 0.75, 2.2), Vector3(0.0, yaw, 0.0), mat_rock_dark)
			seg_root.add_child(stone_left)
			seg_root.add_child(stone_right)
		elif is_stairs:
			_build_stone_stairs(seg_root, dir_vec, seg_len, slope_pitch, yaw, side_mat, slope_deep_mat)
		else:
			var rot := Vector3(slope_pitch, yaw, 0.0)
			var trail := _make_box_body(Vector3(0.0, -0.45, 0.0), Vector3(PATH_WIDTH, 0.9, seg_len), rot, trail_mat)
			seg_root.add_child(trail)
			_add_mountain_shoulders(seg_root, seg_len, slope_pitch, yaw, side_mat, slope_deep_mat)

		# Pine trees & boulders on ridge sides
		if not is_gap and not is_river:
			var side_sign: float = -1.0 if (i % 2 == 0) else 1.0
			var prop_x: float = side_sign * (PATH_WIDTH * 0.5 + 1.9 + float(i % 3) * 0.45)
			if dm < 195.0:
				var tree_scale: float = 0.85 + float(i % 4) * 0.14
				var snowy: bool = dm >= 145.0
				var tree := _make_pine_tree(tree_scale, snowy)
				tree.position = Vector3(prop_x, -0.35, 0.0)
				tree.rotation.y = float(i) * 1.1
				seg_root.add_child(tree)
			if i % 2 == 1:
				var opp_x: float = -side_sign * (PATH_WIDTH * 0.5 + 1.7)
				var rock_cluster := _make_rock_cluster(0.75 + float(i % 3) * 0.18, mat_rock, mat_rock_dark)
				rock_cluster.position = Vector3(opp_x, 0.05, 0.0)
				rock_cluster.rotation.y = float(i) * 0.8
				seg_root.add_child(rock_cluster)

		# 3 Obstacle types cycling along the trail
		if (not is_cp) and (not is_river) and (not is_gap) and (not is_stairs) and (dm >= 15.0) and (dm < TOTAL_LENGTH - 12.0):
			var prev_dist: int = int(d0)
			var near_cp: bool = (prev_dist % CHECKPOINT_INTERVAL == 0) or (int(d1) % CHECKPOINT_INTERVAL == 0)
			if not near_cp and (i % 4 == 2):
				var obs_script = load("res://scripts/obstacle.gd")
				var obs := Node3D.new()
				obs.set_script(obs_script)
				obs.position = Vector3(0.0, 0.0, 0.0)
				var obs_kind: int = (i / 4) % 3
				if obs_kind == 0:
					obs.setup_slider(0.78, mat_rock, mat_rock_dark, 2.0 + dm * 0.004, 2.4, float(i))
				elif obs_kind == 1:
					obs.setup_spinner(PATH_WIDTH - 0.5, mat_trunk, mat_wood_cap, mat_iron, 1.6 + dm * 0.003, float(i))
				else:
					obs.setup_pendulum(PATH_WIDTH + 0.8, mat_plank, mat_rock_dark, mat_iron, 1.85 + dm * 0.003, float(i))
				seg_root.add_child(obs)

		add_child(seg_root)
		segments.append({"node": seg_root, "dist": dm})

		if is_cp:
			var cp_meters: int = int(d1)
			var cp_pos := Vector3(_path_x(d1), _path_y(d1), -d1)
			var cp_node := _build_checkpoint(cp_meters, cp_pos)
			add_child(cp_node)
			segments.append({"node": cp_node, "dist": d1})

	var summit_pos := Vector3(_path_x(TOTAL_LENGTH), _path_y(TOTAL_LENGTH), -TOTAL_LENGTH)
	var summit_node := _build_summit(summit_pos)
	add_child(summit_node)
	segments.append({"node": summit_node, "dist": float(TOTAL_LENGTH)})


func _build_stone_stairs(seg_root: Node3D, dir_vec: Vector3, seg_len: float, slope_pitch: float, yaw: float, top_mat: Material, deep_mat: Material) -> void:
	var rot := Vector3(slope_pitch, yaw, 0.0)
	var base_ramp := _make_box_body(Vector3(0.0, -0.78, 0.0), Vector3(PATH_WIDTH + 0.4, 0.9, seg_len), rot, mat_rock_dark)
	seg_root.add_child(base_ramp)

	# Upgraded Nepali stone steps with neat stone side curbs
	var num_steps: int = 6
	for s in range(num_steps):
		var t: float = (float(s) + 0.5) / float(num_steps) - 0.5
		var step_pos: Vector3 = dir_vec * t + Vector3(0.0, -0.18, 0.0)
		var step_mat: Material = mat_trail_stone if (s % 2 == 0) else mat_rock
		var step_body := _make_box_body(
			step_pos,
			Vector3(PATH_WIDTH * 0.88, 0.40, (seg_len / num_steps) + 0.18),
			Vector3(0.0, yaw, 0.0),
			step_mat
		)
		seg_root.add_child(step_body)

	# Low stacked stone side curbs hugging both sides of the staircase
	for side in [-1.0, 1.0]:
		var curb := _make_box_body(
			Vector3(side * (PATH_WIDTH * 0.48), 0.15, 0.0),
			Vector3(0.45, 0.72, seg_len),
			rot,
			mat_rock_dark
		)
		seg_root.add_child(curb)

	_add_mountain_shoulders(seg_root, seg_len, slope_pitch, yaw, top_mat, deep_mat)


func _build_khola_bridge(seg_root: Node3D, yaw: float, river_name: String) -> void:
	# Wide mountain river (khola) flowing beneath the wooden bridge
	var water := _make_mesh_box(Vector3(0.0, -1.65, 0.0), Vector3(44.0, 0.25, 7.6), Vector3(0.0, yaw, 0.0), mat_water)
	seg_root.add_child(water)

	# Dark rocky riverbed beneath water
	var riverbed := _make_mesh_box(Vector3(0.0, -2.1, 0.0), Vector3(44.0, 0.5, 8.2), Vector3(0.0, yaw, 0.0), mat_rock_dark)
	seg_root.add_child(riverbed)

	# Animated shimmering white water foam streaks
	for f in [-1.8, 0.4, 2.0]:
		var foam := _make_mesh_box(Vector3(0.0, -1.48, f), Vector3(3.4, 0.05, 0.32), Vector3(0.0, yaw, 0.0), mat_foam)
		seg_root.add_child(foam)
		water_ribbons.append(foam)

	# River bank boulders on both ends
	for side in [-1.0, 1.0]:
		var bank := _make_rock_cluster(1.05, mat_rock, mat_rock_dark)
		bank.position = Vector3(side * 4.5, -1.1, 1.2)
		seg_root.add_child(bank)

	# Sturdy wooden plank bridge with solid deck collision
	var deck_col := StaticBody3D.new()
	deck_col.rotation.y = yaw
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.6, 0.36, 7.2)
	col.shape = box
	col.position = Vector3(0.0, -0.18, 0.0)
	deck_col.add_child(col)
	seg_root.add_child(deck_col)

	# Individual wooden planks for realistic look
	for p in range(9):
		var pz: float = -2.8 + float(p) * 0.7
		var plank := _make_mesh_box(Vector3(0.0, -0.12, pz), Vector3(4.5, 0.22, 0.56), Vector3(0.0, yaw, 0.0), mat_plank)
		seg_root.add_child(plank)

	# Bridge side posts & handrails
	for side in [-1.0, 1.0]:
		var rail := _make_mesh_box(Vector3(side * 2.18, 0.95, 0.0), Vector3(0.14, 0.14, 7.0), Vector3(0.0, yaw, 0.0), mat_trunk)
		seg_root.add_child(rail)
		for pz in [-2.6, 0.0, 2.6]:
			var post := _make_mesh_box(Vector3(side * 2.18, 0.48, pz), Vector3(0.18, 1.15, 0.18), Vector3(0.0, yaw, 0.0), mat_trunk)
			seg_root.add_child(post)

	var label := Label3D.new()
	label.text = river_name
	label.font_size = 44
	label.position = Vector3(0.0, 2.35, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.65, 0.90, 1.0)
	seg_root.add_child(label)


func _add_mountain_shoulders(parent: Node3D, seg_len: float, slope_pitch: float, yaw: float, top_mat: Material, deep_mat: Material) -> void:
	var left_upper := _make_mesh_box(Vector3(-5.6, -1.7, 0.0), Vector3(6.2, 1.5, seg_len + 0.6), Vector3(slope_pitch, yaw, 0.48), top_mat)
	var right_upper := _make_mesh_box(Vector3(5.6, -1.7, 0.0), Vector3(6.2, 1.5, seg_len + 0.6), Vector3(slope_pitch, yaw, -0.48), top_mat)
	parent.add_child(left_upper)
	parent.add_child(right_upper)

	var left_cliff := _make_mesh_box(Vector3(-10.2, -6.2, 0.0), Vector3(9.5, 6.5, seg_len + 0.9), Vector3(slope_pitch, yaw, 0.62), deep_mat)
	var right_cliff := _make_mesh_box(Vector3(10.2, -6.2, 0.0), Vector3(9.5, 6.5, seg_len + 0.9), Vector3(slope_pitch, yaw, -0.62), deep_mat)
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


func _make_pine_tree(scale_factor: float, snowy: bool) -> Node3D:
	var tree := Node3D.new()
	tree.scale = Vector3(scale_factor, scale_factor, scale_factor)

	var trunk := MeshInstance3D.new()
	var t_cyl := CylinderMesh.new()
	t_cyl.top_radius = 0.14
	t_cyl.bottom_radius = 0.24
	t_cyl.height = 1.9
	t_cyl.radial_segments = 7
	t_cyl.material = mat_trunk
	trunk.mesh = t_cyl
	trunk.position = Vector3(0.0, 0.95, 0.0)
	tree.add_child(trunk)

	var tiers: Array[Dictionary] = [
		{"y": 1.85, "r": 1.35, "h": 1.45, "rot": 0.0, "mat": mat_leaf_1},
		{"y": 2.75, "r": 1.05, "h": 1.35, "rot": 0.52, "mat": mat_leaf_2},
		{"y": 3.55, "r": 0.72, "h": 1.25, "rot": 1.05, "mat": mat_snow if snowy else mat_leaf_3},
	]
	for t in tiers:
		var cone := MeshInstance3D.new()
		var c_mesh := CylinderMesh.new()
		c_mesh.top_radius = 0.02
		c_mesh.bottom_radius = t["r"]
		c_mesh.height = t["h"]
		c_mesh.radial_segments = 7
		c_mesh.material = t["mat"]
		cone.mesh = c_mesh
		cone.position = Vector3(0.0, t["y"], 0.0)
		cone.rotation.y = t["rot"]
		tree.add_child(cone)

	return tree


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


func _build_checkpoint(meters: int, pos: Vector3) -> Node3D:
	var camp_name: String = get_camp_name(meters)
	var root := Node3D.new()
	root.name = "Checkpoint_%s" % camp_name
	root.position = pos

	var pad := _make_box_body(Vector3(0.0, -0.45, 0.0), Vector3(8.6, 0.9, 5.6), Vector3.ZERO, mat_trail_stone)
	root.add_child(pad)

	var pole_l := _make_mesh_box(Vector3(-3.0, 2.1, 0.0), Vector3(0.18, 4.2, 0.18), Vector3.ZERO, mat_pole)
	var pole_r := _make_mesh_box(Vector3(3.0, 2.1, 0.0), Vector3(0.18, 4.2, 0.18), Vector3.ZERO, mat_pole)
	root.add_child(pole_l)
	root.add_child(pole_r)

	# Player's chosen Asian country flag on the left camp pole
	var flag := _make_flag_mesh(Vector3(-2.12, 3.35, 0.0), Vector2(1.65, 1.1))
	root.add_child(flag)

	# Glowing camp status lantern on right pole (orange -> emerald green when reached)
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
	checkpoint_lanterns[meters] = lantern

	var label := Label3D.new()
	label.text = camp_name.to_upper()
	label.font_size = 64
	label.position = Vector3(0.0, 4.4, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1, 1, 1)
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
	area.body_entered.connect(func(body: Node): _on_checkpoint_entered(body, meters, spawn_pt))
	root.add_child(area)

	return root


func _build_summit(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Summit_PoonHill"
	root.position = pos

	var pad := _make_box_body(Vector3(0.0, -0.5, -3.5), Vector3(13.5, 1.0, 11.5), Vector3.ZERO, mat_snow)
	root.add_child(pad)

	var pole := _make_mesh_box(Vector3(0.0, 2.9, -4.5), Vector3(0.24, 5.8, 0.24), Vector3.ZERO, mat_pole)
	root.add_child(pole)

	# Large proud summit flag of the player's chosen Asian country!
	var flag := _make_flag_mesh(Vector3(1.25, 4.95, -4.5), Vector2(2.4, 1.6))
	root.add_child(flag)

	var cairn := _make_rock_cluster(1.15, mat_rock, mat_rock_dark)
	cairn.position = Vector3(-2.6, 0.35, -4.2)
	root.add_child(cairn)

	var label := Label3D.new()
	label.text = "POON HILL SUMMIT"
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


func _on_checkpoint_entered(body: Node, meters: int, spawn_pos: Vector3) -> void:
	if body.name != "Player":
		return
	if activated_checkpoints.get(meters, false):
		return
	activated_checkpoints[meters] = true
	if checkpoint_lanterns.has(meters):
		var lantern: MeshInstance3D = checkpoint_lanterns[meters]
		var sm := lantern.mesh as SphereMesh
		if sm:
			sm.material = mat_cp_active
	checkpoint_reached.emit(meters, spawn_pos)


func _on_summit_entered(body: Node) -> void:
	if body.name != "Player" or summit_triggered:
		return
	summit_triggered = true
	summit_reached.emit()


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
		ahead_range = VISIBLE_FAR
		behind_range = VISIBLE_NEAR
	elif look_z <= -0.25:
		ahead_range = VISIBLE_NEAR
		behind_range = VISIBLE_FAR
	else:
		ahead_range = VISIBLE_SIDE
		behind_range = VISIBLE_SIDE

	for entry in segments:
		var node: Node3D = entry["node"]
		var d: float = entry["dist"]
		var in_range: bool = (d >= player_dist - behind_range) and (d <= player_dist + ahead_range)
		node.visible = in_range


func reset_progress() -> void:
	activated_checkpoints.clear()
	summit_triggered = false
	_last_vis_dist = -999.0
	_last_vis_look_z = -999.0
	for meters in checkpoint_lanterns.keys():
		var lantern: MeshInstance3D = checkpoint_lanterns[meters]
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
