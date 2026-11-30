extends Control
# HP dalam game 1.1 — tampilan ala smartphone asli (bezel, punch-hole, status bar, wallpaper, dock, navigasi)

var world
var ph: Dictionary
var screen_bg: AppIcon
var status: AppIcon
var content: VBoxContainer
var footer: VBoxContainer
var scroll: ScrollContainer
var dock: HBoxContainer
var clock: Label
var hist: Array = []
var cur := ""
var cur_arg = null
var setup_step := 0
var tmp_lang := "Indonesia"
var tmp_name := ""
var audio: AudioStreamPlayer
var playing := ""
var prog: ProgressBar
var T := {"fg": Color.WHITE, "sub": Color(1, 1, 1, 0.6), "card": Color("1b2230")}

const APPS := [
	{"id": "driver", "name": "Driver Online"}, {"id": "wa", "name": "WhatsApp"}, {"id": "ig", "name": "Instagram"},
	{"id": "msg", "name": "Messenger"}, {"id": "mail", "name": "Gmail"}, {"id": "store", "name": "Store App"}, {"id": "music", "name": "Music"},
]
const DOCK_PRIORITY := ["driver", "wa", "ig", "store"]
const CONTACTS := {
	"wa": ["Mama", "Bang Joko (Koordinator)", "Siti", "Grup Ojol Nusantara"],
	"msg": ["Budi", "Dewi", "Pak RT", "Teman Kuliah"],
}
const REPLIES := ["Siap!", "Oke, nanti kabari ya", "Hahaha bisa aja", "Lagi dimana sekarang?", "Semangat narik hari ini!",
	"Jangan lupa makan ya", "Wah mantap", "Nanti malam kumpul ya", "Hati-hati di jalan"]
const OPS := {"Telkomsel": Color("e60012"), "XL": Color("0a5ec0"), "Indosat": Color("f6b800"), "Tri": Color("a0258f"), "by.U": Color("00b8d4")}
const LANGS := ["Indonesia", "English", "Jawa", "Sunda"]
const TRACKS := [["Lagu Santai", "Ojol Beats"], ["Semangat Narik", "Ojol Beats"], ["Malam di Jalan", "Night Rider"]]
const AV_COLS := [Color("e67e22"), Color("16a085"), Color("8e44ad"), Color("c0392b"), Color("2980b9"), Color("d35400"), Color("27ae60")]
const SIM_PRICE := 25000

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var h := get_viewport_rect().size.y * 0.95
	var w := h * 0.49
	var frame := PanelContainer.new()
	frame.name = "Frame"
	cc.add_child(frame)
	var root := Control.new()
	root.custom_minimum_size = Vector2(w, h)
	frame.add_child(root)
	screen_bg = AppIcon.new("screen")
	screen_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(screen_bg)
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mc.add_theme_constant_override("margin_left", 14)
	mc.add_theme_constant_override("margin_right", 14)
	mc.add_theme_constant_override("margin_top", 8)
	mc.add_theme_constant_override("margin_bottom", 6)
	root.add_child(mc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	mc.add_child(v)
	var sb := HBoxContainer.new()
	sb.custom_minimum_size.y = 26
	v.add_child(sb)
	clock = Label.new()
	clock.add_theme_font_size_override("font_size", 14)
	clock.add_theme_font_override("font", Global.font_bold)
	clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.add_child(clock)
	status = AppIcon.new("status")
	status.custom_minimum_size = Vector2(86, 24)
	sb.add_child(status)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	footer = VBoxContainer.new()
	v.add_child(footer)
	dock = HBoxContainer.new()
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_theme_constant_override("separation", 18)
	v.add_child(dock)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 34)
	v.add_child(nav)
	for pair in [["navback", _back], ["navhome", _home], ["navpower", close_phone]]:
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size = Vector2(54, 30)
		b.pressed.connect(pair[1])
		var ic := AppIcon.new(pair[0])
		ic.c1 = Color(1, 1, 1, 0.85)
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(ic)
		nav.add_child(b)
	var hole := AppIcon.new("hole")
	hole.size = Vector2(13, 13)
	hole.position = Vector2(w / 2.0 - 6.5, 14)
	root.add_child(hole)
	audio = AudioStreamPlayer.new()
	add_child(audio)

