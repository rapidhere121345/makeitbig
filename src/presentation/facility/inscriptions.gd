extends VBoxContainer
## One engraved mark for each affix, in socket order. Both the Forge and
## the item inspector take magnitudes from the authored item registry.
const Presentation := preload("res://src/presentation/facility_widgets.gd")
const Names := preload("res://src/localization/gear_names.gd")
const STATS := Names.STATS
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
const LIGHT := Color("ffecca")
const WARM := Color("ffcf81")
const COOL := Color("a9c8e3")
var _points := {}
var _primary := ""
var _base := ""
var _rolls_only := false
var _reader: Readable


func _init() -> void:
	name = "Inscriptions"
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",3)


func present(item: Dictionary, readable: Readable, traits: Dictionary, compact := false, rolls_only := false) -> void:
	_reader = readable
	_rolls_only = rolls_only
	for child in get_children():
		child.free()
	_points.clear()
	_primary = ""
	_base = ""
	var registry = readable.item_registry
	if not registry:
		return
	var base: Dictionary = registry.base_items.get(item.get("base_item_id", ""), {})
	if not rolls_only:
		for mod: Dictionary in base.get("modifiers", []):
			_add("Base",mod,Names.base_title(item,base.name),WARM,0,compact)
	var index := 0
	for raw: Variant in Ui.as_array(item.get("affixes",[])):
		var affix := Ui.as_dictionary(raw)
		var tier := int(affix.get("tier",0))
		var id: String = affix.get("family_id","")
		var mod: Dictionary = registry.modifier_for_affix(id,tier)
		if mod.is_empty():
			index += 1
			continue
		var hue: Color = traits.affixes[index].color if index < traits.get("affixes",[]).size() else COOL
		_add(readable.tier_label(tier),mod,Names.affix_label(id,index),hue,tier,compact)
		index += 1


func stat_hint() -> String:
	if _primary=="p":
		return "Each hit can fire another arrow before the chain expires."
	return Names.HINTS.get(_primary,"")


func key_stat() -> String:
	return _primary if not _primary.is_empty() else _base


# Explain the roll behind the prefix, or the base on plain gear.
func reading(family := "", example := true) -> String:
	var rows := PackedStringArray()
	var stat := key_stat()
	if family in Names.FAMILIES:
		stat = Names.FAMILIES[family][0]
	if stat=="max_health" and _reader.everlife:
		return Readable.EVERLIFE_HINT
	if stat in Names.HINTS:
		rows.append(Names.HINTS[stat])
	if example and not _points.is_empty():
		var bonus: int = _points.get(stat,_points.values()[0])
		rows.append("For example, a 20%% chance plus %d percentage points gives %d%%." % [bonus,20+bonus])
	return "\n".join(rows)


func _add(rank: String, mod: Dictionary, word: String, hue: Color, tier: int, compact: bool) -> void:
	if mod.get("operation")=="add" and mod.get("parameter") in ["p","critical_chance"]:
		_points[mod.parameter] = roundi(mod.value*100)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	row.custom_minimum_size.y = 32 if compact else 40
	row.mouse_filter = MOUSE_FILTER_PASS
	var parameter := String(mod.get("parameter",""))
	if tier==0:
		_base = parameter
	elif _primary.is_empty():
		_primary = parameter
	var inactive := parameter=="max_health" and _reader.everlife
	row.tooltip_text = Readable.EVERLIFE_HINT if inactive else Names.HINTS.get(parameter,"")
	add_child(row)
	var notch := Control.new()
	notch.custom_minimum_size.x = 26
	notch.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(notch)
	notch.draw.connect(func() -> void:
		var y := floorf(notch.size.y*0.5)
		if tier == 0:
			notch.draw_rect(Rect2(0,y-1,20,2),hue)
			notch.draw_rect(Rect2(7,y-3,6,6),hue)
		for i in tier:
			notch.draw_rect(Rect2(i*6,y-3,4,6),hue)
	)
	var mark := _line(row,rank,hue,18)
	mark.custom_minimum_size.x = 56
	mark.size_flags_horizontal = SIZE_FILL
	var role := _line(row,word if not word.is_empty() else "Bonus",hue.lightened(.25),18)
	role.size_flags_horizontal = SIZE_FILL
	role.custom_minimum_size.x = 140 if not compact else 130
	role.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if Icons.icon(parameter)!=null:
		var mark_size := 26 if compact else 32
		var glyph := Ui.icon_node(Icons.icon(parameter),Vector2.ONE*mark_size,false,TextureRect.STRETCH_SCALE)
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(glyph)
	_line(row,_reader.gear_stat(parameter),Shell.NEUTRAL if inactive else Shell.BONE,18 if compact else 20)
	var value := _line(row,amount(mod),Shell.NEUTRAL if inactive else LIGHT,20 if compact else 22)
	if mod.get("operation")=="add" and parameter in ["p","critical_chance"]:
		var points := String.num(100.0*float(mod.value),2).trim_suffix(".0")
		value.set_meta("points",points)
		value.text = _format_points(points)
	value.size_flags_horizontal = SIZE_SHRINK_END
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size.x = 104
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.add_theme_font_override("font",Shell.data_font())
	row.draw.connect(func():
		var y := row.size.y+1
		row.draw_line(Vector2(0,y),Vector2(row.size.x,y),Color("46657b75"),1))


