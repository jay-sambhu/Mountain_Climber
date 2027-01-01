extends CanvasLayer

signal play_level_pressed(level_num: int)
signal next_level_pressed
signal pause_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal login_changed(player_name: String)
signal flag_selected(flag_id: String)
signal bag_selected(bag_id: String)
signal boot_selected(boot_id: String)
signal glove_selected(glove_id: String)
signal sensitivity_changed(val: float)
signal music_volume_changed(val: float)
signal sfx_volume_changed(val: float)
signal touch_move_changed(dir: Vector2)
signal touch_jump_pressed
signal touch_sprint_changed(active: bool)
signal quality_mode_changed(mode: String)
signal auto_jump_changed(enabled: bool)
signal mute_toggled
signal ui_clicked

const UIThemeScript = preload("res://scripts/ui/ui_theme.gd")
const SAVE_PATH: String = "user://player.cfg"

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
var music_volume: float = 0.75
var sfx_volume: float = 1.0
var quality_mode: String = "auto"
var auto_jump_enabled: bool = false
var reduced_motion: bool = false
var selected_level: int = 1
var selected_chapter: int = 1
var unlocked_level: int = 1
var _previous_screen: String = "menu"
var accent_color: Color = UIThemeScript.PRIMARY
var _panel_base_widths: Dictionary = {}
var _menu_nav_grid: GridContainer
var _ch_grid: GridContainer
var _lvl_grid: GridContainer
var _menu_title_label: Label
var _settings_scroll: ScrollContainer
var _flag_scroll: ScrollContainer
var _bag_scroll: ScrollContainer
var _store_outer_scroll: ScrollContainer
var _flag_grid: GridContainer
var _bag_grid: GridContainer
var _boots_grid: GridContainer
var _gloves_grid: GridContainer
var _settings_cols: BoxContainer
var _menu_progress_bar: ProgressBar
var _menu_progress_label: Label
var _m_sheet: PanelContainer
var _help_scroll: ScrollContainer
var _about_scroll: ScrollContainer
var _level_scroll: ScrollContainer
var chapter_buttons: Dictionary = {}
var chapter_subtitle_label: Label

# Atmospheric backdrop & subtle menu particles
var dim_backdrop: ColorRect
var _ambient_layer: Control
var _ambient_dots: Array[Dictionary] = []

# Login
var login_panel: PanelContainer
var name_input: LineEdit

# Main Menu (Dedicated Desktop + Mobile layouts)
var menu_panel: PanelContainer
var mobile_menu_root: Control
var mobile_play_btn: Button
var mobile_flag_preview: TextureRect
var mobile_name_label: Label
var mobile_rudraksha_label: Label
var mobile_rank_panel: PanelContainer
var mobile_rank_list_vbox: VBoxContainer
var welcome_label: Label
var best_label: Label
var menu_flag_preview: TextureRect
var menu_flag_label: Label
var menu_bag_label: Label
var menu_play_btn: Button
var mute_btn: Button
var menu_rudraksha_label: Label

# Level Select
var level_panel: PanelContainer
var level_buttons: Dictionary = {}

# Store
var store_panel: PanelContainer
var store_rudraksha_label: Label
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

# Gameplay HUD
var hud_root: Control
var hud_flag_preview: TextureRect
var hud_name_label: Label
var hud_level_label: Label
var hud_cp_label: Label
var hud_timer_label: Label
var hud_rudraksha_label: Label
var hud_pause_btn: Button
var toast_pill: PanelContainer
var toast_label: Label
var toast_timer: float = 0.0

# Corner Actions & Settings
var settings_gear_btn: Button
var settings_panel: PanelContainer
var settings_name_input: LineEdit
var settings_sens_slider: HSlider
var settings_sens_label: Label
var settings_music_slider: HSlider
var settings_music_label: Label
var settings_sfx_slider: HSlider
var settings_sfx_label: Label
var settings_mute_btn: Button
var settings_touch_btn: Button
var settings_quality_btn: Button
var _quality_seg_btns: Dictionary = {}
var settings_auto_jump_btn: Button
var settings_fullscreen_btn: Button
var settings_motion_btn: Button
var settings_stats_label: Label

# Ranking, Help, About
var ranking_panel: PanelContainer
var ranking_list_vbox: VBoxContainer
var help_panel: PanelContainer
var about_panel: PanelContainer

# Touch Controls
var touch_controls_root: Control
var touch_enabled: bool = false
var joystick_area: Control
var joystick_knob: TextureRect
var joystick_touch_idx: int = -1
var joystick_mouse_down: bool = false
var joystick_radius: float = 52.0

# Procedural Icons
var _icon_check: ImageTexture
var _icon_play: ImageTexture
var _icon_gear: ImageTexture
var _icon_pause: ImageTexture
var _icon_mountain: ImageTexture

# Pause & Finish
var pause_panel: PanelContainer
var finish_panel: PanelContainer
var finish_title_label: Label
var finish_sub_label: Label
var finish_stat_time: Label
var finish_stat_best: Label
var finish_stat_reward: Label
var finish_next_btn: Button


func _ready() -> void:
	touch_enabled = DisplayServer.is_touchscreen_available()
	var theme_mgr = load("res://scripts/theme_manager.gd")
	var season_info: Dictionary = theme_mgr.get_current_theme()
	accent_color = UIThemeScript.PRIMARY
	_icon_check = UIThemeScript.create_check_icon(32)
	_icon_play = UIThemeScript.create_play_icon(32, UIThemeScript.DARK_TEXT)
	_icon_gear = UIThemeScript.create_gear_icon(48)
	_icon_pause = UIThemeScript.create_pause_icon(40)
	_icon_mountain = UIThemeScript.create_mountain_emblem(64)
	_load_profile()
	_build_ui(season_info)
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()
	flag_selected.emit(selected_flag_id)
	bag_selected.emit(selected_bag_id)
	boot_selected.emit(selected_boot_id)
	glove_selected.emit(selected_glove_id)
	music_volume_changed.emit(music_volume)
	sfx_volume_changed.emit(sfx_volume)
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


func get_mouse_sensitivity() -> float:
	return mouse_sens


func get_music_volume() -> float:
	return music_volume


func get_sfx_volume() -> float:
	return sfx_volume


func get_quality_mode() -> String:
	return quality_mode


func get_auto_jump_enabled() -> bool:
	return auto_jump_enabled


func get_selected_level() -> int:
	return selected_level


func award_rudraksha(amount: int) -> int:
	rudraksha += amount
	_save_profile()
	_refresh_rudraksha_ui()
	return rudraksha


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
		if toast_timer <= 0.0 and toast_pill:
			toast_pill.visible = false

	# Smooth 360° auto-rotation of the 3D bag inside Base Camp Store
	if store_panel and store_panel.visible and bags_container and bags_container.visible:
		if bag_preview_pivot and bag_auto_spin and not bag_dragging:
			bag_preview_pivot.rotate_y(delta * 0.95)

	# Subtle atmospheric floating snow/dust dots on menu screens
	if _ambient_layer and _ambient_layer.visible and not reduced_motion:
		var vp_size: Vector2 = get_viewport().get_visible_rect().size
		for d in _ambient_dots:
			var node: ColorRect = d["node"]
			var pos: Vector2 = node.position
			pos.x += float(d["vx"]) * delta
			pos.y += float(d["vy"]) * delta
			if pos.y > vp_size.y + 8.0:
				pos.y = -8.0
				pos.x = randf_range(0.0, maxf(100.0, vp_size.x))
			if pos.x < -8.0:
				pos.x = vp_size.x + 8.0
			elif pos.x > vp_size.x + 8.0:
				pos.x = -8.0
			node.position = pos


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
		mouse_sens = clampf(float(cfg.get_value("player", "mouse_sens", 0.003)), 0.001, 0.008)
		music_volume = clampf(float(cfg.get_value("player", "music_volume", 0.75)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("player", "sfx_volume", 1.0)), 0.0, 1.0)
		quality_mode = str(cfg.get_value("player", "quality_mode", "auto"))
		auto_jump_enabled = bool(cfg.get_value("player", "auto_jump", false))
		reduced_motion = bool(cfg.get_value("player", "reduced_motion", false))
		unlocked_level = clampi(int(cfg.get_value("player", "unlocked_level", 1)), 1, 40)
		selected_level = clampi(int(cfg.get_value("player", "selected_level", unlocked_level)), 0, 40)
		touch_enabled = bool(cfg.get_value("player", "touch_enabled", DisplayServer.is_touchscreen_available()))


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
	cfg.set_value("player", "music_volume", music_volume)
	cfg.set_value("player", "sfx_volume", sfx_volume)
	cfg.set_value("player", "quality_mode", quality_mode)
	cfg.set_value("player", "auto_jump", auto_jump_enabled)
	cfg.set_value("player", "reduced_motion", reduced_motion)
	cfg.set_value("player", "unlocked_level", unlocked_level)
	cfg.set_value("player", "selected_level", selected_level)
	cfg.set_value("player", "touch_enabled", touch_enabled)
	cfg.save(SAVE_PATH)


func _style_button(btn: Button, is_primary: bool = false) -> void:
	UIThemeScript.style_button(btn, "primary" if is_primary else "secondary")


