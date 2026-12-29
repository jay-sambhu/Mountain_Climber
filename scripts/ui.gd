extends CanvasLayer

signal play_level_pressed(level_num: int)
signal next_level_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal login_changed(player_name: String)
signal flag_selected(flag_id: String)
signal bag_selected(bag_id: String)
signal boot_selected(boot_id: String)
signal glove_selected(glove_id: String)
signal sensitivity_changed(val: float)
signal touch_move_changed(dir: Vector2)
signal touch_jump_pressed
signal touch_sprint_changed(active: bool)
signal quality_mode_changed(mode: String)
signal auto_jump_changed(enabled: bool)
signal mute_toggled
signal ui_clicked

const SAVE_PATH: String = "user://player.cfg"
const YELLOW_ACCENT: Color = Color(1.0, 0.88, 0.22)
const PANEL_BG: Color = Color(0.06, 0.09, 0.15, 0.92)
const BORDER_SUBTLE: Color = Color(0.68, 0.78, 0.92, 0.24)
const DARK_TEXT: Color = Color(0.08, 0.08, 0.11)

var player_name: String = ""
var best_time: float = 0.0
var selected_flag_id: String = "nepal"
var selected_bag_id: String = "nepal"
var selected_boot_id: String = "trail_brown"
var selected_glove_id: String = "charcoal_fleece"
var rudraksha: int = 0
var owned_flags: Array = ["nepal"]
var owned_bags: Array = ["nepal"]
var owned_boots: Array = ["trail_brown"]
var owned_gloves: Array = ["charcoal_fleece"]
var mouse_sens: float = 0.003
var quality_mode: String = "auto"
var auto_jump_enabled: bool = false
var selected_level: int = 1
var selected_chapter: int = 1
var unlocked_level: int = 1
var _previous_screen: String = "menu"
var accent_color: Color = YELLOW_ACCENT
var _panel_base_widths: Dictionary = {}
var _settings_scroll: ScrollContainer
var _flag_scroll: ScrollContainer
var chapter_buttons: Dictionary = {}
var chapter_subtitle_label: Label

var login_panel: PanelContainer
var name_input: LineEdit
var menu_panel: PanelContainer
var welcome_label: Label
var best_label: Label
var menu_flag_preview: TextureRect
var menu_flag_label: Label
var menu_bag_label: Label
var menu_play_btn: Button
var mute_btn: Button

var level_panel: PanelContainer
var level_buttons: Dictionary = {}

var store_panel: PanelContainer
var store_rudraksha_label: Label
var menu_rudraksha_label: Label
var tab_flags_btn: Button
var tab_bags_btn: Button
var tab_boots_btn: Button
var tab_gloves_btn: Button
var flags_container: Control
var bags_container: Control
var boots_container: Control
var gloves_container: Control
var store_buttons: Dictionary = {}
var bag_buttons: Dictionary = {}
var boot_buttons: Dictionary = {}
var glove_buttons: Dictionary = {}

# Live 360° 3D Bag Preview
var bag_preview_pivot: Node3D
var bag_preview_body_mat: StandardMaterial3D
var bag_preview_patch_mat: StandardMaterial3D
var bag_preview_title: Label
var bag_dragging: bool = false
var bag_auto_spin: bool = true

var hud_root: Control
var hud_name_label: Label
var hud_level_label: Label
var hud_cp_label: Label
var hud_timer_label: Label
var toast_label: Label
var toast_timer: float = 0.0

var settings_gear_btn: Button
var settings_panel: PanelContainer
var settings_name_input: LineEdit
var settings_sens_slider: HSlider
var settings_sens_label: Label
var settings_mute_btn: Button
var settings_touch_btn: Button
var settings_quality_btn: Button
var settings_auto_jump_btn: Button
var settings_stats_label: Label
var ranking_panel: PanelContainer
var ranking_list_vbox: VBoxContainer
var help_panel: PanelContainer
var about_panel: PanelContainer
var touch_controls_root: Control
var touch_enabled: bool = false
var joystick_area: Control
var joystick_knob: TextureRect
var joystick_touch_idx: int = -1
var joystick_mouse_down: bool = false
var joystick_radius: float = 52.0
var _icon_check: ImageTexture
var _icon_play: ImageTexture

var pause_panel: PanelContainer
var finish_panel: PanelContainer
var finish_title_label: Label
var finish_sub_label: Label
var finish_stats_label: Label
var finish_next_btn: Button


func _ready() -> void:
	touch_enabled = DisplayServer.is_touchscreen_available()
	var theme_mgr = load("res://scripts/theme_manager.gd")
	var season_info: Dictionary = theme_mgr.get_current_theme()
	accent_color = season_info.get("accent", YELLOW_ACCENT)
	_icon_check = _create_check_icon()
	_icon_play = _create_play_icon()
	_load_profile()
	_build_ui()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()
	flag_selected.emit(selected_flag_id)
	bag_selected.emit(selected_bag_id)
	boot_selected.emit(selected_boot_id)
	glove_selected.emit(selected_glove_id)
	if player_name.is_empty():
		show_login()
	else:
		show_menu()


func get_selected_flag_id() -> String:
	return selected_flag_id


func get_selected_bag_id() -> String:
	return selected_bag_id


func get_selected_boot_id() -> String:
	return selected_boot_id


func get_selected_glove_id() -> String:
	return selected_glove_id


func award_rudraksha(amount: int) -> int:
	rudraksha += amount
	_save_profile()
	_refresh_rudraksha_ui()
	return rudraksha


func get_mouse_sensitivity() -> float:
	return mouse_sens


func get_quality_mode() -> String:
	return quality_mode


func get_auto_jump_enabled() -> bool:
	return auto_jump_enabled


func get_selected_level() -> int:
	return selected_level


func unlock_next_level(completed_level: int) -> void:
	if completed_level >= unlocked_level and unlocked_level < 40:
		unlocked_level = completed_level + 1
		_save_profile()


func set_mute_label(is_muted: bool) -> void:
	var txt: String = "Sound: OFF" if is_muted else "Sound: ON"
	if mute_btn:
		mute_btn.text = txt
	if settings_mute_btn:
		settings_mute_btn.text = txt


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.visible = false
	# Smooth 360° auto-rotation of the 3D bag inside Base Camp Store
	if store_panel and store_panel.visible and bags_container and bags_container.visible:
		if bag_preview_pivot and bag_auto_spin and not bag_dragging:
			bag_preview_pivot.rotate_y(delta * 0.95)


func _load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		player_name = str(cfg.get_value("player", "name", ""))
		best_time = float(cfg.get_value("player", "best_time", 0.0))
		selected_flag_id = str(cfg.get_value("player", "flag_id", "nepal"))
		selected_bag_id = str(cfg.get_value("player", "bag_id", "nepal"))
		selected_boot_id = str(cfg.get_value("player", "boot_id", "trail_brown"))
		selected_glove_id = str(cfg.get_value("player", "glove_id", "charcoal_fleece"))
		rudraksha = int(cfg.get_value("player", "rudraksha", 0))
		owned_flags = cfg.get_value("player", "owned_flags", ["nepal"])
		owned_bags = cfg.get_value("player", "owned_bags", ["nepal"])
		owned_boots = cfg.get_value("player", "owned_boots", ["trail_brown"])
		owned_gloves = cfg.get_value("player", "owned_gloves", ["charcoal_fleece"])
		if not owned_flags.has("nepal"):
			owned_flags.append("nepal")
		if not owned_bags.has("nepal"):
			owned_bags.append("nepal")
		if not owned_boots.has("trail_brown"):
			owned_boots.append("trail_brown")
		if not owned_gloves.has("charcoal_fleece"):
			owned_gloves.append("charcoal_fleece")
		mouse_sens = clamp(float(cfg.get_value("player", "mouse_sens", 0.003)), 0.001, 0.008)
		quality_mode = str(cfg.get_value("player", "quality_mode", "auto"))
		auto_jump_enabled = bool(cfg.get_value("player", "auto_jump", false))
		unlocked_level = clampi(int(cfg.get_value("player", "unlocked_level", 1)), 1, 40)


func _save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", player_name)
	cfg.set_value("player", "best_time", best_time)
	cfg.set_value("player", "flag_id", selected_flag_id)
	cfg.set_value("player", "bag_id", selected_bag_id)
	cfg.set_value("player", "boot_id", selected_boot_id)
	cfg.set_value("player", "glove_id", selected_glove_id)
	cfg.set_value("player", "rudraksha", rudraksha)
	cfg.set_value("player", "owned_flags", owned_flags)
	cfg.set_value("player", "owned_bags", owned_bags)
	cfg.set_value("player", "owned_boots", owned_boots)
	cfg.set_value("player", "owned_gloves", owned_gloves)
	cfg.set_value("player", "mouse_sens", mouse_sens)
	cfg.set_value("player", "quality_mode", quality_mode)
	cfg.set_value("player", "auto_jump", auto_jump_enabled)
	cfg.set_value("player", "unlocked_level", unlocked_level)
	cfg.save(SAVE_PATH)


func _make_card_style(bg: Color, border: Color = BORDER_SUBTLE) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 16
	sb.corner_radius_top_right = 16
	sb.corner_radius_bottom_left = 16
	sb.corner_radius_bottom_right = 16
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 7)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	return sb


