class_name FlagLibrary
extends RefCounted

# All 48 Asian countries (Nepal first, then alphabetical)
const FLAG_ORDER: Array[String] = [
	"nepal",
	"afghanistan", "armenia", "azerbaijan", "bahrain", "bangladesh",
	"bhutan", "brunei", "cambodia", "china", "cyprus",
	"georgia", "india", "indonesia", "iran", "iraq",
	"israel", "japan", "jordan", "kazakhstan", "kuwait",
	"kyrgyzstan", "laos", "lebanon", "malaysia", "maldives",
	"mongolia", "myanmar", "north_korea", "oman", "pakistan",
	"palestine", "philippines", "qatar", "saudi_arabia", "singapore",
	"south_korea", "sri_lanka", "syria", "tajikistan", "thailand",
	"timor_leste", "turkey", "turkmenistan", "uae", "uzbekistan",
	"vietnam", "yemen",
]

const FLAG_NAMES: Dictionary = {
	"nepal": "Nepal",
	"afghanistan": "Afghanistan",
	"armenia": "Armenia",
	"azerbaijan": "Azerbaijan",
	"bahrain": "Bahrain",
	"bangladesh": "Bangladesh",
	"bhutan": "Bhutan",
	"brunei": "Brunei",
	"cambodia": "Cambodia",
	"china": "China",
	"cyprus": "Cyprus",
	"georgia": "Georgia",
	"india": "India",
	"indonesia": "Indonesia",
	"iran": "Iran",
	"iraq": "Iraq",
	"israel": "Israel",
	"japan": "Japan",
	"jordan": "Jordan",
	"kazakhstan": "Kazakhstan",
	"kuwait": "Kuwait",
	"kyrgyzstan": "Kyrgyzstan",
	"laos": "Laos",
	"lebanon": "Lebanon",
	"malaysia": "Malaysia",
	"maldives": "Maldives",
	"mongolia": "Mongolia",
	"myanmar": "Myanmar",
	"north_korea": "North Korea",
	"oman": "Oman",
	"pakistan": "Pakistan",
	"palestine": "Palestine",
	"philippines": "Philippines",
	"qatar": "Qatar",
	"saudi_arabia": "Saudi Arabia",
	"singapore": "Singapore",
	"south_korea": "South Korea",
	"sri_lanka": "Sri Lanka",
	"syria": "Syria",
	"tajikistan": "Tajikistan",
	"thailand": "Thailand",
	"timor_leste": "Timor-Leste",
	"turkey": "Turkey",
	"turkmenistan": "Turkmenistan",
	"uae": "UAE",
	"uzbekistan": "Uzbekistan",
	"vietnam": "Vietnam",
	"yemen": "Yemen",
}

const PACK_TINTS: Dictionary = {
	"nepal": Color(0.62, 0.12, 0.22),
	"afghanistan": Color(0.18, 0.36, 0.20),
	"armenia": Color(0.75, 0.22, 0.18),
	"azerbaijan": Color(0.12, 0.50, 0.65),
	"bahrain": Color(0.78, 0.14, 0.22),
	"bangladesh": Color(0.06, 0.40, 0.28),
	"bhutan": Color(0.88, 0.48, 0.12),
	"brunei": Color(0.88, 0.72, 0.10),
	"cambodia": Color(0.14, 0.26, 0.56),
	"china": Color(0.78, 0.14, 0.14),
	"cyprus": Color(0.84, 0.84, 0.86),
	"georgia": Color(0.82, 0.20, 0.22),
	"india": Color(0.84, 0.50, 0.18),
	"indonesia": Color(0.76, 0.16, 0.18),
	"iran": Color(0.18, 0.52, 0.28),
	"iraq": Color(0.68, 0.16, 0.18),
	"israel": Color(0.16, 0.36, 0.72),
	"japan": Color(0.88, 0.88, 0.90),
	"jordan": Color(0.18, 0.20, 0.24),
	"kazakhstan": Color(0.12, 0.62, 0.74),
	"kuwait": Color(0.14, 0.50, 0.28),
	"kyrgyzstan": Color(0.80, 0.14, 0.18),
	"laos": Color(0.14, 0.28, 0.54),
	"lebanon": Color(0.76, 0.18, 0.18),
	"malaysia": Color(0.16, 0.24, 0.52),
	"maldives": Color(0.72, 0.14, 0.24),
	"mongolia": Color(0.14, 0.36, 0.62),
	"myanmar": Color(0.82, 0.68, 0.14),
	"north_korea": Color(0.14, 0.30, 0.62),
	"oman": Color(0.76, 0.16, 0.18),
	"pakistan": Color(0.08, 0.42, 0.22),
	"palestine": Color(0.16, 0.42, 0.22),
	"philippines": Color(0.14, 0.30, 0.64),
	"qatar": Color(0.52, 0.10, 0.24),
	"saudi_arabia": Color(0.08, 0.44, 0.22),
	"singapore": Color(0.82, 0.18, 0.22),
	"south_korea": Color(0.18, 0.30, 0.54),
	"sri_lanka": Color(0.52, 0.12, 0.20),
	"syria": Color(0.72, 0.16, 0.18),
	"tajikistan": Color(0.16, 0.50, 0.28),
	"thailand": Color(0.18, 0.20, 0.46),
	"timor_leste": Color(0.76, 0.16, 0.16),
	"turkey": Color(0.80, 0.14, 0.18),
	"turkmenistan": Color(0.10, 0.48, 0.26),
	"uae": Color(0.16, 0.46, 0.24),
	"uzbekistan": Color(0.14, 0.56, 0.72),
	"vietnam": Color(0.80, 0.14, 0.16),
	"yemen": Color(0.72, 0.16, 0.18),
}

