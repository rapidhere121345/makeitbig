class_name FacilityTrainingPage
extends RefCounted

## Training page extracted from FacilityScreen. This collaborator owns the
## training page build, its reference-data disclosure, the growth trace, and the
## trace report, reaching owner state and presentation through the untyped owner
## reference.
const PlayerReadableBuildScript = preload("res://src/presentation/player_readable_build.gd")
const TrainingTraceViewScript = preload("res://src/presentation/training_trace_view.gd")
const Reports := preload("res://src/systems/training_report_builder.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const FacilityWidgets := preload("res://src/presentation/facility_widgets.gd")
const FacilityItemText := preload("res://src/presentation/facility/item_text.gd")

const Labels := preload("trial_labels.gd")
const Practice := preload("res://src/presentation/facility/ranger_range.gd")
var _draft := {}
var _screen


func _init(screen) -> void:
	_screen = screen


## Two coherent columns: what the current build actually is, and what the last
## matching report actually says. The first screen is the four readable cards — the
## growth conclusion, the interfaces that are wired, the ones that are missing and
## the next step — and then the matched report's R / g / event count over its trace.
## The parameter wall, the fingerprint and the untranslated report line wait behind
## the page's own reference toggle. A fingerprint that has not passed the range
## shows Unverified on both sides; unknown is never written as a failure, and a report
## from another build is never drawn as this build's reading.
func _build_training(shoot := false) -> void:
	var resolved := _training_resolved_build()
	if resolved.is_empty():
		var unavailable: VBoxContainer = _screen.section("Training Data Unavailable", "TrainingUnavailable")
		unavailable.add_child(FacilityWidgets.body_label("This build is unavailable. Check your gear and try again."))
		_screen.add_payload_action("Run Training Trial", "run_training_trial", {}, "RunTrainingTrial")
		return
	var training := UiKit.as_dictionary(_screen.facility_data.get("training", {}))
	var fingerprint := String(resolved.get("build_fingerprint", "")).strip_edges()
	var matched := FacilityItemText.matched_training_report(training, fingerprint)
	var verified := not matched.is_empty()
	if _screen.facility_data.get("expedition",false):
		var record := _comparison_record(matched,fingerprint)
		var range_view := Practice.new()
		_screen.cards.add_child(range_view)
		_screen.facility_root = range_view
		var mode := fingerprint if not record.is_empty() else ""
		var records := _saved_records(training,mode)
		if shoot or _draft.get("fingerprint","")!=mode:
			_draft = {"fingerprint":mode}
		range_view.setup(_screen,resolved,matched if not record.is_empty() else {},records,_draft,shoot)
		return
	var row: HBoxContainer = _screen.page_lead_row()
	var current_panel: VBoxContainer = FacilityWidgets.section_in(row, "Current Build", "TrainingActiveBuild")
	var growth_conclusion := "Unverified"
	if verified:
		var classification := String(matched.get("state", "")).strip_edges()
		if not classification.is_empty():
			growth_conclusion = String(_screen.TRAINING_GROWTH_NAMES.get(classification, classification))
	_training_card(current_panel, "Growth Conclusion", growth_conclusion, true, "TrainingConclusionCard")
	if not verified:
		current_panel.add_child(FacilityWidgets.note_label("Train after changing gear to see how your arrows grow."))
	_training_card(current_panel, "Linked Effects", FacilityItemText.training_interface_text(resolved.get("connected_interfaces", [])), false, "TrainingConnectedCard")
	_training_card(current_panel, "Missing Effects", FacilityItemText.training_interface_text(resolved.get("missing_interfaces", [])), false, "TrainingMissingCard")
	var report_panel: VBoxContainer = FacilityWidgets.section_in(row, "Current Build Training Report", "TrainingLastReport")
	var identity: Label = FacilityWidgets.note_label("Status: Complete · This report belongs to the current build") if verified else FacilityWidgets.note_label("Status: Not Yet Trained\nNext Step: Run Training Trial")
	identity.name = "TrainingReportIdentity"
	report_panel.add_child(identity)
	var action := FacilityItemText.training_advice(matched)
	if not action.is_empty():
		_training_card(report_panel, "Next Step", action, false, "TrainingNextStepCard")
	var readings: Label = FacilityWidgets.body_label(FacilityItemText.training_readings_text(matched))
	readings.name = "TrainingReading"
	report_panel.add_child(readings)
	_add_growth_trace(report_panel, matched)
	if matched.is_empty():
		report_panel.add_child(FacilityWidgets.note_label("Unknown does not mean failure: no growth conclusion is given until training completes."))
	else:
		report_panel.add_child(FacilityWidgets.note_label("These readings come from the current build's training results."))
		_add_saved_build_comparison(report_panel, training, fingerprint, matched)
	if verified and resolved.get("connected_interfaces") is Array and resolved.get("final_parameters", {}) is Dictionary and (resolved.get("final_parameters", {}) as Dictionary).has_all(["p", "T", "v", "d", "turn"]):
		_build_experiment(current_panel, resolved)
	_build_training_details(resolved, training, fingerprint, verified)
	_screen.add_payload_action("Run Training Trial", "run_training_trial", {}, "RunTrainingTrial")


func _saved_records(training: Dictionary, fingerprint: String) -> Array:
	if fingerprint.is_empty():
		return []
	var reports := UiKit.as_dictionary(training.get("reports_by_fingerprint", {}))
	var candidates := {}
	for key: Variant in reports:
		if key is String and key != fingerprint:
			var record := _comparison_record(reports[key],key)
			if not record.is_empty():
				record["growth_curve"] = reports[key].get("growth_curve",[])
				record["ratio"] = reports[key].get("R",reports[key].get("r"))
				candidates[key] = record
	candidates.sort()
	return Labels.order(candidates.values())


## Expected values of one other saved record (A) beside the current matching
## report (B), in controls of their own: the current readings, trace and identity
## line are never rewritten. Both views sort by growth, with a stable
## tie break. Missing and malformed records are skipped.
func _add_saved_build_comparison(parent: Container, training: Dictionary, fingerprint: String, matched: Dictionary) -> void:
	var current := _comparison_record(matched, fingerprint)
	if current.is_empty():
		return
	var saved := _saved_records(training,fingerprint)
	if saved.is_empty():
		return

	var toggle := Button.new()
	toggle.name = "SavedBuildToggle"
	toggle.text = "Compare a saved build"
	toggle.toggle_mode = true
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(toggle)
	var content := VBoxContainer.new()
	content.name = "SavedBuildComparison"
	content.visible = false
	parent.add_child(content)
	toggle.toggled.connect(content.set_visible)

	var selector := Labels.new(saved)
	content.add_child(selector)
	var reading := FacilityWidgets.body_label("")
	reading.name = "SavedBuildReading"
	content.add_child(reading)
	var show_reading := func(index: int) -> void:
		var record: Dictionary = saved[index]
		reading.text = "Saved trial → This build\nArrows per hit (R)  %s → %s\nLast generation  %d → %d\nExpected hits  %s → %s\nThese estimates count arrow hits. Damage varies by target." % [
			record.R, current.R, record.g, current.g, record.hits, current.hits,
		]
	selector.item_selected.connect(show_reading)
	selector.select(0)
	show_reading.call(0)


## The comparable fields of one record stored under its own fingerprint, or empty
## when identity, R, g or the expected hit count is missing or malformed. An
## integral float g is accepted because a reloaded save carries JSON numbers.
func _comparison_record(value: Variant, fingerprint: String) -> Dictionary:
	if fingerprint.is_empty() or not value is Dictionary:
		return {}
	var report: Dictionary = value
	var identity: Variant = report.get("build_fingerprint")
	if not identity is String or identity != fingerprint:
		return {}
	var ratio: Variant = report.get("R", report.get("r"))
	var generation: Variant = report.get("g")
	var hits: Variant = report.get("event_count_display")
	if not FacilityItemText.is_number(ratio) or not is_finite(float(ratio)) or float(ratio) < 0.0:
		return {}
	if not FacilityItemText.is_number(generation) or not is_finite(float(generation)) or float(generation) < 0.0 or float(generation) != floorf(float(generation)):
		return {}
	if not hits is String or String(hits).strip_edges().is_empty():
		return {}
	var chance: Variant = report.get("p")
	var arrows := Labels.branches(chance,ratio)
	return {"R": FacilityItemText.format_value(float(ratio)), "g": int(generation), "hits": String(hits).strip_edges(),
		"branches":arrows,"p":float(chance) if arrows>0 else -1.0}


func _build_experiment(panel: VBoxContainer, resolved: Dictionary) -> void:
	var heading: Label = FacilityWidgets.heading_label("Iven’s workbench")
	heading.name = "ArrowWorkbench"
	heading.add_theme_color_override("font_color", Color("f7bd6e"))
	panel.add_child(heading)
	var tip := "Raise Arrow Speed or Chain Duration to fit in more turns."
	if "breedable_event" not in resolved.connected_interfaces:
		tip = "Try the Split gloves from Main 03 with the Mark ring from Main 05."
	elif "branch_target_history" not in resolved.connected_interfaces:
		tip = "Add the Mark ring from Main 05 to let Split branch."
	elif Reports.experiment(resolved,false,false,false).ratio <= 1.0:
		tip = "With both effects, raise Chain Chance above 50% to grow."
	panel.add_child(FacilityWidgets.note_label(tip))
	var choices := HFlowContainer.new()
	choices.add_theme_constant_override("h_separation", 10)
	panel.add_child(choices)
	var buttons: Array[Button] = []
	var current := float(resolved.final_parameters.p)
	var preview := tr("100% · Max") if current>=1.0 else Practice.chance_change(current)
	for option in [["Chance","Chain Chance  "+preview],["Speed","Arrow Speed +10%"],["Lifetime","Chain Duration +12%"]]:
		var button := CheckBox.new()
		_screen.style_check(button)
		button.name = "Try" + option[0]
		button.text = option[1]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if option[0]=="Chance" and current>=1.0:
			UiKit.set_action_disabled(button,true)
		button.custom_minimum_size.x = 245.0 if buttons.is_empty() else 186.0
		choices.add_child(button)
		buttons.append(button)
	var reading := FacilityWidgets.body_label("")
	reading.name = "ExperimentReading"
	panel.add_child(reading)
	for button in buttons:
		button.pressed.connect(_refresh_experiment.bind(resolved, buttons, reading))
	_refresh_experiment(resolved, buttons, reading)


func _refresh_experiment(resolved: Dictionary, buttons: Array[Button], reading: Label) -> void:
	var original := Reports.experiment(resolved, false, false, false)
	var trial := Reports.experiment(resolved, buttons[0].button_pressed, buttons[1].button_pressed, buttons[2].button_pressed)
	for button in buttons:
		button.add_theme_color_override("font_color", Color("78ebd4") if button.button_pressed else Color("efddbe"))
		button.add_theme_color_override("font_pressed_color", Color("78ebd4"))
	reading.add_theme_color_override("font_color", Color("78ebd4") if trial.ratio > 1.0 else Color("ffd58d"))
	reading.text = tr("Arrows per hit  %s → %s   ·   Last generation  %d → %d\nExpected hits  %s → %s") % [
		String.num(original.ratio, 4), String.num(trial.ratio, 4), original.turns, trial.turns,
		original.expected, trial.expected,
	]


func _training_card(parent: Container, title_text: String, value_text: String, _focused: bool, node_name: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = node_name
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", FacilityWidgets.plain_cell_box())
	parent.add_child(card)
	var compact := node_name in ["TrainingConclusionCard", "TrainingMissingCard"] and value_text.length() < 17
	var content: BoxContainer = HBoxContainer.new() if compact else VBoxContainer.new()
	content.add_theme_constant_override("separation", 12 if compact else 4)
	card.add_child(content)
	var caption: Label = FacilityWidgets.note_label(title_text)
	var value: Label = FacilityWidgets.body_label(value_text)
	if compact:
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.add_theme_color_override("font_color", Color("8de9d3"))
	content.add_child(caption)
	content.add_child(value)
	return card


## The page's reference layer: the complete public parameters, the build fingerprint
## and the raw report line, which carries the seed, the complete generational string
## and every untranslated field. It is folded by default and owns its own toggle, so
## unfolding the loadout's detail block never unfolds this one. Nothing is removed
## from the page: the surface states the conclusion, the fold keeps the evidence.
func _build_training_details(resolved: Dictionary, training: Dictionary, fingerprint: String, verified: bool) -> void:
	var section: VBoxContainer = _screen.section("Reference Data", "TrainingReferenceData")
	var toggle := Button.new()
	toggle.name = "TrainingDetailsToggle"
	toggle.text = "Hide Training Details" if _screen.training_details_open else "Show Training Details (Final Stats / Full Curve)"
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.pressed.connect(_on_training_details_toggled)
	section.add_child(toggle)
	if not _screen.training_details_open:
		return
	var parameters := UiKit.as_dictionary(resolved.get("final_parameters", {}))
	var parameter_lines: Array[String] = []
	for parameter in PlayerReadableBuildScript.PARAMETER_ORDER:
		parameter_lines.append(_screen.readable_build.format_parameter(parameter, parameters.get(parameter, null)))
	FacilityWidgets.fact_label(section, "Final Stats", "  ·  ".join(parameter_lines))
	FacilityWidgets.fact_label(section, "Linked Effects", FacilityItemText.training_interface_text(resolved.get("connected_interfaces", [])))
	FacilityWidgets.fact_label(section, "Missing Effects", FacilityItemText.training_interface_text(resolved.get("missing_interfaces", [])))
	section.add_child(FacilityWidgets.body_label(FacilityItemText.training_report_text(training, fingerprint, verified)))


func _on_training_details_toggled() -> void:
	_screen.training_details_open = not _screen.training_details_open
	if _screen.built:
		_screen.apply_presentation()


## The generational trace of the matching report and nothing else. No report, a
## report from another build, or an unverified build leaves the page with its text
## only: an earlier valid curve is never redrawn as if it were the current one.
func _add_growth_trace(parent: Container, matched: Dictionary) -> void:
	if matched.is_empty():
		return
	var points := FacilityItemText.growth_curve_points(matched.get("growth_curve", []))
	if points.size() < 2:
		return
	var trace := TrainingTraceViewScript.new()
	trace.name = "TrainingGrowthTrace"
	parent.add_child(trace)
	trace.present(points)
	_screen.training_trace = trace
	var axis: Label = FacilityWidgets.note_label(trace.axis_caption())
	axis.name = "TrainingGrowthTraceAxis"
	parent.add_child(axis)
	# The trace always draws every point of the reading line; only its labels thin out
	# when they would collide, so the rule is stated instead of implied.
	parent.add_child(FacilityWidgets.note_label("The curve retains every sample from this trial."))


## The generational trace the training page really drew, for tests and the report.
func training_trace_report() -> Dictionary:
	if _screen.training_trace == null:
		return {"present": false, "drawing": false}
	var report: Dictionary = _screen.training_trace.trace_report()
	report["present"] = true
	return report


## The training page only consumes the snapshot's resolved_build plus the
## training verification/report fields. It never reads available_builds,
## last_result, or the profile, and it never recomputes a Build.
func _training_resolved_build() -> Dictionary:
	var value: Variant = _screen.facility_data.get("resolved_build", null)
	if not value is Dictionary:
		return {}
	var resolved: Dictionary = value
	if not bool(resolved.get("ok", true)):
		return {}
	if String(resolved.get("build_fingerprint", "")).strip_edges().is_empty():
		return {}
	return resolved
