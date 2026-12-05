extends Node3D
# Lobby: karakter + motor, hotbar Karakter|Event|Vault|Settings, tombol Mulai

const BIKE_COLORS := [["Merah", "d3202a"], ["Hitam", "1a1a1e"], ["Biru", "1565e0"], ["Pink", "e0408f"], ["Silver", "b9bec7"], ["Putih", "f1f3f6"]]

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
	env.background_color = Color("0b1226")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.85)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color("0b1226")
	env.fog_density = 0.03
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-38, -28, 0)
	l.light_color = Color("fff1dc")
	l.light_energy = 1.1
	l.shadow_enabled = int(Global.settings.quality) >= 1
	add_child(l)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-2.5, 2.5, -2.5)
	rim.light_color = Color("00d68f")
	rim.light_energy = 1.6
	rim.omni_range = 9.0
	add_child(rim)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.35, 5.2)
	cam.fov = 52
	add_child(cam)
	cam.look_at(Vector3(0.7, 0.95, 0))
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
	m.albedo_color = Color("1a2a47")
	m.metallic = 0.5
	m.roughness = 0.25
	disc.material_override = m
	disc.position.y = -0.1
	pivot.add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.45
	tm.outer_radius = 2.6
	tm.rings = 48
	tm.ring_segments = 6
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color("00a870")
	rm.emission_enabled = true
	rm.emission = Color("00a870")
	rm.emission_energy_multiplier = 1.1
	ring.material_override = rm
	ring.position.y = 0.02
	pivot.add_child(ring)
	if int(Global.settings.quality) >= 1:
		var sp := CPUParticles3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.025
		sm.height = 0.05
		sm.radial_segments = 6
		sm.rings = 3
		sp.mesh = sm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color("9dffd9")
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sp.material_override = pm
		sp.amount = 40
		sp.lifetime = 4.0
		sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sp.emission_sphere_radius = 2.4
		sp.direction = Vector3.UP
		sp.spread = 10.0
		sp.initial_velocity_min = 0.2
		sp.initial_velocity_max = 0.5
		sp.gravity = Vector3.ZERO
		sp.position.y = 0.1
		add_child(sp)
		sp.position = pivot.position + Vector3(0, 0.1, 0)

func _model() -> void:
	if char_node: char_node.queue_free()
	if bike_node: bike_node.queue_free()
	char_node = CharacterBuilder.build(int(a.char))
	char_node.position = Vector3(-0.9, 0, 0.2)
	pivot.add_child(char_node)
	bike_node = CharacterBuilder.build_bike(Color(str(a.bike_color)))
	bike_node.position = Vector3(0.95, 0, 0)
	bike_node.rotation_degrees.y = 90
	pivot.add_child(bike_node)
	(bike_node.get_meta("headlight") as SpotLight3D).visible = false
	t_anim = 0.0

var t_anim := 0.0

func _process(delta: float) -> void:
	if pivot: pivot.rotation.y += delta * 0.32
	t_anim += delta
	if char_node:
		CharacterBuilder.pose(char_node, false, 0.0, t_anim)
		CharacterBuilder.wave(char_node, t_anim) if fmod(t_anim, 8.0) < 2.0 else null
		if fmod(t_anim, 8.0) >= 2.0:
			var ar: Node3D = char_node.get_meta("arm_r")
			ar.rotation.z = 0.0
			(char_node.get_meta("elbow_r") as Node3D).rotation.z = 0.0

var hot_btns := {}

