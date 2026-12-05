class_name AppIcon
extends Control
# Ikon & elemen visual vektor untuk UI HP (digambar lewat kode, tanpa file gambar)

var kind := "app"
var app := ""
var c1 := Color.WHITE
var c2 := Color.WHITE
var text := ""
var val := 0.0
var seed_i := 0
var rpx := 34.0
var stops: Array = []   # [[t, Color], ...] untuk gradien multi-warna

func _init(k: String = "app", a: String = "") -> void:
	kind = k
	app = a
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_val(v: float) -> void:
	val = v
	queue_redraw()

func _rr(r: Rect2, rad: float, steps: int = 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) / 2.0)
	var x2 := r.position.x + r.size.x
	var y2 := r.position.y + r.size.y
	var cs := [[x2 - rad, r.position.y + rad, -90.0], [x2 - rad, y2 - rad, 0.0], [r.position.x + rad, y2 - rad, 90.0], [r.position.x + rad, r.position.y + rad, 180.0]]
	for c in cs:
		for i in range(steps + 1):
			var a := deg_to_rad(c[2] + i * 90.0 / steps)
			pts.append(Vector2(c[0], c[1]) + Vector2(cos(a), sin(a)) * rad)
	return pts

func _col_at(t: float, ca: Color, cb: Color) -> Color:
	if stops.size() < 2:
		return ca.lerp(cb, clampf(t, 0.0, 1.0))
	for i in range(stops.size() - 1):
		var t0: float = stops[i][0]
		var t1: float = stops[i + 1][0]
		if t <= t1:
			return (stops[i][1] as Color).lerp(stops[i + 1][1], clampf((t - t0) / maxf(t1 - t0, 0.0001), 0.0, 1.0))
	return stops[stops.size() - 1][1]

func _grad_poly(pts: PackedVector2Array, ca: Color, cb: Color, diagonal: bool = false) -> void:
	var cols := PackedColorArray()
	var h := maxf(size.y, 1.0)
	var w := maxf(size.x, 1.0)
	for p in pts:
		var t := (p.y / h) if not diagonal else clampf((p.x / w + p.y / h) / 2.0, 0.0, 1.0)
		cols.append(_col_at(t, ca, cb))
	draw_polygon(pts, cols)

