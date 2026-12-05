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
var os := "android"
var locked := true
var nav_android: HBoxContainer
var nav_ios: Control
var island: AppIcon
var hole: AppIcon
var cd_bar: ProgressBar = null
var cd_lbl: Label = null
var nav_dist_lbl: Label = null
var nav_ins_lbl: Label = null
var nav_chev: AppIcon = null
var nav_acc := 0.0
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
	nav_android = HBoxContainer.new()
	nav_android.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_android.add_theme_constant_override("separation", 40)
	v.add_child(nav_android)
	for pair in [["navrecent", func(): Global.toast("Aplikasi terbaru belum tersedia di beta")], ["navsquare", _home], ["navchev", _back]]:
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size = Vector2(54, 30)
		b.pressed.connect(pair[1])
		var ic := AppIcon.new(pair[0])
		ic.c1 = Color(1, 1, 1, 0.85)
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(ic)
		nav_android.add_child(b)
	var hb := Button.new()
	hb.flat = true
	hb.custom_minimum_size = Vector2(0, 26)
	hb.pressed.connect(_home)
	var hbi := AppIcon.new("homebar")
	hbi.c1 = Color(1, 1, 1, 0.9)
	hbi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_child(hbi)
	nav_ios = hb
	v.add_child(hb)
	hole = AppIcon.new("hole")
	hole.size = Vector2(13, 13)
	hole.position = Vector2(w / 2.0 - 6.5, 14)
	root.add_child(hole)
	island = AppIcon.new("island")
	island.size = Vector2(96, 28)
	island.position = Vector2(w / 2.0 - 48, 10)
	root.add_child(island)
	# tombol power di sisi kanan bingkai (menutup HP)
	var pw := Button.new()
	pw.flat = true
	pw.size = Vector2(16, 70)
	pw.position = Vector2(w + 4, 130)
	pw.pressed.connect(close_phone)
	var pwv := ColorRect.new()
	pwv.color = Color("8c8f98")
	pwv.size = Vector2(4, 70)
	pwv.position = Vector2(8, 0)
	pwv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pw.add_child(pwv)
	root.add_child(pw)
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
	if cd_bar and is_instance_valid(cd_bar) and world.order_state == "offered":
		cd_bar.value = float(world.order.ttl)
		cd_lbl.text = "%ds" % int(ceil(float(world.order.ttl)))
	elif cd_bar and is_instance_valid(cd_bar) and world.order_state != "offered" and cur == "driver_order":
		call_deferred("go", "driver_order", null, false)
		cd_bar = null
	nav_acc += _d
	if nav_acc > 0.4 and nav_dist_lbl and is_instance_valid(nav_dist_lbl) and (world.order_state == "pickup" or world.order_state == "ride"):
		nav_acc = 0.0
		var ins: Dictionary = world.nav_instruction()
		nav_dist_lbl.text = "%d m" % int(ins.dist)
		nav_ins_lbl.text = str(ins.text)
		nav_chev.rotation_degrees = 90.0 if "Lurus" in str(ins.text) or "Tiba" in str(ins.text) else (180.0 if "kanan" in str(ins.text) else 0.0)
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
	os = str(ph.get("os", "android"))
	var col := Color(str(ph.get("color", "3498db")))
	_find_frame().add_theme_stylebox_override("panel", _frame_style(col))
	island.visible = os == "ios"
	hole.visible = os != "ios"
	nav_ios.visible = os == "ios"
	nav_android.visible = os != "ios"
	visible = true
	hist.clear()
	cur = ""
	audio.stop()
	playing = ""
	if not ph.setup:
		setup_step = 0
		go("setup")
	elif locked:
		go("lock")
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
	if ph.setup and not locked:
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
func _theme(c1: Color, c2: Color, fg: Color = Color.WHITE, sub: Color = Color(1, 1, 1, 0.6), card: Color = Color("1b2230"), stops: Array = []) -> void:
	screen_bg.c1 = c1
	screen_bg.c2 = c2
	screen_bg.stops = stops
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

# ---------- layar kunci ----------
const DAYS := ["Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu"]
const MONTHS := ["Januari", "Februari", "Maret", "April", "Mei", "Juni", "Juli", "Agustus", "September", "Oktober", "November", "Desember"]
const IOS_WALL := [[0.0, Color("f6e2a0")], [0.3, Color("f4a5a0")], [0.62, Color("3aa6b9")], [1.0, Color("0b3a63")]]
const AND_WALL := [[0.0, Color("6a49b8")], [0.35, Color("2a2050")], [0.7, Color("15131f")], [1.0, Color("0d0c14")]]

func _ignore_mouse(n: Node) -> void:
	if n is Control and not (n is Button):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse(c)

func rp_short(n: int) -> String:
	if n >= 100000:
		return "Rp %drb" % int(n / 1000)
	return Global.rupiah(n)

