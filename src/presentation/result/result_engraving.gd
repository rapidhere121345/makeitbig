extends PanelContainer
## Brass bindings, an inset item mount and the workshop's hammered-metal grain.
## Painted behind the existing controls so decoration never takes mouse focus.
const Shell := preload("res://src/presentation/shell_theme.gd")
const INK := Color("070b0e")
const BRONZE := Color("815331")
const GOLD := Color("d59a52")
const GLINT := Color("ffe3a1")
const TURQUOISE := Color("5bdbce")

enum Kind { REWARDS, REPORT, ITEM, MOUNT, METRIC, FRAME }
var kind: Kind
var grain: Texture2D
var crest: Texture2D


func _init(surface: Kind, padding := Vector4.ZERO) -> void:
	kind = surface
	mouse_filter = MOUSE_FILTER_IGNORE
	var box := StyleBoxEmpty.new()
	box.content_margin_left = padding.x
	box.content_margin_top = padding.y
	box.content_margin_right = padding.z
	box.content_margin_bottom = padding.w
	add_theme_stylebox_override("panel", box)
	if kind in [Kind.ITEM, Kind.REWARDS, Kind.REPORT]:
		grain = Shell.crafted_texture("action")
		crest = Shell.crafted_texture("crest")


# Keep the shell's normal panel padding and input behaviour across screens.
static func folio(warm := false) -> PanelContainer:
	var panel := new(Kind.REWARDS if warm else Kind.REPORT, Vector4(16,12,16,12))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	return panel


func _draw() -> void:
	if size.x < 1 or size.y < 1:
		return
	if kind == Kind.MOUNT:
		_mount()
		return
	if kind == Kind.METRIC:
		draw_line(Vector2(4, size.y), size - Vector2(4, 0), Color("89653d8c"))
		_gem(Vector2(5, size.y), 3, GOLD)
		return
	var area := Rect2(Vector2.ZERO, size)
	if kind != Kind.FRAME:
		_metal(area)
	draw_rect(area.grow(-0.5), INK, false, 1)
	draw_rect(area.grow(-1.5), GOLD if kind == Kind.ITEM else BRONZE, false, 1)
	draw_rect(area.grow(-4.5), Color("c8a56e63"), false, 1)
	for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		draw_set_transform(corner * size, 0, Vector2.ONE - corner * 2)
		_binding(kind == Kind.REPORT or kind == Kind.REWARDS)
	draw_set_transform(Vector2.ZERO)


func _metal(area: Rect2) -> void:
	var item := kind == Kind.ITEM
	var warm := kind == Kind.REWARDS
	draw_rect(area, Color("14292e") if item else Color("191610") if warm else Color("0f171b"))
	# Repeat a strip cut inside the engraved button rim at its authored density.
	for y in range(0, int(size.y), 32):
		for x in range(0, int(size.x), 352):
			var span := Vector2(minf(352, size.x - x), minf(32, size.y - y))
			draw_texture_rect_region(grain, Rect2(Vector2(x, y), span),
				Rect2(Vector2(70, 12), span), Color(0.95, 0.94, 0.9, 0.36))
	var glow := Color("bc752527") if warm else Color("309ba639") if item else Color("4d91af26")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([glow, Color("00000020"), Color("020911aa"), Color("03060664")]))
	if item:
		var extent := minf(size.y - 12, 196)
		draw_texture_rect(crest, Rect2(size.x - extent - 12, (size.y - extent) * 0.5,
			extent, extent), false, Color(0.82, 1.0, 1.0, 0.20))


func _binding(large: bool) -> void:
	# A folded corner clasp. The short return and long arm meet at a cabochon.
	var arm := 76.0 if large else 36.0
	var bend := 24.0 if large else 14.0
	var seam := PackedVector2Array([Vector2(arm, 2), Vector2(bend + 8, 2), Vector2(bend, 8),
		Vector2(8, 8), Vector2(8, bend), Vector2(2, bend + 8), Vector2(2, arm)])
	draw_polyline(seam, INK, 4, true)
	draw_polyline(seam, GOLD, 1.6, true)
	draw_line(Vector2(1, bend), Vector2(bend, 1), BRONZE, 3, true)
	draw_line(Vector2(2, bend), Vector2(bend, 2), GLINT, 1, true)
	_gem(Vector2(arm, 2), 2, GLINT)
	if large:
		draw_polyline(PackedVector2Array([Vector2(20, 8), Vector2(32, 14), Vector2(52, 5),
			Vector2(39, 6), Vector2(32, 14)]), GOLD, 1, true)
		_gem(Vector2(32, 11), 4, GOLD)
		_gem(Vector2(11, 11), 8, TURQUOISE)
	else:
		_gem(Vector2(7, 7), 5, GOLD)


func _gem(center: Vector2, radius: float, color: Color) -> void:
	var a := Vector2(radius, 0)
	var b := Vector2(0, radius)
	var cut := PackedVector2Array([center - a, center - b, center + a, center + b, center - a])
	draw_polyline(cut, INK, 3, true)
	draw_polygon(cut.slice(0, 4), PackedColorArray([color, GLINT, color.darkened(0.5), color]))
	draw_polyline(cut, BRONZE, 1, true)


func _mount() -> void:
	var center := (size * 0.5).round()
	var radius := minf(center.x, center.y) - 11
	draw_circle(center, radius + 4, Color("090e14"), true, -1, true)
	for i in 18:
		draw_circle(center, radius * (1.0 - i / 20.0), Color("bc76290f"))
	for r in [radius - 6, radius, radius + 3]:
		draw_arc(center, r, 0, TAU, 100, GOLD if r == radius else BRONZE, 1.2, true)
	for i in 48:
		var axis := Vector2.from_angle(i * TAU / 48)
		draw_line(center + axis * (radius - 5), center + axis * (radius - 1), GOLD if i % 3 == 0 else BRONZE, 1, true)
		if i % 6 == 0:
			_gem(center + axis * radius, 7 if i % 12 == 0 else 4, TURQUOISE if i % 12 == 0 else GOLD)
