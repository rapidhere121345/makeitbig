extends Control
## Occupy only the free space between actions and volume. In a short
## window the illustration yields its entire height to those controls.
const PLATE := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/repose.png")
const Glow := preload("res://src/presentation/side_combat/gleam.gd")
var _clock := 0.
var _frame := -1


func _init() -> void:
	name = "RestAtHearthside"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	visibility_changed.connect(_sync)
	set_process(false)


func _sync() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_clock += minf(delta,.12)
	var next := floori(_clock*12)
	if next!=_frame:
		_frame = next
		queue_redraw()


func _draw() -> void:
	var center := (size*.5).floor()
	if size.y<82.:
		if size.y>=20.:
			for direction in [-1,1]:
				var start := center+Vector2(14*direction,0)
				draw_line(start,center+Vector2(84*direction,0),Color("81603c"),1)
			Glow.star(self,center,15,Color("ffda93"))
		return
	var extent := Vector2(size.x,minf(PLATE.get_height(),size.y))
	var rect := Rect2(((size-extent)*.5).floor(),extent)
	var crop := Rect2((PLATE.get_size()-extent)*.5,extent)
	draw_texture_rect_region(PLATE,rect,crop)
	var heat := .68+.10*sin(_clock*7.5)+.06*cos(_clock*4.2)
	var point := center+Vector2(-88,-2)
	Glow.glow(self,point,minf(110.,extent.y),Color(1.,.57,.12,.48*heat))
	Glow.glow(self,point,20.,Color(1.,.92,.6,heat))
	draw_rect(rect.grow(-.5),Color("9a7245a6"),false)