func _process(_d: float) -> void:
	if not visible or clock == null or ph.is_empty(): return
	var t := Time.get_time_dict_from_system()
	clock.text = "%02d:%02d" % [t.hour, t.minute]
	clock.add_theme_color_override("font_color", T.fg)
	status.c1 = Color("5ee08a")
	status.c2 = T.fg
	status.val = 0.85
	status.queue_redraw()
	if prog and is_instance_valid(prog) and audio.playing and audio.stream:
		prog.value = audio.get_playback_position() / maxf(audio.stream.get_length(), 1.0) * 100.0

func _frame_style(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("050507")
	s.set_corner_radius_all(46)
	s.border_color = col.lightened(0.1)
	s.set_border_width_all(6)
	s.set_content_margin_all(5)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 24
	return s

func open_phone() -> void:
	ph = Global.acc().phone
	var col := Color(str(ph.get("color", "3498db")))
	(get_node("CenterContainer/Frame") if has_node("CenterContainer/Frame") else _find_frame()).add_theme_stylebox_override("panel", _frame_style(col))
	visible = true
	hist.clear()
	cur = ""
	audio.stop()
	playing = ""
	if not ph.setup:
		setup_step = 0
		go("setup")
	else:
		go("home")
	var fr := _find_frame()
	fr.pivot_offset = fr.size / 2.0
	fr.scale = Vector2(0.9, 0.9)
	fr.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fr, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(fr, "modulate:a", 1.0, 0.2)

func _find_frame() -> Control:
	return find_child("Frame", true, false) as Control

func close_phone() -> void:
	visible = false
	audio.stop()
	playing = ""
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
	prog = null
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	for c in footer.get_children():
		footer.remove_child(c)
		c.queue_free()
	for c in dock.get_children():
		dock.remove_child(c)
		c.queue_free()
	call("s_" + id)
	scroll.scroll_vertical = 0
	content.modulate.a = 0.0
	create_tween().tween_property(content, "modulate:a", 1.0, 0.18)

# ---------- helper UI ----------
func _theme(c1: Color, c2: Color, fg: Color = Color.WHITE, sub: Color = Color(1, 1, 1, 0.6), card: Color = Color("1b2230")) -> void:
	screen_bg.c1 = c1
	screen_bg.c2 = c2
	screen_bg.queue_redraw()
	T = {"fg": fg, "sub": sub, "card": card}

func lbl(t: String, sz: int = 15, col: Variant = null, bold: bool = false, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col if col != null else T.fg)
	if bold: l.add_theme_font_override("font", Global.font_bold)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(parent if parent else content).add_child(l)
	return l

func btn(t: String, cb: Callable, col: Color = Color("00b87c"), h: float = 42.0, parent: Node = null, fs: int = 15) -> Button:
	var b := Global.make_btn(t, cb, h, col, fs)
	(parent if parent else content).add_child(b)
	return b

func card(parent: Node = null, col: Variant = null, rad: int = 18) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := Global.panel_box(col if col != null else T.card, rad)
	sb.shadow_size = 3
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	(parent if parent else content).add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	return v

func avatar(name: String, sz: float, parent: Node) -> AppIcon:
	var av := AppIcon.new("avatar")
	av.c1 = AV_COLS[absi(hash(name)) % AV_COLS.size()]
	av.c2 = Color.WHITE
	av.text = name
	av.custom_minimum_size = Vector2(sz, sz)
	parent.add_child(av)
	return av

func app_btn(id: String, sz: float, cb: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(sz, sz)
	b.pressed.connect(cb)
	var ic := AppIcon.new("app", id)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ic)
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.button_down.connect(func(): create_tween().tween_property(b, "scale", Vector2(0.88, 0.88), 0.06))
	b.button_up.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK))
	parent.add_child(b)
	return b

func icon_btn(kind: String, sz: float, cb: Callable, parent: Node, col: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(sz, sz)
	b.pressed.connect(cb)
	var ic := AppIcon.new(kind)
	ic.c1 = col
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ic)
	parent.add_child(b)
	return b

