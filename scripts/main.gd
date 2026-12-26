extends Node3D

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
var current_camp_name: String = "Pokhara"
var confetti_timer: float = 0.0
var confetti_pops_left: int = 0
var quality_mode: String = "auto"
var render_tier: int = 1
var last_is_portrait: bool = false
var fps_check_timer: float = 2.0


func _ready() -> void:
	hill.set_selected_flag(ui.get_selected_flag_id())
	player.set_bag_skin(ui.get_selected_bag_id())
	current_camp_name = hill.get_start_camp_name()
	player.reset_to_start(hill.get_start_position())
	player.set_controls_enabled(false)
	hill.update_visibility(player.global_position, player.get_camera_forward(), true)

	hill.checkpoint_reached.connect(_on_checkpoint_reached)
	hill.summit_reached.connect(_on_summit_reached)
	player.fell_and_respawned.connect(_on_player_respawned)
	player.jumped.connect(sound.play_jump)
	player.stepped.connect(sound.play_step)

	ui.play_level_pressed.connect(_start_level)
	ui.next_level_pressed.connect(_start_next_level)
	ui.resume_pressed.connect(_resume_game)
	ui.restart_pressed.connect(func(): _start_level(current_level))
	ui.menu_pressed.connect(_return_to_menu)
	ui.flag_selected.connect(_on_flag_selected)
	ui.bag_selected.connect(_on_bag_selected)
	ui.sensitivity_changed.connect(_on_sensitivity_changed)
	ui.touch_move_changed.connect(player.set_touch_move)
	ui.touch_jump_pressed.connect(player.trigger_touch_jump)
	ui.touch_sprint_changed.connect(player.set_touch_sprint)
	ui.quality_mode_changed.connect(_on_quality_mode_changed)
	ui.auto_jump_changed.connect(player.set_auto_jump_enabled)
	ui.ui_clicked.connect(sound.play_click)
	ui.mute_toggled.connect(_on_mute_toggled)
	player.set_mouse_sensitivity(ui.get_mouse_sensitivity())
	player.set_auto_jump_enabled(ui.get_auto_jump_enabled())
	quality_mode = ui.get_quality_mode()
	render_tier = _detect_initial_tier()
	_apply_render_settings(true)
	get_viewport().size_changed.connect(func(): _apply_render_settings(true))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if state == GameState.PLAYING:
			_pause_game()
		elif state == GameState.PAUSED:
			_resume_game()


func _process(delta: float) -> void:
	hill.update_visibility(player.global_position, player.get_camera_forward())

	if state == GameState.PLAYING:
		run_time += delta
		ui.update_hud(current_camp_name, run_time)
		_update_auto_quality(delta)
	elif state == GameState.FINISHED and confetti_pops_left > 0:
		confetti_timer -= delta
		if confetti_timer <= 0.0:
			confetti_pops_left -= 1
			confetti_timer = 1.6
			sound.play_confetti_bang()
			hill.spawn_confetti_burst(player.global_position)


func _start_level(level_num: int) -> void:
	current_level = clampi(level_num, 0, 5)
	run_time = 0.0
	confetti_pops_left = 0
	hill.build_level(current_level)
	current_camp_name = hill.get_start_camp_name()
	player.set_celebrating(false)
	player.reset_to_start(hill.get_start_position())
	hill.update_visibility(player.global_position, player.get_camera_forward(), true)
	state = GameState.PLAYING
	ui.show_hud(current_level)
	player.set_controls_enabled(true)
	ui.show_toast("Reach %s!" % hill.get_end_camp_name(), Color(1.0, 0.92, 0.45), 2.5)


func _start_next_level() -> void:
	if current_level < 5:
		_start_level(current_level + 1)
	else:
		_return_to_menu()


func _pause_game() -> void:
	state = GameState.PAUSED
	player.set_controls_enabled(false)
	ui.show_pause()


func _resume_game() -> void:
	state = GameState.PLAYING
	ui.show_hud(current_level)
	player.set_controls_enabled(true)


func _return_to_menu() -> void:
	state = GameState.MENU
	run_time = 0.0
	confetti_pops_left = 0
	hill.build_level(current_level)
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


func _detect_initial_tier() -> int:
	if quality_mode == "low":
		return 0
	if quality_mode == "med":
		return 1
	if quality_mode == "high":
		return 2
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
	# Disable shadow casting on Low tier for silky FPS on mobile/weak laptops
	if sun != null:
		sun.shadow_enabled = (render_tier >= 1)
	# Blend fog density smoothly with render distance
	if world_env != null and world_env.environment != null:
		if render_tier <= 0:
			world_env.environment.fog_density = 0.0115
		elif render_tier == 1:
			world_env.environment.fog_density = 0.009 if is_portrait else 0.008
		else:
			world_env.environment.fog_density = 0.0068
	if force_refresh:
		hill.update_visibility(player.global_position, player.get_camera_forward(), true)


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
	ui.show_finish(current_level, hill.get_end_camp_name(), run_time)
