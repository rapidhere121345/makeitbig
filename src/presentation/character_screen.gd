class_name CharacterScreen
extends Control
## Read-only growth presentation.  The profile authority owns every allocation;
## this tome only requests changes and waits for the next authoritative present().

signal closed
signal talent_requested(talent_id: String)
signal talent_refund_requested(talent_id: String)
signal reset_requested
signal stance_requested(stance: String)

const Stances := preload("res://src/presentation/stance_table.gd")
const Readings := preload("res://src/presentation/talent_readings.gd")
const Images := preload("res://src/presentation/art/hunt_icons.gd")
const Skills := preload("res://src/presentation/combat_skill_icons.gd")
const Vial := preload("res://src/presentation/arena_hud/engraved_meter.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const ShellThemeScript = preload("res://src/presentation/shell_theme.gd")
const TalentBoardScript = preload("res://src/presentation/ranger_talent_board.gd")
const ProgressionIconsScript = preload("res://src/presentation/progression_icons.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")

const PAGE_MARGIN := 18
const GAP := 12
const DETAIL_WIDTH := 430.0
const TITLE_FONT_SIZE := 30
const BODY_FONT_SIZE := 22
const TIER_COUNT := 3
const NODES_PER_TIER := 5

var _built := false
var _snapshot: Dictionary = {}
var _status_message := ""
var _selected_talent_id := ""
var _action_pending := false

var expedition_mode := false
var _ribbon: Dictionary
var _totem: TextureRect
var _estimate: Readings
var _comparison: Stances
var _meter: Vial
var _leaf: TextureRect
var _reset_armed := false
var _key_count: Label
var _level_label: Label
var _experience_label: Label
var _experience_progress: ProgressBar
var _points_label: Label
var _tree_title: Label
var _tree_state_label: Label
var _detail_title: Label
var _detail_description: Label
var _detail_state: Label
var _allocate_button: Button
var _refund_button: Button
var _reset_button: Button
var _cancel_button: Button
var _status_label: Label
var _stance_gate_label: Label
var _stance_row: HBoxContainer
var _talent_board: Control
var _talent_icons = ProgressionIconsScript.new()


func _ready() -> void:
	_build_ui()
	_apply_presentation()


## The caller supplies an authoritative profile snapshot after every accepted or
## rejected request.  A local press never changes allocation, points, or stance.
func present(snapshot: Dictionary, status_message: String = "") -> void:
	_snapshot = snapshot.duplicate(true)
	_reset_armed = false
	_status_message = status_message
	_action_pending = false
	if _built:
		_apply_presentation()


func _build_ui() -> void:
	if _built:
		return
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ShellThemeScript.create()
	ShellThemeScript.add_backdrop(self, "sanctuary")
	var margins := MarginContainer.new()
	margins.name = "CharacterMargins"
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		margins.add_theme_constant_override("margin_%s" % side, PAGE_MARGIN)
	add_child(margins)
	var page := VBoxContainer.new()
	page.name = "CharacterPage"
	page.add_theme_constant_override("separation", 2)
	margins.add_child(page)
	_build_heading(page)
	_build_overview(page)
	_build_workspace(page)


func _build_heading(page: VBoxContainer) -> void:
	var heading_row := HBoxContainer.new()
	heading_row.name = "CharacterHeading"
	heading_row.add_theme_constant_override("separation", 10)
	page.add_child(heading_row)
	var title_column := VBoxContainer.new()
	title_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_column.add_theme_constant_override("separation", 0)
	heading_row.add_child(title_column)
	var title := UiKit.colored_label("Ranger Progression", TITLE_FONT_SIZE, ShellThemeScript.BONE)
	title.name = "CharacterTitle"
	title.theme_type_variation = "DisplayLabel"
	title_column.add_child(title)
	for id: String in RangerSkillRules.TECHNIQUES:
		var art := UiKit.icon_node(Skills.emblem(id,32),Vector2(36,36),false,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		heading_row.add_child(art)
		var skill := UiKit.colored_label("",18,ShellThemeScript.BONE)
		skill.name = "Unlock_"+id
		skill.mouse_filter = MOUSE_FILTER_PASS
		skill.custom_minimum_size.x = 116
		heading_row.add_child(skill)
		_ribbon[id] = [art,skill]
	var close_button := _button("Back Esc", "CloseCharacterButton")
	## Same rationale as the dialogue close: the advertised Esc must fire even
	## while a control inside this screen owns focus.
	var close_shortcut := Shortcut.new()
	var close_key := InputEventKey.new()
	close_key.keycode = KEY_ESCAPE
	close_key.physical_keycode = KEY_ESCAPE
	close_shortcut.events = [close_key]
	close_button.shortcut = close_shortcut
	close_button.add_theme_font_size_override("font_size",18)
	close_button.custom_minimum_size = Vector2(138, 46)
	close_button.pressed.connect(_close)
	heading_row.add_child(close_button)


func _build_overview(page: VBoxContainer) -> void:
	var overview := HBoxContainer.new()
	overview.name = "GrowthOverview"
	overview.add_theme_constant_override("separation", 10)
	page.add_child(overview)
	var level_card := _metric_card("Character Level", "LevelLabel")
	_level_label = level_card["value"] as Label
	overview.add_child(level_card["panel"] as PanelContainer)
	var experience_card := _metric_card("XP", "ExperienceLabel")
	_experience_label = experience_card["value"] as Label
	(experience_card["panel"] as PanelContainer).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overview.add_child(experience_card["panel"] as PanelContainer)
	var points_card := _metric_card("Unspent Talent Points", "PointsLabel")
	_points_label = points_card["value"] as Label
	_leaf = UiKit.icon_node(Images.emblem(Images.LEAF),Vector2(44,44),false,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	overview.add_child(_leaf)
	overview.add_child(points_card["panel"] as PanelContainer)
	_experience_progress = ProgressBar.new()
	_experience_progress.name = "ExperienceProgress"
	_experience_progress.show_percentage = false
	_experience_progress.custom_minimum_size = Vector2(280, 12)
	_experience_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(experience_card["content"] as VBoxContainer).add_child(_experience_progress)
	_meter = Vial.new()
	_meter.mount(_experience_progress,true)
	_status_label = UiKit.colored_label("", BODY_FONT_SIZE, ShellThemeScript.NEUTRAL)
	_status_label.name = "CharacterStatus"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.visible = false
	page.add_child(_status_label)


func _build_workspace(page: VBoxContainer) -> void:
	var workspace := HBoxContainer.new()
	workspace.name = "CharacterWorkspace"
	workspace.add_theme_constant_override("separation", GAP)
	workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(workspace)
	var tree_panel := Frame.folio()
	tree_panel.name = "TalentTreePanel"
	tree_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.add_child(tree_panel)
	var backdrop := Images.forest()
	tree_panel.add_child(backdrop)
	var tree_margin := MarginContainer.new()
	tree_margin.name = "TreeContent"
	tree_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		tree_margin.add_theme_constant_override("margin_%s" % side, 6)
	tree_panel.add_child(tree_margin)
	var tree_column := VBoxContainer.new()
	tree_column.add_theme_constant_override("separation", 4)
	tree_margin.add_child(tree_column)
	var board_header := HBoxContainer.new()
	board_header.add_theme_constant_override("separation", 10)
	tree_column.add_child(board_header)
	_tree_title = UiKit.colored_label("Hunting · Three Talent Tiers", BODY_FONT_SIZE, ShellThemeScript.BONE)
	_tree_title.name = "TalentTreeTitle"
	_tree_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree_title.add_theme_constant_override("outline_size",4)
	_tree_title.add_theme_color_override("font_outline_color",Color("07132a"))
	board_header.add_child(_tree_title)
	_key_count = UiKit.colored_label("",18,Readings.GOLD)
	_key_count.name = "KeystoneCount"
	_key_count.add_theme_constant_override("outline_size",4)
	_key_count.add_theme_color_override("font_outline_color",Color("07132a"))
	board_header.add_child(_key_count)
	_tree_state_label = UiKit.colored_label("", BODY_FONT_SIZE, ShellThemeScript.WARNING)
	_tree_state_label.name = "TreeStateLabel"
	_tree_state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board_header.add_child(_tree_state_label)
	_talent_board = TalentBoardScript.new()
	_talent_board.name = "RangerTalentBoard"
	_talent_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_talent_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talent_board.talent_selected.connect(_on_talent_selected)
	_talent_board.action_focus_requested.connect(_focus_action)
	_talent_icons.load_icons()
	_talent_board.set_progression_icons(_talent_icons)
	tree_column.add_child(_talent_board)
	var detail_panel := Frame.folio()
	detail_panel.name = "TalentDetailPanel"
	detail_panel.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.add_child(detail_panel)
	var detail := VBoxContainer.new()
	detail.name = "DetailContent"
	detail.add_theme_constant_override("separation", 5)
	detail_panel.add_child(detail)
	_totem = TextureRect.new()
	_totem.name = "SelectedTierArt"
	_totem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_totem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_totem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_totem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_totem.custom_minimum_size.y = 118
	detail.add_child(_totem)
	_detail_title = UiKit.colored_label("Select a Talent", 26, Readings.GOLD)
	_detail_title.name = "SelectedTalentName"
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_title)
	_detail_description = UiKit.colored_label("Select a node on the left to view its full description.", BODY_FONT_SIZE, ShellThemeScript.BONE)
	_detail_description.name = "SelectedTalentDescription"
	_detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_description.add_theme_constant_override("line_spacing",-2)
	detail.add_child(_detail_description)
	_estimate = Readings.new()
	detail.add_child(_estimate)
	_comparison = Stances.new()
	detail.add_child(_comparison)
	_detail_state = UiKit.colored_label("", BODY_FONT_SIZE, ShellThemeScript.NEUTRAL)
	_detail_state.name = "SelectedTalentState"
	_detail_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_detail_state)
	_allocate_button = _button("Add Point", "AllocateTalentButton")
	_allocate_button.pressed.connect(_on_allocate_pressed)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	detail.add_child(actions)
	_allocate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_allocate_button)
	ShellThemeScript.apply_primary_button(_allocate_button)
	_allocate_button.remove_theme_stylebox_override("disabled")
	_refund_button = _button("Refund", "RefundTalentButton")
	_refund_button.pressed.connect(_on_refund_pressed)
	_refund_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_refund_button)
	ShellThemeScript.apply_primary_button(_refund_button)
	_refund_button.remove_theme_stylebox_override("disabled")
	_reset_button = _button("Reset", "ResetTalentsButton")
	_reset_button.tooltip_text = "Reset all talents for free"
	_reset_button.pressed.connect(_on_reset_pressed)
	_reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel_button = _button("Cancel","CancelResetButton")
	_cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel_button.pressed.connect(_cancel_reset)
	actions.add_child(_cancel_button)
	actions.add_child(_reset_button)
	_stance_gate_label = UiKit.colored_label("Hunt at Any Range unlocks stances.", 18, ShellThemeScript.NEUTRAL)
	_stance_gate_label.name = "StanceGateLabel"
	_stance_gate_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(_stance_gate_label)
	for preview_signal: Signal in [_refund_button.mouse_entered,_refund_button.mouse_exited,
			_refund_button.focus_entered,_refund_button.focus_exited]:
		preview_signal.connect(_show_stance_options,CONNECT_DEFERRED)
	_stance_row = HBoxContainer.new()
	_stance_row.name = "StanceRow"
	_stance_row.add_theme_constant_override("separation", 6)
	for stance: String in ["near", "mid", "far"]:
		var stance_button := _button(_stance_name(stance), "Stance_%s" % stance)
		stance_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stance_button.pressed.connect(_on_stance_pressed.bind(stance))
		_stance_row.add_child(stance_button)
	detail.add_child(_stance_row)