func _ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	# kartu profil
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Global.glass(Color(0.05, 0.07, 0.12, 0.8), 22))
	root.add_child(pc)
	Global.place(pc, "tl", 320, 80, 20, 16)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pc.add_child(hb)
	var av := AppIcon.new("avatar")
	av.c1 = Global.ACCENT
	av.c2 = Color("06281c")
	av.text = str(a.driver)
	av.custom_minimum_size = Vector2(52, 52)
	hb.add_child(av)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -2)
	hb.add_child(vb)
	var nl := Label.new()
	nl.text = str(a.driver)
	nl.add_theme_font_size_override("font_size", 20)
	nl.add_theme_font_override("font", Global.font_bold)
	vb.add_child(nl)
	info_lbl = Label.new()
	info_lbl.add_theme_font_size_override("font_size", 17)
	info_lbl.add_theme_color_override("font_color", Global.ACCENT)
	vb.add_child(info_lbl)
	_refresh_info()
	var ver := Label.new()
	ver.text = "Ojol Online  ·  Beta " + Global.VERSION
	ver.add_theme_font_size_override("font_size", 14)
	ver.modulate = Color(1, 1, 1, 0.55)
	root.add_child(ver)
	Global.place(ver, "tr", 300, 24, 24, 22)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# hotbar
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", Global.glass(Color(0.05, 0.07, 0.12, 0.82), 30))
	root.add_child(dock)
	Global.place(dock, "bl", 640, 92, 20, 18)
	var hot := HBoxContainer.new()
	hot.add_theme_constant_override("separation", 8)
	dock.add_child(hot)
	for n in ["Karakter", "Event", "Vault", "Settings"]:
		var b := Global.make_btn(n, func(): _open_tab(n), 58, Color("1b2740"), 19)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hot.add_child(b)
		hot_btns[n] = b
	# tombol mulai (kanan bawah)
	var start := Global.make_btn("MULAI  ▶", _start, 92, Global.ACCENT, 34)
	root.add_child(start)
	Global.place(start, "br", 320, 92, 20, 18)
	var tw := create_tween().set_loops()
	tw.tween_property(start, "modulate", Color(1.15, 1.15, 1.15), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(start, "modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)
	# panel tab
	holder = PanelContainer.new()
	holder.add_theme_stylebox_override("panel", Global.glass(Color(0.06, 0.08, 0.14, 0.95), 26))
	holder.visible = false
	root.add_child(holder)
	Global.place(holder, "tl", 580, 470, 20, 108)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(540, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	holder.add_child(sc)
	holder_box = VBoxContainer.new()
	holder_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder_box.add_theme_constant_override("separation", 10)
	sc.add_child(holder_box)
	Global.pop_in(pc, 0.05, Vector2(-40, 0))
	Global.pop_in(dock, 0.15, Vector2(0, 50))
	Global.pop_in(start, 0.25, Vector2(60, 0))

func _refresh_info() -> void:
	info_lbl.text = Global.rupiah(int(a.money))

func _clear() -> void:
	for c in holder_box.get_children():
		holder_box.remove_child(c)
		c.queue_free()

func _title(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_font_override("font", Global.font_bold)
	l.add_theme_color_override("font_color", Global.ACCENT)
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
	Global.pop_in(holder, 0.0, Vector2(-30, 0))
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
			Global.ACCENT if i == int(a.char) else Color("1b2740"), 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	_text("Motor: Skuter Matic Beat — pilih warna", 22)
	var h := GridContainer.new()
	h.columns = 3
	h.add_theme_constant_override("h_separation", 8)
	h.add_theme_constant_override("v_separation", 8)
	holder_box.add_child(h)
	for c in BIKE_COLORS:
		var sel: bool = str(a.bike_color) == c[1]
		var b := Global.make_btn(c[0], func(): _pick_bike(c[1]), 52, Color(c[1]), 18)
		if c[0] in ["Silver", "Putih"]:
			b.add_theme_color_override("font_color", Color("1a1a1e"))
			b.add_theme_color_override("font_hover_color", Color("1a1a1e"))
			b.add_theme_color_override("font_pressed_color", Color("1a1a1e"))
		if sel:
			for st in ["normal", "hover", "pressed", "focus"]:
				var sb := b.get_theme_stylebox(st).duplicate() as StyleBoxFlat
				sb.border_color = Global.ACCENT
				sb.set_border_width_all(4)
				b.add_theme_stylebox_override(st, sb)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_clear()
	_tab_char()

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
