extends CharacterBody3D

signal fell_and_respawned
signal jumped
signal stepped

@export var move_speed: float = 7.0
@export var jump_velocity: float = 8.2
@export var gravity: float = 20.0
@export var mouse_sensitivity: float = 0.003
@export var fall_y: float = -12.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var model: Node3D = $Model
@onready var left_arm: Node3D = $Model/LeftArmPivot
@onready var right_arm: Node3D = $Model/RightArmPivot
@onready var left_leg: Node3D = $Model/LeftLegPivot
@onready var right_leg: Node3D = $Model/RightLegPivot

var spawn_position: Vector3
var pitch: float = -0.28
var walk_time: float = 0.0
var step_timer: float = 0.0
var controls_enabled: bool = false
var celebrating: bool = false
var celebrate_time: float = 0.0
var dynamic_fall_y: float = -12.0


func _ready() -> void:
	spawn_position = global_position
	dynamic_fall_y = spawn_position.y + fall_y
	spring_arm.rotation.x = pitch


func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if enabled:
		if not OS.has_feature("web"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		velocity.x = 0.0
		velocity.z = 0.0


func set_checkpoint(pos: Vector3) -> void:
	spawn_position = pos
	dynamic_fall_y = spawn_position.y + fall_y


func set_celebrating(enabled: bool) -> void:
	celebrating = enabled
	celebrate_time = 0.0
	if enabled:
		controls_enabled = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		velocity = Vector3.ZERO
	else:
		model.position.y = 0.0


func get_camera_forward() -> Vector3:
	var fwd: Vector3 = -camera_pivot.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return Vector3(0.0, 0.0, -1.0)
	return fwd.normalized()


func reset_to_start(start_pos: Vector3) -> void:
	celebrating = false
	celebrate_time = 0.0
	spawn_position = start_pos
	dynamic_fall_y = spawn_position.y + fall_y
	velocity = Vector3.ZERO
	global_position = start_pos
	camera_pivot.rotation = Vector3.ZERO
	pitch = -0.28
	spring_arm.rotation.x = pitch
	model.rotation = Vector3.ZERO
	model.position.y = 0.0
	walk_time = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-65.0), deg_to_rad(25.0))
		spring_arm.rotation.x = pitch


func _physics_process(delta: float) -> void:
	if celebrating:
		celebrate_time += delta
		# Smooth cinematic 360° camera orbit around the victorious climber
		camera_pivot.rotate_y(delta * 0.52)
		pitch = lerp(pitch, deg_to_rad(-18.0), 3.0 * delta)
		spring_arm.rotation.x = pitch
		# Happy celebration pose: arms raised & gentle bounce
		var wave: float = sin(celebrate_time * 5.0) * 0.28
		left_arm.rotation.x = lerp(left_arm.rotation.x, -2.65 + wave, 8.0 * delta)
		right_arm.rotation.x = lerp(right_arm.rotation.x, -2.65 - wave, 8.0 * delta)
		left_leg.rotation.x = lerp(left_leg.rotation.x, 0.0, 8.0 * delta)
		right_leg.rotation.x = lerp(right_leg.rotation.x, 0.0, 8.0 * delta)
		model.position.y = abs(sin(celebrate_time * 4.2)) * 0.24
		return

	if not controls_enabled:
		_animate_character(delta, 0.0)
		return

	# Fall respawn relative to last checkpoint height
	if global_position.y < dynamic_fall_y:
		respawn()
		return

	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		jumped.emit()

	# Movement relative to camera yaw
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var cam_basis: Basis = camera_pivot.global_transform.basis
	var direction: Vector3 = cam_basis * Vector3(input_dir.x, 0.0, input_dir.y)
	direction.y = 0.0
	direction = direction.normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		var target_yaw: float = atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_yaw, min(1.0, 12.0 * delta))
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)

	move_and_slide()

	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	_animate_character(delta, horizontal_speed)


func _animate_character(delta: float, horizontal_speed: float) -> void:
	if not is_on_floor() and controls_enabled:
		# Simple airborne jump pose
		left_leg.rotation.x = lerp(left_leg.rotation.x, 0.45, 10.0 * delta)
		right_leg.rotation.x = lerp(right_leg.rotation.x, -0.35, 10.0 * delta)
		left_arm.rotation.x = lerp(left_arm.rotation.x, -0.9, 10.0 * delta)
		right_arm.rotation.x = lerp(right_arm.rotation.x, -0.7, 10.0 * delta)
		model.position.y = lerp(model.position.y, 0.0, 10.0 * delta)
	elif horizontal_speed > 0.25:
		# Walking / running swing animation
		walk_time += delta * (horizontal_speed * 1.85)
		var swing: float = sin(walk_time) * 0.72
		left_leg.rotation.x = swing
		right_leg.rotation.x = -swing
		left_arm.rotation.x = -swing * 0.85
		right_arm.rotation.x = swing * 0.85
		model.position.y = abs(sin(walk_time)) * 0.06
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.34
			stepped.emit()
	else:
		# Smooth return to idle pose
		walk_time = 0.0
		step_timer = 0.08
		left_leg.rotation.x = lerp(left_leg.rotation.x, 0.0, 10.0 * delta)
		right_leg.rotation.x = lerp(right_leg.rotation.x, 0.0, 10.0 * delta)
		left_arm.rotation.x = lerp(left_arm.rotation.x, 0.0, 10.0 * delta)
		right_arm.rotation.x = lerp(right_arm.rotation.x, 0.0, 10.0 * delta)
		model.position.y = lerp(model.position.y, 0.0, 10.0 * delta)


func respawn() -> void:
	velocity = Vector3.ZERO
	global_position = spawn_position
	fell_and_respawned.emit()