func _make_pill_style(tint: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r, tint.g, tint.b, 0.16)
	sb.border_color = Color(tint.r, tint.g, tint.b, 0.48)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _style_button(btn: Button, is_primary: bool = false) -> void:
	var normal := StyleBoxFlat.new()
	normal.corner_radius_top_left = 10
	normal.corner_radius_top_right = 10
	normal.corner_radius_bottom_left = 10
	normal.corner_radius_bottom_right = 10
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6

	var hover := normal.duplicate() as StyleBoxFlat
	var pressed := normal.duplicate() as StyleBoxFlat

	if is_primary:
		normal.bg_color = accent_color
		normal.border_color = accent_color.darkened(0.28)
		normal.border_width_left = 0
		normal.border_width_right = 0
		normal.border_width_top = 0
		normal.border_width_bottom = 3

		hover.bg_color = accent_color.lightened(0.10)
		hover.border_color = accent_color.darkened(0.20)
		hover.border_width_left = 0
		hover.border_width_right = 0
		hover.border_width_top = 0
		hover.border_width_bottom = 3

		pressed.bg_color = accent_color.darkened(0.08)
		pressed.border_color = accent_color.darkened(0.32)
		pressed.border_width_left = 0
		pressed.border_width_right = 0
		pressed.border_width_top = 0
		pressed.border_width_bottom = 1
		pressed.content_margin_top = 8
		pressed.content_margin_bottom = 4

		btn.add_theme_color_override("font_color", DARK_TEXT)
		btn.add_theme_color_override("font_hover_color", DARK_TEXT)
		btn.add_theme_color_override("font_focus_color", DARK_TEXT)
		btn.add_theme_color_override("font_pressed_color", DARK_TEXT)
	else:
		normal.bg_color = Color(0.11, 0.15, 0.23, 0.88)
		normal.border_color = Color(0.55, 0.66, 0.82, 0.30)
		normal.border_width_left = 1
		normal.border_width_right = 1
		normal.border_width_top = 1
		normal.border_width_bottom = 1

		hover.bg_color = Color(0.16, 0.21, 0.31, 0.96)
		hover.border_color = Color(0.76, 0.84, 0.96, 0.72)
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 1

		pressed.bg_color = Color(0.09, 0.12, 0.19, 1.0)
		pressed.border_color = accent_color
		pressed.border_width_left = 1
		pressed.border_width_right = 1
		pressed.border_width_top = 1
		pressed.border_width_bottom = 1

		btn.add_theme_color_override("font_color", Color(0.92, 0.95, 0.99))
		btn.add_theme_color_override("font_hover_color", Color(0.98, 0.99, 1.0))
		btn.add_theme_color_override("font_focus_color", Color(0.98, 0.99, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(0.98, 0.99, 1.0))

	var disabled_sb := StyleBoxFlat.new()
	disabled_sb.bg_color = Color(0.08, 0.10, 0.15, 0.68)
	disabled_sb.border_color = Color(0.30, 0.35, 0.44, 0.28)
	disabled_sb.border_width_left = 1
	disabled_sb.border_width_right = 1
	disabled_sb.border_width_top = 1
	disabled_sb.border_width_bottom = 1
	disabled_sb.corner_radius_top_left = 10
	disabled_sb.corner_radius_top_right = 10
	disabled_sb.corner_radius_bottom_left = 10
	disabled_sb.corner_radius_bottom_right = 10
	disabled_sb.content_margin_left = 12
	disabled_sb.content_margin_right = 12
	disabled_sb.content_margin_top = 6
	disabled_sb.content_margin_bottom = 6

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.54, 0.62, 0.85))


