extends Node3D

signal checkpoint_reached(meters: int, spawn_pos: Vector3)
signal summit_reached

const TOTAL_LENGTH: int = 300
const SEGMENT_LENGTH: float = 5.0
const CHECKPOINT_INTERVAL: int = 50
const PATH_WIDTH: float = 6.5
const VISIBLE_BEHIND: float = 28.0
const VISIBLE_AHEAD: float = 78.0

var segments: Array[Dictionary] = []
var activated_checkpoints: Dictionary = {}
var checkpoint_flags: Dictionary = {}
var summit_triggered: bool = false

# Shared lightweight materials
var mat_trail: StandardMaterial3D
var mat_grass: StandardMaterial3D
var mat_rock: StandardMaterial3D
var mat_snow: StandardMaterial3D
var mat_trunk: StandardMaterial3D
var mat_leaf: StandardMaterial3D
var mat_hazard: StandardMaterial3D
var mat_log: StandardMaterial3D
var mat_cp_inactive: StandardMaterial3D
var mat_cp_active: StandardMaterial3D
var mat_gold: StandardMaterial3D
var mat_pole: StandardMaterial3D


func _ready() -> void:
	_create_materials()
	_build_hill()


func _create_materials() -> void:
	mat_trail = StandardMaterial3D.new()
	mat_trail.albedo_color = Color(0.56, 0.44, 0.30)

	mat_grass = StandardMaterial3D.new()
	mat_grass.albedo_color = Color(0.28, 0.58, 0.30)

	mat_rock = StandardMaterial3D.new()
	mat_rock.albedo_color = Color(0.46, 0.47, 0.50)

	mat_snow = StandardMaterial3D.new()
	mat_snow.albedo_color = Color(0.92, 0.95, 0.98)

	mat_trunk = StandardMaterial3D.new()
	mat_trunk.albedo_color = Color(0.40, 0.25, 0.14)

	mat_leaf = StandardMaterial3D.new()
	mat_leaf.albedo_color = Color(0.18, 0.42, 0.22)

	mat_hazard = StandardMaterial3D.new()
	mat_hazard.albedo_color = Color(0.78, 0.22, 0.18)

	mat_log = StandardMaterial3D.new()
	mat_log.albedo_color = Color(0.52, 0.28, 0.12)

	mat_cp_inactive = StandardMaterial3D.new()
	mat_cp_inactive.albedo_color = Color(0.95, 0.45, 0.15)

	mat_cp_active = StandardMaterial3D.new()
	mat_cp_active.albedo_color = Color(0.18, 0.88, 0.36)

	mat_gold = StandardMaterial3D.new()
	mat_gold.albedo_color = Color(0.98, 0.82, 0.18)

	mat_pole = StandardMaterial3D.new()
	mat_pole.albedo_color = Color(0.85, 0.87, 0.90)


func _path_x(dist: float) -> float:
	# Gentle winding mountain switchbacks
	return sin(dist * 0.045) * 4.5 + sin(dist * 0.11) * 1.4


func _path_y(dist: float) -> float:
	# Steady climb with slight natural undulation (~0.18m rise per meter -> ~54m peak)
	if dist <= 0.0:
		return 0.0
	return dist * 0.18 + sin(dist * 0.08) * 0.45


func get_start_position() -> Vector3:
	return Vector3(0.0, 1.2, 2.5)


