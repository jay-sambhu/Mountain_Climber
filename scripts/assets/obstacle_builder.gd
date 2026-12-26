class_name ObstacleBuilder
extends RefCounted
## Procedural low-poly Himalayan obstacle geometry builder (Godot 4.8, GL Compatibility safe).


## Creates a MeshInstance3D with an optional material override.
static func _make_mesh_instance(mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	return mi


## Deterministic pseudo-random float in [-1.0, 1.0] from an integer hash seed.
static func _hash_signed(idx: int, seed_offset: int) -> float:
	var h: int = (idx * 374761393 + seed_offset * 668265263) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	h = h ^ (h >> 16)
	return (float(h % 20001) / 10000.0) - 1.0


## Builds a flat-shaded craggy low-poly boulder ArrayMesh by displacing an octahedron-subdivided sphere.
static func _build_faceted_rock_mesh(radius: float, radial_segs: int, rings: int, jaggedness: float, seed_val: int, squash: Vector3) -> ArrayMesh:
	# Generate grid vertices on a unit sphere with deterministic radial displacement
	var verts: Array[Vector3] = []
	for r in range(rings + 1):
		var v_frac: float = float(r) / float(rings)
		var phi: float = v_frac * PI
		var sin_phi: float = sin(phi)
		var cos_phi: float = cos(phi)
		for s in range(radial_segs):
			var theta: float = (float(s) / float(radial_segs)) * TAU
			var dir := Vector3(sin_phi * cos(theta), cos_phi, sin_phi * sin(theta))
			# Keep poles consistent so seams close cleanly
			var hash_key: int = s if (r > 0 and r < rings) else 0
			var n: float = _hash_signed(r * 97 + hash_key * 31, seed_val)
			var n2: float = _hash_signed(r * 17 + hash_key * 53, seed_val + 19)
			var disp: float = 1.0 + (n * 0.65 + n2 * 0.35) * jaggedness
			var pt := Vector3(dir.x * squash.x, dir.y * squash.y, dir.z * squash.z) * (radius * disp)
			verts.append(pt)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for r in range(rings):
		for s in range(radial_segs):
			var next_s: int = (s + 1) % radial_segs
			var i00: int = r * radial_segs + s
			var i10: int = (r + 1) * radial_segs + s
			var i01: int = r * radial_segs + next_s
			var i11: int = (r + 1) * radial_segs + next_s

			var p00: Vector3 = verts[i00]
			var p10: Vector3 = verts[i10]
			var p01: Vector3 = verts[i01]
			var p11: Vector3 = verts[i11]

			# Unshared vertices per triangle produce crisp flat-shaded low-poly facets (CW = front in Godot 4)
			if r > 0:
				_add_flat_tri(st, p00, p11, p01)
			if r < rings - 1:
				_add_flat_tri(st, p00, p10, p11)

	return st.commit()


## Emits a single unshared triangle with outward flat normal.
static func _add_flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a).normalized()
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)