func s_lock() -> void:
	_theme(Color("1b1a4a"), Color("070612"), Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.15), IOS_WALL if os == "ios" else [[0.0, Color("232163")], [0.5, Color("0d0c26")], [1.0, Color("05050f")]])
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(0, 520)
	b.pressed.connect(func():
		locked = false
		go("home", null, false))
	content.add_child(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 6)
	b.add_child(v)
	var t := Time.get_time_dict_from_system()
	var d := Time.get_date_dict_from_system()
	var lk := AppIcon.new("lock")
	lk.c1 = Color.WHITE
	lk.custom_minimum_size = Vector2(28, 28)
	lk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(lk)
	var dl := Label.new()
	dl.text = "%s, %d %s" % [DAYS[d.weekday], d.day, MONTHS[d.month - 1]]
	dl.add_theme_font_size_override("font_size", 14)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dl)
	var tl := Label.new()
	tl.text = "%02d:%02d" % [t.hour, t.minute]
	tl.add_theme_font_size_override("font_size", 78)
	tl.add_theme_font_override("font", Global.font_bold)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var hint := Label.new()
	hint.text = "Ketuk untuk membuka"
	hint.add_theme_font_size_override("font_size", 13)
	hint.modulate = Color(1, 1, 1, 0.8)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	var row := HBoxContainer.new()
	v.add_child(row)
	for kind in ["flash", "camera"]:
		var cc := PanelContainer.new()
		cc.add_theme_stylebox_override("panel", Global.panel_box(Color(0, 0, 0, 0.35), 30))
		cc.custom_minimum_size = Vector2(48, 48)
		var ic := AppIcon.new(kind)
		ic.c1 = Color.WHITE
		ic.custom_minimum_size = Vector2(26, 26)
		cc.add_child(ic)
		row.add_child(cc)
		if kind == "flash":
			var sp2 := Control.new()
			sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(sp2)
	_ignore_mouse(b)

# ---------- beranda ----------
func s_home() -> void:
	var inst: Array = ph.apps
	var in_dock: Array = []
	for id in DOCK_PRIORITY:
		if id in inst and in_dock.size() < 4: in_dock.append(id)
	if os == "ios":
		_home_ios(inst, in_dock)
	else:
		_home_android(inst, in_dock)

func _app_cell(id: String, name: String, sz: float, label_col: Color = Color.WHITE) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	var bt := app_btn(id, sz, func(): go(id), vb)
	bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var n := Label.new()
	n.text = name
	n.add_theme_font_size_override("font_size", 10)
	n.add_theme_color_override("font_color", label_col)
	n.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true
	n.custom_minimum_size.x = sz + 6
	vb.add_child(n)
	return vb

func _app_name(id: String) -> String:
	for a in APPS:
		if a.id == id: return a.name
	return id

func _home_ios(inst: Array, in_dock: Array) -> void:
	_theme(Color("f6e2a0"), Color("0b3a63"), Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.18), IOS_WALL)
	var a := Global.acc()
	lbl(" ", 4)
	var rest: Array = []
	for app in APPS:
		if app.id in inst and not (app.id in in_dock): rest.append(app.id)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	content.add_child(top)
	var wp := Button.new()
	wp.flat = true
	wp.custom_minimum_size = Vector2(134, 134)
	wp.pressed.connect(func(): go("driver"))
	var wcard := PanelContainer.new()
	wcard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wsb := Global.panel_box(Color("3a9bff"), 26)
	wsb.set_content_margin_all(12)
	wcard.add_theme_stylebox_override("panel", wsb)
	wp.add_child(wcard)
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 0)
	wcard.add_child(wv)
	lbl("Driver Online", 12, Color(1, 1, 1, 0.85), true, wv)
	lbl("Pendapatan", 10, Color(1, 1, 1, 0.7), false, wv)
	lbl(rp_short(int(a.earn)), 22, Color.WHITE, true, wv)
	lbl("%d trip  •  %s" % [a.orders, "Online" if a.driver_online else "Offline"], 10, Color(1, 1, 1, 0.85), false, wv)
	_ignore_mouse(wp)
	top.add_child(wp)
	var g1 := GridContainer.new()
	g1.columns = 2
	g1.add_theme_constant_override("h_separation", 10)
	g1.add_theme_constant_override("v_separation", 8)
	top.add_child(g1)
	for i in mini(4, rest.size()):
		g1.add_child(_app_cell(rest[i], _app_name(rest[i]), 56))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 12)
	content.add_child(g)
	for i in range(4, rest.size()):
		g.add_child(_app_cell(rest[i], _app_name(rest[i]), 58))
	# search + dock (menempel di bawah)
	var sh := HBoxContainer.new()
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_child(sh)
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", Global.panel_box(Color(0, 0, 0, 0.3), 20))
	sh.add_child(sp)
	var sph := HBoxContainer.new()
	sph.add_theme_constant_override("separation", 4)
	sp.add_child(sph)
	var si := AppIcon.new("search")
	si.c1 = Color.WHITE
	si.custom_minimum_size = Vector2(14, 14)
	sph.add_child(si)
	var cari := lbl("Cari", 11, Color.WHITE, false, sph)
	cari.autowrap_mode = TextServer.AUTOWRAP_OFF
	cari.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sp.custom_minimum_size = Vector2(80, 28)
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", Global.panel_box(Color(0.1, 0.2, 0.3, 0.45), 30))
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock.add_child(dp)
	var dh := HBoxContainer.new()
	dh.alignment = BoxContainer.ALIGNMENT_CENTER
	dh.add_theme_constant_override("separation", 14)
	dp.add_child(dh)
	for id in in_dock:
		app_btn(id, 54, func(): go(id), dh)

