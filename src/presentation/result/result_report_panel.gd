class_name ResultReportPanel
extends RefCounted
## Builds the pinned header and secondary battle report.

const ShellThemeScript = preload("res://src/presentation/shell_theme.gd")
const ReportEvidenceMarkScript = preload("res://src/presentation/report_evidence_mark.gd")
const SettlementRouteViewScript = preload("res://src/presentation/settlement_route_view.gd")
const ContractTitles = preload("res://src/presentation/contract_screen.gd").NODE_TITLES
const ArrowNotes := preload("res://src/presentation/arrow_notes.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const ResultTextScript = preload("res://src/presentation/result/result_text.gd")
const Engraving := preload("res://src/presentation/result/result_engraving.gd")
const ResultWidgetsScript = preload("res://src/presentation/result/result_widgets.gd")

const TITLE_TEXT := "Contract Results"
const REPORT_DETAIL_TEXT := "Details"
const REPORT_HIDE_TEXT := "Hide Battle Report"

var diagnosis_label: Label
var report_label: Label
var run_facts_label: Label

var _growth_label: Label
var _title_label: Label
var _subtitle_label: Label
var _metric_values: Dictionary = {}
var _metric_tiles: Dictionary = {}
var _report_detail_button: Button
var _metrics_grid: GridContainer
var _report_illustration: Control
var _report_scroll: ScrollContainer
var _next_step_label: Label
var _route_view: Control
var _room_progress: ProgressBar
var _evidence_grid: GridContainer
var _evidence_bodies := {}
var _evidence_marks := {}
var _evidence_titles := {}
var _arrow_summary: Label


func build_header(root: Control) -> void:
	var header := VBoxContainer.new()
	header.name = "ResultHeader"
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 16)
	header.add_child(title_row)
	var crest := TextureRect.new()
	crest.texture = ShellThemeScript.crafted_texture("crest")
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.custom_minimum_size = Vector2(54, 54)
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(crest)
	_title_label = Label.new()
	_title_label.name = "ResultTitle"
	_title_label.text = TITLE_TEXT
	_title_label.add_theme_font_size_override("font_size", ResultWidgetsScript.TITLE_FONT_SIZE)
	_title_label.add_theme_font_override("font", ShellThemeScript.ui_font())
	_title_label.add_theme_color_override("font_color", ShellThemeScript.BONE)
	title_row.add_child(_title_label)
	_growth_label = Label.new()
	_growth_label.name = "CharacterGrowthSummary"
	_growth_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_growth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_growth_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_growth_label.add_theme_font_size_override("font_size", ResultWidgetsScript.SECONDARY_FONT_SIZE)
	_growth_label.add_theme_color_override("font_color", ResultWidgetsScript.GOLD)
	_growth_label.visible = false
	title_row.add_child(_growth_label)

	_subtitle_label = ResultWidgetsScript.report_note("")
	_subtitle_label.name = "ResultSubtitle"
	_subtitle_label.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	header.add_child(_subtitle_label)
	header.add_spacer(false)
	header.add_child(ResultWidgetsScript.rule())


func _build_metrics(parent: Control) -> void:
	var grid := GridContainer.new()
	_metrics_grid = grid
	grid.name = "ResultMetrics"
	grid.columns = ResultWidgetsScript.METRIC_COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	for metric_value in ResultTextScript.METRICS:
		var metric: Dictionary = metric_value
		var key := String(metric["key"])
		var tile := Engraving.new(Engraving.Kind.METRIC, Vector4(10, 4, 10, 4))
		tile.name = "MetricTile_%s" % key
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(tile)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		tile.add_child(column)
		var label := Label.new()
		label.text = String(metric["label"])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", ResultWidgetsScript.METRIC_LABEL_FONT_SIZE)
		label.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
		column.add_child(label)
		var value := Label.new()
		value.name = "MetricValue_%s" % key
		value.theme_type_variation = "DataLabel"
		value.text = "—"
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.add_theme_font_size_override("font_size", ResultWidgetsScript.METRIC_VALUE_FONT_SIZE)
		value.add_theme_color_override("font_color", ShellThemeScript.BONE)
		column.add_child(value)
		_metric_tiles[key] = tile
		_metric_values[key] = value