## Builds a single oval forged-iron low-poly chain link ArrayMesh oriented in the X-Y plane.
static func _build_chain_link_mesh(link_height: float, link_width: float, tube_radius: float) -> ArrayMesh:
	var path_pts: Array[Vector3] = []
	var half_w: float = maxf(0.01, link_width * 0.5 - tube_radius)
	var straight_h: float = maxf(0.0, link_height - link_width)
	var half_straight: float = straight_h * 0.5
	var arc_segs: int = 4

	# Right semicircle (top to bottom) -> actually bottom to top around stadium loop
	# Top semicircle (0 to PI)
	for i in range(arc_segs + 1):
		var a: float = (float(i) / float(arc_segs)) * PI
		path_pts.append(Vector3(cos(a) * half_w, half_straight + sin(a) * half_w, 0.0))
	# Bottom semicircle (PI to TAU)
	for i in range(arc_segs + 1):
		var a: float = PI + (float(i) / float(arc_segs)) * PI
		path_pts.append(Vector3(cos(a) * half_w, -half_straight + sin(a) * half_w, 0.0))

	var tube_segs: int = 5
	var rings: Array[Array] = []
	var count: int = path_pts.size()
	for i in range(count):
		var prev_p: Vector3 = path_pts[(i - 1 + count) % count]
		var curr_p: Vector3 = path_pts[i]
		var next_p: Vector3 = path_pts[(i + 1) % count]
		var tangent: Vector3 = (next_p - prev_p).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.UP
		var normal := Vector3.BACK
		var binormal: Vector3 = tangent.cross(normal).normalized()
		normal = binormal.cross(tangent).normalized()

		var ring: Array[Vector3] = []
		for t in range(tube_segs):
			var ta: float = (float(t) / float(tube_segs)) * TAU
			var offset: Vector3 = (normal * cos(ta) + binormal * sin(ta)) * tube_radius
			ring.append(curr_p + offset)
		rings.append(ring)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(count):
		var next_i: int = (i + 1) % count
		var r0: Array = rings[i]
		var r1: Array = rings[next_i]
		for t in range(tube_segs):
			var next_t: int = (t + 1) % tube_segs
			var a: Vector3 = r0[t]
			var b: Vector3 = r1[t]
			var c: Vector3 = r1[next_t]
			var d: Vector3 = r0[next_t]
			_add_flat_tri(st, a, b, c)
			_add_flat_tri(st, a, c, d)

	return st.commit()


