class_name GogglesBuilder
extends RefCounted

const GOGGLE_ORDER: Array[String] = [
	"alpine_amber",
	"glacier_cyan",
	"stealth_black",
	"crimson_pro",
	"gold_mirror",
]

# Prices in Rudraksha beads (+2 awarded per level win)
const GOGGLE_STYLES: Dictionary = {
	"alpine_amber": {
		"name": "Alpine Amber",
		"frame_color": Color(0.18, 0.20, 0.22),
		"lens_color": Color(0.95, 0.56, 0.12),
		"strap_color": Color(0.24, 0.22, 0.18),
		"price": 0,
	},
	"glacier_cyan": {
		"name": "Glacier Cyan",
		"frame_color": Color(0.16, 0.20, 0.26),
		"lens_color": Color(0.16, 0.80, 0.94),
		"strap_color": Color(0.18, 0.34, 0.46),
		"price": 2,
	},
	"stealth_black": {
		"name": "Stealth Black",
		"frame_color": Color(0.10, 0.11, 0.13),
		"lens_color": Color(0.16, 0.18, 0.24),
		"strap_color": Color(0.12, 0.12, 0.15),
		"price": 4,
	},
	"crimson_pro": {
		"name": "Crimson Pro",
		"frame_color": Color(0.22, 0.10, 0.12),
		"lens_color": Color(0.88, 0.18, 0.24),
		"strap_color": Color(0.58, 0.12, 0.16),
		"price": 4,
	},
	"gold_mirror": {
		"name": "Gold Mirror",
		"frame_color": Color(0.20, 0.16, 0.12),
		"lens_color": Color(0.96, 0.78, 0.22),
		"strap_color": Color(0.28, 0.22, 0.12),
		"price": 6,
	},
}

# Target mount position in climber_3d.glb Head local space
const HEAD_MOUNT_POS: Vector3 = Vector3(0.0, 0.23, 0.14)


static func get_style_info(style_id: String) -> Dictionary:
	return GOGGLE_STYLES.get(style_id, GOGGLE_STYLES["alpine_amber"])


static func build_goggles(style_id: String) -> Node3D:
	var info: Dictionary = get_style_info(style_id)
	var frame_color: Color = info.get("frame_color", Color(0.18, 0.20, 0.22))
	var lens_color: Color = info.get("lens_color", Color(0.95, 0.56, 0.12))
	var strap_color: Color = info.get("strap_color", Color(0.24, 0.22, 0.18))

	var root := Node3D.new()
	root.name = "Goggles"
	root.position = HEAD_MOUNT_POS

	# Plain StandardMaterial3D instances (GL Compatibility / WebGL2 safe)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = frame_color
	frame_mat.roughness = 0.56
	frame_mat.metallic = 0.10

	var bridge_mat := StandardMaterial3D.new()
	bridge_mat.albedo_color = frame_color.darkened(0.22)
	bridge_mat.roughness = 0.48
	bridge_mat.metallic = 0.18

	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color = lens_color
	lens_mat.roughness = 0.14
	lens_mat.metallic = 0.74

	var strap_mat := StandardMaterial3D.new()
	strap_mat.albedo_color = strap_color
	strap_mat.roughness = 0.86
	strap_mat.metallic = 0.0

	# Beveled wrap-around frame (width ~0.26m)
	var frame_mesh := MeshInstance3D.new()
	frame_mesh.name = "Frame"
	frame_mesh.mesh = _build_beveled_frame_mesh()
	frame_mesh.material_override = frame_mat
	root.add_child(frame_mesh)

	# Dual angled mirror lenses
	var left_lens := MeshInstance3D.new()
	left_lens.name = "LeftLens"
	left_lens.mesh = _build_lens_mesh(true)
	left_lens.material_override = lens_mat
	root.add_child(left_lens)

	var right_lens := MeshInstance3D.new()
	right_lens.name = "RightLens"
	right_lens.mesh = _build_lens_mesh(false)
	right_lens.material_override = lens_mat
	root.add_child(right_lens)

	# Sculpted nose bridge connecting the two lens housings
	var bridge := MeshInstance3D.new()
	bridge.name = "NoseBridge"
	var bridge_box := BoxMesh.new()
	bridge_box.size = Vector3(0.038, 0.026, 0.032)
	bridge.mesh = bridge_box
	bridge.position = Vector3(0.0, 0.008, 0.012)
	bridge.material_override = bridge_mat
	root.add_child(bridge)

	# Side strap buckle anchors (left & right)
	for side in [-1.0, 1.0]:
		var buckle := MeshInstance3D.new()
		buckle.name = "BuckleL" if side < 0.0 else "BuckleR"
		var b_mesh := BoxMesh.new()
		b_mesh.size = Vector3(0.016, 0.048, 0.026)
		buckle.mesh = b_mesh
		buckle.position = Vector3(side * 0.130, 0.002, -0.020)
		buckle.rotation.y = side * 0.30
		buckle.material_override = bridge_mat
		root.add_child(buckle)

	# Curved elastic strap wrapping smoothly around the beanie
	var strap := MeshInstance3D.new()
	strap.name = "Strap"
	strap.mesh = _build_curved_strap_mesh()
	strap.material_override = strap_mat
	root.add_child(strap)

	return root


