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
@onready var climber_model: Node3D = $Model/ClimberModel

var torso: Node3D
var backpack: Node3D
var backpack_body: MeshInstance3D
var head: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_glove: MeshInstance3D
var right_glove: MeshInstance3D
var left_boot: MeshInstance3D
var right_boot: MeshInstance3D
var left_boot_toe: MeshInstance3D
var right_boot_toe: MeshInstance3D
var left_sole: MeshInstance3D
var right_sole: MeshInstance3D

var torso_base_pos: Vector3 = Vector3.ZERO
var head_base_pos: Vector3 = Vector3.ZERO
var backpack_base_pos: Vector3 = Vector3.ZERO

var bag_patch: MeshInstance3D
var spawn_position: Vector3
var pitch: float = -0.28
var walk_time: float = 0.0
var idle_time: float = 0.0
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
var _mouse_drag_looking: bool = false


func _ready() -> void:
	floor_max_angle = deg_to_rad(54.0)
	floor_snap_length = 0.35
	_ensure_extra_controls()
	_bind_character_nodes()
	spawn_position = global_position
	dynamic_fall_y = spawn_position.y + fall_y
	spring_arm.rotation.x = pitch
	_setup_bag_patch()


func _bind_character_nodes() -> void:
	if climber_model == null:
		return
	torso = climber_model.find_child("Torso", true, false) as Node3D
	backpack = climber_model.find_child("Backpack", true, false) as Node3D
	backpack_body = climber_model.find_child("Backpack_0", true, false) as MeshInstance3D
	head = climber_model.find_child("Head", true, false) as Node3D
	left_arm = climber_model.find_child("LeftArm", true, false) as Node3D
	right_arm = climber_model.find_child("RightArm", true, false) as Node3D
	left_leg = climber_model.find_child("LeftLeg", true, false) as Node3D
	right_leg = climber_model.find_child("RightLeg", true, false) as Node3D

	left_glove = climber_model.find_child("LeftArm_2", true, false) as MeshInstance3D
	right_glove = climber_model.find_child("RightArm_2", true, false) as MeshInstance3D
	left_boot = climber_model.find_child("LeftLeg_2", true, false) as MeshInstance3D
	left_boot_toe = climber_model.find_child("LeftLeg_3", true, false) as MeshInstance3D
	right_boot = climber_model.find_child("RightLeg_2", true, false) as MeshInstance3D
	right_boot_toe = climber_model.find_child("RightLeg_3", true, false) as MeshInstance3D
	left_sole = climber_model.find_child("LeftLeg_4", true, false) as MeshInstance3D
	right_sole = climber_model.find_child("RightLeg_4", true, false) as MeshInstance3D

	if torso != null:
		torso_base_pos = torso.position
	if head != null:
		head_base_pos = head.position
	if backpack != null:
		backpack_base_pos = backpack.position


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
	if backpack_body == null:
		return
	bag_patch = MeshInstance3D.new()
	bag_patch.name = "FlagPatch"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.30, 0.22)
	bag_patch.mesh = quad
	bag_patch.position = Vector3(0.0, -0.02, -0.188)
	# Face -Z in GLB local space so after ClimberModel's 180 deg Y rotation
	# the flag faces straight at the third-person camera without mirroring.
	bag_patch.rotation.y = PI
	backpack_body.add_child(bag_patch)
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
	if backpack_body != null:
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = flag_lib.get_pack_tint(bag_id)
		bmat.roughness = 0.82
		backpack_body.material_override = bmat


func set_boot_skin(boot_id: String) -> void:
	var gear = load("res://scripts/gear_catalog.gd")
	var info: Dictionary = gear.get_boot_info(boot_id)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = info["color"]
	bmat.roughness = 0.82
	var smat := StandardMaterial3D.new()
	smat.albedo_color = info["sole"]
	smat.roughness = 0.90
	for boot_mesh in [left_boot, left_boot_toe, right_boot, right_boot_toe]:
		if boot_mesh != null:
			boot_mesh.material_override = bmat
	for sole_mesh in [left_sole, right_sole]:
		if sole_mesh != null:
			sole_mesh.material_override = smat