## Builds a multi-faceted rocky boulder cluster with jagged rock facets and subtle moss/snow flecks.
static func build_craggy_boulder(radius: float, mat_rock: Material, mat_dark: Material, mat_moss: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "CraggyBoulder"

	# Primary low-poly craggy core
	var core_mesh: ArrayMesh = _build_faceted_rock_mesh(
		radius * 0.96, 8, 4, 0.24, 17, Vector3(1.06, 0.92, 0.98)
	)
	root.add_child(_make_mesh_instance(core_mesh, mat_rock))

	# Jagged dark rock facet shards protruding at asymmetric angles
	var shard_specs := [
		{ "r": radius * 0.48, "squash": Vector3(1.25, 0.72, 0.95), "pos": Vector3(0.38, 0.24, -0.26), "rot": Vector3(0.45, 0.8, 0.28), "seed": 41, "dark": true },
		{ "r": radius * 0.44, "squash": Vector3(0.92, 0.84, 1.22), "pos": Vector3(-0.36, -0.22, 0.30), "rot": Vector3(-0.38, 0.55, 0.62), "seed": 73, "dark": true },
		{ "r": radius * 0.38, "squash": Vector3(1.18, 0.68, 0.85), "pos": Vector3(0.18, -0.34, 0.42), "rot": Vector3(0.62, -0.45, 0.32), "seed": 109, "dark": false },
		{ "r": radius * 0.36, "squash": Vector3(0.88, 1.12, 0.76), "pos": Vector3(-0.42, 0.26, -0.18), "rot": Vector3(-0.25, -0.92, -0.48), "seed": 151, "dark": true },
		{ "r": radius * 0.32, "squash": Vector3(1.30, 0.60, 0.90), "pos": Vector3(0.05, 0.46, 0.22), "rot": Vector3(0.18, 0.35, -0.40), "seed": 197, "dark": false },
	]
	for spec in shard_specs:
		var s_mesh: ArrayMesh = _build_faceted_rock_mesh(
			spec["r"], 6, 3, 0.28, spec["seed"], spec["squash"]
		)
		var mat: Material = mat_dark if spec["dark"] else mat_rock
		var pos: Vector3 = spec["pos"] * radius
		root.add_child(_make_mesh_instance(s_mesh, mat, pos, spec["rot"]))

	# Subtle moss / snow flecks clinging to upper-side ledges
	var fleck_specs := [
		{ "size": Vector3(0.52, 0.12, 0.44), "pos": Vector3(0.12, 0.74, -0.10), "rot": Vector3(0.14, 0.42, -0.18) },
		{ "size": Vector3(0.38, 0.10, 0.34), "pos": Vector3(-0.34, 0.62, 0.22), "rot": Vector3(-0.24, 0.85, 0.22) },
		{ "size": Vector3(0.30, 0.09, 0.28), "pos": Vector3(0.42, 0.48, 0.26), "rot": Vector3(0.28, -0.55, -0.36) },
		{ "size": Vector3(0.26, 0.08, 0.24), "pos": Vector3(-0.14, 0.56, -0.46), "rot": Vector3(-0.32, 0.20, 0.12) },
	]
	for fspec in fleck_specs:
		var fm := CylinderMesh.new()
		var fsize: Vector3 = fspec["size"] * radius
		fm.top_radius = fsize.x * 0.45
		fm.bottom_radius = fsize.x * 0.58
		fm.height = fsize.y
		fm.radial_segments = 6
		var fleck_mi: MeshInstance3D = _make_mesh_instance(fm, mat_moss, fspec["pos"] * radius, fspec["rot"])
		fleck_mi.scale = Vector3(1.0, 1.0, fsize.z / maxf(0.001, fsize.x))
		root.add_child(fleck_mi)

	return root


## Builds a carved cylindrical timber log with bark rings, double iron warning bands with rivets, and cut-wood end caps.
static func build_timber_spinner(length: float, mat_bark: Material, mat_cap: Material, mat_iron: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "TimberSpinner"

	var base_r: float = 0.23

	# Main carved low-poly timber log aligned along the X axis
	var log_cyl := CylinderMesh.new()
	log_cyl.top_radius = base_r * 0.96
	log_cyl.bottom_radius = base_r * 1.04
	log_cyl.height = length
	log_cyl.radial_segments = 10
	root.add_child(_make_mesh_instance(log_cyl, mat_bark, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5)))

	# Raised bark rings / carved timber ridges along the log for silhouette texture
	var ring_offsets := [-0.43, -0.22, -0.11, 0.11, 0.22, 0.43]
	for idx in range(ring_offsets.size()):
		var ring_cyl := CylinderMesh.new()
		var bulge: float = 1.09 + (0.04 if idx % 2 == 0 else 0.0)
		ring_cyl.top_radius = base_r * bulge
		ring_cyl.bottom_radius = base_r * (bulge + 0.02)
		ring_cyl.height = 0.11
		ring_cyl.radial_segments = 10
		var rx: float = ring_offsets[idx] * length
		var twist: float = float(idx) * 0.31
		root.add_child(_make_mesh_instance(ring_cyl, mat_bark, Vector3(rx, 0.0, 0.0), Vector3(twist, 0.0, PI * 0.5)))

	# Shared low-poly rivet mesh
	var rivet_mesh := BoxMesh.new()
	rivet_mesh.size = Vector3(0.045, 0.045, 0.045)

	# Double iron warning bands with rivets + cut-wood end caps on both sides
	for side in [-1.0, 1.0]:
		var band_positions := [length * 0.30, length * 0.39]
		for b_idx in range(band_positions.size()):
			var bx: float = side * band_positions[b_idx]
			var band_cyl := CylinderMesh.new()
			var band_r: float = base_r + 0.036
			band_cyl.top_radius = band_r
			band_cyl.bottom_radius = band_r
			band_cyl.height = 0.105
			band_cyl.radial_segments = 10
			root.add_child(_make_mesh_instance(band_cyl, mat_iron, Vector3(bx, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5)))

			# Ring of rivets around each iron warning band
			var rivet_count: int = 8
			for r_i in range(rivet_count):
				var ang: float = (float(r_i) / float(rivet_count)) * TAU + (0.2 if b_idx == 1 else 0.0)
				var ry: float = cos(ang) * (band_r + 0.014)
				var rz: float = sin(ang) * (band_r + 0.014)
				root.add_child(_make_mesh_instance(rivet_mesh, mat_iron, Vector3(bx, ry, rz), Vector3(ang, 0.0, 0.0)))

		# Outer bark rim lip at log end
		var rim_x: float = side * (length * 0.5 - 0.025)
		var rim_cyl := CylinderMesh.new()
		rim_cyl.top_radius = base_r * 1.06
		rim_cyl.bottom_radius = base_r * 1.06
		rim_cyl.height = 0.06
		rim_cyl.radial_segments = 10
		root.add_child(_make_mesh_instance(rim_cyl, mat_bark, Vector3(rim_x, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5)))

		# Cut-wood light end cap disc
		var cap_x: float = side * (length * 0.5 + 0.012)
		var cap_cyl := CylinderMesh.new()
		cap_cyl.top_radius = base_r * 0.90
		cap_cyl.bottom_radius = base_r * 0.90
		cap_cyl.height = 0.045
		cap_cyl.radial_segments = 10
		root.add_child(_make_mesh_instance(cap_cyl, mat_cap, Vector3(cap_x, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5)))

		# Recessed inner growth-ring boss on end cap
		var core_x: float = side * (length * 0.5 + 0.032)
		var core_cyl := CylinderMesh.new()
		core_cyl.top_radius = base_r * 0.42
		core_cyl.bottom_radius = base_r * 0.46
		core_cyl.height = 0.02
		core_cyl.radial_segments = 8
		root.add_child(_make_mesh_instance(core_cyl, mat_bark, Vector3(core_x, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5)))

		# Small iron pin bolt right in the center of the cut-wood end cap
		var bolt_x: float = side * (length * 0.5 + 0.045)
		var bolt_cyl := CylinderMesh.new()
		bolt_cyl.top_radius = 0.045
		bolt_cyl.bottom_radius = 0.045
		bolt_cyl.height = 0.03
		bolt_cyl.radial_segments = 6
		root.add_child(_make_mesh_instance(bolt_cyl, mat_iron, Vector3(bolt_x, 0.0, 0.0), Vector3(0.0, 0.0, PI * 0.5)))

	# Heavy center reinforced iron hub housing
	var hub_cyl := CylinderMesh.new()
	hub_cyl.top_radius = 0.31
	hub_cyl.bottom_radius = 0.34
	hub_cyl.height = 0.44
	hub_cyl.radial_segments = 10
	root.add_child(_make_mesh_instance(hub_cyl, mat_iron))

	# Upper and lower flange rings on hub
	for fy in [-0.19, 0.19]:
		var flange := CylinderMesh.new()
		flange.top_radius = 0.38
		flange.bottom_radius = 0.38
		flange.height = 0.06
		flange.radial_segments = 10
		root.add_child(_make_mesh_instance(flange, mat_iron, Vector3(0.0, fy, 0.0)))

	# Center axle cap nut
	var nut := CylinderMesh.new()
	nut.top_radius = 0.14
	nut.bottom_radius = 0.16
	nut.height = 0.10
	nut.radial_segments = 6
	root.add_child(_make_mesh_instance(nut, mat_iron, Vector3(0.0, 0.25, 0.0)))

	# Hub rivets around the middle collar
	for r_i in range(6):
		var ang: float = (float(r_i) / 6.0) * TAU
		var rx: float = cos(ang) * 0.34
		var rz: float = sin(ang) * 0.34
		root.add_child(_make_mesh_instance(rivet_mesh, mat_iron, Vector3(rx, 0.0, rz), Vector3(0.0, -ang, 0.0)))

	return root


## Helper that creates a wooden beam oriented from point a to point b.
static func _make_strut(a: Vector3, b: Vector3, r_top: float, r_bot: float, mat: Material, radial_segs: int = 7) -> MeshInstance3D:
	var diff: Vector3 = b - a
	var seg_len: float = diff.length()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r_top
	cyl.bottom_radius = r_bot
	cyl.height = seg_len
	cyl.radial_segments = radial_segs

	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	if mat != null:
		mi.material_override = mat
	mi.position = (a + b) * 0.5
	if seg_len > 0.0001:
		var dir: Vector3 = diff / seg_len
		var quat := Quaternion(Vector3.UP, dir)
		mi.basis = Basis(quat)
	return mi


## Builds a braced rustic wooden A-frame archway with diagonal knee braces, crossbeam, iron mounting bracket, and solid base shoes.
static func build_pendulum_frame(frame_width: float, frame_h: float, mat_wood: Material, mat_iron: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "PendulumFrame"

	var half_w: float = frame_width * 0.5
	var top_y: float = frame_h - 0.2
	var base_y: float = -0.18
	var splay_z: float = 0.88 # Front-to-back half-spread of each A-frame leg pair
	var tie_y: float = frame_h * 0.36

	# Shared iron bolt mesh
	var bolt_mesh := BoxMesh.new()
	bolt_mesh.size = Vector3(0.06, 0.06, 0.06)

	for side in [-1.0, 1.0]:
		var x_pos: float = side * half_w
		var apex := Vector3(x_pos, top_y + 0.04, 0.0)

		for z_sign in [-1.0, 1.0]:
			var foot := Vector3(x_pos + side * 0.22, base_y, z_sign * splay_z)
			var leg_top := apex + Vector3(0.0, 0.0, z_sign * 0.08)

			# Angled A-frame leg
			root.add_child(_make_strut(foot, leg_top, 0.145, 0.195, mat_wood, 7))

			# Solid base shoe block + iron anchor strap at ground contact
			var shoe := BoxMesh.new()
			shoe.size = Vector3(0.56, 0.28, 0.56)
			root.add_child(_make_mesh_instance(shoe, mat_iron, Vector3(foot.x, base_y + 0.10, foot.z)))

			var foot_collar := BoxMesh.new()
			foot_collar.size = Vector3(0.42, 0.22, 0.42)
			root.add_child(_make_mesh_instance(foot_collar, mat_wood, Vector3(foot.x, base_y + 0.30, foot.z)))

		# Horizontal tie beam spanning between the front and rear A-frame legs
		var t_frac: float = (tie_y - base_y) / maxf(0.01, top_y - base_y)
		var tie_x: float = x_pos + side * 0.22 * (1.0 - t_frac)
		var tie_z: float = splay_z * (1.0 - t_frac) + 0.06
		var tie_a := Vector3(tie_x, tie_y, -tie_z)
		var tie_b := Vector3(tie_x, tie_y, tie_z)
		root.add_child(_make_strut(tie_a, tie_b, 0.11, 0.11, mat_wood, 6))

		# Upper collar strap tying the A-frame apex together beneath the crossbeam
		var apex_collar := BoxMesh.new()
		apex_collar.size = Vector3(0.38, 0.34, 0.46)
		root.add_child(_make_mesh_instance(apex_collar, mat_iron, Vector3(x_pos, top_y - 0.14, 0.0)))

		# Bolt rivets on the apex iron collar
		for z_s in [-1.0, 1.0]:
			root.add_child(_make_mesh_instance(bolt_mesh, mat_iron, Vector3(x_pos - side * 0.20, top_y - 0.14, z_s * 0.13)))

		# Diagonal knee brace from A-frame side up to the underside of the overhead crossbeam
		var brace_start := Vector3(x_pos, top_y - 1.25, 0.0)
		var brace_end := Vector3(x_pos - side * 1.08, top_y - 0.04, 0.0)
		root.add_child(_make_strut(brace_start, brace_end, 0.115, 0.125, mat_wood, 6))

		# Secondary iron strap at the knee brace ends
		var brace_strap := BoxMesh.new()
		brace_strap.size = Vector3(0.24, 0.24, 0.28)
		root.add_child(_make_mesh_instance(brace_strap, mat_iron, brace_end + Vector3(0.0, 0.02, 0.0)))
		root.add_child(_make_mesh_instance(brace_strap, mat_iron, brace_start))

	# Heavy main overhead crossbeam
	var beam_len: float = frame_width + 1.15
	var cross_cyl := CylinderMesh.new()
	cross_cyl.top_radius = 0.175
	cross_cyl.bottom_radius = 0.175
	cross_cyl.height = beam_len
	cross_cyl.radial_segments = 8
	root.add_child(_make_mesh_instance(cross_cyl, mat_wood, Vector3(0.0, top_y, 0.0), Vector3(0.0, 0.0, PI * 0.5)))

	# Decorative iron end-cap bands on the crossbeam overhangs
	for side in [-1.0, 1.0]:
		var cap_band := CylinderMesh.new()
		cap_band.top_radius = 0.195
		cap_band.bottom_radius = 0.195
		cap_band.height = 0.12
		cap_band.radial_segments = 8
		root.add_child(_make_mesh_instance(cap_band, mat_iron, Vector3(side * (beam_len * 0.5 - 0.10), top_y, 0.0), Vector3(0.0, 0.0, PI * 0.5)))

	# Center iron mounting bracket saddle wrapping the crossbeam at x = 0
	var saddle := BoxMesh.new()
	saddle.size = Vector3(0.54, 0.44, 0.46)
	root.add_child(_make_mesh_instance(saddle, mat_iron, Vector3(0.0, top_y, 0.0)))

	# Side clamping straps on mounting bracket with bolts
	for bx in [-0.28, 0.28]:
		var strap := CylinderMesh.new()
		strap.top_radius = 0.205
		strap.bottom_radius = 0.205
		strap.height = 0.08
		strap.radial_segments = 8
		root.add_child(_make_mesh_instance(strap, mat_iron, Vector3(bx, top_y, 0.0), Vector3(0.0, 0.0, PI * 0.5)))

	# Downward clevis ears holding the pendulum chain pivot pin
	for ez in [-0.11, 0.11]:
		var ear := BoxMesh.new()
		ear.size = Vector3(0.24, 0.30, 0.07)
		root.add_child(_make_mesh_instance(ear, mat_iron, Vector3(0.0, top_y - 0.24, ez)))

	# Horizontal pivot axle pin inside the clevis ears
	var pin := CylinderMesh.new()
	pin.top_radius = 0.065
	pin.bottom_radius = 0.065
	pin.height = 0.36
	pin.radial_segments = 8
	root.add_child(_make_mesh_instance(pin, mat_iron, Vector3(0.0, top_y - 0.30, 0.0), Vector3(PI * 0.5, 0.0, 0.0)))

	# Bracket top bolts
	for bx in [-0.18, 0.18]:
		for bz in [-0.14, 0.14]:
			root.add_child(_make_mesh_instance(bolt_mesh, mat_iron, Vector3(bx, top_y + 0.22, bz)))

	return root


## Builds alternating interlocking low-poly forged iron chain links hanging from y = 0 down to y = -length.
static func build_chain_links(length: float, mat_iron: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "ChainLinks"

	var safe_len: float = maxf(0.25, length)
	var link_height: float = 0.28
	var link_width: float = 0.16
	var tube_radius: float = 0.032

	# Pitch chosen so each link visibly interlocks inside the eye of its neighbor
	var pitch: float = link_height - tube_radius * 2.6
	var link_count: int = maxi(2, int(ceil(safe_len / pitch)))
	var actual_pitch: float = safe_len / float(link_count)

	# Build a single shared low-poly oval link mesh reused for every link
	var link_mesh: ArrayMesh = _build_chain_link_mesh(link_height, link_width, tube_radius)

	# Top forged shackle collar at y = 0
	var top_collar := CylinderMesh.new()
	top_collar.top_radius = 0.095
	top_collar.bottom_radius = 0.095
	top_collar.height = 0.09
	top_collar.radial_segments = 8
	root.add_child(_make_mesh_instance(top_collar, mat_iron, Vector3(0.0, -0.02, 0.0)))

	# Alternating interlocking chain links down to -safe_len
	for i in range(link_count):
		var cy: float = -actual_pitch * (float(i) + 0.5)
		var yaw: float = (PI * 0.5) if (i % 2 == 1) else 0.0
		root.add_child(_make_mesh_instance(link_mesh, mat_iron, Vector3(0.0, cy, 0.0), Vector3(0.0, yaw, 0.0)))

	# Bottom anchor shackle collar meeting the boulder
	var bot_collar := CylinderMesh.new()
	bot_collar.top_radius = 0.105
	bot_collar.bottom_radius = 0.125
	bot_collar.height = 0.11
	bot_collar.radial_segments = 8
	root.add_child(_make_mesh_instance(bot_collar, mat_iron, Vector3(0.0, -safe_len + 0.02, 0.0)))

	return root
