extends HBoxContainer
## The archery range. Only the matching trained report can fill the amber
## row. The second row can be a saved record or a disposable experiment.
const Labels := preload("trial_labels.gd")
const Ink := preload("res://src/presentation/facility_widgets.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Frame := preload("res://src/presentation/facility/item_detail.gd")
const Texts := preload("res://src/presentation/facility/item_text.gd")
const Branch := preload("res://src/presentation/contract/arrow_branch.gd")
const Pair := preload("split_pair.gd")
const Seals := preload("res://src/presentation/art/pair_seals.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Work := preload("res://src/systems/training_report_builder.gd")
const Yard := preload("res://src/presentation/facility/practice_lane.gd")
const Plot := preload("res://src/presentation/facility/lineage_plot.gd")
const Counts := preload("res://src/presentation/count_text.gd")
const Notes := preload("res://src/presentation/facility/range_notes.gd")
const IVEN := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/voices/iven.png")
const JADE := Color("80eed2")
const GOLD := Color("ffcf82")
const SILVER := Color("bad1e5")
const IVORY := Color("fff0d9")
const TRIALS := [
	["TryChance","p","Chain Chance",""],
	["TrySpeed","v","Arrow Speed","+10%"],
	["TryLifetime","T","Chain Duration","+12%"],
]
var _screen
var _resolved: Dictionary
var _trial: Dictionary
var _draft: Dictionary
var _saved: Array
var _controls: Array[Button] = []
var _points: Array[Dictionary]
var _overlay: Array[Dictionary]
var _key := ""
var _aside := VBoxContainer.new()
var _report := VBoxContainer.new()
var _tools := HBoxContainer.new()
var _saved_bar := VBoxContainer.new()
var _plot := Plot.new()
var _equipped: HBoxContainer
var _readings := HBoxContainer.new()
var _legend := Label.new()
var _gain: Label
var _idea := Label.new()
var _reset: Button
var _picker: Labels
var _difference: Label
var _tall := false
var _paired := false
var _caption: Label
var _conclusion := ""


func setup(screen, resolved: Dictionary, trial: Dictionary, records: Array, state: Dictionary, shoot: bool) -> void:
	name = "RangerRange"
	texture_filter = TEXTURE_FILTER_NEAREST
	_screen = screen
	_resolved = resolved
	_trial = trial
	_draft = state
	_saved = records
	var live: Array = _resolved.get("connected_interfaces",[])
	_paired = "breedable_event" in live and "branch_target_history" in live
	_points = Texts.growth_curve_points(_trial.get("growth_curve",[]))
	var extent: Vector2 = screen.layout_frame
	custom_minimum_size = Vector2(extent.x,extent.y-34)
	add_theme_constant_override("separation",14)
	_tall = extent.y>=620
	var side := 570 if _tall and extent.x>1400 else 484
	_panel("TrainingActiveBuild",_aside,Vector4.ZERO,side)
	_aside.add_child(Yard.new(side-2,not trial.is_empty(),shoot))
	_equipment()
	_panel("TrainingLastReport",_report,Vector4(20,12,20,15))
	_report.add_theme_constant_override("separation",7)
	if trial.is_empty():
		_intro()
		_plot.free()
		_readings.free()
		_legend.free()
		_tools.free()
		_saved_bar.free()
	else:
		_curves()
	_dock()
	if not trial.is_empty():
		_refresh()


func _panel(id: String, column: VBoxContainer, pad: Vector4, width := 0) -> void:
	var panel := PanelContainer.new()
	panel.name = id
	panel.add_theme_stylebox_override("panel",Ui.flat_style(Color("0c1826f5"),Color("526878"),1,0,pad))
	if width:
		panel.custom_minimum_size.x = width
	else:
		panel.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",0)
	panel.add_child(column)
	add_child(panel)
	Frame.engrave(panel)


func _equipment() -> void:
	var mount := MarginContainer.new()
	mount.add_theme_constant_override("margin_left",16)
	mount.add_theme_constant_override("margin_right",16)
	mount.add_theme_constant_override("margin_bottom",11)
	mount.add_theme_constant_override("margin_top",10)
	mount.size_flags_vertical = SIZE_EXPAND_FILL
	_aside.add_child(mount)
	var parts := VBoxContainer.new()
	parts.add_theme_constant_override("separation",9 if _tall else 5)
	mount.add_child(parts)
	var params: Dictionary = _resolved.final_parameters
	var p := _percent(params.p)
	if not _trial.is_empty():
		p += "  ×  %d  =  %s" % [2 if _paired else 1, String.num(_trial.get("R",_trial.get("r",0)),4).trim_suffix(".0")]
	var caption := Ink.make_row("CurrentChance")
	parts.add_child(caption)
	var stat := Ink.body_label("Chain Chance" if _trial.is_empty() else "Arrows per hit",IVORY)
	stat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_child(stat)
	var chance := Ink.body_label(p,GOLD)
	chance.size_flags_horizontal = SIZE_SHRINK_END
	chance.add_theme_font_override("font",Shell.data_font())
	chance.add_theme_font_size_override("font_size",26)
	chance.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.add_child(chance)
	parts.add_child(Ink.heading_label("Split requirements"))
	_connection(parts,true)
	_connection(parts,false)
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	parts.add_child(space)
	var teacher := Ink.make_row("RangeCoach")
	parts.add_child(teacher)
	var image_size := Vector2(88,110) if _tall else Vector2(72,90)
	var face := Ui.icon_node(IVEN,image_size,false,TextureRect.STRETCH_SCALE)
	face.size_flags_vertical = SIZE_SHRINK_CENTER
	teacher.add_child(face)
	_idea = _note(_idea)
	_idea.name = "TrainingNextStepCard"
	_idea.text = _tip()
	_idea.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_idea.add_theme_font_size_override("font_size",20 if _tall else 19)
	teacher.add_child(_idea)


func _connection(parent: Container, gloves: bool) -> void:
	var piece := Pair.piece(_screen.profile,gloves)
	var feature := "breedable_event" if gloves else "branch_target_history"
	var active: bool = feature in _resolved.get("connected_interfaces",[])
	var owned: bool = not piece.id.is_empty()
	var row := Ink.make_row("BreedingSplit" if gloves else "PackHuntMark")
	parent.add_child(row)
	var extent := 62 if _tall else 52
	var icon := Ui.icon_node(Gear.icon(piece.base),Vector2.ONE*extent,false,TextureRect.STRETCH_SCALE)
	icon.modulate = Color.WHITE if active or owned else Color("909eb9")
	row.add_child(icon)
	Seals.badge(icon,"breeding_split" if gloves else "pack_hunt_mark")
	var label := Ink.body_label("Split Shot" if gloves else "Shared Prey",IVORY if active else SILVER)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var caption := "Main 03  ·  Gloves" if gloves else "Main 05  ·  Ring"
	if active:
		caption = "Active" if _paired else "Worn"
	elif owned:
		var link := Button.new()
		link.name = "CompareGloves" if gloves else "CompareRing"
		link.text = "Compare gloves" if gloves else "Compare ring"
		link.tooltip_text = "Compare this item at Loadout. Nothing changes until you equip it."
		link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		link.custom_minimum_size.x = 158
		link.add_theme_color_override("font_color",GOLD)
		link.add_theme_font_size_override("font_size",18)
		link.pressed.connect(_screen.inspect_effect_requested.emit.bind(piece.id))
		row.add_child(link)
		return
	elif piece.lost:
		caption = "Salvaged"
	var status := Ink.body_label(caption,JADE if _paired else GOLD if active else SILVER)
	status.size_flags_horizontal = SIZE_SHRINK_END
	status.add_theme_font_size_override("font_size",18)
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(status)


func _tip() -> String:
	if not _paired:
		var effects: Array = _resolved.get("connected_interfaces",[])
		if "breedable_event" in effects or "branch_target_history" in effects:
			return Pair.missing(_screen.profile,"branch_target_history" in effects)
		for gloves: bool in [true,false]:
			if Pair.piece(_screen.profile,gloves).lost:
				return Pair.missing(_screen.profile,gloves)
		return "Wear both effects to split arrows whenever a hit chains. No need to cast Hunter’s Mark."
	if _trial.is_empty():
		return "Both effects are active. Test your bow to see if each generation outgrows the last."
	match _trial.get("state",""):
		"exponential":
			return "Your chain grows. Try giving it more time, then see how many arrows find targets on the road."
		"critical":
			return "One arrow replaces another. A little more Chain Chance will make the chain grow."
	return "Your arrows can split. Raise Chain Chance above 50% to grow."


func _note(label: Label) -> Label:
	label.add_theme_font_size_override("font_size",18)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color",SILVER)
	return label


func _intro() -> void:
	var header := Ink.make_row("TrainingReportIdentity")
	_report.add_child(header)
	var icon := Ui.icon_node(Enamel.get_icon("training"),Vector2(40,40),false,TextureRect.STRETCH_SCALE)
	header.add_child(icon)
	var heading := Ink.body_label("Ready to test",GOLD)
	heading.add_theme_font_size_override("font_size",27)
	header.add_child(heading)
	_report.add_child(Ink.body_label("When an arrow hits, it rolls for a chance to continue."))
	_report.add_child(Ink.heading_label("On a successful roll"))
	for i in 2:
		var example := Ink.make_row("SplitExample" if i else "SingleExample")
		example.add_theme_constant_override("separation",22)
		example.size_flags_vertical = SIZE_EXPAND_FILL
		_report.add_child(example)
		var picture := Branch.new(i==1)
		picture.size_flags_vertical = SIZE_SHRINK_CENTER
		example.add_child(picture)
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation",3)
		row.size_flags_vertical = SIZE_SHRINK_CENTER
		row.size_flags_horizontal = SIZE_EXPAND_FILL
		example.add_child(row)
		var equipped := _paired==(i==1)
		var words := tr("Two arrows") if i else tr("One arrow")
		if equipped:
			words += "  ·  "+tr("Equipped")
		row.add_child(Ink.body_label(words,JADE if equipped else IVORY))
		var change := "With both effects, each child can split again before the shared timer runs out." if i else "An ordinary hit can send one arrow onward. The first failed roll ends the chain."
		row.add_child(Ink.note_label(change))
	_report.add_child(Ink.body_label("Test your gear to unlock the workbench. Try changes there for free.",GOLD))


func _curves() -> void:
	var heading := Ink.make_row("TrainingReportIdentity")
	_report.add_child(heading)
	var id := String(_trial.get("state",""))
	var title := Ink.body_label(PlayerReadableBuild.growth_title(id),GOLD)
	title.name = "TrainingConclusionCard"
	title.add_theme_font_size_override("font_size",26)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.size_flags_horizontal = SIZE_SHRINK_BEGIN
	heading.add_child(title)
	var phrase := PlayerReadableBuild.growth_hint(id)
	_conclusion = phrase
	_caption = Ink.note_label(phrase)
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_child(_caption)
	_labels()
	_equipped = HBoxContainer.new()
	_equipped.name = "TrainingReading"
	_equipped.add_theme_constant_override("separation",6)
	_report.add_child(_equipped)
	_equipped_values()
	_readings.name = "ExperimentReading"
	_readings.add_theme_constant_override("separation",6)
	_report.add_child(_readings)
	_report.add_child(_plot)
	_plot.present(_points)
	_plot.visible = _points.size()>=2
	if _plot.visible:
		_screen.training_trace = _plot
	_legend = _note(_legend)
	_legend.name = "TrainingGrowthTraceAxis"
	var guide := HBoxContainer.new()
	_report.add_child(guide)
	guide.add_child(_legend)
	_gain = Label.new()
	_gain.name = "TrainingHitFactor"
	_gain.add_theme_font_override("font",Shell.data_font())
	_gain.add_theme_font_size_override("font_size",20)
	guide.add_child(_gain)
	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	spacer.visible = not _plot.visible
	_report.add_child(spacer)
	_report.add_child(_tools)
	_tools.name = "ArrowWorkbench"
	_tools.add_theme_constant_override("separation",9)
	_tools.custom_minimum_size.y = 88 if _tall else 76
	for slot: Array in TRIALS:
		var toggle := _instrument(slot)
		_controls.append(toggle)
		_tools.add_child(toggle)
	_report.add_child(_saved_bar)
	_saved_bar.visible = false
	if not _saved.is_empty():
		_choices()


func _labels() -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",6)
	_report.add_child(header)
	for title: String in ["","Arrows per hit (R)","Last generation","Expected hits"]:
		var label := Ink.note_label(title)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		header.add_child(label)
		if title.is_empty():
			label.size_flags_horizontal = SIZE_FILL
			label.custom_minimum_size.x = 154
	header.draw.connect(func() -> void:
		header.draw_rect(Rect2(0,header.size.y+2,header.size.x,1),Color("5e788b")))


func _equipped_values() -> void:
	var ratio: float = _trial.get("R",_trial.get("r",0))
	_values(_equipped,"This build",[ratio,_trial.g,_trial.event_count_display,_trial.get("growth_curve",[])],GOLD)


func _values(row: HBoxContainer, title: String, values: Array, color: Color) -> void:
	Ui.clear_children(row)
	var caption := Ink.body_label(title,color)
	caption.custom_minimum_size.x = 154
	caption.add_theme_font_size_override("font_size",20)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.size_flags_horizontal = SIZE_FILL
	row.add_child(caption)
	for i in 3:
		var text := Texts.format_value(values[i]) if i==0 else tr("G%d") % int(values[i]) if i==1 else values[i] as String
		var detail := ""
		if i == 2:
			detail = text
			text = Counts.sample(detail)
			var series: Variant = values[3]
			if series is Array and not series.is_empty() and series.back() is Dictionary:
				var last: Dictionary = series.back()
				var count: Variant = last.get("events_float")
				if last.get("generation") == values[1] and last.get("events_display") == detail and (count is float or count is int) and is_finite(count) and count >= 1000:
					var fine := Counts.estimate(BigValue.from_float(count),true)
					detail = fine+"  ·  "+detail if detail.contains("e") else fine
					text = Counts.compact(count)
		var value := Ink.body_label(text,color)
		if not detail.is_empty() and detail != text:
			value.mouse_filter = Control.MOUSE_FILTER_PASS
			value.tooltip_text = detail
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_override("font",Shell.data_font())
		value.add_theme_font_size_override("font_size",24 if text.length()<=10 else 18)
		row.add_child(value)



func _instrument(slot: Array) -> Button:
	var button := Button.new()
	button.name = slot[0]
	button.icon = Icons.icon(slot[1])
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",48 if _tall else 40)
	button.add_theme_constant_override("h_separation",7)
	button.add_theme_font_size_override("font_size",20)
	button.toggle_mode = true
	if slot[1]=="p" and float(_resolved.final_parameters.p)>=1.0:
		Ui.set_action_disabled(button,true)
		button.tooltip_text = "Chain Chance is already 100%. Extra points raise damage instead."
	button.button_pressed = not button.disabled and _draft.get(slot[0],false)
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for state: String in ["normal","pressed","hover","hover_pressed","focus"]:
		var down := state in ["pressed","hover_pressed"]
		var hue := JADE if down else GOLD if state!="normal" else Color("537189")
		var surface := Color("12413e") if down else Color("19334a") if state=="hover" else Color("101f31")
		var style := Ui.flat_style(Color.TRANSPARENT if state=="focus" else surface,hue,
			2 if state=="focus" else 1,0,Vector4(12,2,12,2))
		style.border_width_bottom = 4 if down else 1
		button.add_theme_stylebox_override(state,style)
	button.add_theme_color_override("font_pressed_color",JADE)
	button.add_theme_color_override("font_hover_pressed_color",JADE)
	button.toggled.connect(_set_mod.bind(button))
	button.draw.connect(func() -> void:
		if button.button_pressed:
			var p := Vector2(button.size.x-22,8)
			button.draw_polyline(PackedVector2Array([p+Vector2(0,4),p+Vector2(4,8),p+Vector2(11,0)]),JADE,2))
	return button


func _set_mod(active: bool, button: Button) -> void:
	_draft[String(button.name)] = active
	_refresh()


func _choices() -> void:
	_saved_bar.name = "SavedBuildComparison"
	_saved_bar.custom_minimum_size.y = _tools.custom_minimum_size.y
	_difference = Ink.note_label("")
	_difference.name = "TrialDifference"
	_difference.tooltip_text = "Compare a previous trial with the current build. Gear stays equipped."
	_saved_bar.add_child(_difference)
	_picker = Labels.new(_saved)
	_picker.size_flags_vertical = SIZE_EXPAND_FILL
	_saved_bar.add_child(_picker)
	_picker.item_selected.connect(_show_record)


func _show_record(index: int) -> void:
	_draft.index = index
	_refresh()


func _dock() -> void:
	var details := Button.new()
	details.name = "TrainingDetailsToggle"
	details.text = "Training Notes"
	details.icon = Enamel.get_icon("journal")
	details.pressed.connect(_notes.bind(details))
	_screen.actions.add_child(details)
	if not _trial.is_empty():
		if not _saved.is_empty():
			var compare := Button.new()
			compare.name = "SavedBuildToggle"
			compare.text = "Back to experiments" if _draft.get("comparing",false) else "Compare saved trials"
			compare.toggle_mode = true
			compare.button_pressed = _draft.get("comparing",false)
			compare.toggled.connect(_compare.bind(compare))
			_screen.actions.add_child(compare)
		_reset = Button.new()
		_reset.name = "ResetWorkbench"
		_reset.text = "Reset preview"
		_reset.pressed.connect(_clear)
		_screen.actions.add_child(_reset)
	_screen.add_payload_action("Test equipped gear","run_training_trial",{},"RunTrainingTrial")
	var run: Button = _screen.get_action_button("RunTrainingTrial")
	run.custom_minimum_size.x = 324
	run.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_END


func _notes(source: Button) -> void:
	var dialog: AcceptDialog = _screen.item_detail_dialog
	var content := dialog.get_node_or_null("RangeNotes") as Notes
	if not content:
		content = Notes.new()
		dialog.add_child(content)
	content.show_report(_screen,source,_resolved.final_parameters,_points,_overlay,_key)


func _compare(value: bool, button: Button) -> void:
	_draft.comparing = value
	button.text = "Back to experiments" if value else "Compare saved trials"
	_refresh()


func _advice(trial: Dictionary) -> String:
	var before := float(_trial.get("R",_trial.get("r",0)))
	if PiercingArrowModel.growth_state(trial.ratio)=="exponential" and before<=1.0:
		return "You passed one arrow per hit. Look for gear with more Chain Chance."
	if is_equal_approx(trial.ratio,1.0) and before<1.0:
		return "One arrow replaces another. A little more Chain Chance will make the chain grow."
	if trial.ratio>1.0 and trial.turns>int(_trial.g):
		return "These extra generations multiply your total. Find a pack that survives long enough to see them."
	if trial.ratio>1.0:
		return "Even a small increase multiplies across every generation. Test this against a tough target."
	if trial.turns>int(_trial.g):
		return "More time helps little if the chain dies out. Try getting more arrows per hit."
	if not _paired:
		return "Chain Chance keeps an arrow flying. Equip both effects to split it in two."
	return _tip()


func _clear() -> void:
	var return_to_trials := _reset.has_focus()
	for toggle in _controls:
		toggle.set_pressed_no_signal(false)
		_draft[String(toggle.name)] = false
	_refresh()
	if return_to_trials and not _controls.is_empty():
		_controls[1 if _controls[0].disabled else 0].grab_focus()


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _screen!=null:
		if _trial.is_empty():
			# Both diagrams include the localized state of the current gear.
			Ui.clear_children(_report)
			_intro()
		elif not _controls.is_empty():
			_equipped_values()
			_refresh()


static func _percent(p: float) -> String:
	return Labels.percent(p)


static func chance_change(p: float) -> String:
	return _percent(p)+" → "+_percent(Work.trial_chance(p))


func _refresh() -> void:
	var comparing := not _saved.is_empty() and bool(_draft.get("comparing",false))
	_tools.visible = not comparing
	_saved_bar.visible = comparing
	_reset.visible = not comparing
	Ui.set_action_disabled(_reset, not _controls.any(func(b: Button)->bool:return b.button_pressed))
	for i in _controls.size():
		var slot: Array = TRIALS[i]
		var change := tr(slot[3])
		if slot[1]=="p":
			var actual: float = _resolved.final_parameters.p
			change = tr("100% · Max") if _controls[i].disabled else chance_change(actual)
		_controls[i].text = tr(slot[2])+"\n"+change
	_key = ""
	_overlay = []
	_idea.text = _tip()
	var second_ratio := -1.0
	_caption.text = _conclusion
	_caption.add_theme_color_override("font_color",SILVER)
	if comparing:
		if not _draft.has("index"):
			_draft.index = _comparison_index()
		var index := clampi(int(_draft.index),0,_saved.size()-1)
		_picker.recall(index)
		var study: Dictionary = _saved[index]
		_difference.text = _picker.change(study,_trial)
		_key = _picker.title(study)
		_values(_readings,_key,[study.R,study.g,study.hits,study.growth_curve],JADE)
		_overlay = Texts.growth_curve_points(study.growth_curve)
		if _points.size()>=2 and _overlay.size()>=2:
			_idea.text = "The gold line shows the gear you wear. The dashed line shows a saved trial."
		second_ratio = float(study.ratio)
	elif not _reset.disabled:
		var trial := Work.experiment(_resolved,_controls[0].button_pressed,_controls[1].button_pressed,_controls[2].button_pressed)
		_key = "Preview only"
		_idea.text = _advice(trial)
		var classification := PiercingArrowModel.growth_state(trial.ratio)
		if classification!=_trial.get("state",""):
			_caption.text = tr("→  %s in preview") % tr(PlayerReadableBuild.growth_title(classification))
			_caption.add_theme_color_override("font_color",JADE)
		_values(_readings,_key,[trial.ratio,trial.turns,trial.expected,trial.growth_curve],JADE)
		_overlay = Texts.growth_curve_points(trial.growth_curve)
		second_ratio = trial.ratio
	else:
		Ui.clear_children(_readings)
		var hint := Ink.note_label("Try a change below. Your equipped gear and trial record stay untouched.")
		hint.custom_minimum_size.y = 33
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_readings.add_child(hint)
	_plot.overlay(_overlay,float(_trial.get("R",_trial.get("r",0))),second_ratio,_key)
	_gain.visible = false
	if _points.size()<2:
		_legend.text = "Run another trial to record a full curve."
	elif _plot.trace_report().mode!="log10":
		_legend.text = "Generation order only. These totals have no common numeric scale."
	else:
		_legend.text = "Expected hits (log scale)   ·   Generation"
		_compare_totals(comparing)



## Prefer a saved trial on the other side of one arrow per hit. Matching
## the lifespan first isolates what the change in branching actually did.
func _comparison_index() -> int:
	var r := float(_trial.get("R",_trial.get("r",0)))
	var growing := PiercingArrowModel.growth_state(r)==PiercingArrowModel.STATE_EXPONENTIAL
	var best := 0
	var score := INF
	for i in _saved.size():
		var sample: Dictionary = _saved[i]
		if not sample.growth_curve is Array or sample.growth_curve.size()<2:
			continue
		var opposite := (PiercingArrowModel.growth_state(sample.ratio)==PiercingArrowModel.STATE_EXPONENTIAL)!=growing
		var gap := absf(float(sample.ratio)-r)
		var weight := 0.0 if opposite else 2.0
		if sample.g!=_trial.g:
			weight += 1.0
		weight += gap/(1.0+gap)
		if weight<score:
			score = weight
			best = i
	return best


func _compare_totals(comparing: bool) -> void:
	var factor := _plot.total_factor()
	if not is_finite(factor) or factor<=0:
		return
	if _points.back().generation!=_trial.g or _points.back().events_display!=_trial.event_count_display:
		return
	if comparing:
		var saved: Dictionary = _saved[_draft.index]
		if _overlay.back().generation!=saved.g or _overlay.back().events_display!=saved.hits:
			return
		if _trial.g==saved.g and _trial.get("state","")==PiercingArrowModel.STATE_EXPONENTIAL and PiercingArrowModel.growth_state(saved.ratio)==PiercingArrowModel.STATE_CONVERGENT:
			_idea.text = "Both chains last just as long. Yours crossed one arrow per hit, so the gap grows with every generation."
	var other := tr("Saved trial") if comparing else tr("Preview")
	var bigger := tr("This build") if factor>1.0 else other
	var smaller := other if factor>1.0 else tr("This build")
	var scale := maxf(factor,1.0/factor)
	if not is_finite(scale):
		return
	var total := BigValue.from_float(scale).to_short_string(2 if scale>=1.01 else 4).trim_suffix(".0")
	if scale>=1000.0:
		total = Counts.compact(scale)
	_gain.visible = true
	_legend.text = "Expected hits (log scale)"
	_gain.add_theme_color_override("font_color",GOLD if factor>1.0 else JADE)
	if is_equal_approx(scale,1.0):
		_gain.text = "Same expected total"
	elif total=="1":
		_gain.text = "Nearly equal totals"
	else:
		_gain.text = tr("%s  ≈  %s×  %s") % [bigger,total,smaller]