func _metric_card(title_text: String, value_name: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(184, 62)
	panel.add_theme_stylebox_override("panel",UiKit.flat_style(Color.TRANSPARENT,Color.TRANSPARENT,0,0,Vector4(6,2,6,6)))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 0)
	panel.add_child(content)
	if value_name!="ExperienceLabel":
		content.add_child(UiKit.colored_label(title_text, 18, ShellThemeScript.NEUTRAL))
	else:
		content.add_spacer(false)
	var value := UiKit.colored_label("—", BODY_FONT_SIZE, Readings.GOLD if value_name=="PointsLabel" else ShellThemeScript.BONE)
	value.name = value_name
	content.add_child(value)
	return {"panel": panel, "content": content, "value": value}


func _button(text_value: String, node_name: String) -> Button:
	return UiKit.sized_button(text_value, node_name, BODY_FONT_SIZE)


func _apply_presentation() -> void:
	var level := int(_snapshot.get("level", 0))
	var max_level := int(_snapshot.get("max_level", 50))
	var experience := int(_snapshot.get("experience", 0))
	var level_experience := int(_snapshot.get("level_experience", 0))
	var next_level_experience := int(_snapshot.get("next_level_experience", 1))
	_level_label.text = "Lv.%d / %d" % [level, max_level]
	for id: String in _ribbon:
		var rule: Dictionary = RangerSkillRules.TECHNIQUES[id]
		var learned: bool = level >= rule.level
		var binding := String(rule.key) if learned else tr("Lv.%d") % rule.level
		var art: TextureRect = _ribbon[id][0]
		art.modulate = Color.WHITE if learned else Color("8297ac")
		var skill: Label = _ribbon[id][1]
		skill.text = binding+"   "+tr(rule.title)
		skill.tooltip_text = tr(rule.tip)
		skill.add_theme_color_override("font_color",ShellThemeScript.BONE if learned else ShellThemeScript.NEUTRAL)
	_experience_label.text = "XP   %d / %d   ·   Total %d" % [level_experience, next_level_experience, experience]
	if level >= max_level:
		_experience_label.text = tr("Maximum level  ·  %d XP") % experience
	var available_points := int(_snapshot.get("points_available", 0))
	_points_label.text = "%d %s" % [available_points, "point" if available_points == 1 else "points"]
	if _experience_progress != null:
		_experience_progress.max_value = max(1, next_level_experience)
		_experience_progress.value = clamp(level_experience, 0, next_level_experience) if level < max_level else _experience_progress.max_value
		_experience_progress.tooltip_text = _experience_label.text
		_meter.present(_experience_progress,false,0.0,true)
		_leaf.modulate = Color.WHITE if available_points>0 else Color("77889e")
	_render_tree()
	_render_detail()
	_render_stance()
	var status := _status_message
	if is_inside_tree() and not _action_pending:
		var active := get_viewport().gui_get_focus_owner() as Button
		if active!=null and active.disabled and active in [_allocate_button,_refund_button,_reset_button]:
			var choice: Button = _talent_board.node_button(_selected_talent_id)
			if choice!=null and not choice.disabled:
				choice.grab_focus()
	if status.is_empty() and _action_pending:
		status = "Request sent; waiting for the character profile to update."
	if status.is_empty() and bool(_snapshot.get("locked", false)):
		status = "Talents are locked during contracts. You can review your allocation."
	_status_label.text = status
	_status_label.visible = false
	if not status.is_empty():
		_detail_state.text = status