func _home_android(inst: Array, in_dock: Array) -> void:
	_theme(Color("6a49b8"), Color("0d0c14"), Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.9), AND_WALL)
	var a := Global.acc()
	var d := Time.get_date_dict_from_system()
	var dark := Color("202124")
	# widget kalender
	var cw := PanelContainer.new()
	var csb := Global.panel_box(Color("fbfbfd"), 26)
	csb.set_content_margin_all(12)
	cw.add_theme_stylebox_override("panel", csb)
	content.add_child(cw)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	cw.add_child(ch)
	var cl := VBoxContainer.new()
	cl.add_theme_constant_override("separation", 2)
	ch.add_child(cl)
	lbl(MONTHS[d.month - 1], 15, dark, true, cl)
	var cg := GridContainer.new()
	cg.columns = 7
	cg.add_theme_constant_override("h_separation", 2)
	cg.add_theme_constant_override("v_separation", 1)
	cl.add_child(cg)
	for h in ["M", "S", "S", "R", "K", "J", "S"]:
		var hl := Label.new()
		hl.text = h
		hl.add_theme_font_size_override("font_size", 8)
		hl.add_theme_color_override("font_color", Color("5f6368"))
		hl.custom_minimum_size = Vector2(17, 13)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cg.add_child(hl)
	var first_wd: int = posmod(int(d.weekday) - (int(d.day) - 1), 7)
	var leap: bool = (int(d.year) % 4 == 0 and int(d.year) % 100 != 0) or int(d.year) % 400 == 0
	var dim: int = [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][int(d.month) - 1]
	for i in first_wd:
		cg.add_child(Control.new())
	for day in range(1, dim + 1):
		var dl := Label.new()
		dl.text = str(day)
		dl.add_theme_font_size_override("font_size", 8)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.custom_minimum_size = Vector2(17, 15)
		if day == d.day:
			dl.add_theme_color_override("font_color", Color.WHITE)
			dl.add_theme_stylebox_override("normal", Global.panel_box(dark, 6))
		else:
			dl.add_theme_color_override("font_color", dark)
		cg.add_child(dl)
	var cr := VBoxContainer.new()
	cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr.add_theme_constant_override("separation", 6)
	ch.add_child(cr)
	for ev in [["Driver Online", "Online" if a.driver_online else "Offline", Color("5b8def")], ["Trip selesai", "%d trip" % a.orders, Color("e8625a")], ["Saldo", Global.rupiah(int(a.money)), Color("7cb342")]]:
		var eh := HBoxContainer.new()
		eh.add_theme_constant_override("separation", 5)
		cr.add_child(eh)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(7, 7)
		dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		dot.add_theme_stylebox_override("panel", Global.panel_box(ev[2], 5))
		eh.add_child(dot)
		var ev_v := VBoxContainer.new()
		ev_v.add_theme_constant_override("separation", -2)
		eh.add_child(ev_v)
		var e1 := lbl(ev[0], 10, dark, true, ev_v)
		e1.autowrap_mode = TextServer.AUTOWRAP_OFF
		var e2 := lbl(ev[1], 9, Color("5f6368"), false, ev_v)
		e2.autowrap_mode = TextServer.AUTOWRAP_OFF
	# baris widget kecil
	var wr := HBoxContainer.new()
	wr.add_theme_constant_override("separation", 8)
	content.add_child(wr)
	var w1 := _small_widget(wr, 62, 92)
	var sun := AppIcon.new("sun")
	sun.c1 = Color("ffb300")
	sun.custom_minimum_size = Vector2(30, 30)
	sun.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	w1.add_child(sun)
	lbl("Cerah 31°", 10, dark, false, w1).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var w2 := _small_widget(wr, 62, 92, func():
		world.set_online(not a.driver_online)
		Global.toast("Driver Online: " + ("ONLINE" if a.driver_online else "OFFLINE"))
		go("home", null, false))
	var pw := PanelContainer.new()
	pw.add_theme_stylebox_override("panel", Global.panel_box(Color("f6a05a") if not a.driver_online else Color("2fc16b"), 30))
	pw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pi := AppIcon.new("power")
	pi.c1 = Color.WHITE
	pi.custom_minimum_size = Vector2(26, 26)
	pw.add_child(pi)
	w2.add_child(pw)
	lbl("Mulai narik" if not a.driver_online else "Online", 9, dark, false, w2).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ignore_mouse(w1.get_parent().get_parent())
	_ignore_mouse(w2.get_parent().get_parent())
	var w3 := _small_widget(wr, 120, 92)
	w3.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl(Global.rupiah(int(a.earn)), 18, dark, true, w3).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl("pendapatan total", 9, Color("5f6368"), false, w3).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pb := ProgressBar.new()
	pb.max_value = 100000.0
	pb.value = minf(float(a.earn), 100000.0)
	pb.show_percentage = false
	pb.custom_minimum_size.y = 8
	var fill := Global.panel_box(Color("2fc16b"), 4)
	fill.shadow_size = 0
	pb.add_theme_stylebox_override("fill", fill)
	var bgs := Global.panel_box(Color("e5e7eb"), 4)
	bgs.shadow_size = 0
	pb.add_theme_stylebox_override("background", bgs)
	w3.add_child(pb)
	_ignore_mouse(w3.get_parent().get_parent())
	# grid aplikasi
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 12)
	content.add_child(g)
	for app in APPS:
		if app.id in inst and not (app.id in in_dock):
			g.add_child(_app_cell(app.id, app.name, 56))
	# titik halaman + dock
	var pd := HBoxContainer.new()
	pd.alignment = BoxContainer.ALIGNMENT_CENTER
	pd.add_theme_constant_override("separation", 8)
	footer.add_child(pd)
	for i in 3:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(7, 7)
		dot.add_theme_stylebox_override("panel", Global.panel_box(Color(1, 1, 1, 0.9 if i == 1 else 0.4), 5))
		pd.add_child(dot)
	var dh := HBoxContainer.new()
	dh.alignment = BoxContainer.ALIGNMENT_CENTER
	dh.add_theme_constant_override("separation", 16)
	dock.add_child(dh)
	dh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id in in_dock:
		app_btn(id, 54, func(): go(id), dh)

