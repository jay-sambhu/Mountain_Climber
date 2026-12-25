extends CanvasLayer

signal play_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal login_changed(player_name: String)

const SAVE_PATH: String = "user://player.cfg"

var player_name: String = ""
var best_time: float = 0.0

var login_panel: PanelContainer
var name_input: LineEdit
var menu_panel: PanelContainer
var welcome_label: Label
var best_label: Label

var hud_root: Control
var hud_name_label: Label
var hud_dist_label: Label
var hud_cp_label: Label
var hud_timer_label: Label
var hud_progress: ProgressBar
var toast_label: Label
var toast_timer: float = 0.0

var pause_panel: PanelContainer
var finish_panel: PanelContainer
var finish_stats_label: Label


func _ready() -> void:
	_build_ui()
	_load_profile()
	if player_name.is_empty():
		show_login()
	else:
		show_menu()


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.visible = false


func _load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		player_name = str(cfg.get_value("player", "name", ""))
		best_time = float(cfg.get_value("player", "best_time", 0.0))


func _save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "best_time", best_time)
	cfg.save(SAVE_PATH)


func _make_card_style(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	return sb


func _make_centered_panel(width: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.88)))
	add_child(panel)
	return panel


func _build_ui() -> void:
	# --- LOGIN PANEL ---
	login_panel = _make_centered_panel(360)
	var login_vbox := VBoxContainer.new()
	login_vbox.add_theme_constant_override("separation", 12)
	login_panel.add_child(login_vbox)

	var login_title := Label.new()
	login_title.text = "MOUNTAIN CLIMBER"
	login_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_title.add_theme_font_size_override("font_size", 28)
	login_vbox.add_child(login_title)

	var login_sub := Label.new()
	login_sub.text = "Enter your name or continue as Guest"
	login_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_sub.modulate = Color(0.8, 0.86, 0.94)
	login_vbox.add_child(login_sub)

	name_input = LineEdit.new()
	name_input.placeholder_text = "Your climber name..."
	name_input.max_length = 18
	login_vbox.add_child(name_input)

	var login_btn := Button.new()
	login_btn.text = "Login / Continue"
	login_btn.custom_minimum_size = Vector2(0, 42)
	login_btn.pressed.connect(_on_login_pressed)
	login_vbox.add_child(login_btn)

	var guest_btn := Button.new()
	guest_btn.text = "Play as Guest"
	guest_btn.custom_minimum_size = Vector2(0, 38)
	guest_btn.pressed.connect(_on_guest_pressed)
	login_vbox.add_child(guest_btn)

	# --- START MENU PANEL ---
	menu_panel = _make_centered_panel(400)
	var menu_vbox := VBoxContainer.new()
	menu_vbox.add_theme_constant_override("separation", 12)
	menu_panel.add_child(menu_vbox)

	var title := Label.new()
	title.text = "MOUNTAIN CLIMBER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	menu_vbox.add_child(title)

	welcome_label = Label.new()
	welcome_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	welcome_label.modulate = Color(0.98, 0.86, 0.45)
	menu_vbox.add_child(welcome_label)

	best_label = Label.new()
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_label.modulate = Color(0.75, 0.9, 1.0)
	menu_vbox.add_child(best_label)

	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(0, 48)
	play_btn.pressed.connect(func(): play_pressed.emit())
	menu_vbox.add_child(play_btn)

	var switch_btn := Button.new()
	switch_btn.text = "Switch User / Logout"
	switch_btn.custom_minimum_size = Vector2(0, 36)
	switch_btn.pressed.connect(show_login)
	menu_vbox.add_child(switch_btn)

	var controls_hint := Label.new()
	controls_hint.text = "WASD: Move  •  Space: Jump  •  Mouse: Look  •  Esc: Pause"
	controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_hint.add_theme_font_size_override("font_size", 12)
	controls_hint.modulate = Color(0.78, 0.82, 0.88)
	menu_vbox.add_child(controls_hint)

	# --- IN-GAME HUD ---
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	var hud_card := PanelContainer.new()
	hud_card.position = Vector2(16, 16)
	hud_card.custom_minimum_size = Vector2(240, 0)
	hud_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.72)))
	hud_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(hud_card)

	var hud_vbox := VBoxContainer.new()
	hud_vbox.add_theme_constant_override("separation", 4)
	hud_card.add_child(hud_vbox)

	hud_name_label = Label.new()
	hud_name_label.modulate = Color(0.98, 0.86, 0.45)
	hud_vbox.add_child(hud_name_label)

	hud_timer_label = Label.new()
	hud_timer_label.text = "Time: 00:00"
	hud_timer_label.add_theme_font_size_override("font_size", 18)
	hud_vbox.add_child(hud_timer_label)

	hud_cp_label = Label.new()
	hud_cp_label.modulate = Color(0.45, 0.95, 0.58)
	hud_cp_label.text = "Base Camp"
	hud_vbox.add_child(hud_cp_label)

	toast_label = Label.new()
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.anchor_top = 0.14
	toast_label.anchor_bottom = 0.14
	toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 26)
	toast_label.modulate = Color(0.35, 1.0, 0.5)
	toast_label.visible = false
	hud_root.add_child(toast_label)

	# --- PAUSE PANEL ---
	pause_panel = _make_centered_panel(300)
	var pause_vbox := VBoxContainer.new()
	pause_vbox.add_theme_constant_override("separation", 10)
	pause_panel.add_child(pause_vbox)

	var pause_title := Label.new()
	pause_title.text = "PAUSED"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override("font_size", 26)
	pause_vbox.add_child(pause_title)

	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	resume_btn.custom_minimum_size = Vector2(0, 40)
	resume_btn.pressed.connect(func(): resume_pressed.emit())
	pause_vbox.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Restart"
	restart_btn.custom_minimum_size = Vector2(0, 40)
	restart_btn.pressed.connect(func(): restart_pressed.emit())
	pause_vbox.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Main Menu"
	menu_btn.custom_minimum_size = Vector2(0, 40)
	menu_btn.pressed.connect(func(): menu_pressed.emit())
	pause_vbox.add_child(menu_btn)

	# --- FINISH PANEL (top-center so the orbiting celebration camera stays clear!) ---
	finish_panel = PanelContainer.new()
	finish_panel.custom_minimum_size = Vector2(390, 0)
	finish_panel.anchor_left = 0.5
	finish_panel.anchor_right = 0.5
	finish_panel.anchor_top = 0.04
	finish_panel.anchor_bottom = 0.04
	finish_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	finish_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.80)))
	add_child(finish_panel)
	var fin_vbox := VBoxContainer.new()
	fin_vbox.add_theme_constant_override("separation", 8)
	finish_panel.add_child(fin_vbox)

	var fin_title := Label.new()
	fin_title.text = "CONGRATULATIONS!"
	fin_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fin_title.add_theme_font_size_override("font_size", 30)
	fin_title.modulate = Color(1.0, 0.88, 0.25)
	fin_vbox.add_child(fin_title)

	var fin_sub := Label.new()
	fin_sub.text = "You conquered the Mountain Summit!"
	fin_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fin_sub.modulate = Color(0.85, 0.94, 1.0)
	fin_vbox.add_child(fin_sub)

	finish_stats_label = Label.new()
	finish_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fin_vbox.add_child(finish_stats_label)

	var fin_btn_row := HBoxContainer.new()
	fin_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fin_btn_row.add_theme_constant_override("separation", 12)
	fin_vbox.add_child(fin_btn_row)

	var fin_again_btn := Button.new()
	fin_again_btn.text = "Play Again"
	fin_again_btn.custom_minimum_size = Vector2(140, 42)
	fin_again_btn.pressed.connect(func(): restart_pressed.emit())
	fin_btn_row.add_child(fin_again_btn)

	var fin_menu_btn := Button.new()
	fin_menu_btn.text = "Main Menu"
	fin_menu_btn.custom_minimum_size = Vector2(140, 42)
	fin_menu_btn.pressed.connect(func(): menu_pressed.emit())
	fin_btn_row.add_child(fin_menu_btn)


