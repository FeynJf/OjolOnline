extends Node3D
# Ojol Online 1.1 — dunia terbuka: siang/malam, lalu lintas, pejalan kaki, minimap, order jemput-antar

const CHUNK := 40.0
const HUB_STEP := 1000
const LM := {"toko": Vector3(-13, 0, -13), "pelabuhan": Vector3(13, 0, -13), "bandara": Vector3(13, 0, 13)}
const LM_LABEL := {"toko": "TOKO HP", "pelabuhan": "PELABUHAN", "bandara": "BANDARA"}
const LM_LETTER := {"toko": "T", "pelabuhan": "P", "bandara": "B"}
const LM_COLOR := {"toko": Color("2e86de"), "pelabuhan": Color("16c4c4"), "bandara": Color("9aa7b8")}
const LM_ACTION := {"toko": "MASUK TOKO", "pelabuhan": "NAIK KAPAL", "bandara": "NAIK PESAWAT"}
const BTN_DEF := {
	"menu": Vector2(0.64, 0.035), "phone": Vector2(0.72, 0.035), "mode": Vector2(0.77, 0.74),
	"jump": Vector2(0.89, 0.58), "interact": Vector2(0.60, 0.50),
}
const PHONES := [
	{"name": "Ojolphone A1", "os": "android", "price": 1200000, "color": "3498db", "desc": "Android • layar punch-hole"},
	{"name": "Ojolphone S", "os": "android", "price": 1700000, "color": "9b59b6", "desc": "Android flagship • widget"},
	{"name": "Ojolphone i15", "os": "ios", "price": 1950000, "color": "2c2c34", "desc": "iPhone • Dynamic Island"},
	{"name": "Ojolphone i Pro Max", "os": "ios", "price": 4500000, "color": "8a7f6b", "desc": "iPhone Pro • titanium"},
]
const PLACES := ["Kedai Kopi Kayu Manis", "Palmeriam Residence", "RS Agung", "Gedung Prima", "Warung Bu Sri", "Toko Maju Jaya", "Stasiun Manggarai", "Pasar Minggu", "Apartemen Casa Grande", "Sekolah Harapan", "Kampus Nusantara", "Mall Kota Baru"]
const STREETS := ["Jl. Melati", "Jl. Mawar", "Jl. Kenanga", "Jl. Merdeka", "Jl. Sudirman", "Jl. Diponegoro", "Jl. Anggrek", "Jl. Pahlawan", "Jl. Kemuning", "Jl. Cendana"]
const GROUND := {
	"Jawa": Color("5b9a47"), "Sumatra": Color("4a8a4e"), "Kalimantan": Color("3c7a44"), "Sulawesi": Color("689a48"),
	"Bali": Color("78a847"), "Nusa Tenggara": Color("a89a55"), "Maluku": Color("46966a"), "Papua": Color("37774e"),
}
const PALETTE := [Color("e9dcc0"), Color("cfd6de"), Color("e0a98a"), Color("b3cdaa"), Color("c3b3da"), Color("ecd078"), Color("a9bfd6"), Color("f0f0f0")]
const CAR_COLORS := [Color("d63031"), Color("0984e3"), Color("fdcb6e"), Color("dfe6e9"), Color("2d3436"), Color("00b894"), Color("6c5ce7")]
const NAMES := ["Rina", "Dimas", "Putri", "Hendra", "Sari", "Bayu", "Lestari", "Fajar", "Wulan", "Rizky"]
const WORLD_SHADER := """
shader_type spatial;
uniform float night = 0.0;
varying vec4 vcol;
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	vcol = COLOR;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float flag = vcol.a;
	float side = 1.0 - step(0.5, abs(wnor.y));
	float h = abs(wnor.x) > 0.5 ? wpos.z : wpos.x;
	vec2 cell = vec2(floor(h / 3.0), floor(wpos.y / 3.5));
	float fx = fract(h / 3.0);
	float fy = fract(wpos.y / 3.5);
	float win = step(0.18, fx) * step(fx, 0.82) * step(0.22, fy) * step(fy, 0.78) * side * step(1.8, wpos.y) * step(0.95, flag);
	float rnd = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float lit = step(0.5, rnd) * night;
	vec3 glass = mix(vec3(0.09, 0.15, 0.25), vec3(1.0, 0.8, 0.42), lit);
	vec3 base = vcol.rgb * mix(0.88, 1.0, clamp(wpos.y / 25.0, 0.0, 1.0));
	ALBEDO = mix(base, glass, win);
	ROUGHNESS = mix(0.85, 0.15, win);
	METALLIC = win * 0.25;
	float lamp = 1.0 - step(0.5, flag);
	EMISSION = glass * win * lit * 1.5 + vcol.rgb * lamp * (0.35 + night * 3.0);
}
"""

# ---------- geometri gabungan (1 mesh per chunk = hemat draw call) ----------
class Geo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	const FACES := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	func _cw(a: Vector3, b: Vector3) -> Vector3:
		return Vector3(a.x * b.x, a.y * b.y, a.z * b.z)
	# flag (alpha): 1.0 = gedung berjendela, 0.8 = polos, 0.3 = bercahaya (lampu)
	func box(ctr: Vector3, sz: Vector3, col: Color, flag: float = 1.0) -> void:
		var h := sz / 2.0
		var cc := col.srgb_to_linear()
		cc.a = flag
		for f in FACES:
			var nrm: Vector3 = f[0]
			var uh := _cw(f[1], h)
			var wh := _cw(f[2], h)
			var fc := ctr + _cw(nrm, h)
			var base := v.size()
			v.append(fc - uh - wh)
			v.append(fc + uh - wh)
			v.append(fc + uh + wh)
			v.append(fc - uh + wh)
			for i in 4:
				n.append(nrm)
				c.append(cc)
			idx.append_array(PackedInt32Array([base, base + 2, base + 1, base, base + 3, base + 2]))
	func build() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

var a: Dictionary
var player: CharacterBody3D
var visual: Node3D
var char_node: Node3D
var bike_node: Node3D
var passenger_node: Node3D = null
var cam_pivot: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var chunk_root: Node3D
var chunks := {}
var pending: Array = []
var last_chunk := Vector2i(99999999, 99999999)
var island_seed := 0
var ground_color := Color("5b9a47")
var render_radius := 3
var world_mat: ShaderMaterial
var smats := {}
var trunk_mesh := CylinderMesh.new()
var leaf_mesh := SphereMesh.new()
var parked_bike: Node3D = null
var exhaust: CPUParticles3D = null
var clouds: Array = []
var cars: Array = []
var peds: Array = []
var beacon_mat: StandardMaterial3D