func _small_widget(parent: Node, w: float, h: float, cb: Callable = Callable()) -> VBoxContainer:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(w, h)
	parent.add_child(b)
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := Global.panel_box(Color("fbfbfd"), 22)
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	b.add_child(p)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	b.pressed.connect(cb if cb.is_valid() else func(): go("driver"))
	return v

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

# ---------- Driver Online (desain terang ala aplikasi ojek asli) ----------
const GREEN := Color("14a44d")

func _drv_theme() -> void:
	_theme(Color("f4f3ef"), Color("f4f3ef"), Color("1a1a1a"), Color("6c6c6c"), Color("ffffff"))

func _driver_nav(active: String) -> void:
	var pn := PanelContainer.new()
	var sb := Global.panel_box(Color.WHITE, 18)
	sb.shadow_size = 0
	sb.set_content_margin_all(4)
	pn.add_theme_stylebox_override("panel", sb)
	footer.add_child(pn)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	pn.add_child(h)
	for t in [["driver", "Beranda", "home"], ["driver_income", "Pendapatan", "wallet"], ["driver_order", "Order", "clipboard"], ["driver_account", "Akun", "person"]]:
		var b := Button.new()
		b.flat = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 46)
		b.pressed.connect(func():
			hist.clear()
			go(t[0], null, false))
		var vb := VBoxContainer.new()
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 0)
		b.add_child(vb)
		var on: bool = t[0] == active
		var ic := AppIcon.new(t[2])
		ic.c1 = GREEN if on else Color("8a8a8a")
		ic.custom_minimum_size = Vector2(24, 24)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(ic)
		var l := Label.new()
		l.text = t[1]
		l.add_theme_font_size_override("font_size", 9)
		l.add_theme_color_override("font_color", GREEN if on else Color("8a8a8a"))
		if on: l.add_theme_font_override("font", Global.font_bold)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
		h.add_child(b)

func _phone_map(h: float, radius: float, north: bool) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(0, h)
	var mm: Control = (load("res://scripts/MiniMap.gd") as GDScript).new()
	mm.world = world
	mm.rect_mode = true
	mm.light = true
	mm.north_up = north
	mm.radius_m = radius
	mm.refresh = 0.25
	mm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(mm)
	content.add_child(box)
	return box

func _white_card(parent: Node = null, rad: int = 18) -> VBoxContainer:
	var v := card(parent, Color.WHITE, rad)
	return v

func _dk(t: String, sz: int = 13, bold: bool = false, parent: Node = null) -> Label:
	return lbl(t, sz, Color("1a1a1a"), bold, parent)

func _gr(t: String, sz: int = 11, parent: Node = null) -> Label:
	return lbl(t, sz, Color("7a7a7a"), false, parent)

