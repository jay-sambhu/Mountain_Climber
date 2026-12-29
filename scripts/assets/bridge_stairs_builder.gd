class_name BridgeStairsBuilder
extends RefCounted

const BRIDGE_HALF_SPAN: float = 4.15
const BRIDGE_DECK_WIDTH: float = 5.2
const BRIDGE_CABLE_X: float = 2.62
const BRIDGE_RAIL_X: float = 2.52
const BRIDGE_TOWER_TOP_Y: float = 4.25
const BRIDGE_CABLE_MID_Y: float = 1.48

const STAIR_PATH_WIDTH: float = 10.5


static func build_suspension_bridge(
	seg_root: Node3D,
	yaw: float,
	mat_plank: Material,
	mat_wood: Material,
	mat_iron: Material,
	mat_rock_dark: Material,
	mat_flag_a: Material,
	mat_flag_b: Material
) -> void:
	# Authentic Nepali Jholunge Pool (Himalayan suspension bridge)
	var pivot := Node3D.new()
	pivot.name = "JholungePool"
	pivot.rotation.y = yaw
	seg_root.add_child(pivot)

	# 1. Stone abutments & cable anchor blocks on both banks
	for end_sign in [-1.0, 1.0]:
		var bank_z: float = end_sign * BRIDGE_HALF_SPAN
		var abutment := _make_box_body(
			Vector3(0.0, -0.95, bank_z),
			Vector3(6.6, 1.8, 1.55),
			Vector3.ZERO,
			mat_rock_dark
		)
		pivot.add_child(abutment)

		# Stepped stone wing buttresses flanking each bank
		for side in [-1.0, 1.0]:
			var wing := _make_mesh_box(
				Vector3(side * 3.18, -0.58, bank_z + end_sign * 0.25),
				Vector3(0.95, 1.35, 1.8),
				Vector3.ZERO,
				mat_rock_dark
			)
			pivot.add_child(wing)

			# Heavy masonry deadman anchor block for backstay cables (outside trail half-width |x| >= 3.45m)
			var anchor_block := _make_mesh_box(
				Vector3(side * 3.95, -0.22, bank_z + end_sign * 1.15),
				Vector3(0.95, 0.72, 0.95),
				Vector3.ZERO,
				mat_rock_dark
			)
			pivot.add_child(anchor_block)

		# 2. Tall braced gateway tower at each bank
		_build_gateway_tower(pivot, bank_z, mat_iron, mat_rock_dark, mat_flag_a, mat_flag_b)

	# 3. Solid flush collision deck so the player never snags on individual planks
	var deck_col := StaticBody3D.new()
	deck_col.name = "BridgeDeckCollision"
	var col_shape := CollisionShape3D.new()
	var col_box := BoxShape3D.new()
	col_box.size = Vector3(BRIDGE_DECK_WIDTH, 0.44, BRIDGE_HALF_SPAN * 2.0 + 0.65)
	col_shape.shape = col_box
	col_shape.position = Vector3(0.0, -0.22, 0.0)
	deck_col.add_child(col_shape)
	pivot.add_child(deck_col)

	# 3b. Invisible side guardrail collision strips along the bridge cables
	for side in [-1.0, 1.0]:
		var rail_col := StaticBody3D.new()
		rail_col.name = "BridgeGuardrailLeft" if side < 0.0 else "BridgeGuardrailRight"
		var rail_shape := CollisionShape3D.new()
		var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(0.20, 1.80, BRIDGE_HALF_SPAN * 2.0 + 0.65)
		rail_shape.shape = rail_box
		rail_shape.position = Vector3(side * (BRIDGE_RAIL_X + 0.08), 0.90, 0.0)
		rail_col.add_child(rail_shape)
		pivot.add_child(rail_col)

	# 4. Longitudinal under-deck wooden stringers (subtle arch)
	var stringer_segs: int = 8
	for side in [-1.0, 1.0]:
		for i in range(stringer_segs):
			var z0: float = lerpf(-BRIDGE_HALF_SPAN + 0.15, BRIDGE_HALF_SPAN - 0.15, float(i) / float(stringer_segs))
			var z1: float = lerpf(-BRIDGE_HALF_SPAN + 0.15, BRIDGE_HALF_SPAN - 0.15, float(i + 1) / float(stringer_segs))
			var zm: float = (z0 + z1) * 0.5
			var y0: float = _deck_arch_y(z0) - 0.24
			var y1: float = _deck_arch_y(z1) - 0.24
			var dz: float = z1 - z0
			var dy: float = y1 - y0
			var seg_len: float = sqrt(dz * dz + dy * dy) + 0.06
			var pitch: float = atan2(dy, dz)
			var beam := _make_mesh_box(
				Vector3(side * 1.88, (y0 + y1) * 0.5, zm),
				Vector3(0.28, 0.24, seg_len),
				Vector3(-pitch, 0.0, 0.0),
				mat_wood
			)
			pivot.add_child(beam)

	# 5. Slightly arched individual wooden deck planks
	var plank_count: int = 13
	var plank_start_z: float = -3.84
	var plank_end_z: float = 3.84
	for p in range(plank_count):
		var frac: float = float(p) / float(plank_count - 1)
		var pz: float = lerpf(plank_start_z, plank_end_z, frac)
		var arch_y: float = _deck_arch_y(pz)
		var w_var: float = 5.02 + (0.14 if (p % 2 == 0) else 0.0)
		var yaw_jit: float = 0.012 if (p % 3 == 0) else (-0.010 if (p % 3 == 1) else 0.0)
		var plank_mat: Material = mat_plank if (p % 4 != 0) else mat_wood
		var plank := _make_mesh_box(
			Vector3(0.0, arch_y - 0.08, pz),
			Vector3(w_var, 0.16, 0.54),
			Vector3(0.0, yaw_jit, 0.0),
			plank_mat
		)
		pivot.add_child(plank)

	# 6. Catenary steel suspension cables, handrail cables, backstays, suspenders & prayer pennants
	var main_segs: int = 10
	var rail_segs: int = 8
	var suspender_count: int = 9
	var pennant_count: int = 11

	for side in [-1.0, 1.0]:
		var cable_x: float = side * BRIDGE_CABLE_X
		var rail_x: float = side * BRIDGE_RAIL_X

		# Main catenary upper suspension cable
		for s in range(main_segs):
			var z0: float = lerpf(-BRIDGE_HALF_SPAN, BRIDGE_HALF_SPAN, float(s) / float(main_segs))
			var z1: float = lerpf(-BRIDGE_HALF_SPAN, BRIDGE_HALF_SPAN, float(s + 1) / float(main_segs))
			var p0 := Vector3(cable_x, _catenary_y(z0, BRIDGE_CABLE_MID_Y, BRIDGE_TOWER_TOP_Y), z0)
			var p1 := Vector3(cable_x, _catenary_y(z1, BRIDGE_CABLE_MID_Y, BRIDGE_TOWER_TOP_Y), z1)
			_add_cable_segment(pivot, p0, p1, 0.068, mat_iron)

		# Backstay anchor cables down to the stone deadman blocks
		for end_sign in [-1.0, 1.0]:
			var saddle := Vector3(cable_x, BRIDGE_TOWER_TOP_Y, end_sign * BRIDGE_HALF_SPAN)
			var anchor := Vector3(side * 3.95, -0.02, end_sign * (BRIDGE_HALF_SPAN + 1.15))
			_add_cable_segment(pivot, saddle, anchor, 0.062, mat_iron)

		# Waist-height handrail cable
		for s in range(rail_segs):
			var z0: float = lerpf(-BRIDGE_HALF_SPAN, BRIDGE_HALF_SPAN, float(s) / float(rail_segs))
			var z1: float = lerpf(-BRIDGE_HALF_SPAN, BRIDGE_HALF_SPAN, float(s + 1) / float(rail_segs))
			var p0 := Vector3(rail_x, _catenary_y(z0, 1.04, 1.28), z0)
			var p1 := Vector3(rail_x, _catenary_y(z1, 1.04, 1.28), z1)
			_add_cable_segment(pivot, p0, p1, 0.042, mat_iron)

		# Lower side safety cable
		for s in range(rail_segs):
			var z0: float = lerpf(-BRIDGE_HALF_SPAN, BRIDGE_HALF_SPAN, float(s) / float(rail_segs))
			var z1: float = lerpf(-BRIDGE_HALF_SPAN, BRIDGE_HALF_SPAN, float(s + 1) / float(rail_segs))
			var p0 := Vector3(rail_x, _catenary_y(z0, 0.48, 0.62), z0)
			var p1 := Vector3(rail_x, _catenary_y(z1, 0.48, 0.62), z1)
			_add_cable_segment(pivot, p0, p1, 0.030, mat_iron)

		# Vertical suspender ropes dropping from the main cable to the deck edge
		for r in range(suspender_count):
			var rz: float = lerpf(-3.2, 3.2, float(r) / float(suspender_count - 1))
			var top_pt := Vector3(cable_x, _catenary_y(rz, BRIDGE_CABLE_MID_Y, BRIDGE_TOWER_TOP_Y), rz)
			var bot_pt := Vector3(rail_x, _deck_arch_y(rz) - 0.08, rz)
			_add_cable_segment(pivot, top_pt, bot_pt, 0.028, mat_iron)

			# Small clamp collar at handrail intersection
			var clamp_y: float = _catenary_y(rz, 1.04, 1.28)
			var clamp_box := _make_mesh_box(
				Vector3(rail_x, clamp_y, rz),
				Vector3(0.09, 0.11, 0.09),
				Vector3.ZERO,
				mat_iron
			)
			pivot.add_child(clamp_box)

		# Colorful tiny prayer pennants hanging along the side suspension cables
		for f in range(pennant_count):
			var fz: float = lerpf(-3.55, 3.55, float(f) / float(pennant_count - 1))
			var cable_y: float = _catenary_y(fz, BRIDGE_CABLE_MID_Y, BRIDGE_TOWER_TOP_Y)
			var flag_mat: Material = mat_flag_a if ((f + (0 if side < 0.0 else 1)) % 2 == 0) else mat_flag_b
			var tilt_z: float = (0.18 if (f % 2 == 0) else -0.14) * side
			var flutter_y: float = 0.22 if (f % 3 == 0) else -0.18
			var pennant := _make_mesh_box(
				Vector3(cable_x + side * 0.04, cable_y - 0.19, fz),
				Vector3(0.025, 0.30, 0.24),
				Vector3(0.0, flutter_y, tilt_z),
				flag_mat
			)
			pivot.add_child(pennant)


