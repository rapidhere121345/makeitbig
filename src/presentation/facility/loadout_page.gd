class_name FacilityLoadoutPage
extends RefCounted

## Loadout page extracted from FacilityScreen. This collaborator owns the legacy
## and real loadout builds, the slot strip and its focus switching, the skill
## summary strip and its detail dialog, the candidate backpack and its shared
## detail pane, and the hero preview report, reaching owner state and
## presentation through the untyped owner reference.
const WornSlot := preload("res://src/presentation/facility/worn_slot.gd")
const Seals := preload("res://src/presentation/art/pair_seals.gd")
const GearComparison := preload("gear_comparison.gd")
const WordKey := preload("res://src/presentation/facility/gear_word_key.gd")
const Pair := preload("split_pair.gd")
const ProjectionView := preload("res://src/presentation/facility/arrow_projection.gd")
const Exchange := preload("res://src/presentation/facility/chance_exchange.gd")
const Effects := preload("res://src/presentation/facility/inscriptions.gd")
const Modal := preload("res://src/presentation/modal_frame.gd")
const Studio := preload("res://src/presentation/facility/studio.gdshader")
const Wardrobe := preload("res://src/presentation/facility/wardrobe.gd")
const Cloth := preload("kit_cloth.gd")
const Kit := preload("res://src/presentation/facility/kit_strip.gd")
const Guide := preload("res://src/presentation/contract/ranger_guide.gd")
const ShellThemeScript = preload("res://src/presentation/shell_theme.gd")
const FacilityArtScript = preload("res://src/presentation/facility_art.gd")
const FacilityLayoutScript = preload("res://src/presentation/facility_layout.gd")
const LoadoutCharacterViewScript = preload("res://src/presentation/loadout_character_view.gd")
const EquipmentBackpackGridScript = preload("res://src/presentation/equipment_backpack_grid.gd")
const EquipmentFilterBarScript = preload("res://src/presentation/equipment_filter_bar.gd")
const PlayerReadableBuildScript = preload("res://src/presentation/player_readable_build.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const FacilityWidgets := preload("res://src/presentation/facility_widgets.gd")
const FacilityItemText := preload("res://src/presentation/facility/item_text.gd")
const FacilityItemDetailScript := preload("res://src/presentation/facility/item_detail.gd")
const EquipmentComparisonScript := preload("res://src/presentation/equipment_comparison.gd")

## Two authored skill lines plus a 32px icon need this much logical lane width
## before a two-column grid is safe. Narrow windows stack the four actions in one
## column inside the existing local scroll region instead of widening that region.
const LOADOUT_SKILL_TWO_COLUMN_REGION_MIN_WIDTH := 360.0
## More rows than this would leave most bags looking abandoned.
const MAX_BAG_ROWS := 3
## The left rail repeats only the totals gear moves most often. The complete list
## stays behind Build Details.
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const StatIcons := preload("res://src/presentation/art/stat_icons.gd")
const WORN_TOTALS: Array[String] = ["damage", "max_health", "v", "p"]

var _screen
var _reflow_item := ""
var _words: WordKey


func _init(screen) -> void:
	_screen = screen


func _build_loadout(reflow_item := "") -> void:
	if _has_real_loadout_data():
		_reflow_item = reflow_item
		_build_real_loadout()
		_reflow_item = ""
		return
	_build_legacy_loadout()


func _build_legacy_loadout() -> void:
	var builds := UiKit.as_array(_screen.facility_data.get("available_builds", []))
	var active_data := UiKit.as_dictionary(_screen.facility_data.get("active_build", {}))
	var active_id := String(active_data.get("id", active_data.get("preset_id", "")))
	var rendered := 0
	for value in builds:
		if not value is Dictionary:
			continue
		var build: Dictionary = value
		var preset_id := String(build.get("id", "")).strip_edges()
		if preset_id.is_empty():
			continue
		var selected := bool(build.get("selected", false)) or preset_id == active_id
		var verified := bool(build.get("verified", false))
		var display_name := FacilityItemText.build_display_name(build, rendered, verified)
		var title := "%s%s" % ["[Current Kit] " if selected else "", display_name]
		var p_text := FacilityItemText.format_value(build.get("p", FacilityItemText.nested_value(build, ["parameters", "p"], "Unknown")))
		var conclusion := "Unverified"
		if verified:
			conclusion = String(build.get("state", build.get("growth_state", build.get("conclusion", build.get("verified_growth_name", "Verified")))))
		var body := "Continuation Chance: %s\nGrowth Conclusion: %s\nSkill: %s\nRune: %s\nLaw: %s\nEquipment Affixes / Calibration: %s" % [
			p_text,
			conclusion,
			FacilityItemText.component_text(build, "skill", "Piercing Arrow"),
			FacilityItemText.component_text(build, "rune", "Split Shot"),
			FacilityItemText.component_text(build, "law", "Shared Prey"),
			FacilityItemText.equipment_text(build),
		]
		_screen.add_card(title, body, "BuildCard_%s" % preset_id)
		_screen.add_payload_action("Select %s" % display_name, "select_ranger_build", {"preset_id": preset_id}, "SelectBuild_%s" % preset_id)
		# The calibration presets name their skill, rune and law; each one that the
		# icon batch publishes gets its own cell beside the card it belongs to.
		var card: Node = _screen.find_child("BuildCard_%s" % preset_id, true, false)
		if card != null:
			_screen.add_icon_row(card, [
				_screen.art.canonical_id("rune", FacilityItemText.component_id(build, "rune")),
				_screen.art.canonical_id("law", FacilityItemText.component_id(build, "law")),
			], "LegacyBuildIcon")
		rendered += 1
	if rendered == 0:
		_screen.add_card("Build data unavailable", "No valid kit is available; p, component stats, and verification results remain unknown.", "BuildDataUnavailable")


func _has_real_loadout_data() -> bool:
	for key in ["equipment_slots", "prototype_open_slots", "inventory_equipment", "base_items", "affix_families", "active_build", "resolved_build"]:
		if not _screen.facility_data.has(key):
			return false
	var equipment_slots := UiKit.as_array(_screen.facility_data.get("equipment_slots", []))
	var open_slots := UiKit.as_array(_screen.facility_data.get("prototype_open_slots", []))
	var active := UiKit.as_dictionary(_screen.facility_data.get("active_build", {}))
	return equipment_slots.size() == 12 \
		and open_slots.size() == 4 \
		and _screen.facility_data.get("inventory_equipment") is Array \
		and _screen.facility_data.get("base_items") is Dictionary \
		and _screen.facility_data.get("affix_families") is Dictionary \
		and active.get("equipped_item_ids") is Dictionary \
		and _screen.facility_data.get("resolved_build") is Dictionary


func _on_road() -> bool:
	return _screen.facility_data.get("expedition", false)


func _build_real_loadout() -> void:
	var slots := UiKit.as_array(_screen.facility_data.get("equipment_slots", []))
	var open := UiKit.as_array(_screen.facility_data.get("prototype_open_slots", []))
	var active := UiKit.as_dictionary(_screen.facility_data.get("active_build", {}))
	var equipped := UiKit.as_dictionary(active.get("equipped_item_ids", {}))
	var inventory := UiKit.as_array(_screen.facility_data.get("inventory_equipment", []))
	_normalize_focus_slot(open)
	var stage := Control.new()
	stage.name = "LoadoutConceptRoot"
	stage.custom_minimum_size = Vector2(_screen.layout_frame.x, maxf(570,_screen.layout_frame.y))
	stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.cards.add_child(stage)
	_screen.facility_root = stage
	var regions := FacilityLayoutScript.loadout_regions(Vector2(_screen.layout_frame.x,maxf(570,_screen.layout_frame.y)))
	var slot_column := _workbench_region(stage,"LoadoutSlotsRegion",regions.slots)
	var left := _workbench_region(stage,"LoadoutLockedRegion",regions.locked)
	var right := _workbench_region(stage,"LoadoutCompareRegion",regions.compare)
	var hero := _workbench_region(stage,"LoadoutHeroRegion",regions.hero)
	var rail := UiKit.flat_style(Color("10171ce6"), Color.TRANSPARENT)
	(left.get_parent() as ScrollContainer).add_theme_stylebox_override("panel", rail)
	slot_column.add_theme_constant_override("separation", 0)
	var short: bool = _on_road() and regions.locked.size.y<390
	if _on_road():
		left.add_theme_constant_override("separation",4 if short else 5)
	_build_slot_grid(slot_column, slots, open, equipped, inventory, {})
	var field_book := _build_loadout_skill_strip(left)
	var locked: VBoxContainer = FacilityWidgets.section_in(left, "" if _on_road() else "Ranger", "ClosedEquipmentSlots")
	var locked_style := UiKit.flat_style(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, Vector4(12, 1, 12, 1) if short else Vector4(12, 4, 12, 4))
	_screen.section_panel(locked).add_theme_stylebox_override("panel", locked_style)
	locked.add_theme_constant_override("separation", 2)
	var reason: Label = FacilityWidgets.note_label(_resolved_build_fact_lines()[1].get_slice("    Class:", 0))
	reason.name = "ClosedSlotReason"
	if field_book != null:
		var record := HBoxContainer.new()
		record.name = "LoadoutTrainingRecord"
		locked.add_child(record)
		var level := FacilityWidgets.note_label(tr("Ranger  ·  Lv.%d" if field_book.ratio.is_empty() else "Lv.%d") % field_book.level)
		level.autowrap_mode = TextServer.AUTOWRAP_OFF
		level.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		level.add_theme_color_override("font_color", ShellThemeScript.AMBER)
		record.add_child(level)
		reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		reason.size_flags_stretch_ratio = 2.0
		reason.text = "Iven’s Range · Untested" if field_book.ratio.is_empty() else "%s  ·  %s" % [tr(PlayerReadableBuildScript.growth_title(field_book.report)),tr("%s arrows/hit")%field_book.ratio]
		if not field_book.ratio.is_empty():
			reason.add_theme_color_override("font_color", Color("86e3cb"))
		reason.tooltip_text = "The trial at Iven’s Range applies only to the build you tested."
		record.add_child(reason)
	else:
		locked.add_child(reason)
	if regions.locked.size.x >= LOADOUT_SKILL_TWO_COLUMN_REGION_MIN_WIDTH:
		_add_worn_totals(locked,_on_road() and regions.locked.size.y >= 466)
		if field_book != null and regions.locked.size.y >= 580:
			Kit.worn_effects(locked,field_book,_screen)
	var slot_reference := Button.new()
	slot_reference.name = "ClosedSlotReferenceToggle"
	slot_reference.tooltip_text = "See which slots are open."
	slot_reference.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_reference.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_reference.pressed.connect(_on_closed_slot_reference_pressed)
	var reference_actions := HBoxContainer.new()
	reference_actions.name = "LoadoutReferenceActions"
	reference_actions.add_theme_constant_override("separation", 6)
	left.add_child(reference_actions)
	slot_reference.text = "Slot Details"
	slot_reference.add_theme_font_size_override("font_size", 18)
	reference_actions.add_child(slot_reference)
	_build_character_column(hero)
	_build_slot_compare(open, equipped, inventory, {"parent":right,"height":regions.compare.size.y})
	_build_loadout_details_entry(reference_actions)


## What the worn set adds up to right now, read from the resolved build. Narrow
## rails leave this to Build Details.
func _add_worn_totals(parent: Container, extended: bool) -> void:
	var totals := UiKit.as_dictionary(UiKit.as_dictionary(_screen.facility_data.get("resolved_build", {})).get("final_parameters", {}))
	var by_key := {}
	for row in EquipmentComparisonScript.comparison_rows(totals, totals):
		by_key[row.key] = row
	var table := GridContainer.new()
	table.name = "LoadoutWornTotals"
	table.columns = 2
	table.add_theme_constant_override("v_separation", 2 if _on_road() else 0)
	table.add_theme_constant_override("h_separation", 10 if _on_road() else 4)
	parent.add_child(table)
	var shown := WORN_TOTALS.duplicate()
	if extended:
		shown.append_array(["d","T","turn","critical_chance"])
	for key in shown:
		if not by_key.has(key):
			continue
		var cell: Container = table
		var everlife: bool = _on_road() and key == "max_health" and PlayerReadableBuildScript.immortal(_screen.profile)
		var caption: String = "Life" if everlife else by_key[key].label
		if _on_road():
			cell = HBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_theme_constant_override("separation",8)
			table.add_child(cell)
			var icon := Enamel.get_icon("light") if everlife else StatIcons.icon(key)
			var mark := UiKit.icon_node(icon,Vector2(32,32),false,TextureRect.STRETCH_SCALE)
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cell.add_child(mark)
			# Keep long decimal readings on a separate baseline at every width.
			var lines := VBoxContainer.new()
			lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lines.add_theme_constant_override("separation",-9)
			cell.add_child(lines)
			cell = lines
		var heading := FacilityWidgets.note_label(caption)
		heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(heading)
		var value: Label = FacilityWidgets.note_label("Immortal" if everlife else by_key[key].before_text)
		if everlife:
			value.name = "WornLife"
			value.mouse_filter = Control.MOUSE_FILTER_PASS
			value.tooltip_text = PlayerReadableBuildScript.EVERLIFE_HINT
		value.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if _on_road() else Control.SIZE_SHRINK_END
		value.custom_minimum_size.x = 0 if _on_road() else 84
		value.autowrap_mode = TextServer.AUTOWRAP_OFF if _on_road() else TextServer.AUTOWRAP_WORD_SMART
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if _on_road():
			value.add_theme_font_size_override("font_size", 21)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_override("font", ShellThemeScript.data_font())
		value.add_theme_color_override("font_color", Guide.JADE if everlife else ShellThemeScript.BONE)
		cell.add_child(value)


func _workbench_region(stage: Control, node_name: String, rect: Rect2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name
	scroll.position = rect.position
	scroll.size = rect.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ShellThemeScript.hide_passive_scrollbar_chrome(scroll)
	stage.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",8)
	scroll.add_child(column)
	return column


## The resolved-Build facts are reference data, not the decision: they stay behind
## one labeled toggle below the comparison, so the first screen of the page is the
## slot strip and the current item against its candidates.


## The action catalog starts the lower-left lane, before the locally scrollable
## locked equipment slots. Each equipped skill plus the always-available dodge
## names its binding and real cooldown; opening one description uses a bounded
## dialog, so complete copy never moves the equipment comparison or turns three
## long descriptions into one wall of text.
func _build_loadout_skill_strip(parent: Container) -> Guide.Readings:
	var regions := FacilityLayoutScript.loadout_regions(Vector2(_screen.layout_frame.x, maxf(570.0, _screen.layout_frame.y)))
	if _on_road():
		var book := Guide.Readings.new()
		book.configure(_screen.facility_data, _screen.facility_data.get("ranger_level", 1),
			_screen.skill_registry, _screen.readable_build)
		var kit := Kit.new(book, regions.locked.size.x < LOADOUT_SKILL_TWO_COLUMN_REGION_MIN_WIDTH)
		kit.requested.connect(_on_skill_summary_pressed)
		parent.add_child(kit)
		return book
	var row := GridContainer.new()
	row.name = "LoadoutSkillStrip"
	row.columns = 2 if float((regions.locked as Rect2).size.x) >= LOADOUT_SKILL_TWO_COLUMN_REGION_MIN_WIDTH else 1
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 4)
	parent.add_child(row)
	var skills := UiKit.as_array(UiKit.as_dictionary(_screen.facility_data.get("active_build", {})).get("skills", [])).duplicate()
	while skills.size() < 3:
		skills.append("")
	skills = skills.slice(0, 3)
	skills.append("basic_dodge")
	for index in skills.size():
		var skill_id := String(skills[index]).strip_edges()
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 48.0
		for state in ["normal", "hover", "pressed", "disabled"]:
			var skin := ShellThemeScript.panel_style("button" if state == "normal" else ("selected" if state == "pressed" else state))
			skin.content_margin_top = 3
			skin.content_margin_bottom = 3
			skin.content_margin_left = 4
			skin.content_margin_right = 4
			button.add_theme_stylebox_override(state, skin)
		# Exactly one authored break: the compact cooldown uses the short seconds
		# token so the icon, binding and value all fit without a third soft-wrapped
		# line in the narrow two-column lane.
		button.autowrap_mode = TextServer.AUTOWRAP_OFF
		button.add_theme_font_size_override("font_size", 18)
		button.focus_mode = Control.FOCUS_ALL
		if skill_id.is_empty():
			button.name = "SkillSummary_empty_%d" % (index + 1)
			button.text = "Slot %d\nLocked" % (index + 1)
			UiKit.set_action_disabled(button, true)
			button.tooltip_text = "This skill slot unlocks through the main quest"
			row.add_child(button)
			continue
		var skill := _player_skill_entry(skill_id)
		button.name = "SkillSummary_%s" % UiKit.stable_node_token(skill_id)
		button.text = _screen.compact_skill_text(skill, index + 1)
		button.tooltip_text = "Click to view %s's full targeting, effects, cooldown, synergies, and limits" % String(skill.get("name", "this skill"))
		var texture: Texture2D = _screen.skill_icons.icon(skill_id)
		if texture != null:
			button.icon = texture
			button.expand_icon = false
			button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			button.set_meta("canonical_id", "action.%s" % skill_id)
		button.pressed.connect(_on_skill_summary_pressed.bind(skill_id))
		row.add_child(button)
	return null


func _on_skill_summary_pressed(skill_id: String) -> void:
	if _screen.skill_detail_dialog == null:
		return
	var skill := _player_skill_entry(skill_id)
	if skill.is_empty() and not (_on_road() and skill_id in Guide.Readings.ORDER):
		return
	var dialog: AcceptDialog = _screen.skill_detail_dialog
	var side := bool(_screen.facility_data.get("expedition",false))
	var guide := dialog.get_node_or_null("RangerGuide") as Guide
	_screen.skill_detail_scroll.visible = not side
	_screen.skill_detail_reading_surface.visible = not side
	if guide != null:
		guide.visible = side
	if side:
		if guide == null:
			guide = Guide.new()
			dialog.add_child(guide)
		dialog.title = "Skill and Build Details"
		guide.show_guide(_screen.facility_data, _screen.facility_data.get("ranger_level",1),
			_screen.skill_registry, _screen.readable_build, skill_id, PlayerReadableBuildScript.immortal(_screen.profile))
		return
	var readable_text: String = _screen.readable_build.format_skill(skill)
	_screen.skill_detail_dialog.title = "Full Skill Details · %s" % String(skill.get("name", "Skill"))
	_screen.skill_detail_dialog.dialog_text = ""
	_screen.skill_detail_text.text = FacilityItemText.skill_detail_paragraphs(readable_text)
	_screen.skill_detail_scroll.scroll_vertical = 0
	Modal.present(_screen.skill_detail_dialog,Vector2i(760,500))
	_layout_skill_detail_dialog.call_deferred()


## Keep the complete player-readable description inside the fixed dialog body. The
## title belongs to AcceptDialog's title bar and its close button remains in the
## dialog footer, so only the description can scroll.
func _layout_skill_detail_dialog() -> void:
	if not is_instance_valid(_screen):
		return
	if _screen.skill_detail_dialog == null or _screen.skill_detail_scroll == null or _screen.skill_detail_text == null:
		return
	if _screen.facility_data.get("expedition",false):
		return
	var dialog_size: Vector2 = _screen.skill_detail_dialog.get_visible_rect().size
	var body_position := Vector2(20.0, 44.0)
	var body_size := Vector2(maxf(0.0, dialog_size.x - 40.0), maxf(0.0, dialog_size.y - 116.0))
	_screen.skill_detail_reading_surface.position = body_position - Vector2(8, 8)
	_screen.skill_detail_reading_surface.size = body_size + Vector2(16, 16)
	_screen.skill_detail_scroll.position = body_position
	_screen.skill_detail_scroll.size = body_size
	# Reserve the scrollbar lane while wrapping. This guarantees that a long key,
	# parameter name or Chinese phrase wraps vertically instead of producing a
	# horizontal overflow.
	_screen.skill_detail_text.custom_minimum_size.x = maxf(0.0, body_size.x - 18.0)
	_screen.skill_detail_text.size.x = _screen.skill_detail_text.custom_minimum_size.x
	_fit_skill_detail_text.call_deferred()


## Label's wrapped height is resolved after it knows the scroll viewport width.
## Feed that resolved height back as the scroll child's minimum so the outer
## ScrollContainer receives a real vertical overflow instead of a clipped label.
func _fit_skill_detail_text() -> void:
	if not is_instance_valid(_screen):
		return
	if _screen.skill_detail_scroll == null or _screen.skill_detail_text == null:
		return
	var content_width: float = maxf(0.0, _screen.skill_detail_scroll.size.x - 18.0)
	_screen.skill_detail_text.custom_minimum_size = Vector2(content_width, 0.0)
	_screen.skill_detail_text.size = Vector2(content_width, 0.0)
	var wrapped_height: float = _screen.skill_detail_text.get_minimum_size().y
	_screen.skill_detail_text.custom_minimum_size = Vector2(content_width, wrapped_height)
	_screen.skill_detail_text.size = Vector2(content_width, wrapped_height)


func _player_skill_entry(skill_id: String) -> Dictionary:
	for registry_key in ["early_skill_registry", "skill_registry", "skills"]:
		var entry := UiKit.as_dictionary(UiKit.as_dictionary(_screen.facility_data.get(registry_key, {})).get(skill_id, {}))
		if not entry.is_empty():
			return entry
	return _screen.skill_registry.get_skill(skill_id)



func _build_loadout_details_entry(parent: Container) -> void:
	var toggle := Button.new()
	toggle.name = "LoadoutDetailsToggle"
	toggle.text = "Build Details"
	toggle.add_theme_font_size_override("font_size", 18)
	toggle.tooltip_text = "Check stats, growth and connected effects."
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.pressed.connect(_on_loadout_details_reference_pressed)
	parent.add_child(toggle)


func _on_loadout_details_reference_pressed() -> void:
	if _on_road():
		_on_skill_summary_pressed("build")
		return
	var lines := _resolved_build_fact_lines()
	var active := UiKit.as_dictionary(_screen.facility_data.get("active_build", {}))
	for kind in ["runes", "laws"]:
		for value in UiKit.as_array(active.get(kind, [])):
			lines.append(_player_modifier_name(FacilityItemText.display_value(value)))
	_screen.show_item_detail("Build Reference", "\n".join(lines), _screen.get_action_button("LoadoutDetailsToggle"))
	_screen.item_detail_dialog.title = "Build Details"


func _on_closed_slot_reference_pressed() -> void:
	if _screen.item_detail_dialog == null or _screen.item_detail_dialog_text == null:
		return
	var slots := UiKit.as_array(_screen.facility_data.get("equipment_slots", []))
	var open := UiKit.as_array(_screen.facility_data.get("prototype_open_slots", []))
	if _on_road():
		var dialog: AcceptDialog = _screen.item_detail_dialog
		_screen.item_detail_return_focus = _screen.get_action_button("ClosedSlotReferenceToggle")
		dialog.title = "Slot Details"
		dialog.dialog_text = ""
		_screen.item_detail_scroll.hide()
		var sheet := dialog.get_node_or_null("ItemInspector") as Control
		if sheet:
			sheet.hide()
		var closet := dialog.get_node_or_null("Wardrobe") as Wardrobe
		if not closet:
			closet = Wardrobe.new()
			dialog.add_child(closet)
			closet.compared.connect(_wardrobe_selected)
		closet.show()
		var names := {}
		for entry: Dictionary in _screen.facility_data.get("inventory_equipment", []):
			names[entry.instance_id] = {"title":_screen.item_display_name(entry),"base":entry.base_item_id}
		closet.present(_screen.facility_data, names, _screen.focus_slot)
		return
	var lines: Array[String] = ["All 12 Slot States"]
	for raw_slot in slots:
		var slot := String(raw_slot)
		lines.append("%s: %s" % [_slot_title(slot), "Available" if slot in open else "Unavailable"])
	_screen.show_item_detail("Slot Reference", "\n".join(lines), _screen.get_action_button("ClosedSlotReferenceToggle"))
	_screen.item_detail_dialog.title = "All Slot Details"


func _wardrobe_selected(slot: String) -> void:
	_screen.item_detail_return_focus = null
	_on_slot_focus_pressed(slot)
	var focus: Control = _screen.get_action_button("SlotFocus_" + slot)
	if focus:
		Modal.focus_next_frame(focus)


## Readable reference facts for the complete build dialog. Growth classification
## is revealed only by a training report for the current build fingerprint.
func _resolved_build_fact_lines() -> Array[String]:
	var resolved := UiKit.as_dictionary(_screen.facility_data.get("resolved_build", {}))
	var parameters := UiKit.as_dictionary(resolved.get("final_parameters", {}))
	var parameter_lines: Array[String] = []
	for parameter in PlayerReadableBuildScript.PARAMETER_ORDER:
		parameter_lines.append(_screen.readable_build.format_parameter(parameter, parameters.get(parameter, null)))
	var fingerprint := String(resolved.get("build_fingerprint", ""))
	var training := UiKit.as_dictionary(_screen.facility_data.get("training", {}))
	var classification := "Unverified"
	var report := FacilityItemText.matched_training_report(training, fingerprint)
	if not report.is_empty():
		var reported := String(report.get("state", "")).strip_edges()
		if not reported.is_empty():
			classification = reported
	classification = String(_screen.TRAINING_GROWTH_NAMES.get(classification, classification))
	return [
		"Final Stats: " + "  ·  ".join(parameter_lines),
		"Growth Classification: %s    Class: %s" % [classification, String({"ranger":"Ranger", "alchemist":"Alchemist", "mage":"Mage"}.get(String(_screen.profile.get("initial_class", "")), "Not Created"))],
		"Linked Effects: %s" % FacilityItemText.resolved_interface_facts_text(resolved.get("connected_interfaces", [])),
		"Missing Effects: %s" % FacilityItemText.resolved_interface_facts_text(resolved.get("missing_interfaces", [])),
	]


## The formal 12-slot state as one grid, in the published table's own order: the four
## open slots carry their equipped base, their real state word and their focus
## control, the locked ones keep their outline, their published Chinese name and their
## lock reason and offer no action at all. The two groups are laid out where the
## approved cell puts them: the open slots form the first row of the page, and the
## locked remainder is a compact grid of one-line cells below the decision. The grid
## works out how many columns it needs from the frame the page froze, so a 1024-wide
## frame stacks the strip instead of shrinking a cell below the 64px icon display.
func _build_slot_grid(parent: Container, equipment_slots: Array, open_slots: Array, equipped_ids: Dictionary, inventory: Array, _composition: Dictionary) -> void:
	var section: VBoxContainer = FacilityWidgets.section_in(parent, "", "OpenSlotStrip")
	_screen.section_panel(section).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var row := GridContainer.new()
	row.name = "OpenSlotRow"
	row.columns = 4
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 4)
	section.add_child(row)
	for raw_slot in open_slots:
		var slot := String(raw_slot)
		if slot in equipment_slots:
			row.add_child(_slot_cell(slot,equipped_ids,inventory,true,0,0))