func _pill_btn(t: String, cb: Callable, filled: bool, parent: Node, h: float = 44.0) -> Button:
	var b := Global.make_btn(t, cb, h, GREEN if filled else Color.WHITE, 14)
	if not filled:
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb := Global.panel_box(Color.WHITE if st != "pressed" else Color("eeeeee"), int(h * 0.36))
			sb.border_color = Color("d8d8d8")
			sb.shadow_size = 0
			b.add_theme_stylebox_override(st, sb)
		b.add_theme_color_override("font_color", Color("1a1a1a"))
		b.add_theme_color_override("font_hover_color", Color("1a1a1a"))
		b.add_theme_color_override("font_pressed_color", Color("1a1a1a"))
	parent.add_child(b)
	return b

func s_driver() -> void:
	_drv_theme()
	var a := Global.acc()
	var online: bool = a.driver_online
	var box := _phone_map(300.0, 140.0, true)
	var avb := Button.new()
	avb.flat = true
	avb.pressed.connect(func():
		hist.clear()
		go("driver_account", null, false))
	var av := AppIcon.new("avatar")
	av.c1 = Color.WHITE
	av.c2 = GREEN
	av.text = str(a.driver)
	av.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avb.add_child(av)
	box.add_child(avb)
	Global.place(avb, "tl", 44, 44, 8, 8)
	var pill := PanelContainer.new()
	var psb := Global.panel_box(Color.WHITE, 22)
	psb.shadow_size = 4
	psb.set_content_margin_all(8)
	pill.add_theme_stylebox_override("panel", psb)
	box.add_child(pill)
	Global.place(pill, "tc", 150, 40, 0, 10)
	var ph_ := HBoxContainer.new()
	ph_.alignment = BoxContainer.ALIGNMENT_CENTER
	ph_.add_theme_constant_override("separation", 6)
	pill.add_child(ph_)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(9, 9)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", Global.panel_box(GREEN if online else Color("9a9a9a"), 6))
	ph_.add_child(dot)
	_dk("Online" if online else "Offline", 14, true, ph_).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pwr := Button.new()
	pwr.flat = true
	pwr.pressed.connect(func():
		world.set_online(not online)
		go("driver", null, false))
	var pc := PanelContainer.new()
	pc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pc.add_theme_stylebox_override("panel", Global.panel_box(GREEN if online else Color("1f1f22"), 30))
	var pi := AppIcon.new("power")
	pi.c1 = Color.WHITE
	pc.add_child(pi)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pwr.add_child(pc)
	box.add_child(pwr)
	Global.place(pwr, "tr", 44, 44, 8, 8)
	# kartu status
	var st := _white_card(null, 20)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 6)
	st.add_child(hh)
	var d2 := Panel.new()
	d2.custom_minimum_size = Vector2(8, 8)
	d2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d2.add_theme_stylebox_override("panel", Global.panel_box(GREEN if online else Color("9a9a9a"), 6))
	hh.add_child(d2)
	lbl("MENUNGGU ORDER" if online else "ANDA SEDANG OFFLINE", 10, GREEN if online else Color("7a7a7a"), true, hh)
	if online:
		var sr := HBoxContainer.new()
		sr.add_theme_constant_override("separation", 6)
		st.add_child(sr)
		for pair in [["Pendapatan", Global.rupiah(int(a.earn))], ["Trip selesai", str(a.orders)], ["Saldo", rp_short(int(a.money))]]:
			var cv := VBoxContainer.new()
			cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cv.add_theme_constant_override("separation", 0)
			sr.add_child(cv)
			_gr(pair[0], 9, cv)
			_dk(pair[1], 13, true, cv).autowrap_mode = TextServer.AUTOWRAP_OFF
	else:
		_dk("Order tidak akan masuk.", 12, true, st)
		_gr("Tekan tombol daya di kanan atas untuk mulai narik.", 10, st)
	var os_: String = world.order_state
	if os_ == "offered" or os_ == "pickup" or os_ == "ride":
		var ac := _white_card(null, 16)
		_dk("Order aktif — " + str(world.order.name), 12, true, ac)
		_pill_btn("Lihat order", func():
			hist.clear()
			go("driver_order", null, false), true, ac, 36)
	if a.has("last_trip") and not (a.last_trip as Dictionary).is_empty():
		var lt: Dictionary = a.last_trip
		var lc := _white_card(null, 16)
		_gr("Trip terakhir", 10, lc)
		_dk("%s  →  %s" % [lt.from, lt.to], 12, true, lc)
		_pill_btn("Rincian  +" + Global.rupiah(int(lt.net)), func(): go("driver_done"), false, lc, 34)
	_driver_nav("driver")

func s_driver_order() -> void:
	_drv_theme()
	cd_bar = null
	nav_dist_lbl = null
	var a := Global.acc()
	var st: String = world.order_state
	if st == "offered":
		_order_offer_view()
	elif st == "pickup" or st == "ride":
		_order_nav_view()
	else:
		lbl(" ", 6)
		var c := _white_card(null, 22)
		var mi := AppIcon.new("clipboard")
		mi.c1 = Color("b0b0b0")
		mi.custom_minimum_size = Vector2(0, 50)
		c.add_child(mi)
		_dk("Belum ada order", 16, true, c).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_gr("Aktifkan mode Online di Beranda, lalu berkendara. Order akan muncul di sini dan di layar game.", 11, c).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if not a.driver_online:
			_pill_btn("Aktifkan Online", func():
				world.set_online(true)
				go("driver_order", null, false), true, c, 44)
	_driver_nav("driver_order")

