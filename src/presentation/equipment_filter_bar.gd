extends VBoxContainer
## Inventory display preferences only. Changing a query never equips or destroys
## an item; the host refreshes its results without replacing these input controls.

signal query_changed(query: Dictionary)

const LAMP := preload("res://src/presentation/art/bag_light.gdshader")
const SATCHEL := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/satchel.png")
const Guide := preload("res://src/presentation/facility/affix_guide.gd")
const Shell = preload("res://src/presentation/shell_theme.gd")
const Readable = preload("res://src/presentation/player_readable_build.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const Names := preload("res://src/localization/gear_names.gd")
const SORTS := {"name": "By Name", "highest_tier": "By Highest Affix Tier", "affix_count": "By Affix Count"}

var _query: Dictionary = default_query()
var _families: Dictionary = {}
var _keyword: LineEdit
var _sort: OptionButton
var _toggle: Button
var _reset: Button
var _summary: Label
var _dialog: AcceptDialog
var _guide: Guide
var _matches: Label
var _clear: Button
var _family: OptionButton
var _tier: OptionButton
var _flags: Dictionary = {}
var _syncing := false
var _match_count := 0
var _total_count := 0


static func default_query() -> Dictionary:
	return {"keyword": "", "family": "", "min_tier": 0, "requires_rune": false,
		"requires_law": false, "requires_salvage": false, "sort": "name"}


func _init() -> void:
	name = "EquipmentFilterBar"
	theme = Shell.create()
	add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	_keyword = LineEdit.new()
	_keyword.name = "CandidateKeywordFilter"
	_keyword.placeholder_text = "Search equipment or affixes"
	_keyword.clear_button_enabled = true
	_keyword.custom_minimum_size = Vector2(150, 36)
	_keyword.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keyword.add_theme_font_size_override("font_size", 18)
	_keyword.text_changed.connect(func(value: String): _change("keyword", value))
	row.add_child(_keyword)
	_sort = UiKit.picker()
	_sort.name = "CandidateSort"
	_sort.add_theme_font_size_override("font_size", 18)
	for key: String in SORTS:
		_sort.add_item(SORTS[key])
		_sort.set_item_metadata(_sort.item_count - 1, key)
	_sort.item_selected.connect(func(index: int): _change("sort", _sort.get_item_metadata(index)))
	row.add_child(_sort)
	_toggle = _button("Filter", "CandidateFiltersToggle")
	_toggle.pressed.connect(_open_filters)
	row.add_child(_toggle)
	_reset = _button("Clear", "CandidateFiltersReset")
	_reset.tooltip_text = "Clear filters to show all candidates for this slot"
	_reset.pressed.connect(reset_query)
	row.add_child(_reset)
	for control: Control in [_keyword, _sort, _toggle, _reset]:
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			if not control.has_theme_stylebox(state): continue
			var box := control.get_theme_stylebox(state).duplicate() as StyleBox
			box.content_margin_top = 4
			box.content_margin_bottom = 4
			box.content_margin_left = 8
			box.content_margin_right = 8
			control.add_theme_stylebox_override(state, box)
	_summary = Label.new()
	_summary.name = "CandidateFilterSummary"
	_summary.add_theme_font_size_override("font_size", 18)
	_summary.add_theme_color_override("font_color", Shell.NEUTRAL)
	_summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_summary)
	_build_dialog()


## In the side-view loadout, reserve the space below for the stat comparison.
func use_compact_row() -> void:
	var row := _keyword.get_parent() as HBoxContainer
	_summary.reparent(row)
	_summary.size_flags_horizontal = Control.SIZE_FILL
	_summary.custom_minimum_size.x = 152
	_summary.mouse_filter = Control.MOUSE_FILTER_STOP
	row.move_child(_summary, 0)
	_keyword.placeholder_text = "Search by name or stat"
	_tier.set_item_text(0,"Any tier")
	for i in range(1,_tier.item_count):
		_tier.set_item_text(i,tr("%s or higher")%tr(Readable.new().tier_label(i)))
	_show_word_index()


func _show_word_index() -> void:
	var margin := _dialog.get_node("CandidateFilterControls") as MarginContainer
	var filters := margin.get_child(0) as VBoxContainer
	_dialog.title = "Filter Gear  ·  Reading Item Names"
	_dialog.ok_button_text = "Show Gear"
	_clear = _dialog.add_button("Clear",true,"clear")
	_clear.name = "ClearGuideFilters"
	_clear.pressed.connect(reset_query)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation",22)
	margin.add_child(split)
	filters.reparent(split,false)
	filters.custom_minimum_size.x = 321
	var headline := filters.get_child(0) as Label
	headline.text = "Filter this slot"
	headline.add_theme_color_override("font_color",Color("ffd59b"))
	headline.add_theme_font_size_override("font_size",22)
	_matches = UiKit.colored_label("",18,Shell.NEUTRAL)
	_matches.name = "GearMatches"
	_matches.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_matches.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_matches.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	filters.add_child(_matches)
	var line := ColorRect.new()
	line.custom_minimum_size.x = 1
	line.color = Color("635541")
	split.add_child(line)
	_guide = Guide.new()
	_guide.picked.connect(_pick_family)
	split.add_child(_guide)


