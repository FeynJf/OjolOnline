extends Node
# Autoload: data akun, pengaturan, helper UI

const SAVE_PATH := "user://ojol_save.json"
const VERSION := "0.1-beta"
const UPDATE_REPO := "GANTI_USERNAME/ojol-online"  # ganti dgn repo GitHub kamu (untuk cek update)
const START_MONEY := 2000000

const CHARACTERS := [
	{"name": "Budi (Ojol)", "skin": "c68a5b", "shirt": "2e9e4f", "pants": "1d2a44", "hair": "111111", "style": 3},
	{"name": "Siti (Ojol)", "skin": "d9a679", "shirt": "2e9e4f", "pants": "222222", "hair": "1a0f0a", "style": 1},
	{"name": "Agus", "skin": "a8693f", "shirt": "c0392b", "pants": "34495e", "hair": "000000", "style": 2},
	{"name": "Dewi", "skin": "f0c8a0", "shirt": "8e44ad", "pants": "2c3e50", "hair": "3b2314", "style": 1},
	{"name": "Rudi", "skin": "8d5524", "shirt": "f39c12", "pants": "2d3436", "hair": "0a0a0a", "style": 0},
	{"name": "Maya", "skin": "e0ac85", "shirt": "16a085", "pants": "1b1b2f", "hair": "2b1b12", "style": 4},
]

# koordinat chunk "hub" tiap pulau (kelipatan 1000 chunk)
const ISLANDS := {
	"Jawa": Vector2i(0, 0), "Sumatra": Vector2i(-1000, 0), "Bali": Vector2i(1000, 0),
	"Nusa Tenggara": Vector2i(2000, 0), "Maluku": Vector2i(3000, 0), "Papua": Vector2i(4000, 0),
	"Kalimantan": Vector2i(1000, -1000), "Sulawesi": Vector2i(2000, -1000),
}
const TICKET_PRICE := {"kapal": 150000, "pesawat": 600000}

var accounts: Dictionary = {}
var current: String = ""
var settings: Dictionary = {
	"quality": 1, "fps": 60, "joy_size": 170.0, "joy_alpha": 0.55, "sens": 0.006,
	"btn_scale": 1.0, "left_handed": false, "show_fps": false, "layout": {},
}
var layer: CanvasLayer
var font_bold: Font
const ACCENT := Color("00d68f")
const BG_DARK := Color("0b1020")

func _ready() -> void:
	layer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	font_bold = load("res://fonts/Poppins-SemiBold.ttf")
	load_all()
	apply_settings.call_deferred()

func acc() -> Dictionary:
	return accounts.get(current, {})

# ---------- simpan / muat ----------
func load_all() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if j is Dictionary:
			accounts = j.get("accounts", {})
			var s = j.get("settings", {})
			if s is Dictionary:
				settings.merge(s, true)

func save_all() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"accounts": accounts, "settings": settings}))

# ---------- akun ----------
func hash_pw(u: String, p: String) -> String:
	return (u + ":" + p + ":ojol-salt").sha256_text()

func register(u: String, p: String, driver: String) -> String:
	u = u.strip_edges().to_lower()
	if u.length() < 3: return "Username minimal 3 karakter"
	if p.length() < 4: return "Password minimal 4 karakter"
	if driver.strip_edges().length() < 2: return "Isi nama akun driver"
	if accounts.has(u): return "Username sudah dipakai"
	accounts[u] = {
		"pw": hash_pw(u, p), "driver": driver.strip_edges(), "money": START_MONEY,
		"char": 0, "bike_color": "d3202a", "has_phone": false, "tickets": [],
		"island": "Jawa", "pos": [], "earn": 0, "orders": 0, "driver_online": false,
		"phone": {"setup": false, "lang": "Indonesia", "owner": "", "sim": "", "model": "",
			"apps": ["store"], "posts": [], "mails": [], "chats": {}},
	}
	save_all()
	return ""

func login(u: String, p: String) -> bool:
	u = u.strip_edges().to_lower()
	if accounts.has(u) and accounts[u].pw == hash_pw(u, p):
		current = u
		return true
	return false

