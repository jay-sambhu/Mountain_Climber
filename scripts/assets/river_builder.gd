class_name RiverBuilder
extends RefCounted

## Builds a lush 3D mountain river (khola) with a recessed rocky riverbed,
## terraced canyon bank ledges, mid-stream protruding wet boulders, layered
## 3D rippled water wave strips, and animated 3D white-water rapids crests.
## GL Compatibility safe: uses only lightweight procedural primitives.


static func build_3d_river(
	seg_root: Node3D,
	yaw: float,
	river_width: float,
	mat_water: Material,
	mat_deep: Material,
	mat_foam: Material,
	mat_rock: Material,
	mat_rock_dark: Material
) -> Array[MeshInstance3D]:
	var animated_meshes: Array[MeshInstance3D] = []
	if seg_root == null:
		return animated_meshes

	var width: float = max(river_width, 20.0)
	var half_span: float = min(width * 0.45, 42.0)
	var deep_mat: Material = mat_deep if mat_deep != null else mat_water
	var water_mat: Material = mat_water if mat_water != null else deep_mat
	var foam_mat: Material = mat_foam if mat_foam != null else water_mat
	var rock_mat: Material = mat_rock if mat_rock != null else mat_rock_dark
	var rock_dark_mat: Material = mat_rock_dark if mat_rock_dark != null else rock_mat

	var river_root := Node3D.new()
	river_root.name = "RiverKhola3D"
	river_root.rotation.y = yaw
	seg_root.add_child(river_root)

	# 1. Recessed 3D rocky canyon riverbed (deep central trough + submerged shelves)
	var bed_trough := _make_box(
		Vector3(0.0, -2.52, 0.0),
		Vector3(width, 0.48, 5.6),
		Vector3.ZERO,
		rock_dark_mat
	)
	river_root.add_child(bed_trough)

	for side in [-1.0, 1.0]:
		var submerged_shelf := _make_box(
			Vector3(0.0, -2.26, side * 3.55),
			Vector3(width, 0.42, 2.3),
			Vector3(side * -0.14, 0.0, 0.0),
			rock_dark_mat
		)
		river_root.add_child(submerged_shelf)

	# 2. Terraced canyon riverbank ledges (3 stepped tiers on both sides)
	for side in [-1.0, 1.0]:
		var ledge_lower := _make_box(
			Vector3(0.0, -1.68, side * 4.95),
			Vector3(width, 0.85, 1.85),
			Vector3(side * -0.12, 0.0, 0.0),
			rock_dark_mat
		)
		river_root.add_child(ledge_lower)

		var ledge_mid := _make_box(
			Vector3(0.0, -1.08, side * 6.35),
			Vector3(width, 1.25, 2.15),
			Vector3(side * -0.08, 0.0, 0.0),
			rock_mat
		)
		river_root.add_child(ledge_mid)

		# Keep upper bank ledges below trail level (top y <= -0.25) and notched outside |x| > 3.85m
		# so canyon banks never clip horizontally through adjacent trail segments i-1 / i+1.
		var upper_wing_len: float = maxf(width * 0.5 - 3.85, 1.0)
		var upper_wing_cx: float = 3.85 + upper_wing_len * 0.5
		for x_sign in [-1.0, 1.0]:
			var ledge_upper := _make_box(
				Vector3(x_sign * upper_wing_cx, -1.20, side * 8.15),
				Vector3(upper_wing_len, 1.65, 2.55),
				Vector3(side * -0.06, 0.0, 0.0),
				rock_dark_mat
			)
			river_root.add_child(ledge_upper)

	# 3. Layered deep & main water volume for real depth beneath the surface
	var deep_core := _make_box(
		Vector3(0.0, -1.96, 0.0),
		Vector3(width, 0.36, 6.9),
		Vector3.ZERO,
		deep_mat
	)
	river_root.add_child(deep_core)

	var main_water := _make_box(
		Vector3(0.0, -1.72, 0.0),
		Vector3(width, 0.24, 8.6),
		Vector3.ZERO,
		water_mat
	)
	river_root.add_child(main_water)

	# Lightweight water-hazard respawn zone right at the water surface
	var hazard_area := Area3D.new()
	hazard_area.name = "RiverHazardZone"
	hazard_area.collision_layer = 0
	hazard_area.collision_mask = 1
	var hazard_col := CollisionShape3D.new()
	var hazard_box := BoxShape3D.new()
	hazard_box.size = Vector3(width, 0.8, 8.6)
	hazard_col.shape = hazard_box
	hazard_col.position = Vector3(0.0, -1.55, 0.0)
	hazard_area.add_child(hazard_col)
	hazard_area.body_entered.connect(func(body: Node) -> void:
		if body.name == "Player" and body.has_method("respawn"):
			body.respawn()
	)
	river_root.add_child(hazard_area)

	# 4. Multi-strip 3D rippled water waves (angled longitudinal strips for volume & glint)
	var wave_lanes: Array[Dictionary] = [
		{"z": -3.05, "y": -1.56, "w": 1.15, "tilt_x": 0.11, "tilt_z": 0.015, "h": 0.10, "speed": 2.4, "mat": deep_mat},
		{"z": -1.95, "y": -1.52, "w": 1.45, "tilt_x": -0.10, "tilt_z": -0.012, "h": 0.12, "speed": 3.1, "mat": water_mat},
		{"z": -0.75, "y": -1.49, "w": 1.55, "tilt_x": 0.12, "tilt_z": 0.016, "h": 0.13, "speed": 3.6, "mat": water_mat},
		{"z": 0.55, "y": -1.50, "w": 1.50, "tilt_x": -0.11, "tilt_z": -0.014, "h": 0.13, "speed": 3.4, "mat": water_mat},
		{"z": 1.85, "y": -1.53, "w": 1.38, "tilt_x": 0.09, "tilt_z": 0.012, "h": 0.11, "speed": 2.9, "mat": deep_mat},
		{"z": 3.00, "y": -1.56, "w": 1.12, "tilt_x": -0.10, "tilt_z": -0.014, "h": 0.10, "speed": 2.5, "mat": water_mat},
	]
	for idx in range(wave_lanes.size()):
		var lane: Dictionary = wave_lanes[idx]
		var strip_len: float = 10.5 + float(idx % 3) * 2.2
		var wave_count: int = 3
		for c in range(wave_count):
			var offset_x: float = (float(c) - 1.0) * 18.0 + float(idx % 2) * 3.5
			var wave_pos := Vector3(offset_x, float(lane["y"]), float(lane["z"]))
			var wave_size := Vector3(strip_len, float(lane["h"]), float(lane["w"]))
			var wave_rot := Vector3(float(lane["tilt_x"]), (float(c) - 1.0) * 0.025, float(lane["tilt_z"]))
			var wave_mesh := _make_box(wave_pos, wave_size, wave_rot, lane["mat"])
			wave_mesh.set_meta("base_x", offset_x)
			wave_mesh.set_meta("base_y", float(lane["y"]))
			wave_mesh.set_meta("flow_speed", float(lane["speed"]))
			wave_mesh.set_meta("wave_phase", float(idx) * 1.15 + float(c) * 2.05)
			wave_mesh.set_meta("is_foam", false)
			river_root.add_child(wave_mesh)
			animated_meshes.append(wave_mesh)

	# Subtle submerged river-floor cobbles visible beneath translucent water
	for bx in [-24.0, -17.0, -11.0, -6.0, 0.0, 6.0, 11.5, 18.0, 25.0]:
		if abs(bx) > half_span:
			continue
		var cobble_z: float = sin(bx * 0.7) * 2.2
		var cobble := _make_rock_mesh(0.55 + fposmod(abs(bx) * 0.07, 0.35), 0.42, rock_dark_mat)
		cobble.position = Vector3(bx, -2.18, cobble_z)
		cobble.rotation = Vector3(0.15, bx * 0.6, 0.1)
		river_root.add_child(cobble)

	# 5. Scenic bank boulder clusters along both terraced edges (keep bridge abutments clear)
	var bank_xs: Array[float] = [-36.0, -27.0, -19.0, -12.5, -7.2, 7.2, 12.5, 19.0, 27.0, 36.0]
	for bx in bank_xs:
		if abs(bx) > half_span:
			continue
		for side in [-1.0, 1.0]:
			var rock_scale: float = 0.95 + fposmod(abs(bx) * 0.045, 0.75)
			var bank_cluster := _make_boulder_cluster(rock_scale, rock_mat, rock_dark_mat)
			bank_cluster.position = Vector3(bx + side * 0.8, -0.88 + abs(bx) * 0.004, side * 5.25)
			bank_cluster.rotation.y = bx * 0.37 + side * 0.9
			river_root.add_child(bank_cluster)

	# 6. Mid-stream wet boulders protruding above the water + 3D white-water rapids crests
	var mid_boulders: Array[Dictionary] = [
		{"x": -22.5, "z": -1.35, "s": 1.15},
		{"x": -14.8, "z": 1.20, "s": 1.00},
		{"x": -9.2, "z": -0.55, "s": 1.12},
		{"x": -5.6, "z": 1.85, "s": 0.92},
		{"x": 5.8, "z": -1.65, "s": 0.98},
		{"x": 9.8, "z": 0.45, "s": 1.18},
		{"x": 15.6, "z": -1.10, "s": 1.02},
		{"x": 23.0, "z": 1.25, "s": 1.20},
	]
	for i in range(mid_boulders.size()):
		var info: Dictionary = mid_boulders[i]
		var bx: float = float(info["x"])
		if abs(bx) > half_span:
			continue
		var bz: float = float(info["z"])
		var bs: float = float(info["s"])

		var boulder := _make_boulder_cluster(bs, rock_mat, rock_dark_mat)
		boulder.position = Vector3(bx, -1.52, bz)
		boulder.rotation.y = float(i) * 1.17
		river_root.add_child(boulder)

		# Upstream bow-wave white-water crest
		var bow_pos := Vector3(bx - 0.85 * bs, -1.44, bz)
		var bow_crest := _make_prism(
			bow_pos,
			Vector3(0.55 * bs, 0.24 * bs, 1.35 * bs),
			Vector3(0.0, 0.0, -0.35),
			foam_mat
		)
		bow_crest.set_meta("base_x", bow_pos.x)
		bow_crest.set_meta("base_y", bow_pos.y)
		bow_crest.set_meta("flow_speed", 2.2)
		bow_crest.set_meta("wave_phase", float(i) * 0.9)
		bow_crest.set_meta("is_foam", true)
		bow_crest.set_meta("is_boulder_crest", true)
		river_root.add_child(bow_crest)
		animated_meshes.append(bow_crest)

		# Downstream V-wake rapids crests curling around the boulder
		for w_side in [-1.0, 1.0]:
			var wake_pos := Vector3(bx + 1.15 * bs, -1.47, bz + w_side * 0.62 * bs)
			var wake := _make_box(
				wake_pos,
				Vector3(2.2 * bs, 0.10, 0.28 * bs),
				Vector3(w_side * 0.18, w_side * -0.32, 0.04),
				foam_mat
			)
			wake.set_meta("base_x", wake_pos.x)
			wake.set_meta("base_y", wake_pos.y)
			wake.set_meta("flow_speed", 3.4)
			wake.set_meta("wave_phase", float(i) * 1.1 + w_side * 0.8)
			wake.set_meta("is_foam", true)
			wake.set_meta("is_boulder_crest", true)
			river_root.add_child(wake)
			animated_meshes.append(wake)

	# 7. Fast-moving central white-water foam streaks across the khola
	var foam_zs: Array[float] = [-2.55, -1.10, 0.20, 1.45, 2.65]
	for fi in range(foam_zs.size()):
		var fz: float = foam_zs[fi]
		var fx: float = (float(fi) - 2.0) * 1.4
		var streak_len: float = 4.6 + float(fi % 2) * 1.6
		var streak := _make_box(
			Vector3(fx, -1.43, fz),
			Vector3(streak_len, 0.07, 0.30),
			Vector3(0.08 if (fi % 2 == 0) else -0.08, 0.0, 0.02),
			foam_mat
		)
		streak.set_meta("base_x", fx)
		streak.set_meta("base_y", -1.43)
		streak.set_meta("flow_speed", 3.8 + float(fi % 3) * 0.45)
		streak.set_meta("wave_phase", float(fi) * 1.35)
		streak.set_meta("is_foam", true)
		river_root.add_child(streak)
		animated_meshes.append(streak)

	return animated_meshes