func _slot_cell(slot: String, equipped_ids: Dictionary, inventory: Array, _open_slot: bool, _cell_width: int, _cell_height: int) -> PanelContainer:
	var item: Dictionary = _screen.inventory_item_by_id(inventory, String(equipped_ids.get(slot,"")))
	var focused: bool = slot == _screen.focus_slot
	var token := UiKit.stable_node_token(slot)
	var cell := PanelContainer.new()
	cell.name = "LoadoutSlotCell_" + token
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_stylebox_override("panel", _slot_tab_box(focused, false))
	var horizontal: bool = _screen.layout_frame.x >= 1160
	var row: BoxContainer = HBoxContainer.new() if horizontal else VBoxContainer.new()
	row.add_theme_constant_override("separation", 8 if horizontal else 0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.custom_minimum_size.y = 92 if horizontal else 132
	cell.add_child(row)
	var canonical: String = _screen.art.canonical_id("equipment_slot",slot) if item.is_empty() else _screen.art.canonical_id("equipment_base",String(item.get("base_item_id","")))
	var texture: Texture2D = _screen.body_icon_texture(canonical)
	if item.is_empty() and _on_road():
		texture = Wardrobe.emblem(slot)
	var socket: Control = null
	if texture != null:
		var icon: TextureRect = FacilityWidgets.icon_node(texture,FacilityArtScript.ICON_NATIVE_SIZE,true)
		icon.name = "SlotIcon_" + token
		icon.set_meta("canonical_id",canonical)
		var mount: PanelContainer = EquipmentBackpackGridScript.mounted(icon, 76 if horizontal else 72,
			FacilityItemDetailScript.item_traits(item, _affix_families()), item.is_empty(), focused)
		socket = mount.get_node("ItemSocket")
		row.add_child(mount)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	var title: Label = FacilityWidgets.note_label(_slot_title(slot))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if horizontal else HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	# The worn item names itself. Its socket and this line are the equipped state.
	var worn_name: String = "Unequipped" if item.is_empty() else _screen.equipment_model.base_title(item)
	var state: Label = FacilityWidgets.note_label(worn_name)
	state.horizontal_alignment = title.horizontal_alignment
	state.max_lines_visible = 2 if horizontal else 1
	state.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	state.add_theme_constant_override("line_spacing", 0)
	if not item.is_empty():
		state.add_theme_font_override("font", ShellThemeScript.data_font())
		state.add_theme_color_override("font_color", EquipmentBackpackGridScript.CANDLE if focused else ShellThemeScript.BONE)
	column.add_child(state)
	var button := WornSlot.new()
	button.name = "SlotFocus_" + token
	button.flat = true
	button.tooltip_text = "Current Comparison" if focused else "Compare With · " + _slot_title(slot)
	if not item.is_empty():
		if _on_road():
			button.show_worn(item,_screen.item_display_name(item),_screen.readable_build,FacilityItemDetailScript.item_traits(item,_affix_families()))
		else:
			button.tooltip_text += "\n%s\n%s" % [_screen.item_display_name(item), _screen.item_difference_summary_text(item)]
	button.pressed.connect(_on_slot_focus_pressed.bind(slot))
	var show_hover := func(hot: bool) -> void:
		cell.add_theme_stylebox_override("panel", _slot_tab_box(focused, hot))
		if socket != null:
			socket.set("hovered", hot)
	button.mouse_entered.connect(show_hover.bind(true))
	button.mouse_exited.connect(show_hover.bind(false))
	cell.add_child(button)
	return cell


## The compared slot warms up and carries the candle edge that the bag below
## repeats, so the two read as one selection.
func _slot_tab_box(focused: bool, hot: bool) -> StyleBoxFlat:
	var box := UiKit.flat_style(Color("2a2015f2") if focused else Color("22303af2") if hot else Color("131b21eb"),
		Color("efb968") if focused else Color("8a6440"), 0, 0, Vector4(8, 0, 6, 0) if _screen.layout_frame.x >= 1160 else Vector4(2, 0, 2, 0))
	box.border_width_bottom = 3 if focused else 1
	return box


func _affix_families() -> Dictionary:
	return UiKit.as_dictionary(_screen.facility_data.get("affix_families", {}))


func _build_slot_compare(open_slots: Array, equipped_ids: Dictionary, inventory: Array, composition: Dictionary) -> void:
	var section: VBoxContainer = FacilityWidgets.section_in(composition.get("parent", _screen.cards), "", "SlotCompareSection")
	_screen.section_panel(section).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if _screen.focus_slot.is_empty() or _screen.focus_slot not in open_slots:
		section.add_child(FacilityWidgets.note_label("No available slots on this page can be compared."))
		return
	var candidates_panel: VBoxContainer = FacilityWidgets.section_in(section, "" if _on_road() else "Equipment Backpack · %s" % _slot_title(_screen.focus_slot), "CandidateListPanel_%s" % UiKit.stable_node_token(_screen.focus_slot))
	var panel_style := ShellThemeScript.reading_surface()
	panel_style.content_margin_top = 12
	panel_style.content_margin_bottom = 12
	panel_style.border_color = Color("efb968")
	_screen.section_panel(candidates_panel).add_theme_stylebox_override("panel", panel_style)
	FacilityItemDetailScript.engrave(_screen.section_panel(candidates_panel))
	candidates_panel.add_theme_constant_override("separation", 4)
	var alternatives := _same_slot_candidates(_screen.focus_slot, String(equipped_ids.get(_screen.focus_slot, "")), inventory)
	_build_candidate_filters(candidates_panel, alternatives)
	_screen.candidate_results = VBoxContainer.new()
	_screen.candidate_results.name = "CandidateResults"
	_screen.candidate_results.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	candidates_panel.add_child(_screen.candidate_results)
	_refresh_candidate_results()


func _refresh_candidate_results() -> void:
	if not is_instance_valid(_screen.candidate_results):
		return
	UiKit.clear_children(_screen.candidate_results)
	_screen.loadout_backpack_detail = null
	_screen.loadout_backpack_detail_region = null
	_screen.loadout_empty_hint = null
	_screen.loadout_detail_pointer_inside = false
	_screen.loadout_backpack_items = []
	var active := UiKit.as_dictionary(_screen.facility_data.get("active_build", {}))
	var equipped_id := String(UiKit.as_dictionary(active.get("equipped_item_ids", {})).get(_screen.focus_slot, ""))
	var inventory := UiKit.as_array(_screen.facility_data.get("inventory_equipment", []))
	var current: Dictionary = _screen.inventory_item_by_id(inventory, equipped_id)
	var all_alternatives := _same_slot_candidates(_screen.focus_slot, equipped_id, inventory)
	var alternatives := _filter_sort_candidates(all_alternatives)
	_screen.candidate_filter_bar.set_result_count(alternatives.size(), all_alternatives.size())
	if current.is_empty() and alternatives.is_empty():
		if _on_road() and not all_alternatives.is_empty():
			_screen.candidate_results.add_child(_screen.candidate_filter_bar.empty_results(false))
			return
		var advice := "No matches. Choose Clear to start over." if _on_road() else "No candidates match. Click Reset to view all."
		_screen.candidate_results.add_child(FacilityWidgets.note_label(advice if not all_alternatives.is_empty() else "No replacement candidates for this slot."))
		return
	# Inventory density lives in one icon grid. Hover, keyboard focus, and controller
	# focus all select the same one-item detail pane, so long prose is instantiated
	# once rather than once per inventory item.
	_screen.loadout_backpack_items = []
	if not current.is_empty():
		_screen.loadout_backpack_items.append(current.duplicate(true))
	_screen.loadout_backpack_items.append_array(alternatives.duplicate(true))
	_screen.loadout_backpack_equipped_id = equipped_id
	if not _screen.loadout_backpack_pinned_id.is_empty() and _screen.inventory_item_by_id(_screen.loadout_backpack_items, _screen.loadout_backpack_pinned_id).is_empty():
		_screen.loadout_backpack_pinned_id = ""
	_screen.loadout_backpack_selection = _screen.loadout_review_instance_id if not _screen.inventory_item_by_id(_screen.loadout_backpack_items, _screen.loadout_review_instance_id).is_empty() else _screen.loadout_backpack_pinned_id
	if _on_road() and not _screen.loadout_backpack_pinned_id.is_empty():
		_screen.loadout_backpack_selection = _screen.loadout_backpack_pinned_id
	if not _reflow_item.is_empty() and not _screen.inventory_item_by_id(_screen.loadout_backpack_items,_reflow_item).is_empty():
		_screen.loadout_backpack_selection = _reflow_item
	if _screen.loadout_backpack_selection.is_empty() and not alternatives.is_empty():
		_screen.loadout_backpack_selection = String(alternatives[0].instance_id)
	var backpack_row: HBoxContainer = FacilityWidgets.make_row("CandidateBackpackRow")
	# Keep pointer travel from an icon into its shared action pane continuous.
	backpack_row.add_theme_constant_override("separation", 0)
	var detail_height := maxf(246.0, float(FacilityLayoutScript.loadout_regions(Vector2(_screen.layout_frame.x, maxf(570, _screen.layout_frame.y))).compare.size.y) - (76.0 if _on_road() else 160.0))
	_screen.candidate_results.add_child(backpack_row)
	var backpack := EquipmentBackpackGridScript.new()
	# Give the comparison most of the width; larger windows add one icon column.
	var backpack_columns: int = 3 if _screen.layout_frame.x >= 1400.0 else 2
	var backpack_width := float(backpack_columns * 76 + (backpack_columns - 1) * 6)
	backpack.custom_minimum_size.x = backpack_width
	var initial_backpack_id: String = _screen.loadout_backpack_selection if not _screen.loadout_backpack_selection.is_empty() else equipped_id
	# As many rows as the comparison beside it is tall, with room for the pager.
	var cell_step := EquipmentBackpackGridScript.CELL_SIZE.y + EquipmentBackpackGridScript.CELL_GAP
	var row_limit := 5 if _on_road() and detail_height >= 456 and _screen.loadout_backpack_items.size() > backpack_columns * 3 else MAX_BAG_ROWS
	var backpack_rows := clampi(floori((detail_height - EquipmentBackpackGridScript.PAGER_HEIGHT - 4.0) / cell_step), 2, row_limit)
	var entries: Array = FacilityItemDetailScript.mark_entries(
		_screen.backpack_entries(_screen.loadout_backpack_items, "CandidateBackpackIcon"), _screen.loadout_backpack_items, _affix_families())
	backpack.pin_on_click = _on_road()
	backpack.configure(entries, initial_backpack_id, backpack_columns, "CandidateBackpack", backpack_rows)
	# configure() gives the reusable picker expand/fill defaults; override them only
	# after configuration so this lane stays at its measured grid width.
	backpack.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if _on_road():
		backpack.comparison_changed.connect(_on_comparison_changed)
		backpack.restore_pin(_screen.loadout_backpack_pinned_id)
		backpack.page_changed.connect(_on_gear_page.bind(backpack))
	backpack.item_inspected.connect(_on_loadout_backpack_inspected)
	backpack.item_activated.connect(_on_loadout_backpack_activated)
	backpack_row.add_child(backpack)
	if _on_road():
		_words = WordKey.new()
		backpack.add_child(_words)
	_screen.loadout_empty_hint = VBoxContainer.new()
	_screen.loadout_empty_hint.name = "BackpackInspectionHint"
	_screen.loadout_empty_hint.alignment = BoxContainer.ALIGNMENT_CENTER
	_screen.loadout_empty_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen.loadout_empty_hint.custom_minimum_size.y = detail_height
	if _on_road() and alternatives.is_empty() and not all_alternatives.is_empty():
		_screen.loadout_empty_hint.add_child(_screen.candidate_filter_bar.empty_results(not current.is_empty()))
	elif not _on_road():
		var empty := alternatives.is_empty() and not all_alternatives.is_empty()
		var hint_title: Label = FacilityWidgets.body_label("No Matching Candidates" if empty else "Choose a piece of loot to see what it changes")
		hint_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_screen.loadout_empty_hint.add_child(hint_title)
		var hint_note: Label = FacilityWidgets.note_label("Click Reset to view all\nEquipped items can still be inspected" if empty else "Hover to inspect · Click to pin comparison")
		hint_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_screen.loadout_empty_hint.add_child(hint_note)
	backpack_row.add_child(_screen.loadout_empty_hint)
	_screen.loadout_backpack_detail_region = Control.new()
	_screen.loadout_backpack_detail_region.name = "BackpackDetail"
	_screen.loadout_backpack_detail_region.custom_minimum_size = Vector2(0, detail_height)
	_screen.loadout_backpack_detail_region.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen.loadout_backpack_detail_region.clip_contents = true
	_screen.loadout_backpack_detail_region.mouse_entered.connect(_on_loadout_detail_mouse_entered)
	_screen.loadout_backpack_detail_region.mouse_exited.connect(_on_loadout_detail_mouse_exited)
	backpack_row.add_child(_screen.loadout_backpack_detail_region)
	_screen.loadout_backpack_detail = VBoxContainer.new()
	_screen.loadout_backpack_detail.name = "BackpackDetailContent"
	_screen.loadout_backpack_detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.loadout_backpack_detail.offset_left = 16.0
	_screen.loadout_backpack_detail.offset_top = 4.0
	_screen.loadout_backpack_detail.offset_right = -8.0
	_screen.loadout_backpack_detail.offset_bottom = -4.0
	_screen.loadout_backpack_detail_region.add_child(_screen.loadout_backpack_detail)
	if _on_road() and _screen.loadout_backpack_selection.is_empty() and not current.is_empty() and all_alternatives.is_empty():
		_screen.loadout_backpack_selection = equipped_id
	if _screen.loadout_backpack_selection.is_empty():
		_screen.loadout_backpack_detail_region.visible = false
	else:
		_render_loadout_backpack_detail(_screen.loadout_backpack_selection)


func _on_comparison_changed(pin: String, cue: String) -> void:
	_screen.loadout_backpack_pinned_id = pin
	if is_instance_valid(_screen.candidate_filter_bar):
		_screen.candidate_filter_bar.set_comparison_cue(cue)


func _on_gear_page(_index: int, _total: int, backpack: EquipmentBackpackGrid) -> void:
	var ids := backpack.visible_instance_ids()
	if ids.is_empty():
		return
	_screen.loadout_backpack_pinned_id = ""
	var choice := ids[0]
	if choice == _screen.loadout_backpack_equipped_id and ids.size() > 1:
		choice = ids[1]
	backpack.select_item(choice)
	_on_loadout_backpack_inspected(choice)


func _on_loadout_backpack_inspected(instance_id: String) -> void:
	if instance_id.is_empty():
		# Focus transfer from an inventory cell to an action in the shared detail
		# pane settles after the cell's focus_exited signal. Decide on the next idle
		# turn so moving toward "Full Details" does not destroy the button mid-click.
		_finish_loadout_backpack_exit.call_deferred()
		return
	if instance_id == _screen.loadout_backpack_selection:
		return
	_screen.loadout_backpack_selection = instance_id
	_render_loadout_backpack_detail(instance_id)


func _on_loadout_backpack_activated(instance_id: String) -> void:
	if _screen.inventory_item_by_id(_screen.loadout_backpack_items, instance_id).is_empty():
		return
	_screen.loadout_backpack_pinned_id = instance_id
	if _on_road():
		var rack := _screen.find_child("EquipmentBackpack",true,false) as EquipmentBackpackGrid
		if rack:
			_screen.loadout_backpack_pinned_id = rack.pinned_item()
		return
	_screen.loadout_backpack_selection = instance_id
	_render_loadout_backpack_detail(instance_id)


func _on_loadout_detail_mouse_entered() -> void:
	_screen.loadout_detail_pointer_inside = true


func _on_loadout_detail_mouse_exited() -> void:
	_screen.loadout_detail_pointer_inside = false
	_finish_loadout_backpack_exit.call_deferred()


func _finish_loadout_backpack_exit() -> void:
	if not is_instance_valid(_screen) or _on_road():
		return
	if _screen.item_detail_dialog != null and _screen.item_detail_dialog.visible:
		return
	if _screen.loadout_detail_pointer_inside:
		return
	var focus_owner: Control = _screen.get_viewport().gui_get_focus_owner() if _screen.get_viewport() != null else null
	if focus_owner != null and _screen.loadout_backpack_detail_region != null \
		and (_screen.loadout_backpack_detail_region == focus_owner or _screen.loadout_backpack_detail_region.is_ancestor_of(focus_owner)):
		return
	var backpack: Node = _screen.find_child("EquipmentBackpack", true, false)
	if backpack is EquipmentBackpackGrid \
		and not String(backpack.inspected_item_id()).is_empty():
		return
	if not _screen.loadout_backpack_pinned_id.is_empty() \
		and not _screen.inventory_item_by_id(_screen.loadout_backpack_items, _screen.loadout_backpack_pinned_id).is_empty():
		_screen.loadout_backpack_selection = _screen.loadout_backpack_pinned_id
		if backpack is EquipmentBackpackGrid:
			backpack.select_item(_screen.loadout_backpack_pinned_id)
		_render_loadout_backpack_detail(_screen.loadout_backpack_pinned_id)
		return
	_screen.loadout_backpack_selection = ""
	if backpack is EquipmentBackpackGrid:
		backpack.select_item(_screen.loadout_backpack_equipped_id)
	_render_loadout_backpack_detail("")


func _render_loadout_backpack_detail(instance_id: String) -> void:
	if _screen.loadout_backpack_detail == null or not is_instance_valid(_screen.loadout_backpack_detail):
		return
	UiKit.clear_children(_screen.loadout_backpack_detail)
	var item: Dictionary = _screen.inventory_item_by_id(_screen.loadout_backpack_items, instance_id)
	if is_instance_valid(_words):
		var traits := FacilityItemDetailScript.item_traits(item,_affix_families())
		_words.present(item,_screen.readable_build,traits,_screen.LawForgeScript.MAX_AFFIXES)
		_words.show_capacity(instance_id == _screen.loadout_backpack_equipped_id)
	if is_instance_valid(_screen.loadout_empty_hint):
		_screen.loadout_empty_hint.visible = item.is_empty()
	if item.is_empty():
		if _screen.loadout_backpack_detail_region != null:
			_screen.loadout_backpack_detail_region.visible = false
		return
	if _screen.loadout_backpack_detail_region != null:
		_screen.loadout_backpack_detail_region.visible = true
	if instance_id == _screen.loadout_backpack_equipped_id:
		_add_current_item_backpack_detail(item)
	else:
		_add_candidate_block(_screen.loadout_backpack_detail, item)
	_screen.track_backpack_detail_actions(_screen.loadout_backpack_detail_region, "loadout")


func _add_current_item_backpack_detail(item: Dictionary) -> void:
	var instance_id := String(item.get("instance_id", ""))
	var slot := String(item.get("slot", _screen.focus_slot))
	var token := UiKit.stable_node_token(instance_id)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	_screen.loadout_backpack_detail.add_child(header)
	header.add_child(_item_legend(item))
	var title: Label = FacilityWidgets.heading_label("Equipped · %s" % _screen.item_display_name(item))
	title.name = "BackpackDetailName"
	header.add_child(title)
	# The facts take whatever the fixed pane has left. Actions keep their floor.
	var facts := ScrollContainer.new()
	facts.name = "CurrentItemFacts"
	facts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	facts.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ShellThemeScript.hide_passive_scrollbar_chrome(facts)
	_screen.loadout_backpack_detail.add_child(facts)
	var fact_lines := VBoxContainer.new()
	fact_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_child(fact_lines)
	if _on_road():
		_worn_marks(fact_lines,facts,item)
	else:
		var summary: Label = FacilityWidgets.note_label(_item_inline_summary_text(item))
		summary.name = "CurrentItemSummary_%s" % UiKit.stable_node_token(slot)
		summary.add_theme_color_override("font_color", ShellThemeScript.BONE)
		fact_lines.add_child(summary)
		for raw_affix in UiKit.as_array(item.get("affixes", [])):
			if raw_affix is Dictionary:
				fact_lines.add_child(FacilityWidgets.note_label(_screen.readable_build.format_affix(raw_affix)))
	var actions: HBoxContainer = FacilityWidgets.make_row("BackpackActions")
	_screen.loadout_backpack_detail.add_child(actions)
	var remove: Button = _screen.action_button(actions, "Unequip", "unequip_item", {"slot": slot}, "Unequip_%s" % UiKit.stable_node_token(slot))
	var details: Button = _screen.add_full_item_detail_button(
		actions,
		item,
		"Equipped · %s" % _screen.item_display_name(item),
		_item_summary_text(item, true)
	)
	if _on_road():
		details.text = "Details"
		actions.move_child(details,0)
	var salvage := _salvage_action_for(item, instance_id)
	if not salvage.is_empty():
		var salvage_button := Button.new()
		salvage_button.name = "Salvage_%s" % token
		salvage_button.text = "Salvage and Unequip (%s x%d)" % [String(salvage.get("label", "")), int(salvage.get("amount", 0))]
		salvage_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		salvage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		salvage_button.pressed.connect(_on_salvage_pressed.bind(
			instance_id,
			_salvage_item_identity(item),
			String(salvage.get("operation", "")),
			int(salvage.get("amount", 0)),
			slot
		))
		_quiet_destructive(salvage_button)
		if _on_road():
			salvage_button.tooltip_text = salvage_button.text
			salvage_button.text = "Salvage ×%d" % int(salvage.amount)
			actions.add_child(salvage_button)
			actions.move_child(remove,-1)
		else:
			_screen.loadout_backpack_detail.add_child(salvage_button)


func _worn_marks(parent: Container, facts: ScrollContainer, item: Dictionary) -> void:
	var top := VBoxContainer.new()
	parent.add_child(top)
	var inscriptions := Effects.new()
	top.add_child(inscriptions)
	inscriptions.present(item,_screen.readable_build,FacilityItemDetailScript.item_traits(item,_affix_families()),true)
	var rune := String(item.get("rune_id",""))
	var law := String(item.get("law_id",""))
	if not rune.is_empty():
		top.add_child(Seals.with_icon(rune,FacilityWidgets.body_label(tr("Rune")+"  ·  "+tr(_screen.readable_build.rune_title(rune)),ProjectionView.Jade)))
	if not law.is_empty():
		top.add_child(Seals.with_icon(law,FacilityWidgets.body_label(tr("Law")+"  ·  "+tr(_screen.readable_build.law_title(law)),ProjectionView.Gold)))
	if (rune=="breeding_split" or law=="pack_hunt_mark") and not ProjectionView.split_active(_screen.facility_data.resolved_build):
		var missing := FacilityWidgets.note_label(Pair.missing(_screen.profile,law=="pack_hunt_mark"))
		missing.add_theme_color_override("font_color",ProjectionView.Gold)
		top.add_child(missing)
	var arrows := ProjectionView.new()
	parent.add_child(arrows)
	arrows.present(_screen.facility_data.resolved_build,true,true)
	arrows.accompany(facts,top)
	Cloth.add_to(parent,item,inscriptions.key_stat(),_screen.profile)


## Salvage stays available without competing with Equip. The warning colour
## appears on approach, before the confirmation.
func _quiet_destructive(button: Button) -> void:
	button.add_theme_color_override("font_color", ShellThemeScript.NEUTRAL)
	for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color("f08a78"))