# ---------- pengaturan ----------
func apply_settings() -> void:
	Engine.max_fps = int(settings.fps)
	var vp := get_viewport()
	match int(settings.quality):
		0:
			vp.scaling_3d_scale = 0.6
			vp.msaa_3d = Viewport.MSAA_DISABLED
		1:
			vp.scaling_3d_scale = 0.8
			vp.msaa_3d = Viewport.MSAA_DISABLED
		_:
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X

func check_update(cb: Callable) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r, code, _h, body):
		http.queue_free()
		if code != 200:
			cb.call("Tidak bisa cek update (kode %d). Cek internet & UPDATE_REPO." % code)
			return
		var j = JSON.parse_string(body.get_string_from_utf8())
		var tag := ""
		if j is Dictionary:
			tag = str(j.get("tag_name", ""))
		if tag == "" or tag == VERSION or tag == "v" + VERSION:
			cb.call("Game sudah versi terbaru (" + VERSION + ")")
		else:
			cb.call("Update tersedia: " + tag + " — unduh di GitHub Releases"))
	http.request("https://api.github.com/repos/%s/releases/latest" % UPDATE_REPO)

# ---------- helper UI ----------
func panel_box(c: Color, r: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(12)
	s.border_color = Color(1, 1, 1, 0.10)
	s.set_border_width_all(1)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s

# panel kaca (glassmorphism) untuk kartu/popup premium
func glass(c: Color = Color(0.06, 0.08, 0.14, 0.88), r: int = 26) -> StyleBoxFlat:
	var s := panel_box(c, r)
	s.border_color = Color(1, 1, 1, 0.14)
	s.set_border_width_all(1)
	s.shadow_size = 16
	s.shadow_offset = Vector2(0, 6)
	s.set_content_margin_all(18)
	return s

func make_btn(t: String, cb: Callable, h: float = 56.0, col: Color = Color("00b87c"), fs: int = 22) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", fs)
	if font_bold: b.add_theme_font_override("font", font_bold)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var c := col
		if st == "pressed": c = col.darkened(0.3)
		elif st == "hover": c = col.lightened(0.08)
		elif st == "disabled": c = Color(0.25, 0.27, 0.32)
		var sb := panel_box(c, int(minf(h * 0.38, 22.0)))
		sb.border_color = Color(1, 1, 1, 0.18) if st != "pressed" else Color(1, 1, 1, 0.05)
		b.add_theme_stylebox_override(st, sb)
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.button_down.connect(func(): create_tween().tween_property(b, "scale", Vector2(0.94, 0.94), 0.07))
	b.button_up.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK))
	b.pressed.connect(cb)
	return b

# animasi masuk: geser + fade
func pop_in(c: Control, delay: float = 0.0, from: Vector2 = Vector2(0, 30)) -> void:
	c.modulate.a = 0.0
	var target := c.position
	c.position = target + from
	var tw := create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.35).set_delay(delay)
	tw.tween_property(c, "position", target, 0.45).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# helper penempatan tanpa bergantung ukuran parent (anchor + offset eksplisit)
# corner: "tl","tr","bl","br","tc","bc"
func place(c: Control, corner: String, w: float, h: float, mx: float = 20.0, my: float = 20.0) -> void:
	c.anchor_left = 1.0 if corner in ["tr", "br"] else (0.5 if corner in ["tc", "bc"] else 0.0)
	c.anchor_right = c.anchor_left
	c.anchor_top = 1.0 if corner in ["bl", "br", "bc"] else 0.0
	c.anchor_bottom = c.anchor_top
	match corner:
		"tl", "bl": c.offset_left = mx
		"tr", "br": c.offset_left = -(w + mx)
		_: c.offset_left = -w / 2.0
	c.offset_right = c.offset_left + w
	if corner in ["tl", "tr", "tc"]: c.offset_top = my
	else: c.offset_top = -(h + my)
	c.offset_bottom = c.offset_top + h
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if corner in ["tr", "br"] else Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if corner in ["bl", "br", "bc"] else Control.GROW_DIRECTION_END

func rupiah(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "." + out
	return "Rp " + ("-" if n < 0 else "") + out

func toast(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_stylebox_override("normal", glass(Color(0.05, 0.07, 0.12, 0.92), 18))
	if font_bold: l.add_theme_font_override("font", font_bold)
	layer.add_child(l)
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	l.position = Vector2((vp.x - l.size.x) / 2.0, vp.y * 0.12)
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