func _draw() -> void:
	match kind:
		"screen": _grad_poly(_rr(Rect2(Vector2.ZERO, size), rpx, 8), c1, c2)
		"app": _d_app()
		"avatar": _d_avatar()
		"story": _d_story()
		"photo": _d_photo()
		"album": _d_album()
		"status": _d_status()
		"hole": draw_circle(size / 2.0, minf(size.x, size.y) / 2.0, Color.BLACK)
		"navback": draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.65, size.y * 0.22), Vector2(size.x * 0.65, size.y * 0.78), Vector2(size.x * 0.28, size.y * 0.5)]), c1)
		"navhome": draw_arc(size / 2.0, size.x * 0.28, 0, TAU, 28, c1, 2.6)
		"navpower":
			draw_arc(size / 2.0, size.x * 0.26, deg_to_rad(-60), deg_to_rad(240), 20, c1, 2.6)
			draw_line(Vector2(size.x / 2.0, size.y * 0.2), Vector2(size.x / 2.0, size.y * 0.5), c1, 2.6)
		"heart": _d_heart()
		"comment":
			draw_arc(size / 2.0 - Vector2(0, 1), size.x * 0.34, deg_to_rad(-200), deg_to_rad(110), 24, c1, 2.0)
			draw_line(Vector2(size.x * 0.3, size.y * 0.78), Vector2(size.x * 0.2, size.y * 0.92), c1, 2.0)
		"plane":
			draw_polyline(PackedVector2Array([Vector2(size.x * 0.12, size.y * 0.5), Vector2(size.x * 0.88, size.y * 0.16), Vector2(size.x * 0.62, size.y * 0.86), Vector2(size.x * 0.46, size.y * 0.56), Vector2(size.x * 0.12, size.y * 0.5)]), c1, 2.0)
		"star": _d_star()
		"toggle": _d_toggle()
		"search":
			draw_arc(Vector2(size.x * 0.44, size.y * 0.44), size.x * 0.26, 0, TAU, 20, c1, 2.2)
			draw_line(Vector2(size.x * 0.64, size.y * 0.64), Vector2(size.x * 0.84, size.y * 0.84), c1, 2.4)
		"homebar": draw_colored_polygon(_rr(Rect2(size.x * 0.28, size.y * 0.4, size.x * 0.44, size.y * 0.2), size.y * 0.1, 4), c1)
		"island": draw_colored_polygon(_rr(Rect2(Vector2.ZERO, size), size.y / 2.0, 8), Color.BLACK)
		"navrecent":
			for i in 3:
				draw_line(Vector2(size.x * (0.34 + i * 0.16), size.y * 0.25), Vector2(size.x * (0.34 + i * 0.16), size.y * 0.75), c1, 2.4)
		"navsquare":
			var q := _rr(Rect2(size.x * 0.3, size.y * 0.25, size.x * 0.4, size.y * 0.5), size.x * 0.1, 4)
			q.append(q[0])
			draw_polyline(q, c1, 2.4)
		"navchev": draw_polyline(PackedVector2Array([Vector2(size.x * 0.62, size.y * 0.22), Vector2(size.x * 0.34, size.y * 0.5), Vector2(size.x * 0.62, size.y * 0.78)]), c1, 2.6)
		"home":
			draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5, size.y * 0.18), Vector2(size.x * 0.84, size.y * 0.48), Vector2(size.x * 0.72, size.y * 0.48), Vector2(size.x * 0.72, size.y * 0.82), Vector2(size.x * 0.28, size.y * 0.82), Vector2(size.x * 0.28, size.y * 0.48), Vector2(size.x * 0.16, size.y * 0.48)]), c1)
		"wallet":
			var w := _rr(Rect2(size.x * 0.16, size.y * 0.26, size.x * 0.68, size.y * 0.5), size.x * 0.1, 4)
			w.append(w[0])
			draw_polyline(w, c1, 2.2)
			draw_circle(Vector2(size.x * 0.68, size.y * 0.5), size.x * 0.05, c1)
		"clipboard":
			var cb := _rr(Rect2(size.x * 0.25, size.y * 0.2, size.x * 0.5, size.y * 0.62), size.x * 0.06, 4)
			cb.append(cb[0])
			draw_polyline(cb, c1, 2.2)
			draw_line(Vector2(size.x * 0.35, size.y * 0.42), Vector2(size.x * 0.65, size.y * 0.42), c1, 2.0)
			draw_line(Vector2(size.x * 0.35, size.y * 0.55), Vector2(size.x * 0.65, size.y * 0.55), c1, 2.0)
			draw_line(Vector2(size.x * 0.35, size.y * 0.68), Vector2(size.x * 0.55, size.y * 0.68), c1, 2.0)
		"person":
			draw_arc(Vector2(size.x / 2.0, size.y * 0.36), size.x * 0.15, 0, TAU, 18, c1, 2.2)
			draw_arc(Vector2(size.x / 2.0, size.y * 0.86), size.x * 0.26, PI, TAU, 14, c1, 2.2)
		"power":
			draw_arc(size / 2.0, size.x * 0.26, deg_to_rad(-60), deg_to_rad(240), 20, c1, 2.8)
			draw_line(Vector2(size.x / 2.0, size.y * 0.2), Vector2(size.x / 2.0, size.y * 0.5), c1, 2.8)
		"chat":
			var ch := _rr(Rect2(size.x * 0.2, size.y * 0.24, size.x * 0.6, size.y * 0.44), size.x * 0.1, 4)
			ch.append(ch[0])
			draw_polyline(ch, c1, 2.0)
			draw_line(Vector2(size.x * 0.34, size.y * 0.68), Vector2(size.x * 0.3, size.y * 0.82), c1, 2.0)
		"call":
			draw_arc(Vector2(size.x * 0.5, size.y * 0.5), size.x * 0.24, deg_to_rad(120), deg_to_rad(300), 12, c1, 4.0)
			draw_circle(Vector2(size.x * 0.34, size.y * 0.68), size.x * 0.06, c1)
			draw_circle(Vector2(size.x * 0.66, size.y * 0.32), size.x * 0.06, c1)
		"moon":
			draw_arc(size / 2.0, size.x * 0.28, deg_to_rad(40), deg_to_rad(300), 18, c1, 3.0)
		"pin":
			draw_circle(Vector2(size.x / 2.0, size.y * 0.38), size.x * 0.26, c1)
			draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.28, size.y * 0.5), Vector2(size.x * 0.72, size.y * 0.5), Vector2(size.x / 2.0, size.y * 0.92)]), c1)
			draw_circle(Vector2(size.x / 2.0, size.y * 0.38), size.x * 0.1, c2)
		"sun":
			draw_circle(size / 2.0, size.x * 0.2, c1)
			for i in 8:
				var a := i * TAU / 8.0
				draw_line(size / 2.0 + Vector2(cos(a), sin(a)) * size.x * 0.3, size / 2.0 + Vector2(cos(a), sin(a)) * size.x * 0.42, c1, 2.2)
		"lock":
			var lk := _rr(Rect2(size.x * 0.25, size.y * 0.45, size.x * 0.5, size.y * 0.38), size.x * 0.08, 4)
			draw_colored_polygon(lk, c1)
			draw_arc(Vector2(size.x / 2.0, size.y * 0.45), size.x * 0.16, PI, TAU, 12, c1, 2.6)
		"flash":
			draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.55, size.y * 0.15), Vector2(size.x * 0.3, size.y * 0.55), Vector2(size.x * 0.48, size.y * 0.55), Vector2(size.x * 0.42, size.y * 0.88), Vector2(size.x * 0.7, size.y * 0.42), Vector2(size.x * 0.52, size.y * 0.42)]), c1)
		"camera":
			var cm := _rr(Rect2(size.x * 0.16, size.y * 0.3, size.x * 0.68, size.y * 0.46), size.x * 0.1, 4)
			cm.append(cm[0])
			draw_polyline(cm, c1, 2.2)
			draw_arc(Vector2(size.x / 2.0, size.y * 0.53), size.x * 0.13, 0, TAU, 14, c1, 2.2)
		"check":
			draw_circle(size / 2.0, size.x * 0.46, c2)
			draw_polyline(PackedVector2Array([Vector2(size.x * 0.28, size.y * 0.52), Vector2(size.x * 0.44, size.y * 0.68), Vector2(size.x * 0.74, size.y * 0.34)]), c1, 3.0)
		"play": draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.32, size.y * 0.2), Vector2(size.x * 0.32, size.y * 0.8), Vector2(size.x * 0.8, size.y * 0.5)]), c1)
		"pause":
			draw_rect(Rect2(size.x * 0.28, size.y * 0.2, size.x * 0.16, size.y * 0.6), c1)
			draw_rect(Rect2(size.x * 0.56, size.y * 0.2, size.x * 0.16, size.y * 0.6), c1)

