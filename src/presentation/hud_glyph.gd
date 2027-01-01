extends Button
## Borderless controls shared by the street and combat stage. The hit target is
## deliberately larger than the drawing. Tooltips and access names stay textual.
const Pixels := preload("res://src/presentation/hud_pixel_art.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const INK := Color("081321")
const IVORY := Color("fff0d2")
const AMBER := Color("ffce79")

var symbol: String
var active := false
var locked := false
var notified := false
var street_sign := false
var caption := ""


func _init(kind: String = "", id: String = "") -> void:
	symbol = kind
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	name = id
	custom_minimum_size = Vector2(48, 48)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clear_chrome(self)
	for event in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)
	mouse_entered.connect(_redraw_focus)
	mouse_exited.connect(_redraw_focus)


func _redraw_focus() -> void:
	var other := get_viewport().gui_get_focus_owner()
	if other!=null and other!=self:
		other.queue_redraw()


func _get_tooltip(_point: Vector2) -> String:
	# The full caption is painted next to the symbol. Do not cover it
	# with a second label from the OS-positioned tooltip.
	return tooltip_text if symbol.is_empty() else ""


static func clear_chrome(button: Button) -> void:
	for state in ["normal", "pressed", "hover", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())


static func shade(parent: Control, depth: float) -> void:
	var wash := TextureRect.new()
	wash.name = "SkyShade"
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := GradientTexture2D.new()
	gradient.width = 1
	gradient.height = 128
	gradient.fill_to = Vector2.DOWN
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("050c18e8"), Color("050c1800")])
	wash.texture = gradient
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(wash)
	parent.move_child(wash, 0)
	wash.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	wash.offset_bottom = depth


func describe(label: String, detail := "", alert := false) -> void:
	caption = label
	tooltip_text = detail if detail != "" else label
	notified = alert
	_refresh_caption()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not caption.is_empty():
		_refresh_caption()


func _refresh_caption() -> void:
	accessibility_name = tr(caption)
	accessibility_description = tr(tooltip_text)
	queue_redraw()


func _draw() -> void:
	if symbol.is_empty():
		return
	var hover := is_hovered() or has_focus()
	var center := (size * 0.5).round()
	var selected := active or hover
	var horizontal := symbol == "left" or symbol == "right"
	var icon: Texture2D = Enamel.get_icon(symbol)
	var extent := Vector2(40,40)
	if icon == null:
		icon = Pixels.texture(symbol)
		extent = icon.get_size()*2
	elif symbol in ["settings","pause","report"]:
		extent = Vector2(36,36)
	if selected:
		_mount(center)
		for side in [-1,1]:
			_stone(center+Vector2(side*23,0),5,AMBER)
	var tint := Color("9facbe") if locked else Color.WHITE
	if selected:
		tint = Color(1.12,1.12,1.05)
	elif street_sign:
		extent = Vector2(32,32)
		if symbol == "talk":
			extent = Vector2(26,20) if notified else Vector2(22,16)
			tint = Color("ffea9c") if notified else Color("b9e0f5cb")
	elif horizontal:
		tint = Color("ffd692")
	if is_pressed():
		center.y += 2
	draw_texture_rect(icon,Rect2(center-extent*0.5,extent),false,tint)
	if street_sign and selected:
		for y in 5:
			var edge := Vector2(6-y,0)
			var top := center+Vector2(0,25+y)
			draw_line(top-edge,top+edge,INK,4)
		for y in 5:
			draw_rect(Rect2(center+Vector2(y-5,25+y),Vector2(10-2*y,1)),AMBER)
	if locked:
		var latch := center+Vector2(15,-12)
		draw_rect(Rect2(latch-Vector2(8,3),Vector2(16,12)),INK)
		draw_arc(latch+Vector2.UP,4,PI,TAU,8,INK,8)
		draw_arc(latch+Vector2.UP,4,PI,TAU,8,IVORY,2)
		draw_rect(Rect2(latch-Vector2(6,1),Vector2(12,8)),IVORY)
		draw_rect(Rect2(latch-Vector2(1,0),Vector2(2,5)),INK)
	elif notified and symbol!="talk":
		_stone(center+Vector2(16,-14),8,Color("f88949"))
	if hover and not caption.is_empty() and (not active or is_hovered()):
		var over := get_viewport().gui_get_hovered_control()
		if is_hovered() or over==null or over==self or over.get_script()!=get_script():
			_caption(center)


func _caption(center: Vector2) -> void:
	var lines := tr(tooltip_text).split("\n",false,1)
	if lines.is_empty():
		return
	var font := Shell.data_font()
	var base := size.y+20 if position.y<100 else -10.0
	if position.y>=100 and lines.size()>1:
		base-=24
	var limit := get_parent_control().size.x
	var top := position.y<100
	for i in lines.size():
		var points := 19 if i==0 else 18
		var w := font.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		var x := clampf(center.x-w*.5,8-position.x,limit-position.x-w-8)
		var at := Vector2(x,base+24*i).round()
		var tint := IVORY if i==0 else AMBER
		draw_string_outline(font,at,lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,points,6 if top else 5,INK)
		draw_string(font,at,lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,points,tint)


func _mount(at: Vector2) -> void:
	var corners := [Vector2(-11,-22), Vector2(11,-22), Vector2(22,-11), Vector2(22,11),
		Vector2(11,22), Vector2(-11,22), Vector2(-22,11), Vector2(-22,-11), Vector2(-11,-22)]
	var rim := PackedVector2Array()
	for p: Vector2 in corners:
		rim.append(p+at)
	draw_colored_polygon(rim.slice(0,8),Color("071425ef"))
	draw_polyline(rim,INK,5)
	draw_polyline(rim,Color("aa6b37"),3)
	draw_polyline(rim,AMBER,1)
	draw_line(at+Vector2(-10,-22),at+Vector2(10,-22),IVORY,2)


func _stone(p: Vector2, r: float, shade: Color) -> void:
	var h := Vector2(r,0)
	var v := Vector2(0,r)
	var path := PackedVector2Array([p-h,p-v,p+h,p+v,p-h])
	draw_polyline(path,INK,3)
	draw_polygon(path.slice(0,4),PackedColorArray([shade,IVORY,shade,shade.darkened(0.5)]))
	draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),IVORY)
