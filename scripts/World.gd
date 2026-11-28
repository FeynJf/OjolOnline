extends Node3D
# Dunia terbuka tanpa batas (chunk prosedural), kontrol sentuh, toko, pelabuhan/bandara, order ojol

const CHUNK := 40.0
const RADIUS := 3
const HUB_STEP := 1000
const LM := {"toko": Vector3(-13, 0, -13), "pelabuhan": Vector3(13, 0, -13), "bandara": Vector3(13, 0, 13)}
const LM_LABEL := {"toko": "TOKO HP", "pelabuhan": "PELABUHAN", "bandara": "BANDARA"}
const LM_COLOR := {"toko": Color("2e86de"), "pelabuhan": Color("16a5a5"), "bandara": Color("8395a7")}
const LM_ACTION := {"toko": "MASUK TOKO", "pelabuhan": "NAIK KAPAL", "bandara": "NAIK PESAWAT"}
const BTN_DEF := {
	"phone": Vector2(0.90, 0.04), "mode": Vector2(0.78, 0.74), "jump": Vector2(0.89, 0.58),
	"interact": Vector2(0.62, 0.52), "menu": Vector2(0.02, 0.03),
}
const PHONES := [
	{"name": "Ojolphone A1", "price": 1200000, "color": "3498db"},
	{"name": "Ojolphone Pro", "price": 1900000, "color": "9b59b6"},
	{"name": "Ojolphone Max", "price": 4500000, "color": "e67e22"},
]
const GROUND := {
	"Jawa": Color("5f9f4a"), "Sumatra": Color("4f8f4f"), "Kalimantan": Color("3f7f45"), "Sulawesi": Color("6a9a4a"),
	"Bali": Color("7aa84a"), "Nusa Tenggara": Color("a89a55"), "Maluku": Color("4a9a6a"), "Papua": Color("3a7a50"),
}
const PALETTE := [Color("e8d8b0"), Color("c9d1d9"), Color("d99a7b"), Color("a8c5a0"), Color("b9a7d1"), Color("e6c35c"), Color("9fb6cd")]
const NAMES := ["Rina", "Dimas", "Putri", "Hendra", "Sari", "Bayu", "Lestari", "Fajar", "Wulan", "Rizky"]
const WIN_SHADER := """
shader_type spatial;
uniform vec4 base : source_color = vec4(0.6, 0.6, 0.6, 1.0);
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float side = 1.0 - step(0.5, abs(wnor.y));
	float h = abs(wnor.x) > 0.5 ? wpos.z : wpos.x;
	float fx = fract(h / 3.0);
	float fy = fract(wpos.y / 3.5);
	float win = step(0.2, fx) * step(fx, 0.8) * step(0.25, fy) * step(fy, 0.75) * side * step(1.5, wpos.y);
	ALBEDO = mix(base.rgb, vec3(0.12, 0.2, 0.32), win);
	ROUGHNESS = mix(0.9, 0.25, win);
}
"""

var a: Dictionary
var player: CharacterBody3D
var visual: Node3D
var char_node: Node3D
var bike_node: Node3D
var cam_pivot: Node3D
var cam: Camera3D
var chunk_root: Node3D
var chunks := {}
var last_chunk := Vector2i(99999999, 99999999)
var island_seed := 0
var ground_color := Color("5f9f4a")
var unit_box := BoxMesh.new()
var trunk_mesh := CylinderMesh.new()
var leaf_mesh := SphereMesh.new()
var shader := Shader.new()
var bmats := {}
var smats := {}
var parked_bike: Node3D = null

var yaw := 0.0
var pitch := -0.28
var on_bike := true
var move_vec := Vector2.ZERO
var joy_id := -1
var look_id := -1
var joy_origin := Vector2.ZERO
var jump_req := false
var anim_t := 0.0
var save_t := 0.0
var interact_t := 0.0