func _build_hill() -> void:
	# Start base camp platform
	var start_node := _make_box_body(
		Vector3(0.0, -0.5, 2.0),
		Vector3(10.0, 1.0, 10.0),
		Vector3.ZERO,
		mat_grass
	)
	start_node.name = "StartCamp"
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
		var seg_len: float = dir_vec.length() + 0.6
		var horiz_len: float = Vector2(dir_vec.x, dir_vec.z).length()
		var yaw: float = atan2(-dir_vec.x, -dir_vec.z)
		var slope_pitch: float = atan2(dir_vec.y, horiz_len)

		# Use grass/rock/snow based on altitude/distance
		var side_mat: Material = mat_grass
		var trail_mat: Material = mat_trail
		if dm >= 200.0:
			side_mat = mat_snow
			trail_mat = mat_rock
		elif dm >= 100.0:
			side_mat = mat_rock
			trail_mat = mat_trail

		# Checkpoint flat landing at every 50m
		var is_cp: bool = (int(d1) % CHECKPOINT_INTERVAL == 0) and (int(d1) < TOTAL_LENGTH)
		var is_gap: bool = (not is_cp) and (i >= 6) and (i % 13 == 0) and (d1 < TOTAL_LENGTH - 10)

		if is_gap:
			# Small stepping stone parkour gap inside the hill
			var stone_left := _make_box_body(Vector3(-0.9, -0.35, 0.9), Vector3(2.4, 0.7, 2.2), Vector3(0.0, yaw, 0.0), mat_rock)
			var stone_right := _make_box_body(Vector3(0.9, 0.05, -0.9), Vector3(2.4, 0.7, 2.2), Vector3(0.0, yaw, 0.0), mat_rock)
			seg_root.add_child(stone_left)
			seg_root.add_child(stone_right)
		else:
			var rot := Vector3(slope_pitch, yaw, 0.0)
			# Center walkable trail
			var trail := _make_box_body(Vector3(0.0, -0.45, 0.0), Vector3(PATH_WIDTH, 0.9, seg_len), rot, trail_mat)
			seg_root.add_child(trail)

			# Left & right sloping mountain shoulders (low-poly visual hillside)
			var left_slope := _make_mesh_box(Vector3(-5.2, -1.6, 0.0), Vector3(5.5, 1.4, seg_len + 0.5), Vector3(slope_pitch, yaw, 0.42), side_mat)
			var right_slope := _make_mesh_box(Vector3(5.2, -1.6, 0.0), Vector3(5.5, 1.4, seg_len + 0.5), Vector3(slope_pitch, yaw, -0.42), side_mat)
			seg_root.add_child(left_slope)
			seg_root.add_child(right_slope)

		# Decorative low-poly tree or rock on the sides
		if i % 2 == 0 and not is_gap:
			var side_sign: float = -1.0 if (i % 4 == 0) else 1.0
			var prop_x: float = side_sign * (PATH_WIDTH * 0.5 + 1.5)
			if dm < 180.0:
				var tree := _make_tree()
				tree.position = Vector3(prop_x, -0.2, 0.0)
				seg_root.add_child(tree)
			else:
				var boulder := _make_mesh_box(Vector3(prop_x, 0.2, 0.0), Vector3(1.2, 1.0, 1.2), Vector3(0.2, 0.5, 0.1), mat_rock)
				seg_root.add_child(boulder)

		# Add obstacles along the path (avoid start and checkpoint landings)
		if (not is_cp) and (not is_gap) and (dm >= 15.0) and (dm < TOTAL_LENGTH - 12.0):
			var prev_dist: int = int(d0)
			var near_cp: bool = (prev_dist % CHECKPOINT_INTERVAL == 0) or (int(d1) % CHECKPOINT_INTERVAL == 0)
			if not near_cp and (i % 4 == 2):
				var obs_script = load("res://scripts/obstacle.gd")
				var obs := Node3D.new()
				obs.set_script(obs_script)
				obs.position = Vector3(0.0, 0.0, 0.0)
				if (i / 4) % 2 == 0:
					obs.setup_slider(0.75, mat_hazard, 2.0 + dm * 0.004, 2.4, float(i))
				else:
					obs.setup_spinner(PATH_WIDTH - 0.6, mat_log, 1.65 + dm * 0.003, float(i))
				seg_root.add_child(obs)

		add_child(seg_root)
		segments.append({"node": seg_root, "dist": dm})

		# Checkpoint every 50m
		if is_cp:
			var cp_meters: int = int(d1)
			var cp_pos := Vector3(_path_x(d1), _path_y(d1), -d1)
			var cp_node := _build_checkpoint(cp_meters, cp_pos)
			add_child(cp_node)
			segments.append({"node": cp_node, "dist": d1})

	# Summit platform at 300m
	var summit_pos := Vector3(_path_x(TOTAL_LENGTH), _path_y(TOTAL_LENGTH), -TOTAL_LENGTH)
	var summit_node := _build_summit(summit_pos)
	add_child(summit_node)
	segments.append({"node": summit_node, "dist": float(TOTAL_LENGTH)})


