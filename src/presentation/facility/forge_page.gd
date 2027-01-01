class_name FacilityForgePage
extends RefCounted

## Forge page extracted from FacilityScreen. This collaborator owns the forge
## workbench build, the target inventory and its inspection pane, the candidate
## cursor handlers, and the session/read-model helpers, reaching owner state and
## presentation through the untyped owner reference.
const ShellThemeScript = preload("res://src/presentation/shell_theme.gd")
const FacilityArtScript = preload("res://src/presentation/facility_art.gd")
const FacilityLayoutScript = preload("res://src/presentation/facility_layout.gd")
const EquipmentBackpackGridScript = preload("res://src/presentation/equipment_backpack_grid.gd")
## The forge authority owns the highest legal affix tier. Presentation reads this
## public contract only to stop offering a reveal the authority will reject.
const LawForgeScript = preload("res://src/systems/law_forge.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const FacilityWidgets := preload("res://src/presentation/facility_widgets.gd")
const FacilityItemText := preload("res://src/presentation/facility/item_text.gd")
const GearNames := preload("res://src/localization/gear_names.gd")
const Anvil := preload("res://src/presentation/facility/tempering_anvil.gd")
const FacilityItemDetailScript := preload("res://src/presentation/facility/item_detail.gd")

## The target, payment and outcome line needs this much bench before it may push
## the decision itself out of the first view.
const PATH_MIN_HEIGHT := 440.0
const PATH_MIN_HEIGHT_WITH_CANDIDATE := 520.0
const PATH_ROOMY_HEIGHT := 600.0

const FORGE_OPERATION_EXPLANATIONS := Anvil.CHANGE

var _screen


func _init(screen) -> void:
	_screen = screen


func _on_road() -> bool:
	return _screen.facility_data.get("expedition",false)


func _build_forge(forged := false) -> void:
	if _screen.facility_data.is_empty():
		_screen.section("Forge State Unavailable","ForgeUnavailable").add_child(FacilityWidgets.body_label("Forge data is not yet available."))
		return
	if _on_road() and _screen.facility_data.has("target_item"):
		var anvil := Anvil.new()
		anvil.requested_target.connect(_on_forge_target_selected)
		anvil.requested_operation.connect(_on_forge_operation_selected)
		_screen.cards.add_child(anvil)
		_screen.facility_root = anvil
		var current := _current_forge_candidate()
		anvil.setup(_screen,current,_forge_operation_block_reason(_screen.forge_operation),forged,
			not current.is_empty() and _forge_candidate_affordable(current))
		_build_forge_dock()
		return
	var session := _forge_session()
	var candidates := _forge_candidates()
	# Keep the potential item name visible even when scrolling the stat rows.
	var browse_status := ""
	if not candidates.is_empty():
		browse_status = tr("Viewing %d / %d") % [_screen.forge_candidate_index + 1, candidates.size()]
		var future := FacilityItemText.forge_candidate_result_item_view(_current_forge_candidate())
		if not future.is_empty():
			browse_status += "   ·   " + tr(_forge_item_title(future))
	var columns := _forge_stage_columns("ForgeConceptRoot", FacilityLayoutScript.FORGE_WEIGHTS, [
		{"title": "Step 1 · Choose", "status": "Target Equipment and Law Tokens"},
		{"title": "Step 2 · Forecast and Forge", "status": browse_status},
	])
	var input: VBoxContainer = columns[0]
	var workflow: VBoxContainer = columns[1]
	var target := UiKit.as_dictionary(_screen.facility_data.get("target_item",{}))
	var tallies := UiKit.as_dictionary(_screen.facility_data.get("law_tallies", {}))
	var target_panel: VBoxContainer = FacilityWidgets.section_in(input,"","ForgeTargetPanel")
	_flatten_section(target_panel)
	var target_row: HBoxContainer = FacilityWidgets.make_row("ForgeTargetCompactRow")
	target_row.alignment = BoxContainer.ALIGNMENT_CENTER
	target_panel.add_child(target_row)
	var canonical: String = _screen.art.canonical_id("equipment_base", String(target.get("base_item_id", "")))
	var target_texture: Texture2D = _screen.body_icon_texture(canonical)
	if target_texture != null:
		var target_icon: TextureRect = FacilityWidgets.icon_node(target_texture, FacilityArtScript.ICON_NATIVE_SIZE, true)
		target_icon.name = "ForgeTargetIcon_%s" % UiKit.stable_node_token(canonical)
		target_icon.set_meta("canonical_id", canonical)
		target_row.add_child(EquipmentBackpackGridScript.mounted(target_icon, 76, _traits(target), false, true))
	var target_copy := VBoxContainer.new()
	target_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	target_copy.add_theme_constant_override("separation", 0)
	target_row.add_child(target_copy)
	var label: Label = FacilityWidgets.body_label(_forge_item_title(target))
	label.name = "ForgeTargetItem"
	label.tooltip_text = _forge_readable_item_text(target)
	label.add_theme_color_override("font_color", EquipmentBackpackGridScript.CANDLE)
	target_copy.add_child(label)
	# The rolls name the exact copy on the anvil, not just its base.
	var target_note: Label = FacilityWidgets.note_label("Hover over Backpack Items to Inspect Affixes" if target.is_empty() else _screen.item_difference_summary_text(target))
	target_note.max_lines_visible = 2
	target_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	target_note.add_theme_constant_override("line_spacing", 0)
	target_note.tooltip_text = label.tooltip_text
	target_note.mouse_filter = Control.MOUSE_FILTER_PASS
	target_copy.add_child(target_note)
	# Operation choice belongs to the active target. Keeping it in the same compact
	# workbench makes all three choices available before the locally scrolling
	# backpack, even on the supported 1280x720 canvas.
	var setup_panel := VBoxContainer.new()
	setup_panel.name = "ForgeSetupPanel"
	setup_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_panel.add_child(setup_panel)
	var operation_row: HBoxContainer = FacilityWidgets.make_row("ForgeOperationRow")
	setup_panel.add_child(operation_row)
	for operation in _screen.FORGE_TRACKS:
		var operation_button := Button.new()
		operation_button.name = "ForgeOperation_%s" % operation
		operation_button.add_theme_font_size_override("font_size", 22)
		operation_button.text = "%s\n×%d" % [String(_screen.FORGE_TRACK_TITLES[operation]), _law_tally(operation, tallies)]
		operation_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		operation_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		operation_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		operation_button.expand_icon = false
		operation_button.add_theme_constant_override("icon_max_width", 32)
		operation_button.add_theme_constant_override("h_separation", 4)
		operation_button.icon = _screen.progression_icons.icon("law_token.%s" % operation)
		operation_button.tooltip_text = (tr("Current Operation · ") if operation == _screen.forge_operation else "") + tr(FORGE_OPERATION_EXPLANATIONS[operation])
		operation_button.autowrap_mode = TextServer.AUTOWRAP_OFF
		operation_button.custom_minimum_size.y = 48
		operation_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.set_action_disabled(operation_button, operation == _screen.forge_operation)
		var chosen: bool = operation == _screen.forge_operation
		if chosen:
			operation_button.add_theme_color_override("font_disabled_color", EquipmentBackpackGridScript.CANDLE)
			operation_button.add_theme_color_override("icon_disabled_color", Color.WHITE)
		elif _law_tally(operation, tallies) <= 0:
			operation_button.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
		# Stack the icon above two authored lines so English operation names stay
		# intact in the narrow bench column.
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			operation_button.add_theme_stylebox_override(state, _token_box(chosen, state == "hover" or state == "pressed"))
		operation_button.pressed.connect(_on_forge_operation_selected.bind(operation))
		operation_row.add_child(operation_button)
	_build_forge_inventory(input,UiKit.as_array(_screen.facility_data.get("inventory_items",[])),String(_screen.facility_data.get("target_instance_id","")))
	if not bool(_screen.facility_data.get("unlocked",false)):
		var locked: VBoxContainer = FacilityWidgets.section_in(workflow,"Law Token Forge Locked","ForgeLocked")
		locked.add_child(FacilityWidgets.body_label(String(_screen.facility_data.get("locked_reason","Unlock requirements not yet met"))))
	else:
		var shows_path: bool = _screen.layout_frame.y >= (PATH_MIN_HEIGHT if candidates.is_empty() else PATH_MIN_HEIGHT_WITH_CANDIDATE)
		if shows_path:
			_build_forge_path(workflow, target, target_texture)
		if candidates.is_empty():
			var reveal_panel: VBoxContainer = FacilityWidgets.section_in(workflow,"Forecast Result","ForgeRevealPanel")
			_flatten_section(reveal_panel)
			reveal_panel.add_child(FacilityWidgets.note_label(String(FORGE_OPERATION_EXPLANATIONS[_screen.forge_operation])))
			var block_reason := _forge_operation_block_reason(_screen.forge_operation)
			if not block_reason.is_empty():
				reveal_panel.add_child(FacilityWidgets.body_label(block_reason, ShellThemeScript.WARNING))
		_build_forge_browse(workflow)
	_build_forge_dock()


## One line of sight across the decision: this item, this payment, that outcome.
## It keeps its place before and after a forecast. The outcome mount stays a faint
## outline of the same base until the forge has really published a result.
func _build_forge_path(parent: Container, target: Dictionary, target_texture: Texture2D) -> void:
	var candidate := _current_forge_candidate()
	var forecast := not candidate.is_empty()
	var operation := _forge_session_operation()
	var extent := 96.0 if _screen.layout_frame.y >= PATH_ROOMY_HEIGHT or not forecast else 76.0
	var row := HBoxContainer.new()
	row.name = "ForgePathRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	var token_text := String(_screen.FORGE_TRACK_TITLES[operation])
	if forecast:
		token_text += " · ×%d" % FacilityItemText.forge_candidate_cost(candidate)
	var outcome_icon := _path_icon(target_texture, FacilityArtScript.ICON_NATIVE_SIZE)
	if outcome_icon != null and not forecast:
		outcome_icon.modulate = Color(0.62, 0.74, 0.84, 0.2)
	_add_path_step(row, "ForgePathTarget", "Target",
		EquipmentBackpackGridScript.mounted(_path_icon(target_texture, FacilityArtScript.ICON_NATIVE_SIZE), extent, _traits(target)))
	_add_path_link(row, extent, true)
	_add_path_step(row, "ForgePathToken", token_text,
		EquipmentBackpackGridScript.mounted(_path_icon(_screen.progression_icons.icon("law_token.%s" % operation), FacilityArtScript.ICON_NATIVE_SIZE), extent))
	_add_path_link(row, extent, forecast)
	_add_path_step(row, "ForgePathOutcome", "Forecast Result",
		EquipmentBackpackGridScript.mounted(outcome_icon, extent,
			_traits(FacilityItemText.forge_candidate_result_item_view(candidate)) if forecast else {}, not forecast, forecast))


func _path_icon(texture: Texture2D, native_size: Vector2i) -> TextureRect:
	return FacilityWidgets.icon_node(texture, native_size, true) if texture != null else null


func _add_path_step(row: Container, node_name: String, caption: String, mount: Control) -> void:
	var step := VBoxContainer.new()
	step.name = node_name
	step.custom_minimum_size.x = 144
	step.add_theme_constant_override("separation", 4)
	step.add_child(mount)
	var label: Label = FacilityWidgets.note_label(caption)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", ShellThemeScript.BONE)
	step.add_child(label)
	row.add_child(step)


func _add_path_link(row: Container, extent: float, open: bool) -> void:
	var link := Control.new()
	link.custom_minimum_size = Vector2(48, extent)
	link.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	link.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color := Color("efb968") if open else Color("6d7f8c80")
	link.draw.connect(func() -> void:
		var tip := Vector2(link.size.x, roundf(link.size.y * 0.5))
		link.draw_line(Vector2(0, tip.y), tip - Vector2(9, 0), color, 2)
		link.draw_colored_polygon(PackedVector2Array([tip - Vector2(11, 7), tip, tip - Vector2(11, -7)]), color))
	row.add_child(link)


func _traits(item: Dictionary) -> Dictionary:
	return FacilityItemDetailScript.item_traits(item, UiKit.as_dictionary(_screen.facility_data.get("affix_families", {})))


## Bench sections sit directly on their column, which already owns the padding.
func _flatten_section(content: VBoxContainer) -> void:
	_screen.section_panel(content).add_theme_stylebox_override("panel",
		UiKit.flat_style(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, Vector4(0, 4, 0, 4)))


## Token choices are warm metal. Only the chosen one is lit.
func _token_box(chosen: bool, hot: bool) -> StyleBoxFlat:
	var box := UiKit.flat_style(Color("4a3118f2") if chosen else Color("2b2621f2") if hot else Color("191816e6"),
		Color("efb968") if chosen else Color("c49364") if hot else Color("6b5138"), 1, 0, Vector4(6, 4, 6, 4))
	box.border_width_bottom = 3 if chosen else 1
	return box


## Setup stays on quiet ink-blue steel. The decision side is smoked glass over the
## workshop, dense behind the copy and clearing toward the lit anvil.
func _dress_column(panel: PanelContainer, index: int) -> void:
	var pad := 14.0 if panel.size.x >= 400.0 else 8.0
	panel.add_theme_stylebox_override("panel", UiKit.flat_style(
		Color("10161aeb") if index == 0 else Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, Vector4(pad, 8, pad, 8)))
	if index > 0:
		panel.draw.connect(func() -> void:
			panel.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(panel.size.x, 0), panel.size, Vector2(0, panel.size.y)]),
				PackedColorArray([Color("15110df0"), Color("1b140ee0"), Color("2a190c8c"), Color("17110ddb")])))
	FacilityItemDetailScript.engrave(panel)