func attach_detailed_gear(goggles_style: String = "alpine_amber") -> void:
	# Mount low-poly ski goggles onto Head & subtle cuffs/crampon accents onto gloves/boots
	var gog_lib = load("res://scripts/assets/goggles_builder.gd")
	var gm_lib = load("res://scripts/assets/gear_meshes.gd")
	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.68, 0.72, 0.76)
	metal_mat.metallic = 0.7
	metal_mat.roughness = 0.35
	var cuff_mat := StandardMaterial3D.new()
	cuff_mat.albedo_color = Color(0.18, 0.20, 0.24)
	cuff_mat.roughness = 0.88
	if head != null and head.find_child("MountaineeringGoggles", false, false) == null:
		var gog: Node3D = gog_lib.build_goggles(goggles_style)
		gog.name = "MountaineeringGoggles"
		head.add_child(gog)
	for g_node in [left_glove, right_glove]:
		if g_node != null:
			gm_lib.add_glove_cuff(g_node, cuff_mat)
	for b_node in [left_boot, right_boot]:
		if b_node != null:
			gm_lib.add_boot_details(b_node, metal_mat)


func set_glove_skin(glove_id: String) -> void:
	var gear = load("res://scripts/gear_catalog.gd")
	var info: Dictionary = gear.get_glove_info(glove_id)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = info["color"]
	gmat.roughness = 0.86
	if left_glove != null:
		left_glove.material_override = gmat
	if right_glove != null:
		right_glove.material_override = gmat


func _clear_input_state() -> void:
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	auto_jump_cooldown = 0.0
	touch_move = Vector2.ZERO
	touch_sprint = false
	touch_jump_queued = false
	_mouse_drag_looking = false


func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if enabled:
		if not OS.has_feature("web") and not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		velocity.x = 0.0
		velocity.z = 0.0
		_clear_input_state()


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
	_clear_input_state()
	global_position = start_pos
	camera_pivot.rotation = Vector3.ZERO
	pitch = -0.28
	spring_arm.rotation.x = pitch
	model.rotation = Vector3.ZERO
	model.position.y = 0.0
	walk_time = 0.0
	idle_time = 0.0
	_reset_limb_poses()


