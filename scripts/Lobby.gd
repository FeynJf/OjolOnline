extends Node3D
# Lobby: karakter + motor, hotbar Karakter|Event|Vault|Settings, tombol Mulai

const BIKE_COLORS := ["2e9e4f", "e74c3c", "2980b9", "f39c12", "8e44ad", "2d3436"]

var pivot: Node3D
var char_node: Node3D
var bike_node: Node3D
var holder: PanelContainer
var holder_box: VBoxContainer
var ui: CanvasLayer
var tab := ""
var info_lbl: Label
var a: Dictionary

func _ready() -> void:
	a = Global.acc()
	if a.is_empty():
		get_tree().change_scene_to_file("res://scenes/Auth.tscn")
		return
	_env()
	_model()
	_ui()

func _env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("16263f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.8
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, -30, 0)
	l.shadow_enabled = int(Global.settings.quality) >= 1
	add_child(l)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.3, 5.0)
	add_child(cam)
	cam.look_at(Vector3(0.6, 0.95, 0))
	pivot = Node3D.new()
	pivot.position = Vector3(1.3, 0, 0)
	add_child(pivot)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.6
	cm.bottom_radius = 2.7
	cm.height = 0.2
	disc.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("233b5c")
	disc.material_override = m
	disc.position.y = -0.1
	pivot.add_child(disc)

func _model() -> void:
	if char_node: char_node.queue_free()
	if bike_node: bike_node.queue_free()
	char_node = CharacterBuilder.build(int(a.char))
	char_node.position = Vector3(-0.9, 0, 0)
	pivot.add_child(char_node)
	bike_node = CharacterBuilder.build_bike(Color(str(a.bike_color)))
	bike_node.position = Vector3(0.9, 0, 0)
	bike_node.rotation_degrees.y = 90
	pivot.add_child(bike_node)

func _process(delta: float) -> void:
	if pivot: pivot.rotation.y += delta * 0.35

