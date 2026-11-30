extends Control
# Peta bulat (minimap & peta besar). Berputar mengikuti arah kamera.

const CHUNK := 40.0
var world
var radius_m := 130.0
var big := false
var acc_t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if not big else Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	acc_t += delta
	if acc_t > (0.05 if big else 0.1):
		acc_t = 0.0
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if big or world == null: return
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed):
		world.open_map()

func _tm(rx: float, rz: float, yaw: float, sc: float, c: Vector2) -> Vector2:
	return c + Vector2(rx * cos(yaw) - rz * sin(yaw), rx * sin(yaw) + rz * cos(yaw)) * sc

func _draw() -> void:
	if world == null or world.player == null: return
	var c := size / 2.0
	var R := minf(size.x, size.y) / 2.0 - 4.0
	var sc := R / radius_m
	var yaw: float = world.yaw
	var p: Vector3 = world.player.position
	var circle := PackedVector2Array()
	for i in 56:
		var a := i * TAU / 56.0
		circle.append(c + Vector2(cos(a), sin(a)) * R)
	draw_colored_polygon(circle, Color(0.09, 0.13, 0.2, 0.93))
	# jalan
	var n := int(ceil(radius_m * 1.3 / CHUNK)) + 1
	var cx := floorf(p.x / CHUNK)
	var cz := floorf(p.z / CHUNK)
	var ext := radius_m * 1.6
	var road_col := Color("3c4658")
	var hw := 4.0
	for k in range(-n, n + 1):
		var xr := (cx + k + 0.5) * CHUNK - p.x
		var pts := PackedVector2Array([_tm(xr - hw, -ext, yaw, sc, c), _tm(xr + hw, -ext, yaw, sc, c), _tm(xr + hw, ext, yaw, sc, c), _tm(xr - hw, ext, yaw, sc, c)])
		for poly in Geometry2D.intersect_polygons(pts, circle):
			draw_colored_polygon(poly, road_col)
		var zr := (cz + k + 0.5) * CHUNK - p.z
		var pts2 := PackedVector2Array([_tm(-ext, zr - hw, yaw, sc, c), _tm(ext, zr - hw, yaw, sc, c), _tm(ext, zr + hw, yaw, sc, c), _tm(-ext, zr + hw, yaw, sc, c)])
		for poly in Geometry2D.intersect_polygons(pts2, circle):
			draw_colored_polygon(poly, road_col)
	var f := ThemeDB.fallback_font
	# landmark hub
	for lm in world.landmarks_near():
		var q := _tm(lm.pos.x - p.x, lm.pos.z - p.z, yaw, sc, c)
		if q.distance_to(c) < R - 8.0:
			draw_circle(q, 9.0 if not big else 13.0, lm.color)
			var fs := 11 if not big else 16
			draw_string(f, q + Vector2(-fs * 0.3, fs * 0.35), lm.letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			if big:
				draw_string(f, q + Vector2(-30, 28), lm.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.85))
	# target (jemput / antar)
	for t in world.targets():
		var rel := _tm(t.pos.x - p.x, t.pos.z - p.z, yaw, sc, c)
		var dir := rel - c
		var edge := dir.length() > R - 12.0
		var pt := c + dir.normalized() * (R - 12.0) if edge else rel
		draw_dashed_line(c, pt, Color(t.color, 0.8), 2.0, 6.0)
		draw_circle(pt, 11.0 if not big else 15.0, Color.WHITE)
		draw_circle(pt, 8.0 if not big else 12.0, t.color)
		if big:
			draw_string(f, pt + Vector2(-26, -20), t.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	# pemain (panah arah motor)
	var hd: float = world.visual.rotation.y
	var hv := Vector2(sin(hd), cos(hd))
	var hm := Vector2(hv.x * cos(yaw) - hv.y * sin(yaw), hv.x * sin(yaw) + hv.y * cos(yaw)).normalized()
	var perp := Vector2(-hm.y, hm.x)
	var s := 9.0 if not big else 13.0
	draw_colored_polygon(PackedVector2Array([c + hm * s * 1.3, c - hm * s + perp * s * 0.8, c - hm * s * 0.4, c - hm * s - perp * s * 0.8]), Color("00d68f"))
	# cincin + utara
	draw_arc(c, R, 0, TAU, 72, Color(1, 1, 1, 0.3), 3.0)
	var nd := Vector2(-sin(yaw) * 0.0 + (0.0 * cos(yaw) - (-1.0) * sin(yaw)), 0.0 * sin(yaw) + (-1.0) * cos(yaw))
	var np := c + nd.normalized() * (R - 11.0)
	draw_circle(np, 9.0, Color(0.9, 0.2, 0.25))
	draw_string(f, np + Vector2(-4.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