## Fixed stage headers over independently scrolling bodies. Forge uses one setup
## lane and one decision lane; a long inventory or future result remains locally
## scrollable without duplicating the selected item in a third lane.
func _forge_stage_columns(node_name: String, weights: Array, stages: Array) -> Array:
	var stage := Control.new()
	stage.name = node_name
	stage.custom_minimum_size = Vector2(0, _screen.layout_frame.y)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.cards.add_child(stage)
	_screen.facility_root = stage
	var rectangles := FacilityLayoutScript.columns(_screen.layout_frame, weights)
	var result: Array = []
	for index in weights.size():
		var rect: Rect2 = rectangles[index]
		var panel := PanelContainer.new()
		panel.name = node_name + "Column" + str(index)
		panel.position = rect.position
		panel.size = rect.size
		_dress_column(panel, index)
		stage.add_child(panel)
		var shell := VBoxContainer.new()
		shell.add_theme_constant_override("separation", 6)
		panel.add_child(shell)
		var stage_data: Dictionary = stages[index] if index < stages.size() and stages[index] is Dictionary else {}
		var header: HBoxContainer = FacilityWidgets.make_row()
		shell.add_child(header)
		var heading := VBoxContainer.new()
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_theme_constant_override("separation", 6)
		header.add_child(heading)
		var title: Label = FacilityWidgets.heading_label(String(stage_data.get("title", "")))
		title.name = "ForgeStage%dTitle" % (index + 1)
		heading.add_child(title)
		var status: Label = FacilityWidgets.note_label(String(stage_data.get("status", "")))
		status.name = "ForgeStage%dStatus" % (index + 1)
		status.visible = not status.text.is_empty()
		heading.add_child(status)
		if index == 0:
			_screen.add_facility_mark(header, Vector2i(64, 54))
		var scroll := ScrollContainer.new()
		scroll.name = node_name + "Column" + str(index) + "BodyScroll"
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		ShellThemeScript.hide_passive_scrollbar_chrome(scroll)
		shell.add_child(scroll)
		var body := VBoxContainer.new()
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation", 8)
		scroll.add_child(body)
		result.append(body)
	return result