func _make_centered_panel(width: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", UIThemeScript.make_card_style())
	add_child(panel)
	_panel_base_widths[panel] = width
	return panel


func _make_section_label(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text.to_upper()
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	return lbl


func _make_keycap_row(key_text: String, desc_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var pill := PanelContainer.new()
	pill.custom_minimum_size = Vector2(118, 0)
	pill.add_theme_stylebox_override("panel", UIThemeScript.make_pill_style(UIThemeScript.SECONDARY, 0.14, 0.36))
	var k_lbl := Label.new()
	k_lbl.text = key_text
	k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k_lbl.add_theme_font_size_override("font_size", 12)
	k_lbl.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	pill.add_child(k_lbl)
	row.add_child(pill)

	var d_lbl := Label.new()
	d_lbl.text = desc_text
	d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 13)
	d_lbl.add_theme_color_override("font_color", UIThemeScript.SECONDARY)
	row.add_child(d_lbl)
	return row


func _is_mobile_layout() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	var vp_size: Vector2 = vp.get_visible_rect().size
	return DisplayServer.is_touchscreen_available() or vp_size.y > vp_size.x or vp_size.x < 780.0 or vp_size.y < 520.0


func _apply_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	var is_compact: bool = vp_size.x < 560.0
	var is_mobile: bool = _is_mobile_layout()
	var max_w: float = maxf(260.0, vp_size.x - 24.0)
	for panel in _panel_base_widths.keys():
		if is_instance_valid(panel):
			panel.custom_minimum_size.x = minf(float(_panel_base_widths[panel]), max_w)
	if _menu_nav_grid and is_instance_valid(_menu_nav_grid):
		_menu_nav_grid.columns = 2
	if _ch_grid and is_instance_valid(_ch_grid):
		_ch_grid.columns = 2 if is_compact else 4
	if _lvl_grid and is_instance_valid(_lvl_grid):
		_lvl_grid.columns = 1 if is_compact else 2
	if _flag_grid and is_instance_valid(_flag_grid):
		_flag_grid.columns = 2 if is_compact else 4
	if _bag_grid and is_instance_valid(_bag_grid):
		_bag_grid.columns = 1 if vp_size.x < 380.0 else 2
	if _boots_grid and is_instance_valid(_boots_grid):
		_boots_grid.columns = 1 if is_compact else 2
	if _gloves_grid and is_instance_valid(_gloves_grid):
		_gloves_grid.columns = 1 if is_compact else 2
	if _settings_cols and is_instance_valid(_settings_cols):
		_settings_cols.vertical = is_mobile
	if _m_sheet and is_instance_valid(_m_sheet):
		var sheet_w: float = minf(520.0, vp_size.x - 28.0)
		_m_sheet.anchor_left = 0.5
		_m_sheet.anchor_right = 0.5
		_m_sheet.offset_left = -sheet_w * 0.5
		_m_sheet.offset_right = sheet_w * 0.5
	if tab_bags_btn and is_instance_valid(tab_bags_btn):
		tab_bags_btn.text = "Bags" if is_compact else "Bags 360"
	if finish_panel and is_instance_valid(finish_panel):
		finish_panel.custom_minimum_size.x = minf(480.0, max_w)
	if _flag_scroll and is_instance_valid(_flag_scroll):
		_flag_scroll.custom_minimum_size.x = minf(560.0, maxf(220.0, vp_size.x - 76.0))
		_flag_scroll.custom_minimum_size.y = minf(310.0, maxf(110.0, vp_size.y - 240.0))
	if _bag_scroll and is_instance_valid(_bag_scroll):
		_bag_scroll.custom_minimum_size.x = minf(325.0, maxf(190.0, vp_size.x - 80.0))
		_bag_scroll.custom_minimum_size.y = minf(280.0, maxf(110.0, vp_size.y - 240.0))
	if _store_outer_scroll and is_instance_valid(_store_outer_scroll):
		_store_outer_scroll.custom_minimum_size.y = minf(420.0, maxf(110.0, vp_size.y - 210.0))
	if _settings_scroll and is_instance_valid(_settings_scroll):
		_settings_scroll.custom_minimum_size.y = (0.0 if not is_mobile else minf(380.0, maxf(130.0, vp_size.y - 180.0)))
	if _level_scroll and is_instance_valid(_level_scroll):
		_level_scroll.custom_minimum_size.y = minf(360.0, maxf(130.0, vp_size.y - 210.0))
	if _help_scroll and is_instance_valid(_help_scroll):
		_help_scroll.custom_minimum_size.y = minf(370.0, maxf(130.0, vp_size.y - 190.0))
	if _about_scroll and is_instance_valid(_about_scroll):
		_about_scroll.custom_minimum_size.y = minf(350.0, maxf(120.0, vp_size.y - 190.0))
	if bags_container is BoxContainer:
		(bags_container as BoxContainer).vertical = is_compact
	if (menu_panel and menu_panel.visible) or (mobile_menu_root and mobile_menu_root.visible) or (mobile_rank_panel and mobile_rank_panel.visible):
		if mobile_rank_panel and mobile_rank_panel.visible and not is_mobile:
			show_menu()
		else:
			menu_panel.visible = not is_mobile
			if mobile_menu_root:
				mobile_menu_root.visible = is_mobile and not (mobile_rank_panel and mobile_rank_panel.visible)
			if ranking_panel:
				ranking_panel.visible = (not is_mobile) and vp_size.x >= 900.0


func _build_ui(season_info: Dictionary) -> void:
	var flag_lib = load("res://scripts/flag_library.gd")
	var gear_cat = load("res://scripts/gear_catalog.gd")

	# --- DIMMED ATMOSPHERIC BACKDROP (menus & pause) ---
	dim_backdrop = ColorRect.new()
	dim_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.48)
	dim_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim_backdrop)

	# Subtle animated atmospheric particles behind menu panels
	_ambient_layer = Control.new()
	_ambient_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ambient_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ambient_layer)
	for i in range(18):
		var dot := ColorRect.new()
		var sz: float = randf_range(2.0, 4.5)
		dot.size = Vector2(sz, sz)
		dot.position = Vector2(randf_range(0.0, 1280.0), randf_range(0.0, 720.0))
		dot.color = Color(1.0, 1.0, 1.0, randf_range(0.14, 0.34))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ambient_layer.add_child(dot)
		_ambient_dots.append({
			"node": dot,
			"vx": randf_range(-14.0, 14.0),
			"vy": randf_range(16.0, 38.0),
		})

	# --- LOGIN PANEL ---
	login_panel = _make_centered_panel(410)
	var login_vbox := VBoxContainer.new()
	login_vbox.add_theme_constant_override("separation", 12)
	login_panel.add_child(login_vbox)

	var login_logo := TextureRect.new()
	login_logo.texture = _icon_mountain
	login_logo.custom_minimum_size = Vector2(56, 56)
	login_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	login_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	login_vbox.add_child(login_logo)

	var login_badge := Label.new()
	login_badge.text = "HIMALAYAN EXPEDITION"
	login_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_badge.add_theme_font_size_override("font_size", 11)
	login_badge.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	login_vbox.add_child(login_badge)

	var login_title := Label.new()
	login_title.text = "MOUNTAIN CLIMBER"
	login_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_title.add_theme_font_size_override("font_size", 30)
	login_title.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	login_vbox.add_child(login_title)

	var login_sub := Label.new()
	login_sub.text = "Claim your climber username or continue as Guest"
	login_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	login_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	login_sub.add_theme_font_size_override("font_size", 13)
	login_sub.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	login_vbox.add_child(login_sub)

	name_input = LineEdit.new()
	name_input.placeholder_text = "Claim username (e.g. suman)..."
	name_input.max_length = 18
	name_input.custom_minimum_size = Vector2(0, 44)
	UIThemeScript.style_line_edit(name_input)
	name_input.text_submitted.connect(func(_t): ui_clicked.emit(); _on_login_pressed())
	login_vbox.add_child(name_input)

	var login_btn := Button.new()
	login_btn.text = "LOGIN / CONTINUE"
	login_btn.custom_minimum_size = Vector2(0, 46)
	UIThemeScript.style_button(login_btn, "primary")
	login_btn.pressed.connect(func(): ui_clicked.emit(); _on_login_pressed())
	login_vbox.add_child(login_btn)

	var guest_btn := Button.new()
	guest_btn.text = "Play as Guest"
	guest_btn.custom_minimum_size = Vector2(0, 40)
	UIThemeScript.style_button(guest_btn, "ghost")
	guest_btn.pressed.connect(func(): ui_clicked.emit(); _on_guest_pressed())
	login_vbox.add_child(guest_btn)

	# --- DESKTOP MAIN MENU PANEL (Left-aligned sleek glass hero column) ---
	menu_panel = PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(380, 0)
	menu_panel.anchor_left = 0.0
	menu_panel.anchor_right = 0.0
	menu_panel.anchor_top = 0.5
	menu_panel.anchor_bottom = 0.5
	menu_panel.offset_left = 36
	menu_panel.offset_right = 416
	menu_panel.grow_horizontal = Control.GROW_DIRECTION_END
	menu_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu_panel.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(Color(0.045, 0.068, 0.105, 0.50), Color(0.969, 0.753, 0.188, 0.35), 2, 20, 18, 0))
	add_child(menu_panel)

	var menu_vbox := VBoxContainer.new()
	menu_vbox.add_theme_constant_override("separation", 10)
	menu_panel.add_child(menu_vbox)

	# Header: Logo + Title + Season subtitle (NO autowrap inside HBoxContainer!)
	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 4)
	menu_vbox.add_child(header_box)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	title_row.add_theme_constant_override("separation", 12)
	header_box.add_child(title_row)

	var menu_logo := TextureRect.new()
	menu_logo.texture = _icon_mountain
	menu_logo.custom_minimum_size = Vector2(38, 38)
	menu_logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_row.add_child(menu_logo)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	title_row.add_child(title_col)

	_menu_title_label = Label.new()
	_menu_title_label.text = "MOUNTAIN CLIMBER"
	_menu_title_label.add_theme_font_size_override("font_size", 21)
	_menu_title_label.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	title_col.add_child(_menu_title_label)

	var badge_text: String = str(season_info.get("badge", "Himalayan Expedition")).replace("•", "-")
	var subtitle := Label.new()
	subtitle.text = "%s  |  40 Peaks" % badge_text
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	title_col.add_child(subtitle)

	# Profile summary card
	var info_card := PanelContainer.new()
	info_card.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(UIThemeScript.HEADER_BG, UIThemeScript.BORDER_SUBTLE, 2, 12, 9, 0))
	menu_vbox.add_child(info_card)

	var info_strip := HBoxContainer.new()
	info_strip.add_theme_constant_override("separation", 12)
	info_card.add_child(info_strip)

	var left_col := HBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 10)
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
	welcome_label.add_theme_font_size_override("font_size", 14)
	welcome_label.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	left_meta.add_child(welcome_label)

	best_label = Label.new()
	best_label.add_theme_font_size_override("font_size", 12)
	best_label.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	left_meta.add_child(best_label)

	var right_col := VBoxContainer.new()
	right_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_col.add_theme_constant_override("separation", 4)
	info_strip.add_child(right_col)

	var rud_pill := PanelContainer.new()
	rud_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	rud_pill.add_theme_stylebox_override("panel", UIThemeScript.make_pill_style(UIThemeScript.PRIMARY))
	right_col.add_child(rud_pill)

	var menu_rud_row := HBoxContainer.new()
	menu_rud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_rud_row.add_theme_constant_override("separation", 5)
	rud_pill.add_child(menu_rud_row)

	var menu_rud_icon := TextureRect.new()
	menu_rud_icon.texture = gear_cat.get_rudraksha_icon()
	menu_rud_icon.custom_minimum_size = Vector2(18, 18)
	menu_rud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	menu_rud_row.add_child(menu_rud_icon)

	menu_rudraksha_label = Label.new()
	menu_rudraksha_label.add_theme_font_size_override("font_size", 12)
	menu_rudraksha_label.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	menu_rud_row.add_child(menu_rudraksha_label)

	menu_bag_label = Label.new()
	menu_bag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu_bag_label.add_theme_font_size_override("font_size", 11)
	menu_bag_label.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	right_col.add_child(menu_bag_label)

	# Mountain progression bar (always visible even after best_time is set!)
	var prog_row := HBoxContainer.new()
	prog_row.add_theme_constant_override("separation", 8)
	menu_vbox.add_child(prog_row)

	_menu_progress_label = Label.new()
	_menu_progress_label.text = "Progress 1/40"
	_menu_progress_label.add_theme_font_size_override("font_size", 11)
	_menu_progress_label.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	prog_row.add_child(_menu_progress_label)

	_menu_progress_bar = ProgressBar.new()
	_menu_progress_bar.min_value = 0.0
	_menu_progress_bar.max_value = 40.0
	_menu_progress_bar.value = float(unlocked_level)
	_menu_progress_bar.show_percentage = false
	_menu_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_progress_bar.custom_minimum_size = Vector2(0, 8)
	UIThemeScript.style_progress_bar(_menu_progress_bar)
	prog_row.add_child(_menu_progress_bar)

	# Primary Play CTA
	menu_play_btn = Button.new()
	menu_play_btn.text = "PLAY LEVEL %d" % selected_level
	menu_play_btn.icon = _icon_play
	menu_play_btn.custom_minimum_size = Vector2(0, 52)
	menu_play_btn.add_theme_font_size_override("font_size", 16)
	UIThemeScript.style_button(menu_play_btn, "primary")
	menu_play_btn.pressed.connect(func(): ui_clicked.emit(); play_level_pressed.emit(selected_level))
	menu_vbox.add_child(menu_play_btn)

	# Main 2-column actions: Levels | Store
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	menu_vbox.add_child(action_row)

	var levels_btn := Button.new()
	levels_btn.text = "Mountains & Levels"
	levels_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(levels_btn, "floating")
	levels_btn.pressed.connect(func(): ui_clicked.emit(); show_levels())
	action_row.add_child(levels_btn)

	var store_btn := Button.new()
	store_btn.text = "Base Camp Store"
	store_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(store_btn, "floating")
	store_btn.pressed.connect(func(): ui_clicked.emit(); show_store("flags"))
	action_row.add_child(store_btn)

	# Secondary 4-button utility bar: 2x2 crisp grid on Desktop
	_menu_nav_grid = GridContainer.new()
	_menu_nav_grid.columns = 2
	_menu_nav_grid.add_theme_constant_override("h_separation", 8)
	_menu_nav_grid.add_theme_constant_override("v_separation", 8)
	menu_vbox.add_child(_menu_nav_grid)

	var tut_btn := Button.new()
	tut_btn.text = "Tutorial"
	tut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(tut_btn, "ghost")
	tut_btn.pressed.connect(func(): ui_clicked.emit(); _on_level_picked(0))
	_menu_nav_grid.add_child(tut_btn)

	var help_btn := Button.new()
	help_btn.text = "How to Play"
	help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(help_btn, "ghost")
	help_btn.pressed.connect(func(): ui_clicked.emit(); show_help())
	_menu_nav_grid.add_child(help_btn)

	var about_btn := Button.new()
	about_btn.text = "Credits"
	about_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(about_btn, "ghost")
	about_btn.pressed.connect(func(): ui_clicked.emit(); show_about())
	_menu_nav_grid.add_child(about_btn)

	var menu_settings_btn := Button.new()
	menu_settings_btn.text = "Settings"
	menu_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_settings_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(menu_settings_btn, "ghost")
	menu_settings_btn.pressed.connect(func(): ui_clicked.emit(); show_settings())
	_menu_nav_grid.add_child(menu_settings_btn)

	# --- DEDICATED MOBILE MAIN MENU (Top Profile Bar + Bottom-Sheet Action Deck) ---
	mobile_menu_root = Control.new()
	mobile_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	mobile_menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_menu_root.visible = false
	add_child(mobile_menu_root)

	# Top-left compact climber chip
	var m_top_chip := PanelContainer.new()
	m_top_chip.anchor_left = 0.0
	m_top_chip.anchor_right = 0.0
	m_top_chip.anchor_top = 0.0
	m_top_chip.anchor_bottom = 0.0
	m_top_chip.offset_left = 14
	m_top_chip.offset_top = 14
	m_top_chip.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(Color(0.063, 0.094, 0.125, 0.86), UIThemeScript.BORDER_SUBTLE, 20, 12, 8, 8))
	mobile_menu_root.add_child(m_top_chip)

	var m_chip_row := HBoxContainer.new()
	m_chip_row.add_theme_constant_override("separation", 8)
	m_top_chip.add_child(m_chip_row)

	mobile_flag_preview = TextureRect.new()
	mobile_flag_preview.custom_minimum_size = Vector2(30, 20)
	mobile_flag_preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mobile_flag_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mobile_flag_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_chip_row.add_child(mobile_flag_preview)

	mobile_name_label = Label.new()
	mobile_name_label.clip_text = true
	mobile_name_label.custom_minimum_size = Vector2(60, 0)
	mobile_name_label.add_theme_font_size_override("font_size", 13)
	mobile_name_label.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	m_chip_row.add_child(mobile_name_label)

	var m_rud_icon := TextureRect.new()
	m_rud_icon.texture = gear_cat.get_rudraksha_icon()
	m_rud_icon.custom_minimum_size = Vector2(18, 18)
	m_rud_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m_rud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_chip_row.add_child(m_rud_icon)

	mobile_rudraksha_label = Label.new()
	mobile_rudraksha_label.add_theme_font_size_override("font_size", 13)
	mobile_rudraksha_label.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	m_chip_row.add_child(mobile_rudraksha_label)

	# Bottom-sheet thumb-friendly action deck
	_m_sheet = PanelContainer.new()
	_m_sheet.anchor_left = 0.0
	_m_sheet.anchor_right = 1.0
	_m_sheet.anchor_top = 1.0
	_m_sheet.anchor_bottom = 1.0
	_m_sheet.offset_left = 14
	_m_sheet.offset_right = -14
	_m_sheet.offset_bottom = -16
	_m_sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_m_sheet.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(Color(0.090, 0.137, 0.173, 0.92), UIThemeScript.BORDER_SUBTLE, 14, 18, 16, 10))
	mobile_menu_root.add_child(_m_sheet)

	var m_vb := VBoxContainer.new()
	m_vb.add_theme_constant_override("separation", 10)
	_m_sheet.add_child(m_vb)

	var m_title_row := HBoxContainer.new()
	m_title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	m_title_row.add_theme_constant_override("separation", 10)
	m_vb.add_child(m_title_row)

	var m_logo := TextureRect.new()
	m_logo.texture = _icon_mountain
	m_logo.custom_minimum_size = Vector2(36, 36)
	m_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_title_row.add_child(m_logo)

	var m_title := Label.new()
	m_title.text = "MOUNTAIN CLIMBER"
	m_title.add_theme_font_size_override("font_size", 22)
	m_title.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	m_title_row.add_child(m_title)

	mobile_play_btn = Button.new()
	mobile_play_btn.text = "PLAY"
	mobile_play_btn.icon = _icon_play
	mobile_play_btn.custom_minimum_size = Vector2(0, 54)
	mobile_play_btn.add_theme_font_size_override("font_size", 17)
	UIThemeScript.style_button(mobile_play_btn, "primary")
	mobile_play_btn.pressed.connect(func(): ui_clicked.emit(); play_level_pressed.emit(selected_level))
	m_vb.add_child(mobile_play_btn)

	var m_grid := GridContainer.new()
	m_grid.columns = 2
	m_grid.add_theme_constant_override("h_separation", 8)
	m_grid.add_theme_constant_override("v_separation", 8)
	m_vb.add_child(m_grid)

	var m_lvl_btn := Button.new()
	m_lvl_btn.text = "Levels"
	m_lvl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_lvl_btn.custom_minimum_size = Vector2(0, 48)
	UIThemeScript.style_button(m_lvl_btn, "secondary")
	m_lvl_btn.pressed.connect(func(): ui_clicked.emit(); show_levels())
	m_grid.add_child(m_lvl_btn)

	var m_store_btn := Button.new()
	m_store_btn.text = "Store"
	m_store_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_store_btn.custom_minimum_size = Vector2(0, 48)
	UIThemeScript.style_button(m_store_btn, "secondary")
	m_store_btn.pressed.connect(func(): ui_clicked.emit(); show_store("flags"))
	m_grid.add_child(m_store_btn)

	var m_tut_btn := Button.new()
	m_tut_btn.text = "Tutorial"
	m_tut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_tut_btn.custom_minimum_size = Vector2(0, 44)
	UIThemeScript.style_button(m_tut_btn, "ghost")
	m_tut_btn.pressed.connect(func(): ui_clicked.emit(); _on_level_picked(0))
	m_grid.add_child(m_tut_btn)

	var m_rank_btn := Button.new()
	m_rank_btn.text = "Ranking"
	m_rank_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_rank_btn.custom_minimum_size = Vector2(0, 44)
	UIThemeScript.style_button(m_rank_btn, "ghost")
	m_rank_btn.pressed.connect(func(): ui_clicked.emit(); show_mobile_ranking())
	m_grid.add_child(m_rank_btn)

	var m_foot := HBoxContainer.new()
	m_foot.add_theme_constant_override("separation", 8)
	m_vb.add_child(m_foot)

	var m_help_btn := Button.new()
	m_help_btn.text = "How to Play"
	m_help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_help_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(m_help_btn, "ghost")
	m_help_btn.pressed.connect(func(): ui_clicked.emit(); show_help())
	m_foot.add_child(m_help_btn)

	var m_about_btn := Button.new()
	m_about_btn.text = "Credits"
	m_about_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_about_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(m_about_btn, "ghost")
	m_about_btn.pressed.connect(func(): ui_clicked.emit(); show_about())
	m_foot.add_child(m_about_btn)

	# Mobile Ranking Modal
	mobile_rank_panel = _make_centered_panel(360)
	mobile_rank_panel.visible = false
	var mr_vb := VBoxContainer.new()
	mr_vb.add_theme_constant_override("separation", 8)
	mobile_rank_panel.add_child(mr_vb)
	var mr_title := Label.new()
	mr_title.text = "GLOBAL RANKING"
	mr_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mr_title.add_theme_font_size_override("font_size", 20)
	mr_title.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	mr_vb.add_child(mr_title)
	mobile_rank_list_vbox = VBoxContainer.new()
	mobile_rank_list_vbox.add_theme_constant_override("separation", 6)
	mr_vb.add_child(mobile_rank_list_vbox)
	var mr_back := Button.new()
	mr_back.text = "Back"
	mr_back.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(mr_back, "primary")
	mr_back.pressed.connect(func(): ui_clicked.emit(); show_menu())
	mr_vb.add_child(mr_back)

	var controls_hint := Label.new()
	controls_hint.text = "WASD / Arrows: Move  |  Space: Jump  |  Shift: Stairs  |  Esc: Pause"
	controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_hint.add_theme_font_size_override("font_size", 11)
	controls_hint.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	menu_vbox.add_child(controls_hint)

	# --- CHAPTER & LEVEL SELECTION PANEL ---
	level_panel = _make_centered_panel(640)
	var lvl_vbox := VBoxContainer.new()
	lvl_vbox.add_theme_constant_override("separation", 10)
	level_panel.add_child(lvl_vbox)

	var lvl_header := HBoxContainer.new()
	lvl_header.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl_header.add_theme_constant_override("separation", 10)
	lvl_vbox.add_child(lvl_header)

	var lvl_title := Label.new()
	lvl_title.text = "MOUNTAIN EXPEDITIONS"
	lvl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_title.add_theme_font_size_override("font_size", 24)
	lvl_title.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	lvl_header.add_child(lvl_title)

	_level_scroll = ScrollContainer.new()
	_level_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_level_scroll.custom_minimum_size = Vector2(0, 340)
	lvl_vbox.add_child(_level_scroll)

	var lvl_inner := VBoxContainer.new()
	lvl_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl_inner.add_theme_constant_override("separation", 10)
	_level_scroll.add_child(lvl_inner)

	lvl_inner.add_child(_make_section_label("Chapters (Real Nepal Routes)"))

	var chapters_lib = load("res://scripts/chapters_data.gd")
	_ch_grid = GridContainer.new()
	_ch_grid.columns = 4
	_ch_grid.add_theme_constant_override("h_separation", 8)
	_ch_grid.add_theme_constant_override("v_separation", 8)
	lvl_inner.add_child(_ch_grid)

	for ch_info in chapters_lib.CHAPTER_LIST:
		var ch_num: int = int(ch_info["num"])
		var cbtn := Button.new()
		cbtn.text = str(ch_info["city"])
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(0, 38)
		UIThemeScript.style_button(cbtn, "primary" if ch_num == selected_chapter else "secondary")
		cbtn.pressed.connect(func(): ui_clicked.emit(); _on_chapter_picked(ch_num))
		_ch_grid.add_child(cbtn)
		chapter_buttons[ch_num] = cbtn

	chapter_subtitle_label = Label.new()
	chapter_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter_subtitle_label.add_theme_font_size_override("font_size", 13)
	chapter_subtitle_label.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	lvl_inner.add_child(chapter_subtitle_label)

	_lvl_grid = GridContainer.new()
	_lvl_grid.columns = 2
	_lvl_grid.add_theme_constant_override("h_separation", 8)
	_lvl_grid.add_theme_constant_override("v_separation", 8)
	lvl_inner.add_child(_lvl_grid)

	for slot in range(1, 6):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 58)
		btn.clip_text = true
		UIThemeScript.style_button(btn, "secondary")
		var slot_copy: int = slot
		btn.pressed.connect(func(): ui_clicked.emit(); _on_chapter_level_picked(slot_copy))
		_lvl_grid.add_child(btn)
		level_buttons[slot] = btn

	var lvl_footer := HBoxContainer.new()
	lvl_footer.add_theme_constant_override("separation", 10)
	lvl_vbox.add_child(lvl_footer)

	var lvl_tut_btn := Button.new()
	lvl_tut_btn.text = "Practice Tutorial"
	lvl_tut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl_tut_btn.custom_minimum_size = Vector2(0, 40)
	UIThemeScript.style_button(lvl_tut_btn, "ghost")
	lvl_tut_btn.pressed.connect(func(): ui_clicked.emit(); _on_level_picked(0))
	lvl_footer.add_child(lvl_tut_btn)

	var lvl_back := Button.new()
	lvl_back.text = "Back to Menu"
	lvl_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl_back.custom_minimum_size = Vector2(0, 40)
	UIThemeScript.style_button(lvl_back, "secondary")
	lvl_back.pressed.connect(func(): ui_clicked.emit(); show_menu())
	lvl_footer.add_child(lvl_back)

	# --- BASE CAMP STORE ---
	store_panel = _make_centered_panel(640)
	var store_vbox := VBoxContainer.new()
	store_vbox.add_theme_constant_override("separation", 10)
	store_panel.add_child(store_vbox)

	var store_title := Label.new()
	store_title.text = "BASE CAMP STORE"
	store_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	store_title.add_theme_font_size_override("font_size", 24)
	store_title.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	store_vbox.add_child(store_title)

	var store_rud_pill := PanelContainer.new()
	store_rud_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	store_rud_pill.add_theme_stylebox_override("panel", UIThemeScript.make_pill_style(UIThemeScript.PRIMARY))
	store_vbox.add_child(store_rud_pill)

	var store_rud_row := HBoxContainer.new()
	store_rud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	store_rud_row.add_theme_constant_override("separation", 6)
	store_rud_pill.add_child(store_rud_row)

	var store_rud_icon := TextureRect.new()
	store_rud_icon.texture = gear_cat.get_rudraksha_icon()
	store_rud_icon.custom_minimum_size = Vector2(20, 20)
	store_rud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	store_rud_row.add_child(store_rud_icon)

	store_rudraksha_label = Label.new()
	store_rudraksha_label.add_theme_font_size_override("font_size", 13)
	store_rudraksha_label.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	store_rud_row.add_child(store_rudraksha_label)

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 8)
	store_vbox.add_child(tab_row)

	tab_flags_btn = Button.new()
	tab_flags_btn.text = "Flags"
	tab_flags_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_flags_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(tab_flags_btn, "primary")
	tab_flags_btn.pressed.connect(func(): ui_clicked.emit(); _switch_store_tab("flags"))
	tab_row.add_child(tab_flags_btn)

	tab_bags_btn = Button.new()
	tab_bags_btn.text = "Bags 360"
	tab_bags_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_bags_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(tab_bags_btn, "secondary")
	tab_bags_btn.pressed.connect(func(): ui_clicked.emit(); _switch_store_tab("bags"))
	tab_row.add_child(tab_bags_btn)

	tab_boots_btn = Button.new()
	tab_boots_btn.text = "Boots"
	tab_boots_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_boots_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(tab_boots_btn, "secondary")
	tab_boots_btn.pressed.connect(func(): ui_clicked.emit(); _switch_store_tab("boots"))
	tab_row.add_child(tab_boots_btn)

	tab_gloves_btn = Button.new()
	tab_gloves_btn.text = "Gloves"
	tab_gloves_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_gloves_btn.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_button(tab_gloves_btn, "secondary")
	tab_gloves_btn.pressed.connect(func(): ui_clicked.emit(); _switch_store_tab("gloves"))
	tab_row.add_child(tab_gloves_btn)

	_store_outer_scroll = ScrollContainer.new()
	_store_outer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_store_outer_scroll.custom_minimum_size = Vector2(0, 350)
	store_vbox.add_child(_store_outer_scroll)

	var store_content := VBoxContainer.new()
	store_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_store_outer_scroll.add_child(store_content)

	# FLAGS TAB
	flags_container = VBoxContainer.new()
	store_content.add_child(flags_container)
	_flag_scroll = ScrollContainer.new()
	_flag_scroll.custom_minimum_size = Vector2(560, 310)
	_flag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	flags_container.add_child(_flag_scroll)
	_flag_grid = GridContainer.new()
	_flag_grid.columns = 4
	_flag_grid.add_theme_constant_override("h_separation", 10)
	_flag_grid.add_theme_constant_override("v_separation", 10)
	_flag_scroll.add_child(_flag_grid)

	for fid in flag_lib.FLAG_ORDER:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(UIThemeScript.BG_CARD_SUBTLE, UIThemeScript.BORDER_SUBTLE, 10, 6, 6, 4))
		var card_vb := VBoxContainer.new()
		card_vb.add_theme_constant_override("separation", 5)
		card.add_child(card_vb)
		var tex_rect := TextureRect.new()
		tex_rect.texture = flag_lib.get_flag_texture(fid)
		tex_rect.custom_minimum_size = Vector2(104, 60)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_vb.add_child(tex_rect)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(114, 34)
		btn.clip_text = true
		UIThemeScript.style_button(btn, "secondary")
		btn.pressed.connect(func(): ui_clicked.emit(); _on_flag_picked(fid))
		card_vb.add_child(btn)
		store_buttons[fid] = btn
		_flag_grid.add_child(card)

	# BAGS TAB (with live 360° 3D SubViewport preview)
	bags_container = BoxContainer.new()
	bags_container.visible = false
	bags_container.add_theme_constant_override("separation", 16)
	store_content.add_child(bags_container)

	var preview_vbox := VBoxContainer.new()
	preview_vbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview_vbox.add_theme_constant_override("separation", 6)
	bags_container.add_child(preview_vbox)

	var preview_frame := PanelContainer.new()
	preview_frame.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(UIThemeScript.BG_DARK, UIThemeScript.BORDER_ACTIVE, 14, 8, 8, 10))
	preview_vbox.add_child(preview_frame)

	var vp_container := SubViewportContainer.new()
	vp_container.custom_minimum_size = Vector2(200, 200)
	vp_container.stretch = true
	vp_container.gui_input.connect(_on_bag_preview_input)
	preview_frame.add_child(vp_container)

	var vp := SubViewport.new()
	vp.size = Vector2i(200, 200)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp_container.add_child(vp)
	_build_3d_bag_preview(vp)

	bag_preview_title = Label.new()
	bag_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_preview_title.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	preview_vbox.add_child(bag_preview_title)

	var drag_hint := Label.new()
	drag_hint.text = "Drag to rotate 360 deg"
	drag_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drag_hint.add_theme_font_size_override("font_size", 11)
	drag_hint.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	preview_vbox.add_child(drag_hint)

	_bag_scroll = ScrollContainer.new()
	_bag_scroll.custom_minimum_size = Vector2(325, 290)
	_bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bags_container.add_child(_bag_scroll)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 2
	_bag_grid.add_theme_constant_override("h_separation", 8)
	_bag_grid.add_theme_constant_override("v_separation", 8)
	_bag_scroll.add_child(_bag_grid)

	for bid in flag_lib.FLAG_ORDER:
		var bbtn := Button.new()
		bbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bbtn.custom_minimum_size = Vector2(130, 40)
		bbtn.clip_text = true
		UIThemeScript.style_button(bbtn, "secondary")
		bbtn.pressed.connect(func(): ui_clicked.emit(); _on_bag_picked(bid))
		bag_buttons[bid] = bbtn
		_bag_grid.add_child(bbtn)

	# BOOTS TAB
	boots_container = VBoxContainer.new()
	boots_container.visible = false
	store_content.add_child(boots_container)
	_boots_grid = GridContainer.new()
	_boots_grid.columns = 2
	_boots_grid.add_theme_constant_override("h_separation", 10)
	_boots_grid.add_theme_constant_override("v_separation", 10)
	boots_container.add_child(_boots_grid)
	for boot_id in gear_cat.BOOTS_ORDER:
		var b_btn := Button.new()
		b_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_btn.custom_minimum_size = Vector2(0, 48)
		b_btn.clip_text = true
		UIThemeScript.style_button(b_btn, "secondary")
		var bc: String = boot_id
		b_btn.pressed.connect(func(): ui_clicked.emit(); _on_boot_picked(bc))
		boot_buttons[boot_id] = b_btn
		_boots_grid.add_child(b_btn)

	# GLOVES TAB
	gloves_container = VBoxContainer.new()
	gloves_container.visible = false
	store_content.add_child(gloves_container)
	_gloves_grid = GridContainer.new()
	_gloves_grid.columns = 2
	_gloves_grid.add_theme_constant_override("h_separation", 10)
	_gloves_grid.add_theme_constant_override("v_separation", 10)
	gloves_container.add_child(_gloves_grid)
	for glove_id in gear_cat.GLOVES_ORDER:
		var g_btn := Button.new()
		g_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_btn.custom_minimum_size = Vector2(0, 48)
		g_btn.clip_text = true
		UIThemeScript.style_button(g_btn, "secondary")
		var gc: String = glove_id
		g_btn.pressed.connect(func(): ui_clicked.emit(); _on_glove_picked(gc))
		glove_buttons[glove_id] = g_btn
		_gloves_grid.add_child(g_btn)

	var back_btn := Button.new()
	back_btn.text = "Back to Menu"
	back_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(back_btn, "secondary")
	back_btn.pressed.connect(func(): ui_clicked.emit(); show_menu())
	store_vbox.add_child(back_btn)

	# --- MINIMAL GAMEPLAY HUD ---
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	var hud_card := PanelContainer.new()
	hud_card.position = Vector2(16, 16)
	hud_card.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(UIThemeScript.PANEL_BG_HUD, UIThemeScript.BORDER_SUBTLE, 14, 14, 10, 8))
	hud_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(hud_card)

	var hud_hbox := HBoxContainer.new()
	hud_hbox.add_theme_constant_override("separation", 12)
	hud_card.add_child(hud_hbox)

	hud_flag_preview = TextureRect.new()
	hud_flag_preview.custom_minimum_size = Vector2(38, 26)
	hud_flag_preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_flag_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud_flag_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud_hbox.add_child(hud_flag_preview)

	var hud_vbox := VBoxContainer.new()
	hud_vbox.add_theme_constant_override("separation", 2)
	hud_hbox.add_child(hud_vbox)

	var hud_top_line := HBoxContainer.new()
	hud_top_line.add_theme_constant_override("separation", 8)
	hud_vbox.add_child(hud_top_line)

	hud_name_label = Label.new()
	hud_name_label.add_theme_font_size_override("font_size", 13)
	hud_name_label.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	hud_top_line.add_child(hud_name_label)

	hud_level_label = Label.new()
	hud_level_label.add_theme_font_size_override("font_size", 12)
	hud_level_label.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	hud_top_line.add_child(hud_level_label)

	var hud_bot_line := HBoxContainer.new()
	hud_bot_line.add_theme_constant_override("separation", 10)
	hud_vbox.add_child(hud_bot_line)

	hud_timer_label = Label.new()
	hud_timer_label.text = "00:00"
	hud_timer_label.add_theme_font_size_override("font_size", 16)
	hud_timer_label.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	hud_bot_line.add_child(hud_timer_label)

	hud_cp_label = Label.new()
	hud_cp_label.add_theme_font_size_override("font_size", 12)
	hud_cp_label.add_theme_color_override("font_color", UIThemeScript.SUCCESS)
	hud_bot_line.add_child(hud_cp_label)

	var hud_rud_row := HBoxContainer.new()
	hud_rud_row.add_theme_constant_override("separation", 4)
	hud_bot_line.add_child(hud_rud_row)

	var hud_rud_icon := TextureRect.new()
	hud_rud_icon.texture = gear_cat.get_rudraksha_icon()
	hud_rud_icon.custom_minimum_size = Vector2(16, 16)
	hud_rud_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_rud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud_rud_row.add_child(hud_rud_icon)

	hud_rudraksha_label = Label.new()
	hud_rudraksha_label.add_theme_font_size_override("font_size", 12)
	hud_rudraksha_label.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	hud_rud_row.add_child(hud_rudraksha_label)

	# Toast Notification Pill
	toast_pill = PanelContainer.new()
	toast_pill.anchor_left = 0.5
	toast_pill.anchor_right = 0.5
	toast_pill.anchor_top = 0.14
	toast_pill.anchor_bottom = 0.14
	toast_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_pill.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(Color(0.063, 0.094, 0.125, 0.88), UIThemeScript.BORDER_ACTIVE, 18, 18, 8, 10))
	toast_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_pill.visible = false
	hud_root.add_child(toast_pill)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 18)
	toast_label.add_theme_color_override("font_color", UIThemeScript.SUCCESS)
	toast_pill.add_child(toast_label)

	# Top-right Pause button (only visible in HUD)
	hud_pause_btn = Button.new()
	hud_pause_btn.text = ""
	hud_pause_btn.icon = _icon_pause
	hud_pause_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_pause_btn.expand_icon = true
	hud_pause_btn.tooltip_text = "Pause (Esc)"
	hud_pause_btn.custom_minimum_size = Vector2(44, 44)
	hud_pause_btn.anchor_left = 1.0
	hud_pause_btn.anchor_right = 1.0
	hud_pause_btn.anchor_top = 0.0
	hud_pause_btn.anchor_bottom = 0.0
	hud_pause_btn.offset_left = -60
	hud_pause_btn.offset_right = -16
	hud_pause_btn.offset_top = 16
	hud_pause_btn.offset_bottom = 60
	UIThemeScript.style_button(hud_pause_btn, "secondary")
	hud_pause_btn.pressed.connect(func(): ui_clicked.emit(); pause_pressed.emit())
	hud_root.add_child(hud_pause_btn)

	_build_touch_controls()

	# --- FIREWATCH-STYLE FRAMELESS FLOATING PAUSE MENU ---
	pause_panel = PanelContainer.new()
	pause_panel.custom_minimum_size = Vector2(280, 0)
	pause_panel.anchor_left = 0.5
	pause_panel.anchor_right = 0.5
	pause_panel.anchor_top = 0.5
	pause_panel.anchor_bottom = 0.5
	pause_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	pause_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(pause_panel)

	var pause_vbox := VBoxContainer.new()
	pause_vbox.add_theme_constant_override("separation", 8)
	pause_panel.add_child(pause_vbox)

	var pause_logo := TextureRect.new()
	pause_logo.texture = _icon_mountain
	pause_logo.custom_minimum_size = Vector2(44, 44)
	pause_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pause_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pause_vbox.add_child(pause_logo)

	var pause_title := Label.new()
	pause_title.text = "PAUSED"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override("font_size", 36)
	pause_title.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	UIThemeScript.add_text_shadow(pause_title, 0.85)
	pause_vbox.add_child(pause_title)

	pause_vbox.add_child(UIThemeScript.make_accent_rule(180.0))

	var resume_btn := Button.new()
	resume_btn.text = "RESUME"
	resume_btn.custom_minimum_size = Vector2(0, 44)
	resume_btn.add_theme_font_size_override("font_size", 18)
	UIThemeScript.style_button(resume_btn, "floating")
	resume_btn.pressed.connect(func(): ui_clicked.emit(); resume_pressed.emit())
	pause_vbox.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "RESTART LEVEL"
	restart_btn.custom_minimum_size = Vector2(0, 40)
	restart_btn.add_theme_font_size_override("font_size", 15)
	UIThemeScript.style_button(restart_btn, "text")
	restart_btn.pressed.connect(func(): ui_clicked.emit(); restart_pressed.emit())
	pause_vbox.add_child(restart_btn)

	var pause_settings_btn := Button.new()
	pause_settings_btn.text = "SETTINGS"
	pause_settings_btn.custom_minimum_size = Vector2(0, 40)
	pause_settings_btn.add_theme_font_size_override("font_size", 15)
	UIThemeScript.style_button(pause_settings_btn, "text")
	pause_settings_btn.pressed.connect(func(): ui_clicked.emit(); show_settings())
	pause_vbox.add_child(pause_settings_btn)

	pause_vbox.add_child(UIThemeScript.make_accent_rule(120.0))

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.custom_minimum_size = Vector2(0, 40)
	menu_btn.add_theme_font_size_override("font_size", 14)
	UIThemeScript.style_button(menu_btn, "text")
	menu_btn.pressed.connect(func(): ui_clicked.emit(); menu_pressed.emit())
	pause_vbox.add_child(menu_btn)

	# --- CLIMBER-STYLE FRAMELESS FLOATING VICTORY / SUMMIT OVERLAY ---
	finish_panel = PanelContainer.new()
	finish_panel.custom_minimum_size = Vector2(460, 0)
	finish_panel.anchor_left = 0.5
	finish_panel.anchor_right = 0.5
	finish_panel.anchor_top = 0.05
	finish_panel.anchor_bottom = 0.05
	finish_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	finish_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(finish_panel)
	var fin_vbox := VBoxContainer.new()
	fin_vbox.add_theme_constant_override("separation", 8)
	finish_panel.add_child(fin_vbox)

	var fin_badge := Label.new()
	fin_badge.text = "SUMMIT ACHIEVED"
	fin_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fin_badge.add_theme_font_size_override("font_size", 12)
	fin_badge.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	UIThemeScript.add_text_shadow(fin_badge, 0.85)
	fin_vbox.add_child(fin_badge)

	finish_title_label = Label.new()
	finish_title_label.text = "SUMMIT REACHED"
	finish_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_title_label.add_theme_font_size_override("font_size", 36)
	finish_title_label.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	UIThemeScript.add_text_shadow(finish_title_label, 0.90)
	fin_vbox.add_child(finish_title_label)

	finish_sub_label = Label.new()
	finish_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	finish_sub_label.add_theme_font_size_override("font_size", 14)
	finish_sub_label.add_theme_color_override("font_color", UIThemeScript.SECONDARY)
	UIThemeScript.add_text_shadow(finish_sub_label, 0.85)
	fin_vbox.add_child(finish_sub_label)

	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 10)
	fin_vbox.add_child(stat_row)

	finish_stat_time = _make_stat_box(stat_row, "TIME", "00:00", UIThemeScript.TEXT_MAIN)
	finish_stat_best = _make_stat_box(stat_row, "BEST", "--:--", UIThemeScript.SECONDARY_ACCENT)
	finish_stat_reward = _make_stat_box(stat_row, "REWARD", "+2", UIThemeScript.PRIMARY)

	var fin_btn_row := HBoxContainer.new()
	fin_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fin_btn_row.add_theme_constant_override("separation", 10)
	fin_vbox.add_child(fin_btn_row)

	finish_next_btn = Button.new()
	finish_next_btn.text = "Next Level"
	finish_next_btn.icon = _icon_play
	finish_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	finish_next_btn.custom_minimum_size = Vector2(0, 44)
	UIThemeScript.style_button(finish_next_btn, "primary")
	finish_next_btn.pressed.connect(func(): ui_clicked.emit(); next_level_pressed.emit())
	fin_btn_row.add_child(finish_next_btn)

	var fin_again_btn := Button.new()
	fin_again_btn.text = "Replay"
	fin_again_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fin_again_btn.custom_minimum_size = Vector2(0, 44)
	UIThemeScript.style_button(fin_again_btn, "secondary")
	fin_again_btn.pressed.connect(func(): ui_clicked.emit(); restart_pressed.emit())
	fin_btn_row.add_child(fin_again_btn)

	var fin_menu_btn := Button.new()
	fin_menu_btn.text = "Menu"
	fin_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fin_menu_btn.custom_minimum_size = Vector2(0, 44)
	UIThemeScript.style_button(fin_menu_btn, "ghost")
	fin_menu_btn.pressed.connect(func(): ui_clicked.emit(); menu_pressed.emit())
	fin_btn_row.add_child(fin_menu_btn)

	# --- TOP-RIGHT CORNER SETTINGS GEAR ICON ---
	settings_gear_btn = Button.new()
	settings_gear_btn.text = ""
	settings_gear_btn.icon = _icon_gear
	settings_gear_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_gear_btn.expand_icon = true
	settings_gear_btn.tooltip_text = "Settings & Profile"
	settings_gear_btn.custom_minimum_size = Vector2(44, 44)
	settings_gear_btn.anchor_left = 1.0
	settings_gear_btn.anchor_right = 1.0
	settings_gear_btn.anchor_top = 0.0
	settings_gear_btn.anchor_bottom = 0.0
	settings_gear_btn.offset_left = -60
	settings_gear_btn.offset_right = -16
	settings_gear_btn.offset_top = 16
	settings_gear_btn.offset_bottom = 60
	UIThemeScript.style_button(settings_gear_btn, "secondary")
	settings_gear_btn.pressed.connect(func(): ui_clicked.emit(); show_settings())
	add_child(settings_gear_btn)

	# --- SETTINGS & PROFILE PANEL (2-Column Desktop, Zero-Scroll + Sticky Footer) ---
	settings_panel = _make_centered_panel(780)
	var set_outer_vbox := VBoxContainer.new()
	set_outer_vbox.add_theme_constant_override("separation", 12)
	settings_panel.add_child(set_outer_vbox)

	var set_title := Label.new()
	set_title.text = "SETTINGS & PROFILE"
	set_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_title.add_theme_font_size_override("font_size", 22)
	set_title.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	set_outer_vbox.add_child(set_title)

	_settings_scroll = ScrollContainer.new()
	_settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_settings_scroll.custom_minimum_size = Vector2(0, 0)
	set_outer_vbox.add_child(_settings_scroll)

	_settings_cols = BoxContainer.new()
	_settings_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_cols.add_theme_constant_override("separation", 14)
	_settings_scroll.add_child(_settings_cols)

	# LEFT COLUMN CARD: AUDIO + GRAPHICS
	var left_card := PanelContainer.new()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(UIThemeScript.BG_CARD_SUBTLE, UIThemeScript.BORDER_SUBTLE, 10, 14, 12, 4))
	_settings_cols.add_child(left_card)
	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 8)
	left_card.add_child(left_vb)

	left_vb.add_child(_make_section_label("Audio"))

	settings_music_label = Label.new()
	settings_music_label.text = "Ambience (Wind): %d%%" % int(round(music_volume * 100.0))
	settings_music_label.add_theme_font_size_override("font_size", 12)
	settings_music_label.add_theme_color_override("font_color", UIThemeScript.SECONDARY)
	left_vb.add_child(settings_music_label)

	settings_music_slider = HSlider.new()
	settings_music_slider.min_value = 0.0
	settings_music_slider.max_value = 1.0
	settings_music_slider.step = 0.05
	settings_music_slider.value = music_volume
	UIThemeScript.style_slider(settings_music_slider)
	settings_music_slider.value_changed.connect(_on_music_slider_changed)
	left_vb.add_child(settings_music_slider)

	settings_sfx_label = Label.new()
	settings_sfx_label.text = "SFX Volume: %d%%" % int(round(sfx_volume * 100.0))
	settings_sfx_label.add_theme_font_size_override("font_size", 12)
	settings_sfx_label.add_theme_color_override("font_color", UIThemeScript.SECONDARY)
	left_vb.add_child(settings_sfx_label)

	settings_sfx_slider = HSlider.new()
	settings_sfx_slider.min_value = 0.0
	settings_sfx_slider.max_value = 1.0
	settings_sfx_slider.step = 0.05
	settings_sfx_slider.value = sfx_volume
	UIThemeScript.style_slider(settings_sfx_slider)
	settings_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	left_vb.add_child(settings_sfx_slider)

	settings_mute_btn = Button.new()
	settings_mute_btn.text = "Sound: ON"
	settings_mute_btn.custom_minimum_size = Vector2(0, 36)
	UIThemeScript.style_button(settings_mute_btn, "secondary")
	settings_mute_btn.pressed.connect(func(): ui_clicked.emit(); mute_toggled.emit())
	left_vb.add_child(settings_mute_btn)

	left_vb.add_child(HSeparator.new())
	left_vb.add_child(_make_section_label("Graphics"))

	# Segmented Quality Selector (GAME SETTINGS inspiration: Auto | Low | Med | High | Ultra)
	var q_lbl := Label.new()
	q_lbl.text = "Graphic Quality"
	q_lbl.add_theme_font_size_override("font_size", 12)
	q_lbl.add_theme_color_override("font_color", UIThemeScript.SECONDARY)
	left_vb.add_child(q_lbl)

	var q_seg_row := HBoxContainer.new()
	q_seg_row.add_theme_constant_override("separation", 2)
	left_vb.add_child(q_seg_row)
	for q_mode in ["auto", "low", "med", "high", "ultra"]:
		var qb := Button.new()
		qb.text = q_mode.capitalize()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 32)
		UIThemeScript.style_button(qb, "seg_on" if quality_mode == q_mode else "seg_off")
		var q_copy: String = q_mode
		qb.pressed.connect(func(): ui_clicked.emit(); _on_set_quality(q_copy))
		q_seg_row.add_child(qb)
		_quality_seg_btns[q_mode] = qb

	var gfx_grid := GridContainer.new()
	gfx_grid.columns = 2
	gfx_grid.add_theme_constant_override("h_separation", 8)
	gfx_grid.add_theme_constant_override("v_separation", 8)
	left_vb.add_child(gfx_grid)

	settings_motion_btn = Button.new()
	settings_motion_btn.text = "Motion: Reduced" if reduced_motion else "Motion: Full"
	settings_motion_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_motion_btn.custom_minimum_size = Vector2(0, 36)
	UIThemeScript.style_button(settings_motion_btn, "secondary")
	settings_motion_btn.pressed.connect(func(): ui_clicked.emit(); _on_toggle_reduced_motion())
	gfx_grid.add_child(settings_motion_btn)

	settings_fullscreen_btn = Button.new()
	var fs_now: int = DisplayServer.window_get_mode()
	settings_fullscreen_btn.text = "Windowed" if (fs_now == DisplayServer.WINDOW_MODE_FULLSCREEN or fs_now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN) else "Fullscreen"
	settings_fullscreen_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_fullscreen_btn.custom_minimum_size = Vector2(0, 36)
	UIThemeScript.style_button(settings_fullscreen_btn, "secondary")
	settings_fullscreen_btn.pressed.connect(func(): ui_clicked.emit(); _on_toggle_fullscreen())
	gfx_grid.add_child(settings_fullscreen_btn)

	# RIGHT COLUMN CARD: CONTROLS + CLIMBER PROFILE
	var right_card := PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(UIThemeScript.BG_CARD_SUBTLE, UIThemeScript.BORDER_SUBTLE, 10, 14, 12, 4))
	_settings_cols.add_child(right_card)
	var right_vb := VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 8)
	right_card.add_child(right_vb)

	right_vb.add_child(_make_section_label("Controls"))

	settings_sens_label = Label.new()
	settings_sens_label.text = "Mouse Sensitivity: %.1f" % (mouse_sens * 1000.0)
	settings_sens_label.add_theme_font_size_override("font_size", 12)
	settings_sens_label.add_theme_color_override("font_color", UIThemeScript.SECONDARY)
	right_vb.add_child(settings_sens_label)

	settings_sens_slider = HSlider.new()
	settings_sens_slider.min_value = 0.001
	settings_sens_slider.max_value = 0.008
	settings_sens_slider.step = 0.0005
	settings_sens_slider.value = mouse_sens
	UIThemeScript.style_slider(settings_sens_slider)
	settings_sens_slider.value_changed.connect(_on_sens_slider_changed)
	right_vb.add_child(settings_sens_slider)

	var ctrl_grid := GridContainer.new()
	ctrl_grid.columns = 2
	ctrl_grid.add_theme_constant_override("h_separation", 8)
	ctrl_grid.add_theme_constant_override("v_separation", 8)
	right_vb.add_child(ctrl_grid)

	settings_touch_btn = Button.new()
	settings_touch_btn.text = "Touch: ON" if touch_enabled else "Touch: OFF"
	settings_touch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_touch_btn.custom_minimum_size = Vector2(0, 36)
	UIThemeScript.style_button(settings_touch_btn, "secondary")
	settings_touch_btn.pressed.connect(func(): ui_clicked.emit(); _on_toggle_touch_controls())
	ctrl_grid.add_child(settings_touch_btn)

	settings_auto_jump_btn = Button.new()
	settings_auto_jump_btn.text = "Auto Jump: ON" if auto_jump_enabled else "Auto Jump: OFF"
	settings_auto_jump_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_auto_jump_btn.custom_minimum_size = Vector2(0, 36)
	UIThemeScript.style_button(settings_auto_jump_btn, "secondary")
	settings_auto_jump_btn.pressed.connect(func(): ui_clicked.emit(); _on_toggle_auto_jump())
	ctrl_grid.add_child(settings_auto_jump_btn)

	right_vb.add_child(HSeparator.new())
	right_vb.add_child(_make_section_label("Climber Profile"))

	var prof_row := HBoxContainer.new()
	prof_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(prof_row)

	settings_name_input = LineEdit.new()
	settings_name_input.placeholder_text = "Enter username..."
	settings_name_input.max_length = 18
	settings_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_name_input.custom_minimum_size = Vector2(0, 38)
	UIThemeScript.style_line_edit(settings_name_input)
	prof_row.add_child(settings_name_input)

	var save_prof_btn := Button.new()
	save_prof_btn.text = "Save"
	save_prof_btn.custom_minimum_size = Vector2(80, 38)
	UIThemeScript.style_button(save_prof_btn, "primary")
	save_prof_btn.pressed.connect(func(): ui_clicked.emit(); _on_save_settings_profile())
	prof_row.add_child(save_prof_btn)

	settings_stats_label = Label.new()
	settings_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings_stats_label.add_theme_font_size_override("font_size", 12)
	settings_stats_label.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	right_vb.add_child(settings_stats_label)

	# VISUALLY SEPARATED STICKY FOOTER
	set_outer_vbox.add_child(HSeparator.new())

	var set_footer := HBoxContainer.new()
	set_footer.add_theme_constant_override("separation", 12)
	set_outer_vbox.add_child(set_footer)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Defaults"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.custom_minimum_size = Vector2(0, 40)
	UIThemeScript.style_button(reset_btn, "danger")
	reset_btn.pressed.connect(func(): ui_clicked.emit(); _on_reset_settings())
	set_footer.add_child(reset_btn)

	var set_close := Button.new()
	set_close.text = "Back"
	set_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_close.custom_minimum_size = Vector2(0, 40)
	UIThemeScript.style_button(set_close, "secondary")
	set_close.pressed.connect(func(): ui_clicked.emit(); _close_overlay())
	set_footer.add_child(set_close)

	# --- HELP / HOW TO PLAY PANEL ---
	help_panel = _make_centered_panel(500)
	var help_vbox := VBoxContainer.new()
	help_vbox.add_theme_constant_override("separation", 10)
	help_panel.add_child(help_vbox)

	var help_title := Label.new()
	help_title.text = "HOW TO PLAY"
	help_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_title.add_theme_font_size_override("font_size", 24)
	help_title.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	help_vbox.add_child(help_title)

	_help_scroll = ScrollContainer.new()
	_help_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_help_scroll.custom_minimum_size = Vector2(0, 340)
	help_vbox.add_child(_help_scroll)

	var help_inner := VBoxContainer.new()
	help_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_inner.add_theme_constant_override("separation", 8)
	_help_scroll.add_child(help_inner)

	help_inner.add_child(_make_section_label("Keyboard & Mouse"))
	help_inner.add_child(_make_keycap_row("W / Up", "Move forward along the mountain trail"))
	help_inner.add_child(_make_keycap_row("S / Down", "Move backward"))
	help_inner.add_child(_make_keycap_row("A / D / L / R", "Move left or right across the path"))
	help_inner.add_child(_make_keycap_row("SPACE", "Jump over gaps, rocks, and obstacles"))
	help_inner.add_child(_make_keycap_row("SHIFT + Move", "Sprint and climb stone stairs (Sidi)"))
	help_inner.add_child(_make_keycap_row("Mouse Drag", "Rotate third-person camera"))
	help_inner.add_child(_make_keycap_row("ESC", "Pause game and unlock cursor"))

	help_inner.add_child(_make_section_label("Mobile & Touch"))
	help_inner.add_child(_make_keycap_row("Left Joystick", "360 deg movement (drag anywhere on pad)"))
	help_inner.add_child(_make_keycap_row("JUMP Button", "Jump (or enable Auto Jump in Settings)"))
	help_inner.add_child(_make_keycap_row("RUN Button", "Hold to sprint up stone stairs"))
	help_inner.add_child(_make_keycap_row("Screen Drag", "Look around with the camera"))

	help_inner.add_child(_make_section_label("Expedition Goal"))
	var goal_lbl := Label.new()
	goal_lbl.text = "Reach the summit peak of each trail. Camps automatically save your checkpoint if you fall. Win levels to earn +2 Rudraksha beads and unlock Asian flags, 360 deg backpacks, boots, and gloves."
	goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_lbl.add_theme_font_size_override("font_size", 12)
	goal_lbl.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	help_inner.add_child(goal_lbl)

	var help_back := Button.new()
	help_back.text = "Back to Menu"
	help_back.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(help_back, "primary")
	help_back.pressed.connect(func(): ui_clicked.emit(); show_menu())
	help_vbox.add_child(help_back)

	# --- ABOUT / CREDITS PANEL ---
	about_panel = _make_centered_panel(470)
	var about_vbox := VBoxContainer.new()
	about_vbox.add_theme_constant_override("separation", 10)
	about_panel.add_child(about_vbox)

	var about_logo := TextureRect.new()
	about_logo.texture = _icon_mountain
	about_logo.custom_minimum_size = Vector2(52, 52)
	about_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	about_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	about_vbox.add_child(about_logo)

	var about_title := Label.new()
	about_title.text = "CREDITS & ABOUT"
	about_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_title.add_theme_font_size_override("font_size", 24)
	about_title.add_theme_color_override("font_color", UIThemeScript.TEXT_MAIN)
	about_vbox.add_child(about_title)

	_about_scroll = ScrollContainer.new()
	_about_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_about_scroll.custom_minimum_size = Vector2(0, 290)
	about_vbox.add_child(_about_scroll)

	var about_inner := VBoxContainer.new()
	about_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about_inner.add_theme_constant_override("separation", 10)
	_about_scroll.add_child(about_inner)

	var about_creator := Label.new()
	about_creator.text = "Created by Aashish (jay-sambhu)"
	about_creator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_creator.add_theme_font_size_override("font_size", 15)
	about_creator.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	about_inner.add_child(about_creator)

	var about_body := Label.new()
	about_body.text = (
		"Born in the heart of Nepal's Himalayas, Mountain Climber takes you across 8 iconic trekking chapters and 40 handcrafted stages - from Pokhara and Dharan to Lukla, Langtang, Jomsom, Manang, Dolpo, and Ilam.\n\n" +
		"Features include 48 Asian country flags, 360 deg expedition backpacks, the Rudraksha rarity store (Common, Rare, Mythic, Legendary), Nepali temples, Jholunge Pool bridges, 3D Khola rivers, seasonal Nepal Ritu weather, fellow AI climbers, and scalable graphics up to Ultra.\n\n" +
		"Built with Godot 4 (GL Compatibility) and 100% original procedural DSP audio for smooth play on desktop, mobile, and the web."
	)
	about_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about_body.add_theme_font_size_override("font_size", 13)
	about_body.add_theme_color_override("font_color", UIThemeScript.SECONDARY)
	about_inner.add_child(about_body)

	var about_back := Button.new()
	about_back.text = "Back to Menu"
	about_back.custom_minimum_size = Vector2(0, 42)
	UIThemeScript.style_button(about_back, "primary")
	about_back.pressed.connect(func(): ui_clicked.emit(); show_menu())
	about_vbox.add_child(about_back)

	# --- GLOBAL RANKING SIDEBAR (visible beside Main Menu on wide screens) ---
	ranking_panel = PanelContainer.new()
	ranking_panel.custom_minimum_size = Vector2(246, 0)
	ranking_panel.anchor_left = 1.0
	ranking_panel.anchor_right = 1.0
	ranking_panel.anchor_top = 0.5
	ranking_panel.anchor_bottom = 0.5
	ranking_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ranking_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	ranking_panel.offset_left = -264
	ranking_panel.offset_right = -18
	ranking_panel.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(Color(0.055, 0.082, 0.125, 0.82), UIThemeScript.BORDER_SUBTLE, 2, 12, 12, 0))
	add_child(ranking_panel)

	var r_vbox := VBoxContainer.new()
	r_vbox.add_theme_constant_override("separation", 6)
	ranking_panel.add_child(r_vbox)

	var r_title := Label.new()
	r_title.text = "GLOBAL RANKING"
	r_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_title.add_theme_font_size_override("font_size", 15)
	r_title.add_theme_color_override("font_color", UIThemeScript.PRIMARY)
	r_vbox.add_child(r_title)

	var r_sub := Label.new()
	r_sub.text = "Levels x100 + Rudraksha x10 + Speed"
	r_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_sub.add_theme_font_size_override("font_size", 10)
	r_sub.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	r_vbox.add_child(r_sub)

	ranking_list_vbox = VBoxContainer.new()
	ranking_list_vbox.add_theme_constant_override("separation", 5)
	r_vbox.add_child(ranking_list_vbox)

	_refresh_flag_ui()
	_refresh_bag_ui()
	_refresh_level_ui()
	_refresh_rudraksha_ui()