var game_hour := 9.0
var env_t := 0.0
var night := 0.0
var yaw := 0.0
var pitch := -0.30
var on_bike := true
var move_vec := Vector2.ZERO
var joy_id := -1
var look_id := -1
var joy_origin := Vector2.ZERO
var jump_req := false
var anim_t := 0.0
var save_t := 0.0
var interact_t := 0.0
var idle_cam := 0.0
var last_heading := 0.0
var yaw_rate := 0.0
var lean := 0.0
var cur_speed := 0.0
var wheel_spin := 0.0

# HUD
var hud: CanvasLayer
var btns := {}
var joy_base: Panel
var joy_knob: Panel
var profile_name: Label
var profile_money: Label
var profile_info: Label
var speed_lbl: Label
var order_card: PanelContainer
var order_title: Label
var order_sub: Label
var cancel_btn: Button
var nav_holder: Control
var nav_arrow: Polygon2D
var minimap: Control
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
var order_state := "none"   # none | offered | pickup | ride
var order := {}
var order_timer := 8.0
var marker_pick: Node3D = null
var marker_dest: Node3D = null
var pax_npc: Node3D = null
var offer_bar: ProgressBar
var offer_timer_lbl: Label

func _ready() -> void:
	a = Global.acc()
	if a.is_empty():
		get_tree().change_scene_to_file("res://scenes/Auth.tscn")
		return
	game_hour = float(a.get("hour", 9.0))
	render_radius = 2 if int(Global.settings.quality) == 0 else 3
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.3
	trunk_mesh.height = 2.0
	trunk_mesh.radial_segments = 8
	trunk_mesh.rings = 1
	leaf_mesh.radius = 1.6
	leaf_mesh.height = 3.0
	leaf_mesh.radial_segments = 10
	leaf_mesh.rings = 5
	var sh := Shader.new()
	sh.code = WORLD_SHADER
	world_mat = ShaderMaterial.new()
	world_mat.shader = sh
	beacon_mat = StandardMaterial3D.new()
	beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beacon_mat.disable_fog = true
	beacon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	_update_chunks(true)
	_spawn_traffic()
	_make_clouds()
	_update_env(true)
	_update_hud()

func _set_island(n: String) -> void:
	a.island = n
	island_seed = hash(n)
	ground_color = GROUND.get(n, Color("5b9a47"))

# ---------------- lingkungan: langit, siang/malam ----------------
func _environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 8.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_density = 0.0055
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = int(Global.settings.quality) >= 1
	sun.directional_shadow_max_distance = 75
	sun.shadow_blur = 1.5
	add_child(sun)

func _update_env(_force: bool = false) -> void:
	var t := game_hour
	var elev := sin((t - 6.0) / 12.0 * PI)
	night = 1.0 - smoothstep(-0.12, 0.2, elev)
	var du := clampf(1.0 - absf(elev) / 0.32, 0.0, 1.0)
	if elev > 0.0:
		sun.light_color = Color("ffb87a").lerp(Color("fff4e0"), clampf(elev * 3.0, 0.0, 1.0))
		sun.light_energy = lerpf(0.25, 1.2, clampf(elev * 2.5, 0.0, 1.0))
		sun.rotation_degrees = Vector3(-(10.0 + 58.0 * elev), -90.0 + (t - 6.0) / 12.0 * 180.0, 0)
	else:
		sun.light_color = Color("7f9bff")
		sun.light_energy = 0.28 * clampf(-elev * 4.0, 0.0, 1.0) + 0.06
		sun.rotation_degrees = Vector3(-50, 40, 0)
	var top := Color("3f8de0").lerp(Color("040712"), night).lerp(Color("5b4a8b"), du * 0.45)
	var hor := Color("c4dcf2").lerp(Color("141c35"), night).lerp(Color("ff9a5a"), du * 0.7)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor
	sky_mat.ground_bottom_color = hor.darkened(0.3)
	env.fog_light_color = hor
	env.ambient_light_color = Color(0.64, 0.7, 0.8).lerp(Color(0.13, 0.17, 0.32), night)
	env.ambient_light_energy = lerpf(0.85, 0.7, night)
	world_mat.set_shader_parameter("night", night)
	if bike_node and bike_node.has_meta("headlight"):
		(bike_node.get_meta("headlight") as SpotLight3D).visible = night > 0.4 and on_bike

func _make_clouds() -> void:
	if int(Global.settings.quality) < 1: return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	for i in 7:
		var c := Node3D.new()
		for j in 3:
			var mi := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 1.0
			sp.height = 2.0
			sp.radial_segments = 10
			sp.rings = 5
			mi.mesh = sp
			mi.material_override = m
			mi.position = Vector3(j * 30.0 - 30.0, randf_range(-3, 3), randf_range(-8, 8))
			mi.scale = Vector3(30.0 - absf(j - 1) * 8.0, 9, 18)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.add_child(mi)
		add_child(c)
		clouds.append({"n": c, "off": Vector2(randf_range(0, 800), randf_range(0, 800)), "h": randf_range(110, 160), "sp": randf_range(1.5, 4.0)})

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
	if int(Global.settings.quality) >= 1:
		exhaust = CPUParticles3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		sm.radial_segments = 6
		sm.rings = 3
		exhaust.mesh = sm
		var em := StandardMaterial3D.new()
		em.albedo_color = Color(0.75, 0.75, 0.78, 0.5)
		em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		exhaust.material_override = em
		exhaust.amount = 14
		exhaust.lifetime = 0.9
		exhaust.direction = Vector3(0, 0.25, -1)
		exhaust.spread = 12.0
		exhaust.initial_velocity_min = 0.8
		exhaust.initial_velocity_max = 1.6
		exhaust.gravity = Vector3(0, 0.5, 0)
		exhaust.scale_amount_min = 0.6
		exhaust.scale_amount_max = 1.4
		exhaust.position = Vector3(0.22, 0.3, -0.95)
		exhaust.emitting = false
		visual.add_child(exhaust)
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
	cam.position = Vector3(0, 0, 7.2)
	cam.far = 700
	cam.fov = 68
	cam_pivot.add_child(cam)
	cam.make_current()

func _apply_mode() -> void:
	bike_node.visible = on_bike
	CharacterBuilder.pose(char_node, on_bike, 0.0, anim_t)
	if on_bike:
		char_node.position.z = -0.22
	if exhaust: exhaust.emitting = false

func toggle_mode() -> void:
	if on_bike:
		on_bike = false
		parked_bike = CharacterBuilder.build_bike(Color(str(a.bike_color)))
		parked_bike.position = player.position + Vector3(sin(visual.rotation.y), 0, cos(visual.rotation.y)) * 1.4
		parked_bike.position.y = player.position.y
		parked_bike.rotation.y = visual.rotation.y
		add_child(parked_bike)
		visual.rotation.z = 0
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
	cur_speed = hv.length()
	var prev_rot := visual.rotation.y
	if cur_speed > 0.6:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(hv.x, hv.z), minf(1.0, 9.0 * delta))
	yaw_rate = angle_difference(prev_rot, visual.rotation.y) / maxf(delta, 0.0001)
	_move_cars(delta)

