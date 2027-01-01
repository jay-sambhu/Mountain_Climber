class_name UITheme
extends RefCounted

# Mountain Climber UI/UX Refinement V2 Design System
# Palette:
#   Background panel:  #17232C
#   Secondary panel:   #253541
#   Primary accent:    #F5B544
#   Secondary accent:  #6EC8A5
#   Primary text:      #F4F6F8
#   Secondary text:    #AAB8C3
#   Borders:           rgba(255, 255, 255, 0.12)

const BG_DARK: Color = Color(0.067, 0.102, 0.129, 1.0)          # Deep alpine base
const BG_DIM: Color = Color(0.067, 0.102, 0.129, 0.62)           # Dimmed overlay
const BG_PANEL: Color = Color(0.090, 0.137, 0.173, 0.90)         # #17232C
const BG_SECONDARY: Color = Color(0.145, 0.208, 0.255, 0.92)     # #253541
const BG_CARD_SUBTLE: Color = Color(0.145, 0.208, 0.255, 0.92)   # #253541 inset surface
const PANEL_BG: Color = Color(0.090, 0.137, 0.173, 0.90)         # #17232C translucent
const PANEL_BG_HUD: Color = Color(0.090, 0.137, 0.173, 0.82)     # Translucent HUD pill
const PANEL_BG_SOLID: Color = Color(0.090, 0.137, 0.173, 0.97)
const PRIMARY: Color = Color(0.961, 0.710, 0.267, 1.0)           # #F5B544
const PRIMARY_DARK: Color = Color(0.757, 0.525, 0.129, 1.0)
const PRIMARY_LIGHT: Color = Color(0.980, 0.776, 0.396, 1.0)
const SECONDARY: Color = Color(0.863, 0.902, 0.925, 1.0)         # Soft alpine light
const SECONDARY_ACCENT: Color = Color(0.431, 0.784, 0.647, 1.0)  # #6EC8A5
const SUCCESS: Color = Color(0.431, 0.784, 0.647, 1.0)           # #6EC8A5
const DANGER: Color = Color(0.878, 0.380, 0.345, 1.0)            # Muted expedition red
const TEXT_MAIN: Color = Color(0.957, 0.965, 0.973, 1.0)         # #F4F6F8
const TEXT_SECONDARY: Color = Color(0.667, 0.722, 0.765, 1.0)    # #AAB8C3
const DARK_TEXT: Color = Color(0.090, 0.137, 0.173, 1.0)         # #17232C ink on primary buttons
const BORDER_SUBTLE: Color = Color(1.0, 1.0, 1.0, 0.12)          # rgba(255,255,255,0.12)
const BORDER_ACTIVE: Color = Color(0.961, 0.710, 0.267, 0.60)
const MASTER_PURPLE: Color = Color(0.74, 0.50, 0.96, 1.0)

const RADIUS_CARD: int = 12
const RADIUS_BTN: int = 8
const RADIUS_PILL: int = 10


static func make_card_style(
	bg: Color = PANEL_BG,
	border: Color = BORDER_SUBTLE,
	radius: int = RADIUS_CARD,
	pad_h: int = 24,
	pad_v: int = 20,
	shadow_size: int = 10
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	sb.shadow_size = shadow_size
	sb.shadow_offset = Vector2(0, 6 if shadow_size >= 10 else 2)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func make_pill_style(tint: Color, fill_alpha: float = 0.16, border_alpha: float = 0.50) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r, tint.g, tint.b, fill_alpha)
	sb.border_color = Color(tint.r, tint.g, tint.b, border_alpha)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = RADIUS_PILL
	sb.corner_radius_top_right = RADIUS_PILL
	sb.corner_radius_bottom_left = RADIUS_PILL
	sb.corner_radius_bottom_right = RADIUS_PILL
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func make_input_style(focused: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG_SECONDARY
	sb.border_color = PRIMARY if focused else BORDER_SUBTLE
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 2 if focused else 1
	sb.corner_radius_top_left = RADIUS_BTN
	sb.corner_radius_top_right = RADIUS_BTN
	sb.corner_radius_bottom_left = RADIUS_BTN
	sb.corner_radius_bottom_right = RADIUS_BTN
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func style_line_edit(le: LineEdit) -> void:
	le.add_theme_stylebox_override("normal", make_input_style(false))
	le.add_theme_stylebox_override("focus", make_input_style(true))
	le.add_theme_color_override("font_color", TEXT_MAIN)
	le.add_theme_color_override("font_placeholder_color", TEXT_SECONDARY)
	le.add_theme_color_override("caret_color", PRIMARY)


static func style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = BG_SECONDARY
	track.border_color = BORDER_SUBTLE
	track.border_width_left = 1
	track.border_width_right = 1
	track.border_width_top = 1
	track.border_width_bottom = 1
	track.corner_radius_top_left = 4
	track.corner_radius_top_right = 4
	track.corner_radius_bottom_left = 4
	track.corner_radius_bottom_right = 4
	track.content_margin_top = 4
	track.content_margin_bottom = 4

	var fill := StyleBoxFlat.new()
	fill.bg_color = PRIMARY
	fill.corner_radius_top_left = 4
	fill.corner_radius_top_right = 4
	fill.corner_radius_bottom_left = 4
	fill.corner_radius_bottom_right = 4
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4

	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)