func _make_stat_box(parent: Control, label_txt: String, value_txt: String, value_col: Color) -> Label:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(UIThemeScript.BG_CARD_SUBTLE, UIThemeScript.BORDER_SUBTLE, 10, 10, 8, 2))
	parent.add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	box.add_child(vb)
	var l := Label.new()
	l.text = label_txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", UIThemeScript.TEXT_SECONDARY)
	vb.add_child(l)
	var v := Label.new()
	v.text = value_txt
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", 16)
	v.add_theme_color_override("font_color", value_col)
	vb.add_child(v)
	return v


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
	UIThemeScript.style_button(tab_flags_btn, "primary" if tab_name == "flags" else "secondary")
	UIThemeScript.style_button(tab_bags_btn, "primary" if tab_name == "bags" else "secondary")
	UIThemeScript.style_button(tab_boots_btn, "primary" if tab_name == "boots" else "secondary")
	UIThemeScript.style_button(tab_gloves_btn, "primary" if tab_name == "gloves" else "secondary")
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
		chapter_subtitle_label.text = "Chapter %d: %s  -  %s" % [selected_chapter, ch_info["city"], ch_info["region"]]
	for ch_num in chapter_buttons.keys():
		var cbtn: Button = chapter_buttons[ch_num]
		var cleared_in_ch: int = 0
		for s in range(1, 6):
			if chapters_lib.get_global_level(ch_num, s) < unlocked_level:
				cleared_in_ch += 1
		var c_info: Dictionary = chapters_lib.get_chapter_info(ch_num)
		cbtn.text = "%s (%d/5)" % [c_info["city"], cleared_in_ch]
		UIThemeScript.style_button(cbtn, "primary" if ch_num == selected_chapter else "secondary")
	for slot in range(1, 6):
		var btn: Button = level_buttons[slot]
		var g_num: int = chapters_lib.get_global_level(selected_chapter, slot)
		var cfg: Dictionary = chapters_lib.get_level_config(g_num)
		var unlocked: bool = g_num <= unlocked_level
		var diff_str: String = str(cfg["difficulty"])
		var diff_col: Color = UIThemeScript.get_difficulty_color(diff_str)
		var label_text: String = "L%d  %s to %s\n[%s]" % [slot, cfg["start_name"], cfg["end_name"], diff_str]
		if unlocked:
			btn.text = label_text
			btn.icon = _icon_play if g_num == selected_level else null
			btn.disabled = false
			UIThemeScript.style_button(btn, "primary" if g_num == selected_level else "secondary")
			if g_num != selected_level:
				btn.add_theme_color_override("font_color", diff_col)
		else:
			btn.text = "[LOCKED] L%d  %s to %s\n[%s]" % [slot, cfg["start_name"], cfg["end_name"], diff_str]
			btn.icon = null
			UIThemeScript.style_button(btn, "secondary")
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
		store_rudraksha_label.text = "Rudraksha: %d  (+2 per win)" % rudraksha
	if menu_rudraksha_label:
		menu_rudraksha_label.text = "Rudraksha: %d" % rudraksha
	if mobile_rudraksha_label:
		mobile_rudraksha_label.text = str(rudraksha)
	if hud_rudraksha_label:
		hud_rudraksha_label.text = str(rudraksha)


