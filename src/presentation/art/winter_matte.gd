extends Control
## Static, non-interactive prints beyond the playable area. Keeping the four
## compositions in one atlas avoids stretching a scene across a narrow edge.

const ART := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/engraved_margins.png")
const SIDE := Vector2(320, 360)
const BAND := Vector2(640, 104)
const SEAL := Vector2(640, 40)
const TINT := Color(0.80, 0.83, 0.86, 1.0)
const EDGE := Color("080e17")
const BRASS := Color("846542")

var _field := Rect2()


func _init() -> void:
	name = "WinterMatte"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func frame(rect: Rect2) -> void:
	if _field != rect:
		_field = rect
		queue_redraw()


func _draw() -> void:
	if not _field.has_area():
		return
	# Leave rounding slivers and tiny margins as plain ink.
	var px := maxf(1.0, roundf(_field.size.y / 720.0))
	if _field.position.x >= 12 * px:
		_print(Rect2(0, 0, _field.position.x, size.y), Vector2.ZERO, SIDE)
		_print(Rect2(_field.end.x, 0, size.x - _field.end.x, size.y), Vector2(SIDE.x, 0), SIDE)
		for x in [_field.position.x - 3 * px, _field.end.x]:
			draw_rect(Rect2(x, 0, 3 * px, size.y), EDGE)
			draw_rect(Rect2(x + px, 0, px, size.y), BRASS)
	elif _field.position.y >= 12 * px:
		var top := Rect2(0, 0, size.x, _field.position.y)
		if top.size.y * SEAL.x <= top.size.x * SEAL.y:
			_print(top, Vector2(0, SIDE.y + BAND.y * 2), SEAL)
		else:
			_print(top, Vector2(0, SIDE.y), BAND)
		_print(Rect2(0, _field.end.y, size.x, size.y - _field.end.y), Vector2(0, SIDE.y + BAND.y), BAND)
		for y in [_field.position.y - 3 * px, _field.end.y]:
			draw_rect(Rect2(0, y, size.x, 3 * px), EDGE)
			draw_rect(Rect2(0, y + px, size.x, px), BRASS)


func _print(target: Rect2, origin: Vector2, native: Vector2) -> void:
	if not target.has_area():
		return
	var zoom := maxf(target.size.x / native.x, target.size.y / native.y)
	var crop := (target.size / zoom).round().clamp(Vector2.ONE, native)
	var source := Rect2(origin + ((native - crop) * 0.5).floor(), crop)
	draw_texture_rect_region(ART, target, source, TINT)
