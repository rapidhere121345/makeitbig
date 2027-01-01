extends Button
## The small spark chart marks a real control. The plot borrows the art well
## without displacing the item, the comparison button or the totals above it.
const Border := preload("res://src/presentation/result/result_engraving.gd")
const Notes := preload("res://src/presentation/arrow_notes.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Light := preload("res://src/presentation/side_combat/gleam.gd")
const INK := Color("0e1826")
const JADE := Color("82f3da")
const GOLD := Color("ffce77")
const PALE := Color("fff2d6")
const PAD := 16.
var summary := Label.new()
var _chart: Control
var _shot := {}
var _cursor := 0
var _preview := false
var _path: PackedStringArray
var _title := ""


func _init() -> void:
	name = "InspectBestShot"
	custom_minimum_size = Vector2(0,32)
	size_flags_horizontal = SIZE_EXPAND_FILL
	toggle_mode = true
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for style in ["normal","hover","hover_pressed","pressed","focus"]:
		add_theme_stylebox_override(style,StyleBoxEmpty.new())
	summary.name = "BestShotLine"
	summary.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	summary.mouse_filter = MOUSE_FILTER_IGNORE
	summary.add_theme_font_override("font",Shell.data_font())
	summary.add_theme_font_size_override("font_size",18)
	summary.add_theme_color_override("font_color",PALE)
	summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary.clip_text = true
	add_child(summary)
	summary.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	summary.offset_left = 41
	summary.offset_right = -8
	summary.resized.connect(_fit)
	mouse_entered.connect(_peek.bind(true))
	mouse_exited.connect(_peek.bind(false))
	toggled.connect(_pin)
	hide()


func mount(well: Control) -> void:
	_chart = Control.new()
	_chart.name = "ShotHistory"
	_chart.texture_filter = TEXTURE_FILTER_NEAREST
	_chart.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	well.add_child(_chart)
	_chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chart.draw.connect(_plot)
	_chart.gui_input.connect(_touch)
	var rim := Border.new(Border.Kind.FRAME)
	_chart.add_child(rim)
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chart.hide()


func present(shot: Dictionary, folded: bool) -> void:
	if _shot!=shot:
		close()
		_cursor = maxi(0,shot.get("waves",[]).size()-1)
	_shot = shot
	visible = not folded and not shot.is_empty()
	if shot.is_empty():
		summary.text = ""
		summary.tooltip_text = ""
		accessibility_name = ""
		_path.clear()
		return
	_title = tr("Best shot  ·  %s hits") % Notes.Count.compact(shot.hits)
	_path = Notes.shot_terms(shot)
	var full := _title+"\n"+" → ".join(Notes.shot_terms(shot,true))+"  ·  "+Notes.stop_reason(shot.stop)
	accessibility_name = full
	summary.tooltip_text = full
	_fit()
	_sync()


func _fit() -> void:
	if _path.is_empty():
		return
	var face := Shell.data_font()
	var path := _path.duplicate()
	var line := _title+"      "+" → ".join(path)
	while face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>summary.size.x-3:
		if path.size()<=3:
			line = _title
			break
		Notes.shorten(path)
		line = _title+"      "+" → ".join(path)
	summary.text = line


func close() -> bool:
	var pinned := button_pressed
	set_pressed_no_signal(false)
	_preview = false
	_sync()
	return pinned


func _peek(value: bool) -> void:
	_preview = value
	_sync()


func _pin(_value: bool) -> void:
	_preview = false
	_sync()


func _sync() -> void:
	var opened := visible and not _shot.is_empty() and (button_pressed or _preview)
	_chart.visible = opened
	_chart.get_parent().custom_minimum_size.y = 94 if opened else 0
	if opened:
		_chart.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var active := button_pressed or _preview
	if active or has_focus():
		draw_rect(Rect2(Vector2.ZERO,size),Color("29545288"))
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO,size),GOLD,false,2)
	for i in 4:
		var h: int = [5,11,8,18][i]
		var corner := Vector2(6+i*6,24-h)
		draw_rect(Rect2(corner,Vector2(4,h)),Color("c17b32") if i==3 else Color("438783"))
		draw_rect(Rect2(corner,Vector2(4,3)),GOLD if i==3 else JADE)
	draw_rect(Rect2(4,25,26,1),Color("96643f"))


func _gui_input(event: InputEvent) -> void:
	if not button_pressed or not event is InputEventKey or not event.pressed:
		return
	var n: int = _shot.waves.size()
	match event.keycode:
		KEY_HOME: _cursor = 0
		KEY_END: _cursor = n-1
		KEY_LEFT: _cursor = maxi(0,_cursor-1)
		KEY_RIGHT: _cursor = mini(n-1,_cursor+1)
		_: return
	_chart.queue_redraw()
	accept_event()


func _touch(event: InputEvent) -> void:
	if _shot.is_empty() or not (event is InputEventMouseMotion or event is InputEventMouseButton):
		return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:
		return
	var count: int = _shot.waves.size()
	var gap: int = int(_shot.length>count)
	var pos := clampf((event.position.x-PAD)/maxf(1,_chart.size.x-2*PAD),0,1)
	var at := mini(count+gap-1,floori(pos*(count+gap)))
	if gap!=0 and at==2:
		return
	_cursor = at-gap if at>2 else at
	_chart.queue_redraw()


