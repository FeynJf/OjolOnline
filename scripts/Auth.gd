extends Control
# Masuk / daftar akun — tampilan premium dengan latar bergerak

var user: LineEdit
var pw: LineEdit
var nm: LineEdit
var msg: Label
var reg_mode := false
var action_btn: Button
var tab_btns := []
var blobs: Array = []
var t := 0.0

func _ready() -> void:
	var bg := AppIcon.new("screen")
	bg.rpx = 0.0
	bg.c1 = Color("0a1630")
	bg.c2 = Color("04070f")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# bola cahaya bergerak
	for i in 4:
		var p := Panel.new()
		var col: Color = [Color("00d68f"), Color("2e86de"), Color("8e44ad"), Color("00b4d8")][i]
		p.add_theme_stylebox_override("panel", Global.panel_box(Color(col, 0.16), 400))
		p.size = Vector2(380, 380) * (0.8 + i * 0.15)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		blobs.append({"n": p, "ph": i * 1.7, "bx": 200.0 + i * 330.0, "by": 120.0 + (i % 2) * 330.0})
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", Global.glass(Color(0.06, 0.09, 0.15, 0.9), 30))
	pan.custom_minimum_size = Vector2(560, 0)
	cc.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	var logo := AppIcon.new("app", "driver")
	logo.custom_minimum_size = Vector2(64, 64)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(logo)
	var tt := Label.new()
	tt.text = "OJOL ONLINE"
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tt.add_theme_font_size_override("font_size", 44)
	tt.add_theme_font_override("font", Global.font_bold)
	tt.add_theme_color_override("font_color", Global.ACCENT)
	v.add_child(tt)
	var sub := Label.new()
	sub.text = "Beta Tester  ·  v" + Global.VERSION
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.modulate = Color(1, 1, 1, 0.55)
	v.add_child(sub)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	for pair in [["MASUK", false], ["DAFTAR", true]]:
		var b := Global.make_btn(pair[0], func(): _set_mode(pair[1]), 46, Color("1b2740"), 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
		tab_btns.append(b)
	user = _field(v, "Username")
	pw = _field(v, "Password")
	pw.secret = true
	nm = _field(v, "Nama akun driver")
	msg = Label.new()
	msg.add_theme_color_override("font_color", Color("ff7675"))
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(msg)
	action_btn = Global.make_btn("MASUK", _submit, 58, Global.ACCENT, 22)
	v.add_child(action_btn)
	_set_mode(Global.accounts.is_empty())
	pan.pivot_offset = Vector2(280, 250)
	pan.scale = Vector2(0.92, 0.92)
	pan.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pan, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pan, "modulate:a", 1.0, 0.4)

func _process(delta: float) -> void:
	t += delta
	for b in blobs:
		var p: Panel = b.n
		p.position = Vector2(float(b.bx) + sin(t * 0.35 + float(b.ph)) * 90.0, float(b.by) + cos(t * 0.28 + float(b.ph)) * 60.0) - p.size / 2.0

func _field(parent: Control, ph: String) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = ph
	l.custom_minimum_size = Vector2(0, 54)
	l.add_theme_font_size_override("font_size", 21)
	parent.add_child(l)
	return l

func _set_mode(r: bool) -> void:
	reg_mode = r
	nm.visible = r
	action_btn.text = "BUAT AKUN" if r else "MASUK"
	msg.text = ""
	for i in 2:
		var on := (i == 1) == r
		var b: Button = tab_btns[i]
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb := Global.panel_box(Global.ACCENT.darkened(0.15) if on else Color("1b2740"), 18)
			b.add_theme_stylebox_override(st, sb)

func _submit() -> void:
	if reg_mode:
		var e := Global.register(user.text, pw.text, nm.text)
		if e != "":
			msg.text = e
			return
	if Global.login(user.text, pw.text):
		get_tree().change_scene_to_file("res://scenes/Lobby.tscn")
	else:
		msg.text = "Username atau password salah"