func _refresh_flag_ui() -> void:
	var flag_lib = load("res://scripts/flag_library.gd")
	var gear = load("res://scripts/gear_catalog.gd")
	var fname: String = str(flag_lib.FLAG_NAMES.get(selected_flag_id, "Nepal"))
	var tex: Texture2D = flag_lib.get_flag_texture(selected_flag_id)
	if menu_flag_preview:
		menu_flag_preview.texture = tex
		menu_flag_preview.tooltip_text = "Flag: %s" % fname
	if mobile_flag_preview:
		mobile_flag_preview.texture = tex
	if hud_flag_preview:
		hud_flag_preview.texture = tex
	if menu_flag_label:
		menu_flag_label.text = "Flag: %s" % fname
	for fid in store_buttons.keys():
		var btn: Button = store_buttons[fid]
		var label_name: String = str(flag_lib.FLAG_NAMES.get(fid, fid))
		if owned_flags.has(fid):
			btn.text = label_name
			if fid == selected_flag_id:
				btn.icon = _icon_check
				UIThemeScript.style_button(btn, "primary")
			else:
				btn.icon = null
				UIThemeScript.style_button(btn, "secondary")
		else:
			btn.icon = gear.get_rudraksha_icon()
			btn.text = "%s (%d)" % [label_name, gear.FLAG_PRICE]
			UIThemeScript.style_button(btn, "secondary")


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
				UIThemeScript.style_button(btn, "primary")
			else:
				btn.icon = null
				UIThemeScript.style_button(btn, "secondary")
		else:
			btn.icon = gear.get_rudraksha_icon()
			btn.text = "%s (%d)" % [label_name, gear.BAG_PRICE]
			UIThemeScript.style_button(btn, "secondary")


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
				UIThemeScript.style_button(btn, "primary")
			else:
				btn.icon = null
				UIThemeScript.style_button(btn, "secondary")
				btn.add_theme_color_override("font_color", r_col)
		else:
			btn.icon = gear.get_rudraksha_icon()
			btn.text = "%s [%s] (%d)" % [info["name"], r_label, int(info["price"])]
			UIThemeScript.style_button(btn, "secondary")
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
				UIThemeScript.style_button(btn, "primary")
			else:
				btn.icon = null
				UIThemeScript.style_button(btn, "secondary")
				btn.add_theme_color_override("font_color", r_col)
		else:
			btn.icon = gear.get_rudraksha_icon()
			btn.text = "%s [%s] (%d)" % [info["name"], r_label, int(info["price"])]
			UIThemeScript.style_button(btn, "secondary")
			btn.add_theme_color_override("font_color", r_col)