func bar(title: String, back: bool = true, right: Control = null) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	content.add_child(h)
	if back:
		var b := Button.new()
		b.text = "‹"
		b.flat = true
		b.add_theme_font_size_override("font_size", 30)
		b.add_theme_color_override("font_color", T.fg)
		b.custom_minimum_size = Vector2(30, 36)
		b.pressed.connect(_back)
		h.add_child(b)
	var l := lbl(title, 21, null, true, h)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if right: h.add_child(right)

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

func _stub() -> void:
	pass

# ---------- setup awal (seperti HP baru) ----------
func s_setup() -> void:
	_theme(Color("0d1b3a"), Color("05070f"))
	lbl(" ", 14)
	var steps := HBoxContainer.new()
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	steps.add_theme_constant_override("separation", 6)
	content.add_child(steps)
	for i in 4:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(26 if i == setup_step else 8, 8)
		dot.add_theme_stylebox_override("panel", Global.panel_box(Global.ACCENT if i <= setup_step else Color(1, 1, 1, 0.25), 6))
		steps.add_child(dot)
	match setup_step:
		0:
			lbl("Selamat Datang", 28, null, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl("Pilih bahasa untuk memulai", 14, T.sub).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for l in LANGS:
				var sel: bool = l == tmp_lang
				btn(l + ("   ✓" if sel else ""), func(): tmp_lang = l; go("setup", null, false), Global.ACCENT if sel else Color("222b3d"), 48)
			btn("LANJUT", func(): setup_step = 1; go("setup", null, false), Color("2e86de"), 50)
		1:
			lbl("Siapa namamu?", 26, null, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl("Nama ini tampil di HP dan aplikasi", 14, T.sub).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var le := LineEdit.new()
			le.text = tmp_name if tmp_name != "" else str(Global.acc().driver)
			le.custom_minimum_size.y = 50
			le.add_theme_font_size_override("font_size", 18)
			le.text_changed.connect(func(t): tmp_name = t)
			tmp_name = le.text
			content.add_child(le)
			btn("LANJUT", func():
				if tmp_name.strip_edges().length() < 2:
					Global.toast("Isi nama dulu")
					return
				setup_step = 2
				go("setup", null, false), Color("2e86de"), 50)
		2:
			lbl("Pasang SIM-card", 26, null, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl("Harga %s • Saldo %s" % [Global.rupiah(SIM_PRICE), Global.rupiah(money())], 13, Global.ACCENT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for op in OPS:
				var c := card(null, Color("171f2e"))
				var h := HBoxContainer.new()
				h.add_theme_constant_override("separation", 10)
				c.add_child(h)
				var av := AppIcon.new("avatar")
				av.c1 = OPS[op]
				av.c2 = Color.WHITE
				av.text = op
				av.custom_minimum_size = Vector2(40, 40)
				h.add_child(av)
				var nl := lbl(op, 17, null, true, h)
				nl.autowrap_mode = TextServer.AUTOWRAP_OFF
				btn("BELI", func():
					if pay(SIM_PRICE):
						ph.lang = tmp_lang
						ph.owner = tmp_name.strip_edges()
						ph.sim = op
						setup_step = 3
						go("setup", null, false), OPS[op].darkened(0.15), 36, h, 13)
		3:
			lbl("Menyiapkan HP…", 24, null, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var pb := ProgressBar.new()
			pb.custom_minimum_size.y = 12
			pb.show_percentage = false
			content.add_child(pb)
			var tw := create_tween()
			tw.tween_property(pb, "value", 100.0, 1.6)
			tw.tween_callback(_finish_setup)

func _finish_setup() -> void:
	ph.setup = true
	ph.posts = [
		{"a": "Rina", "t": "Pagi di Jakarta! Macet seperti biasa", "l": 24, "liked": false},
		{"a": "Dimas", "t": "Orderan lancar hari ini, alhamdulillah", "l": 58, "liked": false},
		{"a": "Putri", "t": "Kopi dulu sebelum narik", "l": 31, "liked": false},
	]
	ph.mails = [
		{"f": "Store App", "s": "Selamat datang!", "b": "Halo %s, HP kamu siap dipakai. Buka Store App untuk memasang Driver Online dan aplikasi lainnya." % ph.owner},
		{"f": "Driver Online", "s": "Daftar jadi mitra driver", "b": "Pasang aplikasi Driver Online di Store App, lalu geser tombol ONLINE untuk mulai menerima orderan."},
	]
	Global.save_all()
	Global.toast("HP aktif! Pasang aplikasi lewat Store App")
	go("home", null, false)

# ---------- beranda ----------
func s_home() -> void:
	var col := Color(str(ph.get("color", "3498db")))
	_theme(col.darkened(0.55), col.darkened(0.85), Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.12))
	var t := Time.get_time_dict_from_system()
	var d := Time.get_date_dict_from_system()
	var days := ["Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu"]
	lbl("%02d:%02d" % [t.hour, t.minute], 58, Color.WHITE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl("%s, %d" % [days[d.weekday], d.day], 15, Color(1, 1, 1, 0.8)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var w := card(null, Color(1, 1, 1, 0.12), 22)
	lbl("Saldo " + str(ph.get("sim", "")), 12, Color(1, 1, 1, 0.7), false, w)
	lbl(Global.rupiah(money()), 24, Global.ACCENT, true, w)
	lbl("Halo, %s" % ph.owner, 12, Color(1, 1, 1, 0.7), false, w)
	lbl(" ", 6)
	var inst: Array = ph.apps
	var in_dock: Array = []
	for id in DOCK_PRIORITY:
		if id in inst and in_dock.size() < 4: in_dock.append(id)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 14)
	content.add_child(g)
	for app in APPS:
		if not (app.id in inst) or app.id in in_dock: continue
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		app_btn(app.id, 58, func(): go(app.id), vb)
		var n := Label.new()
		n.text = app.name
		n.add_theme_font_size_override("font_size", 10)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		n.custom_minimum_size.x = 60
		vb.add_child(n)
		g.add_child(vb)
	# dock
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", Global.panel_box(Color(1, 1, 1, 0.14), 28))
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock.add_child(dp)
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	var dh := HBoxContainer.new()
	dh.alignment = BoxContainer.ALIGNMENT_CENTER
	dh.add_theme_constant_override("separation", 14)
	dp.add_child(dh)
	for id in in_dock:
		app_btn(id, 54, func(): go(id), dh)

# ---------- Store App ----------
func s_store() -> void:
	_theme(Color("11151c"), Color("0b0e13"), Color("eef2f7"), Color("8b95a5"), Color("1a202a"))
	var sr := PanelContainer.new()
	sr.add_theme_stylebox_override("panel", Global.panel_box(Color("202734"), 24))
	var sh := HBoxContainer.new()
	sr.add_child(sh)
	var si := AppIcon.new("search")
	si.c1 = T.sub
	si.custom_minimum_size = Vector2(22, 22)
	sh.add_child(si)
	lbl("Cari aplikasi & tiket", 14, T.sub, false, sh)
	content.add_child(sr)
	var tabs := HBoxContainer.new()
	content.add_child(tabs)
	for pair in [["Aplikasi", "apps"], ["Tiket", "tix"]]:
		var act: bool = (cur_arg == pair[1]) or (cur_arg == null and pair[1] == "apps")
		btn(pair[0], func(): go("store", pair[1], false), Global.ACCENT if act else Color("202734"), 38, tabs, 14).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if cur_arg == "tix":
		_store_tickets()
	else:
		_store_apps()

func _store_apps() -> void:
	lbl("Direkomendasikan untukmu", 16, null, true)
	for app in APPS:
		if app.id == "store": continue
		var c := card()
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		c.add_child(h)
		var ic := AppIcon.new("app", app.id)
		ic.custom_minimum_size = Vector2(52, 52)
		h.add_child(ic)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 0)
		h.add_child(vb)
		lbl(app.name, 15, null, true, vb)
		lbl("Ojol Studio • Gratis", 11, T.sub, false, vb)
		var rh := HBoxContainer.new()
		vb.add_child(rh)
		var st := AppIcon.new("star")
		st.c1 = Color("ffc107")
		st.custom_minimum_size = Vector2(12, 12)
		rh.add_child(st)
		lbl(" 4.%d" % (5 + absi(hash(app.id)) % 5), 11, T.sub, false, rh)
		var installed: bool = app.id in ph.apps
		var b := btn("BUKA" if installed else "PASANG", func():
			if installed: go(app.id)
			else: _install(app), Color("2a3344") if installed else Global.ACCENT, 34, h, 12)
		b.custom_minimum_size.x = 76

func _install(app: Dictionary) -> void:
	Global.toast("Mengunduh " + str(app.name) + "…")
	await get_tree().create_timer(1.6).timeout
	if not (app.id in ph.apps):
		ph.apps.append(app.id)
	Global.save_all()
	Global.toast(str(app.name) + " terpasang")
	if cur == "store" and visible:
		go("store", "apps", false)

func _store_tickets() -> void:
	var a := Global.acc()
	lbl("Tiket kamu: %d  •  Saldo %s" % [a.tickets.size(), Global.rupiah(money())], 13, Global.ACCENT)
	lbl("Gunakan di Pelabuhan (kapal) atau Bandara (pesawat) di pusat kota.", 12, T.sub)
	for isl in Global.ISLANDS:
		if isl == a.island: continue
		var c := card()
		lbl("%s  →  %s" % [a.island, isl], 16, null, true, c)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		c.add_child(h)
		for kind in ["kapal", "pesawat"]:
			var price: int = Global.TICKET_PRICE[kind]
			var b := btn("%s\n%s" % [kind.capitalize(), Global.rupiah(price)], func():
				if pay(price):
					a.tickets.append({"type": kind, "dest": isl})
					Global.save_all()
					Global.toast("Tiket %s ke %s dibeli" % [kind, isl])
					go("store", "tix", false), Color("2e86de") if kind == "kapal" else Color("8e44ad"), 52, h, 12)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

# ---------- Driver Online ----------
func s_driver() -> void:
	_theme(Color("0c3a24"), Color("07130d"), Color("f2fff7"), Color("9bc4ac"), Color("12301f"))
	var a := Global.acc()
	var hh := HBoxContainer.new()
	content.add_child(hh)
	var l := lbl("Driver Online", 22, null, true, hh)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	avatar(str(a.driver), 38, hh)
	var online: bool = a.driver_online
	var c := card(null, Color("14452b"), 22)
	var th := HBoxContainer.new()
	c.add_child(th)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(vb)
	lbl("ONLINE" if online else "OFFLINE", 20, Global.ACCENT if online else Color("ff8a80"), true, vb)
	lbl("Mencari penumpang di sekitarmu" if online else "Geser untuk mulai menerima orderan", 11, T.sub, false, vb)
	var tg := AppIcon.new("toggle")
	tg.c1 = Global.ACCENT
	tg.val = 1.0 if online else 0.0
	tg.custom_minimum_size = Vector2(62, 32)
	tg.mouse_filter = Control.MOUSE_FILTER_STOP
	tg.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			world.set_online(not online)
			go("driver", null, false))
	th.add_child(tg)
	var e := card(null, Color("123a26"), 22)
	lbl("Total pendapatan", 12, T.sub, false, e)
	lbl(Global.rupiah(int(a.earn)), 28, Color.WHITE, true, e)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	content.add_child(sh)
	for pair in [["Orderan", str(a.orders)], ["Rating", "4.9"], ["Level", "Gold"]]:
		var cc := card(sh, Color("123a26"), 16)
		cc.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl(pair[0], 11, T.sub, false, cc)
		lbl(pair[1], 18, Color.WHITE, true, cc)
	var os: String = world.order_state
	var sc := card(null, Color("14452b"), 18)
	if os == "pickup" or os == "ride":
		lbl("Order aktif: " + str(world.order.name), 15, Global.ACCENT, true, sc)
		lbl("Menuju titik jemput" if os == "pickup" else "Mengantar penumpang ke tujuan", 12, T.sub, false, sc)
	elif os == "offered":
		lbl("Ada orderan menunggu di layar utama", 13, Global.ACCENT, true, sc)
	else:
		lbl("Belum ada order aktif", 13, T.sub, false, sc)
	btn("BUKA PETA", func(): world.open_map(), Color("1f9d62"), 44)

# ---------- Instagram ----------
func s_ig() -> void:
	_theme(Color("000000"), Color("0b0b0e"), Color("f5f5f5"), Color("a8a8a8"), Color("121214"))
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 6)
	icon_btn("heart", 28, _stub, rh)
	icon_btn("plane", 28, _stub, rh)
	bar("Instagram", false, rh)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 74
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 10)
	sc.add_child(sh)
	var names := [str(ph.owner), "Rina", "Dimas", "Putri", "Hendra", "Sari"]
	for n in names:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		sh.add_child(vb)
		var st := AppIcon.new("story")
		st.c1 = AV_COLS[absi(hash(n)) % AV_COLS.size()]
		st.c2 = Color.WHITE
		st.text = n
		st.custom_minimum_size = Vector2(54, 54)
		vb.add_child(st)
		var l := lbl(n.substr(0, 7), 10, T.sub, false, vb)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pr := PanelContainer.new()
	pr.add_theme_stylebox_override("panel", Global.panel_box(Color("1c1c20"), 22))
	content.add_child(pr)
	var ph_h := HBoxContainer.new()
	ph_h.add_theme_constant_override("separation", 6)
	pr.add_child(ph_h)
	var le := LineEdit.new()
	le.placeholder_text = "Bagikan sesuatu…"
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.custom_minimum_size.y = 38
	ph_h.add_child(le)
	btn("Bagikan", func():
		if le.text.strip_edges() == "": return
		ph.posts.push_front({"a": ph.owner, "t": le.text, "l": 0, "liked": false})
		Global.save_all()
		go("ig", null, false), Color("0095f6"), 38, ph_h, 13)
	for i in ph.posts.size():
		var p: Dictionary = ph.posts[i]
		var hd := HBoxContainer.new()
		hd.add_theme_constant_override("separation", 8)
		content.add_child(hd)
		avatar(str(p.a), 30, hd)
		lbl(str(p.a), 14, null, true, hd)
		var photo := AppIcon.new("photo")
		photo.seed_i = absi(hash(str(p.t)))
		photo.custom_minimum_size = Vector2(0, 230)
		content.add_child(photo)
		var ar := HBoxContainer.new()
		ar.add_theme_constant_override("separation", 6)
		content.add_child(ar)
		var hb := Button.new()
		hb.flat = true
		hb.custom_minimum_size = Vector2(30, 30)
		var hi := AppIcon.new("heart")
		hi.c1 = Color.WHITE
		hi.c2 = Color("ff3040")
		hi.val = 1.0 if p.liked else 0.0
		hi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.add_child(hi)
		hb.pressed.connect(func():
			p.liked = not p.liked
			hi.val = 1.0 if p.liked else 0.0
			hi.queue_redraw()
			hb.pivot_offset = hb.size / 2.0
			var tw := create_tween()
			tw.tween_property(hb, "scale", Vector2(1.35, 1.35), 0.1)
			tw.tween_property(hb, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK))
		ar.add_child(hb)
		icon_btn("comment", 30, _stub, ar)
		icon_btn("plane", 30, _stub, ar)
		lbl("Disukai %d orang" % (int(p.l) + (1 if p.liked else 0)), 12, null, true)
		lbl("%s  %s" % [p.a, p.t], 13)
		lbl(" ", 4)

# ---------- WhatsApp / Messenger ----------
func s_wa() -> void:
	_theme(Color("0b141a"), Color("0b141a"), Color("e9edef"), Color("8696a0"), Color("111b21"))
	_chat_list("wa", "WhatsApp")

func s_msg() -> void:
	_theme(Color("0b0b0d"), Color("0b0b0d"), Color("f2f3f5"), Color("9a9ca3"), Color("17181c"))
	_chat_list("msg", "Chat")

func _chat_list(app: String, title: String) -> void:
	var rh := HBoxContainer.new()
	icon_btn("search", 28, _stub, rh, T.fg)
	bar(title, false, rh)
	if app == "wa":
		var tb := HBoxContainer.new()
		content.add_child(tb)
		for tt in ["Chat", "Status", "Panggilan"]:
			var l := lbl(tt, 13, Global.ACCENT if tt == "Chat" else T.sub, tt == "Chat", tb)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var idx := 0
	for n in CONTACTS[app]:
		var key: String = app + ":" + str(n)
		var last := "Ketuk untuk mulai mengobrol"
		if ph.chats.has(key) and ph.chats[key].size() > 0:
			last = str(ph.chats[key][-1].t)
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size.y = 60
		b.pressed.connect(func(): go("chat", [app, n]))
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.add_theme_constant_override("separation", 10)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var av := avatar(n, 46, h)
		av.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 0)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(vb)
		var nl := lbl(n, 15, null, true, vb)
		nl.autowrap_mode = TextServer.AUTOWRAP_OFF
		nl.clip_text = true
		var ll := lbl(last, 12, T.sub, false, vb)
		ll.autowrap_mode = TextServer.AUTOWRAP_OFF
		ll.clip_text = true
		var t := Time.get_time_dict_from_system()
		lbl("%02d:%02d" % [t.hour, maxi(0, t.minute - 3 * (idx + 1))], 10, T.sub, false, h)
		content.add_child(b)
		idx += 1