func _plot() -> void:
	if _shot.is_empty():
		return
	var width := _chart.size.x
	var height := _chart.size.y
	var waves: Array = _shot.waves
	var n := waves.size()
	var omitted := int(_shot.length)-n
	var slots := n+int(omitted>0)
	var step := (width-PAD*2)/slots
	var at := _cursor+1+(omitted if _cursor>=2 else 0)
	var exact := Notes.Count.grouped(str(int(waves[_cursor])))
	var value := tr("1 hit") if int(waves[_cursor])==1 else tr("%s hits")%exact
	var caption := (tr("Group %d/%d")%[at,_shot.length])+"  ·  "+value
	var reason := Notes.stop_reason(_shot.stop) if _cursor==n-1 else _subtotal()
	_chart.accessibility_name = caption if reason.is_empty() else caption+"  ·  "+reason
	var space := width-PAD*2-10
	if _width(caption)+_width(reason)>space:
		caption = "%d/%d  ·  %s"%[at,_shot.length,value]
	var wrap := _width(caption)+_width(reason)>space
	var base := height-(56 if wrap else 35)
	var ceiling := maxf(1,base-35)
	var peak := float(waves.max())
	_chart.draw_rect(Rect2(Vector2.ZERO,_chart.size),INK)
	Light.draw(_chart,Light.LAMP,_chart.size/2,width*1.12,height*1.6,Color("1c4b51aa"))
	for ratio in [0.5,1.]:
		var y := roundf(base-ceiling*float(ratio))
		for x in range(int(PAD),int(width-PAD),8):
			_chart.draw_rect(Rect2(x,y,3,1),Color("50687866"))
	_chart.draw_rect(Rect2(PAD,base,width-2*PAD,2),Color("816043"))
	if step<31:
		_sample_labels(waves,step,omitted>0,base,ceiling,peak)
	for i in n:
		var x := roundf(PAD+step*(i+0.5+int(i>=2 and omitted>0)))
		var h := maxf(3,roundf(ceiling*waves[i]/peak))
		var w := clampf(floorf(step*0.47),4,24)
		var p := Vector2(x-floorf(w/2),base-h)
		var selected := i==_cursor
		var tint := GOLD if selected else JADE
		if selected:
			Light.draw(_chart,Light.LAMP,Vector2(x,base-h/2),minf(step*2,104),h*2+30,Color(tint,0.24))
		_chart.draw_rect(Rect2(p,Vector2(w,h)),Color("ad672e") if selected else Color("247477"))
		_chart.draw_rect(Rect2(p,Vector2(2,h)),Color(tint,.58))
		_chart.draw_rect(Rect2(p,Vector2(w,3)),tint)
		if step<31:
			continue
		var amount := Notes.Count.compact(waves[i])
		var span := _width(amount)
		if span<=step-2:
			_text(amount,Vector2(x-span/2,p.y-6),PALE if not selected else GOLD)
	if omitted>0:
		_text("…",Vector2(PAD+2.5*step-_width("…")/2,base-5),GOLD)
	_text(caption,Vector2(PAD,base+23),GOLD)
	if not reason.is_empty():
		_text(reason,Vector2(width-PAD-_width(reason),height-12),Color("d2e0eb"))


# Dense plots get one line of widely spaced landmarks. Always reserve
# the endpoints before labelling the middle. Every bar remains selectable.
func _sample_labels(waves: Array, step: float, gap: bool, base: float, ceiling: float, peak: float) -> void:
	var occupied: Array[Rect2] = []
	for mark in [4,0,2,1,3]:
		var index := roundi((waves.size()-1)*mark/4.)
		var x := roundf(PAD+step*(index+.5+int(index>=2 and gap)))
		var label := Notes.Count.compact(waves[index])
		var span := _width(label)
		var start := clampf(roundf(x-span/2),PAD,_chart.size.x-PAD-span)
		var area := Rect2(start-6,4,span+12,26)
		if occupied.any(func(other: Rect2) -> bool: return area.intersects(other)):
			continue
		occupied.append(area)
		var y := base-maxf(3,roundf(ceiling*waves[index]/peak))
		_chart.draw_rect(Rect2(x,28,1,maxf(2,y-31)),Color("879db890"))
		_text(label,Vector2(start,23),GOLD if index==_cursor else PALE)


func _subtotal() -> String:
	var total := 0
	# The first two entries and the uninterrupted tail are retained. If
	# numbers between them were omitted, count backwards from the total.
	if _cursor<2 or _shot.length==_shot.waves.size():
		for i in _cursor+1:
			total += mini(int(_shot.waves[i]),Notes.Record.MAX_HITS-total)
	elif _shot.hits>=Notes.Record.MAX_HITS:
		return ""
	else:
		total = int(_shot.hits)
		for i in range(_cursor+1,_shot.waves.size()):
			total -= int(_shot.waves[i])
	return tr("Total so far  %s") % Notes.Count.compact(total)


func _width(value: String) -> float:
	return Shell.data_font().get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x


func _text(value: String, p: Vector2, hue: Color) -> void:
	_chart.draw_string(Shell.data_font(),p.round(),value,HORIZONTAL_ALIGNMENT_LEFT,-1,18,hue)
