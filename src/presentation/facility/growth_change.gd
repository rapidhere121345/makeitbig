extends HBoxContainer
## Keep a crossing visible on the page where the player made it. Both
## snapshots describe worn gear. A forecast by itself has no such pair.
const Shell := preload("res://src/presentation/shell_theme.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
const Estimate := preload("res://src/presentation/shot_estimate.gd")
const Branch := preload("res://src/presentation/side_combat/flight.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const GOLD := Color("ffcf76")
const JADE := Color("8fffe0")
const LOSS := Color("ffac8b")
var _drawing := Control.new()
var _headings: Array[Label] = []
var _numbers: Array[Label] = []
var _age := 0.0
var _state := ""


func _init() -> void:
	name = "GrowthChange"
	size_flags_horizontal = SIZE_EXPAND_FILL
	texture_filter = TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation",19)
	_drawing.custom_minimum_size = Vector2(92,48)
	_drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawing.draw.connect(_emblem)
	add_child(_drawing)
	for heading: String in ["Arrow growth","Arrows per hit","Est. hits per shot"]:
		var column := VBoxContainer.new()
		column.mouse_filter = MOUSE_FILTER_IGNORE
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation",-6)
		add_child(column)
		_headings.append(_word(column,heading,18,Shell.NEUTRAL))
		_numbers.append(_word(column,"",22,GOLD))
	_numbers[0].name = "GrowthTransition"
	_numbers[1].name = "ArrowsCompared"
	_numbers[2].name = "ExpectedHitsCompared"
	hide()
	set_process(false)


func _word(column: Container, copy: String, points: int, hue: Color) -> Label:
	var text := Label.new()
	text.text = copy
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override("font_size",points)
	text.add_theme_color_override("font_color",hue)
	column.add_child(text)
	return text


func present(change: Dictionary) -> void:
	var before: Dictionary = change.get("before",{})
	var after: Dictionary = change.get("after",{})
	var old := String(before.get("growth_classification",""))
	var next := String(after.get("growth_classification",""))
	visible = old!=next and old in Readable.CHAIN_STATES and next in Readable.CHAIN_STATES and before.has("R") and after.has("R")
	if not visible:
		set_process(false)
		_state = ""
		return
	var rising: bool = after.R>before.R
	var hue := JADE if rising else LOSS
	_numbers[0].text = tr(Readable.growth_title(old))+"  →  "+tr(Readable.growth_title(next))
	_numbers[1].text = _number(before.R)+"  →  "+_number(after.R)
	_numbers[1].add_theme_color_override("font_color",hue)
	var hits := Estimate.change(before,after)
	_headings[2].get_parent().visible = not hits.is_empty()
	tooltip_text = tr(Readable.growth_hint(next))
	if not hits.is_empty():
		_numbers[2].text = hits.before+"  →  "+hits.after+"    "+hits.delta
		_numbers[2].add_theme_color_override("font_color",JADE if hits.gain else LOSS)
		tooltip_text += "\n"+tr(Estimate.HELP)
	accessibility_name = _numbers[0].text+"   "+tr("Arrows per hit")+"  "+_numbers[1].text
	if not hits.is_empty():
		accessibility_name += "    "+tr("Est. hits per shot")+"  "+_numbers[2].text
	if _state!=next:
		_state = next
		_age = 0
		set_process(true)
		_drawing.queue_redraw()


func _number(value: float) -> String:
	return String.num(value,4).trim_suffix(".0")


func _process(delta: float) -> void:
	_age += delta
	_drawing.queue_redraw()
	if _age>=1.1:
		set_process(false)


func _emblem() -> void:
	var pivot := Vector2(38,roundf(_drawing.size.y*.5))
	var draw := smoothstep(0,.29,_age)
	var emit := smoothstep(.23,.65,_age)
	var bright := 1.0-smoothstep(.32,1.1,_age)
	var rising := _state=="exponential"
	var fading := _state=="convergent"
	var tone := JADE if rising else LOSS if fading else GOLD
	Gleam.glow(_drawing,pivot,48+bright*22,Color(tone,(.3+.18*bright)*draw))
	Branch.stamp(_drawing,Branch.ARROW,pivot+Vector2(-5-14*(1.0-draw),0),Vector2.RIGHT,1,Color(Color.WHITE,draw))
	for dir in [-1,1] if rising else [0]:
		var tip := pivot+Vector2(48,dir*17)
		var u := pivot.lerp(tip,emit)
		_drawing.draw_line(pivot,u,Color(tone,.7),2)
		if not fading:
			Branch.stamp(_drawing,Branch.CHAIN if rising else Branch.ARROW,u,(tip-pivot).normalized(),1,Color(Color.WHITE,emit))
		else:
			for i in 5:
				_drawing.draw_rect(Rect2(u-Vector2(24-6*i,1),Vector2(5-i,3)),Color(LOSS,emit*(1-.19*i)))
	Gleam.draw(_drawing,Gleam.STAR,pivot,18+bright*10,18+bright*10,Color(tone,draw))
