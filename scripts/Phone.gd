extends Control
# HP dalam game: setup (bahasa, nama, SIM), Store App (unduh aplikasi + tiket), Driver Online, IG, WA, Messenger, Gmail, Music

var world
var ph: Dictionary
var content: VBoxContainer
var scroll: ScrollContainer
var frame: PanelContainer
var clock: Label
var status_r: Label
var hist: Array = []
var cur := ""
var cur_arg = null
var setup_step := 0
var tmp_lang := "Indonesia"
var tmp_name := ""
var audio: AudioStreamPlayer
var playing := ""

const APPS := [
	{"id": "driver", "name": "Driver Online", "tag": "OJ", "color": "1fa34a"},
	{"id": "ig", "name": "Instagram", "tag": "IG", "color": "c13584"},
	{"id": "wa", "name": "WhatsApp", "tag": "WA", "color": "25a244"},
	{"id": "msg", "name": "Messenger", "tag": "MS", "color": "0084ff"},
	{"id": "mail", "name": "Gmail", "tag": "GM", "color": "ea4335"},
	{"id": "store", "name": "Store App", "tag": "ST", "color": "4285f4"},
	{"id": "music", "name": "Music", "tag": "MU", "color": "ff5722"},
]
const CONTACTS := {
	"wa": ["Mama", "Bang Joko (Koordinator)", "Siti", "Grup Ojol Nusantara"],
	"msg": ["Budi", "Dewi", "Pak RT", "Teman Kuliah"],
}
const REPLIES := ["Siap!", "Oke, nanti kabari ya", "Hahaha bisa aja", "Lagi dimana sekarang?", "Semangat narik hari ini!",
	"Jangan lupa makan ya", "Wah mantap", "Nanti malam kumpul ya", "Hati-hati di jalan"]
const OPERATORS := ["Telkomsel", "XL", "Indosat", "Tri", "by.U"]
const LANGS := ["Indonesia", "English", "Jawa", "Sunda"]
const TRACKS := ["Lagu Santai", "Semangat Narik", "Malam di Jalan"]
const SIM_PRICE := 25000

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var h := get_viewport_rect().size.y * 0.94
	frame = PanelContainer.new()
	frame.custom_minimum_size = Vector2(h * 0.54, h)
	cc.add_child(frame)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	frame.add_child(v)
	var sb := HBoxContainer.new()
	clock = Label.new()
	clock.add_theme_font_size_override("font_size", 18)
	clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_r = Label.new()
	status_r.add_theme_font_size_override("font_size", 18)
	sb.add_child(clock)
	sb.add_child(status_r)
	v.add_child(sb)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	v.add_child(nav)
	for pair in [["<  KEMBALI", _back], ["HOME", _home], ["TUTUP HP", close_phone]]:
		var b := Global.make_btn(pair[0], pair[1], 44, Color("2a2f3a"), 16)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_child(b)
	audio = AudioStreamPlayer.new()
	add_child(audio)

func _process(_d: float) -> void:
	if visible and clock:
		var t := Time.get_time_dict_from_system()
		clock.text = "%02d:%02d" % [t.hour, t.minute]
		status_r.text = ("%s  " % ph.sim if ph.sim != "" else "Tanpa SIM  ") + "100%"

func open_phone() -> void:
	ph = Global.acc().phone
	var col := Color(str(ph.get("color", "3498db")))
	frame.add_theme_stylebox_override("panel", _phone_style(col))
	visible = true
	hist.clear()
	cur = ""
	if not ph.setup:
		setup_step = 0
		go("setup")
	else:
		go("home")

func _phone_style(col: Color) -> StyleBoxFlat:
	var s := Global.panel_box(Color("0d1117"), 36)
	s.border_color = col
	s.set_border_width_all(7)
	s.set_content_margin_all(16)
	return s

func close_phone() -> void:
	visible = false
	Global.save_all()
	world.on_phone_closed()