static func style_progress_bar(bar: ProgressBar) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = BG_SECONDARY
	track.border_color = BORDER_SUBTLE
	track.border_width_left = 1
	track.border_width_right = 1
	track.border_width_top = 1
	track.border_width_bottom = 1
	track.corner_radius_top_left = RADIUS_PILL
	track.corner_radius_top_right = RADIUS_PILL
	track.corner_radius_bottom_left = RADIUS_PILL
	track.corner_radius_bottom_right = RADIUS_PILL

	var fill := StyleBoxFlat.new()
	fill.bg_color = SECONDARY_ACCENT
	fill.corner_radius_top_left = RADIUS_PILL
	fill.corner_radius_top_right = RADIUS_PILL
	fill.corner_radius_bottom_left = RADIUS_PILL
	fill.corner_radius_bottom_right = RADIUS_PILL

	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)


static func style_button(btn: Button, variant: String = "secondary") -> void:
	var normal := StyleBoxFlat.new()
	normal.corner_radius_top_left = RADIUS_BTN
	normal.corner_radius_top_right = RADIUS_BTN
	normal.corner_radius_bottom_left = RADIUS_BTN
	normal.corner_radius_bottom_right = RADIUS_BTN
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7

	var hover := normal.duplicate() as StyleBoxFlat
	var pressed := normal.duplicate() as StyleBoxFlat

	if variant == "primary":
		normal.bg_color = PRIMARY
		normal.border_color = PRIMARY_DARK
		normal.border_width_bottom = 2
		normal.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
		normal.shadow_size = 4
		normal.shadow_offset = Vector2(0, 2)

		hover.bg_color = PRIMARY_LIGHT
		hover.border_color = PRIMARY_DARK
		hover.border_width_bottom = 2
		hover.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
		hover.shadow_size = 5
		hover.shadow_offset = Vector2(0, 2)

		pressed.bg_color = PRIMARY.darkened(0.08)
		pressed.border_color = PRIMARY_DARK.darkened(0.10)
		pressed.border_width_bottom = 1
		pressed.content_margin_top = 8
		pressed.content_margin_bottom = 6

		btn.add_theme_color_override("font_color", DARK_TEXT)
		btn.add_theme_color_override("font_hover_color", DARK_TEXT)
		btn.add_theme_color_override("font_focus_color", DARK_TEXT)
		btn.add_theme_color_override("font_pressed_color", DARK_TEXT)
	elif variant == "danger":
		normal.bg_color = Color(DANGER.r, DANGER.g, DANGER.b, 0.16)
		normal.border_color = Color(DANGER.r, DANGER.g, DANGER.b, 0.48)
		normal.border_width_left = 1
		normal.border_width_right = 1
		normal.border_width_top = 1
		normal.border_width_bottom = 1

		hover.bg_color = Color(DANGER.r, DANGER.g, DANGER.b, 0.28)
		hover.border_color = DANGER
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 1

		pressed.bg_color = DANGER.darkened(0.18)
		pressed.border_color = DANGER
		pressed.border_width_left = 1
		pressed.border_width_right = 1
		pressed.border_width_top = 1
		pressed.border_width_bottom = 1

		btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.85))
		btn.add_theme_color_override("font_hover_color", TEXT_MAIN)
		btn.add_theme_color_override("font_focus_color", TEXT_MAIN)
		btn.add_theme_color_override("font_pressed_color", TEXT_MAIN)
	elif variant == "success":
		normal.bg_color = Color(SUCCESS.r, SUCCESS.g, SUCCESS.b, 0.16)
		normal.border_color = Color(SUCCESS.r, SUCCESS.g, SUCCESS.b, 0.48)
		normal.border_width_left = 1
		normal.border_width_right = 1
		normal.border_width_top = 1
		normal.border_width_bottom = 1

		hover.bg_color = Color(SUCCESS.r, SUCCESS.g, SUCCESS.b, 0.28)
		hover.border_color = SUCCESS
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 1

		pressed.bg_color = SUCCESS.darkened(0.18)
		pressed.border_color = SUCCESS
		pressed.border_width_left = 1
		pressed.border_width_right = 1
		pressed.border_width_top = 1
		pressed.border_width_bottom = 1

		btn.add_theme_color_override("font_color", TEXT_MAIN)
		btn.add_theme_color_override("font_hover_color", TEXT_MAIN)
		btn.add_theme_color_override("font_focus_color", TEXT_MAIN)
		btn.add_theme_color_override("font_pressed_color", TEXT_MAIN)
	elif variant == "ghost":
		normal.bg_color = Color(BG_PANEL.r, BG_PANEL.g, BG_PANEL.b, 0.56)
		normal.border_color = BORDER_SUBTLE
		normal.border_width_left = 1
		normal.border_width_right = 1
		normal.border_width_top = 1
		normal.border_width_bottom = 1

		hover.bg_color = BG_SECONDARY
		hover.border_color = BORDER_ACTIVE
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 1

		pressed.bg_color = BG_DARK
		pressed.border_color = PRIMARY
		pressed.border_width_left = 1
		pressed.border_width_right = 1
		pressed.border_width_top = 1
		pressed.border_width_bottom = 1

		btn.add_theme_color_override("font_color", TEXT_MAIN)
		btn.add_theme_color_override("font_hover_color", TEXT_MAIN)
		btn.add_theme_color_override("font_focus_color", TEXT_MAIN)
		btn.add_theme_color_override("font_pressed_color", PRIMARY)
	else:
		normal.bg_color = BG_SECONDARY
		normal.border_color = BORDER_SUBTLE
		normal.border_width_left = 1
		normal.border_width_right = 1
		normal.border_width_top = 1
		normal.border_width_bottom = 2

		hover.bg_color = Color(0.184, 0.259, 0.314, 0.96)
		hover.border_color = BORDER_ACTIVE
		hover.border_width_left = 1
		hover.border_width_right = 1
		hover.border_width_top = 1
		hover.border_width_bottom = 2

		pressed.bg_color = BG_PANEL
		pressed.border_color = PRIMARY
		pressed.border_width_left = 1
		pressed.border_width_right = 1
		pressed.border_width_top = 1
		pressed.border_width_bottom = 1
		pressed.content_margin_top = 8
		pressed.content_margin_bottom = 6

		btn.add_theme_color_override("font_color", TEXT_MAIN)
		btn.add_theme_color_override("font_hover_color", TEXT_MAIN)
		btn.add_theme_color_override("font_focus_color", TEXT_MAIN)
		btn.add_theme_color_override("font_pressed_color", PRIMARY)

	var disabled_sb := StyleBoxFlat.new()
	disabled_sb.bg_color = Color(0.090, 0.137, 0.173, 0.58)
	disabled_sb.border_color = Color(1.0, 1.0, 1.0, 0.08)
	disabled_sb.border_width_left = 1
	disabled_sb.border_width_right = 1
	disabled_sb.border_width_top = 1
	disabled_sb.border_width_bottom = 1
	disabled_sb.corner_radius_top_left = RADIUS_BTN
	disabled_sb.corner_radius_top_right = RADIUS_BTN
	disabled_sb.corner_radius_bottom_left = RADIUS_BTN
	disabled_sb.corner_radius_bottom_right = RADIUS_BTN
	disabled_sb.content_margin_left = 14
	disabled_sb.content_margin_right = 14
	disabled_sb.content_margin_top = 7
	disabled_sb.content_margin_bottom = 7

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_color_override("font_disabled_color", Color(0.667, 0.722, 0.765, 0.45))


