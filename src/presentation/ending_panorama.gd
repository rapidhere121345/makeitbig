extends TextureRect
## The five beats of the return. Use a single framing transform for the
## painting and foreground particles. Motion is independent of simulation time.
const Art := preload("res://src/presentation/art/art_sets.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const INN := preload("res://art/production/p1/side_world_v01/hearth_hall.png")
const PANELS := ["socket", "astrolabe", "valve", "door", "", "arrival"]
const GOLD := Color("ffd080")
const MINT := Color("a7fff1")
const LIGHT := Color("fff6d7")

enum Scene { SOCKET, BEYOND, VALVE, HALL, SUPPER, ARRIVAL }
var page: int
var t := 0.0
var previous := -1


func _init(index: int) -> void:
	page = index
	name = "EndingScene"
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_COVERED
	texture = INN if page == Scene.SUPPER else load(Art.NORTHSTAR_V01 + "/" + String(PANELS[page]) + ".png")
	set_meta("source_path", texture.resource_path)


## Keep the faces, the crystal and the astronomical instrument inside the
## shot at every reading scale. The margins belong to the book behind it.
func mount(parent: Control) -> void:
	var frame := AspectRatioContainer.new()
	frame.name = "PanoramaFrame"
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.ratio = 2.53
	frame.stretch_mode = AspectRatioContainer.STRETCH_FIT
	frame.size_flags_vertical = SIZE_EXPAND_FILL
	frame.custom_minimum_size.y = 204
	parent.add_child(frame)
	frame.add_child(self)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	var frame := floori(t * 18.0)
	if frame != previous:
		previous = frame
		queue_redraw()


func _draw() -> void:
	if size.x < 8 or size.y < 8:
		return
	var native := texture.get_size()
	var ratio := maxf(size.x / native.x, size.y / native.y)
	var offset := (0.5 * (size - native * ratio)).round()
	draw_set_transform(offset, 0.0, Vector2.ONE * ratio)
	match page:
		Scene.ARRIVAL:
			_arrival()
		Scene.SOCKET:
			Ground.draw_pool(self, Vector2(1337, 427), 190, MINT, 0.19 + 0.08 * sin(t * 2))
			_motes(native, Color("ffab58"), 68)
		Scene.BEYOND:
			_stars()
		Scene.VALVE:
			Ground.draw_pool(self, Vector2(1259, 495), 134, GOLD, 0.18 + 0.08 * sin(t * 5))
			_motes(native, GOLD, 32)
		Scene.HALL:
			Ground.draw_pool(self, Vector2(438, 127), 164, GOLD, 0.14 + 0.07 * sin(t * 3))
			_motes(native, LIGHT, 28)
		Scene.SUPPER:
			_hearth()
	draw_set_transform(Vector2.ZERO)
	_binding()


func _arrival() -> void:
	for i in 65:
		var q := 0.42 + 0.18 * (i % 5)
		var p := Vector2(fposmod(i * 499.0 - t * 22.0 * q + 7 * sin(t + i), texture.get_width()),
			fposmod(i * 191 + t * 68 * q, texture.get_height()))
		draw_rect(Rect2(p.round(), Vector2.ONE * (3 if q < 0.7 else 5)), Color("c7e7ff", 0.47 * q))


func _motes(extent: Vector2, color: Color, count: int) -> void:
	for i in count:
		var phase := fposmod(i * 0.618 + t * (0.031 + 0.006 * (i % 5)), 1.0)
		var x := fposmod(i * 941.3 + sin(t + i) * 8.0 + phase * 28, extent.x)
		var p := Vector2(x, extent.y * (1.0 - phase)).round()
		var brightness := sin(phase * PI) * (0.35 + 0.24 * sin(t * 1.8 + i))
		draw_rect(Rect2(p, Vector2(2, 3) if i % 4 else Vector2(4, 4)), Color(color, brightness))


func _stars() -> void:
	var focus := Vector2(1008, 264)
	var peak := 0.5 + 0.5 * sin(t * 2.0)
	Ground.draw_pool(self, focus, 170, Color("b6baff"), 0.15 + peak * 0.12)
	for i in 82:
		var phase := fposmod(0.017 * i + 0.081 * t, 1.0)
		var a := 2.4 * i + 0.9 * phase
		var r := (1.0 - phase) * (1.0 - phase)
		var pos := (focus + Vector2(640 * cos(a), 300 * sin(a)) * r).round()
		var c := Color(MINT if i % 3 else LIGHT, sin(phase * PI) * 0.72)
		draw_rect(Rect2(pos, Vector2(3, 3)), c)
		if i % 12 == 0:
			draw_rect(Rect2(pos - Vector2(4, 0), Vector2(11, 2)), c)
			draw_rect(Rect2(pos - Vector2(0, 6), Vector2(2, 15)), c)


func _hearth() -> void:
	var flicker := 0.5 + 0.26 * sin(t * 4.2) + 0.18 * sin(t * 8.3)
	Ground.draw_pool(self, Vector2(1006, 365), 156, Color("ffc862"), 0.16 + flicker * 0.12)
	Ground.draw_pool(self, Vector2(245, 434), 210, Color("ff822c"), 0.13 + flicker * 0.10)
	_motes(texture.get_size(), LIGHT, 19)


func _binding() -> void:
	var line := Color("dcac6766") if page >= Scene.VALVE else Color("a1d1eb75")
	draw_rect(Rect2(Vector2.ZERO, size).grow(-1), line, false, 1)
	for x in [1, -1]:
		for y in [1, -1]:
			var p := Vector2(3 if x > 0 else size.x - 3, 3 if y > 0 else size.y - 3)
			for k in 3:
				var v := p + Vector2(x, y) * (3 * k)
				draw_line(v, v + Vector2(x * (38 - 13 * k), 0), GOLD if k == 0 else line, 1)
				draw_line(v, v + Vector2(0, y * (38 - 13 * k)), GOLD if k == 0 else line, 1)
			draw_rect(Rect2(p + Vector2(x, y) * 9 - Vector2(2, 2), Vector2(4, 4)), GOLD)