func _bubble(text: String, me: bool, wa: bool) -> void:
	var row := HBoxContainer.new()
	content.add_child(row)
	var f := get_theme_default_font()
	var w := clampf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 26.0, 70.0, 210.0)
	var p := PanelContainer.new()
	var col: Color
	if wa: col = Color("005c4b") if me else Color("202c33")
	else: col = Color("0a84ff") if me else Color("2c2d32")
	var sb := Global.panel_box(col, 16)
	sb.shadow_size = 0
	sb.set_content_margin_all(9)
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w - 18.0
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color.WHITE)
	p.add_child(l)
	if me:
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)
		row.add_child(p)
	else:
		row.add_child(p)
		var sp2 := Control.new()
		sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp2)

func s_chat() -> void:
	var app: String = cur_arg[0]
	var who: String = cur_arg[1]
	var wa := app == "wa"
	if wa: _theme(Color("0b141a"), Color("0b141a"), Color("e9edef"), Color("8696a0"), Color("111b21"))
	else: _theme(Color("0b0b0d"), Color("0b0b0d"), Color("f2f3f5"), Color("9a9ca3"), Color("17181c"))
	var key := app + ":" + who
	var chats: Dictionary = ph.chats
	if not chats.has(key): chats[key] = [{"me": false, "t": "Halo " + str(ph.owner) + "!"}]
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	content.add_child(hb)
	var bk := Button.new()
	bk.text = "‹"
	bk.flat = true
	bk.add_theme_font_size_override("font_size", 30)
	bk.add_theme_color_override("font_color", T.fg)
	bk.pressed.connect(_back)
	hb.add_child(bk)
	avatar(who, 36, hb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	hb.add_child(vb)
	lbl(who, 15, null, true, vb).autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl("online", 11, Global.ACCENT, false, vb)
	for m in chats[key]:
		_bubble(str(m.t), bool(m.me), wa)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 6)
	footer.add_child(ih)
	var le := LineEdit.new()
	le.placeholder_text = "Ketik pesan"
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.custom_minimum_size.y = 42
	le.add_theme_font_size_override("font_size", 14)
	ih.add_child(le)
	var send := func():
		if le.text.strip_edges() == "": return
		chats[key].append({"me": true, "t": le.text})
		go("chat", cur_arg, false)
		await get_tree().create_timer(1.2).timeout
		chats[key].append({"me": false, "t": REPLIES[randi() % REPLIES.size()]})
		Global.save_all()
		if cur == "chat" and visible and cur_arg[1] == who:
			go("chat", cur_arg, false)
			await get_tree().process_frame
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	var sb := Global.make_btn("", send, 42, Global.ACCENT if wa else Color("0a84ff"), 14)
	sb.custom_minimum_size.x = 42
	var pi := AppIcon.new("plane")
	pi.c1 = Color.WHITE
	pi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sb.add_child(pi)
	ih.add_child(sb)
	le.text_submitted.connect(func(_t): send.call())
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