func _order_offer_view() -> void:
	var o: Dictionary = world.order
	var c := _white_card(null, 22)
	var hh := HBoxContainer.new()
	c.add_child(hh)
	lbl("ORDER MASUK", 10, Color("6a6a6a"), true, hh)
	cd_lbl = lbl("%ds" % int(ceil(float(o.ttl))), 12, Color("d23a3a"), true, hh)
	cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cd_bar = ProgressBar.new()
	cd_bar.max_value = 20.0
	cd_bar.value = float(o.ttl)
	cd_bar.show_percentage = false
	cd_bar.custom_minimum_size.y = 5
	var fsb := Global.panel_box(Color("d23a3a"), 3)
	fsb.shadow_size = 0
	cd_bar.add_theme_stylebox_override("fill", fsb)
	var bsb := Global.panel_box(Color("ececec"), 3)
	bsb.shadow_size = 0
	cd_bar.add_theme_stylebox_override("background", bsb)
	c.add_child(cd_bar)
	var km := (float(o.dp) + float(o.dt)) / 1000.0
	var mid := HBoxContainer.new()
	c.add_child(mid)
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 0)
	mid.add_child(lv)
	_gr("Pendapatan Anda", 10, lv)
	_dk(Global.rupiah(int(float(o.fare) * 0.92)), 24, true, lv)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 2)
	rv.custom_minimum_size.x = 110
	mid.add_child(rv)
	var kl := _gr("%.1f km · %d menit" % [km, int(km * 3.5) + 5], 10, rv)
	kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var badge := lbl("Tunai", 10, Color("444444"), false, rv)
	badge.add_theme_stylebox_override("normal", Global.panel_box(Color("eeeeee"), 8))
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	var rc := PanelContainer.new()
	var rsb := Global.panel_box(Color("fafafa"), 16)
	rsb.border_color = Color("e2e2e2")
	rsb.shadow_size = 0
	rc.add_theme_stylebox_override("panel", rsb)
	c.add_child(rc)
	var rl := VBoxContainer.new()
	rl.add_theme_constant_override("separation", 6)
	rc.add_child(rl)
	var r1 := VBoxContainer.new()
	r1.add_theme_constant_override("separation", 0)
	rl.add_child(r1)
	_gr("JEMPUT · %.1f KM DARI ANDA" % (float(o.dp) / 1000.0), 9, r1)
	_dk(str(o.pick_name), 13, true, r1)
	_gr(str(o.pick_addr), 10, r1)
	var r2 := VBoxContainer.new()
	r2.add_theme_constant_override("separation", 0)
	rl.add_child(r2)
	_gr("TUJUAN", 9, r2)
	_dk(str(o.dest_name), 13, true, r2)
	_gr(str(o.dest_addr), 10, r2)
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 8)
	c.add_child(br)
	var tb := _pill_btn("Tolak", func():
		world._dismiss_offer()
		world.order_timer = randf_range(5, 9)
		go("driver_order", null, false), false, br, 46)
	tb.custom_minimum_size.x = 80
	var ab := _pill_btn("Terima order", func():
		world._accept_order()
		go("driver_order", null, false), true, br, 46)
	ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _order_nav_view() -> void:
	var o: Dictionary = world.order
	var ride: bool = world.order_state == "ride"
	var box := _phone_map(290.0, 95.0, false)
	var ins: Dictionary = world.nav_instruction()
	var banner := PanelContainer.new()
	var bsb := Global.panel_box(Color("26221f"), 14)
	bsb.shadow_size = 4
	bsb.set_content_margin_all(8)
	banner.add_theme_stylebox_override("panel", bsb)
	box.add_child(banner)
	Global.place(banner, "tl", 280, 52, 8, 8)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 8)
	banner.add_child(bh)
	nav_chev = AppIcon.new("navchev")
	nav_chev.c1 = Color.WHITE
	nav_chev.custom_minimum_size = Vector2(26, 26)
	nav_chev.pivot_offset = Vector2(13, 13)
	nav_chev.rotation_degrees = 90.0 if "Lurus" in str(ins.text) else (180.0 if "kanan" in str(ins.text) else 0.0)
	bh.add_child(nav_chev)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", -2)
	bh.add_child(bv)
	nav_dist_lbl = lbl("%d m" % int(ins.dist), 16, Color.WHITE, true, bv)
	nav_ins_lbl = lbl(str(ins.text), 10, Color(1, 1, 1, 0.75), false, bv)
	nav_ins_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	nav_ins_lbl.clip_text = true
	nav_ins_lbl.custom_minimum_size.x = 190
	var c := _white_card(null, 22)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	c.add_child(dh)
	var pin := AppIcon.new("pin")
	pin.c1 = Color("e08a1e") if ride else GREEN
	pin.c2 = Color.WHITE
	pin.custom_minimum_size = Vector2(26, 30)
	dh.add_child(pin)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 0)
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dv)
	_dk(str(o.dest_name) if ride else str(o.pick_name), 14, true, dv)
	_gr(str(o.dest_addr) if ride else str(o.pick_addr), 10, dv)
	var pr := HBoxContainer.new()
	c.add_child(pr)
	_gr("Dibayar dengan", 10, pr)
	var pv := _dk("Tunai · " + Global.rupiah(int(o.fare)), 11, true, pr)
	pv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ph2 := HBoxContainer.new()
	ph2.add_theme_constant_override("separation", 8)
	c.add_child(ph2)
	var av := AppIcon.new("avatar")
	av.c1 = Color("e9e9e9")
	av.c2 = Color("444444")
	av.text = str(o.name)
	av.custom_minimum_size = Vector2(36, 36)
	ph2.add_child(av)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 0)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph2.add_child(nv)
	_dk(str(o.name) + " Prasetyo", 13, true, nv)
	_gr("%.1f ★ · %d trip" % [float(o.rating), int(o.trips)], 10, nv)
	for kind in ["chat", "call"]:
		var bb := Button.new()
		bb.flat = true
		bb.custom_minimum_size = Vector2(36, 36)
		bb.pressed.connect(func(): Global.toast("Fitur " + ("chat" if kind == "chat" else "telepon") + " penumpang belum tersedia di beta"))
		var bp := PanelContainer.new()
		bp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bsb2 := Global.panel_box(Color("111111") if kind == "call" else Color.WHITE, 12)
		bsb2.border_color = Color("333333")
		bsb2.shadow_size = 0
		bp.add_theme_stylebox_override("panel", bsb2)
		var bi := AppIcon.new(kind)
		bi.c1 = Color.WHITE if kind == "call" else Color("111111")
		bp.add_child(bi)
		bb.add_child(bp)
		ph2.add_child(bb)
	var rest := PanelContainer.new()
	rest.add_theme_stylebox_override("panel", Global.panel_box(Color("fdeedb"), 12))
	c.add_child(rest)
	var rh := HBoxContainer.new()
	rest.add_child(rh)
	var mo := AppIcon.new("moon")
	mo.c1 = Color("c47a18")
	mo.custom_minimum_size = Vector2(18, 18)
	rh.add_child(mo)
	lbl("Istirahat setelah trip ini", 11, Color("6b4a1a"), true, rh)
	var tg := AppIcon.new("toggle")
	tg.c1 = GREEN
	tg.custom_minimum_size = Vector2(38, 20)
	rh.add_child(tg)
	var gb := Global.make_btn("Sampai tujuan" if ride else "Menuju titik jemput", func(): world.open_map(), 48, GREEN, 14)
	c.add_child(gb)

