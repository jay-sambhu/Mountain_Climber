extends Node3D

# Lightweight AI Fellow Climber reusing climber_3d.glb with random Nepali/Indian names & outfits!
const CLIMBER_GLB = preload("res://assets/climber_3d.glb")
const FLAG_LIB = preload("res://scripts/flag_library.gd")
const GEAR_CAT = preload("res://scripts/gear_catalog.gd")
const JACKET_CAT = preload("res://scripts/assets/jacket_catalog.gd")
const GOGGLES_BUILDER = preload("res://scripts/assets/goggles_builder.gd")

const BOT_FLAGS: Array[String] = [
	"nepal", "india", "bhutan", "japan", "south_korea",
	"china", "thailand", "indonesia", "sri_lanka", "bangladesh", "pakistan",
]

var bot_name: String = "Aarav"
var progress_dist: float = 0.0
var total_len: float = 100.0
var climb_speed: float = 3.8
var skill_factor: float = 0.60
var learned_jump_rate: float = 0.25
var lane_offset: float = 0.0
var lane_target: float = 0.0
var lane_timer: float = 2.0
var jump_timer: float = 1.5
var jump_height: float = 0.0
var jump_vel: float = 0.0
var rest_timer: float = 0.0
var walk_time: float = 0.0
var finished: bool = false
var celebrate_time: float = 0.0
var active: bool = true

var model_root: Node3D
var torso: Node3D
var head: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var backpack_body: MeshInstance3D
var bag_patch: MeshInstance3D
var name_label: Label3D


func setup(p_name: String, start_dist: float, start_lane: float, p_speed: float, p_total_len: float, p_skill: float = 0.60, p_jump_rate: float = 0.25) -> void:
	bot_name = p_name
	progress_dist = start_dist
	lane_offset = start_lane
	lane_target = start_lane
	climb_speed = p_speed
	total_len = p_total_len
	skill_factor = clampf(p_skill, 0.50, 0.90)
	learned_jump_rate = clampf(p_jump_rate, 0.08, 1.1)
	finished = false
	celebrate_time = 0.0
	jump_height = 0.0
	jump_vel = 0.0
	rest_timer = 0.0
	lane_timer = randf_range(1.8, 4.2)
	jump_timer = randf_range(1.2, 3.8)
	walk_time = randf_range(0.0, TAU)

	if model_root == null:
		_build_visual()
	if name_label != null:
		name_label.text = bot_name
	randomize_outfit()


func _build_visual() -> void:
	model_root = Node3D.new()
	model_root.name = "BotModel"
	add_child(model_root)

	var inst: Node3D = CLIMBER_GLB.instantiate()
	# Face -Z forward, soles at local y = 0
	inst.rotation.y = PI
	model_root.add_child(inst)

	torso = inst.find_child("Torso", true, false) as Node3D
	head = inst.find_child("Head", true, false) as Node3D
	left_arm = inst.find_child("LeftArm", true, false) as Node3D
	right_arm = inst.find_child("RightArm", true, false) as Node3D
	left_leg = inst.find_child("LeftLeg", true, false) as Node3D
	right_leg = inst.find_child("RightLeg", true, false) as Node3D
	backpack_body = inst.find_child("Backpack_0", true, false) as MeshInstance3D

	if backpack_body != null:
		bag_patch = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.30, 0.22)
		bag_patch.mesh = q
		bag_patch.position = Vector3(0.0, -0.02, -0.188)
		bag_patch.rotation.y = PI
		backpack_body.add_child(bag_patch)

	# Crisp floating player name tag above head
	name_label = Label3D.new()
	name_label.text = bot_name
	name_label.font_size = 38
	name_label.pixel_size = 0.0085
	name_label.position = Vector3(0.0, 2.18, 0.0)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.modulate = Color(0.95, 0.98, 1.0, 0.94)
	name_label.outline_size = 8
	name_label.outline_modulate = Color(0.06, 0.09, 0.14, 0.90)
	add_child(name_label)


