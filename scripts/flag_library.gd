class_name FlagLibrary
extends RefCounted

const FLAG_ORDER: Array[String] = [
	"nepal",
	"india",
	"japan",
	"south_korea",
	"china",
	"thailand",
	"bhutan",
	"indonesia",
]

const FLAG_NAMES: Dictionary = {
	"nepal": "Nepal",
	"india": "India",
	"japan": "Japan",
	"south_korea": "South Korea",
	"china": "China",
	"thailand": "Thailand",
	"bhutan": "Bhutan",
	"indonesia": "Indonesia",
}

const W: int = 96
const H: int = 64

static var _cache: Dictionary = {}


static func get_flag_texture(flag_id: String) -> ImageTexture:
	var key: String = flag_id if FLAG_NAMES.has(flag_id) else "nepal"
	if _cache.has(key):
		return _cache[key]

	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	match key:
		"nepal":
			_draw_nepal(img)
		"india":
			_draw_india(img)
		"japan":
			_draw_japan(img)
		"south_korea":
			_draw_south_korea(img)
		"china":
			_draw_china(img)
		"thailand":
			_draw_thailand(img)
		"bhutan":
			_draw_bhutan(img)
		"indonesia":
			_draw_indonesia(img)
		_:
			_draw_nepal(img)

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


static func _draw_nepal(img: Image) -> void:
	var crimson := Color(0.86, 0.08, 0.24, 1.0)
	var blue := Color(0.0, 0.22, 0.58, 1.0)
	var white := Color(1.0, 1.0, 1.0, 1.0)
	# Authentic double-pennant silhouette inside a 64x64 left region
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
			var is_border: bool = (x < 4) or (x > int(max_x) - 5) or (y < 4) or (y > H - 5)
			img.set_pixel(x, y, blue if is_border else crimson)
	# White moon (upper) & sun (lower)
	_fill_circle(img, 20.0, 21.0, 6.2, white)
	_fill_circle(img, 20.0, 18.8, 5.2, crimson)
	_fill_circle(img, 21.0, 48.0, 7.2, white)


static func _draw_india(img: Image) -> void:
	_fill_rect(img, 0, 0, W, H / 3, Color(1.0, 0.60, 0.20, 1.0))
	_fill_rect(img, 0, H / 3, W, (H * 2) / 3, Color(1.0, 1.0, 1.0, 1.0))
	_fill_rect(img, 0, (H * 2) / 3, W, H, Color(0.07, 0.53, 0.03, 1.0))
	var chakra := Color(0.0, 0.0, 0.50, 1.0)
	_fill_circle(img, W * 0.5, H * 0.5, 8.2, chakra)
	_fill_circle(img, W * 0.5, H * 0.5, 6.0, Color(1.0, 1.0, 1.0, 1.0))
	_fill_circle(img, W * 0.5, H * 0.5, 2.0, chakra)


static func _draw_japan(img: Image) -> void:
	_fill_rect(img, 0, 0, W, H, Color(1.0, 1.0, 1.0, 1.0))
	_fill_circle(img, W * 0.5, H * 0.5, 16.5, Color(0.74, 0.0, 0.18, 1.0))


static func _draw_south_korea(img: Image) -> void:
	_fill_rect(img, 0, 0, W, H, Color(1.0, 1.0, 1.0, 1.0))
	var cx: float = W * 0.5
	var cy: float = H * 0.5
	var red := Color(0.80, 0.16, 0.22, 1.0)
	var blue := Color(0.0, 0.28, 0.63, 1.0)
	var r: float = 14.0
	for y in range(int(cy - r) - 1, int(cy + r) + 2):
		for x in range(int(cx - r) - 1, int(cx + r) + 2):
			var dx: float = x - cx
			var dy: float = y - cy
			if dx * dx + dy * dy <= r * r:
				img.set_pixel(x, y, red if dy < 0.0 else blue)
	# Simple dark corner trigram marks
	var black := Color(0.1, 0.1, 0.12, 1.0)
	_fill_rect(img, 14, 10, 26, 13, black)
	_fill_rect(img, 14, 15, 26, 18, black)
	_fill_rect(img, W - 26, 10, W - 14, 13, black)
	_fill_rect(img, W - 26, 15, W - 14, 18, black)
	_fill_rect(img, 14, H - 18, 26, H - 15, black)
	_fill_rect(img, 14, H - 13, 26, H - 10, black)
	_fill_rect(img, W - 26, H - 18, W - 14, H - 15, black)
	_fill_rect(img, W - 26, H - 13, W - 14, H - 10, black)


static func _draw_china(img: Image) -> void:
	_fill_rect(img, 0, 0, W, H, Color(0.87, 0.16, 0.16, 1.0))
	var gold := Color(1.0, 0.87, 0.0, 1.0)
	_fill_circle(img, 18.0, 16.0, 6.2, gold)
	_fill_circle(img, 30.0, 9.0, 2.2, gold)
	_fill_circle(img, 34.0, 15.0, 2.2, gold)
	_fill_circle(img, 33.0, 22.0, 2.2, gold)
	_fill_circle(img, 28.0, 27.0, 2.2, gold)


static func _draw_thailand(img: Image) -> void:
	var red := Color(0.65, 0.10, 0.18, 1.0)
	var white := Color(1.0, 1.0, 1.0, 1.0)
	var blue := Color(0.16, 0.15, 0.42, 1.0)
	_fill_rect(img, 0, 0, W, 11, red)
	_fill_rect(img, 0, 11, W, 21, white)
	_fill_rect(img, 0, 21, W, 43, blue)
	_fill_rect(img, 0, 43, W, 53, white)
	_fill_rect(img, 0, 53, W, H, red)


static func _draw_bhutan(img: Image) -> void:
	var yellow := Color(1.0, 0.84, 0.18, 1.0)
	var orange := Color(0.96, 0.46, 0.10, 1.0)
	for y in range(H):
		for x in range(W):
			var diag: bool = (float(x) / float(W)) + (float(y) / float(H)) < 1.0
			img.set_pixel(x, y, yellow if diag else orange)
	# Stylized white dragon streak diagonally
	var white := Color(1.0, 1.0, 1.0, 1.0)
	_fill_circle(img, 34.0, 40.0, 5.5, white)
	_fill_circle(img, 46.0, 32.0, 6.2, white)
	_fill_circle(img, 58.0, 24.0, 5.5, white)


static func _draw_indonesia(img: Image) -> void:
	_fill_rect(img, 0, 0, W, H / 2, Color(0.84, 0.12, 0.16, 1.0))
	_fill_rect(img, 0, H / 2, W, H, Color(1.0, 1.0, 1.0, 1.0))