func _line(row: Container, caption: String, hue: Color, points: int) -> Label:
	var label := Presentation.body_label(caption,hue)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", points)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return label


func _format_points(points: String) -> String:
	return (tr("+%s percentage points") if _rolls_only else tr("+%s points")) % points


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not _points.is_empty():
		for label: Label in find_children("*","Label",true,false):
			if label.has_meta("points"):
				label.text = _format_points(label.get_meta("points"))


static func amount(mod: Dictionary) -> String:
	if mod.is_empty():
		return "—"
	var n := float(mod.get("value",0))
	match mod.get("operation"):
		"add":
			if mod.get("parameter") in ["p","critical_chance"]:
				return String(TranslationServer.translate("+%s points")) % String.num(n*100,2).trim_suffix(".0")
			return "+" + String.num(n,3)
		"multiply":
			return "×" + String.num(n,3)
		"multiply_bonus":
			return "+%s%%" % String.num(n*100,2).trim_suffix(".0")
		"reduce_percent":
			return "−%s%%" % String.num(n*100,2).trim_suffix(".0")
	return "—"

## Bag controls, worn slots and the name above a comparison all describe
## the same physical item. These are additive points or multipliers on
## the item itself. The adjacent build table includes the other gear.
static func description(item: Dictionary, readable: Readable) -> String:
	var registry = readable.item_registry
	if not registry:
		return ""
	var lines := PackedStringArray()
	var base: Dictionary = registry.base_items.get(item.get("base_item_id",""),{})
	for modifier: Dictionary in base.get("modifiers",[]):
		_describe(lines,readable,modifier,"Base")
	var affixes := Ui.as_array(item.get("affixes",[]))
	for index in affixes.size():
		var affix := Ui.as_dictionary(affixes[index])
		var family := String(affix.get("family_id",""))
		var tier := int(affix.get("tier",0))
		var mod: Dictionary = registry.modifier_for_affix(family,tier)
		_describe(lines,readable,mod,Names.affix_label(family,index),readable.tier_label(tier))
	var rune := String(item.get("rune_id",""))
	var law := String(item.get("law_id",""))
	if not rune.is_empty():
		lines.append("%s  ·  %s" % [TranslationServer.translate("Rune"),TranslationServer.translate(readable.rune_title(rune))])
	if not law.is_empty():
		lines.append("%s  ·  %s" % [TranslationServer.translate("Law"),TranslationServer.translate(readable.law_title(law))])
	return "\n".join(lines)


static func _describe(lines: PackedStringArray, readable: Readable, mod: Dictionary, word: String, rank := "") -> void:
	var parameter := String(mod.get("parameter",""))
	if parameter not in STATS:
		return
	var stat := readable.gear_stat(parameter)
	var change := amount(mod)
	if mod.get("operation")=="add" and mod.get("parameter") in ["p","critical_chance"]:
		change = String(TranslationServer.translate("+%s percentage points")) % String.num(100.0*float(mod.value),2).trim_suffix(".0")
	var parts := PackedStringArray([TranslationServer.translate(word)])
	if not rank.is_empty():
		parts.append(TranslationServer.translate(rank))
	parts.append("%s  %s" % [TranslationServer.translate(stat),change])
	lines.append("  ·  ".join(parts))