# HUD
var hud: CanvasLayer
var btns := {}
var joy_base: Panel
var joy_knob: Panel
var money_lbl: Label
var info_lbl: Label
var speed_lbl: Label
var order_lbl: Label
var cancel_btn: Button
var fps_lbl: Label
var fade: ColorRect
var popup: Control = null
var offer_panel: PanelContainer = null
var phone: Control
var phone_open := false
var edit_mode := false
var edit_done: Button
var near_lm := ""

# order ojol
var order_state := "none"
var order := {}
var order_timer := 8.0
var marker: Node3D = null

func _ready() -> void:
	a = Global.acc()
	if a.is_empty():
		get_tree().change_scene_to_file("res://scenes/Auth.tscn")
		return
	unit_box.size = Vector3.ONE
	trunk_mesh.top_radius = 0.25
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 2.0
	leaf_mesh.radius = 1.6
	leaf_mesh.height = 3.2
	shader.code = WIN_SHADER
	_set_island(str(a.island))
	_environment()
	chunk_root = Node3D.new()
	add_child(chunk_root)
	_make_player()
	_build_hud()
	phone = (load("res://scripts/Phone.gd") as GDScript).new()
	phone.world = self
	hud.add_child(phone)
	phone.visible = false
	if a.driver_online:
		order_timer = randf_range(5, 9)
	_update_chunks()
	_update_hud()

func _set_island(n: String) -> void:
	a.island = n
	island_seed = hash(n)
	ground_color = GROUND.get(n, Color("5f9f4a"))

func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4a90d9")
	sm.sky_horizon_color = Color("bcd6f0")
	sm.ground_horizon_color = Color("bcd6f0")
	sm.ground_bottom_color = Color("8aa0b8")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("bcd6f0")
	env.fog_density = 0.011
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-52, -30, 0)
	l.shadow_enabled = int(Global.settings.quality) >= 1
	l.directional_shadow_max_distance = 70
	add_child(l)

# ---------------- pemain ----------------
func _make_player() -> void:
	player = CharacterBody3D.new()
	add_child(player)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	player.add_child(cs)
	visual = Node3D.new()
	player.add_child(visual)
	char_node = CharacterBuilder.build(int(a.char))
	visual.add_child(char_node)
	bike_node = CharacterBuilder.build_bike(Color(str(a.bike_color)))
	visual.add_child(bike_node)
	_apply_mode()
	var p: Array = a.pos
	if p.size() == 3:
		player.position = Vector3(p[0], maxf(float(p[1]), 0.5) + 0.5, p[2])
	else:
		var hub: Vector2i = Global.ISLANDS[str(a.island)]
		player.position = Vector3(hub.x * CHUNK + CHUNK / 2.0, 1.5, hub.y * CHUNK + CHUNK / 2.0 + 6.0)
	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	cam = Camera3D.new()
	cam.position = Vector3(0, 0, 7.5)
	cam.far = 700
	cam_pivot.add_child(cam)
	cam.make_current()

func _apply_mode() -> void:
	bike_node.visible = on_bike
	CharacterBuilder.pose(char_node, on_bike)

func toggle_mode() -> void:
	if on_bike:
		on_bike = false
		parked_bike = CharacterBuilder.build_bike(Color(str(a.bike_color)))
		parked_bike.position = player.position + Vector3(sin(visual.rotation.y), 0, cos(visual.rotation.y)) * 1.2
		parked_bike.position.y = player.position.y
		parked_bike.rotation.y = visual.rotation.y
		add_child(parked_bike)
	else:
		if parked_bike and player.position.distance_to(parked_bike.position) < 4.5:
			parked_bike.queue_free()
			parked_bike = null
			on_bike = true
		else:
			Global.toast("Dekati motor untuk menaikinya")
			return
	_apply_mode()
	btns["mode"].text = "MOTOR" if on_bike else "JALAN"