func _on_forge_operation_selected(operation: String) -> void:
	if operation not in _screen.FORGE_TRACKS or operation == _screen.forge_operation:
		return
	_screen.forge_candidate_index = 0
	_screen.action_requested.emit("forge", "select_forge_operation", {"operation": operation, "revision": _forge_revision()})


func _build_forge_browse(parent: Container) -> void:
	var panel: VBoxContainer = FacilityWidgets.section_in(parent, "", "ForgeBrowsePanel")
	_flatten_section(panel)
	var candidates := _forge_candidates()
	var browse: Label = FacilityWidgets.body_label("Choose an item and a token to preview a change for free.")
	browse.name = "ForgeBrowseSelectionState"
	browse.add_theme_font_size_override("font_size", 20)
	if candidates.is_empty():
		panel.add_child(browse)
		return
	var headline: HBoxContainer = FacilityWidgets.make_row("ForgeBrowseHeadline")
	panel.add_child(headline)
	headline.add_child(browse)
	var candidate := _current_forge_candidate()
	var candidate_id := String(candidate.get("candidate_id", ""))
	var selected_id := String(_forge_session().get("selected_candidate_id", ""))
	var relation := "Preview only"
	if candidate_id == selected_id:
		var can_forge := _forge_candidate_affordable(candidate)
		relation = "Selected · Ready to forge" if can_forge else "Selected · Not enough tokens"
		browse.add_theme_color_override("font_color", EquipmentBackpackGridScript.CANDLE if can_forge else Color("ffad91"))
	elif not selected_id.is_empty():
		relation = "Preview · Candidate %d selected" % (_forge_candidate_index_by_id(selected_id) + 1)
	browse.text = "%s\nCandidate %d / %d · Forge for %d %s\n%s" % [
		relation, _screen.forge_candidate_index + 1, candidates.size(),
		FacilityItemText.forge_candidate_cost(candidate), FacilityItemText.law_token_name(_forge_session_operation(), FacilityItemText.forge_candidate_cost(candidate)),
		_forge_candidate_change_text(candidate),
	]
	var result_item := FacilityItemText.forge_candidate_result_item_view(candidate)
	var detail: Button = _screen.add_full_item_detail_button(headline, result_item, "Forge Forecast · " + _forge_item_title(result_item),
		"Forecast Outcome\n%s\n\n%s" % [_forge_readable_item_text(result_item), _forge_build_change_text(candidate)])
	detail.name = "ForgeFullResultDetail"
	detail.text = "Result Details"
	detail.custom_minimum_size.x = 142
	detail.size_flags_horizontal = Control.SIZE_SHRINK_END
	detail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var equipped := bool(candidate.get("target_is_equipped", false))
	panel.add_child(FacilityWidgets.note_label("Changes your worn gear" if equipped else "The Forge changes the stored item. Your current gear stays on."))
	var impact := UiKit.as_dictionary(candidate.get("build_comparison", {}))
	_screen.add_interface_changes(panel, impact)
	var comparison = preload("res://src/presentation/equipment_comparison.gd").new()
	comparison.name = "ForgeBuildComparison"
	comparison.present(impact.get("current_parameters", {}), impact.get("result_parameters", {}), "After forging" if equipped else "When Equipped")
	panel.add_child(comparison)
	FacilityItemDetailScript.dress_comparison(comparison)