static func get_difficulty_color(diff_name: String) -> Color:
	match diff_name:
		"Learn":
			return SECONDARY
		"Easy":
			return SUCCESS
		"Easy-Med":
			return Color(0.55, 0.84, 0.36)
		"Medium":
			return PRIMARY
		"Hard":
			return DANGER
		"Master":
			return MASTER_PURPLE
		_:
			return TEXT_SECONDARY


static func animate_panel_in(panel: Control, host: Node, reduced_motion: bool) -> void:
	if panel == null:
		return
	panel.modulate.a = 1.0
	if reduced_motion or not host.is_inside_tree():
		panel.scale = Vector2.ONE
		return
	# Keep alpha at 1.0 so panels never render blank/invisible on WebGL exports
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.98, 0.98)
	var tw := host.create_tween()
	tw.set_ease(Tween.EASE_OUT)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.14)


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var denom: float = ab.length_squared()
	if denom <= 0.0001:
		return p.distance_to(a)
	var t: float = clamp((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func create_mountain_emblem(size: int = 64) -> ImageTexture:
	# Crisp procedural low-poly mountain peak emblem with expedition orange sun!
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fsize: float = float(size)
	var sun_c := Vector2(fsize * 0.50, fsize * 0.34)
	var sun_r: float = fsize * 0.22
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y))
			var col := Color(0, 0, 0, 0)
			# Expedition orange sun disc behind peaks
			var d_sun: float = p.distance_to(sun_c)
			if d_sun <= sun_r + 0.6:
				var sa: float = clamp(sun_r - d_sun + 0.6, 0.0, 1.0)
				col = Color(PRIMARY.r, PRIMARY.g, PRIMARY.b, sa)

			# Right secondary peak (darker slate)
			var rx0: float = fsize * 0.42
			var rx1: float = fsize * 0.94
			var r_peak_x: float = fsize * 0.68
			var r_peak_y: float = fsize * 0.36
			var r_base_y: float = fsize * 0.86
			if p.y >= r_peak_y and p.y <= r_base_y:
				var t: float = (p.y - r_peak_y) / (r_base_y - r_peak_y)
				var lx: float = lerp(r_peak_x, rx0, t)
				var rx: float = lerp(r_peak_x, rx1, t)
				if p.x >= lx and p.x <= rx:
					var shade := BG_SECONDARY.lightened(0.28) if p.x < r_peak_x else BG_SECONDARY
					if t < 0.28:
						shade = TEXT_MAIN if p.x < r_peak_x else TEXT_SECONDARY.lightened(0.16)
					col = shade

			# Main Everest hero peak (center-left)
			var mx0: float = fsize * 0.06
			var mx1: float = fsize * 0.78
			var m_peak_x: float = fsize * 0.41
			var m_peak_y: float = fsize * 0.16
			var m_base_y: float = fsize * 0.86
			if p.y >= m_peak_y and p.y <= m_base_y:
				var t2: float = (p.y - m_peak_y) / (m_base_y - m_peak_y)
				var lx2: float = lerp(m_peak_x, mx0, t2)
				var rx2: float = lerp(m_peak_x, mx1, t2)
				if p.x >= lx2 and p.x <= rx2:
					var shade2 := BG_SECONDARY.lightened(0.16) if p.x < m_peak_x else BG_PANEL
					if t2 < 0.30 + sin(p.x * 0.35) * 0.04:
						shade2 = TEXT_MAIN if p.x < m_peak_x else TEXT_SECONDARY.lightened(0.10)
					col = shade2

			# Primary accent horizon ridge
			if p.y >= fsize * 0.84 and p.y <= fsize * 0.89 and p.x >= fsize * 0.08 and p.x <= fsize * 0.92:
				col = PRIMARY

			if col.a > 0.01:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func create_gear_icon(size: int = 48) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(float(size - 1) * 0.5, float(size - 1) * 0.5)
	var fg := TEXT_MAIN
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y)) - c
			var r: float = p.length()
			var ang: float = atan2(p.y, p.x)
			var tooth: float = clamp((cos(ang * 8.0) - 0.15) * 2.2, 0.0, 1.0)
			var outer_r: float = float(size) * 0.325 + tooth * float(size) * 0.10
			var inner_r: float = float(size) * 0.155
			var alpha: float = clamp(outer_r - r + 0.5, 0.0, 1.0) * clamp(r - inner_r + 0.5, 0.0, 1.0)
			if alpha > 0.004:
				img.set_pixel(x, y, Color(fg.r, fg.g, fg.b, alpha))
	return ImageTexture.create_from_image(img)