## Show the fixed Ranger portrait beside the equipped slots.
func _build_character_column(parent: Container) -> void:
	var content: VBoxContainer = FacilityWidgets.section_in(parent, "", "LoadoutCharacterPanel")
	content.add_theme_constant_override("separation", 0)
	var box := StyleBoxEmpty.new()
	_screen.section_panel(content).add_theme_stylebox_override("panel",box)
	var studio := TextureRect.new()
	studio.name = "RangerStudio"
	studio.texture = ShellThemeScript.ranger_studio()
	studio.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	studio.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	studio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	studio.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var light := ShaderMaterial.new()
	light.shader = Studio
	studio.material = light
	var panel: PanelContainer = _screen.section_panel(content)
	panel.add_child(studio)
	panel.move_child(studio, 0)
	var row: HBoxContainer = FacilityWidgets.make_row("LoadoutCharacterRow")
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	var view := LoadoutCharacterViewScript.new()
	view.name = "LoadoutCharacterPortrait"
	view.refresh()
	view.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(view)
	_screen.character_view = view
	# The full identity copy remains with the open equipment slots, where it is
	# visible without reducing the authored portrait cell.
	view.tooltip_text = "Current Ranger · Teal Hood · Bow and Saffron Scarf\nEquipment changes stats, not the current appearance."
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := Control.new()
	frame.name = "LoadoutCharacterFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	FacilityItemDetailScript.engrave(frame)
	panel.add_child(frame)
	var caption: Label = FacilityWidgets.note_label("Current Ranger · Teal Hood\nBow and Saffron Scarf · Fixed Appearance")
	caption.name = "LoadoutCharacterCaption"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.visible = false
	content.add_child(caption)


