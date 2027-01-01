extends Control
## Three gestures on the road. The top line is short enough for the live
## ledger underneath. The gate opens at the belt so the last hit stays clear.
const Shell := preload("res://src/presentation/shell_theme.gd")
const Setting := preload("skill_setting.gd")
const Flight := preload("res://src/presentation/side_combat/flight.gd")
const Meter := preload("engraved_meter.gd")
const Skills := preload("res://src/presentation/combat_skill_icons.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Light := preload("res://src/presentation/side_combat/gleam.gd")
const INK := Color("071020")
const GOLD := Color("ffc86e")
const WHITE := Color("fff6d9")
const DONE := Color("65ffcf")
var exit_button := Button.new()
var _caption := Label.new()
var _step := -1
var _approach := 0
var _keys: Array[String] = []
var _change := 0
var _age := 0
var _flags := 0
var _hits := 0
var _report := false
var _rate := Label.new()
var _chain := Label.new()


func _init() -> void:
	name = "RoadLesson"
	size = Vector2(1280,720)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	theme = Shell.create()
	_caption.name = "Instruction"
	_caption.mouse_filter = MOUSE_FILTER_IGNORE
	_caption.add_theme_font_override("font", Shell.data_font())
	_caption.add_theme_font_size_override("font_size",24)
	_caption.add_theme_color_override("font_color",WHITE)
	_caption.add_theme_color_override("font_outline_color",INK)
	_caption.add_theme_constant_override("outline_size",6)
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_caption)
	_rate.name = "ChainChance"
	_chain.name = "HitsFromOneShot"
	for label in [_rate,_chain]:
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font",Shell.data_font())
		label.add_theme_font_size_override("font_size",21)
		label.add_theme_color_override("font_color",GOLD if label==_rate else DONE)
		label.add_theme_color_override("font_outline_color",INK)
		label.add_theme_constant_override("outline_size",6)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size = Vector2(240,36)
		label.hide()
		add_child(label)
	_rate.position = Vector2(351,82)
	_rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_chain.position = Vector2(689,82)
	exit_button.name = "EnterHearthside"
	exit_button.text = "Enter Hearthside"
	exit_button.icon = Enamel.get_icon("gate")
	exit_button.add_theme_constant_override("icon_max_width",36)
	exit_button.add_theme_constant_override("h_separation",9)
	exit_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	exit_button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	exit_button.position = Vector2(476,538)
	exit_button.size = Vector2(248,58)
	Shell.apply_primary_button(exit_button)
	exit_button.hide()
	add_child(exit_button)


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _step>=0:
		_measure()


func present(walked: bool, dodged: bool, landed: bool, approach: int, tick: int) -> void:
	var next := 0 if not walked else 1 if not dodged else 2 if not landed else 3
	var flags := int(walked)+2*int(dodged)+4*int(landed)
	if next!=_step or approach!=_approach or flags!=_flags:
		_change = tick if _step!=-1 else -40
		_step = next
		_flags = flags
		_approach = approach
		exit_button.visible = _step==3
		_keys.clear()
		match _step:
			0:
				_keys.assign(["A","D"])
				_caption.text = "Walk along the road"
			1:
				_keys.append("Shift")
				_caption.text = "Dodge toward the target" if not landed else "Dodge once"
			2:
				if _approach!=0:
					_keys.append("D" if _approach>0 else "A")
					_caption.text = "Move closer to the target"
				else:
					_keys.append("Space")
					_caption.text = "Shoot the target"
			3:
				_caption.text = "Training complete"
		_measure()
	var age := clampi(tick-_change,0,15)
	if age!=_age:
		_age = age
		queue_redraw()


func report_changed(shown: bool) -> void:
	_report = shown
	_reveal()


## A second direct shot is not a chain. This count comes from the same
## per-release record that follows the Ranger on later expeditions.
func chain(hits: int, chance: float) -> void:
	if hits<=1 or _step!=3 or _hits==hits:
		return
	_hits = hits
	_rate.text = "%s%% Chain Chance" % String.num(100.0*chance,2).trim_suffix(".0")
	_chain.text = "One shot  →  %d hits" % hits
	_reveal()