static func build_detailed_stairs(
	seg_root: Node3D,
	dir_vec: Vector3,
	seg_len: float,
	slope_pitch: float,
	yaw: float,
	mat_stone_a: Material,
	mat_stone_b: Material,
	mat_dark: Material
) -> void:
	# Realistic weathered Nepali stone staircase (sidi)
	var slope_rot := Vector3(slope_pitch, yaw, 0.0)

	# 1. Underlying slope ramp prevents falling between slabs
	var base_ramp := _make_box_body(
		Vector3(0.0, -0.78, 0.0),
		Vector3(STAIR_PATH_WIDTH + 0.4, 0.9, seg_len),
		slope_rot,
		mat_dark
	)
	seg_root.add_child(base_ramp)

	# 2. Seven slightly varied alternating stone slabs with subtle bevel height feel
	var num_steps: int = 7
	var yaw_basis := Basis(Vector3.UP, yaw)
	for s in range(num_steps):
		var t: float = (float(s) + 0.5) / float(num_steps) - 0.5
		var w_mod: float = 0.18 if (s % 3 == 0) else (-0.12 if (s % 3 == 1) else 0.04)
		var h_mod: float = 0.04 if (s % 2 == 0) else 0.0
		var x_jit: float = -0.06 if (s % 2 == 0) else 0.06
		var slab_w: float = STAIR_PATH_WIDTH * 0.87 + w_mod
		var slab_h: float = 0.38 + h_mod
		var slab_d: float = (seg_len / float(num_steps)) + 0.22
		var step_pos: Vector3 = dir_vec * t + yaw_basis * Vector3(x_jit, -0.18, 0.0)
		var slab_mat: Material = mat_stone_a if (s % 2 == 0) else mat_stone_b
		var bevel_mat: Material = mat_stone_b if (s % 2 == 0) else mat_stone_a

		var step_body := _make_box_body(
			step_pos,
			Vector3(slab_w, slab_h, slab_d),
			Vector3(0.0, yaw, 0.0),
			slab_mat
		)
		seg_root.add_child(step_body)

		# Subtle chiselled bevel cap slightly inset above the slab
		var bevel_cap := _make_mesh_box(
			Vector3(0.0, slab_h * 0.5 + 0.018, 0.0),
			Vector3(slab_w - 0.22, 0.045, slab_d - 0.14),
			Vector3.ZERO,
			bevel_mat
		)
		step_body.add_child(bevel_cap)

		# Recessed dark riser nosing shadow strip for authentic sidi depth
		var nosing := _make_mesh_box(
			Vector3(0.0, -0.04, slab_d * 0.49),
			Vector3(slab_w - 0.06, slab_h * 0.72, 0.08),
			Vector3.ZERO,
			mat_dark
		)
		step_body.add_child(nosing)

	# 3. Stacked dry-stone retaining walls along both sides
	var wall_pivot := Node3D.new()
	wall_pivot.rotation = slope_rot
	seg_root.add_child(wall_pivot)

	var course_count: int = 5
	for side in [-1.0, 1.0]:
		# Smooth invisible/flush side curb collider so player glides cleanly along walls
		var curb_col := StaticBody3D.new()
		var curb_shape := CollisionShape3D.new()
		var curb_box := BoxShape3D.new()
		curb_box.size = Vector3(0.56, 0.76, seg_len)
		curb_shape.shape = curb_box
		curb_shape.position = Vector3(side * (STAIR_PATH_WIDTH * 0.49), 0.14, 0.0)
		curb_col.add_child(curb_shape)
		wall_pivot.add_child(curb_col)

		var block_len: float = (seg_len * 0.94) / float(course_count)
		for b in range(course_count):
			var frac: float = (float(b) + 0.5) / float(course_count) - 0.5
			var bz: float = frac * seg_len * 0.94
			var low_w: float = 0.58 + (0.08 if (b % 2 == 0) else -0.04)
			var low_h: float = 0.42 + (0.05 if (b % 3 == 0) else 0.0)
			var low_stone := _make_mesh_box(
				Vector3(side * (STAIR_PATH_WIDTH * 0.495), -0.02, bz),
				Vector3(low_w, low_h, block_len - 0.06),
				Vector3(0.0, 0.0, (0.03 if (b % 2 == 0) else -0.02) * side),
				mat_dark
			)
			wall_pivot.add_child(low_stone)

			# Staggered upper cap stone for hand-stacked dry-stone masonry silhouette
			var up_z: float = bz + (0.08 if (b % 2 == 0) else -0.08)
			var up_h: float = 0.30 + (0.06 if (b % 2 == 1) else 0.0)
			var up_mat: Material = mat_stone_a if ((b + (0 if side < 0.0 else 1)) % 2 == 0) else mat_stone_b
			var up_stone := _make_mesh_box(
				Vector3(side * (STAIR_PATH_WIDTH * 0.485), 0.32, up_z),
				Vector3(0.50 + (0.07 if (b % 3 == 1) else 0.0), up_h, block_len - 0.14),
				Vector3(0.0, (0.04 if (b % 2 == 0) else -0.04), 0.0),
				up_mat
			)
			wall_pivot.add_child(up_stone)

	# 4. Occasional low corner cairn markers (deterministic from segment name)
	var seg_hash: int = absi(seg_root.name.hash())
	if seg_hash % 2 == 0:
		var cairn_side: float = -1.0 if ((seg_hash / 2) % 2 == 0) else 1.0
		var cairn_end: float = 1.0 if ((seg_hash / 4) % 2 == 0) else -1.0
		_add_cairn_marker(
			wall_pivot,
			Vector3(cairn_side * (STAIR_PATH_WIDTH * 0.485), 0.48, cairn_end * (seg_len * 0.38)),
			mat_stone_a,
			mat_stone_b,
			mat_dark
		)