func character_preview_report() -> Dictionary:
	if _screen.character_view == null:
		return {"present": false, "drawing": false, "notes": ["the loadout page built no hero preview"]}
	var report: Dictionary = _screen.character_view.frame_report()
	report["present"] = true
	return report


func _item_legend(item: Dictionary) -> Control:
	var traits := FacilityItemDetailScript.item_traits(item, _affix_families())
	if not _on_road():
		return EquipmentBackpackGridScript.trait_legend(traits)
	var legend := EquipmentBackpackGridScript.named_legend(traits)
	legend.tooltip_text = Effects.description(item,_screen.readable_build)
	legend.accessibility_name = legend.tooltip_text
	return legend


func _add_candidate_block(parent: Container, item: Dictionary) -> void:
	var instance_id := String(item.get("instance_id", ""))
	var token := UiKit.stable_node_token(instance_id)
	var cell := PanelContainer.new()
	cell.name = "CandidateCell_%s" % token
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cell.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	parent.add_child(cell)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 2)
	cell.add_child(content)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	content.add_child(header)
	var legend := _item_legend(item)
	header.add_child(legend)
	var headline := HBoxContainer.new()
	headline.name = "CandidateHeadline_%s" % token
	headline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headline.add_theme_constant_override("separation", 8)
	header.add_child(headline)
	var name_label: Label = FacilityWidgets.heading_label(_screen.item_display_name(item))
	name_label.name = "CandidateName_%s" % token
	headline.add_child(name_label)
	if instance_id == _screen.loadout_review_instance_id:
		var source := "This Run's Drop · Located"
		if _on_road():
			source = "Patrol find" if _screen.facility_data.get("initial_focus",{}).get("patrol_find",false) else "This run"
			if _screen.facility_data.get("return_route","")=="immortality":
				source = "Spire reward"
			elif _screen.facility_data.get("return_route","")=="training":
				source = "Split Shot" if item.get("slot")=="gloves" else "Shared Prey"
		var located: Label = FacilityWidgets.note_label(source)
		if _on_road():
			located.autowrap_mode = TextServer.AUTOWRAP_OFF
			located.size_flags_horizontal = Control.SIZE_SHRINK_END
		located.name = "ReviewedDrop_%s" % token
		located.add_theme_color_override("font_color", ShellThemeScript.AMBER)
		headline.add_child(located)
	var preview_state_text := _candidate_preview_state_text(item)
	var fallback := "Preview" if _on_road() else "Unverified"
	var preview_summary: Label = FacilityWidgets.note_label("Verified" if preview_state_text.begins_with("Sacred Law Preview: Verified") else fallback)
	preview_summary.name = "CandidatePreviewStateSummary_%s" % token
	preview_summary.tooltip_text = preview_state_text
	if _on_road():
		preview_summary.mouse_filter = Control.MOUSE_FILTER_PASS
		preview_summary.tooltip_text = "The trial at Iven’s Range applies only to the build you tested." if preview_summary.text=="Verified" else "No trial yet. Test this gear at Iven’s Range."
	preview_summary.size_flags_horizontal = Control.SIZE_SHRINK_END
	preview_summary.custom_minimum_size.x = 80.0 if _on_road() else 112.0
	preview_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	headline.add_child(preview_summary)
	var actions: HBoxContainer = FacilityWidgets.make_row("BackpackActions")
	var equip: Button = _screen.action_button(actions, "Equip", "equip_item", {"instance_id": instance_id}, "Equip_%s" % token)
	equip.tooltip_text = "Equip and Apply · " + _screen.item_display_name(item)
	var decision_text := "These values include all your gear and talents." if _on_road() else _candidate_decision_text(instance_id)
	var preview := _equip_preview_data(instance_id)
	var comparison_scroll := ScrollContainer.new()
	comparison_scroll.name = "CandidateFactsRow_%s" % token
	comparison_scroll.custom_minimum_size.y = 78
	comparison_scroll.add_theme_stylebox_override("panel", UiKit.flat_style(Color.TRANSPARENT,Color.TRANSPARENT,0,0,Vector4(0,0,10,0)))
	comparison_scroll.focus_mode = Control.FOCUS_ALL
	comparison_scroll.follow_focus = true
	comparison_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	comparison_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(comparison_scroll)
	var comparison_body := VBoxContainer.new()
	comparison_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comparison_body.add_theme_constant_override("separation", 0)
	comparison_scroll.add_child(comparison_body)
	var comparison = EquipmentComparisonScript.new(_on_road(),_screen.readable_build.everlife)
	comparison.name = "CandidateDecision_%s" % token
	comparison.tooltip_text = decision_text
	if _on_road():
		comparison.chance_hints = Exchange.hints(Exchange.rows(_screen.facility_data,item,preview,_screen.readable_build))
	comparison.present(_screen.facility_data.resolved_build.final_parameters, preview.get("final_parameters", {}),
		"When Equipped", _screen.facility_data.resolved_build, preview.get("resolved_build", {}))
	comparison_body.add_child(comparison)
	FacilityItemDetailScript.dress_comparison(comparison,_on_road())
	var facts := _candidate_inline_item_facts(item)
	if _on_road():
		name_label.mouse_filter = Control.MOUSE_FILTER_PASS
		name_label.tooltip_text = legend.tooltip_text
	else:
		var summary: Label = FacilityWidgets.note_label(facts.split("\n", true, 1)[-1].replace(" · Multiplier included in the comparison above", ""))
		summary.tooltip_text = facts
		summary.name = "CandidateSummary_%s" % token
		comparison_body.add_child(summary)
	var changes := VBoxContainer.new()
	var transfer_row: Container = content
	if _on_road() and preview.has("transfer"):
		transfer_row = HBoxContainer.new()
		transfer_row.add_theme_constant_override("separation",12)
		changes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		changes.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_child(transfer_row)
	transfer_row.add_child(changes)
	var arrows := ProjectionView.new() if _on_road() else null
	if arrows:
		comparison_body.add_child(arrows)
		arrows.present(preview.get("resolved_build",{}),false,true)
		arrows.accompany(comparison_scroll,comparison)
		var current: Dictionary = _screen.inventory_item_by_id(_screen.loadout_backpack_items,_screen.loadout_backpack_equipped_id)
		var pair := GearComparison.add_to(comparison_body,_screen,current,item)
		if pair and is_instance_valid(_words):
			pair.coverage_changed.connect(_words.show_capacity)
		changes.add_child(ProjectionView.describe(_screen.facility_data.resolved_build,preview.get("resolved_build",{}),_screen.readable_build,_screen.profile))
	else:
		_screen.add_interface_changes(changes, preview)
	if preview.has("transfer"):
		var move: Dictionary = preview.transfer
		var keep := CheckBox.new()
		_screen.style_check(keep)
		keep.name = "MoveEffect"
		if _on_road():
			keep.add_theme_font_size_override("font_size",18)
			for state: String in ["normal","pressed","hover","hover_pressed"]:
				var lit := "pressed" in state
				var box := UiKit.flat_style(Color("143037") if lit else Color("1e242e"),Color("59cbbd") if lit else Color("997242"),0,0,Vector4(9,5,9,5))
				box.border_width_left = 3
				keep.add_theme_stylebox_override(state,box)
		keep.text = "Move Split Shot from worn gloves" if move.effect == "breeding_split" else "Move Shared Prey from worn ring"
		keep.tooltip_text = "Equip to move the effect. Both items stay in your bag."
		transfer_row.add_child(keep)
		if _on_road():
			transfer_row.move_child(keep,0)
		var move_equip: Button = _screen.action_button(actions, "Move & equip", "equip_item",
			{"instance_id":instance_id, "move_from":move.source_id}, "MoveEquip_" + token)
		var identity := [move.source_id,instance_id,move.effect]
		keep.set_meta("transfer",identity)
		move_equip.set_meta("transfer",identity)
		move_equip.visible = false
		keep.toggled.connect(func(on: bool):
			move_equip.visible = on
			equip.visible = not on
			for child in actions.get_children():
				if child != move_equip and child != equip:
					child.visible = not on
			preview_summary.visible = not on
			changes.visible = not on
			var candidate: Dictionary = move.resolved_build if on else preview.resolved_build
			comparison.present(_screen.facility_data.resolved_build.final_parameters, candidate.final_parameters,
				"When Equipped", _screen.facility_data.resolved_build, candidate)
			FacilityItemDetailScript.dress_comparison(comparison,_on_road())
			if arrows:
				arrows.present(candidate,false,true)
				arrows.refresh_fit(comparison_scroll,comparison)
			comparison.tooltip_text = keep.tooltip_text if on else decision_text)
	content.add_child(actions)
	var detail_text := "%s\n\nEquipment Conclusion\n%s\n\nSacred Law Preview\n%s\n%s" % [
		_item_summary_text(item, true),
		decision_text,
		preview_state_text,
		_equip_preview_text(instance_id),
	]
	var full_detail: Button = _screen.add_full_item_detail_button(actions, item, _screen.item_display_name(item), detail_text)
	# The shared pane already establishes that this is equipment. The shorter label
	# keeps all three candidate actions on one readable line at 1280x720; the dialog
	# title and tooltip still use the complete wording.
	full_detail.text = "Details"
	var salvage := _salvage_action_for(item, instance_id)
	if not salvage.is_empty():
		var salvage_button := Button.new()
		salvage_button.name = "Salvage_%s" % token
		salvage_button.text = "Salvage ×%d" % int(salvage.get("amount", 0))
		salvage_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		salvage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		salvage_button.tooltip_text = "Salvage into %s x%d" % [String(salvage.get("label", "")), int(salvage.get("amount", 0))]
		salvage_button.pressed.connect(_on_salvage_pressed.bind(
			instance_id,
			_salvage_item_identity(item),
			String(salvage.get("operation", "")),
			int(salvage.get("amount", 0))
		))
		_quiet_destructive(salvage_button)
		actions.add_child(salvage_button)
	actions.move_child(equip, -1)


