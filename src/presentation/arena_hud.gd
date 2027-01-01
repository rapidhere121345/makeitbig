extends Control
## Arena HUD. The live snapshot drives health, threat cues and ability
## availability. The full statistics and proxy report remain accessible via Tab.

signal skill_one_requested
signal skill_two_requested
signal skill_three_requested
signal technique_requested(key: String)
signal dodge_requested
signal report_changed(visible: bool)
signal return_requested

const SpireStatus := preload("res://src/presentation/arena_hud/spire_status.gd")
const RoadSeal := preload("res://src/presentation/arena_hud/road_seal.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const OptionalClock := preload("res://src/presentation/arena_hud/optional_clock.gd")
const LiveReport := preload("res://src/presentation/arena_hud/live_report.gd")
const FoeHeading := preload("res://src/presentation/arena_hud/foe_heading.gd")
var _sight: FoeHeading
const ProofMarks := preload("res://src/presentation/proof_marks.gd")
var _proof_marks: ProofMarks
const GroundTerms := preload("res://src/presentation/arena_hud/ground_terms.gd")
const Offer := preload("res://src/presentation/arena_hud/shrine_offer.gd")
const BestShot := preload("res://src/presentation/arena_hud/best_shot.gd")
const Boon := preload("res://src/presentation/arena_hud/road_boon.gd")
const Meter := preload("res://src/presentation/arena_hud/engraved_meter.gd")
const Glyph := preload("res://src/presentation/hud_glyph.gd")
const StyleScript = preload("res://src/presentation/arena_hud/hud_style.gd")
const TextScript = preload("res://src/presentation/arena_hud/hud_text.gd")
const InterfaceScript = preload("res://src/presentation/arena_hud/hud_interface.gd")
const SkillCellsScript = preload("res://src/presentation/arena_hud/hud_skill_cells.gd")

const COLOR_NEUTRAL: Color = StyleScript.COLOR_NEUTRAL
const COLOR_BONE: Color = StyleScript.COLOR_BONE
const COLOR_AMBER: Color = StyleScript.COLOR_AMBER
const COLOR_WARNING: Color = StyleScript.COLOR_WARNING
const COLOR_PROXY: Color = StyleScript.COLOR_PROXY

## Mode chips. The mode is locked for the whole active battle, for Manual exactly as for
## AUTO, because a contract's instruction stream cannot be switched mid-fight; only AUTO
## also disables the manual skill keys. The concept writes the mode plainly and adds a
## lock mark, so neither state leans on colour alone (ART_BIBLE 12.2).
const MODE_MANUAL_LOCKED: String = "MANUAL [Locked]"
const MODE_AUTO_LOCKED: String = "AUTO [Locked]"

var _mode_lock: Control
var ui_font: FontFile
## Node construction, the four action cells and the style/label factories live in
## collaborators under src/presentation/arena_hud/; they write the widgets below
## onto this control and re-emit the cell presses through the signals above.
var _style: StyleScript = StyleScript.new(self)
var _cells = SkillCellsScript.new(self, _style)
var _interface = InterfaceScript.new(self, _style)
var _hero_level: Label
var _hero_health_label: Label
var _hero_health_bar: ProgressBar
var _hero_status_label: Label
var _resource_label: Label
var _boon: Boon
var _best_shot: BestShot
var _offer: Offer
var _terms: GroundTerms
var _boss_name_label: Label
var _boss_hp_label: Label
var _boss_state_label: Label
var _boss_value_label: Label
var _boss_health_bar: ProgressBar
var _hero_meter: Meter
var _target_meter: Meter
var _showing_clock := false
var _boss_ratio_label: Label
var _boss_damage_label: Label
var _encounter_heading: Label
var _room_start_label: Label
var _elite_mechanic_frame: PanelContainer
var _elite_mechanic_label: Label
var _mode_label: Label
var _mode_state_label: Label
var _proxy_label: Label
var _feedback_label: Label
var _input_feedback_label: Label
var _input_feedback_card: PanelContainer
var _summary_panel: PanelContainer
var _summary_toggle_button: Button
var _live: LiveReport
var _summary_body: Control
var _summary_stack: VBoxContainer
var _summary_stack_note: Label
var _summary_parameters_label: Label
var _summary_growth_label: Label
var _summary_block_label: Label
var _summary_encounter_label: Label
var _return_button: Button
var _action_bar: PanelContainer
var _summit := false
var _hero_frame: PanelContainer
var _boss_frame: PanelContainer
var _utility_frame: PanelContainer
var _action_edge_occluded := false
## Routine feedback copy: authoritative, but only readable in the TAB summary or a
## cell tooltip. The old always-on strip slot is retired to keep the default screen
## low-clutter; short input notices use the dedicated transient strip instead.
var _feedback_text: String = ""
## Last authoritative line the authority sent for the optional resource warning. The
## HUD never invents one; the default strip shows any authoritative non-empty value.
var _resource_state_text: String = ""


class JourneyLine extends Control:
	var fraction := 0.0

	func _draw() -> void:
		var width := size.x
		var at := roundf(width * fraction)
		draw_rect(Rect2(-1, -2, width + 2, 5), Color("091428da"))
		draw_rect(Rect2(0, -1, width, 2), Color("889399aa"))
		draw_rect(Rect2(0, -1, at, 2), Color("fbd790"))
		for i in range(1,6):
			var p := roundf(width * i / 6.0)
			draw_rect(Rect2(p-2,-3,4,7), Color("091428"))
			draw_rect(Rect2(p-1,-2,2,5), Color("ffcd6a") if p <= at else Color("b0c1c9"))
		for x in [0.0, width, at]:
			var jewel := PackedVector2Array([Vector2(x-5,0), Vector2(x,-5), Vector2(x+5,0), Vector2(x,5)])
			draw_colored_polygon(jewel, Color("ffe1a0") if x <= at else Color("8195b0"))
			draw_polyline(jewel + PackedVector2Array([jewel[0]]), Color("0c1926"), 1.5, true)


var _seal: RoadSeal
var _cast: SpireStatus
var _clock: OptionalClock
var _journey: JourneyLine
var compact: bool
var practice: bool


func _init(side_view := false, drill := false) -> void:
	compact = side_view
	practice = drill
	_cells.load_registry()
	_interface.build()
	if compact:
		_offer = Offer.new()
		_offer.mount(_input_feedback_label)
		_terms = GroundTerms.new()
		_terms.mount(_input_feedback_label)
		_summary_body.hide()
		_live = LiveReport.new()
		_live.mount(_summary_panel)
		Glyph.shade(self, 128)
		_clock = OptionalClock.new()
		add_child(_clock)
		_journey = JourneyLine.new()
		_journey.name = "JourneyProgress"
		_journey.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_journey.position = Vector2(506, 48)
		_journey.size = Vector2(268, 10)
		_journey.hide()
		add_child(_journey)
		_best_shot = BestShot.new()
		add_child(_best_shot)
		_seal = RoadSeal.new()
		add_child(_seal)
		_cast = SpireStatus.new()
		add_child(_cast)
		for frame in [_hero_frame, _boss_frame, _utility_frame]:
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_elite_mechanic_frame.add_theme_stylebox_override("panel", StyleScript.transparent_panel_style())
		_hero_level = _style.named_label("RangerLevel")
		_hero_level.add_theme_color_override("font_color", Color("f3cd90"))
		_hero_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		StyleScript.place(_hero_health_label.get_parent(), _hero_level, Rect2(228, 1, 84, 26))
		_hero_health_label.position = Vector2(88, 1)
		_hero_health_label.size.x = 100
		_hero_status_label.position = Vector2(182,1)
		_hero_status_label.size.x = 84
		_hero_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_resource_label.position = Vector2(88,53)
		_resource_label.size.x = 253
		_boon = Boon.new()
		_boon.mount(_resource_label)
		_hero_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_hero_health_bar.position = Vector2(88,34)
		_hero_health_bar.size = Vector2(224,12)
		_hero_meter = Meter.new()
		_hero_meter.mount(_hero_health_bar,true)
		_boss_health_bar.size.y = 12
		_boss_health_bar.position.y = 33
		_target_meter = Meter.new()
		_target_meter.mount(_boss_health_bar,false)
		_sight = FoeHeading.new()
		_encounter_heading.add_child(_sight)
		_proof_marks = ProofMarks.new()
		_proof_marks.name = "ProofProgress"
		_proof_marks.hide()
		StyleScript.place(_boss_state_label.get_parent(),_proof_marks,Rect2(15,50,118,28))
		_resource_label.add_theme_color_override("font_color", Color("87f9e1"))
		_resource_label.add_theme_constant_override("outline_size", 4)
		_mode_label.position = Vector2(16, 12)
		for label in [_boss_name_label, _boss_ratio_label, _summary_encounter_label, _mode_state_label, _proxy_label]:
			label.add_theme_color_override("font_color", Color("c3d1dd"))
		_summary_stack_note.add_theme_color_override("font_color", Color("ffda93"))
		_summary_stack_note.add_theme_font_size_override("font_size", 21)
		_input_feedback_label.add_theme_font_size_override("font_size", 21)
		for label in [_input_feedback_label, _boss_state_label, _elite_mechanic_label, _hero_status_label]:
			label.add_theme_constant_override("outline_size", 4)
		(_summary_toggle_button as Glyph).describe("Battle Report · Tab")
		_summary_toggle_button.size = Vector2(48, 48)
		_set_controls("")


func _set_controls(next_step: String) -> void:
	var button := _return_button as Glyph
	var ended := not next_step.is_empty()
	button.visible = not (ended and practice)
	button.symbol = "" if ended else ("settings" if practice else "pause")
	button.text = next_step
	if ended:
		Shell.apply_primary_button(button)
		button.describe(next_step,"Enter · Leave remaining gear" if not practice else next_step)
	else:
		Glyph.clear_chrome(button)
		button.describe("Settings F1" if practice else "Pause Esc")
	button.add_theme_color_override("font_hover_color", Color("ffdb87"))
	button.size = Vector2(154 if ended else 48, 48)
	button.position = Vector2(4 if ended else 174, 2)
	_summary_toggle_button.position = Vector2(174 if ended else 116, 2)
	_mode_label.visible = not ended and not practice


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## One snapshot, applied in the order the strip reads: hero card, room heading,
## target card, encounter rules, mode chips, notices, then the action cells and
## the summary readout.
func present(snapshot: Dictionary) -> void:
	var mode := String(snapshot.get("selected_mode", "Manual")).to_upper()
	var is_auto := mode == "AUTO"
	var battle_over := bool(snapshot.get("battle_over", false))
	var has_boss := bool(snapshot.get("has_boss", true))
	var room_count := maxi(1, int(snapshot.get("room_count", 1)))
	var room_index := clampi(int(snapshot.get("room_index", 0)), 0, room_count - 1)
	var victory := battle_over and bool(snapshot.get("battle_victory", false))
	var next_step := ("Next Stage" if not compact and room_index < room_count - 1 else "Finish Task") if victory else ""
	if compact:
		if next_step != _return_button.text:
			_set_controls(next_step)
		if battle_over:
			_return_button.visible = victory and not practice and bool(snapshot.get("finish_offered",not is_auto))
		else:
			_return_button.visible = true
		_seal.present(victory,int(snapshot.get("end_age",0)) if battle_over and not practice else -1,
			snapshot.get("proof_marks",-1))
		_action_bar.visible = not is_auto and not battle_over
		_best_shot.present(snapshot.get("best_shot",{}) if is_auto and not battle_over and not snapshot.has("spire_clock") else {})
		_journey.visible = snapshot.has("journey_progress") and not has_boss and not practice
		if _journey.visible:
			_journey.fraction = float(snapshot.journey_progress)
			_journey.queue_redraw()
	else:
		_return_button.text = next_step if victory else "Leave"
		_return_button.tooltip_text = next_step if victory else "Leave Contract"
	var objective_label := String(snapshot.get("objective_label", snapshot.get("objective_id", "clear")))
	var hero_ratio := _present_hero(snapshot)
	_present_room_heading(snapshot, has_boss, objective_label, battle_over)
	_present_target_card(snapshot, has_boss, objective_label)
	if compact:
		_clock.present(snapshot)
		var inspect := not has_boss and not battle_over and not is_auto and not _summary_panel.visible
		_sight.present(snapshot.get("inspected",{}) if inspect else {},_encounter_heading,_boss_state_label)
		var final_hit := victory and snapshot.has("summit_time")
		if final_hit and not _summit and _summary_panel.visible:
			set_summary_visible(false)
		_summit = final_hit
		var fading := 1.0-smoothstep(5,18,int(snapshot.get("end_age",0))) if _summit else 1.
		_hero_frame.modulate.a = fading
		_utility_frame.modulate.a = 1. if _summary_panel.visible else fading
		_utility_frame.visible = _utility_frame.modulate.a>0.
		var spent := victory and has_boss and (snapshot.has("spire_clock") or float(snapshot.get("phase_threshold",0))>0.0)
		_boss_frame.modulate.a = 1.0-smoothstep(5,18,int(snapshot.get("end_age",0))) if spent else 1.0
		_cast.present(snapshot)
		if _summary_panel.visible and battle_over:
			_cast.hide()
		_hero_meter.present(_hero_health_bar,snapshot.has("weave"),0.0,bool(snapshot.get("immortal",false)))
		_target_meter.finish_trial(int(snapshot.get("proof_marks",-1)) if victory else -1)
		_target_meter.present(_boss_health_bar,_showing_clock,float(snapshot.get("phase_threshold",0.0)),
			false,snapshot.has("proof_clock"),bool(snapshot.get("awakened",false)))
	_present_encounter_rules(snapshot, battle_over)
	_present_mode(snapshot, mode, is_auto, battle_over)
	_present_notices(snapshot)
	_cells.update(snapshot, is_auto, battle_over)
	_apply_hero_health_state(hero_ratio)
	_update_summary(snapshot)
	_set_action_edge_occlusion(bool(snapshot.get("action_edge_occluded", false)))


## Hero life, key status and the optional resource line. Returns the life ratio
## the critical-state styling is driven from.
func _present_hero(snapshot: Dictionary) -> float:
	var player_health := clampf(float(snapshot.get("player_health", 0.0)), 0.0, float(snapshot.get("player_health_max", 100.0)))
	var player_health_max := maxf(1.0, float(snapshot.get("player_health_max", 100.0)))
	_hero_health_label.text = ("%s / %s" if compact else "HP  %s / %s") % [TextScript.plain_number(player_health), TextScript.plain_number(player_health_max)]
	if compact:
		_hero_level.visible = snapshot.has("ranger_level") and not practice
		if _hero_level.visible:
			_hero_level.text = tr("Lv.%d") % int(snapshot.ranger_level)
	if compact and snapshot.has("weave"):
		_hero_health_bar.max_value = snapshot.weave.cost
		_hero_health_bar.value = snapshot.weave.cost if snapshot.sealed else snapshot.weave.charge
	else:
		_hero_health_bar.max_value = player_health_max
		_hero_health_bar.value = player_health
	if snapshot.get("immortal", false):
		_hero_health_label.text = tr("Immortal")
	var key_status := String(snapshot.get("key_status", "Stable"))
	var hero_ratio := player_health / player_health_max
	_hero_status_label.text = "⚠ Critical" if hero_ratio <= 0.30 else key_status
	_hero_status_label.visible = not compact or hero_ratio <= 0.30 or key_status != "Stable"
	# No resource is fabricated: this line only appears when an authority sends it.
	# It remains with the hero status even when the optional details are folded.
	_resource_state_text = _boon.present(snapshot) if compact else String(snapshot.get("resource_state", ""))
	_resource_label.text = _resource_state_text
	_hero_status_label.tooltip_text = ("⚠ Critical · Key Status  %s" % key_status) if hero_ratio <= 0.30 else ("Key Status  %s" % key_status)
	_apply_resource_visibility()
	return hero_ratio


## The authored room name, or the older diagnostic snapshots' layout/objective
## wording when they do not carry the authored room presentation fields.
func _room_display_name(snapshot: Dictionary) -> String:
	var room_display_name := String(snapshot.get("room_display_name", "")).strip_edges()
	if room_display_name.is_empty():
		room_display_name = String(snapshot.get("layout_id", snapshot.get("objective_label", "Arena")))
	return room_display_name


## The boss-card heading ("Room n / m · name · objective", measured-fit) and the
## opening-room entry cue that temporarily replaces the target state line.
func _present_room_heading(snapshot: Dictionary, has_boss: bool, objective_label: String, battle_over: bool) -> void:
	_encounter_heading.text = "Boss  Threshold Colossus" if has_boss else "Target  %s" % objective_label
	var has_room_progress := snapshot.has("room_count")
	var room_count := maxi(1, int(snapshot.get("room_count", 1)))
	var room_number := clampi(int(snapshot.get("room_index", 0)) + 1, 1, room_count)
	var room_display_name := _room_display_name(snapshot)
	var has_room_display_name := snapshot.has("room_display_name") and not String(snapshot.get("room_display_name", "")).strip_edges().is_empty()
	var room_entry_hint := String(snapshot.get("room_entry_hint", "Watch for attack telegraphs"))
	if has_room_progress:
		var room_title := "Threshold Colossus" if has_boss else room_display_name
		if has_boss:
			_encounter_heading.text = "Stage %d / %d · %s" % [room_number, room_count, room_title]
		elif not has_room_display_name:
			# Keep diagnostic snapshots and older callers on the compact contract;
			# live embedded rooms publish the authored scene name explicitly.
			_encounter_heading.text = "Stage %d / %d · %s" % [room_number, room_count, objective_label]
		else:
			_encounter_heading.text = "Stage %d / %d · %s · %s" % [room_number, room_count, room_title, objective_label]
	_encounter_heading.tooltip_text = _encounter_heading.text
	_encounter_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if has_boss else HORIZONTAL_ALIGNMENT_CENTER
	## Full boss-layout width for both cases; then measured-fit so the authored
	## name is never clipped at the render width.
	_encounter_heading.size.x = 342.0 if has_boss else 456.0
	if compact:
		_encounter_heading.visible = not practice
		_encounter_heading.text = tr(snapshot.get("guardian", "Threshold Colossus") if has_boss else room_display_name)
		_encounter_heading.tooltip_text = _encounter_heading.text
		StyleScript.fit_heading(_encounter_heading)
		return
	StyleScript.fit_heading(_encounter_heading)
	if has_room_progress and has_room_display_name and not has_boss:
		var compact_objective := String({
			"Clear All Targets": "Clear foes",
			"Clear Enemies": "Clear foes",
		}.get(objective_label, objective_label))
		_encounter_heading.text = "Stage %d/%d · %s · %s" % [room_number, room_count, room_display_name, compact_objective]
		var heading_font := _encounter_heading.get_theme_font("font")
		if heading_font.get_string_size(_encounter_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			_encounter_heading.get_theme_font_size("font_size")).x > _encounter_heading.size.x:
			_encounter_heading.text = "Stage %d/%d · %s" % [room_number, room_count, compact_objective]
		StyleScript.fit_heading(_encounter_heading)
	# A read-only entry cue uses the room's existing elapsed time and never delays input.
	_room_start_label.visible = has_room_progress and not has_boss and not battle_over and float(snapshot.get("room_elapsed_seconds", 99.0)) < 1.8
	_room_start_label.text = "Entering Stage %d · %s" % [room_number, room_entry_hint]
	_room_start_label.tooltip_text = room_entry_hint
	_boss_state_label.visible = not _room_start_label.visible


## The target card and its summary rows: boss or current-target name, value, the
## true same-layer ratio when comparable, damage, and the live target state line.
func _present_target_card(snapshot: Dictionary, has_boss: bool, objective_label: String) -> void:
	var attack_target_label := String(snapshot.get("attack_target_label", "")).strip_edges()
	var attack_target_health := maxf(0.0, float(snapshot.get("attack_target_health", 0.0)))
	var attack_target_maximum_health := maxf(0.0, float(snapshot.get("attack_target_maximum_health", 0.0)))
	var has_live_attack_target := not attack_target_label.is_empty() and attack_target_maximum_health > 0.0 and attack_target_health > 0.0
	var attack_target_in_range := bool(snapshot.get("attack_target_in_range", false))
	_boss_name_label.text = snapshot.get("guardian", "Threshold Colossus") if has_boss else "Current Target"
	_boss_value_label.text = "%s / %s" % [String(snapshot.get("boss_remaining", "—")), String(snapshot.get("boss_maximum", "—"))] if has_boss else "Target %s · Alive %d" % [objective_label, int(snapshot.get("living_targets", 0))]
	var ratio_known := bool(snapshot.get("boss_ratio_known", false))
	var ratio := clampf(float(snapshot.get("boss_ratio", 0.0)), 0.0, 1.0) if ratio_known else 0.0
	_boss_health_bar.value = maxf(_boss_health_bar.step,ratio*100.0) if ratio>0.0 else 0.0
	_boss_health_bar.visible = has_boss or (has_live_attack_target and not compact)
	if not has_boss and has_live_attack_target:
		_boss_health_bar.value = clampf(attack_target_health / attack_target_maximum_health, 0.0, 1.0) * 100.0
	# The default strip shows the true ratio when the shared layer makes it comparable
	# and says so explicitly when it is not; the two totals behind it stay one Tab away.
	_boss_hp_label.text = "%.1f%%" % _boss_health_bar.value if ratio_known else "—"
	if ratio>0.0 and ratio<0.001:
		_boss_hp_label.text = "<0.1%"
	_boss_hp_label.visible = has_boss
	_boss_ratio_label.text = ("Actual Same-Layer Ratio  %.1f%%" % _boss_health_bar.value if ratio_known else "Different Structural Layers · Ratios Not Comparable") if has_boss else "Watch for enemy attack telegraphs"
	# Ordinary rooms already expose their objective and living count in
	# BossValueLabel.  The old fallback repeated that same line in the damage
	# slot, making the open battle report look like two separate facts. Keep the
	# damage row for the Boss contract where it has a distinct meaning, and fold
	# it out of the ordinary-room summary entirely.
	_boss_damage_label.visible = has_boss
	_boss_damage_label.text = "Boss Damage  %s" % String(snapshot.get("damage", "0")) if has_boss else ""
	if has_boss:
		var cue := String(snapshot.get("boss_cue", ""))
		_boss_state_label.text = cue if not cue.is_empty() else ("" if ratio_known else "Ratios Not Comparable")
		_boss_state_label.add_theme_color_override("font_color", Color("ffd183") if not cue.is_empty() else COLOR_NEUTRAL)
	elif has_live_attack_target:
		var target_range := "In Range" if attack_target_in_range else "Out of Range"
		_boss_state_label.text = "%s · %s/%s · %s" % [
			attack_target_label,
			TextScript.plain_number(attack_target_health),
			TextScript.plain_number(attack_target_maximum_health),
			target_range,
		]
		# The target line drives the immediate shooting decision. Use the light
		# body colour for a legal shot and the amber warning colour when the
		# selected target is outside the authoritative range.
		_boss_state_label.add_theme_color_override("font_color", COLOR_BONE if attack_target_in_range else Color("ffce89"))
	else:
		_boss_state_label.text = "Targets Remaining  %d" % int(snapshot.get("living_targets", 0))
		_boss_state_label.add_theme_color_override("font_color", COLOR_NEUTRAL)
	var clock := snapshot.has("spire_clock") or snapshot.has("proof_clock")
	if _showing_clock != clock:
		_showing_clock = clock
		if not compact:
			StyleScript.style_progress(_boss_health_bar, Color("a69bec") if _showing_clock else COLOR_WARNING)
	if snapshot.has("spire_clock"):
		_boss_hp_label.text = snapshot.spire_clock
		_boss_value_label.text = snapshot.boss_cue
		_boss_ratio_label.text = tr("Time left") + "  " + snapshot.spire_clock
		_boss_damage_label.text = tr("Best hit  %s") % snapshot.damage
	if snapshot.has("proof_clock"):
		_boss_hp_label.text = snapshot.proof_clock
		_boss_value_label.text = snapshot.boss_cue
		_boss_ratio_label.text = tr("Time left")+"  "+snapshot.proof_clock
		_boss_damage_label.text = "Guardian defeated"
	_boss_state_label.tooltip_text = ("Current Target  " if not has_boss and has_live_attack_target else "") + _boss_state_label.text
	if compact:
		_boss_name_label.visible = has_boss
		_boss_ratio_label.visible = has_boss or has_live_attack_target
		var complete := snapshot.has("proof_marks") and bool(snapshot.get("battle_victory",false))
		_proof_marks.visible = snapshot.has("proof_marks")
		if _proof_marks.visible:
			_proof_marks.present(snapshot.proof_marks,snapshot.proof_interval,snapshot.proof_missed,
				snapshot.get("proof_tick",-1))
			if complete:
				_boss_hp_label.text = "%d / 4"%ProofMarks.count_marks(snapshot.proof_marks)
				_boss_state_label.text = "Trial marks"
				_boss_state_label.add_theme_color_override("font_color",ProofMarks.LIT)
		_boss_state_label.position.x = 140 if _proof_marks.visible else 12
		_boss_state_label.size.x = 328 if _proof_marks.visible else 456
		_boss_state_label.position.y = 51 if has_boss or _journey.visible else 28
		_boss_state_label.visible = complete or (not bool(snapshot.get("battle_over", false)) and not snapshot.has("weave"))
	if compact and not has_boss:
		_boss_value_label.text = tr(objective_label) + "  ·  " + tr("Targets Remaining  %d") % int(snapshot.get("living_targets", 0))
		if has_live_attack_target:
			_boss_ratio_label.text = _boss_state_label.text
		var warning := has_live_attack_target and not attack_target_in_range and String(snapshot.get("selected_mode", "Manual")).to_upper() != "AUTO"
		_boss_state_label.visible = _boss_state_label.visible and not practice and (warning or objective_label=="Defeat Elite")
		_boss_state_label.text = "Out of Range" if warning else objective_label
		if warning and snapshot.get("danger",false):
			_boss_state_label.text = tr("Incoming strike")
		elif warning and snapshot.get("target_direction", 0) != 0:
			_boss_state_label.text = tr("A  ←  Close the gap" if snapshot.target_direction < 0 else "Close the gap  →  D")
		_boss_state_label.add_theme_color_override("font_color", Color("ffda93") if warning else COLOR_BONE)


## Arena rules in the summary and the elite mechanic cue.
func _present_encounter_rules(snapshot: Dictionary, battle_over: bool) -> void:
	var room_concept := String(snapshot.get("room_concept", ""))
	var room_landmark := String(snapshot.get("room_landmark", ""))
	var room_exit_hint := String(snapshot.get("room_exit_hint", ""))
	var hazards := String(snapshot.get("hazard_status", "None"))
	var elites := String(snapshot.get("elite_status", "None"))
	_summary_encounter_label.text = "Arena: %s · %s\n%s\nHazards: %s\nElites: %s" % [_room_display_name(snapshot), room_landmark, room_concept, TextScript.encounter_status_text(hazards), TextScript.encounter_status_text(elites)]
	if snapshot.has("journey_progress"):
		_summary_encounter_label.text = tr(_room_display_name(snapshot)) + "  ·  %d%%" % roundi(snapshot.journey_progress * 100)
		for rule in [hazards, elites]:
			if rule not in ["", "None"]:
				_summary_encounter_label.text += "\n" + tr(TextScript.encounter_status_text(rule))
	if not room_exit_hint.is_empty():
		_summary_encounter_label.text += "\nExit: %s" % room_exit_hint
	# Mechanic windows come from authority, including their clearing on elite defeat.
	# Keep them on screen even during the entry cue, without replacing room or life.
	_elite_mechanic_label.text = "" if battle_over else TextScript.elite_mechanic_text(elites)
	if compact and not battle_over:
		_elite_mechanic_label.text = _elite_cue(elites)
		_elite_mechanic_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_elite_mechanic_frame.visible = not _elite_mechanic_label.text.is_empty() and not (compact and _summary_panel.visible)
	_elite_mechanic_frame.offset_bottom = 96.0 + (72.0 if "\n" in _elite_mechanic_label.text else 42.0)
	var warning := Color("ffdb8d") if compact else COLOR_AMBER
	_elite_mechanic_label.add_theme_color_override("font_color", warning if "periodic_barrier:active" in elites else COLOR_BONE)


func _elite_cue(elites: String) -> String:
	for state: String in ["periodic_barrier:active","summon_reinforcements:ready","periodic_barrier:open"]:
		if state in elites:
			return tr({
				"periodic_barrier:active":"Barrier up  ·  Shots are blocked",
				"periodic_barrier:open":"Barrier down  ·  Strike now",
				"summon_reinforcements:ready":"Calls for help at half health",
			}[state])
	return ""


## The mode chip, its detail row and the proxy line.
func _present_mode(snapshot: Dictionary, mode: String, is_auto: bool, battle_over: bool) -> void:
	# The mode is locked for the whole active battle and is switchable again once it ends,
	# which is the invariant the previous strip already carried. Manual stays selectable
	# (its skills keep working) but is still named as mode-locked; only AUTO disables the
	# skill keys. No new snapshot field is invented for this: battle_over already says it.
	var mode_locked := not battle_over
	var mode_chip := (MODE_AUTO_LOCKED if is_auto else MODE_MANUAL_LOCKED) if mode_locked else mode
	var mode_detail := "%s · Combat Ended" % mode_chip if battle_over else ("%s · Input Locked" % mode_chip if is_auto else "%s · Input Available" % mode_chip)
	_mode_label.text = "Auto" if is_auto else "Manual"
	_mode_label.tooltip_text = mode_chip
	_mode_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_mode_lock.visible = mode_locked and not compact
	var auto_color := Color("8ff1da") if compact else COLOR_PROXY
	_mode_label.add_theme_color_override("font_color", auto_color if is_auto else Color("ffdfa3"))
	_proxy_label.visible = not compact or is_auto
	_mode_state_label.text = mode_detail
	if is_auto:
		var prediction := String(snapshot.get("proxy_prediction", "unknown")).to_upper()
		var refusal := TextScript.proxy_failure_text(snapshot.get("last_proxy_failure", {}))
		_proxy_label.text = "Proxy %s · Manual Input Stopped" % prediction if refusal == "None" else "Last Rejection  %s" % refusal
	else:
		_proxy_label.text = "Manual Input · Proxy Inactive"


## Routine combat feedback and the one transient input-notice strip.
func _present_notices(snapshot: Dictionary) -> void:
	_feedback_text = String(snapshot.get("feedback", "Waiting for First Hit"))
	_feedback_label.text = "Combat Feedback  %s" % TextScript.compact_feedback(_feedback_text)
	_feedback_label.tooltip_text = _feedback_text
	var input_feedback := String(snapshot.get("input_feedback", ""))
	## A range-rejection notice is a receipt for a past input, not the live
	## state: once the same target reads in range, showing "Out of Range" beside it
	## contradicts the strip (visual backlog). Live state wins immediately.
	if bool(snapshot.get("attack_target_in_range", false)) and input_feedback.to_lower().contains("out of range"):
		input_feedback = ""
	var loot_prompt_text := String(snapshot.get("loot_prompt_text", ""))
	var loot_prompt_state := String(snapshot.get("loot_prompt_state", "none"))
	var visible_input_feedback := input_feedback if not input_feedback.is_empty() else loot_prompt_text
	## The whole card shows and hides with the notice: no permanent blank
	## rectangle lingers over the battlefield.
	_input_feedback_card.visible = not visible_input_feedback.is_empty()
	_input_feedback_label.text = visible_input_feedback
	_input_feedback_label.tooltip_text = visible_input_feedback
	_input_feedback_label.visible = not visible_input_feedback.is_empty()
	if compact:
		var offer: Dictionary = snapshot.get("shrine_offer",{}) if input_feedback.is_empty() else {}
		var terms: Dictionary = snapshot.get("ground_terms",{}) if input_feedback.is_empty() and offer.is_empty() else {}
		var gifts := _offer.present(offer,loot_prompt_text if not offer.is_empty() else "")
		var inspecting := _terms.present(terms)
		if gifts or inspecting:
			_input_feedback_label.hide()
	var near := input_feedback.is_empty() and loot_prompt_state == "near"
	var color := COLOR_PROXY if near else COLOR_AMBER
	if compact:
		color = Color("92ffe5") if near else Color("ffe1a0")
	_input_feedback_label.add_theme_color_override("font_color", color)


func update_state(snapshot: Dictionary) -> void:
	present(snapshot)


func set_summary_visible(value: bool) -> void:
	_summary_panel.visible = value
	report_changed.emit(value)
	if compact:
		if _live!=null:
			if value:
				_live.present(_live.snapshot())
			else:
				_live.page = 0
			_elite_mechanic_frame.visible = not value and not _elite_mechanic_label.text.is_empty()
		(_summary_toggle_button as Glyph).active = value
		_summary_toggle_button.queue_redraw()
		return
	## Compact face: mouse users read the report purpose without hover; the
	## keyboard shortcut lives in the tooltip. ~95px min fits the 116px cell.
	_summary_toggle_button.text = "Report ▲" if value else "Report ▼"
	_summary_stack_note.text = "Combat Details"


func toggle_summary() -> void:
	set_summary_visible(not _summary_panel.visible)


## The resource warning is a real combat state, so it stays on the default screen in the
## hero column: visible exactly when the authority sent a line, also while the summary is
## collapsed. An absent field is never turned into a warning and never fakes an absence.
## The visible read for short input notices: the exact authoritative sentence,
## visible exactly while the authority sends one, independent of summary or
## occlusion state.
func input_feedback_text() -> String:
	return _input_feedback_label.text if _input_feedback_label != null else ""


## Full authoritative copy for one cell, including what the compact layout cannot
## fit. Never returns an invented value.
func skill_cell_detail(node_name: String) -> String:
	return _cells.detail_for(node_name)


func skill_icon(node_name: String) -> Texture2D:
	return _cells.icon_for(node_name)


## Read-only evidence for tests and scene inspection. Values remain snapped to
## actual control geometry; no ideal layout is reported.
func skill_cooldown_progress(node_name: String) -> float:
	return _cells.cooldown_progress_for(node_name)


func _apply_resource_visibility() -> void:
	if _resource_label == null:
		return
	_resource_label.visible = not _resource_state_text.is_empty()
	# The strip cell clips so it can never widen the hero column; the tooltip carries the
	# complete authoritative line when it does not fit.
	_resource_label.tooltip_text = _resource_state_text if _resource_label.visible else ""


func is_pointer_over_interface(point: Vector2 = Vector2(-INF, -INF)) -> bool:
	var viewport := get_viewport()
	if viewport == null:
		return false
	var has_event_point := not is_inf(point.x) and not is_inf(point.y)
	var pointer := point if has_event_point else viewport.get_mouse_position()
	# Input's mouse-button state is global, even when a SubViewportContainer
	# correctly rejects a click in the letterbox. Exclude those pixels from the
	# held-fire path as well, using the same viewport-space pointer as the HUD.
	if not viewport.get_visible_rect().has_point(pointer):
		return true
	if has_event_point:
		# Main receives the physical event before Control hover state is guaranteed
		# to be updated. Classify the event's own viewport coordinate so a click
		# injected by a window backend, replay, or accessibility device cannot
		# inherit the previous frame's HUD hover and suppress a world shot.
		return _point_hits_interactive_control(self, pointer)
	var hovered := viewport.gui_get_hovered_control()
	return hovered != null and (hovered == self or is_ancestor_of(hovered))


func _point_hits_interactive_control(node: Node, point: Vector2) -> bool:
	if node is Control:
		var control := node as Control
		if not control.visible:
			return false
		if control != self and control.mouse_filter != Control.MOUSE_FILTER_IGNORE and control.get_global_rect().has_point(point):
			return true
	for child: Node in node.get_children():
		if _point_hits_interactive_control(child, point):
			return true
	return false


## Stable runtime evidence for combat-layout acceptance. The named carriers
## (TopBar, ActionBar and SummaryPanel) remain available for scene inspection;
## this report quantifies how much of the 1280x720 stage is covered right now.
## The summary only counts while it is intentionally open.
func combat_layout_report() -> Dictionary:
	var frame := Rect2(Vector2.ZERO, size)
	var top_bar := find_child("TopBar", true, false) as Control
	var top_rect := top_bar.get_global_rect() if top_bar != null and top_bar.visible else Rect2()
	var hero_rect := _visible_rect(_hero_frame)
	var boss_rect := _visible_rect(_boss_frame)
	var utility_rect := _visible_rect(_utility_frame)
	var action_rect := _action_bar.get_global_rect() if _action_bar != null and _action_bar.visible else Rect2()
	var summary_rect := _summary_panel.get_global_rect() if _summary_panel != null and _summary_panel.visible else Rect2()
	var top_pixels := roundi(hero_rect.get_area() + boss_rect.get_area() + utility_rect.get_area())
	var bottom_pixels := roundi(action_rect.get_area())
	var summary_pixels := roundi(summary_rect.get_area())
	var covered_pixels := top_pixels + bottom_pixels + summary_pixels
	return {
		"frame": [roundi(frame.size.x), roundi(frame.size.y)],
		"top_node": "TopBar",
		"bottom_node": "ActionBar",
		"summary_node": "SummaryPanel",
		"top_rect": _rect_array(top_rect),
		"top_panel_nodes": ["HeroFrame", "BossFrame", "UtilityFrame"],
		"hero_rect": _rect_array(hero_rect),
		"boss_rect": _rect_array(boss_rect),
		"utility_rect": _rect_array(utility_rect),
		"top_panel_rects": [_rect_array(hero_rect), _rect_array(boss_rect), _rect_array(utility_rect)],
		"top_panels_disjoint": not hero_rect.intersects(boss_rect) and not hero_rect.intersects(utility_rect) and not boss_rect.intersects(utility_rect),
		"bottom_rect": _rect_array(action_rect),
		"summary_rect": _rect_array(summary_rect),
		"top_occupied_pixels": top_pixels,
		"bottom_occupied_pixels": bottom_pixels,
		"summary_occupied_pixels": summary_pixels,
		"visible_hud_pixels": covered_pixels,
		"open_battle_pixels": maxi(0, roundi(frame.get_area()) - covered_pixels),
		"action_edge_occluded": _action_edge_occluded,
		"critical_visible": _hero_health_label != null and _hero_health_label.visible and _hero_health_bar != null and _hero_health_bar.visible and _hero_status_label != null and (_hero_status_label.visible or (compact and not _critical_health_visible())),
		"critical_health": _critical_health_visible(),
		"hero_health_warning": _hero_status_label != null and _hero_status_label.visible and _hero_status_label.text.begins_with("⚠ Critical"),
		"skill_controls_visible": _cells.all_controls_visible(),
	}


func _visible_rect(control: Control) -> Rect2:
	return control.get_global_rect() if control != null and control.visible else Rect2()


func _rect_array(rect: Rect2) -> Array[int]:
	return [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x), roundi(rect.size.y)]