static func _build_gateway_tower(
	parent: Node3D,
	bank_z: float,
	mat_iron: Material,
	mat_rock_dark: Material,
	mat_flag_a: Material,
	mat_flag_b: Material
) -> void:
	for side in [-1.0, 1.0]:
		var px: float = side * BRIDGE_CABLE_X
		# Stone plinth base
		var plinth := _make_mesh_box(
			Vector3(px, 0.14, bank_z),
			Vector3(0.68, 0.48, 0.68),
			Vector3.ZERO,
			mat_rock_dark
		)
		parent.add_child(plinth)

		# Vertical steel tower column
		var col := _make_mesh_box(
			Vector3(px, 2.15, bank_z),
			Vector3(0.24, 4.30, 0.24),
			Vector3.ZERO,
			mat_iron
		)
		parent.add_child(col)

		# Cable saddle cap at top of tower
		var saddle := _make_mesh_box(
			Vector3(px, BRIDGE_TOWER_TOP_Y + 0.06, bank_z),
			Vector3(0.38, 0.18, 0.44),
			Vector3.ZERO,
			mat_iron
		)
		parent.add_child(saddle)

		# Short decorative corner knee brace near top so headroom stays wide open
		var p_col := Vector3(px, 2.95, bank_z)
		var p_beam := Vector3(px - side * 0.68, 3.62, bank_z)
		_add_cable_segment(parent, p_col, p_beam, 0.055, mat_iron)

	# Upper gateway crossbeams (high clearance: ~3.55m+)
	var top_beam := _make_mesh_box(
		Vector3(0.0, 4.10, bank_z),
		Vector3(BRIDGE_CABLE_X * 2.0 + 0.36, 0.20, 0.22),
		Vector3.ZERO,
		mat_iron
	)
	var mid_beam := _make_mesh_box(
		Vector3(0.0, 3.62, bank_z),
		Vector3(BRIDGE_CABLE_X * 2.0 + 0.12, 0.16, 0.18),
		Vector3.ZERO,
		mat_iron
	)
	parent.add_child(top_beam)
	parent.add_child(mid_beam)

	# Small diagonal X-bracing bars between the two upper crossbeams
	for b in range(4):
		var x0: float = lerpf(-BRIDGE_CABLE_X + 0.15, BRIDGE_CABLE_X - 0.15, float(b) / 4.0)
		var x1: float = lerpf(-BRIDGE_CABLE_X + 0.15, BRIDGE_CABLE_X - 0.15, float(b + 1) / 4.0)
		_add_cable_segment(parent, Vector3(x0, 3.64, bank_z), Vector3(x1, 4.08, bank_z), 0.032, mat_iron)
		_add_cable_segment(parent, Vector3(x1, 3.64, bank_z), Vector3(x0, 4.08, bank_z), 0.032, mat_iron)

	# Prayer flags fluttering from the lower gateway beam
	for f in range(7):
		var fx: float = lerpf(-1.95, 1.95, float(f) / 6.0)
		var fmat: Material = mat_flag_a if (f % 2 == 0) else mat_flag_b
		var pennant := _make_mesh_box(
			Vector3(fx, 3.38, bank_z),
			Vector3(0.32, 0.34, 0.025),
			Vector3(0.08 if (f % 2 == 0) else -0.06, 0.0, 0.05 if (f % 3 == 0) else -0.04),
			fmat
		)
		parent.add_child(pennant)