## Sacred Law Preview is a state word, not a promise: a classification only appears when the
## candidate's own fingerprint has passed the test range.
func _candidate_preview_state_text(item: Dictionary) -> String:
	var preview := _equip_preview_data(String(item.get("instance_id", "")))
	if preview.is_empty():
		return "Sacred Law Preview: Unverified (no preview data for this candidate)"
	var fingerprint := String(preview.get("build_fingerprint", "")).strip_edges()
	var training := UiKit.as_dictionary(_screen.facility_data.get("training", {}))
	var report := FacilityItemText.matched_training_report(training, fingerprint)
	if not report.is_empty():
		var classification := String(report.get("state", "")).strip_edges()
		var readable_classification := String(_screen.TRAINING_GROWTH_NAMES.get(classification, classification if not classification.is_empty() else "Unknown"))
		return "Sacred Law Preview: Verified · Growth classification %s" % readable_classification
	return "Sacred Law Preview: Unverified (this build has not passed Training; unknown does not mean failure)"


func _same_slot_candidates(slot: String, equipped_id: String, inventory: Array) -> Array[Dictionary]:
	return _screen.equipment_model.same_slot_candidates(slot, equipped_id, inventory)


func _build_candidate_filters(parent: Container, candidates: Array[Dictionary]) -> void:
	_screen.candidate_filter_bar = EquipmentFilterBarScript.new()
	if _on_road():
		_screen.candidate_filter_bar.use_compact_row()
	parent.add_child(_screen.candidate_filter_bar)
	_screen.candidate_filter_bar.configure(_screen.candidate_query, candidates, UiKit.as_dictionary(_screen.facility_data.get("affix_families", {})))
	_screen.candidate_filter_bar.query_changed.connect(_on_candidate_query_changed)