func _process(delta: float) -> void:
	if player == null: return
	anim_t += delta
	# jam game: 1 jam = 20 detik
	game_hour = fposmod(game_hour + delta / 20.0, 24.0)
	env_t += delta
	if env_t > 0.35:
		env_t = 0.0
		_update_env()
	_update_chunks(false)
	_animate_player(delta)
	_update_camera(delta)
	_walk_peds(delta)
	_drift_clouds()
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
	speed_lbl.text = "%d" % int(cur_speed * 3.6)
	_order_logic(delta)
	if pax_npc and is_instance_valid(pax_npc):
		CharacterBuilder.pose(pax_npc, false, 0.0, anim_t)
		CharacterBuilder.wave(pax_npc, anim_t)

func _animate_player(delta: float) -> void:
	var sp := cur_speed
	if on_bike:
		wheel_spin += sp * delta / 0.31
		(bike_node.get_meta("wheel_f") as Node3D).rotation.x = wheel_spin
		(bike_node.get_meta("wheel_r") as Node3D).rotation.x = wheel_spin
		var steer: Node3D = bike_node.get_meta("steer")
		steer.rotation.y = lerpf(steer.rotation.y, clampf(-yaw_rate * 0.12, -0.5, 0.5), minf(1.0, 8.0 * delta))
		var target_lean := clampf(-yaw_rate * sp * 0.012, -0.38, 0.38)
		lean = lerpf(lean, target_lean, minf(1.0, 6.0 * delta))
		visual.rotation.z = lean
		var bob := sin(anim_t * 14.0) * 0.012 * clampf(sp / 10.0, 0, 1)
		bike_node.position.y = bob
		CharacterBuilder.pose(char_node, true, 0.0, anim_t)
		char_node.position.z = -0.22
		char_node.position.y += bob
		if passenger_node and is_instance_valid(passenger_node):
			CharacterBuilder.pose(passenger_node, true, 0.0, anim_t + 1.0, true)
			passenger_node.position.z = -0.6
		if exhaust: exhaust.emitting = sp > 1.0
	else:
		var swing := sin(anim_t * 9.0) * 0.8 * clampf(sp / 3.2, 0.0, 1.0)
		CharacterBuilder.pose(char_node, false, swing, anim_t)
		visual.rotation.z = 0

func _update_camera(delta: float) -> void:
	idle_cam = 0.0 if look_id != -1 else idle_cam + delta
	if on_bike and idle_cam > 1.4 and cur_speed > 3.0 and not _blocked():
		yaw = lerp_angle(yaw, visual.rotation.y + PI, minf(1.0, 1.8 * delta))
	cam_pivot.position = player.position + Vector3(0, 1.7, 0)
	cam_pivot.rotation = Vector3(pitch, yaw, 0)
	cam.fov = lerpf(cam.fov, 66.0 + minf(cur_speed, 18.0) * 0.9, minf(1.0, 4.0 * delta))

func _save_pos() -> void:
	if player:
		a.pos = [player.position.x, player.position.y, player.position.z]
		a.hour = game_hour

func _blocked() -> bool:
	return popup != null or phone_open or edit_mode

# ---------------- input sentuh ----------------
func _over_ui(p: Vector2) -> bool:
	for k in btns:
		var b: Button = btns[k]
		if b.visible and b.get_global_rect().has_point(p):
			return true
	if offer_panel and offer_panel.get_global_rect().has_point(p): return true
	if order_card and order_card.visible and order_card.get_global_rect().has_point(p): return true
	if minimap and minimap.get_global_rect().has_point(p): return true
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
				joy_knob.size = Vector2(sz * 0.42, sz * 0.42)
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
func _smat(c: Color) -> StandardMaterial3D:
	var k := c.to_html(false)
	if not smats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		smats[k] = m
	return smats[k]

func _update_chunks(initial: bool) -> void:
	var c := Vector2i(floori(player.position.x / CHUNK), floori(player.position.z / CHUNK))
	if c != last_chunk:
		last_chunk = c
		pending.clear()
		for dx in range(-render_radius, render_radius + 1):
			for dz in range(-render_radius, render_radius + 1):
				var k := Vector2i(c.x + dx, c.y + dz)
				if not chunks.has(k):
					pending.append(k)
		pending.sort_custom(func(p, q): return Vector2(p - c).length() < Vector2(q - c).length())
		for k in chunks.keys():
			if absi(k.x - c.x) > render_radius + 1 or absi(k.y - c.y) > render_radius + 1:
				chunks[k].queue_free()
				chunks.erase(k)
	var t0 := Time.get_ticks_usec()
	while pending.size() > 0:
		var k: Vector2i = pending.pop_front()
		if not chunks.has(k):
			chunks[k] = _make_chunk(k)
		if not initial and Time.get_ticks_usec() - t0 > 5000:
			break

func _clear_chunks() -> void:
	for k in chunks.keys():
		chunks[k].queue_free()
	chunks.clear()
	pending.clear()
	peds.clear()
	last_chunk = Vector2i(99999999, 99999999)