func _ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	info_lbl = Label.new()
	info_lbl.add_theme_font_size_override("font_size", 28)
	info_lbl.add_theme_stylebox_override("normal", Global.panel_box(Color(0, 0, 0, 0.5), 14))
	info_lbl.position = Vector2(20, 16)
	root.add_child(info_lbl)
	_refresh_info()
	# hotbar
	var hot := HBoxContainer.new()
	hot.add_theme_constant_override("separation", 10)
	for n in ["Karakter", "Event", "Vault", "Settings"]:
		var b := Global.make_btn(n, func(): _open_tab(n), 70, Color("22344f"), 24)
		b.custom_minimum_size.x = 170
		hot.add_child(b)
	root.add_child(hot)
	hot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	# tombol mulai (pojok kanan bawah)
	var start := Global.make_btn("MULAI", _start, 96, Color("1fa34a"), 40)
	start.custom_minimum_size.x = 320
	root.add_child(start)
	start.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	# panel tab
	holder = PanelContainer.new()
	holder.add_theme_stylebox_override("panel", Global.panel_box(Color(0.07, 0.1, 0.15, 0.94), 20))
	holder.custom_minimum_size = Vector2(560, 0)
	holder.visible = false
	root.add_child(holder)
	holder.position = Vector2(20, 90)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(540, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	holder.add_child(sc)
	holder_box = VBoxContainer.new()
	holder_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder_box.add_theme_constant_override("separation", 10)
	sc.add_child(holder_box)

func _refresh_info() -> void:
	info_lbl.text = "  %s   |   %s  " % [a.driver, Global.rupiah(int(a.money))]

func _clear() -> void:
	for c in holder_box.get_children():
		holder_box.remove_child(c)
		c.queue_free()

func _title(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color("5ee08a"))
	holder_box.add_child(l)

func _text(t: String, sz: int = 22) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	holder_box.add_child(l)
	return l

func _open_tab(n: String) -> void:
	if tab == n and holder.visible:
		holder.visible = false
		return
	tab = n
	holder.visible = true
	_clear()
	match n:
		"Karakter": _tab_char()
		"Event": _coming("Event", "Event harian, misi musiman & hadiah akan hadir di versi berikutnya.")
		"Vault": _coming("Vault", "Brankas item, skin motor & koleksi akan hadir di versi berikutnya.")
		"Settings": _tab_settings()

func _coming(t: String, d: String) -> void:
	_title(t)
	var l := _text("COMING SOON", 46)
	l.add_theme_color_override("font_color", Color("f1c40f"))
	_text(d)

func _tab_char() -> void:
	_title("Pilih Karakter")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	holder_box.add_child(g)
	for i in Global.CHARACTERS.size():
		var b := Global.make_btn(Global.CHARACTERS[i].name, func(): _pick_char(i), 64,
			Color("1fa34a") if i == int(a.char) else Color("2a3b55"), 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	_text("Warna motor", 24)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	holder_box.add_child(h)
	for c in BIKE_COLORS:
		var b := Global.make_btn("", func(): _pick_bike(c), 56, Color(c), 20)
		b.custom_minimum_size.x = 70
		h.add_child(b)

func _pick_char(i: int) -> void:
	a.char = i
	Global.save_all()
	_model()
	_clear()
	_tab_char()

func _pick_bike(c: String) -> void:
	a.bike_color = c
	Global.save_all()
	_model()

func _tab_settings() -> void:
	var s := Global.settings
	_title("Settings")
	_text("Grafik", 26)
	var q := OptionButton.new()
	for n in ["Rendah (hemat baterai)", "Sedang", "Tinggi"]:
		q.add_item(n)
	q.selected = int(s.quality)
	q.custom_minimum_size.y = 52
	q.item_selected.connect(func(i): s.quality = i; Global.apply_settings(); Global.save_all())
	holder_box.add_child(q)
	_text("Performa (batas FPS)", 26)
	var f := OptionButton.new()
	var fps := [30, 60, 90]
	for n in fps:
		f.add_item(str(n) + " FPS")
	f.selected = maxi(0, fps.find(int(s.fps)))
	f.custom_minimum_size.y = 52
	f.item_selected.connect(func(i): s.fps = fps[i]; Global.apply_settings(); Global.save_all())
	holder_box.add_child(f)
	var cb := CheckBox.new()
	cb.text = "Tampilkan FPS"
	cb.button_pressed = bool(s.show_fps)
	cb.toggled.connect(func(on): s.show_fps = on; Global.save_all())
	holder_box.add_child(cb)
	_text("Kontrol", 26)
	_slider("Ukuran joystick", "joy_size", 110, 260, 5)
	_slider("Transparansi joystick", "joy_alpha", 0.2, 1.0, 0.05)
	_slider("Sensitivitas kamera", "sens", 0.002, 0.015, 0.001)
	_slider("Ukuran tombol", "btn_scale", 0.7, 1.5, 0.05)
	var lh := CheckBox.new()
	lh.text = "Mode kidal (tukar kiri/kanan)"
	lh.button_pressed = bool(s.left_handed)
	lh.toggled.connect(func(on): s.left_handed = on; Global.save_all())
	holder_box.add_child(lh)
	_text("Posisi tombol bisa digeser: di dalam game buka MENU > Edit Posisi Tombol.", 18)
	_text("Update", 26)
	var res := _text("Versi " + Global.VERSION, 20)
	holder_box.add_child(Global.make_btn("CEK UPDATE", func():
		res.text = "Memeriksa..."
		Global.check_update(func(t): res.text = t), 52, Color("2980b9"), 22))
	holder_box.add_child(Global.make_btn("KELUAR AKUN", func():
		Global.current = ""
		get_tree().change_scene_to_file("res://scenes/Auth.tscn"), 52, Color("c0392b"), 22))

func _slider(label: String, key: String, mn: float, mx: float, step: float) -> void:
	_text(label, 20)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step
	sl.value = float(Global.settings[key])
	sl.custom_minimum_size.y = 36
	sl.value_changed.connect(func(v): Global.settings[key] = v; Global.save_all())
	holder_box.add_child(sl)

func _start() -> void:
	Global.save_all()
	get_tree().change_scene_to_file("res://scenes/World.tscn")
  