func _on_level_picked(level_num: int) -> void:
	selected_level = level_num
	_save_profile()
	_refresh_level_ui()
	play_level_pressed.emit(level_num)


func _try_buy(owned_list: Array, item_id: String, price: int, label_name: String) -> bool:
	if owned_list.has(item_id):
		return true
	if rudraksha < price:
		show_toast("Need %d Rudraksha! Win a level for +2." % price, UIThemeScript.DANGER, 2.0)
		return false
	rudraksha -= price
	owned_list.append(item_id)
	_save_profile()
	_refresh_rudraksha_ui()
	show_toast("Unlocked %s!" % label_name, UIThemeScript.PRIMARY, 1.8)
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
	dim_backdrop.visible = false
	dim_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_ambient_layer.visible = false
	login_panel.visible = false
	menu_panel.visible = false
	if mobile_menu_root:
		mobile_menu_root.visible = false
	if mobile_rank_panel:
		mobile_rank_panel.visible = false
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


func _on_music_slider_changed(val: float) -> void:
	music_volume = val
	settings_music_label.text = "Ambience (Wind) Volume: %d%%" % int(round(music_volume * 100.0))
	_save_profile()
	music_volume_changed.emit(music_volume)


func _on_sfx_slider_changed(val: float) -> void:
	sfx_volume = val
	settings_sfx_label.text = "SFX Volume: %d%%" % int(round(sfx_volume * 100.0))
	_save_profile()
	sfx_volume_changed.emit(sfx_volume)


