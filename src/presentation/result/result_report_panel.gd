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

const ShotGraph := preload("res://src/presentation/result/shot_graph.gd")
const LastHit := preload("res://src/presentation/result/last_hit.gd")
const LostGear := preload("res://src/presentation/result/lost_gear.gd")
const Plate := preload("res://src/presentation/result/settlement_plate.gd")
const Inset := preload("res://src/presentation/result/reward_inset.gd")
const Skills := preload("res://src/presentation/combat_skill_icons.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const SEAL := preload("res://art/production/p1/northstar_v01/sunpin.png")
const TITLE_TEXT := "Contract Results"
const REPORT_DETAIL_TEXT := "Details"
const REPORT_HIDE_TEXT := "Hide Battle Report"

var diagnosis_label: Label
var report_label: Label
var run_facts_label: Label

var _growth_label: Label
var _title_label: Label
var _subtitle_label: Label
var _crest: TextureRect
var _record: HBoxContainer
var _record_mark: TextureRect
var _plate: Plate
var _unlock: TextureRect
var _metric_labels: Dictionary = {}
var _metric_values: Dictionary = {}
var _metric_tiles: Dictionary = {}
var _report_detail_button: Button
var _metrics_grid: GridContainer
var _report_illustration: Control
var _lost: LostGear
var _report_scroll: ScrollContainer
var _next_step_label: Label
var _route_view: Control
var _room_progress: ProgressBar
var _evidence_grid: GridContainer
var _evidence_bodies := {}
var _evidence_marks := {}
var _evidence_titles := {}
var _arrow_summary: Label
var _shot_graph: ShotGraph


func build_header(root: Control) -> void:
	var header := VBoxContainer.new()
	header.name = "ResultHeader"
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 16)
	header.add_child(title_row)
	var crest := TextureRect.new()
	_crest = crest
	crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	_lost = LostGear.new()
	title_row.add_child(_lost)
	_growth_label = Label.new()
	_growth_label.name = "CharacterGrowthSummary"
	_growth_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_growth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_growth_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_growth_label.add_theme_font_size_override("font_size", ResultWidgetsScript.SECONDARY_FONT_SIZE)
	_growth_label.add_theme_color_override("font_color", ResultWidgetsScript.GOLD)
	_growth_label.visible = false
	title_row.add_child(_growth_label)
	_unlock = ResultWidgetsScript.icon_node(null,false)
	_unlock.name = "TechniqueUnlock"
	_unlock.custom_minimum_size = Vector2(48,48)
	_unlock.hide()
	title_row.add_child(_unlock)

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
		_metric_labels[key] = label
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
	_next_step_label.visible = not _next_step_label.text.is_empty() and not value
	_record.visible = _arrow_summary.visible and not value
	_shot_graph.close()
	_shot_graph.visible = not _shot_graph.summary.text.is_empty() and not value
	_evidence_grid.visible = value
	_report_illustration.visible = not value
	for body in _evidence_bodies.values():
		(body as Label).visible = value
	_report_scroll.scroll_vertical = 0
	_report_detail_button.text = REPORT_HIDE_TEXT if value else REPORT_DETAIL_TEXT


