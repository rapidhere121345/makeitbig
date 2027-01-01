class_name FacilityItemDetail
extends RefCounted

## Shared item-detail surface extracted from FacilityScreen. This collaborator
## owns the full-equipment-details dialog and its bounded layout, the complete
## raw item reference line, the folded raw-field disclosure blocks, the
## salvage confirmation handlers, and the engraving both equipment pages share,
## reading the dialog nodes and presentation
## state through the untyped owner reference.
const Names := preload("res://src/localization/gear_names.gd")
const Modal := preload("res://src/presentation/modal_frame.gd")
const Inspector := preload("res://src/presentation/facility/item_inspector.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const FacilityItemText := preload("res://src/presentation/facility/item_text.gd")
const ShellThemeScript := preload("res://src/presentation/shell_theme.gd")

## A new family or a filtered catalog must not recolor items already learned.
## Keep stat names, icons and tier marks beside the color on the item sheet.
const INK := {
	"piercing_continuation": Color("6ff3d0"),
	"projectile_lifetime": Color("a0baff"),
	"projectile_speed": Color("dab1ff"),
	"seeking_distance": Color("fff29a"),
	"turn_response": Color("79dcfa"),
	"carrier_power": Color("ffbd78"),
	"critical_chance": Color("ffafdc"),
	"maximum_health": Color("aff08a"),
}

var _screen


func _init(screen) -> void:
	_screen = screen


## What separates one item from another of the same base, as the marks its socket
## draws. One affix keeps one colour on every page.
static func item_traits(item: Dictionary, families: Dictionary) -> Dictionary:
	var affixes: Array[Dictionary] = []
	for raw_affix in UiKit.as_array(item.get("affixes", [])):
		if not raw_affix is Dictionary:
			continue
		var affix: Dictionary = raw_affix
		var key := String(affix.get("family_id", ""))
		affixes.append({
			"tier": int(affix.get("tier", 0)),
			"parameter": Names.FAMILIES.get(key, [""])[0],
			"color": INK.get(key,ShellThemeScript.BONE) if key in families else ShellThemeScript.BONE,
		})
	return {
		"affixes": affixes,
		"rune": not String(item.get("rune_id", "")).is_empty() or not UiKit.as_dictionary(item.get("rune", {})).is_empty(),
		"law": not String(item.get("law_id", "")).is_empty() or not UiKit.as_dictionary(item.get("law", {})).is_empty(),
	}


## Adds those marks to entries the owner already prepared for a backpack grid.
static func mark_entries(entries: Array, items: Array, families: Dictionary) -> Array:
	var traits_by_id := {}
	for item in items:
		if item is Dictionary:
			traits_by_id[String((item as Dictionary).get("instance_id", ""))] = item_traits(item, families)
	for entry: Dictionary in entries:
		entry["traits"] = traits_by_id.get(String(entry.get("instance_id", "")), {})
	return entries


## Hairline edge and folded corner clasps, painted by the surface itself. Panels
## keep their flat fills, margins and input behaviour.
static func engrave(surface: Control) -> void:
	surface.draw.connect(func() -> void:
		var area := Rect2(Vector2.ZERO, surface.size)
		surface.draw_rect(area.grow(-0.5), Color("05080bcc"), false, 1)
		surface.draw_rect(area.grow(-1.5), Color("8a644073"), false, 1)
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			var inward := Vector2.ONE - corner * 2
			var at := corner * surface.size + inward * 1.5
			surface.draw_line(at, at + Vector2(inward.x * 30, 0), Color("d59a52"), 2)
			surface.draw_line(at, at + Vector2(0, inward.y * 30), Color("d59a52"), 2)
			var gem := at + inward * 6
			surface.draw_colored_polygon(PackedVector2Array([gem + Vector2.LEFT * 3, gem + Vector2.UP * 3,
				gem + Vector2.RIGHT * 3, gem + Vector2.DOWN * 3]), Color("ffe3a1")))


## Turns the shared comparison into the focal table of its page. The resulting
## value leads each row; wording, order and benefit colours stay untouched.
## Safe to call again after the comparison is presented with another build.
static func dress_comparison(comparison: GridContainer, in_bag := false) -> void:
	var rows := comparison.get_child_count() / comparison.columns
	var dense := in_bag and rows >= 8
	comparison.add_theme_constant_override("v_separation", 1 if dense else (2 if rows > 6 else 3))
	for index in range(comparison.columns, comparison.get_child_count()):
		var cell := comparison.get_child(index) as Label
		if cell == null:
			continue
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.size_flags_vertical = Control.SIZE_FILL
		if index % comparison.columns == 2:
			cell.add_theme_font_override("font", ShellThemeScript.data_font())
			cell.add_theme_font_size_override("font_size", 18 if dense else (20 if rows > 5 else 22))
	if comparison.has_meta("dressed"):
		comparison.queue_redraw()
		return
	comparison.set_meta("dressed", true)
	comparison.sort_children.connect(comparison.queue_redraw)
	comparison.draw.connect(func() -> void:
		if comparison.get_child_count() <= comparison.columns:
			return
		for index in range(0, comparison.get_child_count(), comparison.columns):
			var bottom := 0.0
			for offset in mini(comparison.columns, comparison.get_child_count() - index):
				bottom = maxf(bottom, (comparison.get_child(index + offset) as Control).get_rect().end.y)
			comparison.draw_line(Vector2(0, bottom + 2), Vector2(comparison.size.x, bottom + 2),
				Color("b5844c99") if index == 0 else Color("6d7f8c3d"), 1))


func _add_full_item_detail_button(parent: Container, item: Dictionary, title_text: String, detail_text: String) -> Button:
	var instance_id := String(item.get("instance_id", ""))
	var button := Button.new()
	button.name = "FullItemDetails_%s" % UiKit.stable_node_token(instance_id)
	button.text = "Full Equipment Details"
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.tooltip_text = "Inspect affixes and special effects."
	button.focus_mode = Control.FOCUS_ALL
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _screen.facility_data.get("expedition",false) and _screen.readable_build.item_registry and not item.is_empty():
		button.pressed.connect(_inspect.bind(item, button))
	else:
		button.pressed.connect(_show_item_detail.bind(title_text, detail_text, button))
	parent.add_child(button)
	return button


func _inspect(item: Dictionary, button: Button) -> void:
	var dialog: AcceptDialog = _screen.item_detail_dialog
	_screen.item_detail_return_focus = button
	_hide_insets(dialog)
	_screen.item_detail_scroll.hide()
	var draft := button.has_meta("forecast_view")
	dialog.title = "Forecast Outcome" if draft else "Equipment Details"
	dialog.dialog_text = ""
	var page := dialog.get_node_or_null("ItemInspector") as Inspector
	if not page:
		page = Inspector.new()
		dialog.add_child(page)
	var snapshot: Dictionary = _screen.facility_data.duplicate()
	snapshot["active_build"] = _screen.profile.get("active_build",snapshot.get("active_build",{}))
	if draft:
		snapshot["forecast_view"] = button.get_meta("forecast_view")
	var traits := item_traits(item,snapshot.get("affix_families", _screen.readable_build.item_registry.affix_families))
	page.present(snapshot,item,_item_display_name(item),traits,_screen.readable_build)


static func _hide_insets(dialog: AcceptDialog) -> void:
	for id in ["Wardrobe","ItemInspector"]:
		var inset := dialog.get_node_or_null(NodePath(id)) as Control
		if inset:
			inset.hide()


func _show_item_detail(title_text: String, detail_text: String, source: Control) -> void:
	if _screen.item_detail_dialog == null or _screen.item_detail_dialog_text == null:
		return
	_hide_insets(_screen.item_detail_dialog)
	_screen.item_detail_scroll.show()
	_screen.item_detail_return_focus = source
	_screen.item_detail_dialog.title = "Full Equipment Details · %s" % title_text
	_screen.item_detail_dialog.dialog_text = ""
	_screen.item_detail_dialog_text.text = detail_text
	_screen.item_detail_scroll.scroll_vertical = 0
	var target_size := _item_detail_target_size()
	Modal.present(_screen.item_detail_dialog,target_size)
	_layout_item_detail_dialog.call_deferred()


func _item_detail_target_size() -> Vector2i:
	var viewport_size: Vector2 = _screen.get_viewport_rect().size
	var bounded_width := minf(1040.0, maxf(760.0, viewport_size.x * 0.78))
	var bounded_height := minf(700.0, maxf(520.0, viewport_size.y * 0.82))
	return Vector2i(
		int(minf(bounded_width, maxf(320.0, viewport_size.x - 48.0))),
		int(minf(bounded_height, maxf(280.0, viewport_size.y - 32.0)))
	)


func _layout_item_detail_dialog() -> void:
	if not is_instance_valid(_screen):
		return
	if _screen.item_detail_dialog == null or _screen.item_detail_scroll == null or _screen.item_detail_dialog_text == null:
		return
	if not _screen.item_detail_scroll.visible:
		return
	var body_position := Vector2(20.0, 44.0)
	var extent: Vector2 = _screen.item_detail_dialog.get_visible_rect().size
	var body_size := Vector2(maxf(0.0, extent.x - 40.0), maxf(0.0, extent.y - 116.0))
	_screen.item_detail_scroll.position = body_position
	_screen.item_detail_scroll.size = body_size
	var content_width := maxf(0.0, body_size.x - 18.0)
	_screen.item_detail_dialog_text.custom_minimum_size = Vector2(content_width, 0.0)
	_screen.item_detail_dialog_text.size = Vector2(content_width, 0.0)
	_fit_item_detail_text.call_deferred()


func _fit_item_detail_text() -> void:
	if not is_instance_valid(_screen):
		return
	if _screen.item_detail_scroll == null or _screen.item_detail_dialog_text == null:
		return
	var content_width: float = maxf(0.0, _screen.item_detail_scroll.size.x - 18.0)
	_screen.item_detail_dialog_text.custom_minimum_size = Vector2(content_width, 0.0)
	_screen.item_detail_dialog_text.size = Vector2(content_width, 0.0)
	var wrapped_height: float = _screen.item_detail_dialog_text.get_minimum_size().y
	_screen.item_detail_dialog_text.custom_minimum_size = Vector2(content_width, wrapped_height)
	_screen.item_detail_dialog_text.size = Vector2(content_width, wrapped_height)


func _on_item_detail_closed() -> void:
	var return_focus: Control = _screen.item_detail_return_focus
	_screen.item_detail_return_focus = null
	if return_focus != null and is_instance_valid(return_focus) and return_focus.is_visible_in_tree() \
		and (not return_focus is BaseButton or not (return_focus as BaseButton).disabled):
		Modal.focus_next_frame(return_focus)


## The snapshot's own base-item table entry for one owned item, or {} when the
## snapshot carries no entry: the page never invents a base it was not given.
func _base_item_data(item: Dictionary) -> Dictionary:
	return UiKit.as_dictionary(_screen.equipment_model.base_items.get(String(item.get("base_item_id", "")), {}))


## The player-facing name of one owned item, or its base id when the snapshot has
## no published name for it. Never a shortened or invented label.
func _item_display_name(item: Dictionary) -> String:
	return _screen.equipment_model.display_name(item)


## The complete raw reference line of one item: every field the snapshot holds,
## including the raw slot id, the whole instance id, the untranslated modifiers,
## each affix with its index and its family id, and the raw rune and law ids.
## This is the page's reference layer: the cards keep it folded by default behind
## their own stable toggle, and nothing here is dropped, renamed, or recomputed.
func _item_detail_text(item: Dictionary) -> String:
	var modifiers: Array[String] = []
	for raw_modifier in UiKit.as_array(_base_item_data(item).get("modifiers", [])):
		if raw_modifier is Dictionary:
			modifiers.append(FacilityItemText.modifier_text(raw_modifier))
	var affixes: Array[String] = []
	var families := UiKit.as_dictionary(_screen.facility_data.get("affix_families", {}))
	var affix_index := 1
	for raw_affix in UiKit.as_array(item.get("affixes", [])):
		if not raw_affix is Dictionary:
			continue
		var affix: Dictionary = raw_affix
		var family_id := String(affix.get("family_id", ""))
		var family := UiKit.as_dictionary(families.get(family_id, {}))
		var tier := int(affix.get("tier", 0))
		var effect := _affix_effect_text(family, tier)
		affixes.append("%d. %s T%d%s(family_id: %s)" % [
			affix_index,
			String(family.get("name", family_id)),
			tier,
			" · %s" % effect if not effect.is_empty() else "",
			family_id,
		])
		affix_index += 1
	return "%s\nSlot: %s\ninstance_id: %s\nBase modifiers: %s\naffixes: %s\nrune: %s  ·  law: %s" % [
		_item_display_name(item),
		String(item.get("slot", "Unknown")),
		String(item.get("instance_id", "Unknown")),
		"; ".join(modifiers) if not modifiers.is_empty() else "None",
		"; ".join(affixes) if not affixes.is_empty() else "None",
		String(item.get("rune_id", "")) if not String(item.get("rune_id", "")).is_empty() else "None",
		String(item.get("law_id", "")) if not String(item.get("law_id", "")).is_empty() else "None",
	]


## One item's card summary: the published cell beside the player-readable Chinese
## summary of what the item really is. The raw reference line lives in the folded
## block under it, so the summary is what the card always shows.
##
## options keys: summary_node_name, show_name, icon_canonical, icon_prefix,
## icon_name.
func _raw_fields_are_long(item: Dictionary) -> bool:
	if String(item.get("instance_id", "")).length() > _screen.INSTANCE_ID_DISPLAY_LIMIT:
		return true
	return _raw_entry_count(item) > _screen.RAW_FIELD_ENTRY_LIMIT


func _raw_entry_count(item: Dictionary) -> int:
	var base_id := String(item.get("base_item_id", ""))
	var base := UiKit.as_dictionary(UiKit.as_dictionary(_screen.facility_data.get("base_items", {})).get(base_id, {}))
	# Internal parameter entries only: the base's own modifiers plus the item's
	# affixes. The rune and the law are single short fields that stay readable, so
	# they never push a block over the budget on their own.
	return UiKit.as_array(base.get("modifiers", [])).size() + UiKit.as_array(item.get("affixes", [])).size()


## Why this block folds, in one line: the exact raw length or entry count, never a
## vague "too long". The toggle right below it names what is behind it.
func _raw_field_reason(item: Dictionary) -> String:
	var instance_id := String(item.get("instance_id", ""))
	if instance_id.length() > _screen.INSTANCE_ID_DISPLAY_LIMIT:
		return "instance_id: %d characters" % instance_id.length()
	return "%d internal entries" % _raw_entry_count(item)


func _field_block_key(kind: String, owner_id: String) -> String:
	return "%s:%s" % [kind, owner_id]


func _field_block_open(kind: String, owner_id: String) -> bool:
	return bool(_screen.open_field_blocks.get(_field_block_key(kind, owner_id), false))


func _field_block_toggle(kind: String, owner_id: String) -> Button:
	var open := _field_block_open(kind, owner_id)
	var toggle := Button.new()
	toggle.name = "%s_%s" % [
		String(_screen.FIELD_BLOCK_TOGGLE_PREFIXES.get(kind, "FieldBlockToggle")),
		UiKit.stable_node_token(owner_id),
	]
	toggle.text = "Hide Raw Details" if open else "Show Raw Details"
	toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.tooltip_text = "Show only this item's raw fields; no equipment, salvage, or data changes"
	toggle.pressed.connect(_on_field_block_toggled.bind(kind, owner_id))
	return toggle


## Unfolding reference data is presentation state: it rebuilds the page and emits
## nothing, so a long id can never be mistaken for an equip request.
func _on_field_block_toggled(kind: String, owner_id: String) -> void:
	if kind.is_empty() or owner_id.is_empty():
		return
	var key := _field_block_key(kind, owner_id)
	_screen.open_field_blocks[key] = not bool(_screen.open_field_blocks.get(key, false))
	if _screen.built:
		_screen.apply_presentation()


func _affix_effect_text(family: Dictionary, tier: int) -> String:
	return _screen.readable_build.format_affix({"family_id": String(family.get("id", "")), "tier": tier})


func _inventory_item_by_id(inventory: Array, instance_id: String) -> Dictionary:
	if instance_id.is_empty():
		return {}
	for raw_item in inventory:
		if raw_item is Dictionary and String((raw_item as Dictionary).get("instance_id", "")) == instance_id:
			return raw_item
	return {}


func _on_salvage_confirmed() -> void:
	if _screen.pending_salvage.is_empty():
		return
	if _screen.pending_salvage.get("protected",false) and not _screen.salvage_ack.button_pressed:
		return
	var instance_id := String(_screen.pending_salvage.get("instance_id", ""))
	_screen.pending_salvage = {}
	_screen.action_requested.emit("loadout", "salvage_item", {"instance_id": instance_id})


func _on_salvage_canceled() -> void:
	var identity := String(_screen.pending_salvage.get("instance_id",""))
	_screen.pending_salvage = {}
	if not identity.is_empty():
		var source: Control = _screen.get_action_button("Salvage_"+UiKit.stable_node_token(identity))
		if is_instance_valid(source) and source.is_visible_in_tree():
			Modal.focus_next_frame(source)


## Difference summary for one forge inventory item, rendered as the button's second
## line so same-base Items with different affixes stay distinguishable at a glance.
## Every value is read directly from the passed forge snapshot; this never
## re-evaluates the build and never shows a formula, TTK, power rating, or
## instance_id. Up to two affixes as family_name + Chinese tier, then a "+N" overflow; with
## no affixes it falls back to rune/law; with neither it says "No Affixes".
func _item_difference_summary_text(item: Dictionary) -> String:
	return _screen.equipment_model.compact_difference(item)
