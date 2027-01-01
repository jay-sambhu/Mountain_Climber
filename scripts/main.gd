extends Node3D

const GRAPHICS_PRESETS = preload("res://scripts/assets/graphics_presets.gd")
const BOT_CLIMBER_SCRIPT = preload("res://scripts/bot_climber.gd")
const BOT_NAMES = preload("res://scripts/bot_names.gd")
const BOT_LEARNING = preload("res://scripts/bot_learning.gd")
const BOT_COUNT: int = 7

enum GameState { MENU, PLAYING, PAUSED, FINISHED }

@onready var hill: Node3D = $HillGenerator
@onready var player: CharacterBody3D = $Player
@onready var ui: CanvasLayer = $UI
@onready var sound: Node = $SoundManager
@onready var sun: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment

var state: GameState = GameState.MENU
var current_level: int = 1
var run_time: float = 0.0
var run_jump_count: int = 0
var current_camp_name: String = "Pokhara"
var confetti_timer: float = 0.0
var confetti_pops_left: int = 0
var quality_mode: String = "auto"
var render_tier: int = 1
var last_is_portrait: bool = false
var fps_check_timer: float = 2.0
var current_theme: Dictionary = {}
var weather_particles: CPUParticles3D
var _target_fog_density: float = 0.008
var _target_sky_color: Color = Color(0.56, 0.78, 0.96)
var _target_fog_color: Color = Color(0.68, 0.84, 0.96)
var _target_ambient_color: Color = Color(0.86, 0.91, 1.0)
var _target_sun_color: Color = Color(1.0, 0.96, 0.88)
var bot_container: Node3D
var bot_climbers: Array = []


func _ready() -> void:
	hill.set_selected_flag(ui.get_selected_flag_id())
	player.set_bag_skin(ui.get_selected_bag_id())
	player.set_boot_skin(ui.get_selected_boot_id())
	player.set_glove_skin(ui.get_selected_glove_id())
	player.attach_detailed_gear("alpine_amber")
	current_camp_name = hill.get_start_camp_name()
	player.reset_to_start(hill.get_start_position())
	player.set_controls_enabled(false)
	hill.update_visibility(player.global_position, player.get_camera_forward(), true)

	hill.checkpoint_reached.connect(_on_checkpoint_reached)
	hill.summit_reached.connect(_on_summit_reached)
	player.fell_and_respawned.connect(_on_player_respawned)
	player.jumped.connect(func(): run_jump_count += 1; sound.play_jump())
	player.stepped.connect(sound.play_step)

	ui.play_level_pressed.connect(_start_level)
	ui.next_level_pressed.connect(_start_next_level)
	ui.resume_pressed.connect(_resume_game)
	ui.restart_pressed.connect(func(): _start_level(current_level))
	ui.menu_pressed.connect(_return_to_menu)
	ui.flag_selected.connect(_on_flag_selected)
	ui.bag_selected.connect(_on_bag_selected)
	ui.boot_selected.connect(player.set_boot_skin)
	ui.glove_selected.connect(player.set_glove_skin)
	ui.sensitivity_changed.connect(_on_sensitivity_changed)
	ui.music_volume_changed.connect(sound.set_music_volume)
	ui.sfx_volume_changed.connect(sound.set_sfx_volume)
	ui.pause_pressed.connect(_pause_game)
	ui.touch_move_changed.connect(player.set_touch_move)
	ui.touch_jump_pressed.connect(player.trigger_touch_jump)
	ui.touch_sprint_changed.connect(player.set_touch_sprint)
	ui.quality_mode_changed.connect(_on_quality_mode_changed)
	ui.auto_jump_changed.connect(player.set_auto_jump_enabled)
	ui.ui_clicked.connect(sound.play_click)
	ui.mute_toggled.connect(_on_mute_toggled)
	sound.set_music_volume(ui.get_music_volume())
	sound.set_sfx_volume(ui.get_sfx_volume())
	player.set_mouse_sensitivity(ui.get_mouse_sensitivity())
	player.set_auto_jump_enabled(ui.get_auto_jump_enabled())
	quality_mode = ui.get_quality_mode()
	render_tier = _detect_initial_tier()
	_apply_seasonal_theme()
	_apply_render_settings(true)
	get_viewport().size_changed.connect(func(): _apply_render_settings(true))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if state == GameState.PLAYING:
			_pause_game()
		elif state == GameState.PAUSED:
			_resume_game()
		elif state == GameState.MENU:
			if ui.settings_panel and ui.settings_panel.visible:
				ui._close_overlay()
			elif (ui.level_panel and ui.level_panel.visible) or (ui.store_panel and ui.store_panel.visible) or (ui.help_panel and ui.help_panel.visible) or (ui.about_panel and ui.about_panel.visible) or (ui.mobile_rank_panel and ui.mobile_rank_panel.visible):
				ui.show_menu()