func _physics_process(delta: float) -> void:
	if player == null: return
	var inp := move_vec
	if joy_id == -1:
		var k := Vector2.ZERO
		if Input.is_key_pressed(KEY_W): k.y -= 1
		if Input.is_key_pressed(KEY_S): k.y += 1
		if Input.is_key_pressed(KEY_A): k.x -= 1
		if Input.is_key_pressed(KEY_D): k.x += 1
		if Input.is_key_pressed(KEY_SPACE): jump_req = true
		if k != Vector2.ZERO: inp = k.normalized()
	if _blocked(): inp = Vector2.ZERO
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var wish := right * inp.x + fwd * (-inp.y)
	if wish.length() > 1.0: wish = wish.normalized()
	var spd := 17.0 if on_bike else 4.8
	var hv := Vector3(player.velocity.x, 0, player.velocity.z)
	hv = hv.move_toward(wish * spd, (24.0 if on_bike else 32.0) * delta)
	player.velocity.x = hv.x
	player.velocity.z = hv.z
	if not player.is_on_floor():
		player.velocity.y -= 26.0 * delta
	elif jump_req:
		player.velocity.y = 6.5 if on_bike else 7.5
	jump_req = false
	player.move_and_slide()
	if player.position.y < -30:
		player.position = Vector3(player.position.x, 3, player.position.z)
		player.velocity = Vector3.ZERO
	if hv.length() > 0.6:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(hv.x, hv.z), minf(1.0, 10.0 * delta))
	if not on_bike:
		anim_t += hv.length() * delta * 1.7
		CharacterBuilder.pose(char_node, false, sin(anim_t) * 0.8 * clampf(hv.length() / 3.0, 0, 1))
	cam_pivot.position = player.position + Vector3(0, 1.7, 0)
	cam_pivot.rotation = Vector3(pitch, yaw, 0)
	speed_lbl.text = "%d km/j" % int(hv.length() * 3.6)

func _process(delta: float) -> void:
	if player == null: return
	_update_chunks()
	save_t += delta
	if save_t > 20.0:
		save_t = 0
		_save_pos()
		Global.save_all()
	interact_t -= delta
	if interact_t <= 0:
		interact_t = 0.2
		_update_interact()
	if fps_lbl:
		fps_lbl.visible = bool(Global.settings.show_fps)
		fps_lbl.text = "%d FPS" % Engine.get_frames_per_second()
	_order_logic(delta)

func _save_pos() -> void:
	if player:
		a.pos = [player.position.x, player.position.y, player.position.z]

func _blocked() -> bool:
	return popup != null or phone_open or edit_mode

# ---------------- input sentuh ----------------
func _over_ui(p: Vector2) -> bool:
	for k in btns:
		var b: Button = btns[k]
		if b.visible and b.get_global_rect().has_point(p):
			return true
	if offer_panel and offer_panel.get_global_rect().has_point(p): return true
	if cancel_btn and cancel_btn.visible and cancel_btn.get_global_rect().has_point(p): return true
	return false

func _unhandled_input(e: InputEvent) -> void:
	if _blocked(): return
	var vp := get_viewport().get_visible_rect().size
	var lh: bool = Global.settings.left_handed
	if e is InputEventScreenTouch:
		if e.pressed:
			if _over_ui(e.position): return
			var left_zone: bool = (e.position.x < vp.x * 0.5) != lh
			if left_zone and joy_id == -1:
				joy_id = e.index
				joy_origin = e.position
				var sz: float = Global.settings.joy_size
				joy_base.size = Vector2(sz, sz)
				joy_base.position = joy_origin - joy_base.size / 2.0
				joy_knob.size = Vector2(sz * 0.45, sz * 0.45)
				joy_knob.position = joy_origin - joy_knob.size / 2.0
				joy_base.visible = true
				joy_knob.visible = true
			elif not left_zone and look_id == -1:
				look_id = e.index
		else:
			if e.index == joy_id:
				joy_id = -1
				move_vec = Vector2.ZERO
				joy_base.visible = false
				joy_knob.visible = false
			if e.index == look_id:
				look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == joy_id:
			var maxr: float = float(Global.settings.joy_size) * 0.5
			var d: Vector2 = (e.position - joy_origin)
			move_vec = (d / maxr).limit_length(1.0)
			joy_knob.position = joy_origin + move_vec * maxr - joy_knob.size / 2.0
		elif e.index == look_id:
			var s: float = Global.settings.sens
			yaw -= e.relative.x * s
			pitch = clampf(pitch - e.relative.y * s, -1.15, 0.25)