func s_driver_income() -> void:
	_drv_theme()
	var a := Global.acc()
	lbl("Pendapatan", 22, Color("1a1a1a"), true)
	var c := _white_card(null, 22)
	_gr("Total pendapatan", 10, c)
	_dk(Global.rupiah(int(a.earn)), 26, true, c)
	_gr("%d trip selesai  ·  komisi 8%%" % int(a.orders), 10, c)
	var trips: Array = a.get("trips", [])
	if trips.size() > 0:
		var ch := _white_card(null, 18)
		_gr("Pendapatan trip terakhir", 10, ch)
		var bars := HBoxContainer.new()
		bars.add_theme_constant_override("separation", 6)
		bars.custom_minimum_size.y = 80
		bars.alignment = BoxContainer.ALIGNMENT_CENTER
		ch.add_child(bars)
		var mx := 1
		for t in trips: mx = maxi(mx, int(t.net))
		for i in range(mini(7, trips.size()) - 1, -1, -1):
			var colv := VBoxContainer.new()
			colv.alignment = BoxContainer.ALIGNMENT_END
			colv.custom_minimum_size.x = 22
			var bar_ := Panel.new()
			bar_.custom_minimum_size = Vector2(22, 8.0 + 62.0 * float(trips[i].net) / float(mx))
			bar_.add_theme_stylebox_override("panel", Global.panel_box(GREEN, 6))
			colv.add_child(bar_)
			bars.add_child(colv)
		for t in trips:
			var tc := _white_card(null, 14)
			var th := HBoxContainer.new()
			tc.add_child(th)
			var tv := VBoxContainer.new()
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.add_theme_constant_override("separation", 0)
			th.add_child(tv)
			_dk(str(t.to), 12, true, tv)
			_gr(str(t.from) + " · " + str(t.km) + " km", 9, tv)
			lbl("+" + Global.rupiah(int(t.net)), 12, GREEN, true, th).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		var e := _white_card(null, 18)
		_gr("Belum ada trip. Selesaikan orderan untuk melihat riwayat pendapatan.", 11, e)
	_driver_nav("driver_income")