func _pick_family(id: String) -> void:
	for i in _family.item_count:
		if _family.get_item_metadata(i)==id:
			_family.select(i)
			_change("family",id)
			return


func configure(query: Dictionary, candidates: Array[Dictionary], families: Dictionary) -> void:
	_query = default_query()
	_query.merge(query, true)
	_families = families.duplicate(true)
	_family.clear()
	_family.add_item("Any stat" if _guide else "All Affix Families")
	_family.set_item_metadata(0, "")
	var ids: Array[String] = []
	for item in candidates:
		for affix: Dictionary in item.get("affixes", []):
			var id := String(affix.get("family_id", ""))
			if not id.is_empty() and id not in ids:
				ids.append(id)
	ids.sort()
	if _guide:
		_guide.count_gear(candidates)
		var entries: Array[String] = []
		entries.assign(Names.FAMILIES.keys())
		for id in ids:
			if id not in entries:
				entries.append(id)
		ids = entries
	for id in ids:
		_family.add_item(_stat_label(id))
		_family.set_item_metadata(_family.item_count - 1, id)
	_sync_controls()


func _stat_label(id: String) -> String:
	if _guide and id in Names.FAMILIES:
		return Names.STATS[Names.FAMILIES[id][0]]
	var family: Dictionary = _families.get(id,{})
	return Names.STATS.get(family.get("parameter",""),family.get("name","Unknown Affix"))


func set_result_count(matches: int, total: int) -> void:
	_match_count = matches
	_total_count = total
	_update_summary()


func current_query() -> Dictionary:
	return _query.duplicate(true)


## The search is reversible. Return to all spares without changing the
## player's sort order, equipped piece or keyboard entry point.
func empty_results(has_worn_item: bool) -> Control:
	var plate := TextureRect.new()
	plate.name = "FilteredBag"
	plate.texture = SATCHEL
	var light := ShaderMaterial.new()
	light.shader = LAMP
	plate.material = light
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.size_flags_horizontal = SIZE_SHRINK_CENTER
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	var text := VBoxContainer.new()
	text.position = Vector2(26,20)
	text.size = Vector2(245,144)
	text.add_theme_constant_override("separation",10)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(text)
	var title := UiKit.colored_label("",22,Color("ffdc9e"))
	title.text = "One spare hidden" if _total_count==1 else tr("%d spares hidden") % _total_count
	text.add_child(title)
	var note := UiKit.colored_label("Worn gear stays visible." if has_worn_item else "Try another search.",18,Shell.BONE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(note)
	var show := UiKit.sized_button("Clear filters","ShowHiddenGear",18)
	show.size_flags_horizontal = SIZE_SHRINK_BEGIN
	show.custom_minimum_size = Vector2(180,48)
	Shell.apply_primary_button(show)
	show.pressed.connect(reset_query.bind(true))
	text.add_child(show)
	return plate


func reset_query(keep_sort := false) -> void:
	var order: String = _query.sort
	_query = default_query()
	if keep_sort:
		_query.sort = order
	_sync_controls()
	query_changed.emit(current_query())
	if _dialog.visible:
		_family.grab_focus()
	else:
		_keyword.grab_focus()


func _build_dialog() -> void:
	_dialog = AcceptDialog.new()
	_dialog.name = "CandidateFilterDialog"
	_dialog.title = "Filter Same-Slot Equipment"
	_dialog.ok_button_text = "Complete"
	_dialog.theme = Shell.create()
	_dialog.get_label().hide()
	_dialog.confirmed.connect(_restore_focus)
	_dialog.canceled.connect(_restore_focus)
	_dialog.close_requested.connect(_restore_focus)
	add_child(_dialog)
	var margin := MarginContainer.new()
	margin.name = "CandidateFilterControls"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 20
	margin.offset_top = 16
	margin.offset_right = -20
	margin.offset_bottom = -60
	_dialog.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)
	var note := Label.new()
	note.text = "Only the display changes; equipment and rewards are retained."
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Shell.NEUTRAL)
	body.add_child(note)
	_family = UiKit.picker()
	_family.name = "CandidateFamilyFilter"
	_family.add_theme_font_size_override("font_size", 22)
	_family.item_selected.connect(func(index: int): _change("family", _family.get_item_metadata(index)))
	body.add_child(_family)
	_tier = UiKit.picker()
	_tier.name = "CandidateMinimumTierFilter"
	_tier.add_theme_font_size_override("font_size", 22)
	for value in range(5):
		_tier.add_item("Any Affix Tier" if value == 0 else "At Least %s Affixes" % Readable.new().tier_label(value))
	_tier.item_selected.connect(func(index: int): _change("min_tier", index))
	body.add_child(_tier)
	for entry in [["requires_rune", "With Rune", "CandidateRuneFilter"], ["requires_law", "With Law", "CandidateLawFilter"], ["requires_salvage", "Salvageable", "CandidateSalvageFilter"]]:
		var check := CheckButton.new()
		check.name = entry[2]
		check.text = entry[1]
		check.add_theme_font_size_override("font_size", 22)
		check.toggled.connect(func(enabled: bool): _change(entry[0], enabled))
		body.add_child(check)
		_flags[entry[0]] = check