# ---------------- chunk dunia ----------------
func _bmat(c: Color) -> ShaderMaterial:
	var k := c.to_html(false)
	if not bmats.has(k):
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("base", c)
		bmats[k] = m
	return bmats[k]

func _smat(c: Color) -> StandardMaterial3D:
	var k := c.to_html(false)
	if not smats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		smats[k] = m
	return smats[k]

func _update_chunks() -> void:
	var c := Vector2i(floori(player.position.x / CHUNK), floori(player.position.z / CHUNK))
	if c == last_chunk: return
	last_chunk = c
	for dx in range(-RADIUS, RADIUS + 1):
		for dz in range(-RADIUS, RADIUS + 1):
			var k := Vector2i(c.x + dx, c.y + dz)
			if not chunks.has(k):
				chunks[k] = _make_chunk(k)
	for k in chunks.keys():
		if absi(k.x - c.x) > RADIUS + 1 or absi(k.y - c.y) > RADIUS + 1:
			chunks[k].queue_free()
			chunks.erase(k)

func _clear_chunks() -> void:
	for k in chunks.keys():
		chunks[k].queue_free()
	chunks.clear()
	last_chunk = Vector2i(99999999, 99999999)

func _slab(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = unit_box
	mi.scale = size
	mi.position = pos
	mi.material_override = _smat(c)
	parent.add_child(mi)

func _make_chunk(k: Vector2i) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(k.x * CHUNK + CHUNK / 2.0, 0, k.y * CHUNK + CHUNK / 2.0)
	chunk_root.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(k.x, k.y, island_seed))
	var hub := posmod(k.x, HUB_STEP) == 0 and posmod(k.y, HUB_STEP) == 0
	var g := StaticBody3D.new()
	g.position = Vector3(0, -0.5, 0)
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(CHUNK, 1, CHUNK)
	gs.shape = gb
	g.add_child(gs)
	var gm := MeshInstance3D.new()
	gm.mesh = unit_box
	gm.scale = Vector3(CHUNK, 1, CHUNK)
	gm.material_override = _smat(ground_color)
	g.add_child(gm)
	n.add_child(g)
	_slab(n, Vector3(CHUNK, 0.06, 8), Vector3(0, 0.03, 0), Color("33363b"))
	_slab(n, Vector3(8, 0.06, CHUNK), Vector3(0, 0.03, 0), Color("33363b"))
	_slab(n, Vector3(CHUNK, 0.07, 0.25), Vector3(0, 0.035, 0), Color("e8d56a"))
	_slab(n, Vector3(0.25, 0.07, CHUNK), Vector3(0, 0.035, 0), Color("e8d56a"))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var cen := Vector3(sx * 13.0, 0, sz * 13.0)
			var key := ""
			if hub:
				for kk in LM:
					if LM[kk].is_equal_approx(cen): key = kk
			if key != "":
				_add_building(n, cen, Vector3(10, 12 if key == "toko" else 9, 10), LM_COLOR[key], LM_LABEL[key])
			elif rng.randf() < 0.8:
				var s := Vector3(rng.randf_range(6, 9.5), rng.randf_range(6, 14 if hub else 36), rng.randf_range(6, 9.5))
				var off := Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))
				_add_building(n, cen + off, s, PALETTE[rng.randi() % PALETTE.size()])
			else:
				for i in 3:
					_add_tree(n, cen + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
	if int(Global.settings.quality) >= 1 and rng.randf() < 0.25:
		var npc := CharacterBuilder.build(rng.randi() % Global.CHARACTERS.size())
		npc.position = Vector3(rng.randf_range(-17, 17), 0, 4.3 * (1 if rng.randf() < 0.5 else -1))
		npc.rotation.y = rng.randf() * TAU
		n.add_child(npc)
	return n

func _add_building(parent: Node3D, pos: Vector3, size: Vector3, c: Color, label: String = "") -> void:
	var b := StaticBody3D.new()
	b.position = pos + Vector3(0, size.y / 2.0, 0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = unit_box
	mi.scale = size
	mi.material_override = _bmat(c)
	b.add_child(mi)
	if label != "":
		var l := Label3D.new()
		l.text = label
		l.font_size = 140
		l.pixel_size = 0.012
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 24
		l.position = Vector3(0, size.y / 2.0 + 2.2, 0)
		l.no_depth_test = true
		b.add_child(l)
	parent.add_child(b)

func _add_tree(parent: Node3D, pos: Vector3) -> void:
	var t := MeshInstance3D.new()
	t.mesh = trunk_mesh
	t.position = pos + Vector3(0, 1, 0)
	t.material_override = _smat(Color("6b4a2b"))
	parent.add_child(t)
	var f := MeshInstance3D.new()
	f.mesh = leaf_mesh
	f.position = pos + Vector3(0, 3.2, 0)
	f.material_override = _smat(Color("2f7d3a"))
	parent.add_child(f)

# ---------------- HUD ----------------
func _circ(key: String, text: String, sz: float, col: Color) -> Button:
	var s := sz * float(Global.settings.btn_scale)
	var b := Button.new()
	b.text = text
	b.size = Vector2(s, s)
	b.custom_minimum_size = Vector2(s, s)
	b.add_theme_font_size_override("font_size", int(s * 0.2))
	for st in ["normal", "hover", "pressed", "focus"]:
		var c := Color(col, 0.78)
		if st == "pressed": c = Color(col.darkened(0.3), 0.95)
		b.add_theme_stylebox_override(st, Global.panel_box(c, int(s / 2.0)))
	hud.add_child(b)
	btns[key] = b
	b.gui_input.connect(func(ev):
		if edit_mode and ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			b.position += ev.relative)
	return b

func _label(sz: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_stylebox_override("normal", Global.panel_box(Color(0, 0, 0, 0.45), 12))
	hud.add_child(l)
	return l

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	joy_base = Panel.new()
	joy_base.add_theme_stylebox_override("panel", Global.panel_box(Color(1, 1, 1, float(Global.settings.joy_alpha) * 0.4), 200))
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_base.visible = false
	hud.add_child(joy_base)
	joy_knob = Panel.new()
	joy_knob.add_theme_stylebox_override("panel", Global.panel_box(Color(1, 1, 1, float(Global.settings.joy_alpha)), 200))
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.visible = false
	hud.add_child(joy_knob)
	_circ("phone", "HP", 96, Color("2e86de")).pressed.connect(func(): if not edit_mode: open_phone())
	_circ("mode", "MOTOR", 110, Color("1fa34a")).pressed.connect(func(): if not edit_mode: toggle_mode())
	_circ("jump", "LOMPAT", 120, Color("e67e22")).pressed.connect(func(): if not edit_mode: jump_req = true)
	_circ("interact", "AKSI", 120, Color("8e44ad")).pressed.connect(func(): if not edit_mode: _interact())
	_circ("menu", "MENU", 84, Color("555e6b")).pressed.connect(func(): if not edit_mode: _open_menu())
	btns["phone"].visible = bool(a.has_phone)
	btns["interact"].visible = false
	money_lbl = _label(26)
	money_lbl.position = Vector2(130, 14)
	info_lbl = _label(20)
	info_lbl.position = Vector2(130, 60)
	speed_lbl = _label(24)
	speed_lbl.position = Vector2(20, 640)
	order_lbl = _label(24)
	order_lbl.position = Vector2(400, 14)
	order_lbl.visible = false
	cancel_btn = Global.make_btn("BATAL", _cancel_order, 46, Color("c0392b"), 20)
	cancel_btn.position = Vector2(400, 66)
	cancel_btn.size = Vector2(120, 46)
	cancel_btn.visible = false
	hud.add_child(cancel_btn)
	fps_lbl = _label(18)
	fps_lbl.position = Vector2(20, 100)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fade)
	edit_done = Global.make_btn("SELESAI EDIT", _finish_edit, 64, Color("1fa34a"), 26)
	edit_done.custom_minimum_size.x = 260
	edit_done.visible = false
	hud.add_child(edit_done)
	edit_done.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 20)
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()

func _layout_frac(k: String) -> Vector2:
	var l: Dictionary = Global.settings.layout
	if l.has(k):
		return Vector2(l[k][0], l[k][1])
	return BTN_DEF[k]

func _apply_layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var lh: bool = Global.settings.left_handed
	for k in btns:
		var b: Button = btns[k]
		var f := _layout_frac(k)
		var x := f.x * vp.x
		if lh: x = vp.x - x - b.size.x
		b.position = Vector2(x, f.y * vp.y)
	speed_lbl.position = Vector2(20, vp.y - 80)

func _finish_edit() -> void:
	var vp := get_viewport().get_visible_rect().size
	var lh: bool = Global.settings.left_handed
	for k in btns:
		var b: Button = btns[k]
		var x := b.position.x
		if lh: x = vp.x - x - b.size.x
		Global.settings.layout[k] = [x / vp.x, b.position.y / vp.y]
	edit_mode = false
	edit_done.visible = false
	Global.save_all()
	_update_hud()
	Global.toast("Posisi tombol disimpan")

func _update_hud() -> void:
	money_lbl.text = " " + Global.rupiah(int(a.money)) + " "
	var t := Time.get_time_dict_from_system()
	info_lbl.text = " %s | %02d:%02d " % [a.island, t.hour, t.minute]
	btns["phone"].visible = bool(a.has_phone) and not edit_mode
	btns["mode"].text = "MOTOR" if on_bike else "JALAN"
	if order_state == "active":
		order_lbl.visible = true
		cancel_btn.visible = true
	else:
		order_lbl.visible = false
		cancel_btn.visible = false

# ---------------- popup ----------------
func show_popup(title: String) -> VBoxContainer:
	close_popup()
	popup = Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(popup)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(cc)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", Global.panel_box(Color(0.09, 0.12, 0.17, 0.97), 22))
	pan.custom_minimum_size = Vector2(640, 0)
	cc.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 34)
	t.add_theme_color_override("font_color", Color("5ee08a"))
	v.add_child(t)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	v.add_child(body)
	v.add_child(Global.make_btn("TUTUP", close_popup, 52, Color("555e6b"), 22))
	return body

