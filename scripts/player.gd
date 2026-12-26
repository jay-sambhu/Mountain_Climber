extends CharacterBody3D

signal fell_and_respawned
signal jumped
signal stepped

@export var move_speed: float = 7.0
@export var sprint_speed: float = 9.6
@export var jump_velocity: float = 8.6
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
@onready var left_glove: MeshInstance3D = $Model/LeftArmPivot/Glove
@onready var right_glove: MeshInstance3D = $Model/RightArmPivot/Glove
@onready var left_boot: MeshInstance3D = $Model/LeftLegPivot/Boot
@onready var right_boot: MeshInstance3D = $Model/RightLegPivot/Boot
@onready var left_sole: MeshInstance3D = $Model/LeftLegPivot/Sole
@onready var right_sole: MeshInstance3D = $Model/RightLegPivot/Sole
@onready var backpack: MeshInstance3D = $Model/Backpack

var bag_patch: MeshInstance3D
var spawn_position: Vector3
var pitch: float = -0.28
var walk_time: float = 0.0
var step_timer: float = 0.0
var controls_enabled: bool = false
var celebrating: bool = false
var celebrate_time: float = 0.0
var dynamic_fall_y: float = -12.0
var touch_move: Vector2 = Vector2.ZERO
var touch_sprint: bool = false
var touch_jump_queued: bool = false
var auto_jump_enabled: bool = false
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var auto_jump_cooldown: float = 0.0


func _ready() -> void:
	floor_max_angle = deg_to_rad(54.0)
	floor_snap_length = 0.35
	_ensure_extra_controls()
	spawn_position = global_position
	dynamic_fall_y = spawn_position.y + fall_y
	spring_arm.rotation.x = pitch
	_setup_bag_patch()


func _ensure_extra_controls() -> void:
	# Ensure Arrow keys & Shift work alongside WASD
	var bindings: Dictionary = {
		"move_forward": KEY_UP,
		"move_backward": KEY_DOWN,
		"move_left": KEY_LEFT,
		"move_right": KEY_RIGHT,
	}
	for action_name in bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var key_code: Key = bindings[action_name]
		var already: bool = false
		for ev in InputMap.action_get_events(action_name):
			if ev is InputEventKey and (ev.keycode == key_code or ev.physical_keycode == key_code):
				already = true
				break
		if not already:
			var kev := InputEventKey.new()
			kev.keycode = key_code
			kev.physical_keycode = key_code
			InputMap.action_add_event(action_name, kev)
	if not InputMap.has_action("sprint"):
		InputMap.add_action("sprint")
		var sk := InputEventKey.new()
		sk.keycode = KEY_SHIFT
		sk.physical_keycode = KEY_SHIFT
		InputMap.action_add_event("sprint", sk)


func set_mouse_sensitivity(val: float) -> void:
	mouse_sensitivity = clamp(val, 0.001, 0.008)


func set_touch_move(dir: Vector2) -> void:
	touch_move = dir


func set_touch_sprint(active: bool) -> void:
	touch_sprint = active


func trigger_touch_jump() -> void:
	touch_jump_queued = true


func set_auto_jump_enabled(enabled: bool) -> void:
	auto_jump_enabled = enabled


func rotate_camera_by(dx: float, dy: float) -> void:
	camera_pivot.rotate_y(-dx * mouse_sensitivity)
	pitch = clamp(pitch - dy * mouse_sensitivity, deg_to_rad(-65.0), deg_to_rad(25.0))
	spring_arm.rotation.x = pitch


func _setup_bag_patch() -> void:
	if backpack == null:
		return
	bag_patch = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.24)
	bag_patch.mesh = quad
	bag_patch.position = Vector3(0.0, 0.02, 0.095)
	backpack.add_child(bag_patch)
	set_bag_skin("nepal")


func set_bag_skin(bag_id: String) -> void:
	var flag_lib = load("res://scripts/flag_library.gd")
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = flag_lib.get_flag_texture(bag_id)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.65
	if bag_patch != null:
		bag_patch.material_override = mat
	# Tint backpack body with matching subtle country accent
	if backpack != null:
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = flag_lib.get_pack_tint(bag_id)
		bmat.roughness = 0.82
		backpack.material_override = bmat


func set_boot_skin(boot_id: String) -> void:
	var gear = load("res://scripts/gear_catalog.gd")
	var info: Dictionary = gear.get_boot_info(boot_id)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = info["color"]
	bmat.roughness = 0.82
	var smat := StandardMaterial3D.new()
	smat.albedo_color = info["sole"]
	smat.roughness = 0.90
	if left_boot:
		left_boot.material_override = bmat
	if right_boot:
		right_boot.material_override = bmat
	if left_sole:
		left_sole.material_override = smat
	if right_sole:
		right_sole.material_override = smat


func set_glove_skin(glove_id: String) -> void:
	var gear = load("res://scripts/gear_catalog.gd")
	var info: Dictionary = gear.get_glove_info(glove_id)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = info["color"]
	gmat.roughness = 0.86
	if left_glove:
		left_glove.material_override = gmat
	if right_glove:
		right_glove.material_override = gmat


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
		rotate_camera_by(event.relative.x, event.relative.y)
	elif event is InputEventScreenDrag:
		rotate_camera_by(event.relative.x * 1.6, event.relative.y * 1.6)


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

	# Coyote time & jump buffer make jumping feel crisp and forgiving!
	if is_on_floor():
		coyote_timer = 0.12
	else:
		coyote_timer = max(0.0, coyote_timer - delta)
		velocity.y -= gravity * delta

	if auto_jump_cooldown > 0.0:
		auto_jump_cooldown = max(0.0, auto_jump_cooldown - delta)

	var wants_jump: bool = Input.is_action_just_pressed("jump") or touch_jump_queued
	touch_jump_queued = false
	if wants_jump:
		jump_buffer_timer = 0.12
	else:
		jump_buffer_timer = max(0.0, jump_buffer_timer - delta)

	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		jumped.emit()

	# Movement relative to camera yaw (keyboard WASD/Arrows OR analog virtual joystick)
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var analog_strength: float = 1.0
	if touch_move.length_squared() > 0.01:
		input_dir = touch_move
		analog_strength = clamp(touch_move.length(), 0.25, 1.0)
	var cam_basis: Basis = camera_pivot.global_transform.basis
	var direction: Vector3 = cam_basis * Vector3(input_dir.x, 0.0, input_dir.y)
	direction.y = 0.0
	direction = direction.normalized()

	var is_sprinting: bool = Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT) or touch_sprint
	var current_speed: float = (sprint_speed if is_sprinting else move_speed) * analog_strength

	if direction != Vector3.ZERO:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		# Effortless stair-climb assist on stone stairs (works with joystick OR Shift+W/Up!)
		if is_on_floor() and is_on_wall():
			if auto_jump_enabled and auto_jump_cooldown <= 0.0:
				velocity.y = jump_velocity
				auto_jump_cooldown = 0.35
				coyote_timer = 0.0
				jumped.emit()
			else:
				velocity.y = max(velocity.y, 4.6 if is_sprinting else 3.8)
		var target_yaw: float = atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_yaw, min(1.0, 12.0 * delta))
	else:
		velocity.x = move_toward(velocity.x, 0.0, current_speed)
		velocity.z = move_toward(velocity.z, 0.0, current_speed)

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
