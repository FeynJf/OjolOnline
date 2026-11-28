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

func _ready() -> void:
	layer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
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
		"char": 0, "bike_color": "2e9e4f", "has_phone": false, "tickets": [],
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
	return s

func make_btn(t: String, cb: Callable, h: float = 56.0, col: Color = Color("2e9e4f"), fs: int = 24) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", fs)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var c := col
		if st == "pressed": c = col.darkened(0.3)
		elif st == "hover": c = col.lightened(0.1)
		elif st == "disabled": c = Color(0.3, 0.3, 0.33)
		b.add_theme_stylebox_override(st, panel_box(c, 14))
	b.pressed.connect(cb)
	return b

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
	l.add_theme_stylebox_override("normal", panel_box(Color(0, 0, 0, 0.82), 14))
	layer.add_child(l)
	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	l.position = Vector2((vp.x - l.size.x) / 2.0, vp.y * 0.12)
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