func _process(delta: float) -> void:
	hill.update_visibility(player.global_position, player.get_camera_forward())
	_update_smooth_weather(delta)

	if state == GameState.PLAYING:
		run_time += delta
		ui.update_hud(current_camp_name, run_time)
		_update_auto_quality(delta)
		for b in bot_climbers:
			if is_instance_valid(b):
				b.update_bot(delta, hill, player.global_position, false)
	elif state == GameState.FINISHED:
		for b in bot_climbers:
			if is_instance_valid(b):
				b.update_bot(delta, hill, player.global_position, true)
		if confetti_pops_left > 0:
			confetti_timer -= delta
			if confetti_timer <= 0.0:
				confetti_pops_left -= 1
				confetti_timer = 1.6
				sound.play_confetti_bang()
				hill.spawn_confetti_burst(player.global_position)


func _start_level(level_num: int) -> void:
	current_level = clampi(level_num, 0, 40)
	run_time = 0.0
	run_jump_count = 0
	confetti_pops_left = 0
	hill.build_level(current_level)
	current_camp_name = hill.get_start_camp_name()
	player.set_celebrating(false)
	player.reset_to_start(hill.get_start_position())
	hill.update_visibility(player.global_position, player.get_camera_forward(), true)
	state = GameState.PLAYING
	_set_obstacles_active(true)
	_spawn_bot_climbers()
	ui.show_hud(current_level)
	player.set_controls_enabled(true)
	ui.show_toast("Reach %s!" % hill.get_end_camp_name(), Color(1.0, 0.92, 0.45), 2.5)


func _spawn_bot_climbers() -> void:
	if bot_container == null:
		bot_container = Node3D.new()
		bot_container.name = "BotClimbers"
		add_child(bot_container)
	for b in bot_climbers:
		if is_instance_valid(b):
			b.queue_free()
	bot_climbers.clear()

	# Shuffle 220+ Nepali & Indian names + usernames, auto-numbering collisions with player's username!
	var pool: Array = BOT_NAMES.NAMES.duplicate()
	pool.shuffle()
	var used_names: Dictionary = {}
	var learned: Dictionary = BOT_LEARNING.load_stats()
	var base_skill: float = float(learned["skill"])
	var base_speed: float = float(learned["avg_speed"])
	var base_jump_rate: float = float(learned["jump_rate"])
	var total_len: float = hill.get_total_length()
	var lanes: Array[float] = [-3.6, -2.4, -1.2, 1.3, 2.5, 3.6, 0.4]
	for idx in range(BOT_COUNT):
		var bot := Node3D.new()
		bot.set_script(BOT_CLIMBER_SCRIPT)
		bot_container.add_child(bot)
		var raw_name: String = str(pool[idx % pool.size()])
		var unique_name: String = BOT_NAMES.resolve_unique_name(raw_name, ui.player_name, used_names)
		var start_d: float = 1.5 + float(idx) * 2.2
		var lane: float = lanes[idx % lanes.size()]
		var spd: float = clampf(base_speed * randf_range(0.76, 1.08), 2.5, 6.2)
		var bot_skill: float = clampf(base_skill + randf_range(-0.08, 0.06), 0.50, 0.90)
		bot.setup(unique_name, start_d, lane, spd, total_len, bot_skill, base_jump_rate)
		bot.global_position = hill.get_path_point(start_d) + Vector3(lane, 0.0, 0.0)
		bot_climbers.append(bot)


func _start_next_level() -> void:
	if current_level < 40:
		_start_level(current_level + 1)
	else:
		_return_to_menu()


func _set_obstacles_active(active: bool) -> void:
	get_tree().call_group("obstacles", "set_process", active)


func _pause_game() -> void:
	state = GameState.PAUSED
	_set_obstacles_active(false)
	player.set_controls_enabled(false)
	ui.show_pause()


func _resume_game() -> void:
	state = GameState.PLAYING
	_set_obstacles_active(true)
	ui.show_hud(current_level)
	player.set_controls_enabled(true)


