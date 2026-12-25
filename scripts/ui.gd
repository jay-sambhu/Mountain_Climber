extends CanvasLayer

signal play_level_pressed(level_num: int)
signal next_level_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal login_changed(player_name: String)
signal flag_selected(flag_id: String)
signal mute_toggled
signal ui_clicked

const SAVE_PATH: String = "user://player.cfg"

const LEVEL_LABELS: Array[Dictionary] = [
	{"num": 1, "name": "Level 1: Pokhara → Nayapul", "diff": "Easy"},
	{"num": 2, "name": "Level 2: Nayapul → Ulleri", "diff": "Easy-Med"},
	{"num": 3, "name": "Level 3: Ulleri → Ghorepani", "diff": "Medium"},
	{"num": 4, "name": "Level 4: Ghorepani → Tadapani", "diff": "Hard"},
	{"num": 5, "name": "Level 5: Tadapani → Poon Hill", "diff": "Master"},
]

var player_name: String = ""
var best_time: float = 0.0
var selected_flag_id: String = "nepal"
var selected_level: int = 1
var unlocked_level: int = 1

var login_panel: PanelContainer
var name_input: LineEdit
var menu_panel: PanelContainer
var welcome_label: Label
var best_label: Label
var menu_flag_preview: TextureRect
var menu_flag_label: Label
var menu_play_btn: Button
var mute_btn: Button

var level_panel: PanelContainer
var level_buttons: Dictionary = {}

var store_panel: PanelContainer
var store_buttons: Dictionary = {}

var hud_root: Control
var hud_name_label: Label
var hud_level_label: Label
var hud_cp_label: Label
var hud_timer_label: Label
var toast_label: Label
var toast_timer: float = 0.0

var pause_panel: PanelContainer
var finish_panel: PanelContainer
var finish_title_label: Label
var finish_sub_label: Label
var finish_stats_label: Label
var finish_next_btn: Button


func _ready() -> void:
	_load_profile()
	_build_ui()
	flag_selected.emit(selected_flag_id)
	if player_name.is_empty():
		show_login()
	else:
		show_menu()


func get_selected_flag_id() -> String:
	return selected_flag_id


func get_selected_level() -> int:
	return selected_level


func unlock_next_level(completed_level: int) -> void:
	if completed_level >= unlocked_level and unlocked_level < 5:
		unlocked_level = completed_level + 1
		_save_profile()


func set_mute_label(is_muted: bool) -> void:
	if mute_btn:
		mute_btn.text = "Sound: OFF" if is_muted else "Sound: ON"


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
		selected_flag_id = str(cfg.get_value("player", "flag_id", "nepal"))
		unlocked_level = clampi(int(cfg.get_value("player", "unlocked_level", 1)), 1, 5)