func _on_sens_slider_changed(val: float) -> void:
	mouse_sens = val
	settings_sens_label.text = "Mouse Sensitivity: %.1f" % (mouse_sens * 1000.0)
	_save_profile()
	sensitivity_changed.emit(mouse_sens)


func _on_toggle_fullscreen() -> void:
	var mode: int = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		settings_fullscreen_btn.text = "Fullscreen"
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		settings_fullscreen_btn.text = "Windowed"


func _on_toggle_reduced_motion() -> void:
	reduced_motion = not reduced_motion
	settings_motion_btn.text = "Motion: Reduced" if reduced_motion else "Motion: Full"
	_save_profile()


func _on_reset_settings() -> void:
	mouse_sens = 0.003
	music_volume = 0.75
	sfx_volume = 1.0
	quality_mode = "auto"
	auto_jump_enabled = false
	reduced_motion = false
	settings_sens_slider.value = mouse_sens
	settings_music_slider.value = music_volume
	settings_sfx_slider.value = sfx_volume
	for qk in _quality_seg_btns.keys():
		UIThemeScript.style_button(_quality_seg_btns[qk], "seg_on" if qk == quality_mode else "seg_off")
	if settings_quality_btn:
		settings_quality_btn.text = "Quality: Auto"
	settings_auto_jump_btn.text = "Auto Jump: OFF"
	settings_motion_btn.text = "Motion: Full"
	sensitivity_changed.emit(mouse_sens)
	music_volume_changed.emit(music_volume)
	sfx_volume_changed.emit(sfx_volume)
	quality_mode_changed.emit(quality_mode)
	auto_jump_changed.emit(auto_jump_enabled)
	_save_profile()
	show_toast("Settings reset to defaults", UIThemeScript.SECONDARY, 1.8)