func _home() -> void:
	if ph.setup:
		hist.clear()
		go("home", null, false)

func _back() -> void:
	if hist.size() > 0:
		var h = hist.pop_back()
		go(h[0], h[1], false)
	elif cur != "home" and ph.setup:
		go("home", null, false)

func go(id: String, arg = null, push: bool = true) -> void:
	if push and cur != "":
		hist.append([cur, cur_arg])
	cur = id
	cur_arg = arg
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	call("s_" + id)
	scroll.scroll_vertical = 0

# ---------- helper ----------
func lbl(t: String, sz: int = 20, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(l)
	return l

func btn(t: String, cb: Callable, col: Color = Color("2e9e4f"), h: float = 50.0, parent: Node = null) -> Button:
	var b := Global.make_btn(t, cb, h, col, 18)
	(parent if parent else content).add_child(b)
	return b

func header(t: String, col: Color) -> void:
	var l := lbl(t, 26)
	l.add_theme_stylebox_override("normal", Global.panel_box(col, 12))

func card() -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Global.panel_box(Color("1a212c"), 14))
	content.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	return v

func clbl(parent: Control, t: String, sz: int = 18, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l

func money() -> int:
	return int(Global.acc().money)

func pay(n: int) -> bool:
	var a := Global.acc()
	if int(a.money) < n:
		Global.toast("Saldo tidak cukup")
		return false
	a.money = int(a.money) - n
	Global.save_all()
	world._update_hud()
	return true

# ---------- setup awal ----------
func s_setup() -> void:
	header("Pengaturan Awal", Color("1f6feb"))
	match setup_step:
		0:
			lbl("Langkah 1/3 — Pilih bahasa")
			var o := OptionButton.new()
			for n in LANGS: o.add_item(n)
			o.custom_minimum_size.y = 50
			o.item_selected.connect(func(i): tmp_lang = LANGS[i])
			content.add_child(o)
			btn("LANJUT", func(): setup_step = 1; go("setup", null, false))
		1:
			lbl("Langkah 2/3 — Masukkan nama pemilik HP")
			var le := LineEdit.new()
			le.text = Global.acc().driver
			le.custom_minimum_size.y = 50
			le.text_changed.connect(func(t): tmp_name = t)
			tmp_name = le.text
			content.add_child(le)
			btn("LANJUT", func():
				if tmp_name.strip_edges().length() < 2:
					Global.toast("Isi nama dulu")
					return
				setup_step = 2
				go("setup", null, false))
		2:
			lbl("Langkah 3/3 — Beli SIM-card (%s)" % Global.rupiah(SIM_PRICE))
			lbl("Saldo: " + Global.rupiah(money()), 18, Color("5ee08a"))
			for op in OPERATORS:
				btn("Beli SIM " + op, func():
					if pay(SIM_PRICE):
						ph.lang = tmp_lang
						ph.owner = tmp_name.strip_edges()
						ph.sim = op
						_finish_setup(), Color("2e86de"))

func _finish_setup() -> void:
	ph.setup = true
	ph.posts = [
		{"a": "Rina", "t": "Pagi di Jakarta! Macet seperti biasa", "l": 24, "liked": false},
		{"a": "Dimas", "t": "Orderan lancar hari ini, alhamdulillah", "l": 58, "liked": false},
		{"a": "Putri", "t": "Kopi dulu sebelum narik", "l": 31, "liked": false},
	]
	ph.mails = [
		{"f": "Store App", "s": "Selamat datang!", "b": "Halo %s, HP kamu siap dipakai. Buka Store App untuk memasang Driver Online dan aplikasi lainnya." % ph.owner},
		{"f": "Driver Online", "s": "Daftar jadi mitra driver", "b": "Pasang aplikasi Driver Online di Store App, lalu tekan ONLINE untuk mulai menerima orderan."},
	]
	Global.save_all()
	Global.toast("HP aktif! Pasang aplikasi lewat Store App")
	go("home", null, false)

# ---------- beranda ----------
func s_home() -> void:
	var l := lbl("Halo, %s" % ph.owner, 24)
	l.add_theme_color_override("font_color", Color("9fd3ff"))
	lbl("Saldo: " + Global.rupiah(money()), 20, Color("5ee08a"))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	content.add_child(g)
	for app in APPS:
		if not (app.id in ph.apps): continue
		var v := VBoxContainer.new()
		var b := Global.make_btn(app.tag, func(): go(app.id), 90, Color(app.color), 28)
		b.custom_minimum_size.x = 90
		v.add_child(b)
		var n := Label.new()
		n.text = app.name
		n.add_theme_font_size_override("font_size", 14)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.custom_minimum_size.x = 90
		v.add_child(n)
		g.add_child(v)

# ---------- Store App ----------
func s_store() -> void:
	header("Store App", Color("4285f4"))
	var h := HBoxContainer.new()
	content.add_child(h)
	for pair in [["Aplikasi", "apps"], ["Tiket", "tix"]]:
		var b := btn(pair[0], func(): go("store", pair[1], false), Color("2a3b55"), 44, h)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if cur_arg == "tix":
		_store_tickets()
	else:
		_store_apps()

func _store_apps() -> void:
	for app in APPS:
		if app.id == "store": continue
		var c := card()
		clbl(c, app.name, 22)
		var installed: bool = app.id in ph.apps
		var b := btn("TERPASANG" if installed else "PASANG (gratis)", func(): _install(app), Color(app.color), 44, c)
		b.disabled = installed

func _install(app: Dictionary) -> void:
	Global.toast("Mengunduh " + str(app.name) + "...")
	await get_tree().create_timer(1.6).timeout
	if not (app.id in ph.apps):
		ph.apps.append(app.id)
	Global.save_all()
	Global.toast(str(app.name) + " terpasang")
	if cur == "store":
		go("store", "apps", false)

func _store_tickets() -> void:
	var a := Global.acc()
	lbl("Saldo: " + Global.rupiah(money()), 18, Color("5ee08a"))
	lbl("Tiket kamu: %d (pakai di Pelabuhan / Bandara)" % a.tickets.size(), 18)
	for isl in Global.ISLANDS:
		if isl == a.island: continue
		var c := card()
		clbl(c, "Tujuan: " + isl, 22)
		for kind in ["kapal", "pesawat"]:
			var price: int = Global.TICKET_PRICE[kind]
			btn("%s  %s" % [kind.capitalize(), Global.rupiah(price)], func():
				if pay(price):
					a.tickets.append({"type": kind, "dest": isl})
					Global.save_all()
					Global.toast("Tiket %s ke %s dibeli" % [kind, isl])
					go("store", "tix", false), Color("2e86de") if kind == "kapal" else Color("8e44ad"), 44, c)

# ---------- Driver Online ----------
func s_driver() -> void:
	var a := Global.acc()
	header("Driver Online", Color("1fa34a"))
	lbl("Mitra: " + str(a.driver), 22)
	var online: bool = a.driver_online
	lbl("Status: " + ("ONLINE — menunggu orderan" if online else "OFFLINE"), 20, Color("5ee08a") if online else Color("ff7675"))
	btn("MATIKAN (OFFLINE)" if online else "AKTIFKAN (ONLINE)", func():
		world.set_online(not online)
		go("driver", null, false), Color("c0392b") if online else Color("1fa34a"), 60)
	var c := card()
	clbl(c, "Orderan selesai: %d" % a.orders, 20)
	clbl(c, "Total pendapatan: " + Global.rupiah(int(a.earn)), 20)
	lbl("Tutup HP lalu berkendara. Orderan akan muncul di layar; tekan TERIMA lalu ikuti tiang kuning ke tujuan.", 16, Color(1, 1, 1, 0.7))

# ---------- Instagram ----------
func s_ig() -> void:
	header("Instagram", Color("c13584"))
	var le := LineEdit.new()
	le.placeholder_text = "Tulis caption..."
	le.custom_minimum_size.y = 48
	content.add_child(le)
	btn("POSTING", func():
		if le.text.strip_edges() == "": return
		ph.posts.push_front({"a": ph.owner, "t": le.text, "l": 0, "liked": false})
		Global.save_all()
		go("ig", null, false), Color("c13584"), 44)
	for p in ph.posts:
		var c := card()
		clbl(c, str(p.a), 20, Color("ffb3de"))
		clbl(c, str(p.t), 18)
		btn("%s  %d" % ["SUKA ✓" if p.liked else "SUKA", int(p.l) + (1 if p.liked else 0)], func():
			p.liked = not p.liked
			go("ig", null, false), Color("3b2a40"), 40, c)

# ---------- WhatsApp / Messenger ----------
func s_wa() -> void: _chat_list("wa", "WhatsApp", Color("25a244"))
func s_msg() -> void: _chat_list("msg", "Messenger", Color("0084ff"))

func _chat_list(app: String, title: String, col: Color) -> void:
	header(title, col)
	for n in CONTACTS[app]:
		btn(n, func(): go("chat", [app, n]), Color("1f2a38"), 54)

func s_chat() -> void:
	var app: String = cur_arg[0]
	var who: String = cur_arg[1]
	var key := app + ":" + who
	var chats: Dictionary = ph.chats
	if not chats.has(key): chats[key] = [{"me": false, "t": "Halo " + str(ph.owner) + "!"}]
	header(who, Color("1f2a38"))
	for m in chats[key]:
		var l := lbl(str(m.t), 18)
		l.add_theme_stylebox_override("normal", Global.panel_box(Color("1f6b46") if m.me else Color("2a2f3a"), 12))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if m.me else HORIZONTAL_ALIGNMENT_LEFT
	var le := LineEdit.new()
	le.placeholder_text = "Ketik pesan..."
	le.custom_minimum_size.y = 48
	content.add_child(le)
	btn("KIRIM", func():
		if le.text.strip_edges() == "": return
		chats[key].append({"me": true, "t": le.text})
		go("chat", cur_arg, false)
		await get_tree().create_timer(1.2).timeout
		chats[key].append({"me": false, "t": REPLIES[randi() % REPLIES.size()]})
		Global.save_all()
		if cur == "chat" and cur_arg[1] == who:
			go("chat", cur_arg, false)
			await get_tree().process_frame
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value), Color("2e9e4f"), 46)

