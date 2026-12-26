class_name GearMeshes
extends RefCounted

## Reusable low-poly 3D gear detail builders (GL Compatibility safe).
## Uses only core primitive meshes and StandardMaterial3D so geometry stays
## lightweight on mobile/web GL Compatibility renderers.


static func add_boot_details(boot_parent: Node3D, metal_mat: Material) -> void:
	if boot_parent == null:
		return
	if boot_parent.has_node("GearBootDetails"):
		return

	var mat: Material = metal_mat if metal_mat != null else _make_metal_material()
	var container := Node3D.new()
	container.name = "GearBootDetails"
	boot_parent.add_child(container)

	# Subtle armored toe-cap guard bar wrapped across the front of the boot
	var toe_guard := BoxMesh.new()
	toe_guard.size = Vector3(0.16, 0.036, 0.055)
	_add_part(container, "ToeCapGuard", toe_guard, mat, Vector3(0.0, -0.042, 0.118), Vector3(0.18, 0.0, 0.0), false)

	# Side crampon rails
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.018, 0.020, 0.21)
	_add_part(container, "CramponRailL", rail_mesh, mat, Vector3(-0.088, -0.070, 0.015), Vector3.ZERO, false)
	_add_part(container, "CramponRailR", rail_mesh, mat, Vector3(0.088, -0.070, 0.015), Vector3.ZERO, false)

	# Low-poly front horizontal toe points (dual ice spikes)
	var front_spike := CylinderMesh.new()
	front_spike.top_radius = 0.002
	front_spike.bottom_radius = 0.013
	front_spike.height = 0.052
	front_spike.radial_segments = 4
	front_spike.rings = 1
	_add_part(container, "FrontPointL", front_spike, mat, Vector3(-0.046, -0.072, 0.142), Vector3(PI * 0.54, 0.0, 0.0), false)
	_add_part(container, "FrontPointR", front_spike, mat, Vector3(0.046, -0.072, 0.142), Vector3(PI * 0.54, 0.0, 0.0), false)

	# Subtle downward side crampon spikes along the sole edge
	var side_spike := CylinderMesh.new()
	side_spike.top_radius = 0.002
	side_spike.bottom_radius = 0.011
	side_spike.height = 0.036
	side_spike.radial_segments = 4
	side_spike.rings = 1
	var spike_z_positions: Array[float] = [-0.065, 0.065]
	for i in range(spike_z_positions.size()):
		var sz: float = spike_z_positions[i]
		_add_part(container, "SideSpikeL_%d" % i, side_spike, mat, Vector3(-0.088, -0.092, sz), Vector3(PI, 0.0, 0.0), false)
		_add_part(container, "SideSpikeR_%d" % i, side_spike, mat, Vector3(0.088, -0.092, sz), Vector3(PI, 0.0, 0.0), false)

	# Lace accent bars across the instep
	var lace_mesh := BoxMesh.new()
	lace_mesh.size = Vector3(0.115, 0.014, 0.016)
	_add_part(container, "LaceBar0", lace_mesh, mat, Vector3(0.0, 0.018, 0.062), Vector3(-0.35, 0.0, 0.0), false)
	_add_part(container, "LaceBar1", lace_mesh, mat, Vector3(0.0, 0.052, 0.036), Vector3(-0.22, 0.0, 0.0), false)
	_add_part(container, "LaceBar2", lace_mesh, mat, Vector3(0.0, 0.084, 0.016), Vector3(-0.12, 0.0, 0.0), false)


static func add_glove_cuff(glove_parent: Node3D, cuff_mat: Material) -> void:
	if glove_parent == null:
		return
	if glove_parent.has_node("GearGloveCuff"):
		return

	var mat: Material = cuff_mat if cuff_mat != null else _make_cuff_material()
	var container := Node3D.new()
	container.name = "GearGloveCuff"
	glove_parent.add_child(container)

	# Sleek insulated wrist-cuff ring (low-poly torus for cushioned silhouette)
	var cuff_ring := TorusMesh.new()
	cuff_ring.inner_radius = 0.062
	cuff_ring.outer_radius = 0.102
	cuff_ring.rings = 10
	cuff_ring.ring_segments = 6
	_add_part(container, "WristCuffRing", cuff_ring, mat, Vector3(0.0, 0.058, 0.0), Vector3.ZERO, false)

	# Tight lower cuff collar band sitting just below the padded ring
	var cuff_band := CylinderMesh.new()
	cuff_band.top_radius = 0.090
	cuff_band.bottom_radius = 0.082
	cuff_band.height = 0.044
	cuff_band.radial_segments = 10
	cuff_band.rings = 1
	_add_part(container, "WristCuffBand", cuff_band, mat, Vector3(0.0, 0.032, 0.0), Vector3.ZERO, false)