func _make_chunk(k: Vector2i) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(k.x * CHUNK + CHUNK / 2.0, 0, k.y * CHUNK + CHUNK / 2.0)
	chunk_root.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(k.x, k.y, island_seed))
	var hub := posmod(k.x, HUB_STEP) == 0 and posmod(k.y, HUB_STEP) == 0
	var g := Geo.new()
	var shapes: Array = []
	var asphalt := Color("3a3f4a")
	var walk := Color("b9bcc2")
	g.box(Vector3(0, -0.5, 0), Vector3(CHUNK, 1, CHUNK), ground_color, 0.8)
	g.box(Vector3(0, 0.03, 0), Vector3(CHUNK, 0.06, 8), asphalt, 0.8)
	g.box(Vector3(0, 0.03, 0), Vector3(8, 0.06, CHUNK), asphalt, 0.8)
	# trotoar
	for sgn in [-1.0, 1.0]:
		for seg in [-1.0, 1.0]:
			g.box(Vector3(seg * 12.5, 0.09, sgn * 5.1), Vector3(15.0, 0.18, 2.2), walk, 0.8)
			g.box(Vector3(sgn * 5.1, 0.09, seg * 12.5), Vector3(2.2, 0.18, 15.0), walk, 0.8)
	# marka tengah putus-putus + zebra cross
	for i in 5:
		for seg in [-1.0, 1.0]:
			var o: float = 6.5 + i * 3.2
			g.box(Vector3(seg * o, 0.07, 0), Vector3(1.6, 0.02, 0.22), Color("f2e27a"), 0.8)
			g.box(Vector3(0, 0.07, seg * o), Vector3(0.22, 0.02, 1.6), Color("f2e27a"), 0.8)
	for i in 5:
		var o: float = -3.0 + i * 1.5
		g.box(Vector3(o, 0.07, 4.4), Vector3(0.7, 0.02, 1.4), Color("f4f4f4"), 0.8)
		g.box(Vector3(o, 0.07, -4.4), Vector3(0.7, 0.02, 1.4), Color("f4f4f4"), 0.8)
		g.box(Vector3(4.4, 0.07, o), Vector3(1.4, 0.02, 0.7), Color("f4f4f4"), 0.8)
		g.box(Vector3(-4.4, 0.07, o), Vector3(1.4, 0.02, 0.7), Color("f4f4f4"), 0.8)
	# lampu jalan
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var lp := Vector3(sx * 5.4, 0, sz * 5.4)
			g.box(lp + Vector3(0, 3.0, 0), Vector3(0.16, 6.0, 0.16), Color("4a4f58"), 0.8)
			g.box(lp + Vector3(-sx * 0.5, 6.0, -sz * 0.5), Vector3(1.1, 0.12, 1.1) * 0.8 + Vector3(0, 0, 0), Color("4a4f58"), 0.8)
			g.box(lp + Vector3(-sx * 0.8, 5.88, -sz * 0.8), Vector3(0.5, 0.14, 0.5), Color("fff0b8"), 0.3)
	var tree_pos: Array = []
	var signs: Array = []
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var cen := Vector3(sx * 13.0, 0, sz * 13.0)
			var key := ""
			if hub:
				for kk in LM:
					if LM[kk].is_equal_approx(cen): key = kk
			if key != "":
				var size := Vector3(10, 12 if key == "toko" else 9, 10)
				_building(g, shapes, cen, size, LM_COLOR[key], rng)
				var face: float = -float(sx)
				g.box(cen + Vector3(face * (size.x / 2.0 + 0.3), size.y * 0.55, 0), Vector3(0.4, 3.2, 8.2), LM_COLOR[key].lightened(0.25), 0.3)
				signs.append({"text": LM_LABEL[key], "pos": cen + Vector3(face * (size.x / 2.0 + 0.55), size.y * 0.55, 0), "rot": 90.0 * (1.0 if face > 0 else -1.0)})
				var beam := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 1.2
				cm.bottom_radius = 1.2
				cm.height = 90
				cm.radial_segments = 10
				cm.rings = 1
				beam.mesh = cm
				var bm := beacon_mat.duplicate() as StandardMaterial3D
				bm.albedo_color = Color(LM_COLOR[key], 0.28)
				beam.material_override = bm
				beam.position = cen + Vector3(0, 45, 0)
				beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(beam)
			elif rng.randf() < 0.82:
				var s := Vector3(rng.randf_range(6, 9.5), rng.randf_range(7, 14.0 if hub else 38.0), rng.randf_range(6, 9.5))
				var off := Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))
				_building(g, shapes, cen + off, s, PALETTE[rng.randi() % PALETTE.size()], rng)
			else:
				for i in 4:
					tree_pos.append(cen + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
	# body statis: tanah + gedung
	var body := StaticBody3D.new()
	var gcs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(CHUNK, 1, CHUNK)
	gcs.shape = gb
	gcs.position = Vector3(0, -0.5, 0)
	body.add_child(gcs)
	for s in shapes:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = s[1]
		cs.shape = bs
		cs.position = s[0]
		body.add_child(cs)
	n.add_child(body)
	var mi := MeshInstance3D.new()
	mi.mesh = g.build()
	mi.material_override = world_mat
	n.add_child(mi)
	for sg in signs:
		var l := Label3D.new()
		l.text = sg.text
		l.font_size = 96
		l.pixel_size = 0.016
		l.position = sg.pos
		l.rotation_degrees.y = sg.rot
		l.shaded = false
		l.outline_size = 14
		n.add_child(l)
	if tree_pos.size() > 0:
		_add_trees(n, tree_pos)
	if int(Global.settings.quality) >= 1 and peds.size() < 14 and rng.randf() < 0.4:
		var npc := CharacterBuilder.build(rng.randi() % Global.CHARACTERS.size())
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		npc.position = Vector3(rng.randf_range(-16, 16), 0.18, 5.1 * (1.0 if rng.randf() < 0.5 else -1.0))
		n.add_child(npc)
		peds.append({"n": npc, "dir": dir, "ph": rng.randf() * 6.0})
	return n

func _building(g: Geo, shapes: Array, pos: Vector3, size: Vector3, c: Color, rng: RandomNumberGenerator) -> void:
	g.box(pos + Vector3(0, size.y / 2.0, 0), size, c, 1.0)
	g.box(pos + Vector3(0, 1.6, 0), Vector3(size.x + 0.5, 3.2, size.z + 0.5), c.darkened(0.28), 0.8)
	g.box(pos + Vector3(0, 3.35, 0), Vector3(size.x + 1.0, 0.25, size.z + 1.0), c.lightened(0.2), 0.8)
	g.box(pos + Vector3(0, size.y + 0.25, 0), Vector3(size.x + 0.4, 0.5, size.z + 0.4), c.darkened(0.18), 0.8)
	g.box(pos + Vector3(rng.randf_range(-1.5, 1.5), size.y + 0.9, rng.randf_range(-1.5, 1.5)), Vector3(1.6, 0.8, 1.6), Color("8a929c"), 0.8)
	if size.y > 18.0:
		g.box(pos + Vector3(0, size.y + 2.0, 0), Vector3(size.x * 0.6, 3.0, size.z * 0.6), c.lightened(0.08), 1.0)
	shapes.append([pos + Vector3(0, size.y / 2.0, 0), size])

func _add_trees(parent: Node3D, pos: Array) -> void:
	var mt := MultiMesh.new()
	mt.transform_format = MultiMesh.TRANSFORM_3D
	mt.mesh = trunk_mesh
	mt.instance_count = pos.size()
	var ml := MultiMesh.new()
	ml.transform_format = MultiMesh.TRANSFORM_3D
	ml.mesh = leaf_mesh
	ml.instance_count = pos.size()
	for i in pos.size():
		var p: Vector3 = pos[i]
		mt.set_instance_transform(i, Transform3D(Basis(), p + Vector3(0, 1, 0)))
		var sc := 0.8 + float(i % 3) * 0.2
		ml.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc, sc)), p + Vector3(0, 3.3, 0)))
	var a1 := MultiMeshInstance3D.new()
	a1.multimesh = mt
	a1.material_override = _smat(Color("6b4a2b"))
	parent.add_child(a1)
	var a2 := MultiMeshInstance3D.new()
	a2.multimesh = ml
	a2.material_override = _smat(Color("2f7d3a"))
	parent.add_child(a2)