func close_popup() -> void:
	if popup:
		popup.queue_free()
		popup = null

func _row(box: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 22)
	box.add_child(l)
	return l

func _open_menu() -> void:
	var b := show_popup("MENU")
	b.add_child(Global.make_btn("LANJUTKAN", close_popup, 56, Color("1fa34a")))
	b.add_child(Global.make_btn("EDIT POSISI TOMBOL", func():
		close_popup()
		edit_mode = true
		edit_done.visible = true
		btns["phone"].visible = true
		btns["interact"].visible = true
		Global.toast("Geser tombol ke posisi yang kamu mau"), 56, Color("2980b9")))
	b.add_child(Global.make_btn("RESET POSISI TOMBOL", func():
		Global.settings.layout = {}
		_apply_layout()
		close_popup(), 56, Color("8e6b2a")))
	b.add_child(Global.make_btn("SIMPAN & KE LOBBY", func():
		_save_pos()
		Global.save_all()
		get_tree().change_scene_to_file("res://scenes/Lobby.tscn"), 56, Color("c0392b")))

# ---------------- landmark & interaksi ----------------
func _hub_center() -> Vector3:
	var hx := roundi(float(last_chunk.x) / HUB_STEP) * HUB_STEP
	var hz := roundi(float(last_chunk.y) / HUB_STEP) * HUB_STEP
	return Vector3(hx * CHUNK + CHUNK / 2.0, 0, hz * CHUNK + CHUNK / 2.0)