func _sync_controls() -> void:
	_syncing = true
	_keyword.text = String(_query.keyword)
	for index in _sort.item_count:
		if _sort.get_item_metadata(index) == _query.sort:
			_sort.select(index)
	_family.select(0)
	for index in _family.item_count:
		if _family.get_item_metadata(index) == _query.family:
			_family.select(index)
	_tier.select(clampi(int(_query.min_tier), 0, 4))
	for key: String in _flags:
		(_flags[key] as CheckButton).set_pressed_no_signal(bool(_query[key]))
	_syncing = false
	_update_summary()


func _change(key: String, value: Variant) -> void:
	if _syncing or _query.get(key) == value:
		return
	_query[key] = value
	_update_summary()
	query_changed.emit(current_query())


func set_comparison_cue(cue: String) -> void:
	if not cue.is_empty():
		_summary.text = tr(cue)
	elif _total_count == 0:
		_summary.text = "No spares"
	elif _match_count == 0:
		_summary.text = "No matches"
	elif _match_count == _total_count:
		_summary.text = tr("Spares  %d") % _total_count
	else:
		_summary.text = tr("Spares  %d / %d") % [_match_count, _total_count]
	_summary.add_theme_color_override("font_color",Shell.NEUTRAL if cue.is_empty() and _match_count>0 else Color("ffda8f"))


func _update_summary() -> void:
	if _guide:
		_guide.select(_query.family)
		_matches.text = tr("%d of %d items in this slot match. Worn gear stays visible.") % [_match_count,_total_count]
		if _match_count==0:
			_matches.text = "No spare gear for this slot." if _total_count==0 else "No matches. Choose Clear to start over."
	var parts: Array[String] = []
	if not String(_query.keyword).strip_edges().is_empty():
		parts.append("Keyword: %s" % String(_query.keyword).strip_edges())
	if not String(_query.family).is_empty():
		parts.append("Affix family: %s" % _stat_label(_query.family))
	if int(_query.min_tier) > 0:
		parts.append("Minimum tier: %s" % Readable.new().tier_label(int(_query.min_tier)))
	for pair in [["requires_rune", "With Rune"], ["requires_law", "With Law"], ["requires_salvage", "Salvageable"]]:
		if bool(_query[pair[0]]): parts.append(pair[1])
	_toggle.text = "Filter" if parts.is_empty() else "Filters · %d" % parts.size()
	UiKit.set_action_disabled(_reset, parts.is_empty() and _query.sort == "name")
	if _clear:
		UiKit.set_action_disabled(_clear, _reset.disabled)
	var filters := "; ".join(parts)
	_summary.text = tr("%d / %d replacements") % [_match_count, _total_count] + (" · " + filters if not filters.is_empty() else " · No replacement candidates for this slot." if _total_count == 0 else "")
	_summary.tooltip_text = _summary.text + "; sort: " + String(SORTS.get(_query.sort, "By Name")).trim_prefix("By ")
	_toggle.tooltip_text = _summary.tooltip_text
	if _summary.get_parent() == _keyword.get_parent():
		set_comparison_cue("")
		var lines: Array[String] = [tr("No spare gear for this slot.") if _total_count==0 else tr("%d of %d items in this slot match. Worn gear stays visible.") % [_match_count,_total_count],
			tr(String(SORTS.get(_query.sort,"By Name")))]
		for term in parts:
			lines.append(tr(term))
		_summary.tooltip_text = "\n".join(lines)
		_toggle.tooltip_text = _summary.tooltip_text


func _open_filters() -> void:
	preload("res://src/presentation/modal_frame.gd").present(_dialog,Vector2i(980,552) if _guide else Vector2i(594,476))
	call_deferred("_focus_control", _family)


func _restore_focus() -> void:
	call_deferred("_focus_control", _toggle)


func _focus_control(control: Control) -> void:
	if is_inside_tree() and is_instance_valid(control) and control.is_inside_tree() and control.is_visible_in_tree():
		control.grab_focus()


func _button(text_value: String, node_name: String) -> Button:
	return UiKit.sized_button(text_value, node_name, 18)