func _build_touch_controls() -> void:
	touch_controls_root = Control.new()
	touch_controls_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_controls_root.visible = touch_enabled
	hud_root.add_child(touch_controls_root)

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
	base.texture = UIThemeScript.create_circle_tex(148, Color(0.063, 0.094, 0.125, 0.54), Color(UIThemeScript.PRIMARY.r, UIThemeScript.PRIMARY.g, UIThemeScript.PRIMARY.b, 0.72), 4.0)
	base.custom_minimum_size = Vector2(148, 148)
	base.size = Vector2(148, 148)
	base.position = Vector2(3, 3)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_area.add_child(base)

	joystick_knob = TextureRect.new()
	joystick_knob.texture = UIThemeScript.create_circle_tex(62, Color(UIThemeScript.PRIMARY.r, UIThemeScript.PRIMARY.g, UIThemeScript.PRIMARY.b, 0.88), Color(1.0, 1.0, 1.0, 0.92), 3.0)
	joystick_knob.custom_minimum_size = Vector2(62, 62)
	joystick_knob.size = Vector2(62, 62)
	joystick_knob.position = Vector2(46, 46)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_area.add_child(joystick_knob)

	var run_btn := Button.new()
	run_btn.text = "RUN"
	run_btn.focus_mode = Control.FOCUS_NONE
	run_btn.anchor_left = 1.0
	run_btn.anchor_right = 1.0
	run_btn.anchor_top = 1.0
	run_btn.anchor_bottom = 1.0
	run_btn.offset_left = -180
	run_btn.offset_right = -104
	run_btn.offset_top = -86
	run_btn.offset_bottom = -24
	run_btn.modulate = Color(1, 1, 1, 0.88)
	UIThemeScript.style_button(run_btn, "secondary")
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
	jump_btn.offset_left = -92
	jump_btn.offset_right = -18
	jump_btn.offset_top = -120
	jump_btn.offset_bottom = -24
	jump_btn.modulate = Color(1, 1, 1, 0.94)
	UIThemeScript.style_button(jump_btn, "primary")
	jump_btn.pressed.connect(func(): touch_jump_pressed.emit())
	touch_controls_root.add_child(jump_btn)


func _update_joystick_pos(local_pos: Vector2) -> void:
	var center := Vector2(77, 77)
	var delta: Vector2 = local_pos - center
	if delta.length() > joystick_radius:
		delta = delta.normalized() * joystick_radius
	joystick_knob.position = center + delta - Vector2(31, 31)
	var norm: Vector2 = delta / joystick_radius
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
	_save_profile()


func _on_toggle_auto_jump() -> void:
	auto_jump_enabled = not auto_jump_enabled
	if settings_auto_jump_btn:
		settings_auto_jump_btn.text = "Auto Jump: ON" if auto_jump_enabled else "Auto Jump: OFF"
	_save_profile()
	auto_jump_changed.emit(auto_jump_enabled)


func _on_set_quality(mode: String) -> void:
	quality_mode = mode
	for qk in _quality_seg_btns.keys():
		UIThemeScript.style_button(_quality_seg_btns[qk], "seg_on" if qk == quality_mode else "seg_off")
	if settings_quality_btn:
		settings_quality_btn.text = "Quality: %s" % quality_mode.capitalize()
	_save_profile()
	quality_mode_changed.emit(quality_mode)


func _on_cycle_quality() -> void:
	var modes: Array[String] = ["auto", "low", "med", "high", "ultra"]
	var idx: int = modes.find(quality_mode)
	_on_set_quality(modes[(idx + 1) % modes.size()])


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
	for p in [login_panel, menu_panel, mobile_menu_root, mobile_rank_panel, level_panel, store_panel, settings_panel, help_panel, about_panel, pause_panel, finish_panel]:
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