# ---------------- lalu lintas & pejalan kaki ----------------
func _spawn_traffic() -> void:
	var count := 0 if int(Global.settings.quality) == 0 else 10
	for i in count:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = true
		var model := CharacterBuilder.build_car(CAR_COLORS[i % CAR_COLORS.size()])
		body.add_child(model)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.9, 1.5, 4.2)
		cs.shape = bs
		cs.position = Vector3(0, 0.8, 0)
		body.add_child(cs)
		add_child(body)
		var d := {"b": body, "model": model, "axis": 0, "dir": 1.0, "speed": 8.0, "target": 8.0}
		_place_car(d)
		cars.append(d)

func _place_car(d: Dictionary) -> void:
	var p := player.position
	var axis := randi() % 2
	var dir := 1.0 if randf() < 0.5 else -1.0
	var cx := floorf(p.x / CHUNK) + float(randi_range(-2, 2))
	var cz := floorf(p.z / CHUNK) + float(randi_range(-2, 2))
	var along := randf_range(-120.0, 120.0)
	var pos := Vector3.ZERO
	if axis == 0:
		pos = Vector3(p.x + along, 0.0, (cz + 0.5) * CHUNK + dir * 2.0)
	else:
		pos = Vector3((cx + 0.5) * CHUNK - dir * 2.0, 0.0, p.z + along)
	var fwd := Vector3(dir, 0, 0) if axis == 0 else Vector3(0, 0, dir)
	d.axis = axis
	d.dir = dir
	d.target = randf_range(6.0, 11.0)
	d.speed = d.target
	var b: AnimatableBody3D = d.b
	b.position = pos
	b.rotation.y = atan2(fwd.x, fwd.z)

func _move_cars(delta: float) -> void:
	for d in cars:
		var b: AnimatableBody3D = d.b
		var fwd := Vector3(0, 0, 1).rotated(Vector3.UP, b.rotation.y)
		var rel := player.position - b.position
		var along := rel.dot(fwd)
		var lat := absf(rel.dot(fwd.cross(Vector3.UP)))
		var want: float = d.target
		if along > 0.0 and along < 9.0 and lat < 2.6:
			want = 0.0
		d.speed = move_toward(float(d.speed), want, 14.0 * delta)
		b.position += fwd * float(d.speed) * delta
		for w in (d.model as Node3D).get_meta("wheels"):
			(w as Node3D).rotation.x += float(d.speed) * delta / 0.36
		if b.position.distance_to(player.position) > 150.0:
			_place_car(d)

func _walk_peds(delta: float) -> void:
	var keep: Array = []
	for p in peds:
		if not is_instance_valid(p.n): continue
		keep.append(p)
		var n: Node3D = p.n
		n.position.x += float(p.dir) * 1.3 * delta
		if absf(n.position.x) > 17.0:
			p.dir = -float(p.dir)
		n.rotation.y = PI / 2.0 * float(p.dir)
		CharacterBuilder.pose(n, false, sin(anim_t * 5.5 + float(p.ph)) * 0.55, anim_t + float(p.ph))
	peds = keep

func _drift_clouds() -> void:
	for c in clouds:
		var off: Vector2 = c.off
		var x := fposmod(off.x + anim_t * float(c.sp), 800.0) - 400.0
		var z := fposmod(off.y, 800.0) - 400.0
		(c.n as Node3D).position = Vector3(player.position.x + x, float(c.h), player.position.z + z)

# ---------------- HUD ----------------
func _circ(key: String, text: String, sz: float, col: Color) -> Button:
	var s := sz * float(Global.settings.btn_scale)
	var b := Button.new()
	b.text = text
	b.size = Vector2(s, s)
	b.custom_minimum_size = Vector2(s, s)
	b.add_theme_font_size_override("font_size", int(s * 0.19))
	b.add_theme_font_override("font", Global.font_bold)
	for st in ["normal", "hover", "pressed", "focus"]:
		var c := Color(col, 0.82)
		if st == "pressed": c = Color(col.darkened(0.3), 0.95)
		var sb := Global.panel_box(c, int(s / 2.0))
		sb.border_color = Color(1, 1, 1, 0.35)
		sb.set_border_width_all(2)
		b.add_theme_stylebox_override(st, sb)
	hud.add_child(b)
	btns[key] = b
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.button_down.connect(func(): create_tween().tween_property(b, "scale", Vector2(0.9, 0.9), 0.06))
	b.button_up.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.gui_input.connect(func(ev):
		if edit_mode and ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			b.position += ev.relative)
	return b