func _on_forge_confirm_selection() -> void:
	var session := _forge_session()
	if session.is_empty() or String(session.get("selected_candidate_id", "")).is_empty():
		return
	var session_id := String(session.get("session_id", ""))
	if session_id == _screen.forge_committed_session_id:
		return
	_screen.forge_committed_session_id = session_id
	_screen.action_requested.emit("forge","forge_commit",{"session_id": session_id})
	# The commit handler presents the saved item synchronously. A second
	# refresh here would discard its one-shot anvil strike.
	if not _on_road() or String(_forge_session().get("session_id","")) == session_id:
		_screen.apply_presentation()


func _on_forge_cancel_selection() -> void:
	var session_id := String(_forge_session().get("session_id", ""))
	if not session_id.is_empty():
		_screen.action_requested.emit("forge", "forge_cancel", {"session_id": session_id})


## Target inventory inside the first lane of the two-column forge composition.
func _build_forge_inventory(parent: Container, inventory: Array, target_id: String) -> void:
	var section: VBoxContainer = FacilityWidgets.section_in(parent, "Select Forge Target", "ForgeInventorySection")
	_flatten_section(section)
	var panel: PanelContainer = _screen.section_panel(section)
	if panel != null:
		panel.custom_minimum_size.x = 0.0
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_screen.forge_backpack_items = inventory.duplicate(true)
	var row := VBoxContainer.new()
	row.name = "ForgeBackpackRow"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 4)
	section.add_child(row)
	var backpack := EquipmentBackpackGridScript.new()
	var initial_backpack_id: String = _screen.forge_backpack_selection if not _screen.forge_backpack_selection.is_empty() else target_id
	var entries: Array = FacilityItemDetailScript.mark_entries(_screen.backpack_entries(inventory, "ForgeBackpackIcon"),
		inventory, UiKit.as_dictionary(_screen.facility_data.get("affix_families", {})))
	backpack.configure(entries, initial_backpack_id, 4, "ForgeBackpack", 1)
	backpack.item_inspected.connect(_on_forge_backpack_inspected)
	row.add_child(backpack)
	_screen.forge_backpack_detail_region = Control.new()
	_screen.forge_backpack_detail_region.name = "BackpackDetail"
	_screen.forge_backpack_detail_region.custom_minimum_size = Vector2(0, 104)
	_screen.forge_backpack_detail_region.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen.forge_backpack_detail_region.clip_contents = true
	row.add_child(_screen.forge_backpack_detail_region)
	_screen.forge_backpack_detail = VBoxContainer.new()
	_screen.forge_backpack_detail.name = "BackpackDetailContent"
	_screen.forge_backpack_detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.forge_backpack_detail.offset_left = 8.0
	_screen.forge_backpack_detail.offset_top = 6.0
	_screen.forge_backpack_detail.offset_right = -8.0
	_screen.forge_backpack_detail.offset_bottom = -6.0
	_screen.forge_backpack_detail_region.add_child(_screen.forge_backpack_detail)
	if _screen.forge_backpack_selection.is_empty() or _screen.inventory_item_by_id(inventory, _screen.forge_backpack_selection).is_empty():
		_screen.forge_backpack_selection = target_id
	_render_forge_backpack_detail(_screen.forge_backpack_selection)
	_screen.forge_backpack_detail_region.visible = false


