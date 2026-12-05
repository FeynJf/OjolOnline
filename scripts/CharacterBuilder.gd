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
		up.rotation_degrees.x = 12.0 if passenger else 18.0
		var hip := -70.0 if passenger else -62.0
		var knee := 68.0 if passenger else 60.0
		ll.rotation_degrees.x = hip
		lr.rotation_degrees.x = hip
		kl.rotation_degrees.x = knee
		kr.rotation_degrees.x = knee
		var a := -26.0 if passenger else -71.0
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

# ---------------------------------------------------------------- motor (skuter matic gaya Beat)
static func _add_tri(idx: PackedInt32Array, verts: PackedVector3Array, a: int, b: int, c: int, outward: Vector3) -> void:
	var ng := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if ng.dot(outward) > 0.0:
		idx.append_array(PackedInt32Array([a, c, b]))
	else:
		idx.append_array(PackedInt32Array([a, b, c]))

# prisma dari profil samping (z,y) diekstrusi ke arah X (simetris). Untuk panel bodi motor.
static func _prism(parent: Node3D, pts_in: Array, hw: float, mat: Material, x_off: float = 0.0) -> MeshInstance3D:
	var pts := PackedVector2Array(pts_in)
	var tri := Geometry2D.triangulate_polygon(pts)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var cw := Geometry2D.is_polygon_clockwise(pts)
	for side in [-1.0, 1.0]:
		var nrm := Vector3(side, 0, 0)
		var base := verts.size()
		for p in pts:
			verts.append(Vector3(x_off + side * hw, p.y, p.x))
			norms.append(nrm)
		for t in range(0, tri.size(), 3):
			_add_tri(idx, verts, base + tri[t], base + tri[t + 1], base + tri[t + 2], nrm)
	for i in pts.size():
		var p0 := pts[i]
		var p1 := pts[(i + 1) % pts.size()]
		var d := p1 - p0
		if d.length() < 0.0001: continue
		var perp := Vector2(-d.y, d.x).normalized() if cw else Vector2(d.y, -d.x).normalized()
		var nrm := Vector3(0, perp.y, perp.x)
		var base := verts.size()
		verts.append(Vector3(x_off - hw, p0.y, p0.x))
		verts.append(Vector3(x_off + hw, p0.y, p0.x))
		verts.append(Vector3(x_off + hw, p1.y, p1.x))
		verts.append(Vector3(x_off - hw, p1.y, p1.x))
		for k in 4: norms.append(nrm)
		_add_tri(idx, verts, base, base + 1, base + 2, nrm)
		_add_tri(idx, verts, base, base + 2, base + 3, nrm)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _tube(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var d := b - a
	var mi := MeshInstance3D.new()
	mi.mesh = _cyl(r, d.length())
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	mi.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	parent.add_child(mi)
	return mi

static func _wheel(parent: Node3D, tire: Material, rim: Material, silver: Material, disc_x: float) -> void:
	_part(parent, _torus(0.185, 0.27), Vector3.ZERO, tire, Vector3.ONE, Vector3(0, 0, 90))
	_part(parent, _cyl(0.19, 0.055), Vector3.ZERO, rim, Vector3.ONE, Vector3(0, 0, 90))
	_part(parent, _cyl(0.05, 0.12), Vector3.ZERO, silver, Vector3.ONE, Vector3(0, 0, 90))
	for i in 5:
		var th := i * 72.0
		var c := Vector3(0, 0.1 * cos(deg_to_rad(th)), 0.1 * sin(deg_to_rad(th)))
		_part(parent, _box(Vector3(0.062, 0.2, 0.034)), c, rim, Vector3.ONE, Vector3(th, 0, 0))
	if disc_x != 0.0:
		_part(parent, _cyl(0.12, 0.012), Vector3(disc_x, 0, 0), silver, Vector3.ONE, Vector3(0, 0, 90))
		_part(parent, _box(Vector3(0.03, 0.06, 0.05)), Vector3(disc_x, 0.12, -0.04), _mat(Color("2a2d33"), 0.5))

static func build_bike(color: Color) -> Node3D:
	var b := Node3D.new()
	var paint := _mat(color, 0.18, 0.35)
	var paint_dark := _mat(color.darkened(0.35), 0.25, 0.3)
	var black := _mat(Color("16171b"), 0.55, 0.15)
	var seat_m := _mat(Color("1b1c20"), 0.92)
	var silver := _mat(Color("c7ccd4"), 0.2, 0.9)
	var rim_m := _mat(Color("25272c"), 0.35, 0.7)
	var tire := _mat(Color("0e0e10"), 0.95)
	var led := _emit(Color("f2fbff"), 3.0)
	# roda belakang
	var wr := Node3D.new()
	wr.position = Vector3(0, 0.27, -0.62)
	b.add_child(wr)
	_wheel(wr, tire, rim_m, silver, 0.0)
	b.set_meta("wheel_r", wr)
	# bodi belakang (hitam) + lengkung roda
	_prism(b, [Vector2(-1.00, 0.66), Vector2(-0.94, 0.77), Vector2(-0.40, 0.75), Vector2(0.02, 0.67), Vector2(0.06, 0.46), Vector2(-0.06, 0.38), Vector2(-0.30, 0.36), Vector2(-0.34, 0.53), Vector2(-0.62, 0.61), Vector2(-0.90, 0.57), Vector2(-0.98, 0.59)], 0.125, black)
	# strip warna di sisi bodi
	for sx in [-1.0, 1.0]:
		_prism(b, [Vector2(-0.88, 0.70), Vector2(-0.40, 0.72), Vector2(-0.04, 0.64), Vector2(-0.06, 0.58), Vector2(-0.40, 0.65), Vector2(-0.86, 0.63)], 0.012, paint, sx * 0.128)
		_prism(b, [Vector2(-0.30, 0.44), Vector2(-0.02, 0.52), Vector2(0.0, 0.46), Vector2(-0.06, 0.40), Vector2(-0.28, 0.38)], 0.012, paint, sx * 0.128)
	# jok
	_prism(b, [Vector2(-0.86, 0.75), Vector2(-0.82, 0.83), Vector2(0.02, 0.87), Vector2(0.16, 0.81), Vector2(0.12, 0.73), Vector2(-0.84, 0.71)], 0.17, seat_m)
	# spakbor belakang & lampu belakang & plat
	_prism(b, [Vector2(-1.00, 0.54), Vector2(-1.10, 0.42), Vector2(-1.00, 0.30), Vector2(-0.84, 0.52)], 0.09, black)
	_part(b, _box(Vector3(0.24, 0.05, 0.05)), Vector3(0, 0.71, -1.025), _emit(Color("ff2020"), 3.0), Vector3.ONE, Vector3(-10, 0, 0))
	_part(b, _box(Vector3(0.2, 0.09, 0.012)), Vector3(0, 0.52, -1.1), _mat(Color("f4f4f4"), 0.5), Vector3.ONE, Vector3(-8, 0, 0))
	# lantai & bodi bawah & mesin
	_prism(b, [Vector2(-0.12, 0.31), Vector2(0.40, 0.31), Vector2(0.40, 0.235), Vector2(-0.12, 0.235)], 0.185, black)
	for i in 5:
		_part(b, _box(Vector3(0.3, 0.012, 0.025)), Vector3(0, 0.318, 0.34 - i * 0.1), _mat(Color("2b2d33"), 0.9))
	_prism(b, [Vector2(-0.60, 0.17), Vector2(0.06, 0.15), Vector2(0.16, 0.25), Vector2(-0.10, 0.42), Vector2(-0.62, 0.36)], 0.13, black)
	_prism(b, [Vector2(-0.80, 0.42), Vector2(-0.46, 0.46), Vector2(-0.40, 0.20), Vector2(-0.72, 0.13)], 0.04, _mat(Color("2e3138"), 0.4, 0.5), -0.15)
	_part(b, _cyl(0.06, 0.02), Vector3(-0.19, 0.30, -0.56), _mat(Color("0b0b0d"), 0.8), Vector3.ONE, Vector3(0, 0, 90))
	# knalpot kanan
	_part(b, _caps(0.05, 0.6), Vector3(0.2, 0.27, -0.52), silver, Vector3.ONE, Vector3(90, 0, 0))
	_part(b, _box(Vector3(0.03, 0.09, 0.4)), Vector3(0.24, 0.3, -0.5), black)
	# footpeg boncengan
	for sx in [-1.0, 1.0]:
		_part(b, _box(Vector3(0.06, 0.025, 0.14)), Vector3(sx * 0.2, 0.36, -0.22), black)
	# leg shield + nose + lampu (warna utama)
	_prism(b, [Vector2(0.14, 0.31), Vector2(0.25, 0.31), Vector2(0.50, 1.00), Vector2(0.37, 1.02)], 0.17, paint)
	_prism(b, [Vector2(0.18, 0.31), Vector2(0.26, 0.31), Vector2(0.40, 0.66), Vector2(0.32, 0.66)], 0.11, black, 0.0)
	_prism(b, [Vector2(0.36, 0.92), Vector2(0.50, 1.05), Vector2(0.76, 0.91), Vector2(0.72, 0.74), Vector2(0.54, 0.66), Vector2(0.40, 0.74)], 0.165, paint)
	_prism(b, [Vector2(0.54, 0.66), Vector2(0.74, 0.74), Vector2(0.70, 0.56), Vector2(0.54, 0.54)], 0.12, paint_dark)
	for sx in [-1.0, 1.0]:
		_part(b, _box(Vector3(0.13, 0.03, 0.02)), Vector3(sx * 0.1, 0.86, 0.72), led, Vector3.ONE, Vector3(-20, sx * 12, sx * -14))
		_part(b, _box(Vector3(0.1, 0.055, 0.02)), Vector3(sx * 0.07, 0.8, 0.745), _emit(Color("fff7d6"), 2.2), Vector3.ONE, Vector3(-20, sx * 10, 0))
	_part(b, _box(Vector3(0.12, 0.05, 0.03)), Vector3(0, 0.66, 0.73), black, Vector3.ONE, Vector3(-30, 0, 0))
	# kemudi + garpu + roda depan + spakbor depan (satu grup supaya ikut belok)
	var steer := Node3D.new()
	steer.position = Vector3(0, 0.27, 0.66)
	b.add_child(steer)
	var wf := Node3D.new()
	steer.add_child(wf)
	_wheel(wf, tire, rim_m, silver, -0.075)
	b.set_meta("wheel_f", wf)
	for sx in [-1.0, 1.0]:
		_tube(steer, Vector3(sx * 0.075, 0, 0), Vector3(sx * 0.085, 0.74, -0.24), 0.022, silver)
		_part(steer, _cyl(0.026, 0.28), Vector3(sx * 0.078, 0.18, -0.06), black, Vector3.ONE, Vector3(-18, 0, 0))
	_prism(steer, [Vector2(-0.30, 0.34), Vector2(0.0, 0.40), Vector2(0.30, 0.22), Vector2(0.24, 0.17), Vector2(0.0, 0.31), Vector2(-0.30, 0.28)], 0.095, black)
	# stang & cover speedometer
	_part(steer, _box(Vector3(0.36, 0.1, 0.17)), Vector3(0, 0.82, -0.25), black, Vector3.ONE, Vector3(-12, 0, 0))
	_part(steer, _box(Vector3(0.2, 0.06, 0.01)), Vector3(0, 0.865, -0.19), _emit(Color("49e3ff"), 1.5), Vector3.ONE, Vector3(-12, 0, 0))
	_part(steer, _cyl(0.016, 0.7), Vector3(0, 0.8, -0.27), black, Vector3.ONE, Vector3(0, 0, 90))
	for sx in [-1.0, 1.0]:
		_part(steer, _cyl(0.024, 0.13), Vector3(sx * 0.32, 0.8, -0.27), black, Vector3.ONE, Vector3(0, 0, 90))
		_part(steer, _box(Vector3(0.025, 0.02, 0.16)), Vector3(sx * 0.3, 0.83, -0.2), silver, Vector3.ONE, Vector3(0, sx * -8, 0))
		_part(steer, _cyl(0.008, 0.3), Vector3(sx * 0.27, 0.99, -0.26), black, Vector3.ONE, Vector3(0, 0, sx * -14))
		_part(steer, _box(Vector3(0.11, 0.075, 0.02)), Vector3(sx * 0.33, 1.15, -0.26), black, Vector3.ONE, Vector3(0, 0, sx * -10))
		_part(steer, _box(Vector3(0.09, 0.055, 0.005)), Vector3(sx * 0.33, 1.15, -0.248), _mat(Color("9fb2c4"), 0.05, 0.9), Vector3.ONE, Vector3(0, 0, sx * -10))
	_prism(steer, [Vector2(0.42, 0.64), Vector2(0.70, 0.68), Vector2(0.98, 0.52), Vector2(0.92, 0.45), Vector2(0.62, 0.54), Vector2(0.42, 0.50)], 0.09, black, 0.0).position = Vector3(0, -0.27, -0.66)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 0.55, 0.12)
	spot.spot_range = 24.0
	spot.spot_angle = 36.0
	spot.light_energy = 2.4
	spot.visible = false
	b.add_child(spot)
	spot.position = Vector3(0, 0.8, 0.78)
	b.set_meta("headlight", spot)
	b.set_meta("steer", steer)
	# box ojol di rak belakang
	_part(b, _box(Vector3(0.34, 0.03, 0.42)), Vector3(0, 0.885, -0.94), black)
	_part(b, _box(Vector3(0.46, 0.38, 0.42)), Vector3(0, 1.08, -0.97), _mat(Color("18b45e"), 0.4, 0.1))
	_part(b, _box(Vector3(0.48, 0.05, 0.44)), Vector3(0, 1.285, -0.97), _mat(Color("0d7a3f"), 0.4))
	_part(b, _box(Vector3(0.48, 0.03, 0.44)), Vector3(0, 1.1, -0.97), _emit(Color("d9ffe9"), 0.5))
	for sx in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "OJOL"
		l.font_size = 64
		l.pixel_size = 0.0034
		l.position = Vector3(sx * 0.236, 1.1, -0.97)
		l.rotation_degrees.y = 90.0 * sx
		l.shaded = false
		b.add_child(l)
	return b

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