func set_report_detail_visible(value: bool) -> void:
	if _metrics_grid == null or _evidence_grid == null:
		return
	_metrics_grid.visible = not value
	_next_step_label.visible = not _next_step_label.text.is_empty() and not (value and _arrow_summary.visible)
	_evidence_grid.visible = value
	_report_illustration.visible = not value
	for body in _evidence_bodies.values():
		(body as Label).visible = value
	_report_scroll.scroll_vertical = 0
	_report_detail_button.text = REPORT_HIDE_TEXT if value else REPORT_DETAIL_TEXT


func _on_report_detail_pressed() -> void:
	set_report_detail_visible(not _evidence_grid.visible)


func build(parent: Control) -> void:
	var panel := Engraving.new(Engraving.Kind.REPORT, ResultWidgetsScript.LANE_PADDING)
	panel.name = "ReportPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	layout.add_child(header)
	var title := ResultWidgetsScript.section("Battle Report", "journal")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(title)
	_report_detail_button = Button.new()
	ResultWidgetsScript.style_link(_report_detail_button)
	_report_detail_button.name = "ReportDetailButton"
	_report_detail_button.text = REPORT_DETAIL_TEXT
	_report_detail_button.tooltip_text = "Battle Report Details"
	_report_detail_button.add_theme_font_size_override("font_size", ResultWidgetsScript.SECONDARY_FONT_SIZE)
	_report_detail_button.pressed.connect(_on_report_detail_pressed)
	header.add_child(_report_detail_button)

	_report_scroll = ScrollContainer.new()
	_report_scroll.name = "CurrentRunScroll"
	_report_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_report_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ShellThemeScript.hide_passive_scrollbar_chrome(_report_scroll)
	layout.add_child(_report_scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	_report_scroll.add_child(column)
	_build_metrics(column)
	_arrow_summary = ResultWidgetsScript.report_note("")
	_arrow_summary.name = "ArrowSummary"
	_arrow_summary.add_theme_color_override("font_color", ShellThemeScript.AMBER)
	column.add_child(_arrow_summary)
	_room_progress = ProgressBar.new()
	_room_progress.name = "RoomCompletionBar"
	_room_progress.custom_minimum_size = Vector2(0, 6)
	_room_progress.show_percentage = false
	_room_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_room_progress.add_theme_stylebox_override("background", ResultWidgetsScript.surface(
		Color("211d18"), ResultWidgetsScript.PANEL_EDGE, Vector4.ZERO))
	_room_progress.add_theme_stylebox_override("fill", ResultWidgetsScript.surface(
		Color("866c43"), Color("c4a76a"), Vector4.ZERO))
	column.add_child(_room_progress)
	_route_view = SettlementRouteViewScript.new()
	_route_view.name = "SettlementRoute"
	column.add_child(_route_view)
	_next_step_label = ResultWidgetsScript.report_note("")
	_next_step_label.name = "NextStepLabel"
	_next_step_label.add_theme_color_override("font_color", ShellThemeScript.AMBER)
	column.add_child(_next_step_label)
	# Full original copy remains in the disclosure block; stable accessors keep
	# serving it without making the visible report a wall of raw fields.
	diagnosis_label = Label.new()
	diagnosis_label.name = "BossDiagnosis"
	diagnosis_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diagnosis_label.add_theme_color_override("font_color", ShellThemeScript.WARNING)
	diagnosis_label.visible = false
	report_label = Label.new()
	report_label.name = "BattleReport"
	report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	report_label.visible = false
	run_facts_label = Label.new()
	run_facts_label.name = "RunFacts"
	run_facts_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	run_facts_label.visible = false
	for label in [diagnosis_label,report_label,run_facts_label]:
		column.add_child(label)
	_build_evidence_cards(column)
	_evidence_grid.visible = false
	_report_illustration = Control.new()
	_report_illustration.name = "SettlementRewardIllustration"
	_report_illustration.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_report_illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_report_illustration.clip_contents = true
	column.add_child(_report_illustration)
	var illustration := TextureRect.new()
	illustration.texture = ShellThemeScript.reward_art()
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	illustration.modulate = Color(0.84, 0.80, 0.75)
	illustration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_report_illustration.add_child(illustration)
	var frame := Engraving.new(Engraving.Kind.FRAME)
	illustration.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Extra artwork uses spare space only; dense reports keep their full reading area.
	_report_illustration.resized.connect(func(): illustration.visible = _report_illustration.size.y >= 72)


func _build_evidence_cards(parent: Control) -> void:
	_evidence_grid = GridContainer.new()
	_evidence_grid.name = "ReportEvidenceCards"
	_evidence_grid.columns = 2
	_evidence_grid.add_theme_constant_override("h_separation", 12)
	_evidence_grid.add_theme_constant_override("v_separation", 12)
	parent.add_child(_evidence_grid)
	for row in [["observed","This Run's Performance"],["unverified","Build Progress"],["bottleneck","Hazard Notes"],["next","Next Step"]]:
		var panel := Engraving.new(Engraving.Kind.METRIC, Vector4(8, 5, 8, 5))
		panel.name = "EvidenceCard_" + row[0]
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_evidence_grid.add_child(panel)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		panel.add_child(column)
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation",8)
		column.add_child(header)
		var mark := ReportEvidenceMarkScript.new()
		mark.name = "EvidenceMark_" + row[0]
		mark.kind = row[0]
		header.add_child(mark)
		_evidence_marks[row[0]] = mark
		var title := ResultWidgetsScript.heading(row[1])
		_evidence_titles[row[0]] = title
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(title)
		var body := ResultWidgetsScript.report_note("")
		body.name = "EvidenceBody_" + row[0]
		body.visible = false
		column.add_child(body)
		_evidence_bodies[row[0]] = body


func set_metric(key: String, text_value: String, color: Color, visible: bool = true) -> void:
	var value: Label = _metric_values.get(key, null)
	var tile: Control = _metric_tiles.get(key, null)
	if tile != null:
		tile.visible = visible
	if value == null:
		return
	value.text = text_value
	value.add_theme_color_override("font_color", color)


func apply_locale(result: Dictionary, contract: Dictionary) -> void:
	var run := ArrowNotes.readings(result)
	_arrow_summary.visible = not run.is_empty()
	_evidence_titles.observed.text = "This Run's Performance" if run.is_empty() else "Arrow hits"
	_evidence_titles.unverified.text = "Build Progress" if run.is_empty() else "Chain ends"
	if not run.is_empty():
		_arrow_summary.text = ArrowNotes.headline(run)
		_evidence_bodies.observed.text = ArrowNotes.performance(run)
		_evidence_bodies.observed.tooltip_text = _evidence_bodies.observed.text
		_evidence_bodies.unverified.text = ArrowNotes.endings(run)
	var mode := ResultTextScript.first_text([result.get("mode", ""), contract.get("mode", "")])
	var contract_name := ResultTextScript.first_text([contract.get("name", ""), contract.get("title", ""),
		result.get("contract_id", ""), contract.get("contract_id", "")])
	contract_name = String(ContractTitles.get(contract_name, contract_name))
	var context: Array[String] = []
	for value in [contract_name, mode, ResultTextScript.first_reward_headline(result).strip_edges()]:
		if not value.is_empty():
			context.append(String(TranslationServer.translate(value)))
	if result.has("hunt_rank"):
		var rank := int(result.hunt_rank)
		context.append(String(TranslationServer.translate("Rank %d/3")) % rank)
		if result.get("outcome") == "victory":
			context.append(String(TranslationServer.translate("Next rank unlocked" if rank < 3 else "Hunt mastered")))
	_subtitle_label.text = " · ".join(context)
	_subtitle_label.visible = not context.is_empty()

	var growth := UiKit.as_dictionary(result.get("character_growth", {}))
	var earned_xp := int(growth.get("experience_delta", 0))
	_growth_label.visible = earned_xp > 0
	if not _growth_label.visible:
		return
	var level_before := int(growth.get("level_before", 1))
	var level_after := int(growth.get("level_after", 1))
	var level := "Lv.%d → %d" % [level_before, level_after] if level_before < level_after else "Lv.%d" % level_after
	_growth_label.text = String(TranslationServer.translate("XP +%d   %s" % [earned_xp, level]))
	for rule: Dictionary in RangerSkillRules.TECHNIQUES.values():
		if level_before < rule.level and level_after >= rule.level:
			_growth_label.text += "   ✦ %s  [%s]" % [tr(rule.title), rule.key]
	var talent_points := int(growth.get("talent_points_delta", 0))
	if talent_points > 0:
		_growth_label.text += String(TranslationServer.translate("   Talent Points +%d" % talent_points))


func apply_evidence(result: Dictionary) -> void:
	var route := ResultTextScript.reported_route_steps(result)
	_route_view.visible = not route.is_empty()
	_route_view.present(route)
	var total: Variant = ResultTextScript.reported_number(result,["room_count"])
	var completed: Variant = ResultTextScript.reported_number(result,["rooms_completed"])
	var valid := total != null and completed != null and is_finite(float(total)) and is_finite(float(completed))
	valid = valid and float(total) > 0 and float(completed) >= 0 and float(completed) <= float(total) and floorf(float(total)) == float(total) and floorf(float(completed)) == float(completed)
	_room_progress.visible = valid and not result.get("expedition", false)
	if valid:
		_room_progress.max_value = float(total)
		_room_progress.value = float(completed)
		_room_progress.tooltip_text = "Completed rooms / total contract rooms only; not a build score"
	var observed: Array[String] = []
	for pair in [["elapsed","Time"],["kills","Kills"],["casts","Casts"]]:
		var reading := ResultTextScript.reading_text(pair[0],result)
		if not reading.is_empty(): observed.append("%s %s" % [pair[1],reading])
	_evidence_bodies.observed.text = "\n".join(observed) if not observed.is_empty() else "No combat readings available. Missing values are not counted as zero."
	_evidence_bodies.observed.tooltip_text = "Actual recorded time, kills, and casts for this run."
	_evidence_bodies.unverified.text = "This run settles combat and loot only.\nVisit Training for build growth conclusions."
	var diagnosis := ResultTextScript.defeat_diagnosis_text(result)
	var bottleneck := UiKit.as_dictionary(result.get("primary_bottleneck", {})) if not diagnosis.is_empty() else {}
	var title := String(bottleneck.get("title", "")).strip_edges()
	var action := String(bottleneck.get("action", "")).strip_edges()
	var failure_reason := ResultTextScript.first_text([result.get("failure_reason", "")])
	var source := ResultTextScript.failure_source_text(failure_reason) if not failure_reason.is_empty() else ResultTextScript.first_text([result.get("error", "")])
	_evidence_bodies.bottleneck.text = title if not title.is_empty() else "No clear combat bottleneck was found this run."
	if not source.is_empty() and title.is_empty():
		_evidence_bodies.bottleneck.text += "\nThis run ended before completion."
	_evidence_bodies.bottleneck.tooltip_text = diagnosis + "\n" + source + "\n" + ResultTextScript.defeat_report_text(result)
	_evidence_marks.bottleneck.set_warning(not title.is_empty())
	if not action.is_empty():
		_evidence_bodies.next.text = action
	elif String(result.get("outcome", "")) == "final_victory":
		_evidence_bodies.next.text = "This journey is complete.\nView the epilogue to look back."
	elif ResultTextScript.is_first_proxy_unlock(result, UiKit.as_dictionary(result.get("rewards", {}))):
		_evidence_bodies.next.text = "Four Common cores obtained.\nInstall them in town to send your proxy out."
	else:
		_evidence_bodies.next.text = "Return to Hearthside to sort equipment,\nor visit Training to keep studying your build."

## Preserve reported readings, including zero, and hide fields absent from the receipt.
func apply_metrics(result: Dictionary, outcome: String) -> void:
	_metrics_grid.columns = 2 if result.get("expedition", false) else ResultWidgetsScript.METRIC_COLUMNS
	for metric_value in ResultTextScript.METRICS:
		var metric: Dictionary = metric_value
		var key := String(metric["key"])
		var reading := ResultTextScript.reading_text(key, result)
		set_metric(key, reading if not reading.is_empty() else "—", ResultTextScript.metric_color(key, outcome), not reading.is_empty())


## The folded battle copy behind the F10 accessors, then the visible evidence cards.
func apply_report(result: Dictionary, contract: Dictionary) -> void:
	diagnosis_label.text = ResultTextScript.defeat_diagnosis_text(result)
	report_label.text = ResultTextScript.defeat_report_text(result)
	run_facts_label.text = ResultTextScript.run_facts_text(result, contract)
	set_report_detail_visible(false)
	apply_evidence(result)
	apply_locale(result, contract)


func apply_follow_up(result: Dictionary, outcome: String, proxy_component_count: int) -> void:
	_next_step_label.text = ResultTextScript.follow_up_text(result, outcome, proxy_component_count)
	_next_step_label.visible = not _next_step_label.text.is_empty()