func _on_forge_backpack_inspected(instance_id: String) -> void:
	if instance_id.is_empty():
		_finish_forge_backpack_exit.call_deferred()
		return
	_screen.forge_backpack_selection = instance_id
	_render_forge_backpack_detail(instance_id)


func _finish_forge_backpack_exit() -> void:
	if not is_instance_valid(_screen):
		return
	if _screen.item_detail_dialog != null and _screen.item_detail_dialog.visible:
		return
	var focus_owner: Control = _screen.get_viewport().gui_get_focus_owner() if _screen.get_viewport() != null else null
	if focus_owner != null and _screen.forge_backpack_detail_region != null \
		and (_screen.forge_backpack_detail_region == focus_owner or _screen.forge_backpack_detail_region.is_ancestor_of(focus_owner)):
		return
	var backpack: Node = _screen.find_child("EquipmentBackpack", true, false)
	if backpack is EquipmentBackpackGrid \
		and not String(backpack.inspected_item_id()).is_empty():
		return
	_screen.forge_backpack_selection = ""
	if backpack is EquipmentBackpackGrid:
		backpack.select_item(String(_screen.facility_data.get("target_instance_id", "")))
	_render_forge_backpack_detail("")


func _render_forge_backpack_detail(instance_id: String) -> void:
	if _screen.forge_backpack_detail == null or not is_instance_valid(_screen.forge_backpack_detail):
		return
	UiKit.clear_children(_screen.forge_backpack_detail)
	var item: Dictionary = _screen.inventory_item_by_id(_screen.forge_backpack_items, instance_id)
	if item.is_empty():
		if _screen.forge_backpack_detail_region != null:
			_screen.forge_backpack_detail_region.visible = false
		return
	if _screen.forge_backpack_detail_region != null:
		_screen.forge_backpack_detail_region.visible = true
	var instance_token := UiKit.stable_node_token(instance_id)
	var selected := instance_id == String(_screen.facility_data.get("target_instance_id", ""))
	var action_row: HBoxContainer = FacilityWidgets.make_row("BackpackActions")
	_screen.forge_backpack_detail.add_child(action_row)
	var name_label: Label = FacilityWidgets.body_label(_forge_item_title(item))
	name_label.name = "BackpackDetailName"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.max_lines_visible = 2
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text = "%s\n%s" % [_forge_item_title(item), _screen.item_difference_summary_text(item)]
	action_row.add_child(name_label)
	var choose := Button.new()
	choose.name = "SelectForgeItem_%s" % instance_token
	choose.text = "Current Target" if selected else "Set as Target"
	UiKit.set_action_disabled(choose, selected)
	choose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choose.pressed.connect(_on_forge_target_selected.bind(instance_id))
	action_row.add_child(choose)
	_screen.add_full_item_detail_button(
		action_row,
		item,
		_forge_item_title(item),
		_forge_readable_item_text(item)
	)
	_screen.track_backpack_detail_actions(_screen.forge_backpack_detail_region, "forge")