## Tab lives in _input, not _unhandled_input: a focused button eats Tab as GUI focus
## navigation before unhandled input sees it, which made the first press do nothing (or
## move focus) while the second appeared to work. Only Tab is consumed here, so focus
## navigation, the skill keys and the pause menu keep their normal routing.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if compact and _summary_panel.visible and _live.handle_key(event.keycode):
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_TAB:
		toggle_summary()
		get_viewport().set_input_as_handled()


## Critical state is a composition change: warning words, the hero bar fill and
## the hero panel border all change together, so it does not rely on colour alone.
func _apply_hero_health_state(hero_ratio: float) -> void:
	var critical := hero_ratio <= 0.30
	if compact:
		_hero_status_label.add_theme_color_override("font_color",Color("ff8371") if critical else COLOR_PROXY)
		return
	StyleScript.style_progress(_hero_health_bar, COLOR_WARNING if critical else Color("6ed7bf"))
	var style := StyleScript.transparent_panel_style()
	_hero_status_label.add_theme_color_override("font_color", COLOR_WARNING if critical else Color("a9e5db"))
	if critical:
		style.border_color = COLOR_WARNING
		style.set_content_margin_all(0)
		style.border_width_bottom = 3
	_hero_frame.add_theme_stylebox_override("panel", style)