func randomize_outfit() -> void:
	if model_root == null:
		return
	var j_id: String = JACKET_CAT.JACKET_ORDER[randi() % JACKET_CAT.JACKET_ORDER.size()]
	var p_id: String = JACKET_CAT.PANT_ORDER[randi() % JACKET_CAT.PANT_ORDER.size()]
	var b_id: String = GEAR_CAT.BOOTS_ORDER[randi() % GEAR_CAT.BOOTS_ORDER.size()]
	var g_id: String = GEAR_CAT.GLOVES_ORDER[randi() % GEAR_CAT.GLOVES_ORDER.size()]
	var f_id: String = BOT_FLAGS[randi() % BOT_FLAGS.size()]
	var gog_id: String = GOGGLES_BUILDER.GOGGLE_ORDER[randi() % GOGGLES_BUILDER.GOGGLE_ORDER.size()]

	var j_info: Dictionary = JACKET_CAT.get_jacket_info(j_id)
	var j_mat := StandardMaterial3D.new()
	j_mat.albedo_color = j_info["main_color"]
	j_mat.roughness = 0.80

	for part_name in ["Torso_0", "LeftArm_0", "LeftArm_1", "RightArm_0", "RightArm_1"]:
		var m := model_root.find_child(part_name, true, false) as MeshInstance3D
		if m != null:
			m.material_override = j_mat

	var p_info: Dictionary = JACKET_CAT.get_pant_info(p_id)
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = p_info["color"]
	p_mat.roughness = 0.88
	for part_name in ["LeftLeg_0", "LeftLeg_1", "RightLeg_0", "RightLeg_1"]:
		var m := model_root.find_child(part_name, true, false) as MeshInstance3D
		if m != null:
			m.material_override = p_mat

	var b_info: Dictionary = GEAR_CAT.get_boot_info(b_id)
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = b_info["color"]
	b_mat.roughness = 0.82
	var s_mat := StandardMaterial3D.new()
	s_mat.albedo_color = b_info["sole"]
	s_mat.roughness = 0.90
	for part_name in ["LeftLeg_2", "LeftLeg_3", "RightLeg_2", "RightLeg_3"]:
		var m := model_root.find_child(part_name, true, false) as MeshInstance3D
		if m != null:
			m.material_override = b_mat
	for part_name in ["LeftLeg_4", "RightLeg_4"]:
		var m := model_root.find_child(part_name, true, false) as MeshInstance3D
		if m != null:
			m.material_override = s_mat

	var gl_info: Dictionary = GEAR_CAT.get_glove_info(g_id)
	var gl_mat := StandardMaterial3D.new()
	gl_mat.albedo_color = gl_info["color"]
	gl_mat.roughness = 0.86
	for part_name in ["LeftArm_2", "RightArm_2"]:
		var m := model_root.find_child(part_name, true, false) as MeshInstance3D
		if m != null:
			m.material_override = gl_mat

	if backpack_body != null:
		var bp_mat := StandardMaterial3D.new()
		bp_mat.albedo_color = FLAG_LIB.get_pack_tint(f_id)
		bp_mat.roughness = 0.82
		backpack_body.material_override = bp_mat
	if bag_patch != null:
		var patch_mat := StandardMaterial3D.new()
		patch_mat.albedo_texture = FLAG_LIB.get_flag_texture(f_id)
		patch_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		patch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		patch_mat.alpha_scissor_threshold = 0.5
		patch_mat.roughness = 0.65
		bag_patch.material_override = patch_mat

	if head != null:
		var old_gog := head.find_child("BotGoggles", false, false)
		if old_gog != null:
			old_gog.queue_free()
		var gog: Node3D = GOGGLES_BUILDER.build_goggles(gog_id)
		gog.name = "BotGoggles"
		head.add_child(gog)