func _reset_limb_poses() -> void:
	if left_arm != null:
		left_arm.rotation = Vector3.ZERO
	if right_arm != null:
		right_arm.rotation = Vector3.ZERO
	if left_leg != null:
		left_leg.rotation = Vector3.ZERO
	if right_leg != null:
		right_leg.rotation = Vector3.ZERO
	if torso != null:
		torso.rotation = Vector3.ZERO
		torso.position = torso_base_pos
	if head != null:
		head.rotation = Vector3.ZERO
		head.position = head_base_pos
	if backpack != null:
		backpack.rotation = Vector3.ZERO
		backpack.position = backpack_base_pos


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseButton:
		if OS.has_feature("web") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
				_mouse_drag_looking = event.pressed
		elif event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _mouse_drag_looking):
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
		# Happy celebration pose: arms raised & gentle bounce (GLB faces +Z so negative X swings forward/up)
		var wave: float = sin(celebrate_time * 5.2) * 0.26
		var bounce: float = abs(sin(celebrate_time * 4.4))
		if left_arm != null:
			left_arm.rotation.x = lerp(left_arm.rotation.x, -2.68 + wave, 8.0 * delta)
			left_arm.rotation.z = lerp(left_arm.rotation.z, 0.22 + wave * 0.25, 8.0 * delta)
		if right_arm != null:
			right_arm.rotation.x = lerp(right_arm.rotation.x, -2.68 - wave, 8.0 * delta)
			right_arm.rotation.z = lerp(right_arm.rotation.z, -0.22 + wave * 0.25, 8.0 * delta)
		if left_leg != null:
			left_leg.rotation.x = lerp(left_leg.rotation.x, -0.10 * bounce, 8.0 * delta)
		if right_leg != null:
			right_leg.rotation.x = lerp(right_leg.rotation.x, 0.10 * bounce, 8.0 * delta)
		if torso != null:
			torso.rotation.x = lerp(torso.rotation.x, -0.04, 6.0 * delta)
		if backpack != null:
			backpack.rotation.x = lerp(backpack.rotation.x, -0.04, 6.0 * delta)
		if head != null:
			head.rotation.y = lerp(head.rotation.y, sin(celebrate_time * 2.2) * 0.18, 6.0 * delta)
			head.rotation.x = lerp(head.rotation.x, -0.08, 6.0 * delta)
		model.position.y = bounce * 0.24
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
			elif _can_stair_step(direction):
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
	# GLB faces +Z locally: for hanging limbs (-Y), negative rotation.x swings forward (+Z).
	# For upright torso/head (+Y), positive rotation.x leans forward (+Z).
	if not is_on_floor() and controls_enabled:
		# Airborne jump pose
		if left_leg != null:
			left_leg.rotation.x = lerp(left_leg.rotation.x, -0.45, 10.0 * delta)
		if right_leg != null:
			right_leg.rotation.x = lerp(right_leg.rotation.x, 0.35, 10.0 * delta)
		if left_arm != null:
			left_arm.rotation.x = lerp(left_arm.rotation.x, -0.92, 10.0 * delta)
			left_arm.rotation.z = lerp(left_arm.rotation.z, 0.14, 10.0 * delta)
		if right_arm != null:
			right_arm.rotation.x = lerp(right_arm.rotation.x, -0.74, 10.0 * delta)
			right_arm.rotation.z = lerp(right_arm.rotation.z, -0.14, 10.0 * delta)
		if torso != null:
			torso.rotation.x = lerp(torso.rotation.x, 0.08, 8.0 * delta)
			torso.position.y = lerp(torso.position.y, torso_base_pos.y, 10.0 * delta)
		if backpack != null:
			backpack.rotation.x = lerp(backpack.rotation.x, 0.08, 8.0 * delta)
			backpack.position.y = lerp(backpack.position.y, backpack_base_pos.y, 10.0 * delta)
		if head != null:
			head.rotation.x = lerp(head.rotation.x, -0.06, 8.0 * delta)
			head.rotation.y = lerp(head.rotation.y, 0.0, 8.0 * delta)
			head.position.y = lerp(head.position.y, head_base_pos.y, 10.0 * delta)
		model.position.y = lerp(model.position.y, 0.0, 10.0 * delta)
	elif horizontal_speed > 0.25:
		# Smooth walking / sprinting stride
		var sprint_ratio: float = clamp((horizontal_speed - move_speed) / max(0.01, sprint_speed - move_speed), 0.0, 1.0)
		walk_time += delta * (horizontal_speed * 1.85)
		var swing_amp: float = lerp(0.68, 0.86, sprint_ratio)
		var swing: float = sin(walk_time) * swing_amp
		var lean: float = lerp(0.04, 0.11, sprint_ratio)
		var bob: float = abs(sin(walk_time)) * lerp(0.055, 0.08, sprint_ratio)
		if left_leg != null:
			left_leg.rotation.x = lerp(left_leg.rotation.x, -swing, 16.0 * delta)
		if right_leg != null:
			right_leg.rotation.x = lerp(right_leg.rotation.x, swing, 16.0 * delta)
		if left_arm != null:
			left_arm.rotation.x = lerp(left_arm.rotation.x, swing * 0.85, 16.0 * delta)
			left_arm.rotation.z = lerp(left_arm.rotation.z, 0.06, 10.0 * delta)
		if right_arm != null:
			right_arm.rotation.x = lerp(right_arm.rotation.x, -swing * 0.85, 16.0 * delta)
			right_arm.rotation.z = lerp(right_arm.rotation.z, -0.06, 10.0 * delta)
		if torso != null:
			torso.rotation.x = lerp(torso.rotation.x, lean, 10.0 * delta)
			torso.position.y = lerp(torso.position.y, torso_base_pos.y, 10.0 * delta)
		if backpack != null:
			backpack.rotation.x = lerp(backpack.rotation.x, lean * 0.85, 10.0 * delta)
			backpack.position.y = lerp(backpack.position.y, backpack_base_pos.y + sin(walk_time * 2.0) * 0.012, 12.0 * delta)
		if head != null:
			head.rotation.x = lerp(head.rotation.x, -lean * 0.35 + sin(walk_time * 2.0) * 0.025, 10.0 * delta)
			head.rotation.y = lerp(head.rotation.y, sin(walk_time) * 0.05, 8.0 * delta)
			head.position.y = lerp(head.position.y, head_base_pos.y, 10.0 * delta)
		model.position.y = lerp(model.position.y, bob, 14.0 * delta)
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = lerp(0.36, 0.25, sprint_ratio)
			stepped.emit()
	else:
		# Smooth idle pose with subtle breathing and head look
		walk_time = 0.0
		step_timer = 0.08
		idle_time += delta
		var breath: float = sin(idle_time * 2.1)
		if left_leg != null:
			left_leg.rotation.x = lerp(left_leg.rotation.x, 0.0, 10.0 * delta)
		if right_leg != null:
			right_leg.rotation.x = lerp(right_leg.rotation.x, 0.0, 10.0 * delta)
		if left_arm != null:
			left_arm.rotation.x = lerp(left_arm.rotation.x, breath * 0.025, 8.0 * delta)
			left_arm.rotation.z = lerp(left_arm.rotation.z, 0.02 + breath * 0.015, 8.0 * delta)
		if right_arm != null:
			right_arm.rotation.x = lerp(right_arm.rotation.x, -breath * 0.025, 8.0 * delta)
			right_arm.rotation.z = lerp(right_arm.rotation.z, -0.02 - breath * 0.015, 8.0 * delta)
		if torso != null:
			torso.rotation.x = lerp(torso.rotation.x, 0.0, 8.0 * delta)
			torso.position.y = torso_base_pos.y + breath * 0.008
		if backpack != null:
			backpack.rotation.x = lerp(backpack.rotation.x, 0.0, 8.0 * delta)
			backpack.position.y = backpack_base_pos.y + breath * 0.007
		if head != null:
			head.rotation.x = lerp(head.rotation.x, breath * 0.02, 8.0 * delta)
			head.rotation.y = lerp(head.rotation.y, sin(idle_time * 0.75) * 0.06, 6.0 * delta)
			head.position.y = head_base_pos.y + breath * 0.008
		model.position.y = lerp(model.position.y, 0.0, 10.0 * delta)


func _can_stair_step(dir: Vector3) -> bool:
	if velocity.y < -1.0:
		return false
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var forward: Vector3 = dir.normalized()
	var low_from: Vector3 = global_position + Vector3(0.0, -0.35, 0.0)
	var high_from: Vector3 = global_position + Vector3(0.0, 0.25, 0.0)
	var reach: float = 0.75
	var exclude: Array[RID] = [get_rid()]
	var low_q := PhysicsRayQueryParameters3D.create(low_from, low_from + forward * reach, collision_mask, exclude)
	var high_q := PhysicsRayQueryParameters3D.create(high_from, high_from + forward * reach, collision_mask, exclude)
	var low_hit: Dictionary = space_state.intersect_ray(low_q)
	var high_hit: Dictionary = space_state.intersect_ray(high_q)
	return not low_hit.is_empty() and high_hit.is_empty()


func respawn() -> void:
	velocity = Vector3.ZERO
	_clear_input_state()
	global_position = spawn_position
	fell_and_respawned.emit()