func _make_centered_panel(width: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", _make_card_style(PANEL_BG))
	add_child(panel)
	_panel_base_widths[panel] = width
	return panel


func _apply_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	var max_w: float = max(240.0, vp_size.x - 24.0)
	for panel in _panel_base_widths.keys():
		if is_instance_valid(panel):
			panel.custom_minimum_size.x = min(float(_panel_base_widths[panel]), max_w)
	if finish_panel and is_instance_valid(finish_panel):
		finish_panel.custom_minimum_size.x = min(440.0, max_w)
	if _flag_scroll and is_instance_valid(_flag_scroll):
		_flag_scroll.custom_minimum_size.x = min(560.0, max(220.0, vp_size.x - 72.0))
		_flag_scroll.custom_minimum_size.y = min(320.0, max(160.0, vp_size.y - 250.0))
	if _settings_scroll and is_instance_valid(_settings_scroll):
		_settings_scroll.custom_minimum_size.y = min(360.0, max(180.0, vp_size.y - 160.0))


func _build_ui() -> void:
	var flag_lib = load("res://scripts/flag_library.gd")

	# --- LOGIN PANEL ---
	login_panel = _make_centered_panel(390)
	var login_vbox := VBoxContainer.new()
	login_vbox.add_theme_constant_override("separation", 12)
	login_panel.add_child(login_vbox)

	var login_badge := Label.new()
	login_badge.text = "ANNAPURNA EXPEDITION"
	login_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_badge.add_theme_font_size_override("font_size", 12)
	login_badge.modulate = accent_color
	login_vbox.add_child(login_badge)

	var login_title := Label.new()
	login_title.text = "MOUNTAIN CLIMBER"
	login_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_title.add_theme_font_size_override("font_size", 30)
	login_vbox.add_child(login_title)

	var login_sub := Label.new()
	login_sub.text = "Claim your climber username or continue as Guest"
	login_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_sub.modulate = Color(0.76, 0.85, 0.96)
	login_vbox.add_child(login_sub)

	name_input = LineEdit.new()
	name_input.placeholder_text = "Claim username (e.g. suman)..."
	name_input.max_length = 18
	name_input.custom_minimum_size = Vector2(0, 40)
	login_vbox.add_child(name_input)

	var login_btn := Button.new()
	login_btn.text = "LOGIN / CONTINUE"
	login_btn.custom_minimum_size = Vector2(0, 44)
	_style_button(login_btn, true)
	login_btn.pressed.connect(func(): ui_clicked.emit(); _on_login_pressed())
	login_vbox.add_child(login_btn)

	var guest_btn := Button.new()
	guest_btn.text = "Play as Guest"
	guest_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(guest_btn, false)
	guest_btn.pressed.connect(func(): ui_clicked.emit(); _on_guest_pressed())
	login_vbox.add_child(guest_btn)

	# --- MODERN START MENU PANEL ---
	menu_panel = _make_centered_panel(450)
	var menu_vbox := VBoxContainer.new()
	menu_vbox.add_theme_constant_override("separation", 10)
	menu_panel.add_child(menu_vbox)

	var theme_mgr = load("res://scripts/theme_manager.gd")
	var season_info: Dictionary = theme_mgr.get_current_theme()
	var badge_pill := PanelContainer.new()
	badge_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge_pill.add_theme_stylebox_override("panel", _make_pill_style(accent_color))
	menu_vbox.add_child(badge_pill)

	var menu_badge := Label.new()
	menu_badge.text = str(season_info["badge"]).to_upper()
	menu_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_badge.add_theme_font_size_override("font_size", 11)
	menu_badge.modulate = accent_color
	badge_pill.add_child(menu_badge)

	var title := Label.new()
	title.text = "MOUNTAIN CLIMBER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	menu_vbox.add_child(title)

	var info_card := PanelContainer.new()
	var info_style := _make_card_style(Color(0.10, 0.14, 0.22, 0.85), Color(0.55, 0.68, 0.85, 0.24))
	info_style.content_margin_left = 14
	info_style.content_margin_right = 14
	info_style.content_margin_top = 10
	info_style.content_margin_bottom = 10
	info_style.shadow_size = 6
	info_style.shadow_offset = Vector2(0, 3)
	info_card.add_theme_stylebox_override("panel", info_style)
	menu_vbox.add_child(info_card)

	var info_strip := HBoxContainer.new()
	info_strip.add_theme_constant_override("separation", 12)
	info_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	info_card.add_child(info_strip)

	# Left column: Flag preview + Climber name + Best time
	var left_col := HBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 10)
	left_col.alignment = BoxContainer.ALIGNMENT_BEGIN
	info_strip.add_child(left_col)

	menu_flag_preview = TextureRect.new()
	menu_flag_preview.custom_minimum_size = Vector2(44, 30)
	menu_flag_preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_flag_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_flag_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_col.add_child(menu_flag_preview)

	var left_meta := VBoxContainer.new()
	left_meta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_meta.add_theme_constant_override("separation", 1)
	left_col.add_child(left_meta)

	welcome_label = Label.new()
	welcome_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	welcome_label.add_theme_font_size_override("font_size", 14)
	welcome_label.modulate = Color(0.95, 0.97, 1.0)
	left_meta.add_child(welcome_label)

	best_label = Label.new()
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	best_label.add_theme_font_size_override("font_size", 12)
	best_label.modulate = Color(0.70, 0.84, 0.96)
	left_meta.add_child(best_label)

	# Right column: Rudraksha pill + Bag name
	var right_col := VBoxContainer.new()
	right_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_col.add_theme_constant_override("separation", 3)
	info_strip.add_child(right_col)

	var rud_pill := PanelContainer.new()
	rud_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	rud_pill.add_theme_stylebox_override("panel", _make_pill_style(YELLOW_ACCENT))
	right_col.add_child(rud_pill)

	var menu_rud_row := HBoxContainer.new()
	menu_rud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_rud_row.add_theme_constant_override("separation", 5)
	rud_pill.add_child(menu_rud_row)

	var gear_cat_m = load("res://scripts/gear_catalog.gd")
	var menu_rud_icon := TextureRect.new()
	menu_rud_icon.texture = gear_cat_m.get_rudraksha_icon()
	menu_rud_icon.custom_minimum_size = Vector2(18, 18)
	menu_rud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	menu_rud_row.add_child(menu_rud_icon)

	menu_rudraksha_label = Label.new()
	menu_rudraksha_label.add_theme_font_size_override("font_size", 12)
	menu_rudraksha_label.modulate = YELLOW_ACCENT
	menu_rud_row.add_child(menu_rudraksha_label)

	menu_bag_label = Label.new()
	menu_bag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu_bag_label.add_theme_font_size_override("font_size", 12)
	menu_bag_label.modulate = Color(0.76, 0.88, 1.0)
	right_col.add_child(menu_bag_label)

	menu_play_btn = Button.new()
	menu_play_btn.text = "PLAY LEVEL %d" % selected_level
	menu_play_btn.custom_minimum_size = Vector2(0, 50)
	_style_button(menu_play_btn, true)
	menu_play_btn.pressed.connect(func(): ui_clicked.emit(); play_level_pressed.emit(selected_level))
	menu_vbox.add_child(menu_play_btn)

	# Simple 2-column primary actions: Levels | Store
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	menu_vbox.add_child(action_row)

	var levels_btn := Button.new()
	levels_btn.text = "Levels"
	levels_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels_btn.custom_minimum_size = Vector2(0, 42)
	_style_button(levels_btn, false)
	levels_btn.pressed.connect(func(): ui_clicked.emit(); show_levels())
	action_row.add_child(levels_btn)

	var store_btn := Button.new()
	store_btn.text = "Store"
	store_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store_btn.custom_minimum_size = Vector2(0, 42)
	_style_button(store_btn, false)
	store_btn.pressed.connect(func(): ui_clicked.emit(); show_store("flags"))
	action_row.add_child(store_btn)

	# Clean bottom bar: Tutorial | Help | About
	var nav_row := HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 8)
	menu_vbox.add_child(nav_row)

	var tut_btn := Button.new()
	tut_btn.text = "Tutorial"
	tut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_btn.custom_minimum_size = Vector2(0, 36)
	_style_button(tut_btn, false)
	tut_btn.pressed.connect(func(): ui_clicked.emit(); _on_level_picked(0))
	nav_row.add_child(tut_btn)

	var help_btn := Button.new()
	help_btn.text = "Help"
	help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_btn.custom_minimum_size = Vector2(0, 36)
	_style_button(help_btn, false)
	help_btn.pressed.connect(func(): ui_clicked.emit(); show_help())
	nav_row.add_child(help_btn)

	var about_btn := Button.new()
	about_btn.text = "About"
	about_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about_btn.custom_minimum_size = Vector2(0, 36)
	_style_button(about_btn, false)
	about_btn.pressed.connect(func(): ui_clicked.emit(); show_about())
	nav_row.add_child(about_btn)

	var controls_hint := Label.new()
	controls_hint.text = "WASD / Arrows: Move  •  Space: Jump  •  Joystick on Mobile"
	controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_hint.add_theme_font_size_override("font_size", 11)
	controls_hint.modulate = Color(0.75, 0.80, 0.88)
	menu_vbox.add_child(controls_hint)

	# --- CHAPTER & LEVEL SELECT PANEL (8 Chapters x 5 Levels = 40, GRID STYLE!) ---
	level_panel = _make_centered_panel(620)
	var lvl_vbox := VBoxContainer.new()
	lvl_vbox.add_theme_constant_override("separation", 10)
	level_panel.add_child(lvl_vbox)

	var lvl_title := Label.new()
	lvl_title.text = "SELECT CHAPTER & LEVEL"
	lvl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_title.add_theme_font_size_override("font_size", 26)
	lvl_title.modulate = accent_color
	lvl_vbox.add_child(lvl_title)

	# 4x2 Nepali City Chapter Grid (8 Chapters!)
	var chapters_lib = load("res://scripts/chapters_data.gd")
	var ch_grid := GridContainer.new()
	ch_grid.columns = 4
	ch_grid.add_theme_constant_override("h_separation", 6)
	ch_grid.add_theme_constant_override("v_separation", 6)
	lvl_vbox.add_child(ch_grid)

	for ch_info in chapters_lib.CHAPTER_LIST:
		var ch_num: int = int(ch_info["num"])
		var cbtn := Button.new()
		cbtn.text = str(ch_info["city"])
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(0, 34)
		_style_button(cbtn, ch_num == selected_chapter)
		cbtn.pressed.connect(func(): ui_clicked.emit(); _on_chapter_picked(ch_num))
		ch_grid.add_child(cbtn)
		chapter_buttons[ch_num] = cbtn

	chapter_subtitle_label = Label.new()
	chapter_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter_subtitle_label.modulate = Color(0.76, 0.90, 1.0)
	lvl_vbox.add_child(chapter_subtitle_label)

	# Clean Grid-Style 5-Level cards inside the active chapter
	var lvl_grid := GridContainer.new()
	lvl_grid.columns = 2
	lvl_grid.add_theme_constant_override("h_separation", 8)
	lvl_grid.add_theme_constant_override("v_separation", 8)
	lvl_vbox.add_child(lvl_grid)
	for slot in range(1, 6):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(260, 56)
		_style_button(btn, false)
		var slot_copy: int = slot
		btn.pressed.connect(func(): ui_clicked.emit(); _on_chapter_level_picked(slot_copy))
		lvl_grid.add_child(btn)
		level_buttons[slot] = btn

	var lvl_back := Button.new()
	lvl_back.text = "Back to Menu"
	lvl_back.custom_minimum_size = Vector2(0, 38)
	_style_button(lvl_back, false)
	lvl_back.pressed.connect(func(): ui_clicked.emit(); show_menu())
	lvl_vbox.add_child(lvl_back)

	# --- BASE CAMP STORE (FLAGS & 360° BAGS) ---
	store_panel = _make_centered_panel(620)
	var store_vbox := VBoxContainer.new()
	store_vbox.add_theme_constant_override("separation", 12)
	store_panel.add_child(store_vbox)

	var store_title := Label.new()
	store_title.text = "BASE CAMP STORE"
	store_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	store_title.add_theme_font_size_override("font_size", 28)
	store_title.modulate = accent_color
	store_vbox.add_child(store_title)

	var store_rud_row := HBoxContainer.new()
	store_rud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	store_rud_row.add_theme_constant_override("separation", 6)
	store_vbox.add_child(store_rud_row)

	var gear_cat = load("res://scripts/gear_catalog.gd")
	var store_rud_icon := TextureRect.new()
	store_rud_icon.texture = gear_cat.get_rudraksha_icon()
	store_rud_icon.custom_minimum_size = Vector2(22, 22)
	store_rud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	store_rud_row.add_child(store_rud_icon)

	store_rudraksha_label = Label.new()
	store_rudraksha_label.modulate = YELLOW_ACCENT
	store_rud_row.add_child(store_rudraksha_label)

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 8)
	store_vbox.add_child(tab_row)

	tab_flags_btn = Button.new()
	tab_flags_btn.text = "Flags"
	tab_flags_btn.custom_minimum_size = Vector2(120, 36)
	_style_button(tab_flags_btn, true)
	tab_flags_btn.pressed.connect(func(): ui_clicked.emit(); _switch_store_tab("flags"))
	tab_row.add_child(tab_flags_btn)

	tab_bags_btn = Button.new()
	tab_bags_btn.text = "Bags (360°)"
	tab_bags_btn.custom_minimum_size = Vector2(135, 36)
	_style_button(tab_bags_btn, false)
	tab_bags_btn.pressed.connect(func(): ui_clicked.emit(); _switch_store_tab("bags"))
	tab_row.add_child(tab_bags_btn)

	tab_boots_btn = Button.new()
	tab_boots_btn.text = "Boots"
	tab_boots_btn.custom_minimum_size = Vector2(120, 36)
	_style_button(tab_boots_btn, false)
	tab_boots_btn.pressed.connect(func(): ui_clicked.emit(); _switch_store_tab("boots"))
	tab_row.add_child(tab_boots_btn)

	tab_gloves_btn = Button.new()
	tab_gloves_btn.text = "Gloves"
	tab_gloves_btn.custom_minimum_size = Vector2(120, 36)
	_style_button(tab_gloves_btn, false)
	tab_gloves_btn.pressed.connect(func(): ui_clicked.emit(); _switch_store_tab("gloves"))
	tab_row.add_child(tab_gloves_btn)

	# FLAGS TAB (scrollable grid for all 48 Asian countries!)
	flags_container = VBoxContainer.new()
	store_vbox.add_child(flags_container)
	_flag_scroll = ScrollContainer.new()
	_flag_scroll.custom_minimum_size = Vector2(560, 320)
	_flag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	flags_container.add_child(_flag_scroll)
	var flag_grid := GridContainer.new()
	flag_grid.columns = 4
	flag_grid.add_theme_constant_override("h_separation", 10)
	flag_grid.add_theme_constant_override("v_separation", 10)
	_flag_scroll.add_child(flag_grid)

	for fid in flag_lib.FLAG_ORDER:
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 4)
		var tex_rect := TextureRect.new()
		tex_rect.texture = flag_lib.get_flag_texture(fid)
		tex_rect.custom_minimum_size = Vector2(110, 68)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(tex_rect)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(124, 34)
		_style_button(btn, false)
		btn.pressed.connect(func(): ui_clicked.emit(); _on_flag_picked(fid))
		card.add_child(btn)
		store_buttons[fid] = btn
		flag_grid.add_child(card)

	# BAGS TAB (with live 360° 3D SubViewport preview!)
	bags_container = HBoxContainer.new()
	bags_container.visible = false
	bags_container.add_theme_constant_override("separation", 16)
	store_vbox.add_child(bags_container)

	var preview_vbox := VBoxContainer.new()
	preview_vbox.add_theme_constant_override("separation", 6)
	bags_container.add_child(preview_vbox)

	var preview_frame := PanelContainer.new()
	preview_frame.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.12, 0.19, 1.0), accent_color))
	preview_vbox.add_child(preview_frame)

	var vp_container := SubViewportContainer.new()
	vp_container.custom_minimum_size = Vector2(210, 210)
	vp_container.stretch = true
	vp_container.gui_input.connect(_on_bag_preview_input)
	preview_frame.add_child(vp_container)

	var vp := SubViewport.new()
	vp.size = Vector2i(210, 210)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp_container.add_child(vp)
	_build_3d_bag_preview(vp)

	bag_preview_title = Label.new()
	bag_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_preview_title.modulate = accent_color
	preview_vbox.add_child(bag_preview_title)

	var drag_hint := Label.new()
	drag_hint.text = "Drag to spin 360°"
	drag_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drag_hint.add_theme_font_size_override("font_size", 11)
	drag_hint.modulate = Color(0.75, 0.82, 0.90)
	preview_vbox.add_child(drag_hint)

	var bag_scroll := ScrollContainer.new()
	bag_scroll.custom_minimum_size = Vector2(325, 310)
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bags_container.add_child(bag_scroll)
	var bag_grid := GridContainer.new()
	bag_grid.columns = 2
	bag_grid.add_theme_constant_override("h_separation", 8)
	bag_grid.add_theme_constant_override("v_separation", 8)
	bag_scroll.add_child(bag_grid)

	for bid in flag_lib.FLAG_ORDER:
		var bbtn := Button.new()
		bbtn.custom_minimum_size = Vector2(148, 42)
		_style_button(bbtn, false)
		bbtn.pressed.connect(func(): ui_clicked.emit(); _on_bag_picked(bid))
		bag_buttons[bid] = bbtn
		bag_grid.add_child(bbtn)

	# BOOTS TAB
	boots_container = VBoxContainer.new()
	boots_container.visible = false
	store_vbox.add_child(boots_container)
	var boots_grid := GridContainer.new()
	boots_grid.columns = 2
	boots_grid.add_theme_constant_override("h_separation", 10)
	boots_grid.add_theme_constant_override("v_separation", 10)
	boots_container.add_child(boots_grid)
	for boot_id in gear_cat.BOOTS_ORDER:
		var b_btn := Button.new()
		b_btn.custom_minimum_size = Vector2(260, 48)
		_style_button(b_btn, false)
		var bc: String = boot_id
		b_btn.pressed.connect(func(): ui_clicked.emit(); _on_boot_picked(bc))
		boot_buttons[boot_id] = b_btn
		boots_grid.add_child(b_btn)

	# GLOVES TAB
	gloves_container = VBoxContainer.new()
	gloves_container.visible = false
	store_vbox.add_child(gloves_container)
	var gloves_grid := GridContainer.new()
	gloves_grid.columns = 2
	gloves_grid.add_theme_constant_override("h_separation", 10)
	gloves_grid.add_theme_constant_override("v_separation", 10)
	gloves_container.add_child(gloves_grid)
	for glove_id in gear_cat.GLOVES_ORDER:
		var g_btn := Button.new()
		g_btn.custom_minimum_size = Vector2(260, 48)
		_style_button(g_btn, false)
		var gc: String = glove_id
		g_btn.pressed.connect(func(): ui_clicked.emit(); _on_glove_picked(gc))
		glove_buttons[glove_id] = g_btn
		gloves_grid.add_child(g_btn)

	var back_btn := Button.new()
	back_btn.text = "Back to Menu"
	back_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(back_btn, false)
	back_btn.pressed.connect(func(): ui_clicked.emit(); show_menu())
	store_vbox.add_child(back_btn)

	# --- IN-GAME HUD ---
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	var hud_card := PanelContainer.new()
	hud_card.position = Vector2(16, 16)
	hud_card.custom_minimum_size = Vector2(240, 0)
	hud_card.add_theme_stylebox_override("panel", _make_card_style(Color(0.06, 0.09, 0.15, 0.78)))
	hud_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(hud_card)

	var hud_vbox := VBoxContainer.new()
	hud_vbox.add_theme_constant_override("separation", 4)
	hud_card.add_child(hud_vbox)

	hud_name_label = Label.new()
	hud_name_label.modulate = accent_color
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

	_build_touch_controls()

	# --- PAUSE PANEL ---
	pause_panel = _make_centered_panel(320)
	var pause_vbox := VBoxContainer.new()
	pause_vbox.add_theme_constant_override("separation", 10)
	pause_panel.add_child(pause_vbox)

	var pause_title := Label.new()
	pause_title.text = "PAUSED"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override("font_size", 26)
	pause_title.modulate = accent_color
	pause_vbox.add_child(pause_title)

	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	resume_btn.custom_minimum_size = Vector2(0, 42)
	_style_button(resume_btn, true)
	resume_btn.pressed.connect(func(): ui_clicked.emit(); resume_pressed.emit())
	pause_vbox.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "Restart Level"
	restart_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(restart_btn, false)
	restart_btn.pressed.connect(func(): ui_clicked.emit(); restart_pressed.emit())
	pause_vbox.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Main Menu"
	menu_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(menu_btn, false)
	menu_btn.pressed.connect(func(): ui_clicked.emit(); menu_pressed.emit())
	pause_vbox.add_child(menu_btn)

	# --- FINISH PANEL (top-center so confetti & orbiting camera stay clear!) ---
	finish_panel = PanelContainer.new()
	finish_panel.custom_minimum_size = Vector2(440, 0)
	finish_panel.anchor_left = 0.5
	finish_panel.anchor_right = 0.5
	finish_panel.anchor_top = 0.04
	finish_panel.anchor_bottom = 0.04
	finish_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	finish_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.06, 0.09, 0.15, 0.84)))
	add_child(finish_panel)
	var fin_vbox := VBoxContainer.new()
	fin_vbox.add_theme_constant_override("separation", 8)
	finish_panel.add_child(fin_vbox)

	finish_title_label = Label.new()
	finish_title_label.text = "CONGRATULATIONS!"
	finish_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_title_label.add_theme_font_size_override("font_size", 30)
	finish_title_label.modulate = accent_color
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
	finish_next_btn.custom_minimum_size = Vector2(130, 42)
	_style_button(finish_next_btn, true)
	finish_next_btn.pressed.connect(func(): ui_clicked.emit(); next_level_pressed.emit())
	fin_btn_row.add_child(finish_next_btn)

	var fin_again_btn := Button.new()
	fin_again_btn.text = "Replay"
	fin_again_btn.custom_minimum_size = Vector2(105, 42)
	_style_button(fin_again_btn, false)
	fin_again_btn.pressed.connect(func(): ui_clicked.emit(); restart_pressed.emit())
	fin_btn_row.add_child(fin_again_btn)

	var fin_menu_btn := Button.new()
	fin_menu_btn.text = "Menu"
	fin_menu_btn.custom_minimum_size = Vector2(105, 42)
	_style_button(fin_menu_btn, false)
	fin_menu_btn.pressed.connect(func(): ui_clicked.emit(); menu_pressed.emit())
	fin_btn_row.add_child(fin_menu_btn)

	_refresh_flag_ui()
	_refresh_bag_ui()
	_refresh_level_ui()

	# --- TOP-RIGHT CORNER SETTINGS GEAR ICON (procedural ImageTexture so web fonts never break!) ---
	settings_gear_btn = Button.new()
	settings_gear_btn.text = ""
	settings_gear_btn.icon = _create_gear_icon()
	settings_gear_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_gear_btn.expand_icon = true
	settings_gear_btn.tooltip_text = "Settings & Profile"
	settings_gear_btn.custom_minimum_size = Vector2(46, 46)
	settings_gear_btn.anchor_left = 1.0
	settings_gear_btn.anchor_right = 1.0
	settings_gear_btn.anchor_top = 0.0
	settings_gear_btn.anchor_bottom = 0.0
	settings_gear_btn.offset_left = -62
	settings_gear_btn.offset_right = -16
	settings_gear_btn.offset_top = 16
	settings_gear_btn.offset_bottom = 62
	_style_button(settings_gear_btn, false)
	settings_gear_btn.pressed.connect(func(): ui_clicked.emit(); show_settings())
	add_child(settings_gear_btn)

	# --- SETTINGS & PROFILE PANEL ---
	settings_panel = _make_centered_panel(460)
	var set_outer_vbox := VBoxContainer.new()
	set_outer_vbox.add_theme_constant_override("separation", 10)
	settings_panel.add_child(set_outer_vbox)

	var set_title := Label.new()
	set_title.text = "SETTINGS & PROFILE"
	set_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_title.add_theme_font_size_override("font_size", 26)
	set_title.modulate = accent_color
	set_outer_vbox.add_child(set_title)

	_settings_scroll = ScrollContainer.new()
	_settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_scroll.custom_minimum_size = Vector2(0, 340)
	set_outer_vbox.add_child(_settings_scroll)

	var set_vbox := VBoxContainer.new()
	set_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_vbox.add_theme_constant_override("separation", 10)
	_settings_scroll.add_child(set_vbox)

	var prof_lbl := Label.new()
	prof_lbl.text = "Claimed Username:"
	prof_lbl.modulate = Color(0.84, 0.90, 0.98)
	set_vbox.add_child(prof_lbl)

	settings_name_input = LineEdit.new()
	settings_name_input.placeholder_text = "Enter username..."
	settings_name_input.max_length = 18
	settings_name_input.custom_minimum_size = Vector2(0, 38)
	set_vbox.add_child(settings_name_input)

	var save_prof_btn := Button.new()
	save_prof_btn.text = "Save Profile"
	save_prof_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(save_prof_btn, true)
	save_prof_btn.pressed.connect(func(): ui_clicked.emit(); _on_save_settings_profile())
	set_vbox.add_child(save_prof_btn)

	settings_stats_label = Label.new()
	settings_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_stats_label.modulate = Color(0.75, 0.90, 1.0)
	set_vbox.add_child(settings_stats_label)

	settings_sens_label = Label.new()
	settings_sens_label.text = "Mouse Sensitivity: %.1f" % (mouse_sens * 1000.0)
	set_vbox.add_child(settings_sens_label)

	settings_sens_slider = HSlider.new()
	settings_sens_slider.min_value = 0.001
	settings_sens_slider.max_value = 0.008
	settings_sens_slider.step = 0.0005
	settings_sens_slider.value = mouse_sens
	settings_sens_slider.value_changed.connect(_on_sens_slider_changed)
	set_vbox.add_child(settings_sens_slider)

	var toggle_grid := GridContainer.new()
	toggle_grid.columns = 2
	toggle_grid.add_theme_constant_override("h_separation", 8)
	toggle_grid.add_theme_constant_override("v_separation", 8)
	set_vbox.add_child(toggle_grid)

	settings_mute_btn = Button.new()
	settings_mute_btn.text = "Sound: ON"
	settings_mute_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_mute_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(settings_mute_btn, false)
	settings_mute_btn.pressed.connect(func(): mute_toggled.emit())
	toggle_grid.add_child(settings_mute_btn)

	settings_touch_btn = Button.new()
	settings_touch_btn.text = "Touch: ON" if touch_enabled else "Touch: OFF"
	settings_touch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_touch_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(settings_touch_btn, false)
	settings_touch_btn.pressed.connect(_on_toggle_touch_controls)
	toggle_grid.add_child(settings_touch_btn)

	settings_quality_btn = Button.new()
	settings_quality_btn.text = "Quality: %s" % quality_mode.capitalize()
	settings_quality_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_quality_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(settings_quality_btn, false)
	settings_quality_btn.pressed.connect(_on_cycle_quality)
	toggle_grid.add_child(settings_quality_btn)

	settings_auto_jump_btn = Button.new()
	settings_auto_jump_btn.text = "Auto Jump: ON" if auto_jump_enabled else "Auto Jump: OFF"
	settings_auto_jump_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_auto_jump_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(settings_auto_jump_btn, false)
	settings_auto_jump_btn.pressed.connect(_on_toggle_auto_jump)
	toggle_grid.add_child(settings_auto_jump_btn)

	var set_close := Button.new()
	set_close.text = "Back"
	set_close.custom_minimum_size = Vector2(0, 38)
	_style_button(set_close, false)
	set_close.pressed.connect(func(): ui_clicked.emit(); _close_overlay())
	set_outer_vbox.add_child(set_close)

	# --- HELP / CONTROLS PANEL ---
	help_panel = _make_centered_panel(470)
	var help_vbox := VBoxContainer.new()
	help_vbox.add_theme_constant_override("separation", 10)
	help_panel.add_child(help_vbox)

	var help_title := Label.new()
	help_title.text = "HELP & CONTROLS"
	help_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_title.add_theme_font_size_override("font_size", 26)
	help_title.modulate = accent_color
	help_vbox.add_child(help_title)

	var help_body := Label.new()
	help_body.text = (
		"•  W / Up Arrow  —  Move Forward\n" +
		"•  S / Down Arrow  —  Move Backward\n" +
		"•  A / Left Arrow  —  Move Left\n" +
		"•  D / Right Arrow  —  Move Right\n" +
		"•  SPACE  —  Jump over gaps & obstacles\n" +
		"•  SHIFT + W / Up  —  Sprint & Climb Stone Stairs (Sidi)\n" +
		"•  MOUSE / TOUCH DRAG  —  Look around\n" +
		"•  ESC  —  Pause game & free mouse cursor\n" +
		"•  BASE CAMP STORE  —  Choose Asian Flags & 360° Bags\n" +
		"•  Gear Icon (Top-Right)  —  Profile, Sound, Touch & Sensitivity\n" +
		"•  Menu Keys  —  Up/Down Arrows & Enter to select"
	)
	help_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_body.modulate = Color(0.90, 0.94, 0.99)
	help_vbox.add_child(help_body)

	var help_back := Button.new()
	help_back.text = "Back to Menu"
	help_back.custom_minimum_size = Vector2(0, 40)
	_style_button(help_back, true)
	help_back.pressed.connect(func(): ui_clicked.emit(); show_menu())
	help_vbox.add_child(help_back)

	# --- ABOUT US PANEL ---
	about_panel = _make_centered_panel(450)
	var about_vbox := VBoxContainer.new()
	about_vbox.add_theme_constant_override("separation", 10)
	about_panel.add_child(about_vbox)

	var about_title := Label.new()
	about_title.text = "ABOUT US"
	about_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_title.add_theme_font_size_override("font_size", 26)
	about_title.modulate = accent_color
	about_vbox.add_child(about_title)

	var about_body := Label.new()
	about_body.text = (
		"MOUNTAIN CLIMBER\n" +
		"Created by: Aashish (jay-sambhu)\n\n" +
		"Born in the heart of Nepal's Himalayas, Mountain Climber takes you across 8 iconic real-world trekking chapters and 40 handcrafted stages — from Pokhara & Dharan to Lukla, Langtang, Jomsom, Manang, Dolpo, and Ilam.\n\n" +
		"Features: 48 Asian Country Flags, 360° Expedition Backpacks, Rudraksha Rarity Store (Common, Rare, Mythic & Legendary gear), Nepali Temples & Jholunge Pool bridges, 3D Khola rivers, seasonal Nepal Ritu weather, and Ultra Graphics.\n\n" +
		"Built with Godot 4 (GL Compatibility) & 100% original procedural DSP audio — crafted for smooth play on laptops, mobile phones, and the web."
	)
	about_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_body.modulate = Color(0.88, 0.93, 0.99)
	about_vbox.add_child(about_body)

	var about_back := Button.new()
	about_back.text = "Back to Menu"
	about_back.custom_minimum_size = Vector2(0, 40)
	_style_button(about_back, true)
	about_back.pressed.connect(func(): ui_clicked.emit(); show_menu())
	about_vbox.add_child(about_back)

	# --- GLOBAL RANKING SIDEBAR (visible beside Start Menu on landscape screens) ---
	ranking_panel = PanelContainer.new()
	ranking_panel.custom_minimum_size = Vector2(246, 0)
	ranking_panel.anchor_left = 1.0
	ranking_panel.anchor_right = 1.0
	ranking_panel.anchor_top = 0.5
	ranking_panel.anchor_bottom = 0.5
	ranking_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ranking_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	ranking_panel.offset_left = -266
	ranking_panel.offset_right = -18
	ranking_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.06, 0.09, 0.15, 0.86)))
	add_child(ranking_panel)

	var r_vbox := VBoxContainer.new()
	r_vbox.add_theme_constant_override("separation", 6)
	ranking_panel.add_child(r_vbox)

	var r_title := Label.new()
	r_title.text = "GLOBAL RANKING"
	r_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_title.add_theme_font_size_override("font_size", 16)
	r_title.modulate = YELLOW_ACCENT
	r_vbox.add_child(r_title)

	var r_sub := Label.new()
	r_sub.text = "Levels x100 + Rudraksha x10 + Speed"
	r_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_sub.add_theme_font_size_override("font_size", 10)
	r_sub.modulate = Color(0.68, 0.78, 0.90)
	r_vbox.add_child(r_sub)

	ranking_list_vbox = VBoxContainer.new()
	ranking_list_vbox.add_theme_constant_override("separation", 4)
	r_vbox.add_child(ranking_list_vbox)


