extends Node3D

enum ObstacleType { SLIDER, SPINNER, PENDULUM }

@export var obstacle_type: ObstacleType = ObstacleType.SLIDER
@export var speed: float = 2.4
@export var move_range: float = 2.6
@export var spin_speed: float = 1.8
@export var phase: float = 0.0
@export var max_swing_angle: float = 0.78

var elapsed: float = 0.0
var hazard_node: Node3D
var base_pos: Vector3 = Vector3.ZERO


func setup_slider(radius: float, rock_mat: Material, accent_mat: Material, p_speed: float, p_range: float, p_phase: float) -> void:
	obstacle_type = ObstacleType.SLIDER
	speed = p_speed
	move_range = p_range
	phase = p_phase

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	area.body_entered.connect(_on_body_entered)

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius * 0.9
	col.shape = sphere
	area.add_child(col)

	# Low-poly faceted mountain boulder cluster (looks far more realistic than a smooth ball)
	var main_mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 1.82
	sm.radial_segments = 7
	sm.rings = 3
	sm.material = rock_mat
	main_mesh.mesh = sm
	area.add_child(main_mesh)

	# Two offset craggy rock chunks so it tumbles convincingly
	var bump1 := MeshInstance3D.new()
	var bm1 := BoxMesh.new()
	bm1.size = Vector3(radius * 0.95, radius * 0.72, radius * 0.85)
	bm1.material = accent_mat
	bump1.mesh = bm1
	bump1.position = Vector3(radius * 0.28, radius * 0.22, -radius * 0.2)
	bump1.rotation = Vector3(0.4, 0.7, 0.3)
	area.add_child(bump1)

	var bump2 := MeshInstance3D.new()
	var bm2 := BoxMesh.new()
	bm2.size = Vector3(radius * 0.82, radius * 0.65, radius * 0.92)
	bm2.material = rock_mat
	bump2.mesh = bm2
	bump2.position = Vector3(-radius * 0.3, -radius * 0.16, radius * 0.25)
	bump2.rotation = Vector3(-0.35, 0.5, 0.55)
	area.add_child(bump2)

	area.position = Vector3(0.0, radius * 0.95, 0.0)
	base_pos = area.position
	hazard_node = area
	add_child(area)


func setup_spinner(length: float, bark_mat: Material, wood_cap_mat: Material, band_mat: Material, p_spin_speed: float, p_phase: float) -> void:
	obstacle_type = ObstacleType.SPINNER
	spin_speed = p_spin_speed
	phase = p_phase

	# Sturdy wooden stump post grounded in the trail so the log doesn't float
	var stump := MeshInstance3D.new()
	var stump_mesh := CylinderMesh.new()
	stump_mesh.top_radius = 0.28
	stump_mesh.bottom_radius = 0.42
	stump_mesh.height = 0.95
	stump_mesh.radial_segments = 8
	stump_mesh.material = bark_mat
	stump.mesh = stump_mesh
	stump.position = Vector3(0.0, 0.42, 0.0)
	add_child(stump)

	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, 0.62, 0.0)
	pivot.rotation.y = phase

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	area.body_entered.connect(_on_body_entered)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length, 0.36, 0.36)
	col.shape = box
	area.add_child(col)

	# Cylindrical timber log
	var log_mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.25
	cyl.height = length
	cyl.radial_segments = 8
	cyl.material = bark_mat
	log_mesh.mesh = cyl
	log_mesh.rotation.z = PI * 0.5
	area.add_child(log_mesh)

	# Lighter cut-wood end caps
	for side in [-1.0, 1.0]:
		var cap := MeshInstance3D.new()
		var cap_cyl := CylinderMesh.new()
		cap_cyl.top_radius = 0.20
		cap_cyl.bottom_radius = 0.20
		cap_cyl.height = 0.05
		cap_cyl.radial_segments = 8
		cap_cyl.material = wood_cap_mat
		cap.mesh = cap_cyl
		cap.rotation.z = PI * 0.5
		cap.position = Vector3(side * (length * 0.5 + 0.01), 0.0, 0.0)
		area.add_child(cap)

		# Iron / rope warning band near each end
		var band := MeshInstance3D.new()
		var band_cyl := CylinderMesh.new()
		band_cyl.top_radius = 0.255
		band_cyl.bottom_radius = 0.255
		band_cyl.height = 0.16
		band_cyl.radial_segments = 8
		band_cyl.material = band_mat
		band.mesh = band_cyl
		band.rotation.z = PI * 0.5
		band.position = Vector3(side * (length * 0.34), 0.0, 0.0)
		area.add_child(band)

	# Center metal hub cap
	var hub := MeshInstance3D.new()
	var hub_cyl := CylinderMesh.new()
	hub_cyl.top_radius = 0.32
	hub_cyl.bottom_radius = 0.34
	hub_cyl.height = 0.42
	hub_cyl.radial_segments = 8
	hub_cyl.material = band_mat
	hub.mesh = hub_cyl
	area.add_child(hub)

	pivot.add_child(area)
	hazard_node = pivot
	add_child(pivot)


