extends Control
## There is one hook for each possible story beat. A missing optional entry
## leaves a dark lamp in place without revealing its name or shifting the rest.
signal open_entry(entry: Dictionary)

const SHEET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const LAMPS := preload(SHEET+"/lanterns.png")
const SKY := preload(SHEET+"/skyline.png")
const STAGES := preload("res://src/presentation/art/chronicle_art.gd").CHAPTER
const BONE := Color("fff2ca")
const JADE := Color("84dfcf")

var _lit := {}
var _caption := Label.new()
var _pointer := -1
var _keyboard := -1
var _glow := GradientTexture2D.new()
var _shade := GradientTexture2D.new()


func show_lights(entries: Array) -> void:
	name = "JournalLights"
	size_flags_vertical = SIZE_EXPAND_FILL
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	_glow.gradient = Gradient.new()
	_glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.26),Color(1,1,1,0)])
	_glow.gradient.offsets = PackedFloat32Array([0,0.38,1])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5,0.5)
	_glow.fill_to = Vector2(1,0.5)
	_glow.width = 40
	_glow.height = 40
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = PackedColorArray([Color("12191ffc"),Color("0b1320b0"),Color("06132a55"),Color("07122230")])
	_shade.gradient.offsets = PackedFloat32Array([0,0.15,0.62,1])
	_shade.fill_to = Vector2.DOWN
	_shade.width = 2
	_shade.height = 128
	_caption.name = "LanternTitle"
	_caption.mouse_filter = MOUSE_FILTER_IGNORE
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size",18)
	_caption.add_theme_color_override("font_outline_color",Color("040c1d"))
	_caption.add_theme_constant_override("outline_size",5)
	add_child(_caption)
	for entry: Dictionary in entries:
		var slot := int(entry.stage)
		if slot<0 or slot>=STAGES.size() or _lit.has(slot):
			continue
		var lamp := Button.new()
		lamp.name = "JournalLamp_"+str(slot)
		lamp.focus_mode = FOCUS_ALL
		lamp.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed","hover_pressed","focus"]:
			lamp.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		lamp.accessibility_name = _name_of(entry)
		lamp.accessibility_description = tr("Open entry")
		lamp.mouse_entered.connect(_highlight.bind(slot,true))
		lamp.mouse_exited.connect(_highlight.bind(-1,true))
		lamp.focus_entered.connect(_highlight.bind(slot,false))
		lamp.focus_exited.connect(_highlight.bind(-1,false))
		lamp.pressed.connect(open_entry.emit.bind(entry))
		add_child(lamp)
		_lit[slot] = {"entry":entry,"lamp":lamp}
	resized.connect(_layout)
	_layout()
	_highlight(-1,false)


func _name_of(entry: Dictionary) -> String:
	return tr(entry.title)+"   ·   "+tr("Read" if entry.is_read else "Unread")


func _highlight(slot: int, pointer: bool) -> void:
	if pointer:
		_pointer = slot
	else:
		_keyboard = slot
		if slot>=0:
			_pointer = -1
	var active := _pointer if _pointer>=0 else _keyboard
	var title := tr("Select a lit lantern to open its page")
	var ink := Color("d4dbdf")
	if _lit.has(active):
		var entry: Dictionary = _lit[active].entry
		title = _name_of(entry)
		ink = JADE if entry.is_read else BONE
	_caption.text = title if _lit.has(active) else "%s    ·    %d / %d" % [title,_lit.size(),STAGES.size()]
	_caption.add_theme_color_override("font_color",ink)
	queue_redraw()


func _unit() -> int:
	return 3 if size.y>=164 else 2


func _cord(u: float) -> Vector2:
	var slack := clampf((size.y-84)*0.36,4,28)
	return Vector2(roundf(size.x*u),roundf(size.y*0.08+21+slack*4*u*(1-u)))


func _center(slot: int) -> Vector2:
	return _cord((slot+0.5)/STAGES.size())+Vector2(0,13*_unit())


func _layout() -> void:
	_caption.size = Vector2(size.x,28)
	for slot in _lit:
		var lamp: Button = _lit[slot].lamp
		lamp.size = Vector2(26,30)*_unit()
		lamp.position = _center(slot)-lamp.size*0.5
	queue_redraw()


func _draw() -> void:
	if size.x<1 or size.y<1: return
	var sky := SKY.get_size()
	var span := size/maxf(size.x/sky.x,size.y/sky.y)
	var area := Rect2(Vector2.ZERO,size)
	draw_texture_rect_region(SKY,area,Rect2((sky-span)*Vector2(0.5,0.77 if size.y<185 else 1.0),span))
	draw_texture_rect(_shade,area,false)
	for i in 40:
		var a := _cord(i/40.0)
		var b := _cord((i+1)/40.0)
		draw_line(a,b,Color("030819"),4)
		draw_line(a,b,Color("94703d"),1)
	for i in STAGES.size():
		var unit := _unit()
		var center := _center(i)
		var lit := _lit.has(i)
		var seen := lit and bool(_lit[i].entry.is_read)
		var active := i==_pointer or i==_keyboard
		if lit:
			var radius := Vector2.ONE*unit*(24 if active else 19)
			var light := Color("46fdd3") if seen else Color("ff9e25")
			draw_texture_rect(_glow,Rect2(center-radius,radius*2),false,light)
		var icon := Rect2(center-Vector2(10,14)*unit,Vector2(20,28)*unit)
		var cell := 2 if seen else 1 if lit else 0
		draw_texture_rect_region(LAMPS,icon,Rect2(cell*20,0,20,28),Color.WHITE if lit else Color("deecff"))
		if lit and not seen:
			# A four-point glint also distinguishes unopened pages without hue.
			var wick := icon.position+Vector2(12,12)*unit
			draw_rect(Rect2(wick-Vector2(1,6),Vector2(2,12)),Color.WHITE)
			draw_rect(Rect2(wick-Vector2(5,1),Vector2(10,2)),Color.WHITE)
		if active:
			for side: int in [-1,1]:
				var star := center+Vector2.RIGHT*side*unit*11
				draw_rect(Rect2(star-Vector2(1,6),Vector2(2,12)),BONE)
				draw_rect(Rect2(star-Vector2(4,1),Vector2(8,2)),BONE)
