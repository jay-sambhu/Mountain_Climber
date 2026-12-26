class_name TreeBuilder
extends RefCounted

## Reusable low-poly Himalayan flora builders (GL Compatibility safe).


static func make_pine_tree(
	scale_factor: float,
	snowy: bool,
	mat_trunk: Material,
	mat_leaf_1: Material,
	mat_leaf_2: Material,
	mat_leaf_3: Material,
	mat_snow: Material,
	ultra: bool = false
) -> Node3D:
	var tree := Node3D.new()
	tree.name = "PineTree"
	tree.scale = Vector3(scale_factor, scale_factor, scale_factor)

	# Tapered, curved-feel Himalayan deodar trunk built from 3 angled segments.
	var trunk_segments: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.50, 0.0), "r_bot": 0.29, "r_top": 0.21, "h": 1.05, "rot": Vector3(0.04, 0.0, -0.05)},
		{"pos": Vector3(0.05, 1.38, 0.03), "r_bot": 0.21, "r_top": 0.14, "h": 0.95, "rot": Vector3(-0.03, 0.35, 0.06)},
		{"pos": Vector3(0.02, 2.25, 0.01), "r_bot": 0.14, "r_top": 0.07, "h": 1.05, "rot": Vector3(0.02, 0.8, -0.03)},
	]
	for seg in trunk_segments:
		var seg_mi := MeshInstance3D.new()
		var seg_mesh := CylinderMesh.new()
		seg_mesh.bottom_radius = seg["r_bot"]
		seg_mesh.top_radius = seg["r_top"]
		seg_mesh.height = seg["h"]
		seg_mesh.radial_segments = 7 if ultra else 6
		seg_mesh.material = mat_trunk
		seg_mi.mesh = seg_mesh
		seg_mi.position = seg["pos"]
		seg_mi.rotation = seg["rot"]
		tree.add_child(seg_mi)

	# Stacked faceted conical foliage tiers (4 on ultra, 3 otherwise).
	var tiers: Array[Dictionary]
	if ultra:
		tiers = [
			{"pos": Vector3(0.02, 1.72, 0.0), "r": 1.48, "h": 1.30, "rot": Vector3(0.02, 0.00, -0.02), "mat": mat_leaf_1, "snow_r": 1.18, "snow_h": 0.42},
			{"pos": Vector3(0.05, 2.52, 0.03), "r": 1.24, "h": 1.22, "rot": Vector3(-0.02, 0.45, 0.03), "mat": mat_leaf_2, "snow_r": 1.00, "snow_h": 0.38},
			{"pos": Vector3(0.03, 3.28, 0.01), "r": 0.96, "h": 1.14, "rot": Vector3(0.02, 0.92, -0.02), "mat": mat_leaf_3, "snow_r": 0.78, "snow_h": 0.36},
			{"pos": Vector3(0.01, 3.98, 0.0), "r": 0.64, "h": 1.10, "rot": Vector3(-0.01, 1.38, 0.02), "mat": mat_leaf_3, "snow_r": 0.56, "snow_h": 0.58},
		]
	else:
		tiers = [
			{"pos": Vector3(0.02, 1.78, 0.0), "r": 1.40, "h": 1.42, "rot": Vector3(0.02, 0.00, -0.02), "mat": mat_leaf_1, "snow_r": 1.12, "snow_h": 0.44},
			{"pos": Vector3(0.04, 2.70, 0.02), "r": 1.08, "h": 1.34, "rot": Vector3(-0.02, 0.52, 0.03), "mat": mat_leaf_2, "snow_r": 0.88, "snow_h": 0.40},
			{"pos": Vector3(0.01, 3.55, 0.0), "r": 0.72, "h": 1.26, "rot": Vector3(0.01, 1.05, -0.02), "mat": mat_leaf_3, "snow_r": 0.62, "snow_h": 0.66},
		]

	var segs: int = 8 if ultra else 7
	for t in tiers:
		var cone := MeshInstance3D.new()
		var c_mesh := CylinderMesh.new()
		c_mesh.top_radius = 0.02
		c_mesh.bottom_radius = t["r"]
		c_mesh.height = t["h"]
		c_mesh.radial_segments = segs
		c_mesh.material = t["mat"]
		cone.mesh = c_mesh
		cone.position = t["pos"]
		cone.rotation = t["rot"]
		tree.add_child(cone)

		if snowy and mat_snow != null:
			var cap := MeshInstance3D.new()
			var cap_mesh := CylinderMesh.new()
			cap_mesh.top_radius = 0.02
			cap_mesh.bottom_radius = t["snow_r"]
			cap_mesh.height = t["snow_h"]
			cap_mesh.radial_segments = segs
			cap_mesh.material = mat_snow
			cap.mesh = cap_mesh
			# Seat the snow cap slightly proud of the upper slope of each tier.
			var base_pos: Vector3 = t["pos"]
			var tier_h: float = t["h"]
			var cap_h: float = t["snow_h"]
			cap.position = base_pos + Vector3(0.0, (tier_h - cap_h) * 0.5 + 0.035, 0.0)
			cap.rotation = t["rot"]
			tree.add_child(cap)

	return tree


