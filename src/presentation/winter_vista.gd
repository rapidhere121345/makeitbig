extends Control
## The view from the far bank. The painting stays still. Only flakes, the
## beacon, lamps and their reflections move, in coordinates of the original.
const Art := preload("res://src/presentation/art/art_sets.gd")
const Loader := preload("res://src/content/art/texture_loader.gd")
const PLATE := Art.NORTHSTAR_V01 + "/hearthside.png"
const NATIVE := Vector2i(1672, 941)
const WINDOWS := [Vector2(768, 593), Vector2(848, 594), Vector2(940, 618),
	Vector2(1038, 647), Vector2(913, 680), Vector2(798, 683)]
const RISE := [Vector2(795, 520), Vector2(1116, 532)]
const LANTERNS := [Vector2(855,676),Vector2(1098,641),Vector2(895,656),Vector2(750,682),Vector2(1161,642),Vector2(988,620),Vector2(812,680),Vector2(1030,627)]
const TRAIL := [Vector2(972, 528), Vector2(999, 486), Vector2(938, 441),
	Vector2(1004, 428), Vector2(1072, 406), Vector2(1097, 382)]
const SKY := [Vector2(620, 24), Vector2(783, 116), Vector2(992, 72),
	Vector2(1205, 13), Vector2(1364, 78), Vector2(1265, 204)]
var plate: Texture2D
var warmth := 0
var _seconds := 0.0
var _frame := -1


func load_default_assets() -> bool:
	plate = Loader.load_sized(PLATE, NATIVE, true)
	set_process(plate != null)
	queue_redraw()
	return plate != null


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	_seconds += delta
	var step := floori(_seconds * 20)
	if step != _frame and is_visible_in_tree():
		_frame = step
		queue_redraw()


func _draw() -> void:
	if plate == null:
		return
	draw_texture_rect(plate, Rect2(Vector2.ZERO, size), false)
	draw_set_transform(Vector2.ZERO, 0, size / Vector2(NATIVE))
	# Points of light trace the one path from home to the tower.
	var t := _frame / 20.0
	_draft(t)
	_glow(Vector2(1117, 268), 22+warmth*5, 0.58+0.08*warmth+0.23*sin(1.6*t))
	for i in 2*warmth:
		var flame := .9+.11*sin(5.1*t+i)-.08*cos(8.3*t+i*.5)
		_glow(LANTERNS[i],47,flame)
	for i in WINDOWS.size():
		_glow(WINDOWS[i], 30, 0.54 + 0.15 * sin(3.7 * t + i) + 0.1 * cos(5.2 * t - i))
	for i in TRAIL.size():
		_glow(TRAIL[i], 14, 0.45 + 0.39 * sin(t * 1.6 - i * 0.87))
	for i in SKY.size():
		var light := pow(maxf(0, cos(t * 1.84 + i * 15.2)), 16)
		if light > 0.02:
			_star(SKY[i], light)
	for i in 12:
		var p := Vector2(975 - i * 6 + 8 * sin(t + i), 751 + i * 4).round()
		var w := 10 + roundf(7 * sin(t * 2.1 + 14.6 * i))
		draw_rect(Rect2(p, Vector2(w, 2)), Color(1, 0.76, 0.35, 0.11 + 0.12 * w / 18))
	_snow(t)


func _draft(t: float) -> void:
	# Follow the pale chimney trails painted into the winter sky.
	for i in RISE.size():
		for n in 12:
			var u := fposmod(t*.28+i*.47+n/12.,1.)
			var drift := 65*u*u+4*sin(9*u+1.2*t+i)
			var p: Vector2 = RISE[i]+Vector2(drift,-u*(60 if i==0 else 78))
			var w := 4+2*roundi(12*u)
			var ink := Color(.62,.78,1.,sin(PI*u)*(.068+warmth*.024))
			draw_rect(Rect2((p-Vector2(w/2,3)).round(),Vector2(w,6)),ink)
			draw_rect(Rect2(p.round(),Vector2(w*.5,4)),ink)


func _snow(t: float) -> void:
	# Long incommensurate drifts with depth, no random stream or animation atlas.
	for i in 120:
		var distance := float(i % 5) / 4.0
		var speed := 27 + 57 * distance
		var age := fposmod(73.131 * i + t * speed, NATIVE.y + 24)
		var x := fposmod(283.8 * i + age * 0.36 + sin(i + t * 1.7) * 13, NATIVE.x)
		var p := Vector2(x, age - 12).round()
		var alpha := (0.26 + 0.51 * distance) * smoothstep(365, 740, x)
		var ink := Color(0.83, 0.94, 1.0, alpha * (0.7 + 0.3 * sin(t * 2 + i)))
		draw_rect(Rect2(p, Vector2.ONE * (2 if distance < 0.8 else 4)), ink)
		if i % 15 == 14:
			_star(p + Vector2(2, 2), ink.a * 0.54)
	for i in 14:
		var age := fposmod(i * 0.31 + t * 0.26, 1.0)
		var p := Vector2(1340 + (i * 89) % 230, 462 + (i * 47) % 230)
		p += Vector2(age * 118, -age * 108 + sin(i + age * 8) * 9)
		draw_rect(Rect2(p.round(), Vector2(4, 3)), Color(1, 0.79, 0.35, 0.8 * sin(age * PI)))


func _glow(p: Vector2, radius: float, power: float) -> void:
	for n in [1.0, 0.64, 0.34]:
		draw_circle(p, floorf(radius * n), Color(1, 0.64, 0.14, power * 0.088))
	draw_rect(Rect2(p - Vector2(2, 3), Vector2(4, 6)), Color(1, 0.91, 0.54, power))


func _star(p: Vector2, light: float) -> void:
	var r := roundf(3 + 5 * light)
	var ice := Color(0.83, 0.95, 1, light * 0.72)
	draw_rect(Rect2(p - Vector2(1, r), Vector2(2, r * 2)), ice)
	draw_rect(Rect2(p - Vector2(r, 1), Vector2(r * 2, 2)), ice)