func _build_3d_bag_preview(vp: SubViewport) -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.25, 2.35)
	cam.fov = 38.0
	vp.add_child(cam)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-28, 35, 0)
	light.light_energy = 1.4
	vp.add_child(light)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(15, -145, 0)
	fill.light_energy = 0.6
	vp.add_child(fill)

	bag_preview_pivot = Node3D.new()
	bag_preview_pivot.rotation.y = 0.45
	vp.add_child(bag_preview_pivot)

	bag_preview_body_mat = StandardMaterial3D.new()
	bag_preview_body_mat.roughness = 0.78

	bag_preview_patch_mat = StandardMaterial3D.new()
	bag_preview_patch_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bag_preview_patch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bag_preview_patch_mat.alpha_scissor_threshold = 0.5
	bag_preview_patch_mat.roughness = 0.62

	var bp_builder = load("res://scripts/assets/backpack_builder.gd")
	var detailed_pack: Node3D = bp_builder.build_preview_pack(bag_preview_body_mat, bag_preview_patch_mat)
	bag_preview_pivot.add_child(detailed_pack)


func _on_bag_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		bag_dragging = event.pressed
		if bag_dragging:
			bag_auto_spin = false
	elif event is InputEventMouseMotion and bag_dragging and bag_preview_pivot:
		bag_preview_pivot.rotate_y(event.relative.x * 0.015)