func _lbl(parent: Node, t: String, sz: int, col: Color = Color.WHITE, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if bold: l.add_theme_font_override("font", Global.font_bold)
	parent.add_child(l)
	return l

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	joy_base = Panel.new()
	var jb := Global.panel_box(Color(1, 1, 1, float(Global.settings.joy_alpha) * 0.22), 300)
	jb.border_color = Color(1, 1, 1, 0.5)
	jb.set_border_width_all(3)
	joy_base.add_theme_stylebox_override("panel", jb)
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_base.visible = false
	hud.add_child(joy_base)
	joy_knob = Panel.new()
	var jk := Global.panel_box(Color(Global.ACCENT, float(Global.settings.joy_alpha) + 0.2), 300)
	jk.border_color = Color(1, 1, 1, 0.7)
	jk.set_border_width_all(2)
	joy_knob.add_theme_stylebox_override("panel", jk)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.visible = false
	hud.add_child(joy_knob)
	# kartu profil (kiri atas)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Global.glass(Color(0.05, 0.07, 0.12, 0.78), 22))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(pc)
	Global.place(pc, "tl", 300, 78, 16, 14)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pc.add_child(hb)
	var av := AppIcon.new("avatar")
	av.c1 = Global.ACCENT
	av.c2 = Color("06281c")
	av.text = str(a.driver)
	av.custom_minimum_size = Vector2(48, 48)
	hb.add_child(av)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -2)
	hb.add_child(vb)
	profile_name = _lbl(vb, str(a.driver), 17, Color.WHITE, true)
	profile_money = _lbl(vb, "", 19, Global.ACCENT, true)
	profile_info = _lbl(vb, "", 13, Color(1, 1, 1, 0.65))
	# minimap (kanan atas)
	minimap = (load("res://scripts/MiniMap.gd") as GDScript).new()
	minimap.world = self
	minimap.radius_m = 120.0
	hud.add_child(minimap)
	Global.place(minimap, "tr", 200, 200, 14, 12)
	# tombol
	_circ("menu", "MENU", 78, Color("49515f")).pressed.connect(func(): if not edit_mode: _open_menu())
	_circ("phone", "HP", 92, Color("2e86de")).pressed.connect(func(): if not edit_mode: open_phone())
	_circ("mode", "MOTOR", 104, Color("14a35f")).pressed.connect(func(): if not edit_mode: toggle_mode())
	_circ("jump", "LOMPAT", 116, Color("e67e22")).pressed.connect(func(): if not edit_mode: jump_req = true)
	_circ("interact", "AKSI", 116, Color("8e44ad")).pressed.connect(func(): if not edit_mode: _interact())
	btns["phone"].visible = bool(a.has_phone)
	btns["interact"].visible = false
	# kecepatan
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", Global.glass(Color(0.05, 0.07, 0.12, 0.78), 20))
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(sp)
	Global.place(sp, "bl", 120, 74, 16, 16)
	var sv := HBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 6)
	sp.add_child(sv)
	speed_lbl = _lbl(sv, "0", 34, Color.WHITE, true)
	_lbl(sv, "km/j", 14, Color(1, 1, 1, 0.65))
	# kartu order (tengah atas)
	order_card = PanelContainer.new()
	order_card.add_theme_stylebox_override("panel", Global.glass(Color(0.04, 0.16, 0.1, 0.9), 22))
	order_card.visible = false
	hud.add_child(order_card)
	Global.place(order_card, "tc", 380, 110, 0, 96)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 2)
	order_card.add_child(ov)
	order_title = _lbl(ov, "", 18, Color.WHITE, true)
	order_sub = _lbl(ov, "", 14, Color(1, 1, 1, 0.75))
	cancel_btn = Global.make_btn("BATALKAN", _cancel_order, 34, Color("c0392b"), 13)
	ov.add_child(cancel_btn)
	# panah arah tujuan
	nav_holder = Control.new()
	nav_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_holder.visible = false
	hud.add_child(nav_holder)
	Global.place(nav_holder, "tc", 64, 64, 0, 232)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", Global.panel_box(Color(0.05, 0.07, 0.12, 0.8), 40))
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nav_holder.add_child(disc)
	nav_arrow = Polygon2D.new()
	nav_arrow.polygon = PackedVector2Array([Vector2(0, -20), Vector2(14, 14), Vector2(0, 6), Vector2(-14, 14)])
	nav_arrow.color = Global.ACCENT
	nav_arrow.position = Vector2(32, 32)
	nav_holder.add_child(nav_arrow)
	fps_lbl = _lbl(hud, "", 14, Color(1, 1, 1, 0.8))
	fps_lbl.position = Vector2(20, 100)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fade)
	edit_done = Global.make_btn("SELESAI EDIT", _finish_edit, 60, Global.ACCENT, 22)
	edit_done.visible = false
	hud.add_child(edit_done)
	Global.place(edit_done, "tc", 260, 60, 0, 20)
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()
	Global.pop_in(pc, 0.1, Vector2(-40, 0))
	Global.pop_in(sp, 0.2, Vector2(-40, 0))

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
		if lh and k != "menu" and k != "phone": x = vp.x - x - b.size.x
		b.position = Vector2(x, f.y * vp.y)

func _finish_edit() -> void:
	var vp := get_viewport().get_visible_rect().size
	var lh: bool = Global.settings.left_handed
	for k in btns:
		var b: Button = btns[k]
		var x := b.position.x
		if lh and k != "menu" and k != "phone": x = vp.x - x - b.size.x
		Global.settings.layout[k] = [x / vp.x, b.position.y / vp.y]
	edit_mode = false
	edit_done.visible = false
	Global.save_all()
	_update_hud()
	Global.toast("Posisi tombol disimpan")

func _update_hud() -> void:
	profile_money.text = Global.rupiah(int(a.money))
	var hh := int(game_hour)
	var mm := int((game_hour - hh) * 60.0)
	profile_info.text = "%s  •  %02d:%02d" % [a.island, hh, mm]
	btns["phone"].visible = bool(a.has_phone) and not edit_mode
	btns["mode"].text = "MOTOR" if on_bike else "JALAN"
	var active := order_state == "pickup" or order_state == "ride"
	order_card.visible = active
	nav_holder.visible = active

# ---------------- popup ----------------
func show_popup(title: String, width: float = 640.0) -> VBoxContainer:
	close_popup()
	popup = Control.new()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(popup)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup.add_child(cc)
	var pan := PanelContainer.new()
	pan.add_theme_stylebox_override("panel", Global.glass(Color(0.07, 0.09, 0.15, 0.97), 28))
	pan.custom_minimum_size = Vector2(width, 0)
	cc.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_font_override("font", Global.font_bold)
	t.add_theme_color_override("font_color", Global.ACCENT)
	v.add_child(t)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	v.add_child(body)
	v.add_child(Global.make_btn("TUTUP", close_popup, 50, Color("424a5a"), 20))
	pan.pivot_offset = Vector2(width / 2.0, 200)
	pan.scale = Vector2(0.92, 0.92)
	pan.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pan, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pan, "modulate:a", 1.0, 0.2)
	return body

func close_popup() -> void:
	if popup:
		popup.queue_free()
		popup = null

func _row(box: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 19)
	box.add_child(l)
	return l

func _open_menu() -> void:
	var b := show_popup("MENU", 460)
	b.add_child(Global.make_btn("LANJUTKAN", close_popup, 54, Global.ACCENT, 20))
	b.add_child(Global.make_btn("EDIT POSISI TOMBOL", func():
		close_popup()
		edit_mode = true
		edit_done.visible = true
		btns["phone"].visible = true
		btns["interact"].visible = true
		Global.toast("Geser tombol ke posisi yang kamu mau"), 54, Color("2980b9"), 20))
	b.add_child(Global.make_btn("RESET POSISI TOMBOL", func():
		Global.settings.layout = {}
		_apply_layout()
		close_popup(), 54, Color("8e6b2a"), 20))
	b.add_child(Global.make_btn("SIMPAN & KE LOBBY", func():
		_save_pos()
		Global.save_all()
		get_tree().change_scene_to_file("res://scenes/Lobby.tscn"), 54, Color("c0392b"), 20))

func open_map() -> void:
	var b := show_popup("PETA INDONESIA — " + str(a.island).to_upper(), 560)
	var mm: Control = (load("res://scripts/MiniMap.gd") as GDScript).new()
	mm.world = self
	mm.big = true
	mm.radius_m = 320.0
	mm.custom_minimum_size = Vector2(480, 480)
	b.add_child(mm)
	_row(b, "Hijau = titik jemput · Kuning = tujuan · T/P/B = Toko HP/Pelabuhan/Bandara")

