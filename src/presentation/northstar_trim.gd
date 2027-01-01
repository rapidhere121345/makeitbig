extends Control
## A bowstring, fletching and a single jewel. Adapt to the available width.
const Art := preload("res://src/presentation/art/art_sets.gd")
const Loader := preload("res://src/content/art/texture_loader.gd")
const SEAL_PATH := Art.NORTHSTAR_V01 + "/seal_128.png"
const IVORY := Color("ffedba")
const BRASS := Color("d6a666")
const SHADE := Color("744627")
const JADE := Color("88eddc")
var seal: Texture2D
var emblem_size := 0


func _init(diameter := 0) -> void:
	emblem_size = diameter
	custom_minimum_size.y = maxi(16, diameter)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	if diameter > 0:
		seal = Loader.load_sized(SEAL_PATH, Vector2i(128, 128), true)
	resized.connect(queue_redraw)


func _draw() -> void:
	var p := (size * 0.5).floor()
	var cut := 12.0
	if seal != null:
		draw_texture_rect(seal, Rect2(p - Vector2.ONE * emblem_size * 0.5,
			Vector2.ONE * emblem_size), false)
		p.y += roundf(emblem_size * 0.05)
		cut += emblem_size * 0.42
	else:
		_jewel(p, 7, JADE)
	for dir in [-1, 1]:
		draw_set_transform(p, 0, Vector2(dir, 1))
		var span := p.x - cut
		if span > 8:
			var x := cut
			var end := p.x - 4
			draw_rect(Rect2(x, 0, end - x, 2), Color(SHADE, 0.8))
			draw_polygon(PackedVector2Array([Vector2(x, -1), Vector2(end, -1),
				Vector2(end, 0), Vector2(x, 0)]),
				PackedColorArray([IVORY, Color(BRASS, 0.4), Color(BRASS, 0.4), IVORY]))
			if span >= 46:
				for i in 3:
					var u := x + i * 9 + 6
					var length := 7 - 2 * i
					draw_line(Vector2(u, 1), Vector2(u + length, 1 + length), BRASS, 2)
					draw_line(Vector2(u, -1), Vector2(u + length, -1 - length), BRASS, 1)
			_jewel(Vector2(end, 0), 3, BRASS)
	draw_set_transform(Vector2.ZERO)


func _jewel(p: Vector2, r: float, face: Color) -> void:
	var h := Vector2(r, 0)
	var v := Vector2(0, r)
	draw_polygon(PackedVector2Array([p - h, p - v, p + h, p + v]),
		PackedColorArray([face, IVORY, face, face.darkened(0.6)]))
	draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), IVORY)
