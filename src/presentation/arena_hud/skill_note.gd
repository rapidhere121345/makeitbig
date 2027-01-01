extends Control
## The lower right stays free when a pickup arrives on the left. A brief
## hover explains a skill without hiding its key, cooldown or the road.
const Shell := preload("res://src/presentation/shell_theme.gd")
const Ink := Color("070f21")
const Gold := Color("ffda8f")
const Ivory := Color("fff2dc")
const Delay := .26
var _button: Button
var _age := 0.
var _reading := ""
var _title := Label.new()
var _body := Label.new()
var _state := Label.new()


func _init(row: GridContainer) -> void:
	name = "SkillNote"
	mouse_filter = MOUSE_FILTER_IGNORE
	anchor_left = 1.
	anchor_right = 1.
	anchor_top = 1.
	anchor_bottom = 1.
	offset_left = -331
	offset_right = -11
	offset_top = -151
	offset_bottom = -12
	_configure(_title,"SkillNoteTitle",21,Gold)
	_configure(_body,"SkillNoteText",18,Ivory)
	_configure(_state,"SkillNoteState",18,Gold)
	for child: Button in row.get_children():
		child.mouse_entered.connect(_begin.bind(child))
		child.mouse_exited.connect(_end.bind(child))
	hide()


func _ready() -> void:
	set_process(_button!=null)


func _configure(label: Label, id: String, px: int, tone: Color) -> void:
	label.name = id
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size.x = 296
	label.add_theme_font_override("font",Shell.data_font())
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",tone)
	label.add_theme_color_override("font_outline_color",Ink)
	label.add_theme_constant_override("outline_size",3)
	add_child(label)


func _begin(cell: Button) -> void:
	_button = cell
	_age = 0.
	hide()
	set_process(true)


func _end(cell: Button) -> void:
	if cell==_button:
		_button = null
		set_process(false)
		hide()


func _process(delta: float) -> void:
	if not is_instance_valid(_button):
		set_process(false)
		hide()
		return
	if not _button.is_visible_in_tree() or get_viewport().gui_get_hovered_control()!=_button:
		_end(_button)
		return
	_age += minf(delta,.1)
	if _age<Delay or _button.tooltip_text.is_empty():
		return
	if _reading!=_button.tooltip_text:
		_reading = _button.tooltip_text
		_refresh()
	modulate.a = clampf((_age-Delay)*12.,0.,1.)
	show()


func _refresh() -> void:
	var lines := _reading.split("\n",true,2)
	_title.text = lines[0]
	_body.text = lines[1] if lines.size()>1 else ""
	_state.text = lines[2] if lines.size()>2 else ""
	var y := size.y-9
	for label: Label in [_state,_body,_title]:
		label.visible = label.text!=""
		if not label.visible:
			continue
		label.size.y = 0
		y -= ceilf(label.size.y)
		label.position = Vector2(15,y)
		y -= 2
	queue_redraw()


func _draw() -> void:
	var top := _title.position.y-6
	var height := size.y-top
	draw_rect(Rect2(5,top,size.x-5,height),Color(Ink,.89))
	draw_rect(Rect2(3,top,2,height),Color("6a4b2e"))
	draw_rect(Rect2(3,top,2,30),Gold)
	for i in 5:
		var width := 5-i
		draw_rect(Rect2(4-width,top+i,width*2+1,1),Gold)
		draw_rect(Rect2(4-width,top-i,width*2+1,1),Gold)