func _filter_sort_candidates(candidates: Array[Dictionary]) -> Array[Dictionary]:
	var query: Dictionary = _screen.candidate_query.duplicate(true)
	query["reviewed_instance_id"] = _screen.loadout_review_instance_id
	return _screen.equipment_model.filter_sort(candidates, query)


func _on_candidate_query_changed(query: Dictionary) -> void:
	_screen.candidate_query = query.duplicate(true)
	# The filter controls stay alive: typing, caret position and an open filter
	# window survive while only the inventory results are refreshed.
	_refresh_candidate_results()


## The formal 12-slot table minus the four open ones: a lock line each and one
## shared reason. No action, no icon, and never the word Unequipped.
## Rune/law row: the shared formatter owns all player-facing names and semantics.


## Switching the compared slot is presentation state: it rebuilds the page and
## emits nothing, so no equip/unequip request can be triggered by looking.
func _on_slot_focus_pressed(slot: String) -> void:
	if slot.is_empty() or slot == _screen.focus_slot:
		return
	var active := UiKit.as_dictionary(_screen.facility_data.get("active_build", {}))
	var equipped_ids := UiKit.as_dictionary(active.get("equipped_item_ids", {}))
	var inventory := UiKit.as_array(_screen.facility_data.get("inventory_equipment", []))
	var candidates := _same_slot_candidates(slot, String(equipped_ids.get(slot, "")), inventory)
	if not String(_screen.candidate_query.family).is_empty() and not _candidate_family_exists(candidates, String(_screen.candidate_query.family)):
		_screen.candidate_query.family = ""
	_screen.loadout_review_instance_id = ""
	_screen.loadout_backpack_pinned_id = ""
	_screen.loadout_backpack_selection = ""
	_screen.focus_slot = slot
	# The candidates of the new slot are a different list: they start at their own first
	# row, and only the page's own offset is carried across the rebuild.
	_screen.slot_switch_pending = true
	if _screen.built:
		_screen.apply_presentation()