func _render_tree() -> void:
	var tree := _ranger_tree()
	var available := bool(tree.get("available", false))
	_tree_title.text = "Hunting Arts"
	var icons_pending := not _talent_icons.is_ready()
	_tree_state_label.visible = not available or icons_pending
	_key_count.visible = not _tree_state_label.visible and _snapshot.has("keystones")
	_key_count.text = tr("Keystones   %d / 2")%int(_snapshot.get("keystones",0))
	var reason := "" if available and not icons_pending else "Icon pending" if available else "Cannot allocate: %s" % ("Locked during contracts" if bool(_snapshot.get("locked", false)) else "Waiting for profile unlock")
	_tree_state_label.text = reason
	var nodes_by_tier := {1: [], 2: [], 3: []}
	for node_value in _nodes_of(tree):
		var node: Dictionary = node_value
		var tier := clampi(int(node.get("tier", 1)), 1, TIER_COUNT)
		(nodes_by_tier[tier] as Array).append(node)
	if _selected_talent_id.is_empty() or _find_node(_selected_talent_id).is_empty():
		_selected_talent_id = _first_selectable_or_allocated_id()
	# A valid selection survives an authoritative update, but its allocation,
	# tier gates and request-pending state still need to reach the board.
	_talent_board.present(nodes_by_tier, _selected_talent_id, available and not _action_pending)
	_seed_initial_focus()