static func make_rhododendron_tree(
	scale_factor: float,
	mat_trunk: Material,
	mat_leaf: Material,
	mat_blossom: Material
) -> Node3D:
	# Nepal's national tree: Laliguras (Rhododendron arboreum).
	var tree := Node3D.new()
	tree.name = "LaligurasTree"
	tree.scale = Vector3(scale_factor, scale_factor, scale_factor)

	# Twisted low-poly trunk + spreading gnarled branches.
	var wood_parts: Array[Dictionary] = [
		{"pos": Vector3(0.00, 0.45, 0.00), "r_bot": 0.24, "r_top": 0.17, "h": 0.98, "rot": Vector3(0.10, 0.0, -0.14)},
		{"pos": Vector3(0.13, 1.15, 0.08), "r_bot": 0.17, "r_top": 0.12, "h": 0.85, "rot": Vector3(-0.12, 0.4, 0.22)},
		{"pos": Vector3(-0.18, 1.72, 0.14), "r_bot": 0.11, "r_top": 0.06, "h": 0.95, "rot": Vector3(0.28, 0.2, 0.52)},
		{"pos": Vector3(0.36, 1.68, -0.16), "r_bot": 0.11, "r_top": 0.06, "h": 0.88, "rot": Vector3(-0.34, 0.8, -0.46)},
		{"pos": Vector3(0.06, 1.88, -0.22), "r_bot": 0.09, "r_top": 0.05, "h": 0.82, "rot": Vector3(-0.42, 0.1, -0.12)},
	]
	for part in wood_parts:
		var w_mi := MeshInstance3D.new()
		var w_mesh := CylinderMesh.new()
		w_mesh.bottom_radius = part["r_bot"]
		w_mesh.top_radius = part["r_top"]
		w_mesh.height = part["h"]
		w_mesh.radial_segments = 6
		w_mesh.material = mat_trunk
		w_mi.mesh = w_mesh
		w_mi.position = part["pos"]
		w_mi.rotation = part["rot"]
		tree.add_child(w_mi)

	# Dark green faceted canopy clusters.
	var leaf_clusters: Array[Dictionary] = [
		{"pos": Vector3(-0.48, 2.15, 0.26), "r": 0.72, "h": 1.05, "scale": Vector3(1.15, 0.88, 1.08), "rot": Vector3(0.12, 0.4, 0.08)},
		{"pos": Vector3(0.56, 2.08, -0.24), "r": 0.68, "h": 0.98, "scale": Vector3(1.10, 0.86, 1.12), "rot": Vector3(-0.15, 1.1, -0.10)},
		{"pos": Vector3(0.06, 2.48, -0.32), "r": 0.66, "h": 0.96, "scale": Vector3(1.06, 0.90, 1.04), "rot": Vector3(0.08, 2.0, 0.12)},
		{"pos": Vector3(0.08, 2.68, 0.16), "r": 0.74, "h": 1.04, "scale": Vector3(1.12, 0.84, 1.05), "rot": Vector3(-0.08, 0.7, -0.06)},
		{"pos": Vector3(-0.16, 2.30, -0.06), "r": 0.56, "h": 0.82, "scale": Vector3(1.05, 0.88, 1.02), "rot": Vector3(0.20, 1.5, 0.05)},
	]
	for lc in leaf_clusters:
		var l_mi := MeshInstance3D.new()
		var l_mesh := SphereMesh.new()
		l_mesh.radius = lc["r"]
		l_mesh.height = lc["h"]
		l_mesh.radial_segments = 6
		l_mesh.rings = 3
		l_mesh.material = mat_leaf
		l_mi.mesh = l_mesh
		l_mi.position = lc["pos"]
		l_mi.scale = lc["scale"]
		l_mi.rotation = lc["rot"]
		tree.add_child(l_mi)

	# Bright crimson Laliguras blossom puffs nestled across the upper canopy.
	var blossoms: Array[Dictionary] = [
		{"pos": Vector3(-0.68, 2.48, 0.42), "r": 0.28},
		{"pos": Vector3(-0.28, 2.62, 0.56), "r": 0.24},
		{"pos": Vector3(0.32, 2.98, 0.24), "r": 0.27},
		{"pos": Vector3(-0.08, 3.06, 0.08), "r": 0.25},
		{"pos": Vector3(0.76, 2.38, -0.04), "r": 0.26},
		{"pos": Vector3(0.46, 2.48, -0.52), "r": 0.24},
		{"pos": Vector3(-0.02, 2.80, -0.56), "r": 0.26},
		{"pos": Vector3(-0.46, 2.52, -0.18), "r": 0.22},
	]
	for idx in range(blossoms.size()):
		var b: Dictionary = blossoms[idx]
		var b_mi := MeshInstance3D.new()
		var b_mesh := SphereMesh.new()
		b_mesh.radius = b["r"]
		b_mesh.height = b["r"] * 1.75
		b_mesh.radial_segments = 5
		b_mesh.rings = 2
		b_mesh.material = mat_blossom
		b_mi.mesh = b_mesh
		b_mi.position = b["pos"]
		b_mi.rotation = Vector3(float(idx) * 0.4, float(idx) * 0.9, float(idx) * 0.25)
		tree.add_child(b_mi)

	return tree