## The pinned forge dock: candidate controls, exact Law Tally cost, and the
## snapshot summary. It stays visible while the tracks above scroll.
func _dock_primary(button: Button) -> void:
	if _on_road():
		button.custom_minimum_size.x = 416
		button.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_screen.actions.add_child(button)


func _build_forge_dock() -> void:
	if not bool(_screen.facility_data.get("unlocked", false)):
		return
	var session := _forge_session()
	if session.is_empty():
		var reveal := Button.new()
		reveal.name = "ForgeReveal"
		ShellThemeScript.apply_primary_button(reveal)
		reveal.text = tr("Forecast %s  ·  Free") % tr(_screen.FORGE_TRACK_TITLES[_screen.forge_operation])
		reveal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reveal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.set_action_disabled(reveal, not _forge_operation_block_reason(_screen.forge_operation).is_empty() or not _forge_can_start())
		reveal.pressed.connect(_on_forge_reveal)
		_dock_primary(reveal)
		return
	var candidates := _forge_candidates()
	var previous := Button.new()
	previous.name = "ForgePreviousCandidate"
	previous.text = "Prev"
	previous.tooltip_text = "Previous forecast" if _on_road() else "Previous Candidate"
	# These are short dock actions. Keep every one on a single line so the pinned
	# footer has a stable height instead of being pushed below a 1080p window.
	previous.autowrap_mode = TextServer.AUTOWRAP_OFF
	previous.custom_minimum_size.x = 100
	UiKit.set_action_disabled(previous, candidates.size() <= 1)
	previous.pressed.connect(_on_forge_candidate_shift.bind(-1))
	previous.visible = candidates.size()>1 or not _on_road()
	_screen.actions.add_child(previous)
	var next := Button.new()
	next.name = "ForgeNextCandidate"
	next.text = "Next"
	next.tooltip_text = "Next forecast" if _on_road() else "Next Candidate"
	next.autowrap_mode = TextServer.AUTOWRAP_OFF
	next.custom_minimum_size.x = 100
	UiKit.set_action_disabled(next, candidates.size() <= 1)
	next.pressed.connect(_on_forge_candidate_shift.bind(1))
	next.visible = previous.visible
	_screen.actions.add_child(next)
	if bool(session.get("has_more", false)):
		var more := Button.new()
		more.name = "ForgeRevealMore"
		more.text = "Forecast More"
		more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		more.custom_minimum_size.x = 168 if _on_road() else 120
		if _on_road():
			more.autowrap_mode = TextServer.AUTOWRAP_OFF
		more.pressed.connect(_on_forge_reveal_more)
		_screen.actions.add_child(more)
	var selected_id := String(session.get("selected_candidate_id", ""))
	var browsing_id := String(_current_forge_candidate().get("candidate_id", ""))
	if selected_id.is_empty() or browsing_id != selected_id:
		var select := Button.new()
		select.name = "ForgeSelectCandidate"
		ShellThemeScript.apply_primary_button(select)
		select.text = "Select This Change" if selected_id.is_empty() else "Switch Selection"
		select.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		select.custom_minimum_size.x = 164
		select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.set_action_disabled(select, candidates.is_empty())
		select.pressed.connect(_on_forge_select_current_candidate)
		_dock_primary(select)
	else:
		var confirm := Button.new()
		confirm.name = "ForgeConfirmSelection"
		ShellThemeScript.apply_primary_button(confirm)
		var selected := _forge_candidate_by_id(selected_id)
		var cost := FacilityItemText.forge_candidate_cost(selected)
		var currency := FacilityItemText.law_token_name(_forge_session_operation(), cost)
		var affordable := _forge_candidate_affordable(selected)
		if affordable:
			confirm.text = tr("Forge  ·  Spend %d %s") % [cost, tr(currency)]
		else:
			confirm.text = "Not Enough Law Tokens · Need %d %s, Have %d" % [cost, currency, _law_tally(_forge_session_operation())]
		UiKit.set_action_disabled(confirm, selected.is_empty() or not affordable or String(session.get("session_id", "")) == _screen.forge_committed_session_id)
		confirm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		confirm.custom_minimum_size.x = 280
		confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		confirm.pressed.connect(_on_forge_confirm_selection)
		_dock_primary(confirm)
	var cancel := Button.new()
	cancel.name = "ForgeCancelSelection"
	cancel.text = "Cancel Forecast"
	cancel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cancel.custom_minimum_size.x = 180
	UiKit.set_action_disabled(cancel, _forge_session().is_empty())
	cancel.pressed.connect(_on_forge_cancel_selection)
	_screen.actions.add_child(cancel)