## Keyboard entry: the selected talent owns focus when nothing else does.
## Authoritative refreshes never steal focus from a control the player already
## reached — seeding only happens while no control owns focus at all.
func _seed_initial_focus() -> void:
	if not is_inside_tree():
		return
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null:
		return
	var button: Button = _talent_board.node_button(_selected_talent_id)
	if button != null and button.focus_mode != Control.FOCUS_NONE and button.is_visible_in_tree():
		button.grab_focus()


func set_talent_icons_for_test(reader: RefCounted) -> void:
	_talent_icons = reader
	_talent_board.set_progression_icons(reader)




func _render_detail() -> void:
	_allocate_button.visible = not _reset_armed
	_refund_button.visible = not _reset_armed
	_reset_button.text = "Yes, reset" if _reset_armed else "Reset"
	_reset_button.add_theme_color_override("font_color",Color("ffaf94") if _reset_armed else ShellThemeScript.BONE)
	_cancel_button.visible = _reset_armed
	var node := _find_node(_selected_talent_id)
	_estimate.present(_snapshot,node,expedition_mode)
	_totem.visible = _snapshot.has("talent_readings") and not node.is_empty()
	if _totem.visible:
		_totem.texture = Images.illustration(int(node.tier))
	var locked := bool(_snapshot.get("locked", false))
	if node.is_empty():
		_detail_title.text = "Select a Talent"
		_detail_description.text = "Select a node on the left to view its full description."
		_detail_state.text = ""
		UiKit.set_action_disabled(_allocate_button, true)
		UiKit.set_action_disabled(_refund_button, true)
		UiKit.set_action_disabled(_reset_button, locked or _action_pending)
		return
	_detail_title.text = String(node.get("name", _selected_talent_id))
	var tier := int(node.get("tier", 1))
	_detail_description.text = String(node.get("description", "No description yet."))
	if expedition_mode:
		_detail_description.text = Readings.summary(_selected_talent_id,_detail_description.text)
	var allocated := bool(node.get("allocated", false))
	var can_allocate := bool(node.get("can_allocate", false))
	var lock_reason := String(node.get("lock_reason", ""))
	var tier_copy := "Keystone · Tier %d" % tier if bool(node.get("keystone", false)) else "Tier %d" % tier
	_detail_state.text = "%s · %s" % [tier_copy, "Allocated" if allocated else ("Available" if can_allocate and not locked else (lock_reason if not lock_reason.is_empty() else "Unavailable"))]
	UiKit.set_action_disabled(_allocate_button, locked or _action_pending or allocated or not can_allocate)
	UiKit.set_action_disabled(_refund_button, locked or _action_pending or not allocated)
	UiKit.set_action_disabled(_reset_button, locked or _action_pending)
	if _snapshot.has("talent_forecasts"):
		UiKit.set_action_disabled(_reset_button, _reset_button.disabled or _snapshot.get("points_spent",0)==0)
		var reason := _eligibility(node)
		if allocated and _selected_talent_id not in _snapshot.talent_forecasts:
			UiKit.set_action_disabled(_refund_button, true)
		_detail_state.text = tr(tier_copy)+"   ·   "+reason
		_detail_state.add_theme_color_override("font_color",Readings.JADE if allocated or can_allocate else Readings.GOLD)
		_refund_button.tooltip_text = reason if _refund_button.disabled and allocated else ""
		if _reset_armed:
			_detail_state.text = "Refund every talent point for free?"
	if _reset_armed:
		_estimate.hide()
		_detail_state.add_theme_color_override("font_color",Color("ffbe95"))