func setup_pendulum(frame_width: float, wood_mat: Material, rock_mat: Material, iron_mat: Material, p_speed: float, p_phase: float) -> void:
	obstacle_type = ObstacleType.PENDULUM
	speed = p_speed
	phase = p_phase
	max_swing_angle = 0.78

	var frame_h: float = 4.6
	# Sturdy rustic wooden archway holding the swinging rock
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var p_cyl := CylinderMesh.new()
		p_cyl.top_radius = 0.16
		p_cyl.bottom_radius = 0.22
		p_cyl.height = frame_h
		p_cyl.radial_segments = 7
		p_cyl.material = wood_mat
		post.mesh = p_cyl
		post.position = Vector3(side * frame_width * 0.5, frame_h * 0.5 - 0.15, 0.0)
		add_child(post)

	var cross := MeshInstance3D.new()
	var c_cyl := CylinderMesh.new()
	c_cyl.top_radius = 0.16
	c_cyl.bottom_radius = 0.16
	c_cyl.height = frame_width + 0.8
	c_cyl.radial_segments = 7
	c_cyl.material = wood_mat
	cross.mesh = c_cyl
	cross.rotation.z = PI * 0.5
	cross.position = Vector3(0.0, frame_h - 0.2, 0.0)
	add_child(cross)

	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, frame_h - 0.2, 0.0)

	# Rope / chain hanging down
	var rope_len: float = 3.2
	var rope := MeshInstance3D.new()
	var r_cyl := CylinderMesh.new()
	r_cyl.top_radius = 0.05
	r_cyl.bottom_radius = 0.05
	r_cyl.height = rope_len
	r_cyl.radial_segments = 6
	r_cyl.material = iron_mat
	rope.mesh = r_cyl
	rope.position = Vector3(0.0, -rope_len * 0.5, 0.0)
	pivot.add_child(rope)

	# Swinging boulder hazard at end of chain
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	area.body_entered.connect(_on_body_entered)
	area.position = Vector3(0.0, -rope_len, 0.0)

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.68
	col.shape = sphere
	area.add_child(col)

	var rock := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.72
	sm.height = 1.32
	sm.radial_segments = 7
	sm.rings = 3
	sm.material = rock_mat
	rock.mesh = sm
	area.add_child(rock)

	var ring := MeshInstance3D.new()
	var ring_m := CylinderMesh.new()
	ring_m.top_radius = 0.76
	ring_m.bottom_radius = 0.76
	ring_m.height = 0.14
	ring_m.radial_segments = 7
	ring_m.material = iron_mat
	ring.mesh = ring_m
	area.add_child(ring)

	pivot.add_child(area)
	hazard_node = pivot
	add_child(pivot)


func _process(delta: float) -> void:
	if hazard_node == null or not is_visible_in_tree():
		return
	elapsed += delta
	if obstacle_type == ObstacleType.SLIDER:
		var offset: float = sin(elapsed * speed + phase) * move_range
		hazard_node.position.x = base_pos.x + offset
		hazard_node.rotation.z = -offset * 1.45
		hazard_node.rotation.x = sin(elapsed * speed * 0.7 + phase) * 0.22
	elif obstacle_type == ObstacleType.PENDULUM:
		hazard_node.rotation.z = sin(elapsed * speed + phase) * max_swing_angle
	else:
		hazard_node.rotate_y(spin_speed * delta)


func _on_body_entered(body: Node) -> void:
	if body.has_method("respawn") and body.get("controls_enabled"):
		body.respawn()