func _candidate_family_exists(candidates: Array[Dictionary], family_id: String) -> bool:
	for item in candidates:
		for raw_affix in UiKit.as_array(item.get("affixes", [])):
			if raw_affix is Dictionary and String((raw_affix as Dictionary).get("family_id", "")) == family_id:
				return true
	return false


## A freshly opened page starts at the first open slot; a rebuild of the same
## page (after an action, or after switching slots) keeps the player's choice.
func _normalize_focus_slot(open_slots: Array) -> void:
	var slot_ids: Array[String] = []
	for raw_slot in open_slots:
		slot_ids.append(String(raw_slot))
	if slot_ids.is_empty():
		_screen.focus_slot = ""
		return
	if not _screen.loadout_review_instance_id.is_empty() and _screen.focus_slot in slot_ids:
		return
	if _screen.previous_facility == _screen.facility_id and _screen.focus_slot in slot_ids:
		return
	_screen.focus_slot = String(slot_ids[0])


## The upstream equip preview for one candidate, or {} when the snapshot has no
## usable entry for it. Only the authoritative preview payload passes: the screen
## never recomputes a Build and never turns a failed preview into a silent guess.
func _equip_preview_data(instance_id: String) -> Dictionary:
	if instance_id.is_empty():
		return {}
	var previews := UiKit.as_dictionary(_screen.facility_data.get("equip_previews", {}))
	var preview_value: Variant = previews.get(instance_id, null)
	if not preview_value is Dictionary or not bool((preview_value as Dictionary).get("ok", true)):
		return {}
	return preview_value