func _render_stance() -> void:
	var available := _stance_controls_available() and not _reset_armed
	_stance_gate_label.text = "Hunt at Any Range unlocks stances."
	_stance_gate_label.visible = not available and not _reset_armed
	_stance_row.visible = available
	_comparison.hide()
	if not available:
		return
	_comparison.present(_snapshot)
	_show_stance_options()
	var selected_stance := String(_snapshot.get("stance", "near"))
	for child in _stance_row.get_children():
		var button := child as Button
		if button == null:
			continue
		var stance := button.name.trim_prefix("Stance_")
		button.text = tr(_stance_name(stance))
		button.icon = Readings.Measures.icon(Readings.STANCES[stance])
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",24)
		button.add_theme_font_size_override("font_size",18)
		button.add_theme_color_override("font_disabled_color",Readings.JADE)
		button.add_theme_color_override("icon_disabled_color",Color.WHITE)
		var option: Dictionary = _snapshot.get("stance_readings",{}).get(stance,{})
		if not option.is_empty():
			var field: String = Readings.STANCES[stance]
			button.tooltip_text = tr(Readings.HEADINGS[field])+"   "+Readings.format(field,option[field])+"\n"+tr("Generations")+"   "+str(option.generations)
			var count := Readings.Estimate.total(option)
			if count != null:
				button.tooltip_text += "\n"+tr("Est. hits per shot")+"   "+Readings.Estimate.Counts.estimate(count)
			button.accessibility_description = button.tooltip_text
			if _selected_talent_id=="ranger_near_far_hunting" and _comparison.get_child_count()>0:
				# The table already lists all three choices. Hover popups over
				# the controls would obscure the refund and the next stance.
				button.tooltip_text = ""
		UiKit.set_action_disabled(button, _action_pending or bool(_snapshot.get("locked", false)) or stance == selected_stance)