func update_bot(delta: float, hill: Node3D, player_pos: Vector3, player_finished: bool = false) -> void:
	if not active or model_root == null:
		return

	# Hide distant bots cleanly for weak-laptop performance
	var dist_to_player: float = global_position.distance_to(player_pos)
	visible = (dist_to_player < 75.0) or (progress_dist < 14.0)

	if finished:
		celebrate_time += delta
		var wave: float = sin(celebrate_time * 5.2) * 0.25
		if left_arm:
			left_arm.rotation.x = lerp(left_arm.rotation.x, -2.6 + wave, 8.0 * delta)
		if right_arm:
			right_arm.rotation.x = lerp(right_arm.rotation.x, -2.6 - wave, 8.0 * delta)
		if left_leg:
			left_leg.rotation.x = lerp(left_leg.rotation.x, 0.0, 8.0 * delta)
		if right_leg:
			right_leg.rotation.x = lerp(right_leg.rotation.x, 0.0, 8.0 * delta)
		model_root.position.y = abs(sin(celebrate_time * 4.2)) * 0.22
		return

	# Occasional brief rest at random spots so racers spread naturally
	if rest_timer > 0.0:
		rest_timer -= delta
		_animate_idle(delta)
		return

	# Smooth lane weaving across the wide 10.5m road
	lane_timer -= delta
	if lane_timer <= 0.0:
		lane_timer = randf_range(2.2, 5.0)
		lane_target = randf_range(-3.6, 3.6)
		if randf() < 0.14:
			rest_timer = randf_range(0.5, 1.4)
	lane_offset = lerpf(lane_offset, lane_target, delta * 1.1)

	# Player-first fairness pacing: bots race competitively but let the player win first!
	var player_dist: float = maxf(0.0, -player_pos.z)
	var effective_speed: float = climb_speed * skill_factor
	if not player_finished:
		if progress_dist >= total_len - 10.0:
			# Wait near the summit ridge until the player claims victory!
			_animate_idle(delta)
			return
		elif progress_dist > player_dist + 6.5:
			effective_speed *= 0.35
		elif progress_dist < player_dist - 10.0:
			effective_speed *= 1.18

	# Advance along hill curve
	progress_dist += effective_speed * delta
	if progress_dist >= total_len:
		progress_dist = total_len
		finished = true

	var cur_pt: Vector3 = hill.get_path_point(progress_dist)
	var nxt_pt: Vector3 = hill.get_path_point(min(total_len, progress_dist + 1.5))
	var fwd: Vector3 = nxt_pt - cur_pt
	var yaw: float = atan2(-fwd.x, -fwd.z) if fwd.length_squared() > 0.001 else 0.0
	var right_vec: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw))

	# Natural occasional jump arc tuned by learned player jump rate
	jump_timer -= delta
	if jump_timer <= 0.0 and jump_height <= 0.001:
		var base_interval: float = clampf(1.0 / maxf(learned_jump_rate, 0.12), 1.4, 5.2)
		jump_timer = randf_range(base_interval * 0.7, base_interval * 1.3)
		jump_vel = 6.8
	if jump_vel != 0.0 or jump_height > 0.0:
		jump_height += jump_vel * delta
		jump_vel -= 19.0 * delta
		if jump_height <= 0.0:
			jump_height = 0.0
			jump_vel = 0.0

	global_position = cur_pt + right_vec * lane_offset + Vector3(0.0, jump_height, 0.0)
	model_root.rotation.y = lerp_angle(model_root.rotation.y, yaw, min(1.0, 8.0 * delta))

	if jump_height > 0.08:
		if left_leg:
			left_leg.rotation.x = lerp(left_leg.rotation.x, -0.45, 10.0 * delta)
		if right_leg:
			right_leg.rotation.x = lerp(right_leg.rotation.x, 0.35, 10.0 * delta)
		if left_arm:
			left_arm.rotation.x = lerp(left_arm.rotation.x, -1.0, 10.0 * delta)
		if right_arm:
			right_arm.rotation.x = lerp(right_arm.rotation.x, -0.8, 10.0 * delta)
	else:
		walk_time += delta * (climb_speed * 2.15)
		var swing: float = sin(walk_time) * 0.68
		if left_leg:
			left_leg.rotation.x = swing
		if right_leg:
			right_leg.rotation.x = -swing
		if left_arm:
			left_arm.rotation.x = -swing * 0.85
		if right_arm:
			right_arm.rotation.x = swing * 0.85
		if torso:
			torso.rotation.x = 0.09
		model_root.position.y = abs(sin(walk_time)) * 0.05


func _animate_idle(delta: float) -> void:
	if left_leg:
		left_leg.rotation.x = lerp(left_leg.rotation.x, 0.0, 8.0 * delta)
	if right_leg:
		right_leg.rotation.x = lerp(right_leg.rotation.x, 0.0, 8.0 * delta)
	if left_arm:
		left_arm.rotation.x = lerp(left_arm.rotation.x, 0.0, 8.0 * delta)
	if right_arm:
		right_arm.rotation.x = lerp(right_arm.rotation.x, 0.0, 8.0 * delta)
	if torso:
		torso.rotation.x = lerp(torso.rotation.x, 0.0, 6.0 * delta)
	model_root.position.y = lerp(model_root.position.y, 0.0, 8.0 * delta)