func _save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "best_time", best_time)
	cfg.set_value("player", "flag_id", selected_flag_id)
	cfg.set_value("player", "unlocked_level", unlocked_level)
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
	var flag_lib = load("res://scripts/flag_library.gd")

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
	login_sub.text = "Annapurna Trail • 5 Stages"
	login_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_sub.modulate = Color(0.8, 0.88, 0.96)
	login_vbox.add_child(login_sub)

	name_input = LineEdit.new()
	name_input.placeholder_text = "Your climber name..."
	name_input.max_length = 18
	login_vbox.add_child(name_input)

	var login_btn := Button.new()
	login_btn.text = "Login / Continue"
	login_btn.custom_minimum_size = Vector2(0, 42)
	login_btn.pressed.connect(func(): ui_clicked.emit(); _on_login_pressed())
	login_vbox.add_child(login_btn)

	var guest_btn := Button.new()
	guest_btn.text = "Play as Guest"
	guest_btn.custom_minimum_size = Vector2(0, 38)
	guest_btn.pressed.connect(func(): ui_clicked.emit(); _on_guest_pressed())
	login_vbox.add_child(guest_btn)

	# --- START MENU PANEL ---
	menu_panel = _make_centered_panel(420)
	var menu_vbox := VBoxContainer.new()
	menu_vbox.add_theme_constant_override("separation", 10)
	menu_panel.add_child(menu_vbox)

	var title := Label.new()
	title.text = "MOUNTAIN CLIMBER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	menu_vbox.add_child(title)

	var route_sub := Label.new()
	route_sub.text = "Annapurna Trail • Pokhara → Poon Hill"
	route_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route_sub.modulate = Color(0.76, 0.90, 1.0)
	menu_vbox.add_child(route_sub)

	welcome_label = Label.new()
	welcome_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	welcome_label.modulate = Color(0.98, 0.86, 0.45)
	menu_vbox.add_child(welcome_label)

	var flag_row := HBoxContainer.new()
	flag_row.alignment = BoxContainer.ALIGNMENT_CENTER
	flag_row.add_theme_constant_override("separation", 10)
	menu_vbox.add_child(flag_row)

	menu_flag_preview = TextureRect.new()
	menu_flag_preview.custom_minimum_size = Vector2(48, 32)
	menu_flag_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_flag_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flag_row.add_child(menu_flag_preview)

	menu_flag_label = Label.new()
	menu_flag_label.modulate = Color(0.9, 0.94, 0.98)
	flag_row.add_child(menu_flag_label)

	best_label = Label.new()
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_label.modulate = Color(0.75, 0.9, 1.0)
	menu_vbox.add_child(best_label)

	menu_play_btn = Button.new()
	menu_play_btn.text = "PLAY LEVEL %d" % selected_level
	menu_play_btn.custom_minimum_size = Vector2(0, 46)
	menu_play_btn.pressed.connect(func(): ui_clicked.emit(); play_level_pressed.emit(selected_level))
	menu_vbox.add_child(menu_play_btn)

	var levels_btn := Button.new()
	levels_btn.text = "Select Level (1–5)"
	levels_btn.custom_minimum_size = Vector2(0, 40)
	levels_btn.pressed.connect(func(): ui_clicked.emit(); show_levels())
	menu_vbox.add_child(levels_btn)

	var store_btn := Button.new()
	store_btn.text = "Base Camp Store (Flags)"
	store_btn.custom_minimum_size = Vector2(0, 40)
	store_btn.pressed.connect(func(): ui_clicked.emit(); show_store())
	menu_vbox.add_child(store_btn)

	var bottom_row := HBoxContainer.new()
	bottom_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_row.add_theme_constant_override("separation", 10)
	menu_vbox.add_child(bottom_row)

	mute_btn = Button.new()
	mute_btn.text = "Sound: ON"
	mute_btn.custom_minimum_size = Vector2(140, 34)
	mute_btn.pressed.connect(func(): mute_toggled.emit())
	bottom_row.add_child(mute_btn)

	var switch_btn := Button.new()
	switch_btn.text = "Switch User"
	switch_btn.custom_minimum_size = Vector2(140, 34)
	switch_btn.pressed.connect(func(): ui_clicked.emit(); show_login())
	bottom_row.add_child(switch_btn)

	var controls_hint := Label.new()
	controls_hint.text = "WASD: Move  •  Space: Jump  •  Mouse: Look  •  Esc: Pause"
	controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_hint.add_theme_font_size_override("font_size", 12)
	controls_hint.modulate = Color(0.78, 0.82, 0.88)
	menu_vbox.add_child(controls_hint)

	# --- LEVEL SELECT PANEL ---
	level_panel = _make_centered_panel(460)
	var lvl_vbox := VBoxContainer.new()
	lvl_vbox.add_theme_constant_override("separation", 10)
	level_panel.add_child(lvl_vbox)

	var lvl_title := Label.new()
	lvl_title.text = "SELECT LEVEL"
	lvl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_title.add_theme_font_size_override("font_size", 28)
	lvl_title.modulate = Color(1.0, 0.88, 0.35)
	lvl_vbox.add_child(lvl_title)

	for info in LEVEL_LABELS:
		var num: int = int(info["num"])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		btn.pressed.connect(func(): ui_clicked.emit(); _on_level_picked(num))
		lvl_vbox.add_child(btn)
		level_buttons[num] = btn

	var lvl_back := Button.new()
	lvl_back.text = "Back to Menu"
	lvl_back.custom_minimum_size = Vector2(0, 38)
	lvl_back.pressed.connect(func(): ui_clicked.emit(); show_menu())
	lvl_vbox.add_child(lvl_back)

	# --- BASE CAMP STORE (ASIAN COUNTRY FLAGS) ---
	store_panel = _make_centered_panel(540)
	var store_vbox := VBoxContainer.new()
	store_vbox.add_theme_constant_override("separation", 12)
	store_panel.add_child(store_vbox)

	var store_title := Label.new()
	store_title.text = "BASE CAMP STORE"
	store_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	store_title.add_theme_font_size_override("font_size", 28)
	store_title.modulate = Color(1.0, 0.88, 0.35)
	store_vbox.add_child(store_title)

	var store_sub := Label.new()
	store_sub.text = "Choose your Asian country flag for all Camps & Summits"
	store_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	store_sub.modulate = Color(0.82, 0.88, 0.96)
	store_vbox.add_child(store_sub)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	store_vbox.add_child(grid)

	for fid in flag_lib.FLAG_ORDER:
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 4)
		var tex_rect := TextureRect.new()
		tex_rect.texture = flag_lib.get_flag_texture(fid)
		tex_rect.custom_minimum_size = Vector2(96, 64)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(tex_rect)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(110, 32)
		btn.pressed.connect(func(): ui_clicked.emit(); _on_flag_picked(fid))
		card.add_child(btn)
		store_buttons[fid] = btn
		grid.add_child(card)

	var back_btn := Button.new()
	back_btn.text = "Back to Menu"
	back_btn.custom_minimum_size = Vector2(0, 40)
	back_btn.pressed.connect(func(): ui_clicked.emit(); show_menu())
	store_vbox.add_child(back_btn)

	# --- IN-GAME HUD (no distance readout!) ---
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

	hud_level_label = Label.new()
	hud_level_label.modulate = Color(0.75, 0.90, 1.0)
	hud_vbox.add_child(hud_level_label)

	hud_timer_label = Label.new()
	hud_timer_label.text = "Time: 00:00"
	hud_timer_label.add_theme_font_size_override("font_size", 18)
	hud_vbox.add_child(hud_timer_label)

	hud_cp_label = Label.new()
	hud_cp_label.modulate = Color(0.45, 0.95, 0.58)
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
	resume_btn.pressed.connect(func(): ui_clicked.emit(); resume_pressed.emit())
	pause_vbox.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Restart Level"
	restart_btn.custom_minimum_size = Vector2(0, 40)
	restart_btn.pressed.connect(func(): ui_clicked.emit(); restart_pressed.emit())
	pause_vbox.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Main Menu"
	menu_btn.custom_minimum_size = Vector2(0, 40)
	menu_btn.pressed.connect(func(): ui_clicked.emit(); menu_pressed.emit())
	pause_vbox.add_child(menu_btn)

	# --- FINISH PANEL (top-center so confetti & orbiting celebration camera shine!) ---
	finish_panel = PanelContainer.new()
	finish_panel.custom_minimum_size = Vector2(430, 0)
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

	finish_title_label = Label.new()
	finish_title_label.text = "CONGRATULATIONS!"
	finish_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_title_label.add_theme_font_size_override("font_size", 30)
	finish_title_label.modulate = Color(1.0, 0.88, 0.25)
	fin_vbox.add_child(finish_title_label)

	finish_sub_label = Label.new()
	finish_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_sub_label.modulate = Color(0.85, 0.94, 1.0)
	fin_vbox.add_child(finish_sub_label)

	finish_stats_label = Label.new()
	finish_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fin_vbox.add_child(finish_stats_label)

	var fin_btn_row := HBoxContainer.new()
	fin_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fin_btn_row.add_theme_constant_override("separation", 10)
	fin_vbox.add_child(fin_btn_row)

	finish_next_btn = Button.new()
	finish_next_btn.text = "Next Level"
	finish_next_btn.custom_minimum_size = Vector2(125, 42)
	finish_next_btn.pressed.connect(func(): ui_clicked.emit(); next_level_pressed.emit())
	fin_btn_row.add_child(finish_next_btn)

	var fin_again_btn := Button.new()
	fin_again_btn.text = "Replay"
	fin_again_btn.custom_minimum_size = Vector2(105, 42)
	fin_again_btn.pressed.connect(func(): ui_clicked.emit(); restart_pressed.emit())
	fin_btn_row.add_child(fin_again_btn)

	var fin_menu_btn := Button.new()
	fin_menu_btn.text = "Menu"
	fin_menu_btn.custom_minimum_size = Vector2(105, 42)
	fin_menu_btn.pressed.connect(func(): ui_clicked.emit(); menu_pressed.emit())
	fin_btn_row.add_child(fin_menu_btn)

	_refresh_flag_ui()
	_refresh_level_ui()