func _on_login_pressed() -> void:
	var typed: String = name_input.text.strip_edges()
	if typed.is_empty():
		typed = "Climber"
	player_name = typed
	_save_profile()
	login_changed.emit(player_name)
	show_menu()


func _on_guest_pressed() -> void:
	player_name = "Guest"
	_save_profile()
	login_changed.emit(player_name)
	show_menu()


func _format_time(seconds: float) -> String:
	var total: int = int(seconds)
	var mins: int = total / 60
	var secs: int = total % 60
	return "%02d:%02d" % [mins, secs]


func _hide_all() -> void:
	login_panel.visible = false
	menu_panel.visible = false
	hud_root.visible = false
	pause_panel.visible = false
	finish_panel.visible = false


func show_login() -> void:
	_hide_all()
	name_input.text = player_name if player_name != "Guest" else ""
	login_panel.visible = true


func show_menu() -> void:
	_hide_all()
	welcome_label.text = "Climber: %s" % player_name
	if best_time > 0.0:
		best_label.text = "Best Time: %s" % _format_time(best_time)
	else:
		best_label.text = "Best Time: --:--"
	menu_panel.visible = true


func show_hud() -> void:
	_hide_all()
	hud_name_label.text = player_name
	hud_root.visible = true


func show_pause() -> void:
	_hide_all()
	pause_panel.visible = true


func show_finish(run_time: float) -> void:
	_hide_all()
	var is_new_best: bool = (best_time <= 0.0) or (run_time < best_time)
	if is_new_best:
		best_time = run_time
		_save_profile()
	var extra: String = "  (NEW BEST!)" if is_new_best else ""
	finish_stats_label.text = "Climber: %s\nTime: %s%s\nBest: %s" % [
		player_name,
		_format_time(run_time),
		extra,
		_format_time(best_time)
	]
	finish_panel.visible = true


func update_hud(_distance_m: float, checkpoint_m: int, run_time: float) -> void:
	if checkpoint_m <= 0:
		hud_cp_label.text = "Checkpoint: Base Camp"
	else:
		var cp_num: int = checkpoint_m / 50
		hud_cp_label.text = "Checkpoint: Camp %d" % cp_num
	hud_timer_label.text = "Time: %s" % _format_time(run_time)


func show_toast(msg: String, color: Color = Color(0.35, 1.0, 0.5), duration: float = 2.2) -> void:
	toast_label.text = msg
	toast_label.modulate = color
	toast_label.visible = true
	toast_timer = duration
