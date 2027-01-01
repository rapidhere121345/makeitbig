extends GridContainer
## An item's chance bonus is different from the change to the whole build.
## Only the resolver's published previews can supply those two totals.
const Names := preload("res://src/localization/gear_names.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const PROBABILITIES := ["p", "critical_chance"]


static func rows(snapshot: Dictionary, item: Dictionary, preview: Dictionary, reader: Readable) -> Dictionary:
	if snapshot.has("forecast_view") or not preview.get("ok",true) or not reader.item_registry:
		return {}
	var slot := String(item.get("slot",""))
	var worn_id: String = snapshot.get("active_build",{}).get("equipped_item_ids",{}).get(slot,"")
	if worn_id.is_empty() or worn_id==item.get("instance_id",""):
		return {}
	var worn := {}
	for candidate: Variant in Ui.as_array(snapshot.get("inventory_equipment",[])):
		if candidate is Dictionary and candidate.get("instance_id","")==worn_id and candidate.get("slot","")==slot:
			worn = candidate
			break
	if worn.is_empty():
		return {}
	var old := _bonuses(worn,reader)
	var spare := _bonuses(item,reader)
	if old.is_empty() or spare.is_empty():
		return {}
	var current: Dictionary = snapshot.get("resolved_build",{}).get("final_parameters",{})
	var future: Dictionary = preview.get("final_parameters",{})
	var result := {}
	for stat: String in PROBABILITIES:
		if not _finite(current.get(stat)) or not _finite(future.get(stat)):
			continue
		if is_zero_approx(old[stat]) and is_zero_approx(spare[stat]):
			continue
		result[stat] = {"worn":_points(old[stat]),"bag":_points(spare[stat]),
			"totals":_amount(current[stat])+"%  →  "+_amount(future[stat])+"%",
			"from":worn.base_item_id,"to":item.base_item_id,"change":future[stat]-current[stat]}
	return result


static func _finite(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(x)


static func _bonuses(item: Dictionary, reader: Readable) -> Dictionary:
	var data = reader.item_registry
	var base: Dictionary = data.base_items.get(item.get("base_item_id",""),{})
	if base.is_empty():
		return {}
	var mods: Array = base.modifiers.duplicate()
	for raw: Variant in Ui.as_array(item.get("affixes",[])):
		var roll := Ui.as_dictionary(raw)
		var mod: Dictionary = data.modifier_for_affix(roll.get("family_id",""),roll.get("tier",0))
		if mod.is_empty():
			return {}
		mods.append(mod)
	var totals := {"p":0.0,"critical_chance":0.0}
	for mod: Dictionary in mods:
		if mod.parameter in PROBABILITIES:
			if mod.operation!="add" or not _finite(mod.value):
				return {}
			totals[mod.parameter] += mod.value
	return totals


static func _amount(value: float) -> String:
	return String.num(value*100.0,2).trim_suffix(".0")


static func _points(value: float) -> String:
	if is_zero_approx(value):
		return "0"
	var points := _amount(value)
	return "+1 point" if points=="1" else "+%s points" % points


static func hints(data: Dictionary) -> Dictionary:
	var text := {}
	for stat: String in data:
		var row: Dictionary = data[stat]
		text[stat] = "%s   %s\n%s   %s     →     %s   %s" % [TranslationServer.translate(Names.STATS[stat]),row.totals,
			TranslationServer.translate("Worn"),TranslationServer.translate(row.worn),
			TranslationServer.translate("In Bag"),TranslationServer.translate(row.bag)]
	return text


func present(data: Dictionary) -> void:
	name = "ChanceExchange"
	columns = 4
	add_theme_constant_override("v_separation",2)
	add_theme_constant_override("h_separation",18)
	var head: Dictionary = data.values()[0]
	_cell("Gear bonus",Shell.NEUTRAL)
	_cell("Worn",Shell.NEUTRAL,Gear.icon(head.from))
	_cell("In Bag",Shell.NEUTRAL,Gear.icon(head.to))
	_cell("Build total",Shell.NEUTRAL)
	for stat: String in data:
		var row: Dictionary = data[stat]
		_cell(Names.STATS[stat],Shell.BONE,Icons.icon(stat))
		_cell(row.worn,Shell.BONE)
		_cell(row.bag,Color("ffd297"))
		var tint := Shell.BONE if is_zero_approx(row.change) else Color("86e5ca") if row.change>0 else Color("ff987d")
		_cell(row.totals,tint)


func _cell(caption: String, tint: Color, glyph: Texture2D = null) -> void:
	var line := HBoxContainer.new()
	line.size_flags_horizontal = SIZE_EXPAND_FILL
	if get_child_count()%columns:
		line.alignment = BoxContainer.ALIGNMENT_END
	add_child(line)
	if glyph:
		var icon := Ui.icon_node(glyph,Vector2.ONE*32,false,TextureRect.STRETCH_SCALE)
		icon.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(icon)
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color",tint)
	label.add_theme_font_size_override("font_size",18)
	line.add_child(label)