func _update_interact() -> void:
	_update_hud()
	near_lm = ""
	var c := _hub_center()
	for k in LM:
		var p: Vector3 = c + LM[k]
		if Vector2(player.position.x - p.x, player.position.z - p.z).length() < 12.0:
			near_lm = k
	var b: Button = btns["interact"]
	b.visible = near_lm != "" and not edit_mode
	if near_lm != "":
		b.text = LM_ACTION[near_lm]

func _interact() -> void:
	match near_lm:
		"toko": _open_store()
		"pelabuhan": _open_transport("kapal")
		"bandara": _open_transport("pesawat")

func _open_store() -> void:
	var b := show_popup("TOKO HP")
	_row(b, "Saldo: " + Global.rupiah(int(a.money)))
	if a.has_phone:
		_row(b, "Kamu sudah punya HP: " + str(a.phone.model))
		return
	_row(b, "Kamu belum punya HP. Pilih salah satu:")
	for p in PHONES:
		var price: int = p.price
		var btn := Global.make_btn("%s  —  %s" % [p.name, Global.rupiah(price)], func(): _buy_phone(p), 60, Color(p.color), 22)
		btn.disabled = int(a.money) < price
		b.add_child(btn)

func _buy_phone(p: Dictionary) -> void:
	if int(a.money) < int(p.price):
		Global.toast("Uang tidak cukup")
		return
	a.money = int(a.money) - int(p.price)
	a.has_phone = true
	a.phone.model = p.name
	a.phone.color = p.color
	Global.save_all()
	close_popup()
	_update_hud()
	Global.toast("Berhasil membeli " + str(p.name) + "! Tekan tombol HP")

