extends Node3D

enum ObstacleType { SLIDER, SPINNER }

@export var obstacle_type: ObstacleType = ObstacleType.SLIDER
@export var speed: float = 2.4
@export var move_range: float = 2.6
@export var spin_speed: float = 1.8
@export var phase: float = 0.0

var elapsed: float = 0.0
var hazard_node: Node3D
var base_pos: Vector3 = Vector3.ZERO


func setup_slider(radius: float, mat: Material, p_speed: float, p_range: float, p_phase: float) -> void:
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
	sphere.radius = radius * 0.92
	col.shape = sphere
	area.add_child(col)

	var mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = mat
	mesh.mesh = sm
	area.add_child(mesh)

	area.position = Vector3(0.0, radius, 0.0)
	base_pos = area.position
	hazard_node = area
	add_child(area)


func setup_spinner(length: float, mat: Material, p_spin_speed: float, p_phase: float) -> void:
	obstacle_type = ObstacleType.SPINNER
	spin_speed = p_spin_speed
	phase = p_phase

	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, 0.55, 0.0)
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

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(length, 0.4, 0.4)
	bm.material = mat
	mesh.mesh = bm
	area.add_child(mesh)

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
		hazard_node.rotation.z = -offset * 1.4
	else:
		hazard_node.rotate_y(spin_speed * delta)


func _on_body_entered(body: Node) -> void:
	if body.has_method("respawn") and body.get("controls_enabled"):
		body.respawn()