func _switch_store_tab(tab_name: String) -> void:
	flags_container.visible = (tab_name == "flags")
	bags_container.visible = (tab_name == "bags")
	boots_container.visible = (tab_name == "boots")
	gloves_container.visible = (tab_name == "gloves")
	_style_button(tab_flags_btn, tab_name == "flags")
	_style_button(tab_bags_btn, tab_name == "bags")
	_style_button(tab_boots_btn, tab_name == "boots")
	_style_button(tab_gloves_btn, tab_name == "gloves")
	_refresh_rudraksha_ui()
	if tab_name == "bags":
		bag_auto_spin = true
		_refresh_bag_ui()
	elif tab_name == "boots":
		_refresh_boot_ui()
	elif tab_name == "gloves":
		_refresh_glove_ui()


func _refresh_level_ui() -> void:
	var chapters_lib = load("res://scripts/chapters_data.gd")
	var ch_info: Dictionary = chapters_lib.get_chapter_info(selected_chapter)
	if chapter_subtitle_label:
		chapter_subtitle_label.text = "Chapter %d: %s  —  %s" % [selected_chapter, ch_info["city"], ch_info["region"]]
	for ch_num in chapter_buttons.keys():
		var cbtn: Button = chapter_buttons[ch_num]
		_style_button(cbtn, ch_num == selected_chapter)
	for slot in range(1, 6):
		var btn: Button = level_buttons[slot]
		var g_num: int = chapters_lib.get_global_level(selected_chapter, slot)
		var cfg: Dictionary = chapters_lib.get_level_config(g_num)
		var unlocked: bool = g_num <= unlocked_level
		var label_text: String = "L%d: %s to %s  [%s]" % [slot, cfg["start_name"], cfg["end_name"], cfg["difficulty"]]
		if unlocked:
			btn.text = label_text
			btn.icon = _icon_play if g_num == selected_level else null
			btn.disabled = false
			_style_button(btn, g_num == selected_level)
		else:
			btn.text = "[LOCKED] %s" % label_text
			btn.icon = null
			_style_button(btn, false)
			btn.disabled = true