## The player-facing facts of one item, one line each: the published base name, the
## real modifiers and affix tiers in the player's own words, and the rune and law by
## their published Chinese names. The page's own tables are the only source: a
## parameter the tables do not name keeps its raw key, and nothing here is
## recomputed, scored, or invented.
func _item_summary_text(item: Dictionary, show_name := true) -> String:
	var formatted: String = _screen.readable_build.format_item(item)
	return "%s\n%s" % [_screen.item_display_name(item), formatted] if show_name else formatted


## Three intentional, non-ellipsized lines for the fixed first-screen pane. The
## explicit modal carries full effect prose; this surface keeps identity and the
## important material/affix/rune/law facts readable beside the paged inventory.
func _item_inline_summary_text(item: Dictionary) -> String:
	return _screen.equipment_model.current_inline_summary(item)


func _candidate_inline_item_facts(item: Dictionary) -> String:
	## The clarification follows the authoritative preview payload: with a valid
	## preview the comparison above already contains the base multipliers; without
	## one the note says so instead of implying a comparison happened.
	var preview := _equip_preview_data(String(item.get("instance_id", "")))
	return _screen.equipment_model.candidate_inline_facts(item, "included" if not preview.is_empty() else "no_preview")


## The modal receives the complete authoritative comparison. The fixed pane shows
## the changed parameters plus a literal route to the remaining interface/tag facts.
func _player_modifier_name(modifier_id: String) -> String:
	return _screen.equipment_model.modifier_name(modifier_id)


## equip_previews is an optional, backward-compatible snapshot field keyed by
## item instance_id. Each entry is authoritative data already computed upstream:
## {
##   "ok": true,
##   "final_parameters": {"p": 0.68, "T": 34.0, "v": 750.2, ...},
##   "interfaces_gained": ["..."],
##   "interfaces_lost": ["..."],
##   "tags_gained": ["..."],
##   "tags_lost": ["..."]
## }
## Missing, non-dictionary, or explicitly ok:false entries fall back to the
## plain candidate detail. Only changed parameters are shown; the preview is
## never recomputed here and no derived guidance is added.
func _equip_preview_text(instance_id: String) -> String:
	var preview := _equip_preview_data(instance_id)
	if preview.is_empty():
		return ""
	var final_parameters := UiKit.as_dictionary(preview.get("final_parameters", {}))
	var resolved := UiKit.as_dictionary(_screen.facility_data.get("resolved_build", {}))
	var current_parameters := UiKit.as_dictionary(resolved.get("final_parameters", {}))
	var lines: Array[String] = []
	if not final_parameters.is_empty() and not current_parameters.is_empty():
		var parameter_changes: Array[String] = []
		for parameter in PlayerReadableBuildScript.PARAMETER_ORDER:
			var next_value: Variant = final_parameters.get(parameter, null)
			if not FacilityItemText.is_number(next_value):
				continue
			var current_value: Variant = current_parameters.get(parameter, null)
			var next_float := float(next_value)
			if FacilityItemText.is_number(current_value):
				var current_float := float(current_value)
				if absf(next_float - current_float) <= 0.0001:
					continue
				parameter_changes.append("%s: %s → %s(%s%s)" % [
					_screen.readable_build.parameter_name(parameter),
					_screen.readable_build.format_parameter_value(parameter, current_float),
					_screen.readable_build.format_parameter_value(parameter, next_float),
					"+" if next_float > current_float else "", FacilityItemText.format_value(next_float - current_float),
				])
			else:
				parameter_changes.append("%s: Not Recorded -> %s (New)" % [_screen.readable_build.parameter_name(parameter), _screen.readable_build.format_parameter_value(parameter, next_float)])
		if not parameter_changes.is_empty():
			lines.append("Build Changes When Equipped:" + "  ·  ".join(parameter_changes))
	FacilityItemText.append_preview_group(lines, preview, "interfaces_gained", "Effects Gained")
	FacilityItemText.append_preview_group(lines, preview, "interfaces_lost", "Effects Lost")
	FacilityItemText.append_preview_group(lines, preview, "tags_gained", "Tags Gained")
	FacilityItemText.append_preview_group(lines, preview, "tags_lost", "Tags Lost")
	return "\n".join(lines)


## Compact decision layer, never an invented recommendation. Parameter deltas
## and concrete interface names come from the authoritative preview before the
## equip action; the complete canonical comparison remains below that action.
func _candidate_decision_text(instance_id: String) -> String:
	var preview := _equip_preview_data(instance_id)
	var resolved := UiKit.as_dictionary(_screen.facility_data.get("resolved_build", {}))
	var summary: String = _screen.readable_build.format_candidate_decision_summary(
		UiKit.as_dictionary(resolved.get("final_parameters", {})),
		preview
	)
	return summary.replace("Stats: ", "Stats When Equipped: ")


func _slot_display_name(slot: String) -> String:
	return _screen.readable_build.slot_label(slot)


## The player-facing slot name on its own. Titles carry the Chinese name only;
## the raw slot id stays in the detail rows that name a concrete item.
func _slot_title(slot: String) -> String:
	return _screen.readable_build.slot_label(slot)


func _salvage_action_for(item: Dictionary, instance_id: String) -> Dictionary:
	return _screen.equipment_model.salvage_action(item) if instance_id == String(item.get("instance_id", "")) else {}


## The confirmation names the clicked item in player terms while its authoritative
## instance id stays in the pending command only. A compact slot + trait signature
## distinguishes same-base variants without exposing persistence fields.
func _salvage_item_identity(item: Dictionary) -> String:
	return "%s\n%s · %s" % [
		_screen.item_display_name(item),
		_slot_display_name(String(item.get("slot", ""))),
		_screen.item_difference_summary_text(item),
	]


func _on_salvage_pressed(instance_id: String, readable_identity: String, operation: String, amount: int, equipped_slot: String = "") -> void:
	if instance_id.is_empty() or operation not in _screen.LAW_TALLY_LABELS or amount < 1 or _screen.salvage_dialog == null:
		return
	_screen.pending_salvage = {"instance_id": instance_id, "operation": operation, "amount": amount, "equipped_slot": equipped_slot}
	var equipped_notice := "\nCurrently equipped: confirming safely unequips %s before salvaging." % _slot_display_name(equipped_slot) if not equipped_slot.is_empty() else ""
	_screen.salvage_dialog.dialog_text = "Salvaging: %s\nReturns: %s x%d%s\nSalvage is irreversible. The item cannot be recovered after confirmation." % [
		readable_identity,
		String(_screen.LAW_TALLY_LABELS[operation]),
		amount,
		equipped_notice,
	]
	var effect := ""
	for item in _screen.facility_data.get("inventory_equipment",[]):
		if not item is Dictionary or item.get("instance_id") != instance_id:
			continue
		if item.get("source",{}).get("type") in ["campaign_first_reward","campaign_drop"]:
			if item.get("rune_id") == "breeding_split":
				effect = "Split Shot"
			elif item.get("law_id") == "pack_hunt_mark":
				effect = "Shared Prey"
		break
	var warning: CheckBox = _screen.salvage_ack
	warning.visible = effect != ""
	warning.set_pressed_no_signal(false)
	_screen.salvage_dialog.get_ok_button().disabled = warning.visible
	if warning.visible:
		warning.text = tr("Destroy %s") % tr(effect)
		warning.tooltip_text = tr("To keep the effect, wear this item and move it to another drop.")
		_screen.pending_salvage["protected"] = true
	var dialog: ConfirmationDialog = _screen.salvage_dialog
	var subject: Dictionary = _screen.inventory_item_by_id(_screen.facility_data.get("inventory_equipment",[]),instance_id)
	if _on_road() and not subject.is_empty():
		dialog.dialog_text = ""
		dialog.get_label().hide()
		var page := dialog.get_node_or_null("ItemInspector") as FacilityItemDetailScript.Inspector
		if not page:
			page = FacilityItemDetailScript.Inspector.new()
			dialog.add_child(page)
		page.present(_screen.facility_data,subject,_screen.item_display_name(subject),
			FacilityItemDetailScript.item_traits(subject,_affix_families()),_screen.readable_build,_screen.pending_salvage)
	else:
		dialog.popup_centered()
	dialog.get_cancel_button().grab_focus()