func show_settings() -> void:
	if hud_root.visible:
		_previous_screen = "hud"
	elif pause_panel.visible:
		_previous_screen = "pause"
	elif level_panel.visible:
		_previous_screen = "levels"
	elif help_panel.visible:
		_previous_screen = "help"
	elif about_panel.visible:
		_previous_screen = "about"
	elif finish_panel.visible:
		_previous_screen = "finish"
	else:
		_previous_screen = "menu"
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.65)
	settings_name_input.text = player_name
	settings_sens_slider.value = mouse_sens
	settings_sens_label.text = "Mouse Sensitivity: %.1f" % (mouse_sens * 1000.0)
	settings_music_slider.value = music_volume
	settings_music_label.text = "Ambience (Wind): %d%%" % int(round(music_volume * 100.0))
	settings_sfx_slider.value = sfx_volume
	settings_sfx_label.text = "SFX Volume: %d%%" % int(round(sfx_volume * 100.0))
	var flag_lib = load("res://scripts/flag_library.gd")
	settings_stats_label.text = "Progress: %d/40  |  Flag: %s  |  Bag: %s" % [
		unlocked_level,
		flag_lib.FLAG_NAMES.get(selected_flag_id, "Nepal"),
		flag_lib.FLAG_NAMES.get(selected_bag_id, "Nepal"),
	]
	settings_panel.visible = true
	UIThemeScript.animate_panel_in(settings_panel, self, reduced_motion)
	call_deferred("_focus_first", settings_panel)


func _close_overlay() -> void:
	match _previous_screen:
		"hud":
			show_hud(selected_level)
		"pause":
			show_pause()
		"levels":
			show_levels()
		"help":
			show_help()
		"about":
			show_about()
		"finish":
			_hide_all()
			finish_panel.visible = true
		_:
			show_menu()


func _on_save_settings_profile() -> void:
	var typed: String = settings_name_input.text.strip_edges()
	if typed.is_empty():
		typed = "Climber"
	player_name = typed
	_save_profile()
	login_changed.emit(player_name)
	var flag_lib = load("res://scripts/flag_library.gd")
	settings_stats_label.text = "Saved! Progress: %d/40  |  Flag: %s  |  Bag: %s" % [
		unlocked_level,
		flag_lib.FLAG_NAMES.get(selected_flag_id, "Nepal"),
		flag_lib.FLAG_NAMES.get(selected_bag_id, "Nepal"),
	]
	show_toast("Profile saved: %s" % player_name, UIThemeScript.PRIMARY, 1.8)


func show_help() -> void:
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.56)
	help_panel.visible = true
	UIThemeScript.animate_panel_in(help_panel, self, reduced_motion)
	call_deferred("_focus_first", help_panel)


func show_about() -> void:
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.56)
	about_panel.visible = true
	UIThemeScript.animate_panel_in(about_panel, self, reduced_motion)
	call_deferred("_focus_first", about_panel)


func show_login() -> void:
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.45)
	_ambient_layer.visible = true
	name_input.text = player_name if player_name != "Guest" else ""
	login_panel.visible = true
	UIThemeScript.animate_panel_in(login_panel, self, reduced_motion)
	call_deferred("_focus_first", login_panel)


func show_mobile_ranking() -> void:
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.62)
	_refresh_ranking_ui()
	if mobile_rank_panel:
		mobile_rank_panel.visible = true
		UIThemeScript.animate_panel_in(mobile_rank_panel, self, reduced_motion)
		call_deferred("_focus_first", mobile_rank_panel)


func show_menu() -> void:
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.18)
	dim_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ambient_layer.visible = true
	_refresh_rudraksha_ui()
	_refresh_flag_ui()
	_refresh_bag_ui()
	_refresh_level_ui()
	var play_txt: String = "PLAY TUTORIAL"
	if selected_level != 0:
		var chapters_lib = load("res://scripts/chapters_data.gd")
		var cfg: Dictionary = chapters_lib.get_level_config(selected_level)
		var verb: String = "CONTINUE" if unlocked_level > 1 else "PLAY"
		play_txt = "%s %s  L%d" % [verb, str(cfg["chapter_city"]).to_upper(), int(cfg["level_in_chapter"])]
	if menu_play_btn:
		menu_play_btn.text = play_txt
	if mobile_play_btn:
		mobile_play_btn.text = play_txt
	welcome_label.text = player_name
	if mobile_name_label:
		mobile_name_label.text = player_name
	if best_time > 0.0:
		best_label.text = "Best Time: %s" % _format_time(best_time)
	else:
		best_label.text = "Best Time: --:--"
	if _menu_progress_label:
		_menu_progress_label.text = "Progress %d/40" % unlocked_level
	if _menu_progress_bar:
		_menu_progress_bar.value = float(unlocked_level)
	_refresh_ranking_ui()
	var is_mobile: bool = _is_mobile_layout()
	menu_panel.visible = not is_mobile
	if mobile_menu_root:
		mobile_menu_root.visible = is_mobile
	if ranking_panel:
		var vp_w: float = get_viewport().get_visible_rect().size.x
		ranking_panel.visible = (not is_mobile) and vp_w >= 900.0
	if settings_gear_btn:
		settings_gear_btn.visible = true
	if is_mobile:
		if mobile_play_btn:
			mobile_play_btn.call_deferred("grab_focus")
	else:
		UIThemeScript.animate_panel_in(menu_panel, self, reduced_motion)
		if menu_play_btn:
			menu_play_btn.call_deferred("grab_focus")


func _refresh_ranking_ui() -> void:
	for container in [ranking_list_vbox, mobile_rank_list_vbox]:
		if container == null:
			continue
		for ch in container.get_children():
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
		if ranking_list_vbox:
			ranking_list_vbox.add_child(_make_rank_row(e, flag_lib))
		if mobile_rank_list_vbox:
			mobile_rank_list_vbox.add_child(_make_rank_row(e, flag_lib))
	if not has_player_in_top:
		for e in rows:
			if bool(e["is_player"]):
				if ranking_list_vbox:
					ranking_list_vbox.add_child(HSeparator.new())
					ranking_list_vbox.add_child(_make_rank_row(e, flag_lib))
				if mobile_rank_list_vbox:
					mobile_rank_list_vbox.add_child(HSeparator.new())
					mobile_rank_list_vbox.add_child(_make_rank_row(e, flag_lib))
				break


func _make_rank_row(entry: Dictionary, flag_lib) -> Control:
	var is_p: bool = bool(entry["is_player"])
	var card := PanelContainer.new()
	var row_bg: Color = Color(0.961, 0.710, 0.267, 0.14) if is_p else Color(0.145, 0.208, 0.255, 0.55)
	var row_border: Color = UIThemeScript.PRIMARY if is_p else Color(1.0, 1.0, 1.0, 0.08)
	card.add_theme_stylebox_override("panel", UIThemeScript.make_card_style(row_bg, row_border, 8, 8, 5, 0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)
	var r_lbl := Label.new()
	r_lbl.text = "#%d" % int(entry["rank"])
	r_lbl.custom_minimum_size = Vector2(28, 0)
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r_lbl.add_theme_font_size_override("font_size", 12)
	r_lbl.add_theme_color_override("font_color", UIThemeScript.PRIMARY if is_p else UIThemeScript.TEXT_SECONDARY)
	row.add_child(r_lbl)
	var f_tex := TextureRect.new()
	f_tex.texture = flag_lib.get_flag_texture(str(entry["flag_id"]))
	f_tex.custom_minimum_size = Vector2(22, 15)
	f_tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(f_tex)
	var n_lbl := Label.new()
	n_lbl.text = str(entry["name"])
	n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n_lbl.clip_text = true
	n_lbl.add_theme_font_size_override("font_size", 12)
	n_lbl.add_theme_color_override("font_color", UIThemeScript.PRIMARY if is_p else UIThemeScript.TEXT_MAIN)
	row.add_child(n_lbl)
	var s_lbl := Label.new()
	s_lbl.text = str(int(entry["score"]))
	s_lbl.custom_minimum_size = Vector2(44, 0)
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s_lbl.add_theme_font_size_override("font_size", 12)
	s_lbl.add_theme_color_override("font_color", UIThemeScript.PRIMARY if is_p else UIThemeScript.SECONDARY)
	row.add_child(s_lbl)
	return card


func show_levels() -> void:
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.56)
	_refresh_level_ui()
	level_panel.visible = true
	UIThemeScript.animate_panel_in(level_panel, self, reduced_motion)
	call_deferred("_focus_first", level_panel)


func show_store(tab_name: String = "flags") -> void:
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = Color(0.063, 0.094, 0.125, 0.56)
	_refresh_flag_ui()
	_refresh_bag_ui()
	_switch_store_tab(tab_name)
	store_panel.visible = true
	UIThemeScript.animate_panel_in(store_panel, self, reduced_motion)
	call_deferred("_focus_first", store_panel)


func show_hud(level_num: int) -> void:
	_hide_all()
	hud_name_label.text = player_name
	if level_num == 0:
		hud_level_label.text = "Tutorial"
	else:
		var chapters_lib = load("res://scripts/chapters_data.gd")
		var cfg: Dictionary = chapters_lib.get_level_config(level_num)
		hud_level_label.text = "%s L%d/5" % [cfg["chapter_city"], int(cfg["level_in_chapter"])]
	_refresh_rudraksha_ui()
	hud_root.visible = true


func show_pause() -> void:
	_hide_all()
	dim_backdrop.visible = true
	dim_backdrop.color = UIThemeScript.BG_DIM
	pause_panel.visible = true
	UIThemeScript.animate_panel_in(pause_panel, self, reduced_motion)
	call_deferred("_focus_first", pause_panel)


func show_finish(level_num: int, end_name: String, run_time: float) -> void:
	_hide_all()
	finish_stat_time.text = _format_time(run_time)
	finish_stat_reward.text = "+2"
	if level_num == 0:
		finish_title_label.text = "TUTORIAL COMPLETE!"
		finish_sub_label.text = "You mastered all controls! Ready for Pokhara L1."
		finish_stat_best.text = "Ready"
		finish_next_btn.text = "Start Pokhara"
		finish_next_btn.visible = true
		finish_panel.visible = true
		if settings_gear_btn:
			settings_gear_btn.visible = true
		UIThemeScript.animate_panel_in(finish_panel, self, reduced_motion)
		call_deferred("_focus_first", finish_panel)
		return

	unlock_next_level(level_num)
	var chapters_lib = load("res://scripts/chapters_data.gd")
	var cfg: Dictionary = chapters_lib.get_level_config(level_num)
	var ch_num: int = int(cfg["chapter_num"])
	var lv_in_ch: int = int(cfg["level_in_chapter"])
	var is_new_best: bool = (best_time <= 0.0) or (run_time < best_time)
	if is_new_best and level_num >= 1:
		best_time = run_time
		_save_profile()
	finish_stat_best.text = _format_time(best_time) if best_time > 0.0 else ("%d/40" % (unlocked_level - 1))
	finish_next_btn.text = "Next Level"

	if level_num >= 40:
		finish_title_label.text = "GRAND SUMMIT!"
		finish_sub_label.text = "All 8 Nepal Chapters conquered by %s!" % player_name
		finish_next_btn.visible = false
	elif lv_in_ch == 5:
		var next_ch: Dictionary = chapters_lib.get_chapter_info(ch_num + 1)
		finish_title_label.text = "CHAPTER %d COMPLETE!" % ch_num
		finish_sub_label.text = "Reached %s! Next chapter: %s." % [end_name, next_ch["city"]]
		finish_next_btn.text = "Chapter %d" % (ch_num + 1)
		finish_next_btn.visible = true
	else:
		finish_title_label.text = "%s L%d COMPLETE!" % [str(cfg["chapter_city"]).to_upper(), lv_in_ch]
		finish_sub_label.text = "Reached %s! Next peak unlocked." % end_name
		finish_next_btn.visible = true

	finish_panel.visible = true
	if settings_gear_btn:
		settings_gear_btn.visible = true
	UIThemeScript.animate_panel_in(finish_panel, self, reduced_motion)
	call_deferred("_focus_first", finish_panel)


func update_hud(camp_name: String, run_time: float) -> void:
	hud_cp_label.text = camp_name
	hud_timer_label.text = _format_time(run_time)


func show_toast(msg: String, color: Color = UIThemeScript.SUCCESS, duration: float = 2.2) -> void:
	if toast_label == null or toast_pill == null:
		return
	toast_label.text = msg
	toast_label.add_theme_color_override("font_color", color)
	toast_pill.visible = true
	toast_timer = duration