# ---------------- landmark & interaksi ----------------
func _hub_center() -> Vector3:
	var hx := roundi(float(last_chunk.x) / HUB_STEP) * HUB_STEP
	var hz := roundi(float(last_chunk.y) / HUB_STEP) * HUB_STEP
	return Vector3(hx * CHUNK + CHUNK / 2.0, 0, hz * CHUNK + CHUNK / 2.0)

func landmarks_near() -> Array:
	var out: Array = []
	var c := _hub_center()
	for k in LM:
		out.append({"pos": c + LM[k], "color": LM_COLOR[k], "letter": LM_LETTER[k], "label": LM_LABEL[k]})
	return out

func targets() -> Array:
	var out: Array = []
	if order_state == "offered" or order_state == "pickup":
		out.append({"pos": order.pickup, "color": Color("2ecc71"), "label": "JEMPUT"})
	if order_state == "pickup" or order_state == "ride":
		out.append({"pos": order.dest, "color": Color("ffd23f"), "label": "TUJUAN"})
	return out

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
		var btn := Global.make_btn("%s  —  %s\n%s" % [p.name, Global.rupiah(price), p.desc], func(): _buy_phone(p), 70, Color(p.color), 18)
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
	a.phone.os = p.os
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
			b.add_child(Global.make_btn("Berangkat ke " + str(t.dest), func(): _travel(t), 58, Color("2980b9"), 22))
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
	_update_chunks(true)
	for d in cars: _place_car(d)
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
	if offer_panel: offer_panel.visible = false
	phone.open_phone()

func on_phone_closed() -> void:
	phone_open = false
	if offer_panel and is_instance_valid(offer_panel): offer_panel.visible = true
	_update_hud()

# ---------------- order ojol: tawaran -> jemput -> antar ----------------
func set_online(on: bool) -> void:
	a.driver_online = on
	if on:
		order_timer = randf_range(5, 9)
	else:
		_dismiss_offer()
	Global.save_all()

func _flat(p: Vector3, q: Vector3) -> float:
	return Vector2(p.x - q.x, p.z - q.z).length()

func _order_logic(delta: float) -> void:
	if order_state == "none" and a.driver_online:
		order_timer -= delta
		if order_timer <= 0:
			_offer_order()
	elif order_state == "offered":
		order["ttl"] = float(order.ttl) - delta
		if offer_bar and is_instance_valid(offer_bar):
			offer_bar.value = float(order.ttl)
			offer_timer_lbl.text = "%ds" % int(ceil(float(order.ttl)))
		if float(order.ttl) <= 0:
			_dismiss_offer()
			order_timer = randf_range(5, 9)
	elif order_state == "pickup":
		var d := _flat(player.position, order.pickup)
		var ins := nav_instruction()
		order_title.text = "Jemput %s  •  %d m" % [order.name, int(d)]
		order_sub.text = "%s  %d m" % [ins.text, ins.dist]
		_point_arrow(order.pickup)
		if d < 7.5 and cur_speed < 9.0:
			_board_passenger()
	elif order_state == "ride":
		var d2 := _flat(player.position, order.dest)
		var ins2 := nav_instruction()
		order_title.text = "Antar ke %s  •  %d m" % [order.dest_name, int(d2)]
		order_sub.text = "%s  %d m" % [ins2.text, ins2.dist]
		_point_arrow(order.dest)
		if d2 < 9.0:
			_finish_order()

func _point_arrow(target: Vector3) -> void:
	var rel := target - player.position
	var sx := rel.x * cos(yaw) - rel.z * sin(yaw)
	var sy := rel.x * sin(yaw) + rel.z * cos(yaw)
	nav_arrow.rotation = atan2(sx, -sy)

func _road_name(coord: float) -> String:
	return STREETS[absi(roundi(coord / CHUNK)) % STREETS.size()] + " No. " + str(1 + absi(roundi(coord)) % 40)

func _snap_road(v: float) -> float:
	return roundf(v / CHUNK - 0.5) * CHUNK + CHUNK * 0.5

# rute sederhana mengikuti jalan (garis tengah chunk): titik-titik dunia
func nav_route() -> Array:
	var tgt: Vector3
	if order_state == "pickup": tgt = order.pickup
	elif order_state == "ride": tgt = order.dest
	else: return []
	var p := player.position
	var xs := _snap_road(p.x)
	var zs := _snap_road(p.z)
	var tx := _snap_road(tgt.x)
	var tz := _snap_road(tgt.z)
	var pts: Array = []
	if absf(p.x - xs) < absf(p.z - zs):
		pts = [Vector3(p.x, 0, p.z), Vector3(xs, 0, p.z), Vector3(xs, 0, tz), Vector3(tx, 0, tz), Vector3(tgt.x, 0, tgt.z)]
	else:
		pts = [Vector3(p.x, 0, p.z), Vector3(p.x, 0, zs), Vector3(tx, 0, zs), Vector3(tx, 0, tz), Vector3(tgt.x, 0, tgt.z)]
	var out: Array = [pts[0]]
	for i in range(1, pts.size()):
		if Vector2(out[-1].x - pts[i].x, out[-1].z - pts[i].z).length() > 1.0:
			out.append(pts[i])
	return out

# teks petunjuk belok: {"dist": m, "text": "Belok kanan ke Jl. X"}
func nav_instruction() -> Dictionary:
	var r := nav_route()
	if r.size() < 2:
		return {"dist": 0, "text": "Tiba di tujuan"}
	var d1: float = Vector2(r[1].x - r[0].x, r[1].z - r[0].z).length()
	if r.size() == 2:
		return {"dist": int(d1), "text": "Lurus ke tujuan"}
	var f1 := Vector2(r[1].x - r[0].x, r[1].z - r[0].z).normalized()
	var f2 := Vector2(r[2].x - r[1].x, r[2].z - r[1].z).normalized()
	var cr := f1.x * f2.y - f1.y * f2.x
	var street := _road_name(r[1].x if absf(f2.x) > 0.5 else r[1].z)
	if absf(cr) < 0.3:
		return {"dist": int(d1), "text": "Lurus terus"}
	return {"dist": int(d1), "text": "Belok %s ke %s" % ["kanan" if cr > 0 else "kiri", street]}