static func build_trekking_pole(shaft_mat: Material, grip_mat: Material) -> Node3D:
	var pole := Node3D.new()
	pole.name = "TrekkingPole"

	var s_mat: Material = shaft_mat if shaft_mat != null else _make_metal_material()
	var g_mat: Material = grip_mat if grip_mat != null else _make_grip_material()
	var tip_mat: Material = _make_tip_material()

	# Origin sits at the middle of the grip so attaching to a hand or prop is straightforward.
	# Pommel cap at top of grip
	var pommel := SphereMesh.new()
	pommel.radius = 0.025
	pommel.height = 0.038
	pommel.radial_segments = 8
	pommel.rings = 4
	_add_part(pole, "Pommel", pommel, g_mat, Vector3(0.0, 0.092, 0.0), Vector3.ZERO, true)

	# Ergonomic tapered foam grip
	var grip := CylinderMesh.new()
	grip.top_radius = 0.021
	grip.bottom_radius = 0.017
	grip.height = 0.175
	grip.radial_segments = 8
	grip.rings = 1
	_add_part(pole, "Grip", grip, g_mat, Vector3(0.0, 0.0, 0.0), Vector3.ZERO, true)

	# Lower grip collar flare
	var grip_guard := CylinderMesh.new()
	grip_guard.top_radius = 0.022
	grip_guard.bottom_radius = 0.014
	grip_guard.height = 0.020
	grip_guard.radial_segments = 8
	grip_guard.rings = 1
	_add_part(pole, "GripGuard", grip_guard, g_mat, Vector3(0.0, -0.095, 0.0), Vector3.ZERO, false)

	# Lightweight wrist strap loop angled slightly back from the pommel
	var strap := TorusMesh.new()
	strap.inner_radius = 0.044
	strap.outer_radius = 0.052
	strap.rings = 10
	strap.ring_segments = 4
	var strap_mi := _add_part(pole, "WristStrap", strap, g_mat, Vector3(0.0, 0.028, -0.048), Vector3(1.18, 0.0, 0.0), false)
	strap_mi.scale = Vector3(0.45, 1.0, 1.35)

	# Upper shaft section
	var upper_shaft := CylinderMesh.new()
	upper_shaft.top_radius = 0.011
	upper_shaft.bottom_radius = 0.0095
	upper_shaft.height = 0.48
	upper_shaft.radial_segments = 8
	upper_shaft.rings = 1
	_add_part(pole, "UpperShaft", upper_shaft, s_mat, Vector3(0.0, -0.34, 0.0), Vector3.ZERO, true)

	# Telescoping flip-lock collar
	var lock_collar := CylinderMesh.new()
	lock_collar.top_radius = 0.0145
	lock_collar.bottom_radius = 0.0135
	lock_collar.height = 0.036
	lock_collar.radial_segments = 8
	lock_collar.rings = 1
	_add_part(pole, "LockCollar", lock_collar, g_mat, Vector3(0.0, -0.585, 0.0), Vector3.ZERO, false)

	# Tapered lower shaft section
	var lower_shaft := CylinderMesh.new()
	lower_shaft.top_radius = 0.009
	lower_shaft.bottom_radius = 0.0068
	lower_shaft.height = 0.44
	lower_shaft.radial_segments = 8
	lower_shaft.rings = 1
	_add_part(pole, "LowerShaft", lower_shaft, s_mat, Vector3(0.0, -0.815, 0.0), Vector3.ZERO, true)

	# Snow basket ring near the tip
	var basket_disk := CylinderMesh.new()
	basket_disk.top_radius = 0.056
	basket_disk.bottom_radius = 0.048
	basket_disk.height = 0.010
	basket_disk.radial_segments = 10
	basket_disk.rings = 1
	_add_part(pole, "SnowBasket", basket_disk, g_mat, Vector3(0.0, -0.985, 0.0), Vector3.ZERO, true)

	var basket_hub := CylinderMesh.new()
	basket_hub.top_radius = 0.015
	basket_hub.bottom_radius = 0.011
	basket_hub.height = 0.028
	basket_hub.radial_segments = 8
	basket_hub.rings = 1
	_add_part(pole, "SnowBasketHub", basket_hub, g_mat, Vector3(0.0, -0.982, 0.0), Vector3.ZERO, false)

	# Carbide spike tip
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0065
	tip.bottom_radius = 0.0018
	tip.height = 0.058
	tip.radial_segments = 6
	tip.rings = 1
	_add_part(pole, "CarbideTip", tip, tip_mat, Vector3(0.0, -1.062, 0.0), Vector3.ZERO, false)

	return pole


static func _add_part(
	parent: Node3D,
	node_name: String,
	mesh: Mesh,
	mat: Material,
	pos: Vector3,
	rot: Vector3,
	casts_shadow: bool
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if casts_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(mi)
	return mi


static func _make_metal_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.76, 0.82)
	mat.metallic = 0.75
	mat.roughness = 0.32
	return mat


static func _make_cuff_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.20, 0.22, 0.26)
	mat.roughness = 0.88
	return mat


static func _make_grip_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.17, 0.20)
	mat.roughness = 0.90
	return mat


static func _make_tip_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.26, 0.28, 0.32)
	mat.metallic = 0.85
	mat.roughness = 0.28
	return mat
