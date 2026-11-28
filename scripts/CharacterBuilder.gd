class_name CharacterBuilder
extends RefCounted
# Membuat karakter & motor low-poly 3D lengkap dengan wajah. Menghadap +Z.

static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m

static func _part(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	mi.scale = scl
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
	s.radial_segments = 16
	s.rings = 8
	return s

static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 20
	return c

static func build(idx: int) -> Node3D:
	var d: Dictionary = Global.CHARACTERS[idx % Global.CHARACTERS.size()]
	var skin := Color(d.skin)
	var shirt := Color(d.shirt)
	var pants := Color(d.pants)
	var hair := Color(d.hair)
	var style: int = d.style
	var root := Node3D.new()
	# badan
	_part(root, _box(Vector3(0.5, 0.62, 0.3)), Vector3(0, 1.12, 0), shirt)
	# kepala + wajah
	var head := Node3D.new()
	head.position = Vector3(0, 1.62, 0)
	root.add_child(head)
	_part(head, _sph(0.21), Vector3.ZERO, skin, Vector3(1, 1.08, 1))
	for sx in [-1.0, 1.0]:
		_part(head, _sph(0.048), Vector3(sx * 0.085, 0.03, 0.18), Color.WHITE, Vector3(1, 1, 0.5))
		_part(head, _sph(0.026), Vector3(sx * 0.085, 0.03, 0.2), Color.BLACK, Vector3(1, 1, 0.5))
		_part(head, _box(Vector3(0.075, 0.016, 0.02)), Vector3(sx * 0.085, 0.09, 0.19), hair)
		_part(head, _sph(0.04), Vector3(sx * 0.205, 0.0, 0.0), skin.darkened(0.08))
	_part(head, _sph(0.03), Vector3(0, -0.02, 0.205), skin.darkened(0.1))
	_part(head, _box(Vector3(0.075, 0.014, 0.02)), Vector3(0, -0.085, 0.19), Color("8b2f2f"))
	# rambut / topi / helm
	match style:
		0: _part(head, _sph(0.225), Vector3(0, 0.07, -0.015), hair, Vector3(1, 0.62, 1.05))
		1:
			_part(head, _sph(0.225), Vector3(0, 0.07, -0.015), hair, Vector3(1, 0.62, 1.05))
			_part(head, _box(Vector3(0.4, 0.5, 0.1)), Vector3(0, -0.12, -0.17), hair)
		2:
			_part(head, _sph(0.225), Vector3(0, 0.07, -0.015), hair, Vector3(1, 0.62, 1.05))
			_part(head, _box(Vector3(0.3, 0.03, 0.17)), Vector3(0, 0.09, 0.2), shirt)
		3:
			_part(head, _sph(0.245), Vector3(0, 0.05, -0.01), Color("1fa34a"), Vector3(1, 0.9, 1.05))
			_part(head, _box(Vector3(0.34, 0.025, 0.14)), Vector3(0, 0.1, 0.23), Color("0e6b30"))
		4:
			_part(head, _sph(0.225), Vector3(0, 0.07, -0.015), hair, Vector3(1, 0.62, 1.05))
			_part(head, _sph(0.085), Vector3(0, 0.27, -0.1), hair)
	# lengan (pivot di bahu)
	for sx in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(sx * 0.33, 1.4, 0)
		root.add_child(arm)
		_part(arm, _box(Vector3(0.14, 0.55, 0.14)), Vector3(0, -0.27, 0), shirt)
		_part(arm, _sph(0.075), Vector3(0, -0.58, 0), skin)
		root.set_meta("arm_l" if sx < 0 else "arm_r", arm)
	# kaki (pivot di pinggul)
	for sx in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(sx * 0.13, 0.8, 0)
		root.add_child(leg)
		_part(leg, _box(Vector3(0.19, 0.8, 0.21)), Vector3(0, -0.4, 0), pants)
		_part(leg, _box(Vector3(0.21, 0.1, 0.32)), Vector3(0, -0.82, 0.05), Color("1a1a1a"))
		root.set_meta("leg_l" if sx < 0 else "leg_r", leg)
	return root

static func pose(root: Node3D, seated: bool, swing: float = 0.0) -> void:
	var al: Node3D = root.get_meta("arm_l")
	var ar: Node3D = root.get_meta("arm_r")
	var ll: Node3D = root.get_meta("leg_l")
	var lr: Node3D = root.get_meta("leg_r")
	if seated:
		root.position = Vector3(0, 0.38, -0.08)
		ll.rotation_degrees.x = -80
		lr.rotation_degrees.x = -80
		al.rotation_degrees.x = -65
		ar.rotation_degrees.x = -65
	else:
		root.position = Vector3.ZERO
		ll.rotation.x = swing
		lr.rotation.x = -swing
		al.rotation.x = -swing * 0.8
		ar.rotation.x = swing * 0.8

static func build_bike(color: Color) -> Node3D:
	var b := Node3D.new()
	var dark := Color("1b1b1f")
	for z in [-0.72, 0.72]:
		var w := _part(b, _cyl(0.33, 0.13), Vector3(0, 0.33, z), dark)
		w.rotation_degrees.z = 90
		var hub := _part(b, _cyl(0.12, 0.16), Vector3(0, 0.33, z), Color("9aa0a6"))
		hub.rotation_degrees.z = 90
	_part(b, _box(Vector3(0.28, 0.2, 1.2)), Vector3(0, 0.55, 0), color)           # rangka/body
	_part(b, _box(Vector3(0.3, 0.22, 0.45)), Vector3(0, 0.78, 0.28), color.darkened(0.15)) # tangki
	_part(b, _box(Vector3(0.3, 0.1, 0.65)), Vector3(0, 0.76, -0.38), dark)          # jok
	_part(b, _box(Vector3(0.72, 0.05, 0.05)), Vector3(0, 1.05, 0.5), dark)           # stang
	_part(b, _box(Vector3(0.06, 0.55, 0.06)), Vector3(0, 0.72, 0.62), Color("9aa0a6")) # fork
	_part(b, _sph(0.1), Vector3(0, 0.98, 0.7), Color("fff3a0"))                      # lampu
	_part(b, _box(Vector3(0.18, 0.06, 0.04)), Vector3(0, 0.82, -0.72), Color("e74c3c")) # lampu belakang
	_part(b, _box(Vector3(0.55, 0.45, 0.45)), Vector3(0, 1.0, -0.78), Color("1fa34a"))  # box ojol
	return b