func _on_chapter_picked(ch_num: int) -> void:
	selected_chapter = ch_num
	_refresh_level_ui()


func _on_chapter_level_picked(slot: int) -> void:
	var chapters_lib = load("res://scripts/chapters_data.gd")
	var g_num: int = chapters_lib.get_global_level(selected_chapter, slot)
	_on_level_picked(g_num)


func _refresh_rudraksha_ui() -> void:
	if store_rudraksha_label:
		store_rudraksha_label.text = "Rudraksha: %d  (+2 per level win)" % rudraksha
	if menu_rudraksha_label:
		menu_rudraksha_label.text = "Rudraksha: %d" % rudraksha


func _refresh_flag_ui() -> void:
	var flag_lib = load("res://scripts/flag_library.gd")
	var gear = load("res://scripts/gear_catalog.gd")
	var fname: String = str(flag_lib.FLAG_NAMES.get(selected_flag_id, "Nepal"))
	if menu_flag_preview:
		menu_flag_preview.texture = flag_lib.get_flag_texture(selected_flag_id)
		menu_flag_preview.tooltip_text = "Flag: %s" % fname
	if menu_flag_label:
		menu_flag_label.text = "Flag: %s" % fname
	for fid in store_buttons.keys():
		var btn: Button = store_buttons[fid]
		var label_name: String = str(flag_lib.FLAG_NAMES.get(fid, fid))
		if owned_flags.has(fid):
			btn.text = label_name
			if fid == selected_flag_id:
				btn.icon = _icon_check
				_style_button(btn, true)
			else:
				btn.icon = null
				_style_button(btn, false)
		else:
			btn.icon = gear.get_rudraksha_icon()
			btn.text = "%s (%d)" % [label_name, gear.FLAG_PRICE]
			_style_button(btn, false)


func _refresh_bag_ui() -> void:
	var flag_lib = load("res://scripts/flag_library.gd")
	var gear = load("res://scripts/gear_catalog.gd")
	var bname: String = str(flag_lib.FLAG_NAMES.get(selected_bag_id, "Nepal"))
	if menu_bag_label:
		menu_bag_label.text = "Bag: %s" % bname
	if bag_preview_title:
		bag_preview_title.text = "%s Pack" % bname
	if bag_preview_body_mat:
		bag_preview_body_mat.albedo_color = flag_lib.get_pack_tint(selected_bag_id)
	if bag_preview_patch_mat:
		bag_preview_patch_mat.albedo_texture = flag_lib.get_flag_texture(selected_bag_id)
	for bid in bag_buttons.keys():
		var btn: Button = bag_buttons[bid]
		var label_name: String = str(flag_lib.FLAG_NAMES.get(bid, bid))
		if owned_bags.has(bid):
			btn.text = label_name
			if bid == selected_bag_id:
				btn.icon = _icon_check
				_style_button(btn, true)
			else:
				btn.icon = null
				_style_button(btn, false)
		else:
			btn.icon = gear.get_rudraksha_icon()
			btn.text = "%s (%d)" % [label_name, gear.BAG_PRICE]
			_style_button(btn, false)


func _refresh_boot_ui() -> void:
	var gear = load("res://scripts/gear_catalog.gd")
	for boot_id in boot_buttons.keys():
		var btn: Button = boot_buttons[boot_id]
		var info: Dictionary = gear.get_boot_info(boot_id)
		var r_info: Dictionary = gear.get_rarity_info(str(info.get("rarity", "common")))
		var r_label: String = str(r_info["label"])
		var r_col: Color = r_info["color"]
		if owned_boots.has(boot_id):
			btn.text = "%s  [%s]" % [str(info["name"]), r_label]
			if boot_id == selected_boot_id:
				btn.icon = _icon_check
				_style_button(btn, true)
			else:
				btn.icon = null
				_style_button(btn, false)
				btn.add_theme_color_override("font_color", r_col)
		else:
			btn.icon = gear.get_rudraksha_icon()
			btn.text = "%s [%s] (%d)" % [info["name"], r_label, int(info["price"])]
			_style_button(btn, false)
			btn.add_theme_color_override("font_color", r_col)


func _refresh_glove_ui() -> void:
	var gear = load("res://scripts/gear_catalog.gd")
	for glove_id in glove_buttons.keys():
		var btn: Button = glove_buttons[glove_id]
		var info: Dictionary = gear.get_glove_info(glove_id)
		var r_info: Dictionary = gear.get_rarity_info(str(info.get("rarity", "common")))
		var r_label: String = str(r_info["label"])
		var r_col: Color = r_info["color"]
		if owned_gloves.has(glove_id):
			btn.text = "%s  [%s]" % [str(info["name"]), r_label]
			if glove_id == selected_glove_id:
				btn.icon = _icon_check
				_style_button(btn, true)
			else:
				btn.icon = null
				_style_button(btn, false)
				btn.add_theme_color_override("font_color", r_col)
		else:
			btn.icon = gear.get_rudraksha_icon()
			btn.text = "%s [%s] (%d)" % [info["name"], r_label, int(info["price"])]
			_style_button(btn, false)
			btn.add_theme_color_override("font_color", r_col)


func _on_level_picked(level_num: int) -> void:
	selected_level = level_num
	_refresh_level_ui()
	play_level_pressed.emit(level_num)


func _try_buy(owned_list: Array, item_id: String, price: int, label_name: String) -> bool:
	if owned_list.has(item_id):
		return true
	if rudraksha < price:
		show_toast("Need %d Rudraksha! Win a level for +2." % price, Color(1.0, 0.55, 0.3), 2.0)
		return false
	rudraksha -= price
	owned_list.append(item_id)
	_save_profile()
	_refresh_rudraksha_ui()
	show_toast("Unlocked %s!" % label_name, YELLOW_ACCENT, 1.8)
	return true


func _on_flag_picked(flag_id: String) -> void:
	var flag_lib = load("res://scripts/flag_library.gd")
	var gear = load("res://scripts/gear_catalog.gd")
	if not _try_buy(owned_flags, flag_id, gear.FLAG_PRICE, str(flag_lib.FLAG_NAMES.get(flag_id, flag_id))):
		return
	selected_flag_id = flag_id
	_save_profile()
	_refresh_flag_ui()
	flag_selected.emit(flag_id)


func _on_bag_picked(bag_id: String) -> void:
	var flag_lib = load("res://scripts/flag_library.gd")
	var gear = load("res://scripts/gear_catalog.gd")
	if not _try_buy(owned_bags, bag_id, gear.BAG_PRICE, "%s Pack" % flag_lib.FLAG_NAMES.get(bag_id, bag_id)):
		return
	selected_bag_id = bag_id
	bag_auto_spin = true
	_save_profile()
	_refresh_bag_ui()
	bag_selected.emit(bag_id)


func _on_boot_picked(boot_id: String) -> void:
	var gear = load("res://scripts/gear_catalog.gd")
	var info: Dictionary = gear.get_boot_info(boot_id)
	if not _try_buy(owned_boots, boot_id, int(info["price"]), str(info["name"])):
		return
	selected_boot_id = boot_id
	_save_profile()
	_refresh_boot_ui()
	boot_selected.emit(boot_id)


func _on_glove_picked(glove_id: String) -> void:
	var gear = load("res://scripts/gear_catalog.gd")
	var info: Dictionary = gear.get_glove_info(glove_id)
	if not _try_buy(owned_gloves, glove_id, int(info["price"]), str(info["name"])):
		return
	selected_glove_id = glove_id
	_save_profile()
	_refresh_glove_ui()
	glove_selected.emit(glove_id)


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
	if settings_panel:
		settings_panel.visible = false
	if help_panel:
		help_panel.visible = false
	if about_panel:
		about_panel.visible = false
	if ranking_panel:
		ranking_panel.visible = false
	if settings_gear_btn:
		settings_gear_btn.visible = false


func show_settings() -> void:
	if hud_root.visible:
		_previous_screen = "hud"
	elif pause_panel.visible:
		_previous_screen = "pause"
	else:
		_previous_screen = "menu"
	_hide_all()
	settings_name_input.text = player_name
	settings_sens_slider.value = mouse_sens
	settings_sens_label.text = "Mouse Sensitivity: %.1f" % (mouse_sens * 1000.0)
	var flag_lib = load("res://scripts/flag_library.gd")
	settings_stats_label.text = "Unlocked: %d/40  •  Flag: %s  •  Bag: %s" % [
		unlocked_level,
		flag_lib.FLAG_NAMES.get(selected_flag_id, "Nepal"),
		flag_lib.FLAG_NAMES.get(selected_bag_id, "Nepal"),
	]
	settings_panel.visible = true
	call_deferred("_focus_first", settings_panel)


func _close_overlay() -> void:
	if _previous_screen == "hud":
		show_hud(selected_level)
	elif _previous_screen == "pause":
		show_pause()
	else:
		show_menu()


func _on_save_settings_profile() -> void:
	var typed: String = settings_name_input.text.strip_edges()
	if typed.is_empty():
		typed = "Climber"
	player_name = typed
	_save_profile()
	login_changed.emit(player_name)
	show_toast("Profile saved: %s" % player_name, YELLOW_ACCENT, 1.8)
	_close_overlay()


func _on_sens_slider_changed(val: float) -> void:
	mouse_sens = val
	settings_sens_label.text = "Mouse Sensitivity: %.1f" % (mouse_sens * 1000.0)
	_save_profile()
	sensitivity_changed.emit(mouse_sens)