static func create_pause_icon(size: int = 40) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fg := TEXT_MAIN
	var bar_w: float = float(size) * 0.18
	var bar_h: float = float(size) * 0.58
	var top_y: float = (float(size) - bar_h) * 0.5
	var lx: float = float(size) * 0.25
	var rx: float = float(size) * 0.57
	for y in range(size):
		for x in range(size):
			var fx: float = float(x)
			var fy: float = float(y)
			var in_y: bool = fy >= top_y and fy <= top_y + bar_h
			var in_l: bool = fx >= lx and fx <= lx + bar_w
			var in_r: bool = fx >= rx and fx <= rx + bar_w
			if in_y and (in_l or in_r):
				img.set_pixel(x, y, fg)
	return ImageTexture.create_from_image(img)


static func create_check_icon(size: int = 32) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fg := DARK_TEXT
	var s: float = float(size) / 32.0
	var a := Vector2(6.5, 16.5) * s
	var b := Vector2(12.8, 23.0) * s
	var c := Vector2(25.5, 9.2) * s
	var half_w: float = 2.4 * s
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y))
			var d: float = min(_dist_to_segment(p, a, b), _dist_to_segment(p, b, c))
			var alpha: float = clamp(half_w - d + 0.6, 0.0, 1.0)
			if alpha > 0.004:
				img.set_pixel(x, y, Color(fg.r, fg.g, fg.b, alpha))
	return ImageTexture.create_from_image(img)