const W: int = 96
const H: int = 64

static var _cache: Dictionary = {}


static func get_pack_tint(flag_id: String) -> Color:
	return PACK_TINTS.get(flag_id, Color(0.24, 0.45, 0.65))


static func get_flag_texture(flag_id: String) -> ImageTexture:
	var key: String = flag_id if FLAG_NAMES.has(flag_id) else "nepal"
	if _cache.has(key):
		return _cache[key]

	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_flag(img, key)

	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _fill_rect(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(max(0, y0), min(H, y1)):
		for x in range(max(0, x0), min(W, x1)):
			img.set_pixel(x, y, c)


static func _fill_circle(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	var r2: float = r * r
	for y in range(max(0, int(cy - r) - 1), min(H, int(cy + r) + 2)):
		for x in range(max(0, int(cx - r) - 1), min(W, int(cx + r) + 2)):
			var dx: float = x - cx
			var dy: float = y - cy
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, c)


static func _h_stripes(img: Image, colors: Array) -> void:
	var count: int = colors.size()
	for i in range(count):
		var y0: int = int(round(float(i * H) / float(count)))
		var y1: int = int(round(float((i + 1) * H) / float(count)))
		_fill_rect(img, 0, y0, W, y1, colors[i])


static func _v_stripes(img: Image, colors: Array) -> void:
	var count: int = colors.size()
	for i in range(count):
		var x0: int = int(round(float(i * W) / float(count)))
		var x1: int = int(round(float((i + 1) * W) / float(count)))
		_fill_rect(img, x0, 0, x1, H, colors[i])


static func _hoist_triangle(img: Image, tip_x: float, c: Color) -> void:
	for y in range(H):
		var dist: float = 1.0 - abs(float(y) - float(H) * 0.5) / (float(H) * 0.5)
		var max_x: int = int(dist * tip_x)
		for x in range(0, min(W, max_x)):
			img.set_pixel(x, y, c)


static func _serrated_hoist(img: Image, left_c: Color, right_c: Color, base_x: float, depth: float, teeth: int) -> void:
	_fill_rect(img, 0, 0, W, H, right_c)
	for y in range(H):
		var t: float = float(y) / float(H) * float(teeth)
		var frac: float = fmod(t, 1.0)
		var tooth: float = 1.0 - abs(frac - 0.5) * 2.0
		var edge: int = int(base_x + tooth * depth)
		for x in range(0, min(W, edge)):
			img.set_pixel(x, y, left_c)


static func _crescent(img: Image, cx: float, cy: float, r: float, fg: Color, bg: Color) -> void:
	_fill_circle(img, cx, cy, r, fg)
	_fill_circle(img, cx + r * 0.34, cy, r * 0.80, bg)


static func _draw_flag(img: Image, key: String) -> void:
	var red := Color(0.84, 0.14, 0.18)
	var crimson := Color(0.86, 0.08, 0.24)
	var maroon := Color(0.54, 0.10, 0.24)
	var white := Color(1.0, 1.0, 1.0)
	var black := Color(0.08, 0.08, 0.10)
	var green := Color(0.06, 0.48, 0.24)
	var dark_green := Color(0.02, 0.36, 0.20)
	var blue := Color(0.04, 0.24, 0.62)
	var light_blue := Color(0.10, 0.64, 0.78)
	var yellow := Color(0.98, 0.82, 0.12)
	var orange := Color(0.98, 0.54, 0.12)

	match key:
		"nepal":
			for y in range(H):
				var fy: float = float(y) / float(H - 1)
				var max_x: float
				if fy <= 0.44:
					max_x = 10.0 + (fy / 0.44) * 52.0
				elif fy <= 0.49:
					max_x = 62.0 - ((fy - 0.44) / 0.05) * 26.0
				else:
					max_x = 36.0 + ((fy - 0.49) / 0.51) * 32.0
				for x in range(0, min(W, int(max_x))):
					var border: bool = (x < 4) or (x > int(max_x) - 5) or (y < 4) or (y > H - 5)
					img.set_pixel(x, y, blue if border else crimson)
			_fill_circle(img, 20.0, 21.0, 6.2, white)
			_fill_circle(img, 20.0, 18.8, 5.2, crimson)
			_fill_circle(img, 21.0, 48.0, 7.2, white)
		"afghanistan":
			_v_stripes(img, [black, red, green])
			_fill_circle(img, W * 0.5, H * 0.5, 7.0, white)
			_fill_circle(img, W * 0.5, H * 0.5, 4.5, red)
		"armenia":
			_h_stripes(img, [red, blue, orange])
		"azerbaijan":
			_h_stripes(img, [light_blue, red, green])
			_crescent(img, W * 0.48, H * 0.5, 7.5, white, red)
			_fill_circle(img, W * 0.56, H * 0.5, 2.2, white)
		"bahrain":
			_serrated_hoist(img, white, red, 24.0, 12.0, 5)
		"bangladesh":
			_fill_rect(img, 0, 0, W, H, dark_green)
			_fill_circle(img, W * 0.44, H * 0.5, 14.5, red)
		"bhutan":
			for y in range(H):
				for x in range(W):
					img.set_pixel(x, y, yellow if (float(x) / W + float(y) / H) < 1.0 else orange)
			_fill_circle(img, 34.0, 40.0, 5.5, white)
			_fill_circle(img, 46.0, 32.0, 6.2, white)
			_fill_circle(img, 58.0, 24.0, 5.5, white)
		"brunei":
			_fill_rect(img, 0, 0, W, H, yellow)
			for y in range(H):
				for x in range(W):
					var d: float = float(y) - (float(x) * 0.45 + 6.0)
					if d >= -7.0 and d <= 0.0:
						img.set_pixel(x, y, white)
					elif d > 0.0 and d <= 7.0:
						img.set_pixel(x, y, black)
			_fill_circle(img, W * 0.5, H * 0.5, 9.0, red)
		"cambodia":
			_h_stripes(img, [blue, red, red, blue])
			_fill_rect(img, 34, 28, 62, 42, white)
			_fill_rect(img, 44, 20, 52, 28, white)
			_fill_rect(img, 36, 23, 41, 28, white)
			_fill_rect(img, 55, 23, 60, 28, white)
		"china":
			_fill_rect(img, 0, 0, W, H, red)
			_fill_circle(img, 18.0, 16.0, 6.2, yellow)
			_fill_circle(img, 30.0, 9.0, 2.2, yellow)
			_fill_circle(img, 34.0, 15.0, 2.2, yellow)
			_fill_circle(img, 33.0, 22.0, 2.2, yellow)
			_fill_circle(img, 28.0, 27.0, 2.2, yellow)
		"cyprus":
			_fill_rect(img, 0, 0, W, H, white)
			_fill_circle(img, W * 0.5, H * 0.46, 11.0, orange)
			_fill_rect(img, 32, 46, 64, 50, green)
		"georgia":
			_fill_rect(img, 0, 0, W, H, white)
			_fill_rect(img, 42, 0, 54, H, red)
			_fill_rect(img, 0, 26, W, 38, red)
			for p in [Vector2(21, 13), Vector2(75, 13), Vector2(21, 51), Vector2(75, 51)]:
				_fill_rect(img, int(p.x) - 5, int(p.y) - 1, int(p.x) + 5, int(p.y) + 2, red)
				_fill_rect(img, int(p.x) - 1, int(p.y) - 5, int(p.x) + 2, int(p.y) + 5, red)
		"india":
			_h_stripes(img, [orange, white, green])
			_fill_circle(img, W * 0.5, H * 0.5, 8.2, blue)
			_fill_circle(img, W * 0.5, H * 0.5, 6.0, white)
			_fill_circle(img, W * 0.5, H * 0.5, 2.0, blue)
		"indonesia":
			_h_stripes(img, [red, white])
		"iran":
			_h_stripes(img, [green, white, red])
			_fill_circle(img, W * 0.5, H * 0.5, 6.0, red)
			_fill_circle(img, W * 0.5, H * 0.5, 3.6, white)
		"iraq":
			_h_stripes(img, [red, white, black])
			_fill_rect(img, 30, 29, 66, 35, green)
		"israel":
			_fill_rect(img, 0, 0, W, H, white)
			_fill_rect(img, 0, 8, W, 17, blue)
			_fill_rect(img, 0, H - 17, W, H - 8, blue)
			_fill_circle(img, W * 0.5, H * 0.5, 9.0, blue)
			_fill_circle(img, W * 0.5, H * 0.5, 6.2, white)
		"japan":
			_fill_rect(img, 0, 0, W, H, white)
			_fill_circle(img, W * 0.5, H * 0.5, 16.5, crimson)
		"jordan":
			_h_stripes(img, [black, white, green])
			_hoist_triangle(img, 42.0, red)
			_fill_circle(img, 14.0, H * 0.5, 3.2, white)
		"kazakhstan":
			_fill_rect(img, 0, 0, W, H, light_blue)
			_fill_rect(img, 4, 0, 10, H, yellow)
			_fill_circle(img, 54.0, 28.0, 10.0, yellow)
			_fill_rect(img, 38, 42, 70, 46, yellow)
		"kuwait":
			_h_stripes(img, [green, white, red])
			for y in range(H):
				var max_x: int = 24
				if y < 21:
					max_x = int(float(y) / 21.0 * 24.0)
				elif y > 43:
					max_x = int(float(H - y) / 21.0 * 24.0)
				_fill_rect(img, 0, y, max_x, y + 1, black)
		"kyrgyzstan":
			_fill_rect(img, 0, 0, W, H, red)
			_fill_circle(img, W * 0.5, H * 0.5, 13.0, yellow)
			_fill_circle(img, W * 0.5, H * 0.5, 8.5, red)
		"laos":
			_h_stripes(img, [red, blue, blue, red])
			_fill_circle(img, W * 0.5, H * 0.5, 11.5, white)
		"lebanon":
			_h_stripes(img, [red, white, white, red])
			_fill_circle(img, W * 0.5, H * 0.5, 9.0, green)
			_fill_rect(img, 45, 38, 51, 45, green)
		"malaysia":
			for i in range(14):
				var y0: int = int(round(float(i * H) / 14.0))
				var y1: int = int(round(float((i + 1) * H) / 14.0))
				_fill_rect(img, 0, y0, W, y1, red if i % 2 == 0 else white)
			_fill_rect(img, 0, 0, 46, 36, blue)
			_crescent(img, 18.0, 18.0, 9.5, yellow, blue)
			_fill_circle(img, 30.0, 18.0, 4.5, yellow)
		"maldives":
			_fill_rect(img, 0, 0, W, H, red)
			_fill_rect(img, 16, 12, W - 16, H - 12, green)
			_crescent(img, W * 0.52, H * 0.5, 10.5, white, green)
		"mongolia":
			_v_stripes(img, [red, blue, red])
			_fill_circle(img, 16.0, 22.0, 5.2, yellow)
			_fill_circle(img, 16.0, 36.0, 4.2, yellow)
		"myanmar":
			_h_stripes(img, [yellow, green, red])
			_fill_circle(img, W * 0.5, H * 0.5, 12.0, white)
		"north_korea":
			_fill_rect(img, 0, 0, W, H, blue)
			_fill_rect(img, 0, 10, W, H - 10, white)
			_fill_rect(img, 0, 13, W, H - 13, red)
			_fill_circle(img, 32.0, H * 0.5, 11.0, white)
			_fill_circle(img, 32.0, H * 0.5, 6.2, red)
		"oman":
			_h_stripes(img, [white, red, green])
			_fill_rect(img, 0, 0, 28, H, red)
			_fill_circle(img, 14.0, 16.0, 5.0, white)
		"pakistan":
			_fill_rect(img, 0, 0, W, H, dark_green)
			_fill_rect(img, 0, 0, 24, H, white)
			_crescent(img, 58.0, H * 0.5, 13.5, white, dark_green)
			_fill_circle(img, 69.0, 24.0, 3.6, white)
		"palestine":
			_h_stripes(img, [black, white, green])
			_hoist_triangle(img, 42.0, red)
		"philippines":
			_h_stripes(img, [blue, red])
			_hoist_triangle(img, 44.0, white)
			_fill_circle(img, 14.0, H * 0.5, 6.0, yellow)
			_fill_circle(img, 6.0, 12.0, 2.2, yellow)
			_fill_circle(img, 6.0, H - 12.0, 2.2, yellow)
			_fill_circle(img, 32.0, H * 0.5, 2.2, yellow)
		"qatar":
			_serrated_hoist(img, white, maroon, 24.0, 13.0, 9)
		"saudi_arabia":
			_fill_rect(img, 0, 0, W, H, green)
			_fill_rect(img, 22, 22, 74, 30, white)
			_fill_rect(img, 26, 38, 70, 42, white)
		"singapore":
			_h_stripes(img, [red, white])
			_crescent(img, 18.0, 16.0, 8.8, white, red)
			_fill_circle(img, 27.0, 12.0, 2.0, white)
			_fill_circle(img, 31.0, 16.0, 2.0, white)
			_fill_circle(img, 28.0, 21.0, 2.0, white)
		"south_korea":
			_fill_rect(img, 0, 0, W, H, white)
			var cx: float = W * 0.5
			var cy: float = H * 0.5
			var r: float = 14.0
			for y in range(int(cy - r) - 1, int(cy + r) + 2):
				for x in range(int(cx - r) - 1, int(cx + r) + 2):
					var dx: float = x - cx
					var dy: float = y - cy
					if dx * dx + dy * dy <= r * r:
						img.set_pixel(x, y, red if dy < 0.0 else blue)
			_fill_rect(img, 14, 10, 26, 13, black)
			_fill_rect(img, 14, 15, 26, 18, black)
			_fill_rect(img, W - 26, 10, W - 14, 13, black)
			_fill_rect(img, W - 26, 15, W - 14, 18, black)
			_fill_rect(img, 14, H - 18, 26, H - 15, black)
			_fill_rect(img, 14, H - 13, 26, H - 10, black)
			_fill_rect(img, W - 26, H - 18, W - 14, H - 15, black)
			_fill_rect(img, W - 26, H - 13, W - 14, H - 10, black)
		"sri_lanka":
			_fill_rect(img, 0, 0, W, H, yellow)
			_fill_rect(img, 4, 4, 19, H - 4, green)
			_fill_rect(img, 19, 4, 34, H - 4, orange)
			_fill_rect(img, 38, 4, W - 4, H - 4, maroon)
			_fill_circle(img, 65.0, H * 0.5, 11.0, yellow)
		"syria":
			_h_stripes(img, [red, white, black])
			_fill_circle(img, 36.0, H * 0.5, 4.2, green)
			_fill_circle(img, 60.0, H * 0.5, 4.2, green)
		"tajikistan":
			_h_stripes(img, [red, white, white, green])
			_fill_circle(img, W * 0.5, H * 0.5, 5.5, yellow)
		"thailand":
			_fill_rect(img, 0, 0, W, 11, red)
			_fill_rect(img, 0, 11, W, 21, white)
			_fill_rect(img, 0, 21, W, 43, Color(0.16, 0.15, 0.42))
			_fill_rect(img, 0, 43, W, 53, white)
			_fill_rect(img, 0, 53, W, H, red)
		"timor_leste":
			_fill_rect(img, 0, 0, W, H, red)
			_hoist_triangle(img, 48.0, yellow)
			_hoist_triangle(img, 30.0, black)
			_fill_circle(img, 11.0, H * 0.5, 4.8, white)
		"turkey":
			_fill_rect(img, 0, 0, W, H, red)
			_crescent(img, 40.0, H * 0.5, 14.5, white, red)
			_fill_circle(img, 58.0, H * 0.5, 4.8, white)
		"turkmenistan":
			_fill_rect(img, 0, 0, W, H, green)
			_fill_rect(img, 12, 0, 28, H, maroon)
			_crescent(img, 46.0, 20.0, 8.0, white, green)
			_fill_circle(img, 38.0, 16.0, 2.0, white)
			_fill_circle(img, 42.0, 22.0, 2.0, white)
		"uae":
			_h_stripes(img, [green, white, black])
			_fill_rect(img, 0, 0, 24, H, red)
		"uzbekistan":
			_h_stripes(img, [light_blue, white, green])
			_fill_rect(img, 0, 20, W, 23, red)
			_fill_rect(img, 0, 41, W, 44, red)
			_crescent(img, 16.0, 11.0, 6.2, white, light_blue)
		"vietnam":
			_fill_rect(img, 0, 0, W, H, red)
			_fill_circle(img, W * 0.5, H * 0.5, 13.5, yellow)
		"yemen":
			_h_stripes(img, [red, white, black])
		_:
			_fill_rect(img, 0, 0, W, H, crimson)