static func _add_cairn_marker(
	parent: Node3D,
	base_pos: Vector3,
	mat_stone_a: Material,
	mat_stone_b: Material,
	mat_dark: Material
) -> void:
	var cairn := Node3D.new()
	cairn.position = base_pos

	var layers: Array[Dictionary] = [
		{"r_bot": 0.24, "r_top": 0.20, "h": 0.13, "y": 0.065, "ox": 0.0, "oz": 0.0, "mat": mat_dark},
		{"r_bot": 0.18, "r_top": 0.14, "h": 0.11, "y": 0.18, "ox": 0.02, "oz": -0.02, "mat": mat_stone_a},
		{"r_bot": 0.12, "r_top": 0.08, "h": 0.09, "y": 0.275, "ox": -0.015, "oz": 0.015, "mat": mat_stone_b},
	]
	for layer in layers:
		var stone := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.bottom_radius = float(layer["r_bot"])
		cyl.top_radius = float(layer["r_top"])
		cyl.height = float(layer["h"])
		cyl.radial_segments = 6
		cyl.rings = 1
		cyl.material = layer["mat"]
		stone.mesh = cyl
		stone.position = Vector3(float(layer["ox"]), float(layer["y"]), float(layer["oz"]))
		cairn.add_child(stone)

	parent.add_child(cairn)