func s_driver_account() -> void:
	_drv_theme()
	var a := Global.acc()
	var c := _white_card(null, 22)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	c.add_child(h)
	var av := AppIcon.new("avatar")
	av.c1 = GREEN
	av.c2 = Color.WHITE
	av.text = str(a.driver)
	av.custom_minimum_size = Vector2(52, 52)
	h.add_child(av)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	_dk(str(a.driver), 17, true, v)
	_gr("Mitra Gold  ·  4,9 ★", 11, v)
	var bike_name := "Skuter matic"
	var info := _white_card(null, 18)
	for pair in [["Kendaraan", bike_name], ["Operator SIM", str(ph.sim)], ["Bahasa", str(ph.lang)], ["Komisi aplikasi", "8%"], ["Ponsel", str(ph.get("model", "-"))]]:
		var r := HBoxContainer.new()
		info.add_child(r)
		_gr(pair[0], 11, r).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_dk(pair[1], 11, true, r).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pill_btn("Matikan mode online" if a.driver_online else "Aktifkan mode online", func():
		world.set_online(not a.driver_online)
		go("driver_account", null, false), a.driver_online == false, c, 44)
	_driver_nav("driver_account")

func s_driver_done() -> void:
	_drv_theme()
	var a := Global.acc()
	var t: Dictionary = a.get("last_trip", {})
	if t.is_empty():
		go("driver", null, false)
		return
	var hd := PanelContainer.new()
	var hsb := Global.panel_box(Color("26221f"), 18)
	hsb.shadow_size = 0
	hd.add_theme_stylebox_override("panel", hsb)
	content.add_child(hd)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hd.add_child(hv)
	lbl("Trip selesai", 20, Color.WHITE, true, hv).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var d := Time.get_datetime_dict_from_system()
	lbl("%d %s %d, %02d:%02d" % [d.day, MONTHS[d.month - 1].substr(0, 3), d.year, d.hour, d.minute], 9, Color(1, 1, 1, 0.6), false, hv).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pc := _white_card(null, 14)
	var pr := HBoxContainer.new()
	pc.add_child(pr)
	_gr("Dibayar dengan", 10, pr).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dk("Tunai · " + Global.rupiah(int(t.gross)), 11, true, pr)
	var rc := _white_card(null, 20)
	_dk("Bagaimana penumpangnya?", 14, true, rc).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sr := HBoxContainer.new()
	sr.alignment = BoxContainer.ALIGNMENT_CENTER
	sr.add_theme_constant_override("separation", 6)
	rc.add_child(sr)
	var stars: Array = []
	var rate_lbl := _gr("Belum dinilai" if int(t.rated) == 0 else "Terima kasih atas penilaianmu", 10, rc)
	rate_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 5:
		var sb := Button.new()
		sb.flat = true
		sb.custom_minimum_size = Vector2(34, 34)
		var si := AppIcon.new("star")
		si.c1 = Color("ffc107") if i < int(t.rated) else Color("d8d8d8")
		si.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sb.add_child(si)
		stars.append(si)
		sb.pressed.connect(func():
			t.rated = i + 1
			for k in 5:
				(stars[k] as AppIcon).c1 = Color("ffc107") if k <= i else Color("d8d8d8")
				(stars[k] as AppIcon).queue_redraw()
			rate_lbl.text = "Terima kasih atas penilaianmu")
		sr.add_child(sb)
	var dc := _white_card(null, 20)
	var mh := HBoxContainer.new()
	dc.add_child(mh)
	_dk("Masuk ke Anda", 13, true, mh).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dk(Global.rupiah(int(t.net)), 18, true, mh)
	_gr("RINCIAN", 9, dc)
	for row in [["Biaya perjalanan", Global.rupiah(int(t.fare)), Color("1a1a1a")], ["Komisi Driver Online 8%", "- " + Global.rupiah(int(t.commission)), Color("d23a3a")], ["Tip penumpang", Global.rupiah(int(t.tip)), Color("1a1a1a")]]:
		var rr := HBoxContainer.new()
		dc.add_child(rr)
		_gr(row[0], 10, rr).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl(row[1], 10, row[2], true, rr)
	var inf := PanelContainer.new()
	inf.add_theme_stylebox_override("panel", Global.panel_box(Color("e7f6ec"), 12))
	content.add_child(inf)
	lbl("Pendapatan %s sudah masuk ke saldo Anda. Jarak %s km dari %s." % [Global.rupiah(int(t.net)), str(t.km), str(t.from)], 10, Color("2d5a3d"), false, inf)
	_pill_btn("Selesai & cari order lagi", func():
		Global.save_all()
		hist.clear()
		go("driver", null, false), true, content, 48)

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