static func _add_tri(
	st: SurfaceTool,
	v0: Vector3,
	v1: Vector3,
	v2: Vector3,
	outward_hint: Vector3
) -> void:
	var n: Vector3 = (v2 - v0).cross(v1 - v0)
	if n.length_squared() < 0.0000001:
		return
	var normal: Vector3 = n.normalized()
	if normal.dot(outward_hint) >= 0.0:
		st.set_normal(normal)
		st.add_vertex(v0)
		st.add_vertex(v1)
		st.add_vertex(v2)
	else:
		normal = -normal
		st.set_normal(normal)
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v1)


static func _add_quad(
	st: SurfaceTool,
	v0: Vector3,
	v1: Vector3,
	v2: Vector3,
	v3: Vector3,
	outward_hint: Vector3
) -> void:
	# Orient triangle winding so Godot's CW front-face normal matches outward_hint
	var n: Vector3 = (v2 - v0).cross(v1 - v0)
	if n.length_squared() < 0.0000001:
		return
	var normal: Vector3 = n.normalized()
	if normal.dot(outward_hint) >= 0.0:
		st.set_normal(normal)
		st.add_vertex(v0)
		st.add_vertex(v1)
		st.add_vertex(v2)
		st.set_normal(normal)
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v3)
	else:
		normal = -normal
		st.set_normal(normal)
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v1)
		st.set_normal(normal)
		st.add_vertex(v0)
		st.add_vertex(v3)
		st.add_vertex(v2)


static func _build_beveled_frame_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Build left and right beveled lens housings around the nose cutout
	for side in [-1.0, 1.0]:
		var cx: float = side * 0.068
		# Back ring (sits flush against face)
		var back_ring: Array[Vector3] = [
			Vector3(cx - 0.056,  0.036, -0.022),
			Vector3(cx + 0.056,  0.036, -0.022),
			Vector3(cx + 0.062,  0.012, -0.022),
			Vector3(cx + 0.054, -0.034, -0.022),
			Vector3(cx - 0.054, -0.034, -0.022),
			Vector3(cx - 0.062,  0.012, -0.022),
		]
		# Front beveled ring (narrower X/Y, pushed forward with wrap-around Z)
		var front_ring: Array[Vector3] = [
			Vector3(cx - 0.050,  0.030, 0.018),
			Vector3(cx + 0.050,  0.030, 0.018),
			Vector3(cx + 0.056,  0.010, 0.016),
			Vector3(cx + 0.048, -0.028, 0.018),
			Vector3(cx - 0.048, -0.028, 0.018),
			Vector3(cx - 0.056,  0.010, 0.016),
		]

		# Curve outer vertices slightly backward so the goggles hug the head
		for i in range(back_ring.size()):
			var b: Vector3 = back_ring[i]
			var f: Vector3 = front_ring[i]
			var b_curve: float = absf(b.x) * absf(b.x) * 1.45
			var f_curve: float = absf(f.x) * absf(f.x) * 1.45
			back_ring[i] = Vector3(b.x, b.y, b.z - b_curve)
			front_ring[i] = Vector3(f.x, f.y, f.z - f_curve)

		var center_back := Vector3(cx, 0.0, -0.022 - cx * cx * 1.45)
		var center_front := Vector3(cx, 0.0, 0.018 - cx * cx * 1.45)

		var n_pts: int = back_ring.size()
		for i in range(n_pts):
			var j: int = (i + 1) % n_pts
			var mid_outer: Vector3 = (back_ring[i] + back_ring[j]) * 0.5
			var outward: Vector3 = (mid_outer - center_back).normalized()
			# Outer chamfered rim
			_add_quad(st, back_ring[i], back_ring[j], front_ring[j], front_ring[i], outward)
			# Front rim bevel cap (inner face sits behind lens pane)
			_add_tri(st, front_ring[i], front_ring[j], center_front, Vector3.BACK)

	# Upper brow bar linking both housings across the nose
	var brow_hw: float = 0.036
	var brow_y0: float = 0.022
	var brow_y1: float = 0.036
	var brow_z0: float = -0.020
	var brow_z1: float = 0.016
	_add_box_to_st(
		st,
		Vector3(0.0, (brow_y0 + brow_y1) * 0.5, (brow_z0 + brow_z1) * 0.5),
		Vector3(brow_hw * 2.0, brow_y1 - brow_y0, brow_z1 - brow_z0)
	)

	return st.commit()