static func _deck_arch_y(z: float) -> float:
	var u: float = clampf(z / BRIDGE_HALF_SPAN, -1.0, 1.0)
	return 0.06 * (1.0 - u * u)


static func _catenary_y(z: float, mid_y: float, end_y: float) -> float:
	var u: float = clampf(z / BRIDGE_HALF_SPAN, -1.0, 1.0)
	return mid_y + (end_y - mid_y) * (u * u)


static func _add_cable_segment(
	parent: Node3D,
	p0: Vector3,
	p1: Vector3,
	radius: float,
	mat: Material
) -> void:
	var dir: Vector3 = p1 - p0
	var length: float = dir.length()
	if length < 0.001:
		return
	var mesh_inst := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = length
	cyl.radial_segments = 6
	cyl.rings = 1
	cyl.material = mat
	mesh_inst.mesh = cyl
	mesh_inst.position = (p0 + p1) * 0.5
	var dir_norm: Vector3 = dir / length
	if dir_norm.dot(Vector3.UP) < -0.9999:
		mesh_inst.basis = Basis(Vector3.RIGHT, PI)
	elif dir_norm.dot(Vector3.UP) > 0.9999:
		mesh_inst.basis = Basis.IDENTITY
	else:
		mesh_inst.basis = Basis(Quaternion(Vector3.UP, dir_norm))
	parent.add_child(mesh_inst)


static func _make_box_body(pos: Vector3, size: Vector3, rot: Vector3, mat: Material) -> StaticBody3D:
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


static func _make_mesh_box(pos: Vector3, size: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.position = pos
	mesh.rotation = rot
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mesh.mesh = bm
	return mesh