func _reveal() -> void:
	_rate.visible = not _report and _hits>=2
	_chain.visible = _rate.visible
	queue_redraw()


## Pause reads the same instruction and direction as the live drill.
func current_lesson() -> Dictionary:
	return {"step":_step,"approach":_approach,"caption":_caption.text,"keys":_keys.duplicate()}


func _measure() -> void:
	var w := ceili(Shell.data_font().get_string_size(tr(_caption.text),HORIZONTAL_ALIGNMENT_LEFT,-1,24).x)+4
	var first := _left(w)
	_caption.position = Vector2(first+51+_key_space(),9)
	_caption.size = Vector2(w,46)
	queue_redraw()


func _key_space() -> int:
	var width := 0
	for key in _keys:
		width+=_key_width(key)+7
	return width+4 if width else 0


func _left(w: float) -> int:
	return 640-roundi((51+_key_space()+w)*0.5)


static func _key_width(key: String) -> int:
	return 36 if key.length()==1 else 71


func _key(x: int, y: int, key: String) -> void:
	var width := _key_width(key)
	draw_texture_rect(Setting.KEY,Rect2(x,y-16,width,33),false)
	var value := tr("Space") if key=="Space" else key
	var font := Shell.data_font()
	var base := roundf((font.get_ascent(21)-font.get_descent(21))*0.5)
	draw_string(font,Vector2(x,y+base-1),value,HORIZONTAL_ALIGNMENT_CENTER,width,21,WHITE)


func _draw() -> void:
	if _step<0:
		return
	var first := _left(_caption.size.x)
	var now := DONE if _step==3 else GOLD
	var center := Vector2(first+20,32)
	Light.draw(self,Light.LAMP,Vector2(640,32),582,122,Color(INK,0.64))
	Light.glow(self,center,82,Color(now,0.36))
	if _step in [1,2]:
		draw_texture_rect(Setting.BRIGHT,Rect2(center-Vector2(21,21),Vector2(42,42)),false)
		draw_texture(Skills.emblem("basic_dodge" if _step==1 else "piercing_arrow",32),center-Vector2(16,16))
	else:
		draw_texture(Enamel.get_icon("star" if _step==3 else "gate"),center-Vector2(20,20))
	var left := first+51
	for key in _keys:
		_key(left,32,key)
		left += _key_width(key)+7
	for hand in [-1,1]:
		var x: float = 640+hand*79
		draw_line(Vector2(x,66),Vector2(640,66),INK,5)
		draw_line(Vector2(x,66),Vector2(640,66),Color("b48751"),2)
		for i in 3:
			var base := Vector2(x+hand*(i*6),66)
			draw_line(base,base+Vector2(hand*5,-5),Color("edbf82"),2)
			draw_line(base,base+Vector2(hand*5,5),Color("926a3e"),2)
	for i in 3:
		var p := Vector2(640+(i-1)*46,66)
		var complete := (_flags & (1<<i))!=0
		var active := _step==i
		Meter.stone(self,p,9 if active else 7,DONE if complete else GOLD if active else INK)
		if complete:
			Light.glow(self,p,25,Color(DONE,0.43))
		if active or (_step==3 and i==1):
			Light.star(self,p,15+sin(PI*_age/15)*30,now)
	if _chain.visible:
		var knot := Vector2(640,100)
		Light.draw(self,Light.LAMP,knot,612,95,Color(INK,.74))
		Flight.stamp(self,Flight.ARROW,knot-Vector2(2,0),Vector2.RIGHT,1.15)
		Flight.stamp(self,Flight.CHAIN,knot+Vector2(39,0),Vector2.RIGHT,1.15)
		Light.star(self,knot,14,DONE)
	if exit_button.visible:
		_key(736,567,"Enter")