func _d_avatar() -> void:
	var r := minf(size.x, size.y) / 2.0
	draw_circle(size / 2.0, r, c1)
	var f := ThemeDB.fallback_font
	var fs := int(r * 1.0)
	var t := text.substr(0, 1).to_upper()
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(f, size / 2.0 + Vector2(-w.x / 2.0, fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c2)

func _d_story() -> void:
	var r := minf(size.x, size.y) / 2.0
	var cols := [Color("feda75"), Color("fa7e1e"), Color("d62976"), Color("962fbf"), Color("4f5bd5")]
	for i in 5:
		draw_arc(size / 2.0, r - 2.0, i * TAU / 5.0, (i + 1) * TAU / 5.0 + 0.05, 8, cols[i], 3.0)
	draw_circle(size / 2.0, r - 6.0, Color.BLACK)
	draw_circle(size / 2.0, r - 8.0, c1)
	var f := ThemeDB.fallback_font
	var fs := int(r * 0.9)
	var t := text.substr(0, 1).to_upper()
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(f, size / 2.0 + Vector2(-w.x / 2.0, fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c2)

func _d_photo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i + 7
	var top := Color.from_hsv(rng.randf(), 0.55, 0.95)
	var bot := Color.from_hsv(fmod(top.h + 0.12, 1.0), 0.6, 0.7)
	var pts := _rr(Rect2(Vector2.ZERO, size), 10.0)
	_grad_poly(pts, top, bot)
	draw_circle(Vector2(size.x * rng.randf_range(0.2, 0.8), size.y * 0.3), size.y * 0.12, Color(1, 1, 0.85, 0.9))
	var h1 := PackedVector2Array([Vector2(0, size.y), Vector2(0, size.y * 0.72), Vector2(size.x * 0.3, size.y * 0.55), Vector2(size.x * 0.6, size.y * 0.75), Vector2(size.x, size.y * 0.6), Vector2(size.x, size.y)])
	draw_colored_polygon(h1, bot.darkened(0.35))
	var h2 := PackedVector2Array([Vector2(0, size.y), Vector2(size.x * 0.2, size.y * 0.82), Vector2(size.x * 0.55, size.y * 0.9), Vector2(size.x * 0.8, size.y * 0.8), Vector2(size.x, size.y)])
	draw_colored_polygon(h2, bot.darkened(0.55))

func _d_album() -> void:
	var pts := _rr(Rect2(Vector2.ZERO, size), 12.0)
	_grad_poly(pts, c1, c2, true)
	var c := size / 2.0
	for i in 3:
		draw_arc(c, size.x * (0.16 + i * 0.1), 0, TAU, 28, Color(1, 1, 1, 0.35), 2.0)
	draw_circle(c, size.x * 0.06, Color(1, 1, 1, 0.8))

func _d_status() -> void:
	var cy := size.y / 2.0
	var x := size.x
	x -= 26.0
	draw_rect(Rect2(x, cy - 6, 22, 12), Color(c2, 0.9), false, 1.4)
	draw_rect(Rect2(x + 2, cy - 4, 15.0 * clampf(val, 0.1, 1.0), 8), c1)
	draw_rect(Rect2(x + 22.5, cy - 2.5, 2, 5), c2)
	x -= 24.0
	var cx := x + 9.0
	var by := cy + 6.0
	for r in [4.0, 8.0, 12.0]:
		draw_arc(Vector2(cx, by), r, deg_to_rad(-135), deg_to_rad(-45), 10, c2, 1.6)
	draw_circle(Vector2(cx, by), 1.4, c2)
	x -= 24.0
	for i in 4:
		var bh := 4.0 + i * 3.0
		draw_rect(Rect2(x + i * 5.0, cy + 6.0 - bh, 3, bh), c2 if i < 3 else Color(c2, 0.35))

func _d_heart() -> void:
	var pts := PackedVector2Array()
	for i in 41:
		var t := i * TAU / 40.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(size / 2.0 + Vector2(x, y) * (size.x / 40.0) + Vector2(0, size.y * 0.02))
	if val > 0.5:
		draw_colored_polygon(pts, c2)
	else:
		draw_polyline(pts, c1, 2.0)

func _d_star() -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var r := size.x * (0.46 if i % 2 == 0 else 0.2)
		var a := -PI / 2.0 + i * PI / 5.0
		pts.append(size / 2.0 + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, c1)

func _d_toggle() -> void:
	var pts := _rr(Rect2(Vector2.ZERO, size), size.y / 2.0, 8)
	draw_colored_polygon(pts, Color("5b6270").lerp(c1, val))
	var r := size.y / 2.0 - 3.0
	draw_circle(Vector2(r + 3.0 + (size.x - 2.0 * r - 6.0) * val, size.y / 2.0), r, Color.WHITE)

func _d_app() -> void:
	var s := size.x
	var pts := _rr(Rect2(Vector2.ZERO, size), s * 0.24)
	var W := Color.WHITE
	match app:
		"driver":
			_grad_poly(pts, Color("27d46b"), Color("0c8a45"), true)
			draw_arc(Vector2(s * 0.3, s * 0.68), s * 0.12, 0, TAU, 18, W, 2.4)
			draw_arc(Vector2(s * 0.72, s * 0.68), s * 0.12, 0, TAU, 18, W, 2.4)
			draw_polyline(PackedVector2Array([Vector2(s * 0.3, s * 0.68), Vector2(s * 0.45, s * 0.5), Vector2(s * 0.62, s * 0.5), Vector2(s * 0.72, s * 0.68)]), W, 2.6)
			draw_line(Vector2(s * 0.62, s * 0.5), Vector2(s * 0.66, s * 0.34), W, 2.4)
			draw_rect(Rect2(s * 0.24, s * 0.34, s * 0.2, s * 0.14), W)
		"ig":
			_grad_poly(pts, Color("feda75"), Color("962fbf"), true)
			var inner := _rr(Rect2(s * 0.22, s * 0.22, s * 0.56, s * 0.56), s * 0.16)
			inner.append(inner[0])
			draw_polyline(inner, W, 2.4)
			draw_arc(Vector2(s / 2.0, s / 2.0), s * 0.14, 0, TAU, 20, W, 2.4)
			draw_circle(Vector2(s * 0.68, s * 0.32), s * 0.04, W)
		"wa":
			_grad_poly(pts, Color("3be07a"), Color("11a14a"))
			draw_arc(Vector2(s / 2.0, s * 0.48), s * 0.28, deg_to_rad(-60), deg_to_rad(235), 28, W, 2.8)
			draw_colored_polygon(PackedVector2Array([Vector2(s * 0.28, s * 0.62), Vector2(s * 0.2, s * 0.8), Vector2(s * 0.4, s * 0.74)]), W)
			draw_arc(Vector2(s * 0.5, s * 0.48), s * 0.1, deg_to_rad(20), deg_to_rad(200), 10, W, 3.0)
		"msg":
			_grad_poly(pts, Color("00c6ff"), Color("7b3fe4"), true)
			draw_circle(Vector2(s / 2.0, s * 0.47), s * 0.3, W)
			draw_colored_polygon(PackedVector2Array([Vector2(s * 0.3, s * 0.64), Vector2(s * 0.24, s * 0.82), Vector2(s * 0.46, s * 0.72)]), W)
			draw_colored_polygon(PackedVector2Array([Vector2(s * 0.5, s * 0.28), Vector2(s * 0.36, s * 0.52), Vector2(s * 0.48, s * 0.5), Vector2(s * 0.44, s * 0.68), Vector2(s * 0.64, s * 0.42), Vector2(s * 0.52, s * 0.44)]), Color("5a3fe0"))
		"mail":
			draw_colored_polygon(pts, Color("f4f6f8"))
			draw_rect(Rect2(s * 0.18, s * 0.3, s * 0.64, s * 0.42), Color("ffffff"))
			draw_polyline(PackedVector2Array([Vector2(s * 0.18, s * 0.72), Vector2(s * 0.18, s * 0.32), Vector2(s * 0.5, s * 0.56), Vector2(s * 0.82, s * 0.32), Vector2(s * 0.82, s * 0.72)]), Color("ea4335"), 3.4)
		"store":
			draw_colored_polygon(pts, Color("f4f6f8"))
			var A := Vector2(s * 0.3, s * 0.2)
			var B := Vector2(s * 0.3, s * 0.8)
			var C := Vector2(s * 0.78, s * 0.5)
			var O := Vector2(s * 0.5, s * 0.5)
			draw_colored_polygon(PackedVector2Array([A, B, O]), Color("00a0ff"))
			draw_colored_polygon(PackedVector2Array([A, O, C]), Color("00e07a"))
			draw_colored_polygon(PackedVector2Array([B, C, O]), Color("ff3a44"))
			draw_colored_polygon(PackedVector2Array([O, C, O.lerp(C, 0.5) + Vector2(0, -s * 0.05)]), Color("ffd400"))
		"music":
			_grad_poly(pts, Color("ff6a3d"), Color("e11d74"), true)
			draw_circle(Vector2(s * 0.4, s * 0.7), s * 0.1, W)
			draw_circle(Vector2(s * 0.68, s * 0.62), s * 0.1, W)
			draw_rect(Rect2(s * 0.46, s * 0.28, s * 0.05, s * 0.42), W)
			draw_rect(Rect2(s * 0.74, s * 0.2, s * 0.05, s * 0.42), W)
			draw_colored_polygon(PackedVector2Array([Vector2(s * 0.46, s * 0.28), Vector2(s * 0.79, s * 0.2), Vector2(s * 0.79, s * 0.32), Vector2(s * 0.46, s * 0.4)]), W)
		_:
			draw_colored_polygon(pts, c1)