func dismiss_disclosure() -> bool:
	if _shot_graph.close():
		_shot_graph.grab_focus()
		return true
	if not _evidence_grid.visible:
		return false
	set_report_detail_visible(false)
	_report_detail_button.grab_focus()
	return true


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
	_record = HBoxContainer.new()
	_record.name = "BestFlight"
	_record.add_theme_constant_override("separation",9)
	column.add_child(_record)
	_record_mark = ResultWidgetsScript.icon_node(Enamel.get_icon("star"),false)
	_record.add_child(_record_mark)
	_arrow_summary = ResultWidgetsScript.report_note("")
	_arrow_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_arrow_summary.add_theme_font_size_override("font_size",22)
	_arrow_summary.name = "ArrowSummary"
	_arrow_summary.add_theme_color_override("font_color", ShellThemeScript.AMBER)
	_record.add_child(_arrow_summary)
	_shot_graph = ShotGraph.new()
	column.add_child(_shot_graph)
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
	_plate = Plate.new()
	_report_illustration.add_child(_plate)
	_shot_graph.mount(_report_illustration)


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
	_record.visible = _arrow_summary.visible and not _evidence_grid.visible
	_evidence_bodies.unverified.tooltip_text = ""
	_evidence_titles.next.text = "Next Step"
	_evidence_titles.bottleneck.text = "Last hit" if result.get("outcome")=="defeat" else "Hazard Notes"
	_evidence_titles.observed.text = "This Run's Performance" if run.is_empty() else "Arrow hits"
	_evidence_titles.unverified.text = "Build Progress" if run.is_empty() else "Chain ends"
	if not run.is_empty():
		_arrow_summary.text = ArrowNotes.headline(run)
		_arrow_summary.mouse_filter = Control.MOUSE_FILTER_PASS
		_arrow_summary.tooltip_text = ArrowNotes.GENERATION if run.peak<=1 else ArrowNotes.SIMULTANEOUS
		var best: bool = run.peak>1 and run.peak>run.previous_peak
		_record_mark.texture = Enamel.get_icon("star") if best else Skills.emblem("piercing_arrow",32)
		_arrow_summary.add_theme_color_override("font_color",Color("ffd589") if best else Color("a7f0df"))
		_evidence_bodies.observed.text = ArrowNotes.performance(run)
		_evidence_bodies.observed.tooltip_text = _evidence_bodies.observed.text
		_evidence_bodies.unverified.text = ArrowNotes.endings(run)
	_present_shot(ArrowNotes.best_shot(result,run))
	_offer_observation(result,run)
	var mode := ResultTextScript.first_text([result.get("mode", ""), contract.get("mode", "")])
	var contract_name := ResultTextScript.first_text([contract.get("name", ""), contract.get("title", ""),
		result.get("contract_id", ""), contract.get("contract_id", "")])
	contract_name = String(ContractTitles.get(contract_name, contract_name))
	var context: Array[String] = []
	if contract_name.ends_with(" · AUTO") and mode.to_upper()=="AUTO":
		mode = ""
	var reward_name := ResultTextScript.first_reward_headline(result).strip_edges()
	if result.get("expedition",false) and "first_reward_tags" in result:
		if "breeding_split_item" in result.first_reward_tags or "pack_hunt_mark_item" in result.first_reward_tags:
			reward_name = "First-clear reward"
		elif "hunter_mark_skill" in result.first_reward_tags:
			reward_name = "Equipment comparison unlocked" if "equipment_compare_unlock" in result.first_reward_tags else ""
		elif "dash_skill" in result.first_reward_tags:
			reward_name = ""
		elif "early_campaign_complete" in result.first_reward_tags:
			reward_name = ""
	for value in [contract_name, mode, reward_name]:
		if not value.is_empty():
			context.append(String(TranslationServer.translate(value)))
	if result.has("hunt_rank"):
		var rank := int(result.hunt_rank)
		context.append(String(TranslationServer.translate("Rank %d/3")) % rank)
		if result.get("outcome") == "victory":
			context.append(String(TranslationServer.translate("Next rank unlocked" if rank < 3 else "Hunt mastered")))
	# On a mixed receipt, the gear fills the main column and a wrapped
	# dodge tip can leave too little room for an opponent portrait.
	var hit := LastHit.record(result)
	if not hit.is_empty() and result.get("expedition",false) and not ResultTextScript.equipment_entries(result,UiKit.as_dictionary(result.get("rewards",{}))).is_empty():
		var who := tr(LastHit.opponent(hit.source,hit))
		var how := tr(LastHit.move_name(hit))
		var blow := who+"   ·   "+how if who!=how else who
		context.append(tr("Last hit")+"   "+blow+"   ·   "+tr("%s damage")%LastHit.HudText.plain_number(hit.damage))
	_subtitle_label.text = " · ".join(context)
	_subtitle_label.visible = not context.is_empty()

	var growth := UiKit.as_dictionary(result.get("character_growth", {}))
	var earned_xp := int(growth.get("experience_delta", 0))
	_lost.present(result)
	_growth_label.visible = earned_xp > 0
	_unlock.hide()
	if not _growth_label.visible:
		return
	var level_before := int(growth.get("level_before", 1))
	var level_after := int(growth.get("level_after", 1))
	var level := "Lv.%d → %d" % [level_before, level_after] if level_before < level_after else "Lv.%d" % level_after
	_growth_label.text = String(TranslationServer.translate("XP +%d   %s" % [earned_xp, level]))
	for key in RangerSkillRules.TECHNIQUES:
		var rule: Dictionary = RangerSkillRules.TECHNIQUES[key]
		if level_before < rule.level and level_after >= rule.level:
			_unlock.texture = Skills.emblem(key,58)
			_unlock.show()
			_growth_label.text += "   · %s  [%s]" % [tr(rule.title), rule.key]
	var talent_points := int(growth.get("talent_points_delta", 0))
	if talent_points > 0:
		_growth_label.text += String(TranslationServer.translate("   Talent Points +%d" % talent_points))


