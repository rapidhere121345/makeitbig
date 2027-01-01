extends HBoxContainer
## The physical item stays on the left of the hearth. A forecast has its
## own comparison below, so a candidate is never shown as already applied.
const Seals := preload("res://src/presentation/art/pair_seals.gd")
const GearComparison := preload("gear_comparison.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Ink := preload("res://src/presentation/facility_widgets.gd")
const Texts := preload("res://src/presentation/facility/item_text.gd")
const Detail := preload("res://src/presentation/facility/item_detail.gd")
const Names := preload("res://src/localization/gear_names.gd")
const Stats := preload("res://src/presentation/facility/inscriptions.gd")
const Arrows := preload("res://src/presentation/facility/arrow_projection.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Rack := preload("res://src/presentation/equipment_backpack_grid.gd")
const Impact := preload("res://src/presentation/equipment_comparison.gd")
const Fire := preload("res://src/presentation/facility/forge_fire.gd")
const Mint := preload("res://src/presentation/art/law_tokens.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const GOLD := Color("ffd390")
const BLUE := Color("b7cfe4")
const AMBER := Color("eaac66")
const CHANGE := {
	"inscribe":"Adds one affix to an empty slot.",
	"rewrite":"Replaces one affix chosen by the Forge.",
	"refine":"Raises the tier of one eligible affix.",
}
signal requested_target(id: String)
signal requested_operation(operation: String)

var _host
var _data: Dictionary
var _target: Dictionary
var _op: String
var _tall := false
var _compact_forecast := false
var _side := VBoxContainer.new()
var _page := VBoxContainer.new()
var _hover: Label
var _bag := Rack.new()
var _rows := 3
var _columns := 5


func setup(screen, current: Dictionary, blockage: String, forged: bool, affordable: bool) -> void:
	_host = screen
	_data = screen.facility_data
	_op = screen.forge_operation
	_target = _data.target_item
	name = "ForgeConceptRoot"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frame: Vector2 = screen.layout_frame
	custom_minimum_size = Vector2(frame.x,frame.y-34)
	add_theme_constant_override("separation",14)
	_tall = frame.y >= 638
	_compact_forecast = not current.is_empty() and (frame.x<1150 or frame.y<458)
	_columns = 6 if frame.x >= 1400 else 5
	_rows = clampi(3 + int((frame.y-540)/82.0),2,5)
	_left_rail()
	_bench(forged)
	if not _data.get("unlocked",false):
		_locked()
	elif current.is_empty():
		_target_reading(blockage,forged)
	else:
		_forecast(current,affordable)


func _left_rail() -> void:
	var background := PanelContainer.new()
	background.name = "ForgeSupplies"
	background.custom_minimum_size.x = 454 if _columns==5 else 536
	background.add_theme_stylebox_override("panel",Ui.flat_style(Color("0c1825f4"),Color("475b69"),1,0,Vector4(14,10,14,10)))
	add_child(background)
	Detail.engrave(background)
	_side.add_theme_constant_override("separation",5)
	background.add_child(_side)
	_side.add_child(Ink.heading_label("Law Tokens"))
	var tokens := HBoxContainer.new()
	tokens.name = "ForgeOperationRow"
	tokens.add_theme_constant_override("separation",5)
	_side.add_child(tokens)
	for id: String in Mint.ORDER:
		tokens.add_child(_token(id))
	var title := Ink.heading_label("Choose Equipment")
	_side.add_child(title)
	var items: Array = _data.inventory_items
	var entries := Detail.mark_entries(_host.backpack_entries(items,"ForgeBackpackIcon"),items,_data.affix_families)
	_bag.configure(entries,_target.instance_id,_columns,"ForgeBackpack",_rows)
	_bag.size_flags_horizontal = SIZE_SHRINK_CENTER
	_bag.custom_minimum_size.x = 82*_columns-6
	_bag.item_inspected.connect(_point)
	_bag.item_activated.connect(_target_change)
	_bag.page_changed.connect(_page_changed)
	_side.add_child(_bag)
	_hover = Ink.note_label("")
	_hover.name = "ForgeHover"
	_hover.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hover.add_theme_color_override("font_color",GOLD)
	_side.add_child(_hover)
	_point("")


func _token(id: String) -> Button:
	var button := Button.new()
	var chosen := id==_op
	var stock := int(_data.law_tallies.get(id,0))
	button.name = "ForgeOperation_"+id
	button.text = "%s\n×%d" % [tr(_host.FORGE_TRACK_TITLES[id]),stock]
	button.icon = Mint.icon(id)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",48 if _tall else 40)
	button.add_theme_constant_override("h_separation",6)
	button.add_theme_font_size_override("font_size",20)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 82 if _tall else 64
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.tooltip_text = CHANGE[id]
	Ui.set_action_disabled(button, chosen)
	button.add_theme_color_override("font_disabled_color",GOLD)
	button.add_theme_color_override("icon_disabled_color",Color.WHITE)
	if stock==0 and not chosen:
		button.add_theme_color_override("font_color",BLUE)
		button.add_theme_color_override("icon_normal_color",Color("99aac1"))
	for state: String in ["normal","pressed","hover","disabled"]:
		var hot := state in ["hover","pressed"]
		var style := Ui.flat_style(Color("382619") if chosen else Color("213b4c") if hot else Color("142637"),
			GOLD if chosen else AMBER if hot else Color("2b465a"),0,0,Vector4(6,3,6,3))
		style.border_width_bottom = 3 if chosen else 1
		button.add_theme_stylebox_override(state,style)
	button.pressed.connect(_operation_change.bind(id))
	return button


func _operation_change(id: String) -> void:
	requested_operation.emit(id)


func _target_change(id: String) -> void:
	requested_target.emit(id)


func _page_changed(_index: int, _count: int) -> void:
	_point("")


func _point(id: String) -> void:
	_bag.select_item(_target.instance_id)
	if id.is_empty():
		_hover.text = "Click an item to place it on the anvil."
		_hover.add_theme_color_override("font_color",BLUE)
		return
	var item: Dictionary = _host.inventory_item_by_id(_data.inventory_items,id)
	_hover.text = _host.item_display_name(item)
	_hover.add_theme_color_override("font_color",GOLD)


func _bench(forged: bool) -> void:
	var surface := PanelContainer.new()
	surface.name = "ForgeWorkbench"
	surface.add_theme_stylebox_override("panel",Ui.flat_style(Color("101722f2"),Color("92714d"),1))
	surface.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(surface)
	Detail.engrave(surface)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",6 if _compact_forecast else 10)
	surface.add_child(column)
	var fire := Fire.new(78 if _compact_forecast else 172 if _tall else 120,forged)
	column.add_child(fire)
	var rest := HBoxContainer.new()
	rest.name = "ForgeTargetPanel"
	rest.add_theme_constant_override("separation",17)
	fire.add_child(rest)
	var spacer := Control.new()
	rest.add_child(spacer)
	var extent := 48 if _compact_forecast else 64
	var piece := Ui.icon_node(Gear.icon(_target.base_item_id),Vector2.ONE*extent,false,TextureRect.STRETCH_SCALE)
	var seat := Rack.mounted(piece,extent+18,_traits(_target),false,true)
	seat.size_flags_vertical = SIZE_SHRINK_CENTER
	rest.add_child(seat)
	var text := VBoxContainer.new()
	text.size_flags_vertical = SIZE_SHRINK_CENTER
	text.custom_minimum_size.x = 348
	text.add_theme_constant_override("separation",0)
	rest.add_child(text)
	var worn: bool = _target.instance_id in _host.profile.get("active_build",{}).get("equipped_item_ids",{}).values()
	var location := Ink.body_label("On the anvil  ·  Worn" if worn else "On the anvil  ·  In bag",Arrows.Jade if worn else BLUE)
	location.add_theme_font_size_override("font_size",18)
	text.add_child(location)
	var title := Ink.body_label(_host.item_display_name(_target),Color("fff0cb"))
	var lettering := Shell.data_font()
	var points := 27
	var caption := tr(title.text)
	while points>21 and lettering.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>342:
		points -= 1
	title.add_theme_font_override("font",lettering)
	title.add_theme_font_size_override("font_size",points)
	title.add_theme_constant_override("outline_size",4)
	title.add_theme_color_override("font_outline_color",Color("090f1d"))
	title.name = "ForgeTargetItem"
	text.add_child(title)
	fire.keep_clear(title)
	var affix_count := Ink.note_label(tr("%d / %d affixes") % [_target.affixes.size(),_host.LawForgeScript.MAX_AFFIXES])
	if _compact_forecast:
		location.text = tr(location.text)+"   ·   "+affix_count.text
		location.add_theme_constant_override("outline_size",4)
		location.add_theme_color_override("font_outline_color",Color("090f1d"))
		affix_count.free()
	else:
		text.add_child(affix_count)
	var inset := MarginContainer.new()
	inset.size_flags_vertical = SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_left",18)
	inset.add_theme_constant_override("margin_right",18)
	inset.add_theme_constant_override("margin_bottom",8 if _compact_forecast else 12)
	column.add_child(inset)
	_page.add_theme_constant_override("separation",4 if _compact_forecast else 8)
	_page.size_flags_horizontal = SIZE_EXPAND_FILL
	inset.add_child(_page)


func _locked() -> void:
	var row := Ink.make_row("ForgeLesson")
	_page.add_child(row)
	row.add_child(Ink.heading_label("Available after Main 04"))
	_details(_target,false,row)
	for id: String in Mint.ORDER:
		var sample := Ink.make_row("Sample_"+id)
		sample.add_theme_constant_override("separation",14)
		_page.add_child(sample)
		sample.add_child(Ui.icon_node(Mint.icon(id),Vector2.ONE*54,false,TextureRect.STRETCH_SCALE))
		var caption := Ink.body_label(_host.FORGE_TRACK_TITLES[id],GOLD if id==_op else BLUE)
		caption.custom_minimum_size.x = 112
		caption.size_flags_horizontal = SIZE_FILL
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sample.add_child(caption)
		var summary := Ink.body_label(CHANGE[id],Color("fff0ca") if id==_op else BLUE)
		summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sample.add_child(summary)
	_page.add_child(Ink.note_label("Preview for free. Spend tokens when you confirm."))


func _target_reading(blockage: String, forged: bool) -> void:
	var row := Ink.make_row("AnvilOperation")
	_page.add_child(row)
	row.add_child(Ink.heading_label(tr(_host.FORGE_TRACK_TITLES[_op])+"   ·   "+tr(CHANGE[_op])))
	_details(_target,false,row)
	_inscriptions(_page,_target)
	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	_page.add_child(spacer)
	var advice := "Choose a forecast to see its price and how it changes the build."
	var hue := BLUE
	if blockage != "":
		hue = BLUE if forged else Color("ecc299")
		advice = blockage
		if _data.get("blocked_reason","")=="affix_limit_reached":
			advice = tr("All %d affix slots are full. Check Rewrite or Refine.") % _host.LawForgeScript.MAX_AFFIXES
		elif _data.get("blocked_reason","")=="" and int(_data.law_tallies.get(_op,0))<1:
			advice = tr("Out of %s. Salvage spare gear or take the token contract.") % tr(Texts.law_token_name(_op))
	elif _op=="refine" or _op=="rewrite":
		advice = "The Forge picks the affix. Preview the result before spending tokens."
	var label := Ink.body_label(advice,hue)
	label.add_theme_font_size_override("font_size",18)
	label.name = "ForecastHelp"
	_page.add_child(label)


func _traits(item: Dictionary) -> Dictionary:
	return Detail.item_traits(item,_data.affix_families)


func _details(item: Dictionary, forecast: bool, parent: Container) -> Button:
	var open: Button = _host.add_full_item_detail_button(parent,item,_host.item_display_name(item),_host.readable_build.format_item(item))
	if forecast:
		open.name = "ForgeFullResultDetail"
		open.text = "Result Details"
	else:
		open.text = "Item Details"
	open.autowrap_mode = TextServer.AUTOWRAP_OFF
	open.add_theme_font_size_override("font_size",18)
	open.size_flags_horizontal = SIZE_SHRINK_END
	open.size_flags_vertical = SIZE_SHRINK_CENTER
	return open


func _inscriptions(parent: Container, item: Dictionary) -> void:
	var stats := Stats.new()
	parent.add_child(stats)
	stats.present(item,_host.readable_build,_traits(item),not _tall)
	var current: int = item.affixes.size()
	for i in range(current,_host.LawForgeScript.MAX_AFFIXES):
		var active := i==current and _op=="inscribe" and int(_data.law_tallies.get("inscribe",0))>0
		stats.add_child(_socket(i,active))
	var rune := String(item.get("rune_id",""))
	var law := String(item.get("law_id",""))
	if not rune.is_empty():
		parent.add_child(Seals.with_icon(rune,Ink.body_label(tr("Rune")+"   ·   "+tr(_host.readable_build.rune_title(rune)),Arrows.Jade)))
	if not law.is_empty():
		parent.add_child(Seals.with_icon(law,Ink.body_label(tr("Law")+"   ·   "+tr(_host.readable_build.law_title(law)),Arrows.Gold)))


func _socket(index: int, active: bool) -> Control:
	var row := MarginContainer.new()
	row.name = "OpenSocket_"+str(index)
	row.custom_minimum_size.y = 40 if _tall else 32
	row.add_theme_constant_override("margin_left",34)
	var label := Ink.note_label("New affix here" if active else "Open affix slot")
	var tint := GOLD if active else Color("98adbf")
	label.add_theme_color_override("font_color",tint)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.draw.connect(func() -> void:
		var y := floorf(row.size.y/2)
		row.draw_rect(Rect2(3,y-7,14,14),Color(tint,0.70),false,1)
		if active:
			row.draw_rect(Rect2(6,y-1,8,2),GOLD)
			row.draw_rect(Rect2(9,y-4,2,8),GOLD)
		row.draw_dashed_line(Vector2(193,y),Vector2(row.size.x-1,y),Color(tint,0.25),1,5)
	)
	return row


func _forecast(candidate: Dictionary, affordable: bool) -> void:
	var target := Texts.forge_candidate_result_item_view(candidate)
	var top := Ink.make_row("ForgeProposal")
	top.add_theme_constant_override("separation",14)
	_page.add_child(top)
	# In the small window give both lines the full width. Group the token
	# and the inspection button with the price, leaving the table in view.
	if not _compact_forecast:
		top.add_child(Ui.icon_node(Mint.icon(_op),Vector2.ONE*54,false,TextureRect.STRETCH_SCALE))
	var captions := VBoxContainer.new()
	captions.add_theme_constant_override("separation",0)
	captions.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(captions)
	var session: Dictionary = _data.session
	var selected: String = session.get("selected_candidate_id","")
	var index := int(_host.forge_candidate_index) + 1
	var position := tr("Forecast") if session.candidates.size()==1 else tr("Forecast %d / %d") % [index,session.candidates.size()]
	if _compact_forecast and session.candidates.size()>1:
		position = "%d / %d" % [index,session.candidates.size()]
	var state := position
	if selected==candidate.candidate_id:
		state = tr("Selected") + "   ·   " + position
	elif not selected.is_empty():
		for i in session.candidates.size():
			if session.candidates[i].candidate_id==selected:
				state += "   ·   " + tr("No. %d selected") % (i+1)
	var name_after: String = _host.item_display_name(target)
	if not name_after.is_empty() and name_after!=_host.item_display_name(_target):
		state += "   →   "+tr(name_after)
	elif int(candidate.get("affected_affix_index",-1)) >= 2:
		var extra := Names.affix_label(candidate.family_id,int(candidate.affected_affix_index))
		state += "    ·    "+tr("%s  ·  Name unchanged") % tr(extra)
	var caption := Ink.note_label(state)
	caption.name = "ForgeBrowseSelectionState"
	captions.add_child(caption)
	var change := _affix(candidate.family_id,candidate.tier)
	if _op!="inscribe":
		var original := String(candidate.get("previous_family_id",""))
		var position_in_item := int(candidate.get("affected_affix_index",-1))
		if original.is_empty() and position_in_item >= 0 and position_in_item < _target.affixes.size():
			original = _target.affixes[position_in_item].get("family_id","")
		if original == candidate.family_id:
			# A refinement keeps the actual word the player saw on the item.
			# Rolls beyond the suffix already have a number in the caption.
			var word := Names.affix_word(original,position_in_item)
			change = _affix(original,candidate.previous_tier)+"  →  "+tr(_host.readable_build.tier_label(candidate.tier))
			if not word.is_empty():
				change = tr(word)+"   ·   "+change
		else:
			change = _affix(original,candidate.previous_tier)+"  →  "+change
	else:
		var slot := int(candidate.get("affected_affix_index",-1))
		var kind := "New prefix" if slot==0 else "New suffix" if slot==1 else "New affix"
		change = tr(kind) + "   ·   " + change
	var outcome := Ink.body_label(change,GOLD)
	outcome.name = "ForgeAffixChange"
	if candidate.family_id in Names.FAMILIES:
		outcome.tooltip_text = Names.HINTS[Names.FAMILIES[candidate.family_id][0]]
		outcome.mouse_filter = MOUSE_FILTER_STOP
	outcome.add_theme_font_size_override("font_size",22)
	captions.add_child(outcome)
	var cost := Texts.forge_candidate_cost(candidate)
	var balance := int(_data.law_tallies.get(_op,0))
	var price := Ink.make_row("ForgePrice")
	_page.add_child(price)
	if _compact_forecast:
		price.add_child(Ui.icon_node(Mint.icon(_op),Vector2.ONE*32,false,TextureRect.STRETCH_SCALE))
	var label := Ink.note_label(Texts.law_token_name(_op))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = SIZE_SHRINK_BEGIN
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	price.add_child(label)
	var debit := Ink.body_label(tr("Spend %d   ·   %d → %d left") % [cost,balance,balance-cost] if affordable else tr("Need %d   ·   Have %d") % [cost,balance],GOLD if affordable else Arrows.Warning)
	debit.name = "ForecastDebit"
	debit.add_theme_font_size_override("font_size",20)
	debit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price.add_child(debit)
	var worn := bool(candidate.target_is_equipped)
	var button := _details(target,true,price if _compact_forecast else top)
	button.set_meta("forecast_view",candidate)
	if _compact_forecast:
		button.text = "Details"
	else:
		var impact := Ink.note_label("Changes your worn gear" if worn else "Preview if equipped")
		impact.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price.add_child(impact)
	_compare(candidate,worn)


func _affix(key: String, tier: int) -> String:
	var mod: Dictionary = _host.readable_build.item_registry.modifier_for_affix(key,tier)
	return "%s  %s" % [tr(Stats.STATS.get(mod.get("parameter",""),"Unknown Effect")),tr(_host.readable_build.tier_label(tier))]


func _compare(candidate: Dictionary, worn: bool) -> void:
	var impact := Ui.as_dictionary(candidate.get("build_comparison",{}))
	var before := Ui.as_dictionary(impact.get("current_build",{}))
	var after := Ui.as_dictionary(impact.get("result_build",{}))
	var scroll := ScrollContainer.new()
	scroll.name = "ForecastChanges"
	scroll.focus_mode = FOCUS_ALL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",4)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	_page.add_child(scroll)
	var gutter := MarginContainer.new()
	gutter.add_theme_constant_override("margin_right",7)
	gutter.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(gutter)
	gutter.add_child(body)
	var comparison := Impact.new(true,_host.readable_build.everlife,_compact_forecast)
	comparison.name = "ForgeBuildComparison"
	comparison.present(impact.get("current_parameters",{}),impact.get("result_parameters",{}),
		"After forging" if worn else "When Equipped",before,after)
	body.add_child(comparison)
	Detail.dress_comparison(comparison)
	if not _tall and comparison.get_child_count()>=28:
		comparison.add_theme_constant_override("v_separation",1)
		if not _compact_forecast:
			_page.add_theme_constant_override("separation",6)
	var sample := Arrows.new()
	body.add_child(sample)
	sample.present(after,false,true,worn)
	sample.accompany(scroll,comparison)
	GearComparison.add_to(body,_host,_target,Texts.forge_candidate_result_item_view(candidate),candidate)
	var notes := body if _compact_forecast else _page
	var hint := Arrows.describe(before,after,_host.readable_build)
	if hint.visible:
		notes.add_child(hint)
	else:
		hint.free()
		if not worn:
			notes.add_child(Ink.note_label("The Forge changes the stored item. Your current gear stays on."))