func _update_summary(snapshot: Dictionary) -> void:
	if compact:
		_live.present(snapshot)
		return
	_summary_parameters_label.text = "Public Stats  p=%.2f  ·  Lifetime %.2fs  ·  Range %.0f" % [float(snapshot.get("p", 0.0)), float(snapshot.get("lifetime", 0.0)), float(snapshot.get("distance", 0.0))]
	var growth := TextScript.growth_label(String(snapshot.get("growth_type", ""))) if bool(snapshot.get("growth_verified", false)) else "Unverified"
	_summary_growth_label.text = "Growth Type  %s  ·  Iteration Length g=%d" % [growth, int(snapshot.get("g", 0))]
	if bool(snapshot.get("growth_snapshot_details", false)):
		var generation_time := float(snapshot.get("growth_generation_time", 0.0))
		var remainder := maxf(0.0, float(snapshot.get("lifetime", 0.0)) - float(snapshot.get("g", 0)) * generation_time)
		_summary_growth_label.text += "\nGeneration %.3fs · Remaining Lifetime %.3fs" % [generation_time, remainder]
	var block := "Last Proxy Block  %s" % TextScript.proxy_failure_text(snapshot.get("last_proxy_failure", {})) if String(snapshot.get("selected_mode", "Manual")).to_upper() == "AUTO" else "Proxy State  Manual Mode · Inactive"
	_summary_block_label.text = "%s\nFull Combat Feedback  %s" % [block, _feedback_text]


## The active playfield wins when an actor reaches the centered skill dock.
## Preserve every actionable icon/state, while fading only its nonessential
## backing and collapsing the repeated feedback sentence.
func _set_action_edge_occlusion(occluded: bool) -> void:
	if _action_bar == null:
		return
	_action_edge_occluded = occluded
	_action_bar.modulate.a = 0.64 if occluded else 1.0
	_feedback_label.visible = false


func _critical_health_visible() -> bool:
	if _cast != null and _cast.visible:
		return false
	if _hero_frame == null or not _hero_frame.visible or _hero_health_bar == null or not _hero_health_bar.visible:
		return false
	return _hero_health_bar.max_value > 0.0 and _hero_health_bar.value / _hero_health_bar.max_value <= 0.30
