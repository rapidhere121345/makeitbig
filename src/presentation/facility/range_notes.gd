extends HBoxContainer
## Exact underlying samples and loadout readings, one level below the plot.
const Modal := preload("res://src/presentation/modal_frame.gd")
const Ink := preload("res://src/presentation/facility_widgets.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Stats := preload("res://src/presentation/art/stat_icons.gd")
const JADE := Color("8fe6d3")
const GOLD := Color("ffce86")
const PALE := Color("c5dbe8")


func _init() -> void:
	name = "RangeNotes"
	texture_filter = TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation",32)


func show_report(screen, source: Button, params: Dictionary, points: Array[Dictionary], comparison: Array[Dictionary], legend: String) -> void:
	screen.item_detail_return_focus = source
	var dialog: AcceptDialog = screen.item_detail_dialog
	screen.item_detail_scroll.hide()
	dialog.dialog_text = ""
	dialog.title = "Training Notes"
	for child in get_children():
		child.free()
	var build := VBoxContainer.new()
	build.add_theme_constant_override("separation",6)
	build.custom_minimum_size.x = 392
	build.name = "EquippedStats"
	add_child(build)
	build.add_child(Ink.heading_label("Current Loadout"))
	var guide: Readable = screen.readable_build
	for key: String in Readable.PARAMETER_ORDER:
		var row := Ink.make_row()
		var everlife := key == "max_health" and Readable.immortal(screen.profile)
		var icon := Enamel.get_icon("light") if everlife else Stats.icon(key)
		row.add_child(Ui.icon_node(icon,Vector2(36,36),false,TextureRect.STRETCH_SCALE))
		build.add_child(row)
		_cell(row,"Life" if everlife else Readable.COMPACT_LABELS[key],PALE)
		var text := "Immortal" if everlife else guide.format_parameter_value(key,params.get(key))
		var value := _cell(row,text,JADE if everlife else GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		value.size_flags_horizontal = SIZE_SHRINK_END
	var observations := VBoxContainer.new()
	observations.name = "MeasuredSamples"
	observations.size_flags_horizontal = SIZE_EXPAND_FILL
	observations.add_theme_constant_override("separation",8)
	add_child(observations)
	observations.add_child(Ink.heading_label("Cumulative expected hits"))
	if not points.is_empty():
		var current := _column_titles(observations,"This build",GOLD)
		var side := comparison.size()>0
		if side:
			_column_titles(current,legend,JADE,true)
		for i in maxi(points.size(),comparison.size()):
			var entry := Ink.make_row()
			observations.add_child(entry)
			_pair(entry,points,i,GOLD)
			if side:
				_pair(entry,comparison,i,JADE)
		observations.add_child(Ink.note_label("G0 starts with the first arrow. Each generation adds the expected hits of its descendants."))
	else:
		observations.add_child(Ink.body_label("Test the equipped build to record a curve."))
	observations.add_child(Ink.note_label("All arrows share one lifetime. Speed and turn time determine how many generations fit."))
	observations.add_child(Ink.note_label("A miss, an empty lane or an early kill can shorten the chain in combat."))
	show()
	Modal.present(dialog,Vector2i(1080,620))


func _column_titles(parent: Container, caption: String, tone: Color, reuse:=false) -> HBoxContainer:
	var row := parent as HBoxContainer if reuse else Ink.make_row()
	if not reuse:
		parent.add_child(row)
	_cell(row,caption,tone)
	return row


func _pair(row: HBoxContainer, points: Array[Dictionary], index: int, tone: Color) -> void:
	var column := Ink.make_row()
	row.add_child(column)
	if index>=points.size():
		return
	var point: Dictionary = points[index]
	var number := _cell(column,tr("G%d")%point.generation,PALE)
	number.size_flags_horizontal = SIZE_FILL
	number.custom_minimum_size.x = 68
	_cell(column,point.events_display,tone,HORIZONTAL_ALIGNMENT_RIGHT)


func _cell(row: HBoxContainer, copy: String, tone: Color, align:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Ink.body_label(copy,tone)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size",20)
	row.add_child(label)
	return label
