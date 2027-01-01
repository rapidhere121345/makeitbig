extends Button
## The entire landscape opens a trial. The inner controls are read-only and
## the crown and interval stones always have the same order as on the field.
const Sites := preload("res://src/presentation/art/guardian_sites.gd")
const Body := preload("res://src/presentation/proof_regalia.gd")
const Marks := preload("res://src/presentation/proof_marks.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const BONE := Color("ffedcb")
const JADE := Color("91f3cf")
const INK := Color("090f1ce3")
var _place := ""
var _complete := false


func setup(place: String, data: Array, saved: Array, busy: bool) -> void:
	name = place
	_place = place
	var flags := Marks.seals(place,saved)
	_complete = flags==15
	tooltip_text = tr(data[1])
	disabled = busy
	custom_minimum_size.y = 76
	size_flags_vertical = SIZE_EXPAND_FILL
	focus_mode = FOCUS_ALL
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape = CURSOR_ARROW if busy else CURSOR_POINTING_HAND
	for style in ["normal","hover","focus","pressed","hover_pressed","disabled"]:
		add_theme_stylebox_override(style,StyleBoxEmpty.new())
	var line := HBoxContainer.new()
	add_child(line)
	line.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	line.offset_left = 154
	line.offset_right = -12
	line.mouse_filter = MOUSE_FILTER_IGNORE
	var words := VBoxContainer.new()
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation",0)
	line.add_child(words)
	_label(words,tr(data[0]),22,JADE if _complete else BONE)
	_label(words,tr(data[3]),18,Color("d1e1ee"))
	var register := VBoxContainer.new()
	register.mouse_filter = MOUSE_FILTER_IGNORE
	register.size_flags_vertical = SIZE_SHRINK_CENTER
	register.add_theme_constant_override("separation",0)
	line.add_child(register)
	var seals := Marks.new()
	seals.name = "ProofMarks"
	register.add_child(seals)
	seals.present(flags)
	var verb := tr("Replay" if _complete else "Retry" if flags!=0 else "Enter")
	var action := _label(register,verb,18,Color("ffce83"))
	action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action.visible = not busy
	accessibility_name = tr(data[0])+"  "+tr(data[1])+"  "+verb
	accessibility_description = tr(data[3])
	if busy:
		modulate = Color(.8,.85,.9)


func _label(parent: VBoxContainer, value: String, pixels: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if pixels>18:
		label.add_theme_font_override("font",Shell.ui_font())
	parent.add_child(label)
	return label


func _draw() -> void:
	if _place.is_empty() or size.x<1 or size.y<1:
		return
	var hot := not disabled and (is_hovered() or has_focus())
	var texture := Sites.plate(_place)
	var span := Vector2(282,minf(288,size.y))
	var extent := texture.get_size()
	var at := (Sites.center(_place)-span*.5).clamp(Vector2.ZERO,extent-span).round()
	draw_rect(Rect2(Vector2.ZERO,size),Color("182c40") if hot else INK)
	draw_texture_rect_region(texture,Rect2(Vector2.ZERO,span),Rect2(at,span),Color(.8,.8,.86))
	var end := Color("182c40") if hot else Color("0a101d")
	for x in range(78,284,2):
		draw_rect(Rect2(x,0,2,size.y),Color(end,smoothstep(78.,183.,x)))
	var rect := Rect2(8,2,130,minf(size.y-2,134))
	var src := Rect2(110,26,260,rect.size.y*2)
	if _place=="iron":
		src.position.x = 76
		src.position.y = 62
	elif _place=="blight":
		src.position.x = 60
		src.position.y = 80
	elif _place=="hush":
		src.position.y = 68
	else:
		src.position.y = 45
	draw_texture_rect_region(Body.SHEETS[_place],rect,src)
	var accent := JADE if _complete else Sites.light(_place)
	draw_rect(Rect2(0,0,3,size.y),accent)
	draw_rect(Rect2(3,size.y-1,size.x-3,1),Color(accent,.34))
	if hot:
		draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color("ffdc8d"),false,2)
		var x := size.x-16
		var y := size.y*.5+14
		draw_polyline(PackedVector2Array([Vector2(x-5,y-6),Vector2(x,y),Vector2(x-5,y+6)]),Color("ffe396"),2)
