class_name BackpackBuilder
extends RefCounted
## Procedural low-poly expedition backpack builder (GL Compatibility safe).


static func build_preview_pack(body_mat: Material, patch_mat: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "ExpeditionBackpack"

	var trim_mat := _make_mat(Color(0.15, 0.16, 0.19), 0.86, 0.0)
	var pad_mat := _make_mat(Color(0.24, 0.26, 0.30), 0.92, 0.0)
	var mat_roll_mat := _make_mat(Color(0.28, 0.46, 0.36), 0.88, 0.0)
	var buckle_mat := _make_mat(Color(0.76, 0.78, 0.82), 0.35, 0.65)
	var zipper_mat := _make_mat(Color(0.84, 0.68, 0.30), 0.40, 0.50)
	var patch_border_mat := _make_mat(Color(0.11, 0.12, 0.15), 0.88, 0.0)

	# ------------------------------------------------------------------
	# Contoured main body
	# ------------------------------------------------------------------
	_add_box(root, "MainBody", Vector3(0.82, 0.78, 0.40), Vector3(0.0, -0.02, 0.0), body_mat)
	_add_box(root, "UpperCollar", Vector3(0.76, 0.22, 0.37), Vector3(0.0, 0.38, -0.01), body_mat)
	_add_box(root, "ReinforcedBase", Vector3(0.78, 0.16, 0.39), Vector3(0.0, -0.44, 0.0), trim_mat)

	# Back cushion pads (-Z side against climber)
	for side in [-1.0, 1.0]:
		_add_box(
			root,
			"BackPad_%s" % ("L" if side < 0.0 else "R"),
			Vector3(0.24, 0.66, 0.045),
			Vector3(side * 0.20, -0.03, -0.215),
			pad_mat
		)
	_add_box(root, "LumbarPad", Vector3(0.68, 0.15, 0.05), Vector3(0.0, -0.34, -0.218), pad_mat)

	# ------------------------------------------------------------------
	# Top lid flap with compression straps and buckles
	# ------------------------------------------------------------------
	var flap := _add_box(
		root,
		"LidFlap",
		Vector3(0.88, 0.18, 0.46),
		Vector3(0.0, 0.49, 0.02),
		body_mat
	)
	flap.rotation.x = 0.08

	_add_cyl(
		root,
		"LidCrown",
		0.22,
		0.84,
		8,
		Vector3(0.0, 0.56, 0.01),
		Vector3(0.0, 0.0, PI * 0.5),
		body_mat
	)
	_add_box(root, "LidLip", Vector3(0.84, 0.07, 0.05), Vector3(0.0, 0.40, 0.245), body_mat)

	for side in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"
		_add_box(
			root,
			"LidStrap_%s" % tag,
			Vector3(0.06, 0.24, 0.026),
			Vector3(side * 0.22, 0.30, 0.232),
			trim_mat
		)
		_add_box(
			root,
			"LidBuckle_%s" % tag,
			Vector3(0.09, 0.075, 0.042),
			Vector3(side * 0.22, 0.21, 0.242),
			buckle_mat
		)
		_add_box(
			root,
			"LidBuckleSlot_%s" % tag,
			Vector3(0.05, 0.028, 0.048),
			Vector3(side * 0.22, 0.21, 0.245),
			trim_mat
		)
		_add_box(
			root,
			"LowerStrap_%s" % tag,
			Vector3(0.055, 0.14, 0.024),
			Vector3(side * 0.22, -0.36, 0.215),
			trim_mat
		)

	# ------------------------------------------------------------------
	# Top sleeping-mat roll tied with two straps
	# ------------------------------------------------------------------
	_add_cyl(
		root,
		"SleepingMatRoll",
		0.135,
		0.84,
		8,
		Vector3(0.0, 0.72, -0.02),
		Vector3(0.0, 0.0, PI * 0.5),
		mat_roll_mat
	)
	_add_cyl(
		root,
		"SleepingMatCore",
		0.055,
		0.855,
		8,
		Vector3(0.0, 0.72, -0.02),
		Vector3(0.0, 0.0, PI * 0.5),
		trim_mat
	)
	for side in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"
		_add_cyl(
			root,
			"MatStrap_%s" % tag,
			0.145,
			0.055,
			8,
			Vector3(side * 0.24, 0.72, -0.02),
			Vector3(0.0, 0.0, PI * 0.5),
			trim_mat
		)
		_add_box(
			root,
			"MatBuckle_%s" % tag,
			Vector3(0.062, 0.055, 0.03),
			Vector3(side * 0.24, 0.72, 0.125),
			buckle_mat
		)

	# ------------------------------------------------------------------
	# Two zippered side pockets
	# ------------------------------------------------------------------
	for side in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"
		_add_box(
			root,
			"SidePocket_%s" % tag,
			Vector3(0.15, 0.50, 0.29),
			Vector3(side * 0.47, -0.12, 0.0),
			body_mat
		)
		_add_box(
			root,
			"SidePocketCap_%s" % tag,
			Vector3(0.16, 0.05, 0.305),
			Vector3(side * 0.472, 0.13, 0.0),
			trim_mat
		)
		_add_box(
			root,
			"SidePocketBase_%s" % tag,
			Vector3(0.158, 0.06, 0.298),
			Vector3(side * 0.47, -0.35, 0.0),
			trim_mat
		)
		_add_box(
			root,
			"SideZipper_%s" % tag,
			Vector3(0.022, 0.38, 0.022),
			Vector3(side * 0.548, -0.11, 0.05),
			zipper_mat
		)
		_add_box(
			root,
			"SideZipperPull_%s" % tag,
			Vector3(0.032, 0.055, 0.022),
			Vector3(side * 0.556, 0.04, 0.05),
			buckle_mat
		)

	# ------------------------------------------------------------------
	# Bottom tool-loop bar
	# ------------------------------------------------------------------
	_add_box(root, "ToolLoopBar", Vector3(0.68, 0.055, 0.04), Vector3(0.0, -0.45, 0.215), trim_mat)
	for lx in [-0.24, 0.0, 0.24]:
		_add_box(root, "ToolLoopTab", Vector3(0.045, 0.11, 0.035), Vector3(lx, -0.52, 0.21), trim_mat)
	_add_box(root, "ToolLoopRail", Vector3(0.52, 0.03, 0.032), Vector3(0.0, -0.565, 0.21), trim_mat)
	for side in [-1.0, 1.0]:
		_add_box(
			root,
			"ToolRing_%s" % ("L" if side < 0.0 else "R"),
			Vector3(0.06, 0.035, 0.032),
			Vector3(side * 0.24, -0.57, 0.212),
			buckle_mat
		)

	# ------------------------------------------------------------------
	# Cushioned shoulder straps (-Z side) + sternum strap
	# ------------------------------------------------------------------
	for side in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"
		var top_arc := _add_box(
			root,
			"ShoulderArc_%s" % tag,
			Vector3(0.135, 0.075, 0.18),
			Vector3(side * 0.24, 0.36, -0.255),
			pad_mat
		)
		top_arc.rotation.x = 0.42

		var main_strap := _add_box(
			root,
			"ShoulderStrap_%s" % tag,
			Vector3(0.145, 0.66, 0.065),
			Vector3(side * 0.24, 0.02, -0.30),
			pad_mat
		)
		main_strap.rotation.x = 0.05

		var spine := _add_box(
			root,
			"ShoulderWebbing_%s" % tag,
			Vector3(0.052, 0.62, 0.018),
			Vector3(side * 0.24, 0.02, -0.338),
			trim_mat
		)
		spine.rotation.x = 0.05

		var lower_tail := _add_box(
			root,
			"ShoulderTail_%s" % tag,
			Vector3(0.062, 0.22, 0.025),
			Vector3(side * 0.27, -0.35, -0.255),
			trim_mat
		)
		lower_tail.rotation.x = -0.55

		_add_box(
			root,
			"ShoulderAdjuster_%s" % tag,
			Vector3(0.082, 0.052, 0.036),
			Vector3(side * 0.25, -0.27, -0.305),
			buckle_mat
		)

	# Sternum strap across shoulder harness
	_add_box(root, "SternumStrap", Vector3(0.46, 0.045, 0.028), Vector3(0.0, 0.13, -0.338), trim_mat)
	_add_box(root, "SternumBuckle", Vector3(0.095, 0.065, 0.042), Vector3(0.0, 0.13, -0.346), buckle_mat)

	# ------------------------------------------------------------------
	# Top carry handle
	# ------------------------------------------------------------------
	for side in [-1.0, 1.0]:
		_add_box(
			root,
			"HandlePost_%s" % ("L" if side < 0.0 else "R"),
			Vector3(0.05, 0.11, 0.045),
			Vector3(side * 0.11, 0.63, -0.17),
			trim_mat
		)
	_add_cyl(
		root,
		"HandleGrip",
		0.028,
		0.26,
		6,
		Vector3(0.0, 0.685, -0.17),
		Vector3(0.0, 0.0, PI * 0.5),
		pad_mat
	)

	# ------------------------------------------------------------------
	# Crisp flag emblem patch on +Z face
	# ------------------------------------------------------------------
	_add_box(
		root,
		"FlagPatchBacking",
		Vector3(0.58, 0.40, 0.024),
		Vector3(0.0, -0.08, 0.205),
		patch_border_mat
	)

	var patch := MeshInstance3D.new()
	patch.name = "FlagPatch"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.53, 0.36)
	patch.mesh = quad
	if patch_mat != null:
		patch.material_override = patch_mat
	patch.position = Vector3(0.0, -0.08, 0.220)
	root.add_child(patch)

	return root


static func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


static func _add_box(
	parent: Node3D,
	node_name: String,
	size: Vector3,
	pos: Vector3,
	mat: Material
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _add_cyl(
	parent: Node3D,
	node_name: String,
	radius: float,
	height: float,
	radial_segments: int,
	pos: Vector3,
	rot: Vector3,
	mat: Material
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = radial_segments
	mesh.rings = 1
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