func _open_transport(kind: String) -> void:
	var b := show_popup("PELABUHAN" if kind == "kapal" else "BANDARA")
	var found := false
	for t in a.tickets:
		if t.type == kind:
			found = true
			b.add_child(Global.make_btn("Berangkat ke " + str(t.dest), func(): _travel(t), 60, Color("2980b9"), 24))
	if not found:
		_row(b, "Kamu belum punya tiket %s. Beli lewat Store App di HP (tab Tiket)." % kind)

func _travel(t: Dictionary) -> void:
	a.tickets.erase(t)
	close_popup()
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	await tw.finished
	_cancel_order()
	if parked_bike:
		parked_bike.queue_free()
		parked_bike = null
	on_bike = true
	_apply_mode()
	_set_island(str(t.dest))
	_clear_chunks()
	var hub: Vector2i = Global.ISLANDS[str(t.dest)]
	player.velocity = Vector3.ZERO
	player.position = Vector3(hub.x * CHUNK + CHUNK / 2.0, 1.5, hub.y * CHUNK + CHUNK / 2.0 + 6.0)
	_update_chunks()
	Global.save_all()
	await get_tree().create_timer(1.0).timeout
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.8)
	Global.toast("Selamat datang di " + str(t.dest))
	_update_hud()

# ---------------- HP ----------------
func open_phone() -> void:
	if not a.has_phone: return
	phone_open = true
	phone.open_phone()

func on_phone_closed() -> void:
	phone_open = false
	_update_hud()

# ---------------- order ojol ----------------
func set_online(on: bool) -> void:
	a.driver_online = on
	if on:
		order_timer = randf_range(5, 9)
	else:
		_dismiss_offer()
	Global.save_all()