func _offer_order() -> void:
	var ang := randf() * TAU
	var d1 := randf_range(70, 240)
	var pc := Vector3(player.position.x + cos(ang) * d1, 0, player.position.z + sin(ang) * d1)
	var pick_c := Vector3((floorf(pc.x / CHUNK) + 0.5) * CHUNK, 0, (floorf(pc.z / CHUNK) + 0.5) * CHUNK)
	var pick := pick_c + Vector3(5.6, 0, 5.6)
	var ang2 := randf() * TAU
	var d2 := randf_range(220, 600)
	var dc := Vector3(pick.x + cos(ang2) * d2, 0, pick.z + sin(ang2) * d2)
	var dest := Vector3((floorf(dc.x / CHUNK) + 0.5) * CHUNK, 0, (floorf(dc.z / CHUNK) + 0.5) * CHUNK)
	var dp := _flat(player.position, pick)
	var dt := _flat(pick, dest)
	var pl_a := randi() % PLACES.size()
	var pl_b := (pl_a + 1 + randi() % (PLACES.size() - 1)) % PLACES.size()
	order = {"pickup": pick, "dest": dest, "fare": 9000 + int(dt * 30.0 / 100.0) * 100 + int(dp * 5.0 / 100.0) * 100,
		"name": NAMES[randi() % NAMES.size()], "ttl": 20.0, "dp": dp, "dt": dt,
		"pick_name": PLACES[pl_a], "pick_addr": _road_name(pick_c.z),
		"dest_name": PLACES[pl_b], "dest_addr": _road_name(dest.x),
		"rating": 4.0 + float(randi() % 10) / 10.0, "trips": 40 + randi() % 400}
	order_state = "offered"
	offer_panel = PanelContainer.new()
	offer_panel.add_theme_stylebox_override("panel", Global.glass(Color(0.04, 0.2, 0.12, 0.96), 24))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	offer_panel.add_child(v)
	var hh := HBoxContainer.new()
	v.add_child(hh)
	var ol := _lbl(hh, "ORDER MASUK", 13, Color(0.7, 1, 0.8), true)
	ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offer_timer_lbl = _lbl(hh, "20s", 14, Color("ff7a7a"), true)
	offer_bar = ProgressBar.new()
	offer_bar.max_value = 20.0
	offer_bar.value = 20.0
	offer_bar.show_percentage = false
	offer_bar.custom_minimum_size.y = 6
	v.add_child(offer_bar)
	_lbl(v, Global.rupiah(int(order.fare)), 26, Color.WHITE, true)
	_lbl(v, "%s  •  %.1f km  •  Jemput %d m" % [order.dest_name, (dt + dp) / 1000.0, int(dp)], 13, Color(1, 1, 1, 0.8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var acc_b := Global.make_btn("TERIMA", _accept_order, 48, Global.ACCENT, 20)
	acc_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(acc_b)
	var rej_b := Global.make_btn("TOLAK", func():
		_dismiss_offer()
		order_timer = randf_range(5, 9), 48, Color("c0392b"), 20)
	rej_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(rej_b)
	hud.add_child(offer_panel)
	offer_panel.visible = not phone_open
	Global.place(offer_panel, "tc", 430, 150, 0, 96)
	Global.pop_in(offer_panel, 0.0, Vector2(0, -30))

func _dismiss_offer() -> void:
	if offer_panel:
		offer_panel.queue_free()
		offer_panel = null
	if order_state == "offered":
		order_state = "none"

func _make_beam(col: Color, text: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.8
	cm.bottom_radius = 1.8
	cm.height = 100
	cm.radial_segments = 12
	cm.rings = 1
	beam.mesh = cm
	var bm := beacon_mat.duplicate() as StandardMaterial3D
	bm.albedo_color = Color(col, 0.32)
	beam.material_override = bm
	beam.position.y = 50
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(beam)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.2
	tm.outer_radius = 3.0
	tm.rings = 24
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = bm
	ring.position.y = 0.2
	m.add_child(ring)
	var l := Label3D.new()
	l.text = text
	l.font_size = 120
	l.pixel_size = 0.03
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col.lightened(0.3)
	l.position.y = 12
	m.add_child(l)
	m.position = pos
	add_child(m)
	return m

func _accept_order() -> void:
	if offer_panel:
		offer_panel.queue_free()
		offer_panel = null
	order_state = "pickup"
	marker_pick = _make_beam(Color("2ecc71"), "JEMPUT: " + str(order.name), order.pickup)
	pax_npc = CharacterBuilder.build(randi() % Global.CHARACTERS.size())
	pax_npc.position = order.pickup + Vector3(0.8, 0.18, 0.8)
	pax_npc.rotation.y = -PI * 0.75
	add_child(pax_npc)
	Global.toast("Menuju titik jemput (tiang hijau)")
	_update_hud()

func _board_passenger() -> void:
	order_state = "ride"
	if marker_pick:
		marker_pick.queue_free()
		marker_pick = null
	if pax_npc:
		pax_npc.queue_free()
		pax_npc = null
	passenger_node = CharacterBuilder.build(randi() % Global.CHARACTERS.size())
	bike_node.add_child(passenger_node)
	marker_dest = _make_beam(Color("ffd23f"), "TUJUAN", order.dest)
	Global.toast("%s naik. Antar ke tujuan (tiang kuning)" % order.name)
	_update_hud()

func _clear_order_nodes() -> void:
	for n in [marker_pick, marker_dest, pax_npc, passenger_node]:
		if n and is_instance_valid(n): n.queue_free()
	marker_pick = null
	marker_dest = null
	pax_npc = null
	passenger_node = null

func _cancel_order() -> void:
	_clear_order_nodes()
	if order_state == "pickup" or order_state == "ride":
		order_state = "none"
		order_timer = randf_range(6, 10)
	_update_hud()

func _finish_order() -> void:
	var fare: int = order.fare
	var tip := 0 if randf() < 0.5 else (int(randf_range(1, 5)) * 1000)
	var gross := fare + tip
	var commission := int(gross * 0.08)
	var net := gross - commission
	a.money = int(a.money) + net
	a.earn = int(a.earn) + net
	a.orders = int(a.orders) + 1
	var trip := {"name": order.name, "gross": gross, "fare": fare, "tip": tip, "commission": commission, "net": net,
		"from": order.pick_name, "to": order.dest_name, "km": snappedf((float(order.dt) + float(order.dp)) / 1000.0, 0.1), "rated": 0}
	a.last_trip = trip
	if not a.has("trips"): a.trips = []
	a.trips.push_front(trip)
	if a.trips.size() > 20: a.trips.resize(20)
	a.phone.mails.push_front({"f": "Driver Online", "s": "Pendapatan " + Global.rupiah(net),
		"b": "Terima kasih, %s! Orderan dengan penumpang %s selesai. Pendapatan bersih %s sudah masuk ke saldo (komisi 8%% %s)." % [a.driver, order.name, Global.rupiah(net), Global.rupiah(commission)]})
	_clear_order_nodes()
	order_state = "none"
	order_timer = randf_range(6, 10)
	Global.toast("Trip selesai! +" + Global.rupiah(net) + "  (buka HP > Driver Online)")
	Global.save_all()
	_update_hud()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_pos()
		Global.save_all()