func _present_shot(shot: Dictionary) -> void:
	_shot_graph.present(shot,_evidence_grid.visible)
	if not shot.is_empty():
		_evidence_bodies.observed.text += "\n"+tr("Best shot  ·  %s hits") % ArrowNotes.Count.compact(shot.hits)
		_evidence_bodies.observed.tooltip_text += "\n"+_shot_graph.accessibility_name


# The highest count is a recorded volley, independent of the growth
# prediction. Frame the next change as an experiment the player can try.
func _offer_observation(result: Dictionary, run: Dictionary) -> void:
	if not result.get("expedition",false):
		return
	if result.get("outcome")=="defeat":
		var hit := LastHit.record(result)
		var fact := LastHit.details(result,hit)
		_evidence_bodies.bottleneck.text = fact
		_evidence_bodies.bottleneck.tooltip_text = fact
		var idea := LastHit.idea(result,hit)
		_evidence_titles.next.text = "Try next"
		if idea.is_empty() and hit.get("source")=="threshold_colossus" and hit.get("site","")=="":
			_evidence_titles.next.text = "Attack order"
			var order := PackedStringArray()
			for attack in LastHit.MOVES.threshold_colossus:
				order.append("%d   %s"%[order.size()+1,tr(LastHit.Status.ATTACK_NAMES[attack])])
			idea = "\n".join(order)
		_evidence_bodies.next.text = idea if not idea.is_empty() else Inset.recovery_hint(result)
		return
	if run.is_empty():
		return
	if not UiKit.as_dictionary(result.get("primary_bottleneck",{})).is_empty():
		return
	_evidence_titles.bottleneck.text = "Largest group"
	_evidence_bodies.bottleneck.text = tr("This run  %d\nPrevious best  %d") % [run.peak,run.previous_peak]
	var speed := ResultTextScript.speed_goals(result)
	if speed.y>0:
		_evidence_bodies.bottleneck.text += "\n" + tr("Speed goals  %d / %d")%[speed.x,speed.y]
	if result.get("outcome")=="final_victory" or ResultTextScript.is_first_proxy_unlock(result,UiKit.as_dictionary(result.get("rewards",{}))):
		return
	_evidence_titles.next.text = "Try next"
	var tags := UiKit.as_array(result.get("first_reward_tags",[]))
	if "breeding_split_item" in tags:
		_evidence_bodies.next.text = "Compare the new gloves at Loadout."
	elif "pack_hunt_mark_item" in tags:
		_evidence_bodies.next.text = "Try the ring with Split Shot at Iven’s Range."
	elif run.blocked>0 and (run.hits==0 or run.blocked>=maxi(run.expired,maxi(run.failed,run.lost))):
		_evidence_bodies.next.text = "Compare the same build against unshielded foes." if result.get("mode")=="Auto" else "Wait for the shield to drop before firing."
	elif run.expired>0 and run.expired>=maxi(run.failed,run.lost):
		_evidence_bodies.next.text = "Raise Chain Duration at Iven’s Range."
	elif run.lost>run.failed:
		_evidence_bodies.next.text = "Try more Range to reach the next foe." if result.get("mode")=="Auto" else "Fire into a group, or add Range."
	else:
		_evidence_bodies.next.text = "Look for gear with Chain Chance."