func _order_logic(delta: float) -> void:
	if order_state == "none" and a.driver_online:
		order_timer -= delta
		if order_timer <= 0:
			_offer_order()
	elif order_state == "offered":
		order["ttl"] = float(order.ttl) - delta
		if float(order.ttl) <= 0:
			_dismiss_offer()
			order_timer = randf_range(5, 9)
	elif order_state == "active":
		var d := Vector2(player.position.x - order.dest.x, player.position.z - order.dest.z).length()
		order_lbl.text = " Antar %s ke tujuan: %d m  |  %s " % [order.name, int(d), Global.rupiah(int(order.fare))]
		if d < 9.0:
			_finish_order()

func _offer_order() -> void:
	var ang := randf() * TAU
	var dist := randf_range(160, 520)
	var tx := player.position.x + cos(ang) * dist
	var tz := player.position.z + sin(ang) * dist
	var dest := Vector3((floorf(tx / CHUNK) + 0.5) * CHUNK, 0, (floorf(tz / CHUNK) + 0.5) * CHUNK)
	var real := Vector2(player.position.x - dest.x, player.position.z - dest.z).length()
	order = {"dest": dest, "fare": 10000 + int(real * 25 / 100) * 100, "name": NAMES[randi() % NAMES.size()], "ttl": 20.0}
	order_state = "offered"
	offer_panel = PanelContainer.new()
	offer_panel.add_theme_stylebox_override("panel", Global.panel_box(Color(0.06, 0.25, 0.14, 0.96), 18))
	var v := VBoxContainer.new()
	offer_panel.add_child(v)
	var l := Label.new()
	l.text = "ORDERAN BARU!  %s  —  %d m  —  %s" % [order.name, int(real), Global.rupiah(int(order.fare))]
	l.add_theme_font_size_override("font_size", 24)
	v.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var acc_b := Global.make_btn("TERIMA", _accept_order, 52, Color("1fa34a"), 22)
	acc_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(acc_b)
	var rej_b := Global.make_btn("TOLAK", func():
		_dismiss_offer()
		order_timer = randf_range(5, 9), 52, Color("c0392b"), 22)
	rej_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(rej_b)
	hud.add_child(offer_panel)
	offer_panel.position = Vector2(300, 130)

func _dismiss_offer() -> void:
	if offer_panel:
		offer_panel.queue_free()
		offer_panel = null
	if order_state == "offered":
		order_state = "none"

func _accept_order() -> void:
	if offer_panel:
		offer_panel.queue_free()
		offer_panel = null
	order_state = "active"
	marker = Node3D.new()
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.0
	cm.bottom_radius = 2.0
	cm.height = 90
	beam.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.85, 0.1, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	beam.material_override = m
	beam.position.y = 45
	marker.add_child(beam)
	var l := Label3D.new()
	l.text = "TUJUAN: " + str(order.name)
	l.font_size = 120
	l.pixel_size = 0.03
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.position.y = 95
	marker.add_child(l)
	marker.position = order.dest
	add_child(marker)
	_update_hud()

func _clear_marker() -> void:
	if marker:
		marker.queue_free()
		marker = null

func _cancel_order() -> void:
	_clear_marker()
	if order_state == "active":
		order_state = "none"
		order_timer = randf_range(6, 10)
	_update_hud()

func _finish_order() -> void:
	var fare: int = order.fare
	a.money = int(a.money) + fare
	a.earn = int(a.earn) + fare
	a.orders = int(a.orders) + 1
	a.phone.mails.push_front({"f": "Driver Online", "s": "Pendapatan " + Global.rupiah(fare),
		"b": "Terima kasih, %s! Orderan dengan penumpang %s selesai. Pendapatan %s sudah masuk ke saldo." % [a.driver, order.name, Global.rupiah(fare)]})
	_clear_marker()
	order_state = "none"
	order_timer = randf_range(6, 10)
	Global.toast("Orderan selesai! +" + Global.rupiah(fare))
	Global.save_all()
	_update_hud()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_pos()
		Global.save_all()