func _return_to_menu() -> void:
	state = GameState.MENU
	run_time = 0.0
	confetti_pops_left = 0
	for b in bot_climbers:
		if is_instance_valid(b):
			b.queue_free()
	bot_climbers.clear()
	hill.build_level(current_level)
	_set_obstacles_active(false)
	current_camp_name = hill.get_start_camp_name()
	player.set_celebrating(false)
	player.reset_to_start(hill.get_start_position())
	player.set_controls_enabled(false)
	hill.update_visibility(player.global_position, player.get_camera_forward(), true)
	ui.show_menu()


func _on_flag_selected(flag_id: String) -> void:
	hill.set_selected_flag(flag_id)


func _on_bag_selected(bag_id: String) -> void:
	player.set_bag_skin(bag_id)


func _on_sensitivity_changed(val: float) -> void:
	player.set_mouse_sensitivity(val)


func _apply_seasonal_theme() -> void:
	var theme_mgr = load("res://scripts/theme_manager.gd")
	current_theme = theme_mgr.get_current_theme()
	_target_sky_color = current_theme["sky"]
	_target_fog_color = current_theme["fog"]
	_target_ambient_color = current_theme["ambient"]
	_target_sun_color = current_theme["sun"]
	if world_env != null and world_env.environment != null:
		world_env.environment.background_color = _target_sky_color
		world_env.environment.fog_light_color = _target_fog_color
		world_env.environment.ambient_light_color = _target_ambient_color
	if sun != null:
		sun.light_color = _target_sun_color

	var weather_type: String = str(current_theme.get("weather", "none"))
	if weather_type == "none":
		if weather_particles != null:
			weather_particles.queue_free()
			weather_particles = null
		return
	if weather_particles != null:
		weather_particles.queue_free()
		weather_particles = null
	weather_particles = CPUParticles3D.new()
	weather_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	weather_particles.emission_box_extents = Vector3(14.0, 2.0, 14.0)
	weather_particles.amount = 38 if render_tier <= 0 else 72
	weather_particles.lifetime = 3.2 if weather_type != "rain" else 1.1
	weather_particles.direction = Vector3(0.0, -1.0, 0.0)
	weather_particles.spread = 12.0 if weather_type != "rain" else 4.0
	weather_particles.initial_velocity_min = 2.2 if weather_type != "rain" else 14.0
	weather_particles.initial_velocity_max = 3.6 if weather_type != "rain" else 18.0
	weather_particles.gravity = Vector3(0.0, -0.4 if weather_type != "rain" else -9.8, 0.0)
	weather_particles.preprocess = 2.0
	weather_particles.local_coords = false

	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if weather_type == "rain":
		pmat.albedo_color = Color(0.75, 0.88, 1.0, 0.65)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var drop := BoxMesh.new()
		drop.size = Vector3(0.04, 0.55, 0.04)
		drop.material = pmat
		weather_particles.mesh = drop
	else:
		pmat.albedo_color = Color(1.0, 0.98, 1.0)
		var flake := BoxMesh.new()
		flake.size = Vector3(0.14, 0.14, 0.14)
		flake.material = pmat
		weather_particles.mesh = flake
		if weather_type == "snow_gold":
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
			g.colors = PackedColorArray([Color(1, 1, 1), Color(1, 0.92, 0.45), Color(0.9, 0.96, 1.0)])
			weather_particles.color_initial_ramp = g
			pmat.vertex_color_use_as_albedo = true
	add_child(weather_particles)
	weather_particles.emitting = true


func _detect_initial_tier() -> int:
	if quality_mode == "low":
		return 0
	if quality_mode == "med":
		return 1
	if quality_mode == "high":
		return 2
	if quality_mode == "ultra":
		return 3
	# Auto-detect device capability
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var is_portrait: bool = vp_size.y > vp_size.x
	var cores: int = OS.get_processor_count()
	if DisplayServer.is_touchscreen_available() or is_portrait or cores <= 4:
		return 0
	if cores >= 8:
		return 2
	return 1


func _on_quality_mode_changed(mode: String) -> void:
	quality_mode = mode
	render_tier = _detect_initial_tier()
	_apply_render_settings(true)


func _update_auto_quality(delta: float) -> void:
	if quality_mode != "auto":
		return
	fps_check_timer -= delta
	if fps_check_timer > 0.0:
		return
	fps_check_timer = 2.5
	var fps: int = Engine.get_frames_per_second()
	if fps <= 0:
		return
	if fps < 28 and render_tier > 0:
		render_tier -= 1
		_apply_render_settings(true)
	elif fps > 54 and render_tier < 2 and not last_is_portrait:
		render_tier += 1
		_apply_render_settings(true)