static func _make_box(pos: Vector3, size: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.position = pos
	mi.rotation = rot
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	return mi


static func _make_prism(pos: Vector3, size: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.position = pos
	mi.rotation = rot
	var pm := PrismMesh.new()
	pm.size = size
	pm.left_to_right = 0.5
	pm.material = mat
	mi.mesh = pm
	return mi


static func _make_rock_mesh(radius: float, height_scale: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0 * height_scale
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = mat
	mi.mesh = sm
	return mi


static func _make_boulder_cluster(scale_factor: float, main_mat: Material, dark_mat: Material) -> Node3D:
	var cluster := Node3D.new()
	cluster.scale = Vector3(scale_factor, scale_factor, scale_factor)

	# Wet darker base rock anchored into the riverbed
	var base_rock := _make_rock_mesh(0.92, 0.58, dark_mat)
	base_rock.position = Vector3(0.0, -0.08, 0.0)
	base_rock.rotation = Vector3(0.18, 0.42, 0.12)
	cluster.add_child(base_rock)

	# Upper protruding angular cap stone
	var cap_rock := _make_rock_mesh(0.68, 0.72, main_mat)
	cap_rock.position = Vector3(-0.18, 0.28, 0.10)
	cap_rock.rotation = Vector3(-0.22, 1.05, 0.20)
	cluster.add_child(cap_rock)

	# Secondary flanking boulder for organic silhouette
	var side_rock := _make_rock_mesh(0.50, 0.62, dark_mat)
	side_rock.position = Vector3(0.58, 0.02, -0.22)
	side_rock.rotation = Vector3(0.28, -0.75, -0.18)
	cluster.add_child(side_rock)

	return cluster