func _forge_session() -> Dictionary:
	var session := UiKit.as_dictionary(_screen.facility_data.get("session", {}))
	if String(session.get("session_id", "")).strip_edges().is_empty():
		return {}
	return session


func _restore_forge_session_cursor() -> void:
	var session := _forge_session()
	if session.is_empty():
		_screen.forge_candidate_index = 0
		_screen.forge_committed_session_id = ""
		return
	# A fresh authoritative presentation of the still-selected session means the
	# previous commit attempt was rejected or its save failed. Re-arm exactly that
	# choice for retry; a local rebuild after the press does not call this method,
	# so rapid repeated presses remain suppressed.
	if String(session.get("session_id", "")) != _screen.forge_committed_session_id or String(session.get("state", "")) == "selected":
		_screen.forge_committed_session_id = ""
	var selected_id := String(session.get("selected_candidate_id", ""))
	var candidates := _forge_candidates()
	for index in candidates.size():
		if String((candidates[index] as Dictionary).get("candidate_id", "")) == selected_id:
			_screen.forge_candidate_index = index
			return
	_screen.forge_candidate_index = clampi(_screen.forge_candidate_index, 0, maxi(0, candidates.size() - 1))


func _forge_candidates() -> Array[Dictionary]:
	var session := _forge_session()
	var revealed_count := int(session.get("revealed_count", 0))
	if revealed_count <= 0:
		return []
	var result: Array[Dictionary] = []
	for raw_candidate in UiKit.as_array(session.get("candidates", [])):
		if raw_candidate is Dictionary and not String((raw_candidate as Dictionary).get("candidate_id", "")).is_empty():
			result.append((raw_candidate as Dictionary).duplicate(true))
			if result.size() >= revealed_count:
				break
	return result


func _current_forge_candidate() -> Dictionary:
	var candidates := _forge_candidates()
	if candidates.is_empty():
		return {}
	_screen.forge_candidate_index = clampi(_screen.forge_candidate_index, 0, candidates.size() - 1)
	return candidates[_screen.forge_candidate_index]


func _forge_candidate_by_id(candidate_id: String) -> Dictionary:
	if candidate_id.is_empty():
		return {}
	for candidate in _forge_candidates():
		if String(candidate.get("candidate_id", "")) == candidate_id:
			return candidate
	return {}


func _forge_candidate_index_by_id(candidate_id: String) -> int:
	if candidate_id.is_empty():
		return -1
	var candidates := _forge_candidates()
	for index in candidates.size():
		if String(candidates[index].get("candidate_id", "")) == candidate_id:
			return index
	return -1


func _forge_candidate_family_name(candidate: Dictionary) -> String:
	var formatted: String = _screen.readable_build.format_affix(candidate)
	var named := formatted.get_slice(": ", 0)
	var tier: String = _screen.readable_build.tier_label(int(candidate.get("tier", 0)))
	return named.trim_suffix(" " + tier) if named.ends_with(" " + tier) else named


func _forge_candidate_change_text(candidate: Dictionary) -> String:
	var result := "%s %s" % [
		_forge_candidate_family_name(candidate),
		_screen.readable_build.tier_label(int(candidate.get("tier", 0))),
	]
	var operation := String(candidate.get("operation", _forge_session_operation()))
	if operation == "inscribe":
		return "New: %s" % result
	var previous_name := String(candidate.get("previous_family_name", "Existing Affix"))
	var previous_tier: String = _screen.readable_build.tier_label(int(candidate.get("previous_tier", 0)))
	return "%s: %s %s → %s" % [
		"Automatic Refine" if operation == "refine" else "Automatic Rewrite",
		previous_name,
		previous_tier,
		result,
	]


func _forge_session_operation() -> String:
	var operation := String(_forge_session().get("operation", _screen.forge_operation))
	return operation if operation in _screen.FORGE_TRACKS else _screen.forge_operation


func _forge_revision() -> int:
	return int(_screen.facility_data.get("revision", -1))


func _law_tally(operation: String, tallies: Dictionary = {}) -> int:
	var source := tallies if not tallies.is_empty() else UiKit.as_dictionary(_screen.facility_data.get("law_tallies", {}))
	return maxi(0, int(source.get(operation, 0)))