func _show_stance_options() -> void:
	if not is_inside_tree() or not _stance_row.visible or _comparison.get_child_count()==0:
		return
	if _selected_talent_id != "ranger_near_far_hunting":
		return
	var refund := not _refund_button.disabled and (_refund_button.is_hovered() or _refund_button.has_focus())
	_comparison.visible = not refund
	_estimate.visible = refund


func _on_talent_selected(talent_id: String) -> void:
	if _find_node(talent_id).is_empty():
		return
	_reset_armed = false
	_reset_button.text = "Reset"
	_selected_talent_id = talent_id
	_render_tree()
	_render_detail()
	_render_stance()


func _focus_action() -> void:
	var next := _refund_button if _allocate_button.disabled else _allocate_button
	if not next.disabled and next.is_visible_in_tree():
		next.grab_focus()


func _on_allocate_pressed() -> void:
	var node := _find_node(_selected_talent_id)
	if node.is_empty() or _allocate_button.disabled:
		return
	_action_pending = true
	talent_requested.emit(_selected_talent_id)
	_apply_presentation()


func _on_refund_pressed() -> void:
	var node := _find_node(_selected_talent_id)
	if node.is_empty() or _refund_button.disabled:
		return
	_action_pending = true
	talent_refund_requested.emit(_selected_talent_id)
	_apply_presentation()