func _apply_render_settings(force_refresh: bool = false) -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var is_portrait: bool = vp_size.y > vp_size.x
	last_is_portrait = is_portrait
	hill.set_render_tier(render_tier, is_portrait)
	var names: Array[String] = ["low", "med", "high", "ultra"]
	var preset: Dictionary = GRAPHICS_PRESETS.get_preset(names[clampi(render_tier, 0, 3)], is_portrait)
	var prev_fog: float = world_env.environment.fog_density if (world_env != null and world_env.environment != null) else float(preset["fog_density"])
	GRAPHICS_PRESETS.apply_to_scene(preset, sun, world_env)
	# Smoothly blend fog density instead of popping abruptly on quality/orientation changes!
	_target_fog_density = float(preset["fog_density"])
	if world_env != null and world_env.environment != null:
		world_env.environment.fog_density = prev_fog
	if weather_particles != null:
		var desired_amt: int = int(preset.get("weather_amount", 48))
		if weather_particles.amount != desired_amt:
			weather_particles.amount = desired_amt
	if force_refresh:
		hill.update_visibility(player.global_position, player.get_camera_forward(), true)


func _update_smooth_weather(delta: float) -> void:
	# Smoothly follow player with weather emitter (never pops harshly!)
	if weather_particles != null:
		var target_pos: Vector3 = player.global_position + Vector3(0.0, 9.5, -2.0)
		if weather_particles.global_position.distance_to(target_pos) > 18.0:
			weather_particles.global_position = target_pos
		else:
			weather_particles.global_position = weather_particles.global_position.lerp(target_pos, minf(1.0, delta * 3.5))

	# Smoothly blend sky, fog, ambient & sunlight with player altitude (0=base -> 1=summit)
	var total_len: float = maxf(1.0, hill.get_total_length())
	var alt_ratio: float = clampf((-player.global_position.z) / total_len, 0.0, 1.0)
	var blend_rate: float = minf(1.0, delta * 1.35)

	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		var alpine_sky: Color = _target_sky_color.lerp(Color(0.46, 0.68, 0.92), alt_ratio * 0.45)
		var alpine_fog: Color = _target_fog_color.lerp(Color(0.78, 0.88, 0.98), alt_ratio * 0.45)
		var alpine_amb: Color = _target_ambient_color.lerp(Color(0.90, 0.95, 1.0), alt_ratio * 0.40)
		var alpine_fog_d: float = _target_fog_density * (1.0 + alt_ratio * 0.25)
		env.background_color = env.background_color.lerp(alpine_sky, blend_rate)
		env.fog_light_color = env.fog_light_color.lerp(alpine_fog, blend_rate)
		env.ambient_light_color = env.ambient_light_color.lerp(alpine_amb, blend_rate)
		env.fog_density = lerpf(env.fog_density, alpine_fog_d, blend_rate)

	if sun != null:
		var alpine_sun: Color = _target_sun_color.lerp(Color(1.0, 0.98, 0.94), alt_ratio * 0.35)
		sun.light_color = sun.light_color.lerp(alpine_sun, blend_rate)


func _on_mute_toggled() -> void:
	var is_muted: bool = sound.toggle_mute()
	ui.set_mute_label(is_muted)


func _on_checkpoint_reached(camp_name: String, spawn_pos: Vector3) -> void:
	current_camp_name = camp_name
	player.set_checkpoint(spawn_pos)
	sound.play_checkpoint()
	ui.show_toast("%s Reached!" % camp_name, Color(0.35, 1.0, 0.5), 2.4)


func _on_player_respawned() -> void:
	sound.play_respawn()
	ui.show_toast("Respawned at %s" % current_camp_name, Color(1.0, 0.65, 0.3), 1.6)


func _on_summit_reached() -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.FINISHED
	player.set_celebrating(true)
	sound.play_victory()
	sound.play_confetti_bang()
	hill.spawn_confetti_burst(player.global_position)
	# Two extra celebratory popper bursts while the camera orbits!
	confetti_pops_left = 2
	confetti_timer = 1.6
	# Award +2 Rudraksha & teach fellow AI bots from this player's run!
	BOT_LEARNING.record_player_run(hill.get_total_length(), run_time, run_jump_count)
	var new_total: int = ui.award_rudraksha(2)
	ui.show_finish(current_level, hill.get_end_camp_name(), run_time)
	ui.show_toast("+2 Rudraksha! (Total: %d)" % new_total, Color(1.0, 0.88, 0.22), 3.0)