# ---------- Gmail ----------
func s_mail() -> void:
	_theme(Color("f6f8fc"), Color("eef2f9"), Color("1f1f1f"), Color("5f6368"), Color("ffffff"))
	var sr := PanelContainer.new()
	sr.add_theme_stylebox_override("panel", Global.panel_box(Color("e9eef6"), 26))
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	sr.add_child(sh)
	var si := AppIcon.new("search")
	si.c1 = Color("5f6368")
	si.custom_minimum_size = Vector2(22, 22)
	sh.add_child(si)
	lbl("Telusuri di email", 14, Color("5f6368"), false, sh)
	avatar(str(ph.owner), 30, sh)
	content.add_child(sr)
	lbl("Kotak Masuk", 12, T.sub, true)
	if ph.mails.is_empty():
		lbl("Kotak masuk kosong", 14, T.sub)
	for i in ph.mails.size():
		var m: Dictionary = ph.mails[i]
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size.y = 64
		b.pressed.connect(func(): go("mail_open", i))
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.add_theme_constant_override("separation", 10)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var av := avatar(str(m.f), 40, h)
		av.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 0)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(vb)
		var l1 := lbl(str(m.f), 14, null, true, vb)
		l1.autowrap_mode = TextServer.AUTOWRAP_OFF
		l1.clip_text = true
		var l2 := lbl(str(m.s), 12, null, true, vb)
		l2.autowrap_mode = TextServer.AUTOWRAP_OFF
		l2.clip_text = true
		var l3 := lbl(str(m.b), 11, T.sub, false, vb)
		l3.autowrap_mode = TextServer.AUTOWRAP_OFF
		l3.clip_text = true
		content.add_child(b)
	var fab := btn("✎  Tulis", func(): Global.toast("Menulis email belum tersedia di beta"), Color("c2e7ff"), 44, footer, 14)
	fab.add_theme_color_override("font_color", Color("001d35"))
	fab.add_theme_color_override("font_hover_color", Color("001d35"))
	fab.add_theme_color_override("font_pressed_color", Color("001d35"))
	fab.size_flags_horizontal = Control.SIZE_SHRINK_END

