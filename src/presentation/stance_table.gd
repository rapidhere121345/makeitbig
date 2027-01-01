extends GridContainer
## Compare all three stances without changing the build. The current row
## carries a check mark, independent of pointer position and keyboard focus.
const Readings := preload("res://src/presentation/talent_readings.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const UI := preload("res://src/presentation/ui_kit.gd")
const Estimate := preload("res://src/presentation/shot_estimate.gd")
const TITLES := {"near":"Near","mid":"Mid","far":"Far"}
const WIDTHS := [81,105,86,110]
var _chosen := 0


func _init() -> void:
	name = "StanceComparison"
	columns = 4
	add_theme_constant_override("v_separation",2)
	add_theme_constant_override("h_separation",4)
	sort_children.connect(queue_redraw)
	hide()


func present(snapshot: Dictionary) -> void:
	UI.clear_children_immediate(self)
	_chosen = 0
	hide()
	var options: Dictionary = snapshot.get("stance_readings",{})
	for id: String in TITLES:
		if Estimate.total(options.get(id,{})) == null:
			return
	for title: String in ["Stance","Stat","Last gen.","Expected hits"]:
		_cell(title,Shell.NEUTRAL)
	var note := get_child(3) as Label
	note.tooltip_text = Estimate.HELP
	note.mouse_filter = MOUSE_FILTER_PASS
	for id: String in TITLES:
		var option: Dictionary = options[id]
		var choice := id == String(snapshot.get("stance","near"))
		if choice:
			_chosen = get_child_count()
		var tone := Readings.JADE if choice else Shell.BONE
		_cell(("✓ " if choice else "   ")+tr(TITLES[id]),tone)
		var field: String = Readings.STANCES[id]
		var stat := HBoxContainer.new()
		stat.custom_minimum_size.x = WIDTHS[1]
		stat.alignment = BoxContainer.ALIGNMENT_END
		stat.tooltip_text = Readings.HEADINGS[field]
		add_child(stat)
		var icon := UI.icon_node(Readings.Measures.icon(field),Vector2(24,24),false,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		icon.texture_filter = TEXTURE_FILTER_NEAREST
		stat.add_child(icon)
		stat.add_child(UI.colored_label(Readings.format(field,option[field]),18,tone))
		_cell(tr("G%d")%option.generations,tone)
		var hits := Estimate.total(option)
		var count := _cell(Estimate.Counts.estimate(hits),tone)
		count.tooltip_text = Estimate.Counts.estimate(hits,true)
		count.mouse_filter = MOUSE_FILTER_PASS


func _cell(value: String,tone: Color) -> Label:
	var i := get_child_count()%columns
	var label := UI.colored_label(value,18,tone)
	label.custom_minimum_size.x = WIDTHS[i]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_RIGHT
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(label)
	return label


func _draw() -> void:
	if _chosen <= 0 or get_child_count() <= _chosen:
		return
	var line := (get_child(0) as Control).get_rect().end.y
	draw_rect(Rect2(0,line,size.x,1),Color("6d552e"))
	var rect := (get_child(_chosen) as Control).get_rect()
	draw_rect(Rect2(0,rect.position.y,size.x,rect.size.y),Color("37cba91f"))