func _refresh_level_ui() -> void:
	for info in LEVEL_LABELS:
		var num: int = int(info["num"])
		var btn: Button = level_buttons[num]
		var unlocked: bool = num <= unlocked_level
		if unlocked:
			var mark: String = "► " if num == selected_level else ""
			btn.text = "%s%s  [%s]" % [mark, info["name"], info["diff"]]
			btn.disabled = false
		else:
			btn.text = "🔒 %s  [%s]" % [info["name"], info["diff"]]
			btn.disabled = true


func _refresh_flag_ui() -> void:
	var flag_lib = load("res://scripts/flag_library.gd")
	var fname: String = str(flag_lib.FLAG_NAMES.get(selected_flag_id, "Nepal"))
	if menu_flag_preview:
		menu_flag_preview.texture = flag_lib.get_flag_texture(selected_flag_id)
	if menu_flag_label:
		menu_flag_label.text = "Flag: %s" % fname
	for fid in store_buttons.keys():
		var btn: Button = store_buttons[fid]
		var label_name: String = str(flag_lib.FLAG_NAMES.get(fid, fid))
		if fid == selected_flag_id:
			btn.text = "✓ %s" % label_name
			btn.modulate = Color(0.55, 1.0, 0.65)
		else:
			btn.text = label_name
			btn.modulate = Color(1, 1, 1)