func _on_reset_pressed() -> void:
	if _reset_button.disabled:
		return
	if not _reset_armed and int(_snapshot.get("points_spent",0))>0:
		_reset_armed = true
		_reset_button.text = "Confirm"
		_render_detail()
		_render_stance()
		_cancel_button.grab_focus()
		return
	_action_pending = true
	reset_requested.emit()
	_apply_presentation()


func _on_stance_pressed(stance: String) -> void:
	if _action_pending or not _stance_controls_available() or bool(_snapshot.get("locked", false)) or stance == String(_snapshot.get("stance", "")):
		return
	_action_pending = true
	stance_requested.emit(stance)
	_apply_presentation()


func _cancel_reset() -> void:
	_reset_armed = false
	_render_detail()
	_render_stance()
	_reset_button.grab_focus()


func _close() -> void:
	if _reset_armed:
		_cancel_reset()
	else:
		closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var key := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if key == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()


func _ranger_tree() -> Dictionary:
	var trees_value: Variant = _snapshot.get("trees", [])
	if trees_value is Array:
		for value in trees_value:
			if value is Dictionary and String((value as Dictionary).get("id", "")) == "ranger":
				return (value as Dictionary).duplicate(true)
	return {"id": "ranger", "name": "Hunting", "available": false, "nodes": []}


func _nodes_of(tree: Dictionary) -> Array:
	var nodes_value: Variant = tree.get("nodes", [])
	var nodes: Array = []
	if nodes_value is Array:
		for value in nodes_value:
			if value is Dictionary:
				var copy := (value as Dictionary).duplicate(true)
				if expedition_mode and copy.get("id")=="ranger_critical_hunter":
					# Side view rolls a crit on release. Classic uses the R = 1 growth state.
					copy["name"] = "Crit Hunter"
				nodes.append(copy)
	return nodes


func _find_node(talent_id: String) -> Dictionary:
	for node in _nodes_of(_ranger_tree()):
		if String(node.get("id", "")) == talent_id:
			return node
	return {}


func _first_selectable_or_allocated_id() -> String:
	for node in _nodes_of(_ranger_tree()):
		if bool(node.get("allocated", false)) or bool(node.get("can_allocate", false)):
			return String(node.get("id", ""))
	return ""


func _stance_controls_available() -> bool:
	var value: Variant = _snapshot.get("stance_available", false)
	if value is bool:
		return value
	if value is Dictionary:
		return not (value as Dictionary).is_empty()
	if value is Array:
		return not (value as Array).is_empty()
	return false


func _stance_name(stance: String) -> String:
	match stance:
		"near": return "Near"
		"mid": return "Mid"
		"far": return "Far"
		_: return stance


func _eligibility(node: Dictionary) -> String:
	if node.allocated:
		return tr("Allocated") if node.id in _snapshot.talent_forecasts else tr("Refund a later talent first.")
	if node.can_allocate:
		return tr("Available")
	if node.id=="ranger_wind_slice_stance":
		return tr("Sealed")
	if node.keystone and int(_snapshot.get("keystones",0))>=2:
		return tr("Two keystones in use.")
	var points := 0
	for talent: Dictionary in _nodes_of(_ranger_tree()):
		if talent.allocated and talent.tier < node.tier:
			points += 1
	var shortfall: int = [0,3,8][node.tier-1] - points
	if shortfall>0:
		return tr("Earlier tiers need %d more.")%shortfall
	return tr("More talent points required")


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and _built and is_inside_tree() and _talent_board!=null:
		_apply_presentation()