func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var denom: float = ab.length_squared()
	if denom <= 0.0001:
		return p.distance_to(a)
	var t: float = clamp((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _create_gear_icon() -> ImageTexture:
	# Smooth anti-aliased procedural 48x48 gear icon (zero font/emoji dependency on web!)
	var size: int = 48
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(float(size - 1) * 0.5, float(size - 1) * 0.5)
	var fg := Color(0.92, 0.95, 0.99)
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y)) - c
			var r: float = p.length()
			var ang: float = atan2(p.y, p.x)
			# Smooth rounded gear tooth profile
			var tooth: float = clamp((cos(ang * 8.0) - 0.15) * 2.2, 0.0, 1.0)
			var outer_r: float = 15.6 + tooth * 4.8
			var inner_r: float = 7.4
			var outer_a: float = clamp(outer_r - r + 0.5, 0.0, 1.0)
			var inner_a: float = clamp(r - inner_r + 0.5, 0.0, 1.0)
			var alpha: float = outer_a * inner_a
			if alpha > 0.004:
				img.set_pixel(x, y, Color(fg.r, fg.g, fg.b, alpha))
	return ImageTexture.create_from_image(img)


func _create_check_icon() -> ImageTexture:
	# Smooth anti-aliased 32x32 checkmark icon (dark tint for crisp contrast on primary accent buttons)
	var size: int = 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fg := DARK_TEXT
	var a := Vector2(6.5, 16.5)
	var b := Vector2(12.8, 23.0)
	var c := Vector2(25.5, 9.2)
	var half_w: float = 2.3
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y))
			var d: float = min(_dist_to_segment(p, a, b), _dist_to_segment(p, b, c))
			var alpha: float = clamp(half_w - d + 0.6, 0.0, 1.0)
			if alpha > 0.004:
				img.set_pixel(x, y, Color(fg.r, fg.g, fg.b, alpha))
	return ImageTexture.create_from_image(img)


func _create_play_icon() -> ImageTexture:
	# Smooth anti-aliased 32x32 right-facing play triangle (dark tint for crisp contrast on primary accent buttons)
	var size: int = 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fg := DARK_TEXT
	var p0 := Vector2(9.0, 6.5)
	var p1 := Vector2(24.5, 15.5)
	var p2 := Vector2(9.0, 24.5)
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y))
			var d0: float = _dist_to_segment(p, p0, p1)
			var d1: float = _dist_to_segment(p, p1, p2)
			var d2: float = _dist_to_segment(p, p2, p0)
			var edge_d: float = min(d0, min(d1, d2))
			# Half-space inside test for clockwise/CCW triangle
			var s0: float = (p1.x - p0.x) * (p.y - p0.y) - (p1.y - p0.y) * (p.x - p0.x)
			var s1: float = (p2.x - p1.x) * (p.y - p1.y) - (p2.y - p1.y) * (p.x - p1.x)
			var s2: float = (p0.x - p2.x) * (p.y - p2.y) - (p0.y - p2.y) * (p.x - p2.x)
			var inside: bool = (s0 >= 0.0 and s1 >= 0.0 and s2 >= 0.0)
			var signed_d: float = edge_d if inside else -edge_d
			var alpha: float = clamp(signed_d + 0.65, 0.0, 1.0)
			if alpha > 0.004:
				img.set_pixel(x, y, Color(fg.r, fg.g, fg.b, alpha))
	return ImageTexture.create_from_image(img)


func _create_arrow_icon(dir_name: String) -> ImageTexture:
	var size: int = 28
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fg := YELLOW_ACCENT
	for y in range(size):
		for x in range(size):
			var fx: float = float(x)
			var fy: float = float(y)
			var hit: bool = false
			if dir_name == "up":
				hit = (fy >= 6 and fy <= 22) and abs(fx - 13.5) <= (fy - 5.0) * 0.65
			elif dir_name == "down":
				hit = (fy >= 6 and fy <= 22) and abs(fx - 13.5) <= (23.0 - fy) * 0.65
			elif dir_name == "left":
				hit = (fx >= 6 and fx <= 22) and abs(fy - 13.5) <= (fx - 5.0) * 0.65
			else:
				hit = (fx >= 6 and fx <= 22) and abs(fy - 13.5) <= (23.0 - fx) * 0.65
			if hit:
				img.set_pixel(x, y, fg)
	return ImageTexture.create_from_image(img)


func _create_circle_tex(diameter: int, fill_c: Color, ring_c: Color, ring_w: float) -> ImageTexture:
	var img := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center: float = float(diameter - 1) * 0.5
	var outer_r: float = center - 1.0
	for y in range(diameter):
		for x in range(diameter):
			var d: float = Vector2(float(x) - center, float(y) - center).length()
			if d <= outer_r:
				var c: Color = ring_c if (ring_w > 0.0 and d >= outer_r - ring_w) else fill_c
				# Soft anti-aliased outer edge
				var alpha_mult: float = clamp((outer_r - d) * 1.2 + 0.5, 0.0, 1.0)
				c.a *= alpha_mult
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _build_touch_controls() -> void:
	touch_controls_root = Control.new()
	touch_controls_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_controls_root.visible = touch_enabled
	hud_root.add_child(touch_controls_root)

	# Bottom-left sleek 360° Virtual Analog Joystick (multi-touch + mouse drag!)
	joystick_area = Control.new()
	joystick_area.anchor_left = 0.0
	joystick_area.anchor_right = 0.0
	joystick_area.anchor_top = 1.0
	joystick_area.anchor_bottom = 1.0
	joystick_area.offset_left = 24
	joystick_area.offset_top = -178
	joystick_area.offset_right = 178
	joystick_area.offset_bottom = -24
	joystick_area.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick_area.gui_input.connect(_on_joystick_input)
	touch_controls_root.add_child(joystick_area)

	var base := TextureRect.new()
	base.texture = _create_circle_tex(148, Color(0.06, 0.09, 0.15, 0.52), Color(1.0, 0.88, 0.22, 0.72), 4.0)
	base.custom_minimum_size = Vector2(148, 148)
	base.size = Vector2(148, 148)
	base.position = Vector2(3, 3)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_area.add_child(base)

	joystick_knob = TextureRect.new()
	joystick_knob.texture = _create_circle_tex(62, Color(1.0, 0.88, 0.22, 0.85), Color(1.0, 1.0, 1.0, 0.90), 3.0)
	joystick_knob.custom_minimum_size = Vector2(62, 62)
	joystick_knob.size = Vector2(62, 62)
	joystick_knob.position = Vector2(46, 46)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_area.add_child(joystick_knob)

	# Bottom-right action buttons: JUMP & RUN (sprint)
	var run_btn := Button.new()
	run_btn.text = "RUN"
	run_btn.focus_mode = Control.FOCUS_NONE
	run_btn.anchor_left = 1.0
	run_btn.anchor_right = 1.0
	run_btn.anchor_top = 1.0
	run_btn.anchor_bottom = 1.0
	run_btn.offset_left = -168
	run_btn.offset_right = -98
	run_btn.offset_top = -86
	run_btn.offset_bottom = -24
	run_btn.modulate = Color(1, 1, 1, 0.82)
	_style_button(run_btn, false)
	run_btn.button_down.connect(func(): touch_sprint_changed.emit(true))
	run_btn.button_up.connect(func(): touch_sprint_changed.emit(false))
	touch_controls_root.add_child(run_btn)

	var jump_btn := Button.new()
	jump_btn.text = "JUMP"
	jump_btn.focus_mode = Control.FOCUS_NONE
	jump_btn.anchor_left = 1.0
	jump_btn.anchor_right = 1.0
	jump_btn.anchor_top = 1.0
	jump_btn.anchor_bottom = 1.0
	jump_btn.offset_left = -90
	jump_btn.offset_right = -18
	jump_btn.offset_top = -120
	jump_btn.offset_bottom = -24
	jump_btn.modulate = Color(1, 1, 1, 0.90)
	_style_button(jump_btn, true)
	jump_btn.pressed.connect(func(): touch_jump_pressed.emit())
	touch_controls_root.add_child(jump_btn)


func _update_joystick_pos(local_pos: Vector2) -> void:
	var center := Vector2(77, 77)
	var delta: Vector2 = local_pos - center
	if delta.length() > joystick_radius:
		delta = delta.normalized() * joystick_radius
	joystick_knob.position = center + delta - Vector2(31, 31)
	var norm: Vector2 = delta / joystick_radius
	# Deadzone so resting near center stays still
	if norm.length() < 0.12:
		touch_move_changed.emit(Vector2.ZERO)
	else:
		touch_move_changed.emit(norm)


func _reset_joystick() -> void:
	joystick_touch_idx = -1
	joystick_mouse_down = false
	if joystick_knob:
		joystick_knob.position = Vector2(46, 46)
	touch_move_changed.emit(Vector2.ZERO)