func _on_level_picked(level_num: int) -> void:
	selected_level = level_num
	_refresh_level_ui()
	play_level_pressed.emit(level_num)


func _on_flag_picked(flag_id: String) -> void:
	selected_flag_id = flag_id
	_save_profile()
	_refresh_flag_ui()
	flag_selected.emit(flag_id)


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
	level_panel.visible = false
	store_panel.visible = false
	hud_root.visible = false
	pause_panel.visible = false
	finish_panel.visible = false


func show_login() -> void:
	_hide_all()
	name_input.text = player_name if player_name != "Guest" else ""
	login_panel.visible = true


func show_menu() -> void:
	_hide_all()
	_refresh_flag_ui()
	_refresh_level_ui()
	if menu_play_btn:
		menu_play_btn.text = "PLAY LEVEL %d" % selected_level
	welcome_label.text = "Climber: %s" % player_name
	if best_time > 0.0:
		best_label.text = "Best Time: %s" % _format_time(best_time)
	else:
		best_label.text = "Best Time: --:--"
	menu_panel.visible = true


func show_levels() -> void:
	_hide_all()
	_refresh_level_ui()
	level_panel.visible = true


func show_store() -> void:
	_hide_all()
	_refresh_flag_ui()
	store_panel.visible = true


func show_hud(level_num: int) -> void:
	_hide_all()
	hud_name_label.text = player_name
	hud_level_label.text = "Level %d / 5" % level_num
	hud_root.visible = true


func show_pause() -> void:
	_hide_all()
	pause_panel.visible = true


func show_finish(level_num: int, end_name: String, run_time: float) -> void:
	_hide_all()
	unlock_next_level(level_num)
	if level_num >= 5:
		finish_title_label.text = "CONGRATULATIONS!"
		finish_sub_label.text = "You conquered Poon Hill Summit!"
		finish_next_btn.visible = false
		var is_new_best: bool = (best_time <= 0.0) or (run_time < best_time)
		if is_new_best:
			best_time = run_time
			_save_profile()
		var extra: String = "  (NEW BEST!)" if is_new_best else ""
		finish_stats_label.text = "Climber: %s\nTime: %s%s\nBest: %s" % [player_name, _format_time(run_time), extra, _format_time(best_time)]
	else:
		finish_title_label.text = "LEVEL %d COMPLETE!" % level_num
		finish_sub_label.text = "Reached %s! Next stage unlocked!" % end_name
		finish_next_btn.visible = true
		finish_stats_label.text = "Climber: %s\nTime: %s" % [player_name, _format_time(run_time)]
	finish_panel.visible = true


func update_hud(camp_name: String, run_time: float) -> void:
	hud_cp_label.text = "Camp: %s" % camp_name
	hud_timer_label.text = "Time: %s" % _format_time(run_time)


func show_toast(msg: String, color: Color = Color(0.35, 1.0, 0.5), duration: float = 2.2) -> void:
	toast_label.text = msg
	toast_label.modulate = color
	toast_label.visible = true
	toast_timer = duration