func _forge_candidate_affordable(candidate: Dictionary) -> bool:
	var session := _forge_session()
	var affordable_count := maxi(0, int(session.get("affordable_count", 0)))
	var sequence := maxi(1, int(candidate.get("sequence_number", 1)))
	return sequence <= affordable_count and FacilityItemText.forge_candidate_cost(candidate) <= _law_tally(_forge_session_operation())


func _forge_operation_block_reason(operation: String) -> String:
	if not bool(_screen.facility_data.get("unlocked", false)):
		return "The Law Token Forge is not yet unlocked."
	if UiKit.as_dictionary(_screen.facility_data.get("target_item", {})).is_empty() or String(_screen.facility_data.get("target_instance_id", "")).is_empty():
		return "Select target equipment first."
	match String(_screen.facility_data.get("blocked_reason", "")):
		"affix_limit_reached":
			return "Affixes full (maximum %d); cannot inscribe." % LawForgeScript.MAX_AFFIXES
		"affix_required":
			return "%s requires at least one existing affix." % String(_screen.FORGE_TRACK_TITLES.get(operation, "This operation"))
		"rewrite_not_legal":
			return "This item has no eligible new affix for rewriting."
		"max_tier":
			return "All existing affixes are at their highest tier and cannot be refined."
	if _law_tally(operation) <= 0:
		return "No %s. Salvage spare gear in Loadout." % FacilityItemText.law_token_name(operation)
	return ""


func _forge_can_start() -> bool:
	return _forge_session().is_empty() and not String(_screen.facility_data.get("target_instance_id", "")).is_empty()


func _on_forge_reveal() -> void:
	if not _forge_can_start() or not _forge_operation_block_reason(_screen.forge_operation).is_empty():
		return
	_screen.action_requested.emit("forge", "forge_reveal", {"revision": _forge_revision()})


func _on_forge_reveal_more() -> void:
	var session_id := String(_forge_session().get("session_id", ""))
	if not session_id.is_empty() and bool(_forge_session().get("has_more", false)):
		_screen.action_requested.emit("forge", "forge_reveal_more", {"session_id": session_id})


func _on_forge_candidate_shift(offset: int) -> void:
	var candidates := _forge_candidates()
	if candidates.is_empty():
		return
	_screen.forge_candidate_index = posmod(_screen.forge_candidate_index + offset, candidates.size())
	if _screen.built:
		_screen.apply_presentation()


func _on_forge_select_current_candidate() -> void:
	var session_id := String(_forge_session().get("session_id", ""))
	var candidate_id := String(_current_forge_candidate().get("candidate_id", ""))
	if session_id.is_empty() or candidate_id.is_empty():
		return
	_screen.action_requested.emit("forge", "forge_select_candidate", {"session_id": session_id, "candidate_id": candidate_id})


func _on_forge_target_selected(instance_id: String) -> void:
	if instance_id.is_empty() or instance_id == String(_screen.facility_data.get("target_instance_id", "")):
		return
	_screen.forge_candidate_index = 0
	_screen.action_requested.emit("forge", "select_forge_item", {"instance_id": instance_id, "revision": _forge_revision()})


func _forge_item_title(item: Dictionary) -> String:
	if item.is_empty():
		return "No Target Equipment Selected"
	return GearNames.title(item, _screen.equipment_model.catalog_name(item))


func _forge_readable_item_text(item: Dictionary) -> String:
	if item.is_empty():
		return "No Equipment Data"
	return "%s\n%s" % [_forge_item_title(item), _screen.readable_build.format_item(item)]


func _forge_build_change_text(candidate: Dictionary) -> String:
	var comparison := UiKit.as_dictionary(candidate.get("build_comparison", {}))
	var current := UiKit.as_dictionary(comparison.get("current_parameters", {}))
	var after := UiKit.as_dictionary(comparison.get("result_parameters", {}))
	var preview_impact := String(candidate.get("preview_impact", ""))
	var target_is_equipped: Variant = candidate.get("target_is_equipped", null)
	if not (target_is_equipped is bool):
		return "Forge target equipment state is missing"
	var heading := ""
	if bool(target_is_equipped) and preview_impact == "current_build_immediate":
		heading = "Changes your worn gear"
	elif not bool(target_is_equipped) and preview_impact == "equip_after_commit":
		heading = "The Forge changes the stored item. Your current gear stays on."
	else:
		return "Inconsistent Forge Preview Semantics"
	if current.is_empty() or after.is_empty():
		return "%s: No Data" % heading
	var comparison_text: String = _screen.readable_build.format_comparison(current, after)
	var lines: Array[String] = ["%s: " % heading]
	if comparison_text.is_empty():
		lines.append("No Stat Changes")
	else:
		lines.append(comparison_text)
	FacilityItemText.append_preview_group(lines, comparison, "interfaces_gained", "Effects Gained")
	FacilityItemText.append_preview_group(lines, comparison, "interfaces_lost", "Effects Lost")
	return "\n".join(lines)