func _build_checkpoint(meters: int, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Checkpoint_%dm" % meters
	root.position = pos

	# Slightly wider flat rest pad
	var pad := _make_box_body(Vector3(0.0, -0.45, 0.0), Vector3(8.0, 0.9, 5.0), Vector3.ZERO, mat_rock)
	root.add_child(pad)

	# Flag pole
	var pole := _make_mesh_box(Vector3(-2.6, 1.8, 0.0), Vector3(0.18, 3.6, 0.18), Vector3.ZERO, mat_pole)
	root.add_child(pole)

	var flag := _make_mesh_box(Vector3(-1.85, 3.1, 0.0), Vector3(1.5, 0.85, 0.12), Vector3.ZERO, mat_cp_inactive)
	root.add_child(flag)
	checkpoint_flags[meters] = flag

	# Small arch sign post on right side
	var post_r := _make_mesh_box(Vector3(2.6, 1.2, 0.0), Vector3(0.18, 2.4, 0.18), Vector3.ZERO, mat_pole)
	root.add_child(post_r)

	# Label3D showing distance
	var label := Label3D.new()
	label.text = "%dm" % meters
	label.font_size = 64
	label.position = Vector3(0.0, 3.8, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1, 1, 1)
	root.add_child(label)

	# Trigger Area3D
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7.6, 3.5, 3.0)
	col.shape = box
	col.position = Vector3(0.0, 1.75, 0.0)
	area.add_child(col)
	var spawn_pt: Vector3 = pos + Vector3(0.0, 1.3, 0.0)
	area.body_entered.connect(func(body: Node): _on_checkpoint_entered(body, meters, spawn_pt))
	root.add_child(area)

	return root


func _build_summit(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Summit_300m"
	root.position = pos

	var pad := _make_box_body(Vector3(0.0, -0.5, -3.5), Vector3(12.0, 1.0, 10.0), Vector3.ZERO, mat_snow)
	root.add_child(pad)

	var pole := _make_mesh_box(Vector3(0.0, 2.6, -4.5), Vector3(0.24, 5.2, 0.24), Vector3.ZERO, mat_pole)
	root.add_child(pole)

	var flag := _make_mesh_box(Vector3(1.1, 4.6, -4.5), Vector3(2.2, 1.1, 0.14), Vector3.ZERO, mat_gold)
	root.add_child(flag)

	var label := Label3D.new()
	label.text = "SUMMIT! 300m"
	label.font_size = 76
	label.position = Vector3(0.0, 6.0, -4.5)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.9, 0.3)
	root.add_child(label)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10.0, 4.0, 7.0)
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
	if checkpoint_flags.has(meters):
		var flag_mesh: MeshInstance3D = checkpoint_flags[meters]
		var bm := flag_mesh.mesh as BoxMesh
		if bm:
			bm.material = mat_cp_active
	checkpoint_reached.emit(meters, spawn_pos)


func _on_summit_entered(body: Node) -> void:
	if body.name != "Player" or summit_triggered:
		return
	summit_triggered = true
	summit_reached.emit()


func update_visibility(player_pos: Vector3) -> void:
	var player_dist: float = max(0.0, -player_pos.z)
	for entry in segments:
		var node: Node3D = entry["node"]
		var d: float = entry["dist"]
		var in_range: bool = (d >= player_dist - VISIBLE_BEHIND) and (d <= player_dist + VISIBLE_AHEAD)
		node.visible = in_range


func reset_progress() -> void:
	activated_checkpoints.clear()
	summit_triggered = false
	for meters in checkpoint_flags.keys():
		var flag_mesh: MeshInstance3D = checkpoint_flags[meters]
		var bm := flag_mesh.mesh as BoxMesh
		if bm:
			bm.material = mat_cp_inactive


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


func _make_tree() -> Node3D:
	var tree := Node3D.new()
	var trunk := _make_mesh_box(Vector3(0.0, 0.9, 0.0), Vector3(0.38, 1.8, 0.38), Vector3.ZERO, mat_trunk)
	var leaves_1 := _make_mesh_box(Vector3(0.0, 2.0, 0.0), Vector3(1.6, 0.9, 1.6), Vector3(0.0, 0.4, 0.0), mat_leaf)
	var leaves_2 := _make_mesh_box(Vector3(0.0, 2.7, 0.0), Vector3(1.1, 0.8, 1.1), Vector3(0.0, 0.9, 0.0), mat_leaf)
	tree.add_child(trunk)
	tree.add_child(leaves_1)
	tree.add_child(leaves_2)
	return tree