# ---------- Gmail ----------
func s_mail() -> void:
	header("Gmail", Color("ea4335"))
	if ph.mails.is_empty():
		lbl("Kotak masuk kosong")
	for i in ph.mails.size():
		var m: Dictionary = ph.mails[i]
		btn("%s\n%s" % [m.f, m.s], func(): go("mail_open", i), Color("1f2a38"), 66)

func s_mail_open() -> void:
	var m: Dictionary = ph.mails[int(cur_arg)]
	header(str(m.s), Color("ea4335"))
	lbl("Dari: " + str(m.f), 18, Color("ffb3ab"))
	lbl(str(m.b), 20)

# ---------- Music ----------
func s_music() -> void:
	header("Music", Color("ff5722"))
	lbl("Taruh file .ogg bernama sesuai judul di folder audio/ (mis. audio/Lagu Santai.ogg) lalu build ulang.", 15, Color(1, 1, 1, 0.65))
	for t in TRACKS:
		btn(("BERHENTI: " if playing == t else "PUTAR: ") + t, func(): _play(t), Color("3b2a22"), 52)

func _play(t: String) -> void:
	if playing == t:
		audio.stop()
		playing = ""
	else:
		var p := "res://audio/%s.ogg" % t
		if ResourceLoader.exists(p):
			audio.stream = load(p)
			audio.play()
			playing = t
		else:
			Global.toast("File musik belum ada: " + p)
	go("music", null, false)