func apply_evidence(result: Dictionary) -> void:
	_plate.present(result)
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
	_evidence_bodies.unverified.text = "Test how your arrows grow at Iven’s Range." if result.get("expedition",false) else "This run settles combat and loot only.\nVisit Training for build growth conclusions."
	# For the road, apply_locale composes the hit and advice independently.
	if result.get("expedition",false) and result.get("outcome")=="defeat":
		_evidence_marks.bottleneck.set_warning(true)
		return
	var diagnosis := ResultTextScript.defeat_diagnosis_text(result)
	var bottleneck := UiKit.as_dictionary(result.get("primary_bottleneck", {})) if not diagnosis.is_empty() else {}
	var title := String(bottleneck.get("title", "")).strip_edges()
	var action := String(bottleneck.get("action", "")).strip_edges()
	var failure_reason := ResultTextScript.first_text([result.get("failure_reason", "")])
	var source := ResultTextScript.failure_source_text(failure_reason) if not failure_reason.is_empty() else ResultTextScript.first_text([result.get("error", "")])
	_evidence_bodies.bottleneck.text = title if not title.is_empty() else "No clear combat bottleneck was found this run."
	if not source.is_empty() and title.is_empty():
		_evidence_bodies.bottleneck.text = source if not failure_reason.is_empty() else "This run ended before completion."
	_evidence_bodies.bottleneck.tooltip_text = diagnosis + "\n" + source + "\n" + ResultTextScript.defeat_report_text(result)
	_evidence_marks.bottleneck.set_warning(not title.is_empty() or not failure_reason.is_empty())
	if not action.is_empty():
		_evidence_bodies.next.text = action
	elif String(result.get("outcome", "")) == "final_victory":
		_evidence_bodies.next.text = "This journey is complete.\nView the epilogue to look back."
	elif ResultTextScript.is_first_proxy_unlock(result, UiKit.as_dictionary(result.get("rewards", {}))):
		_evidence_bodies.next.text = "Choose the Auto Trial at the East Gate." if ResultTextScript.starter_ready(result,UiKit.as_dictionary(result.get("rewards",{}))) else "Check your cores at the Proxy Bay."
	else:
		_evidence_bodies.next.text = "Sort your gear in Loadout. Try a new build at Iven’s Range." if result.get("expedition",false) else "Return to Hearthside to sort equipment,\nor visit Training to keep studying your build."

## Preserve reported readings, including zero, and hide fields absent from the receipt.
func apply_metrics(result: Dictionary, outcome: String) -> void:
	var road: bool = result.get("expedition", false)
	_metrics_grid.columns = 2 if road else ResultWidgetsScript.METRIC_COLUMNS
	var run := ArrowNotes.readings(result)
	var won := outcome in ["victory","final_victory"]
	var omit_outcome := road and run.is_empty() and (won or outcome=="defeat")
	if omit_outcome:
		_metrics_grid.columns = 3
	_crest.texture = SEAL if won else Enamel.get_icon("light")
	_crest.custom_minimum_size = Vector2(144,54) if won else Vector2(54,54)
	_title_label.text = (ResultTextScript.reading_text("outcome",result) if won else "Defeat") if road and (won or outcome=="defeat") else TITLE_TEXT
	_title_label.add_theme_color_override("font_color",Color("ffdf9f") if won else Color("f9cdbe"))
	_metric_labels.outcome.text = "Result"
	_metric_labels.elapsed.text = "Time" if road else "Actual Time"
	_metric_labels.casts.text = "Shots fired" if road and not run.is_empty() else "Casts"
	for metric_value in ResultTextScript.METRICS:
		var metric: Dictionary = metric_value
		var key := String(metric["key"])
		var reading := ResultTextScript.reading_text(key, result)
		if key in ["outcome","casts"]:
			var title: Label = _metric_labels[key]
			var amount: Label = _metric_values[key]
			title.tooltip_text = ""
			amount.tooltip_text = ""
			if road and not run.is_empty():
				if key == "outcome":
					title.text = "Arrow hits"
					title.tooltip_text = ArrowNotes.HITS
					reading = ArrowNotes.Count.compact(run.hits)
				else:
					title.tooltip_text = ArrowNotes.SHOTS
					reading = ArrowNotes.Count.compact(run.shots)
				title.mouse_filter = Control.MOUSE_FILTER_PASS
				amount.mouse_filter = Control.MOUSE_FILTER_PASS
				amount.tooltip_text = title.tooltip_text
		set_metric(key, reading if not reading.is_empty() else "—", ResultTextScript.metric_color(key, outcome), not reading.is_empty() and not (omit_outcome and key=="outcome"))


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
	if result.get("expedition",false) and outcome in ["defeat","error"]:
		_next_step_label.text = Inset.recovery_hint(result) if outcome=="defeat" and not ResultTextScript.equipment_entries(result,UiKit.as_dictionary(result.get("rewards",{}))).is_empty() else ""
	_next_step_label.visible = not _next_step_label.text.is_empty()
