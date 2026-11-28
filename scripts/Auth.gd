extends Control
# Struktur 1: buat akun / masuk

var user: LineEdit
var pw: LineEdit
var nm: LineEdit
var msg: Label
var reg_mode := false
var action_btn: Button

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("0f1c2e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", Global.panel_box(Color(0.1, 0.15, 0.22, 0.97), 24))
	pan.custom_minimum_size = Vector2(580, 0)
	cc.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	var t := Label.new()
	t.text = "OJOL ONLINE"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 50)
	t.add_theme_color_override("font_color", Color("5ee08a"))
	v.add_child(t)
	var sub := Label.new()
	sub.text = "Beta Tester v" + Global.VERSION
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.6)
	v.add_child(sub)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	var b1 := Global.make_btn("MASUK", func(): _set_mode(false), 48, Color("3b4a5e"), 22)
	var b2 := Global.make_btn("DAFTAR", func(): _set_mode(true), 48, Color("3b4a5e"), 22)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(b1)
	tabs.add_child(b2)
	user = _field(v, "Username")
	pw = _field(v, "Password")
	pw.secret = true
	nm = _field(v, "Nama akun driver")
	msg = Label.new()
	msg.add_theme_color_override("font_color", Color("ff7675"))
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(msg)
	action_btn = Global.make_btn("MASUK", _submit, 60)
	v.add_child(action_btn)
	_set_mode(Global.accounts.is_empty())

func _field(parent: Control, ph: String) -> LineEdit:
	var l := LineEdit.new()
	l.placeholder_text = ph
	l.custom_minimum_size = Vector2(0, 54)
	l.add_theme_font_size_override("font_size", 24)
	parent.add_child(l)
	return l

func _set_mode(r: bool) -> void:
	reg_mode = r
	nm.visible = r
	action_btn.text = "BUAT AKUN" if r else "MASUK"
	msg.text = ""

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