static func create_play_icon(size: int = 32, fg: Color = DARK_TEXT) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var s: float = float(size) / 32.0
	var p0 := Vector2(9.0, 6.5) * s
	var p1 := Vector2(24.5, 15.5) * s
	var p2 := Vector2(9.0, 24.5) * s
	for y in range(size):
		for x in range(size):
			var p := Vector2(float(x), float(y))
			var edge_d: float = min(_dist_to_segment(p, p0, p1), min(_dist_to_segment(p, p1, p2), _dist_to_segment(p, p2, p0)))
			var s0: float = (p1.x - p0.x) * (p.y - p0.y) - (p1.y - p0.y) * (p.x - p0.x)
			var s1: float = (p2.x - p1.x) * (p.y - p1.y) - (p2.y - p1.y) * (p.x - p1.x)
			var s2: float = (p0.x - p2.x) * (p.y - p2.y) - (p0.y - p2.y) * (p.x - p2.x)
			var inside: bool = (s0 >= 0.0 and s1 >= 0.0 and s2 >= 0.0)
			var alpha: float = clamp((edge_d if inside else -edge_d) + 0.65, 0.0, 1.0)
			if alpha > 0.004:
				img.set_pixel(x, y, Color(fg.r, fg.g, fg.b, alpha))
	return ImageTexture.create_from_image(img)


static func create_circle_tex(diameter: int, fill_c: Color, ring_c: Color, ring_w: float) -> ImageTexture:
	var img := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center: float = float(diameter - 1) * 0.5
	var outer_r: float = center - 1.0
	for y in range(diameter):
		for x in range(diameter):
			var d: float = Vector2(float(x) - center, float(y) - center).length()
			if d <= outer_r:
				var c: Color = ring_c if (ring_w > 0.0 and d >= outer_r - ring_w) else fill_c
				c.a *= clamp((outer_r - d) * 1.2 + 0.5, 0.0, 1.0)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