static func make_grass_tuft(mat_grass: Material) -> Node3D:
	# Tiny 3-blade low-poly alpine grass tuft for trail edges on High/Ultra.
	var tuft := Node3D.new()
	tuft.name = "GrassTuft"

	var blades: Array[Dictionary] = [
		{"offset": Vector3(-0.04, 0.0, 0.02), "h": 0.34, "w": 0.042, "tilt": Vector3(0.18, 0.25, 0.32)},
		{"offset": Vector3(0.03, 0.0, -0.03), "h": 0.42, "w": 0.048, "tilt": Vector3(-0.14, 2.15, -0.22)},
		{"offset": Vector3(0.04, 0.0, 0.05), "h": 0.29, "w": 0.038, "tilt": Vector3(0.26, 4.10, -0.28)},
	]
	for blade in blades:
		var pivot := Node3D.new()
		pivot.position = blade["offset"]
		pivot.rotation = blade["tilt"]

		var b_mi := MeshInstance3D.new()
		var b_mesh := CylinderMesh.new()
		b_mesh.top_radius = 0.006
		b_mesh.bottom_radius = blade["w"]
		b_mesh.height = blade["h"]
		b_mesh.radial_segments = 3
		b_mesh.material = mat_grass
		b_mi.mesh = b_mesh
		# Raise by half-height so the blade base stays anchored at y = 0.
		b_mi.position = Vector3(0.0, blade["h"] * 0.5, 0.0)
		b_mi.scale = Vector3(1.0, 1.0, 0.35)
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		pivot.add_child(b_mi)
		tuft.add_child(pivot)

	return tuft