func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and joystick_touch_idx == -1:
			joystick_touch_idx = event.index
			_update_joystick_pos(event.position)
		elif not event.pressed and event.index == joystick_touch_idx:
			_reset_joystick()
	elif event is InputEventScreenDrag and event.index == joystick_touch_idx:
		_update_joystick_pos(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		joystick_mouse_down = event.pressed
		if event.pressed:
			_update_joystick_pos(event.position)
		else:
			_reset_joystick()
	elif event is InputEventMouseMotion and joystick_mouse_down:
		_update_joystick_pos(event.position)


func _on_toggle_touch_controls() -> void:
	touch_enabled = not touch_enabled
	if touch_controls_root:
		touch_controls_root.visible = touch_enabled
	if settings_touch_btn:
		settings_touch_btn.text = "Touch: ON" if touch_enabled else "Touch: OFF"
	if not touch_enabled:
		_reset_joystick()
		touch_sprint_changed.emit(false)


func _on_toggle_auto_jump() -> void:
	auto_jump_enabled = not auto_jump_enabled
	if settings_auto_jump_btn:
		settings_auto_jump_btn.text = "Auto Jump: ON" if auto_jump_enabled else "Auto Jump: OFF"
	_save_profile()
	auto_jump_changed.emit(auto_jump_enabled)


func _on_cycle_quality() -> void:
	var modes: Array[String] = ["auto", "low", "med", "high", "ultra"]
	var idx: int = modes.find(quality_mode)
	quality_mode = modes[(idx + 1) % modes.size()]
	if settings_quality_btn:
		settings_quality_btn.text = "Quality: %s" % quality_mode.capitalize()
	_save_profile()
	quality_mode_changed.emit(quality_mode)


func _focus_first(node: Node) -> bool:
	if node is Control:
		var ctrl := node as Control
		if not ctrl.visible:
			return false
		if ctrl is Button:
			var btn := ctrl as Button
			if not btn.disabled and btn.focus_mode != Control.FOCUS_NONE:
				btn.grab_focus()
				return true
		elif ctrl is LineEdit and ctrl.focus_mode != Control.FOCUS_NONE:
			ctrl.grab_focus()
			return true
	for child in node.get_children():
		if _focus_first(child):
			return true
	return false


func _get_active_menu_panel() -> Control:
	for p in [login_panel, menu_panel, level_panel, store_panel, settings_panel, help_panel, about_panel, pause_panel, finish_panel]:
		if p != null and p.visible:
			return p
	return null


func _unhandled_input(event: InputEvent) -> void:
	var active_panel: Control = _get_active_menu_panel()
	if active_panel == null:
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused == null or not active_panel.is_ancestor_of(focused):
			_focus_first(active_panel)
			get_viewport().set_input_as_handled()


func show_help() -> void:
	_hide_all()
	help_panel.visible = true
	if settings_gear_btn:
		settings_gear_btn.visible = true
	call_deferred("_focus_first", help_panel)


func show_about() -> void:
	_hide_all()
	about_panel.visible = true
	if settings_gear_btn:
		settings_gear_btn.visible = true
	call_deferred("_focus_first", about_panel)


func show_login() -> void:
	_hide_all()
	name_input.text = player_name if player_name != "Guest" else ""
	login_panel.visible = true
	call_deferred("_focus_first", login_panel)


func show_menu() -> void:
	_hide_all()
	_refresh_rudraksha_ui()
	_refresh_flag_ui()
	_refresh_bag_ui()
	_refresh_level_ui()
	if menu_play_btn:
		if selected_level == 0:
			menu_play_btn.text = "PLAY TUTORIAL"
		else:
			var chapters_lib = load("res://scripts/chapters_data.gd")
			var cfg: Dictionary = chapters_lib.get_level_config(selected_level)
			menu_play_btn.text = "PLAY %s  L%d" % [str(cfg["chapter_city"]).to_upper(), int(cfg["level_in_chapter"])]
	welcome_label.text = "Climber: %s" % player_name
	if best_time > 0.0:
		best_label.text = "Best Time: %s" % _format_time(best_time)
	else:
		best_label.text = "Best Time: --:--"
	menu_panel.visible = true
	_refresh_ranking_ui()
	if ranking_panel:
		var vp_w: float = get_viewport().get_visible_rect().size.x
		ranking_panel.visible = vp_w >= 860.0
	if settings_gear_btn:
		settings_gear_btn.visible = true
	if menu_play_btn:
		menu_play_btn.call_deferred("grab_focus")


func _refresh_ranking_ui() -> void:
	if ranking_list_vbox == null:
		return
	for ch in ranking_list_vbox.get_children():
		ch.queue_free()
	var lb = load("res://scripts/leaderboard_manager.gd")
	var flag_lib = load("res://scripts/flag_library.gd")
	var cleared: int = maxi(0, unlocked_level - 1)
	var rows: Array = lb.get_rankings(player_name, selected_flag_id, cleared, rudraksha, best_time)
	var shown: int = mini(rows.size(), 6)
	var has_player_in_top: bool = false
	for i in range(shown):
		var e: Dictionary = rows[i]
		if bool(e["is_player"]):
			has_player_in_top = true
		ranking_list_vbox.add_child(_make_rank_row(e, flag_lib))
	if not has_player_in_top:
		for e in rows:
			if bool(e["is_player"]):
				var sep := HSeparator.new()
				ranking_list_vbox.add_child(sep)
				ranking_list_vbox.add_child(_make_rank_row(e, flag_lib))
				break


func _make_rank_row(entry: Dictionary, flag_lib) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var is_p: bool = bool(entry["is_player"])
	var r_lbl := Label.new()
	r_lbl.text = "#%d" % int(entry["rank"])
	r_lbl.custom_minimum_size = Vector2(26, 0)
	r_lbl.add_theme_font_size_override("font_size", 12)
	r_lbl.modulate = YELLOW_ACCENT if is_p else Color(0.76, 0.84, 0.94)
	row.add_child(r_lbl)
	var f_tex := TextureRect.new()
	f_tex.texture = flag_lib.get_flag_texture(str(entry["flag_id"]))
	f_tex.custom_minimum_size = Vector2(22, 15)
	f_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(f_tex)
	var n_lbl := Label.new()
	n_lbl.text = str(entry["name"])
	n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n_lbl.clip_text = true
	n_lbl.add_theme_font_size_override("font_size", 12)
	n_lbl.modulate = YELLOW_ACCENT if is_p else Color(0.92, 0.95, 0.99)
	row.add_child(n_lbl)
	var s_lbl := Label.new()
	s_lbl.text = str(int(entry["score"]))
	s_lbl.add_theme_font_size_override("font_size", 12)
	s_lbl.modulate = YELLOW_ACCENT if is_p else Color(0.72, 0.88, 1.0)
	row.add_child(s_lbl)
	return row


func show_levels() -> void:
	_hide_all()
	_refresh_level_ui()
	level_panel.visible = true
	if settings_gear_btn:
		settings_gear_btn.visible = true
	call_deferred("_focus_first", level_panel)


func show_store(tab_name: String = "flags") -> void:
	_hide_all()
	_refresh_flag_ui()
	_refresh_bag_ui()
	_switch_store_tab(tab_name)
	store_panel.visible = true
	call_deferred("_focus_first", store_panel)


func show_hud(level_num: int) -> void:
	_hide_all()
	hud_name_label.text = player_name
	if level_num == 0:
		hud_level_label.text = "Tutorial Trail"
	else:
		var chapters_lib = load("res://scripts/chapters_data.gd")
		var cfg: Dictionary = chapters_lib.get_level_config(level_num)
		hud_level_label.text = "%s  •  L%d/5" % [cfg["chapter_city"], int(cfg["level_in_chapter"])]
	hud_root.visible = true
	if settings_gear_btn:
		settings_gear_btn.visible = true


func show_pause() -> void:
	_hide_all()
	pause_panel.visible = true
	if settings_gear_btn:
		settings_gear_btn.visible = true
	call_deferred("_focus_first", pause_panel)


func show_finish(level_num: int, end_name: String, run_time: float) -> void:
	_hide_all()
	if level_num == 0:
		finish_title_label.text = "TUTORIAL COMPLETE!"
		finish_sub_label.text = "You mastered all controls! Ready for Pokhara L1!"
		finish_next_btn.text = "Start Pokhara"
		finish_next_btn.visible = true
		finish_stats_label.text = "Climber: %s\nTime: %s" % [player_name, _format_time(run_time)]
		finish_panel.visible = true
		if settings_gear_btn:
			settings_gear_btn.visible = true
		call_deferred("_focus_first", finish_panel)
		return
	unlock_next_level(level_num)
	var chapters_lib = load("res://scripts/chapters_data.gd")
	var cfg: Dictionary = chapters_lib.get_level_config(level_num)
	var ch_num: int = int(cfg["chapter_num"])
	var lv_in_ch: int = int(cfg["level_in_chapter"])
	finish_next_btn.text = "Next Level"
	if level_num >= 40:
		finish_title_label.text = "CONGRATULATIONS!"
		finish_sub_label.text = "You conquered all 8 Nepal Chapters!"
		finish_next_btn.visible = false
		var is_new_best: bool = (best_time <= 0.0) or (run_time < best_time)
		if is_new_best:
			best_time = run_time
			_save_profile()
		var extra: String = "  (NEW BEST!)" if is_new_best else ""
		finish_stats_label.text = "Climber: %s\nTime: %s%s\nBest: %s" % [player_name, _format_time(run_time), extra, _format_time(best_time)]
	elif lv_in_ch == 5:
		var next_ch: Dictionary = chapters_lib.get_chapter_info(ch_num + 1)
		finish_title_label.text = "CHAPTER %d COMPLETE!" % ch_num
		finish_sub_label.text = "Reached %s! Next Chapter: %s!" % [end_name, next_ch["city"]]
		finish_next_btn.text = "Chapter %d" % (ch_num + 1)
		finish_next_btn.visible = true
		finish_stats_label.text = "Climber: %s\nTime: %s" % [player_name, _format_time(run_time)]
	else:
		finish_title_label.text = "%s L%d COMPLETE!" % [str(cfg["chapter_city"]).to_upper(), lv_in_ch]
		finish_sub_label.text = "Reached %s! Next stage unlocked!" % end_name
		finish_next_btn.visible = true
		finish_stats_label.text = "Climber: %s\nTime: %s" % [player_name, _format_time(run_time)]
	finish_panel.visible = true
	if settings_gear_btn:
		settings_gear_btn.visible = true
	call_deferred("_focus_first", finish_panel)


func update_hud(camp_name: String, run_time: float) -> void:
	hud_cp_label.text = "Camp: %s" % camp_name
	hud_timer_label.text = "Time: %s" % _format_time(run_time)


func show_toast(msg: String, color: Color = Color(0.35, 1.0, 0.5), duration: float = 2.2) -> void:
	toast_label.text = msg
	toast_label.modulate = color
	toast_label.visible = true
	toast_timer = duration