static func _build_lens_mesh(is_left: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var side: float = -1.0 if is_left else 1.0
	var cx: float = side * 0.068
	var ring: Array[Vector3] = [
		Vector3(cx - 0.044,  0.024, 0.022),
		Vector3(cx + 0.044,  0.024, 0.022),
		Vector3(cx + 0.049,  0.008, 0.020),
		Vector3(cx + 0.042, -0.022, 0.022),
		Vector3(cx - 0.042, -0.022, 0.022),
		Vector3(cx - 0.049,  0.008, 0.020),
	]
	for i in range(ring.size()):
		var p: Vector3 = ring[i]
		var curve: float = absf(p.x) * absf(p.x) * 1.45
		ring[i] = Vector3(p.x, p.y, p.z - curve)

	# Slight convex apex for glossy metallic sheen highlight
	var apex := Vector3(cx, 0.002, 0.027 - cx * cx * 1.45)
	var n_pts: int = ring.size()
	for i in range(n_pts):
		var j: int = (i + 1) % n_pts
		var out_dir: Vector3 = ((ring[i] + ring[j]) * 0.5 - Vector3(cx, 0.0, 0.0)).normalized()
		out_dir.z = 1.0
		_add_tri(st, ring[i], ring[j], apex, out_dir.normalized())

	return st.commit()


static func _build_curved_strap_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Semi-elliptical band connecting BuckleR (+0.130, -0.020) around back of head to BuckleL (-0.130, -0.020)
	# In Head local space, Goggles sits at (0, 0.23, 0.14), so z = -0.275 reaches Head z = -0.135
	var segments: int = 10
	var rx: float = 0.132
	var rz: float = 0.255
	var center_z: float = -0.020
	var half_h: float = 0.022
	var thickness: float = 0.012
	var y_offset: float = 0.002

	var a_start: float = 0.0
	var a_end: float = PI

	for i in range(segments):
		var t0: float = float(i) / float(segments)
		var t1: float = float(i + 1) / float(segments)
		var a0: float = lerpf(a_start, a_end, t0)
		var a1: float = lerpf(a_start, a_end, t1)

		var d0 := Vector3(cos(a0) * rx, 0.0, -sin(a0) * rz)
		var d1 := Vector3(cos(a1) * rx, 0.0, -sin(a1) * rz)
		var n0 := Vector3(cos(a0), 0.0, -sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.0, -sin(a1)).normalized()
		var mid_out: Vector3 = (n0 + n1).normalized()

		var in0_b := Vector3(d0.x, y_offset - half_h, center_z + d0.z)
		var in0_t := Vector3(d0.x, y_offset + half_h, center_z + d0.z)
		var in1_b := Vector3(d1.x, y_offset - half_h, center_z + d1.z)
		var in1_t := Vector3(d1.x, y_offset + half_h, center_z + d1.z)

		var out0_b: Vector3 = in0_b + n0 * thickness
		var out0_t: Vector3 = in0_t + n0 * thickness
		var out1_b: Vector3 = in1_b + n1 * thickness
		var out1_t: Vector3 = in1_t + n1 * thickness

		# Outer band face
		_add_quad(st, out0_b, out1_b, out1_t, out0_t, mid_out)
		# Inner band face
		_add_quad(st, in0_b, in0_t, in1_t, in1_b, -mid_out)
		# Top edge
		_add_quad(st, in0_t, out0_t, out1_t, in1_t, Vector3.UP)
		# Bottom edge
		_add_quad(st, in0_b, in1_b, out1_b, out0_b, Vector3.DOWN)

	return st.commit()


static func _add_box_to_st(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var h: Vector3 = size * 0.5
	var p000 := center + Vector3(-h.x, -h.y, -h.z)
	var p100 := center + Vector3( h.x, -h.y, -h.z)
	var p110 := center + Vector3( h.x,  h.y, -h.z)
	var p010 := center + Vector3(-h.x,  h.y, -h.z)
	var p001 := center + Vector3(-h.x, -h.y,  h.z)
	var p101 := center + Vector3( h.x, -h.y,  h.z)
	var p111 := center + Vector3( h.x,  h.y,  h.z)
	var p011 := center + Vector3(-h.x,  h.y,  h.z)

	_add_quad(st, p001, p101, p111, p011, Vector3.BACK)
	_add_quad(st, p100, p000, p010, p110, Vector3.FORWARD)
	_add_quad(st, p011, p111, p110, p010, Vector3.UP)
	_add_quad(st, p000, p100, p101, p001, Vector3.DOWN)
	_add_quad(st, p101, p100, p110, p111, Vector3.RIGHT)
	_add_quad(st, p000, p001, p011, p010, Vector3.LEFT)
