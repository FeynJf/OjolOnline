extends Control
# Peta: minimap bulat (gelap), peta besar, dan peta persegi bergaya terang untuk aplikasi Driver di HP.

const CHUNK := 40.0
var world
var radius_m := 130.0
var big := false
var rect_mode := false     # true = peta persegi (di HP)
var light := false         # gaya peta terang
var north_up := false      # true = utara di atas
var acc_t := 0.0
var refresh := 0.1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if not (big or rect_mode) else Control.MOUSE_FILTER_IGNORE
	clip_contents = rect_mode

func _process(delta: float) -> void:
	acc_t += delta
	if acc_t > refresh:
		acc_t = 0.0
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if big or rect_mode or world == null: return
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed):
		world.open_map()

func _tm(rx: float, rz: float, yaw: float, sc: float, c: Vector2) -> Vector2:
	return c + Vector2(rx * cos(yaw) - rz * sin(yaw), rx * sin(yaw) + rz * cos(yaw)) * sc

func _rr_poly(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var x2 := r.position.x + r.size.x
	var y2 := r.position.y + r.size.y
	var cs := [[x2 - rad, r.position.y + rad, -90.0], [x2 - rad, y2 - rad, 0.0], [r.position.x + rad, y2 - rad, 90.0], [r.position.x + rad, r.position.y + rad, 180.0]]
	for c in cs:
		for i in 7:
			var a := deg_to_rad(c[2] + i * 15.0)
			pts.append(Vector2(c[0], c[1]) + Vector2(cos(a), sin(a)) * rad)
	return pts

func _draw() -> void:
	if world == null or world.player == null: return
	var c := size / 2.0
	var yaw: float = 0.0 if north_up else float(world.yaw)
	var p: Vector3 = world.player.position
	var clip := PackedVector2Array()
	var R := minf(size.x, size.y) / 2.0 - 4.0
	var sc := R / radius_m
	if rect_mode:
		clip = _rr_poly(Rect2(Vector2.ZERO, size), 0.0 if size.x < 2 else 0.1)
		sc = (minf(size.x, size.y) / 2.0) / radius_m
	else:
		for i in 56:
			var a := i * TAU / 56.0
			clip.append(c + Vector2(cos(a), sin(a)) * R)
	var bg := Color("e8e3d8") if light else Color(0.09, 0.13, 0.2, 0.93)
	var road_col := Color("ffffff") if light else Color("3c4658")
	var edge_col := Color("cdc5b5")
	draw_colored_polygon(clip, bg)
	var ext := radius_m * (2.4 if rect_mode else 1.6)
	var n := int(ceil(radius_m * (2.0 if rect_mode else 1.3) / CHUNK)) + 1
	var cx := floorf(p.x / CHUNK)
	var cz := floorf(p.z / CHUNK)
	# blok kota (peta terang): taman / permukiman
	if light:
		for i in range(-n, n + 1):
			for j in range(-n, n + 1):
				var bx := (cx + i) * CHUNK + CHUNK / 2.0 - p.x
				var bz := (cz + j) * CHUNK + CHUNK / 2.0 - p.z
				# blok berada antara garis jalan: pusat blok di batas chunk
				var gx := (cx + i) * CHUNK - p.x
				var gz := (cz + j) * CHUNK - p.z
				var hsh := absi(hash(Vector2i(int(cx) + i, int(cz) + j))) % 100
				var col := Color("cfe3b4") if hsh < 14 else (Color("e1d9c8") if hsh < 60 else Color("d8d0bf"))
				var hb := 16.0
				var poly := PackedVector2Array([_tm(gx - hb, gz - hb, yaw, sc, c), _tm(gx + hb, gz - hb, yaw, sc, c), _tm(gx + hb, gz + hb, yaw, sc, c), _tm(gx - hb, gz + hb, yaw, sc, c)])
				for q in Geometry2D.intersect_polygons(poly, clip):
					draw_colored_polygon(q, col)
				if bx > 1e9: pass
	# jalan
	for pass_i in (2 if light else 1):
		var hw := 4.0 + (1.0 if (light and pass_i == 0) else 0.0)
		var col2 := edge_col if (light and pass_i == 0) else road_col
		for k in range(-n, n + 1):
			var xr := (cx + k + 0.5) * CHUNK - p.x
			var pts := PackedVector2Array([_tm(xr - hw, -ext, yaw, sc, c), _tm(xr + hw, -ext, yaw, sc, c), _tm(xr + hw, ext, yaw, sc, c), _tm(xr - hw, ext, yaw, sc, c)])
			for poly in Geometry2D.intersect_polygons(pts, clip):
				draw_colored_polygon(poly, col2)
			var zr := (cz + k + 0.5) * CHUNK - p.z
			var pts2 := PackedVector2Array([_tm(-ext, zr - hw, yaw, sc, c), _tm(ext, zr - hw, yaw, sc, c), _tm(ext, zr + hw, yaw, sc, c), _tm(-ext, zr + hw, yaw, sc, c)])
			for poly in Geometry2D.intersect_polygons(pts2, clip):
				draw_colored_polygon(poly, col2)
	var f := ThemeDB.fallback_font
	# landmark hub
	for lm in world.landmarks_near():
		var q := _tm(lm.pos.x - p.x, lm.pos.z - p.z, yaw, sc, c)
		if Geometry2D.is_point_in_polygon(q, clip):
			var rr := 9.0 if not big else 13.0
			draw_circle(q, rr, lm.color)
			var fs := 11 if not big else 16
			draw_string(f, q + Vector2(-fs * 0.3, fs * 0.35), lm.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			if big:
				draw_string(f, q + Vector2(-30, 28), lm.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.85))
	# rute navigasi
	var route: Array = world.nav_route()
	if route.size() >= 2:
		var pl := PackedVector2Array()
		for r in route:
			pl.append(_tm(r.x - p.x, r.z - p.z, yaw, sc, c))
		if rect_mode:
			draw_polyline(pl, Color("14a44d"), 5.0, true)
		else:
			for seg in Geometry2D.clip_polyline_with_polygon(pl, clip):
				draw_polyline(seg, Color("14a44d"), 4.0, true)
	# target (jemput / antar)
	for t in world.targets():
		var rel := _tm(t.pos.x - p.x, t.pos.z - p.z, yaw, sc, c)
		var inside := Geometry2D.is_point_in_polygon(rel, clip)
		var pt := rel
		if not inside:
			var dir := (rel - c).normalized()
			pt = c + dir * (R - 12.0)
			if rect_mode:
				pt = Vector2(clampf(rel.x, 14.0, size.x - 14.0), clampf(rel.y, 14.0, size.y - 14.0))
			draw_dashed_line(c, pt, Color(t.color, 0.8), 2.0, 6.0)
		draw_circle(pt, 12.0 if not big else 15.0, Color.WHITE)
		draw_circle(pt, 9.0 if not big else 12.0, t.color)
		if big or rect_mode:
			draw_string(f, pt + Vector2(-24, -16), t.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("333333") if light else Color.WHITE)
	# pemain
	var hd: float = world.visual.rotation.y
	var hv := Vector2(sin(hd), cos(hd))
	var hm := Vector2(hv.x * cos(yaw) - hv.y * sin(yaw), hv.x * sin(yaw) + hv.y * cos(yaw)).normalized()
	var perp := Vector2(-hm.y, hm.x)
	var s := 9.0 if not big else 13.0
	if light:
		draw_circle(c, s * 1.6, Color.WHITE)
		draw_circle(c, s * 1.6, Color("1a1a1a"), false, 2.5)
	draw_colored_polygon(PackedVector2Array([c + hm * s * 1.3, c - hm * s + perp * s * 0.8, c - hm * s * 0.4, c - hm * s - perp * s * 0.8]), Color("1a1a1a") if light else Color("00d68f"))
	if not rect_mode:
		draw_arc(c, R, 0, TAU, 72, Color(1, 1, 1, 0.3), 3.0)
		var nd := Vector2(sin(yaw), -cos(yaw))
		var np := c + nd * (R - 11.0)
		draw_circle(np, 9.0, Color(0.9, 0.2, 0.25))
		draw_string(f, np + Vector2(-4.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
