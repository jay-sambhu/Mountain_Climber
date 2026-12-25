extends Node3D

enum GameState { MENU, PLAYING, PAUSED, FINISHED }

@onready var hill: Node3D = $HillGenerator
@onready var player: CharacterBody3D = $Player
@onready var ui: CanvasLayer = $UI

var state: GameState = GameState.MENU
var run_time: float = 0.0
var current_checkpoint_m: int = 0


func _ready() -> void:
	player.reset_to_start(hill.get_start_position())
	player.set_controls_enabled(false)
	hill.set_selected_flag(ui.get_selected_flag_id())
	hill.update_visibility(player.global_position, player.get_camera_forward(), true)

	hill.checkpoint_reached.connect(_on_checkpoint_reached)
	hill.summit_reached.connect(_on_summit_reached)
	player.fell_and_respawned.connect(_on_player_respawned)

	ui.play_pressed.connect(_start_new_run)
	ui.resume_pressed.connect(_resume_game)
	ui.restart_pressed.connect(_start_new_run)
	ui.menu_pressed.connect(_return_to_menu)
	ui.flag_selected.connect(_on_flag_selected)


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
		var dist: float = max(0.0, -player.global_position.z)
		ui.update_hud(dist, current_checkpoint_m, run_time)


func _start_new_run() -> void:
	run_time = 0.0
	current_checkpoint_m = 0
	hill.reset_progress()
	player.set_celebrating(false)
	player.reset_to_start(hill.get_start_position())
	hill.update_visibility(player.global_position, player.get_camera_forward(), true)
	state = GameState.PLAYING
	ui.show_hud()
	player.set_controls_enabled(true)
	ui.show_toast("Climb to Poon Hill!", Color(1.0, 0.92, 0.45), 2.6)


func _pause_game() -> void:
	state = GameState.PAUSED
	player.set_controls_enabled(false)
	ui.show_pause()


func _resume_game() -> void:
	state = GameState.PLAYING
	ui.show_hud()
	player.set_controls_enabled(true)


func _return_to_menu() -> void:
	state = GameState.MENU
	run_time = 0.0
	current_checkpoint_m = 0
	hill.reset_progress()
	player.set_celebrating(false)
	player.reset_to_start(hill.get_start_position())
	player.set_controls_enabled(false)
	hill.update_visibility(player.global_position, player.get_camera_forward(), true)
	ui.show_menu()


func _on_flag_selected(flag_id: String) -> void:
	hill.set_selected_flag(flag_id)


func _on_checkpoint_reached(meters: int, spawn_pos: Vector3) -> void:
	current_checkpoint_m = meters
	player.set_checkpoint(spawn_pos)
	var camp_name: String = hill.get_camp_name(meters)
	ui.show_toast("%s Reached!" % camp_name, Color(0.35, 1.0, 0.5), 2.4)


func _on_player_respawned() -> void:
	var camp_name: String = hill.get_camp_name(current_checkpoint_m)
	ui.show_toast("Respawned at %s" % camp_name, Color(1.0, 0.65, 0.3), 1.6)


func _on_summit_reached() -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.FINISHED
	player.set_celebrating(true)
	ui.show_finish(run_time)
