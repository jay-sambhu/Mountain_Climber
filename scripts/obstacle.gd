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


func _ready() -> void:
	add_to_group("obstacles")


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

	var obs_b = load("res://scripts/assets/obstacle_builder.gd")
	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_color = Color(0.28, 0.44, 0.24)
	moss_mat.roughness = 0.95
	var boulder: Node3D = obs_b.build_craggy_boulder(radius, rock_mat, accent_mat, moss_mat)
	area.add_child(boulder)

	area.position = Vector3(0.0, radius * 0.95, 0.0)
	base_pos = area.position
	hazard_node = area
	add_child(area)


func setup_spinner(length: float, bark_mat: Material, wood_cap_mat: Material, band_mat: Material, p_spin_speed: float, p_phase: float) -> void:
	obstacle_type = ObstacleType.SPINNER
	spin_speed = p_spin_speed
	phase = p_phase

	# Sturdy wooden stump post grounded in the trail
	var stump := MeshInstance3D.new()
	var stump_mesh := CylinderMesh.new()
	stump_mesh.top_radius = 0.28
	stump_mesh.bottom_radius = 0.44
	stump_mesh.height = 0.98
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

	var obs_b = load("res://scripts/assets/obstacle_builder.gd")
	var log_visual: Node3D = obs_b.build_timber_spinner(length, bark_mat, wood_cap_mat, band_mat)
	area.add_child(log_visual)

	pivot.add_child(area)
	hazard_node = pivot
	add_child(pivot)


func setup_pendulum(frame_width: float, wood_mat: Material, rock_mat: Material, iron_mat: Material, p_speed: float, p_phase: float) -> void:
	obstacle_type = ObstacleType.PENDULUM
	speed = p_speed
	phase = p_phase
	max_swing_angle = 0.78

	var frame_h: float = 4.6
	var obs_b = load("res://scripts/assets/obstacle_builder.gd")
	var frame_visual: Node3D = obs_b.build_pendulum_frame(frame_width, frame_h, wood_mat, iron_mat)
	add_child(frame_visual)

	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, frame_h - 0.2, 0.0)

	var rope_len: float = 3.2
	var chain: Node3D = obs_b.build_chain_links(rope_len, iron_mat)
	pivot.add_child(chain)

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

	var boulder: Node3D = obs_b.build_craggy_boulder(0.72, rock_mat, iron_mat, rock_mat)
	area.add_child(boulder)

	var ring := MeshInstance3D.new()
	var ring_m := CylinderMesh.new()
	ring_m.top_radius = 0.76
	ring_m.bottom_radius = 0.76
	ring_m.height = 0.14
	ring_m.radial_segments = 8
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