func s_mail_open() -> void:
	_theme(Color("ffffff"), Color("f6f8fc"), Color("1f1f1f"), Color("5f6368"), Color("ffffff"))
	var m: Dictionary = ph.mails[int(cur_arg)]
	bar("", true)
	lbl(str(m.s), 20, null, true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	content.add_child(h)
	avatar(str(m.f), 38, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	h.add_child(vb)
	lbl(str(m.f), 14, null, true, vb)
	lbl("kepada saya", 11, T.sub, false, vb)
	lbl(str(m.b), 14)

# ---------- Music ----------
func s_music() -> void:
	_theme(Color("3b1d5a"), Color("0d0716"), Color("ffffff"), Color(1, 1, 1, 0.65), Color("22123a"))
	bar("Music", true)
	var alb := AppIcon.new("album")
	alb.c1 = Color("ff6a3d")
	alb.c2 = Color("8a2be2")
	alb.custom_minimum_size = Vector2(0, 220)
	content.add_child(alb)
	var title := "Belum memutar"
	var artist := "Pilih lagu di bawah"
	for t in TRACKS:
		if t[0] == playing:
			title = t[0]
			artist = t[1]
	lbl(title, 20, null, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl(artist, 13, T.sub).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prog = ProgressBar.new()
	prog.custom_minimum_size.y = 8
	prog.show_percentage = false
	content.add_child(prog)
	var ctrl := HBoxContainer.new()
	ctrl.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(ctrl)
	icon_btn("pause" if playing != "" else "play", 54, func():
		if playing != "": _play(playing)
		else: _play(TRACKS[0][0]), ctrl)
	lbl("Daftar lagu", 14, T.sub, true)
	for t in TRACKS:
		var c := card(null, Color("2a1747"), 14)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		c.add_child(h)
		var mini := AppIcon.new("album")
		mini.c1 = Color("ff6a3d")
		mini.c2 = Color("8a2be2")
		mini.custom_minimum_size = Vector2(40, 40)
		h.add_child(mini)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 0)
		h.add_child(vb)
		lbl(t[0], 14, null, true, vb)
		lbl(t[1], 11, T.sub, false, vb)
		btn("BERHENTI" if playing == t[0] else "PUTAR", func(): _play(t[0]), Color("e11d74"), 34, h, 12)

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
			Global.toast("Taruh file musik: audio/" + t + ".ogg")
	go("music", null, false)
