class_name CharacterBuilder
extends RefCounted
# Karakter 3D berwajah, motor ojol, dan mobil (low-poly premium). Semua menghadap +Z.

static func _mat(c: Color, rough: float = 0.65, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.6
	return m

static func _emit(c: Color, energy: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m

static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 20
	s.rings = 10
	return s

static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	c.rings = 1
	return c

static func _caps(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0 + 0.001)
	c.radial_segments = 16
	c.rings = 4
	return c

static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 28
	t.ring_segments = 12
	return t

# ---------------------------------------------------------------- karakter
static func build(idx: int) -> Node3D:
	var d: Dictionary = Global.CHARACTERS[idx % Global.CHARACTERS.size()]
	var skin := Color(d.skin)
	var jacket := Color(d.shirt)
	var pants := Color(d.pants)
	var hair := Color(d.hair)
	var style: int = d.style
	var skin_m := _mat(skin, 0.55)
	var jacket_m := _mat(jacket, 0.5)
	var pants_m := _mat(pants, 0.8)
	var hair_m := _mat(hair, 0.4)
	var root := Node3D.new()
	# pinggul
	_part(root, _box(Vector3(0.34, 0.2, 0.22)), Vector3(0, 0.86, 0), pants_m)
	# badan atas (pivot di pinggul supaya bisa membungkuk)
	var upper := Node3D.new()
	upper.position = Vector3(0, 0.83, 0)
	root.add_child(upper)
	var torso := _part(upper, _caps(0.19, 0.74), Vector3(0, 0.3, 0), jacket_m, Vector3(1.15, 1, 0.74))
	_part(upper, _box(Vector3(0.44, 0.035, 0.02)), Vector3(0, 0.38, 0.145), _emit(Color("d7e3ff"), 0.6))  # strip reflektif
	_part(upper, _cyl(0.09, 0.01), Vector3(0, 0.34, -0.145), _mat(Color("ffffff"), 0.4), Vector3.ONE, Vector3(90, 0, 0))  # logo punggung
	_part(upper, _cyl(0.06, 0.12), Vector3(0, 0.66, 0), skin_m)  # leher
	# kepala
	var head := Node3D.new()
	head.position = Vector3(0, 0.78, 0)
	upper.add_child(head)
	_part(head, _sph(0.2), Vector3.ZERO, skin_m, Vector3(0.95, 1.12, 1.0))
	for sx in [-1.0, 1.0]:
		_part(head, _sph(0.04), Vector3(sx * 0.075, 0.035, 0.168), _mat(Color.WHITE, 0.3), Vector3(1, 1.1, 0.55))
		_part(head, _sph(0.024), Vector3(sx * 0.075, 0.035, 0.186), _mat(Color("2a1a10"), 0.2), Vector3(1, 1, 0.5))
		_part(head, _sph(0.007), Vector3(sx * 0.068, 0.045, 0.198), _emit(Color.WHITE, 1.0))
		_part(head, _box(Vector3(0.07, 0.014, 0.016)), Vector3(sx * 0.078, 0.092, 0.178), hair_m, Vector3.ONE, Vector3(0, 0, sx * -8))
		_part(head, _sph(0.036), Vector3(sx * 0.19, -0.005, 0.0), _mat(skin.darkened(0.06), 0.6))
		_part(head, _box(Vector3(0.026, 0.012, 0.012)), Vector3(sx * 0.034, -0.062, 0.18), _mat(Color("9c4a4a"), 0.5), Vector3.ONE, Vector3(0, 0, sx * 28))
	_part(head, _sph(0.026), Vector3(0, -0.012, 0.196), _mat(skin.darkened(0.08), 0.55), Vector3(0.9, 1.15, 1.1))
	_part(head, _box(Vector3(0.06, 0.012, 0.012)), Vector3(0, -0.07, 0.182), _mat(Color("9c4a4a"), 0.5))
	if bool(d.get("female", false)) or style == 1 or style == 4:
		for sx in [-1.0, 1.0]:
			_part(head, _sph(0.03), Vector3(sx * 0.105, -0.03, 0.15), _mat(skin.lerp(Color("ff8a9a"), 0.3), 0.6), Vector3(1, 0.7, 0.4))
	# rambut / topi / helm
	match style:
		0:
			_part(head, _sph(0.212), Vector3(0, 0.075, -0.012), hair_m, Vector3(1, 0.6, 1.05))
		1:
			_part(head, _sph(0.212), Vector3(0, 0.075, -0.012), hair_m, Vector3(1, 0.6, 1.05))
			_part(head, _caps(0.11, 0.5), Vector3(0, -0.14, -0.15), hair_m, Vector3(1.4, 1, 0.8))
		2:
			_part(head, _sph(0.212), Vector3(0, 0.075, -0.012), hair_m, Vector3(1, 0.6, 1.05))
			_part(head, _sph(0.22), Vector3(0, 0.09, -0.01), jacket_m, Vector3(1, 0.5, 1.05))
			_part(head, _box(Vector3(0.28, 0.02, 0.16)), Vector3(0, 0.07, 0.2), jacket_m)
		3:
			var hm := _mat(Color("12b765"), 0.18, 0.35)
			_part(head, _sph(0.238), Vector3(0, 0.07, -0.005), hm, Vector3(1, 0.84, 1.08))
			_part(head, _box(Vector3(0.3, 0.02, 0.13)), Vector3(0, 0.085, 0.215), _mat(Color("0a5a33"), 0.3))
			_part(head, _box(Vector3(0.012, 0.13, 0.012)), Vector3(-0.1, -0.05, 0.12), _mat(Color("111111")))
			_part(head, _box(Vector3(0.012, 0.13, 0.012)), Vector3(0.1, -0.05, 0.12), _mat(Color("111111")))
			_part(head, _box(Vector3(0.05, 0.012, 0.22)), Vector3(0, 0.3, 0.0), _emit(Color("d7ffe9"), 0.5))
		4:
			_part(head, _sph(0.212), Vector3(0, 0.075, -0.012), hair_m, Vector3(1, 0.6, 1.05))
			_part(head, _sph(0.085), Vector3(0, 0.25, -0.1), hair_m)
	# lengan: bahu -> siku
	for sx in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(sx * 0.285, 0.57, 0)
		upper.add_child(sh)
		_part(sh, _caps(0.055, 0.3), Vector3(0, -0.14, 0), jacket_m)
		var el := Node3D.new()
		el.position = Vector3(0, -0.27, 0)
		sh.add_child(el)
		_part(el, _caps(0.05, 0.28), Vector3(0, -0.13, 0), jacket_m)
		_part(el, _sph(0.058), Vector3(0, -0.28, 0.01), skin_m)
		root.set_meta("arm_l" if sx < 0 else "arm_r", sh)
		root.set_meta("elbow_l" if sx < 0 else "elbow_r", el)
	# kaki: paha -> lutut
	for sx in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(sx * 0.1, 0.83, 0)
		root.add_child(hip)
		_part(hip, _caps(0.085, 0.46), Vector3(0, -0.21, 0), pants_m)
		var kn := Node3D.new()
		kn.position = Vector3(0, -0.4, 0)
		hip.add_child(kn)
		_part(kn, _caps(0.075, 0.44), Vector3(0, -0.2, 0), pants_m)
		_part(kn, _box(Vector3(0.14, 0.08, 0.27)), Vector3(0, -0.41, 0.05), _mat(Color("1a1a1a"), 0.5))
		_part(kn, _box(Vector3(0.145, 0.02, 0.275)), Vector3(0, -0.44, 0.05), _mat(Color("e9e9e9"), 0.6))
		root.set_meta("leg_l" if sx < 0 else "leg_r", hip)
		root.set_meta("knee_l" if sx < 0 else "knee_r", kn)
	root.set_meta("upper", upper)
	root.set_meta("head", head)
	root.set_meta("torso", torso)
	return root

# swing: ayunan jalan (-1..1), t: waktu untuk animasi idle (napas, tengok)
static func pose(root: Node3D, seated: bool, swing: float = 0.0, t: float = 0.0, passenger: bool = false) -> void:
	var up: Node3D = root.get_meta("upper")
	var head: Node3D = root.get_meta("head")
	var torso: Node3D = root.get_meta("torso")
	var al: Node3D = root.get_meta("arm_l")
	var ar: Node3D = root.get_meta("arm_r")
	var el: Node3D = root.get_meta("elbow_l")
	var er: Node3D = root.get_meta("elbow_r")
	var ll: Node3D = root.get_meta("leg_l")
	var lr: Node3D = root.get_meta("leg_r")
	var kl: Node3D = root.get_meta("knee_l")
	var kr: Node3D = root.get_meta("knee_r")
	torso.scale.y = 1.0 + sin(t * 2.2) * 0.012
	if seated:
		root.position = Vector3(0, 0.08, 0.0)
		up.rotation_degrees.x = 14.0 if passenger else 18.0
		ll.rotation_degrees.x = -85
		lr.rotation_degrees.x = -85
		kl.rotation_degrees.x = 90
		kr.rotation_degrees.x = 90
		var a := -30.0 if passenger else -58.0
		al.rotation_degrees.x = a
		ar.rotation_degrees.x = a
		el.rotation_degrees.x = -6
		er.rotation_degrees.x = -6
		head.rotation_degrees.x = -14
		head.rotation.y = sin(t * 0.9) * 0.12
	else:
		root.position = Vector3.ZERO
		up.rotation_degrees.x = 0
		ll.rotation.x = swing
		lr.rotation.x = -swing
		kl.rotation.x = maxf(0.0, -swing) * 1.1
		kr.rotation.x = maxf(0.0, swing) * 1.1
		al.rotation.x = -swing * 0.9
		ar.rotation.x = swing * 0.9
		el.rotation.x = -0.25 - maxf(0.0, swing) * 0.5
		er.rotation.x = -0.25 - maxf(0.0, -swing) * 0.5
		head.rotation_degrees.x = 0
		head.rotation.y = sin(t * 0.7) * 0.18 * (1.0 - absf(swing))

# melambai (untuk penumpang yang menunggu jemputan)
static func wave(root: Node3D, t: float) -> void:
	var ar: Node3D = root.get_meta("arm_r")
	var er: Node3D = root.get_meta("elbow_r")
	ar.rotation_degrees.x = 0
	ar.rotation_degrees.z = -150 + sin(t * 7.0) * 18
	er.rotation_degrees.z = -20

# ---------------------------------------------------------------- motor
static func build_bike(color: Color) -> Node3D:
	var b := Node3D.new()
	var paint := _mat(color, 0.22, 0.35)
	var paint2 := _mat(color.darkened(0.25), 0.3, 0.3)
	var dark := _mat(Color("17171b"), 0.7)
	var chrome := _mat(Color("c9ced6"), 0.2, 0.9)
	var tire := _mat(Color("101012"), 0.9)
	# roda belakang
	var wr := Node3D.new()
	wr.position = Vector3(0, 0.3, -0.64)
	b.add_child(wr)
	_wheel(wr, tire, chrome)
	b.set_meta("wheel_r", wr)
	# bodi
	_part(b, _box(Vector3(0.4, 0.06, 0.62)), Vector3(0, 0.27, 0.05), paint2)                                  # pijakan kaki
	_part(b, _caps(0.15, 0.78), Vector3(0, 0.5, -0.42), paint, Vector3(1.25, 1, 1), Vector3(90, 0, 0))        # bodi belakang
	_part(b, _caps(0.13, 0.6), Vector3(0, 0.73, -0.26), _mat(Color("1b1b20"), 0.55), Vector3(1.35, 1, 0.8), Vector3(90, 0, 0))  # jok
	_part(b, _box(Vector3(0.26, 0.14, 0.26)), Vector3(0, 0.6, -0.86), paint2)                                   # ekor
	_part(b, _box(Vector3(0.2, 0.05, 0.03)), Vector3(0, 0.63, -0.99), _emit(Color("ff2a2a"), 2.5))              # lampu belakang
	_part(b, _caps(0.045, 0.52), Vector3(0.21, 0.3, -0.45), chrome, Vector3.ONE, Vector3(90, 0, 0))            # knalpot
	_part(b, _box(Vector3(0.05, 0.03, 0.14)), Vector3(0.23, 0.28, -0.12), dark)
	_part(b, _box(Vector3(0.05, 0.03, 0.14)), Vector3(-0.23, 0.28, -0.12), dark)
	_part(b, _box(Vector3(0.34, 0.2, 0.05)), Vector3(0, 0.34, -0.2), dark)                                     # engine cover
	# leg shield / cowl depan
	_part(b, _caps(0.12, 0.62), Vector3(0, 0.6, 0.36), paint, Vector3(1.5, 1, 0.55), Vector3(-12, 0, 0))
	# kemudi + roda depan (satu grup supaya ikut belok)
	var steer := Node3D.new()
	steer.position = Vector3(0, 0.3, 0.7)
	b.add_child(steer)
	var wf := Node3D.new()
	steer.add_child(wf)
	_wheel(wf, tire, chrome)
	b.set_meta("wheel_f", wf)
	for sx in [-0.075, 0.075]:
		_part(steer, _cyl(0.022, 0.74), Vector3(sx, 0.36, -0.06), chrome, Vector3.ONE, Vector3(14, 0, 0))
	_part(steer, _box(Vector3(0.2, 0.03, 0.4)), Vector3(0, 0.2, 0.0), paint, Vector3.ONE, Vector3(6, 0, 0))     # spakbor
	_part(steer, _cyl(0.016, 0.7), Vector3(0, 0.7, -0.12), dark, Vector3.ONE, Vector3(0, 0, 90))                 # stang
	for sx in [-1.0, 1.0]:
		_part(steer, _cyl(0.022, 0.12), Vector3(sx * 0.3, 0.7, -0.12), dark, Vector3.ONE, Vector3(0, 0, 90))   # grip
		_part(steer, _cyl(0.008, 0.18), Vector3(sx * 0.26, 0.78, -0.12), chrome, Vector3.ONE, Vector3(0, 0, sx * -12))
		_part(steer, _box(Vector3(0.1, 0.06, 0.02)), Vector3(sx * 0.3, 0.88, -0.12), dark)                      # spion
	_part(steer, _box(Vector3(0.34, 0.2, 0.2)), Vector3(0, 0.78, 0.0), paint)                                    # rumah lampu
	_part(steer, _box(Vector3(0.2, 0.1, 0.03)), Vector3(0, 0.78, 0.11), _emit(Color("fff6c4"), 3.0))           # lampu depan
	_part(steer, _box(Vector3(0.16, 0.06, 0.1)), Vector3(0, 0.88, -0.12), _mat(Color("0b0f14"), 0.2, 0.2))     # speedometer
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 0.78, 0.15)
	spot.spot_range = 22.0
	spot.spot_angle = 38.0
	spot.light_energy = 2.2
	spot.visible = false
	steer.add_child(spot)
	b.set_meta("headlight", spot)
	b.set_meta("steer", steer)
	# box ojol di belakang
	_part(b, _box(Vector3(0.52, 0.42, 0.5)), Vector3(0, 1.05, -0.84), _mat(Color("18b45e"), 0.4, 0.1))
	_part(b, _box(Vector3(0.54, 0.05, 0.52)), Vector3(0, 1.28, -0.84), _mat(Color("0d7a3f"), 0.4))
	_part(b, _box(Vector3(0.54, 0.03, 0.52)), Vector3(0, 1.08, -0.84), _emit(Color("d9ffe9"), 0.5))
	for sx in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "OJOL"
		l.font_size = 64
		l.pixel_size = 0.0036
		l.modulate = Color.WHITE
		l.position = Vector3(sx * 0.265, 1.1, -0.84)
		l.rotation_degrees.y = 90.0 * sx
		l.shaded = false
		b.add_child(l)
	return b

static func _wheel(parent: Node3D, tire: Material, chrome: Material) -> void:
	_part(parent, _torus(0.19, 0.32), Vector3.ZERO, tire, Vector3.ONE, Vector3(0, 0, 90))
	_part(parent, _cyl(0.2, 0.07), Vector3.ZERO, chrome, Vector3.ONE, Vector3(0, 0, 90))
	_part(parent, _cyl(0.07, 0.1), Vector3.ZERO, _mat(Color("30343b"), 0.4, 0.6), Vector3.ONE, Vector3(0, 0, 90))
	for i in 5:
		_part(parent, _box(Vector3(0.03, 0.34, 0.03)), Vector3.ZERO, _mat(Color("30343b"), 0.4, 0.6), Vector3.ONE, Vector3(i * 36.0, 0, 0))

# ---------------------------------------------------------------- mobil
static func build_car(color: Color) -> Node3D:
	var c := Node3D.new()
	var paint := _mat(color, 0.2, 0.5)
	var glass := _mat(Color("1c2733"), 0.1, 0.6)
	var dark := _mat(Color("15151a"), 0.7)
	_part(c, _box(Vector3(1.8, 0.55, 4.1)), Vector3(0, 0.62, 0), paint)
	_part(c, _box(Vector3(1.62, 0.55, 2.1)), Vector3(0, 1.17, -0.25), glass)
	_part(c, _box(Vector3(1.66, 0.06, 2.0)), Vector3(0, 1.46, -0.25), paint)
	_part(c, _box(Vector3(1.85, 0.2, 0.18)), Vector3(0, 0.42, 2.05), dark)
	_part(c, _box(Vector3(1.85, 0.2, 0.18)), Vector3(0, 0.42, -2.05), dark)
	for sx in [-1.0, 1.0]:
		_part(c, _box(Vector3(0.36, 0.14, 0.05)), Vector3(sx * 0.6, 0.72, 2.06), _emit(Color("fff6c4"), 2.5))
		_part(c, _box(Vector3(0.36, 0.12, 0.05)), Vector3(sx * 0.6, 0.72, -2.06), _emit(Color("ff2a2a"), 2.0))
	var wheels: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(sx * 0.92, 0.36, sz * 1.3)
			c.add_child(w)
			_part(w, _cyl(0.36, 0.26), Vector3.ZERO, dark, Vector3.ONE, Vector3(0, 0, 90))
			_part(w, _cyl(0.2, 0.28), Vector3.ZERO, _mat(Color("b9bec6"), 0.25, 0.9), Vector3.ONE, Vector3(0, 0, 90))
			wheels.append(w)
	c.set_meta("wheels", wheels)
	return c
