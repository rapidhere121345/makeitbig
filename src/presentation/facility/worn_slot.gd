extends Button
## A quick reading of what is already in a slot. The name, rank, amounts
## and seals have the same order here as on the inspection page.
const Effects := preload("inscriptions.gd")
const Keys := preload("gear_word_key.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Emblems := preload("res://src/presentation/art/pair_seals.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
var _item: Dictionary
var _traits: Dictionary
var _reader: Effects.Readable
var _title: String


func show_worn(item: Dictionary, title: String, reader: Effects.Readable, traits: Dictionary) -> void:
	_item = item
	_reader = reader
	_traits = traits
	_title = title
	tooltip_text = "%s  ·  %s\n%s" % [tr("Worn"),tr(title),Effects.description(item,reader)]
	accessibility_name = tooltip_text


func _make_custom_tooltip(_for_text: String) -> Object:
	var picture := Gear.icon(_item.get("base_item_id",""))
	if not picture or not _reader or not _reader.item_registry:
		return null
	var panel := VBoxContainer.new()
	panel.name = "WornSlotReading"
	panel.add_theme_constant_override("separation",5)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation",11)
	panel.add_child(heading)
	heading.add_child(Ui.icon_node(picture,Vector2(46,46),false,TextureRect.STRETCH_SCALE))
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation",-4)
	heading.add_child(title)
	title.add_child(_label("Worn",Shell.NEUTRAL))
	title.add_child(_label(_title,Effects.LIGHT,20))
	var bar := ColorRect.new()
	bar.color = Color("805e39")
	bar.custom_minimum_size.y = 1
	panel.add_child(bar)
	var cells := GridContainer.new()
	cells.columns = 5
	cells.add_theme_constant_override("h_separation",10)
	cells.add_theme_constant_override("v_separation",2)
	panel.add_child(cells)
	var base: Dictionary = _reader.item_registry.base_items.get(_item.base_item_id,{})
	for mod in base.get("modifiers",[]):
		_row(cells,"Base","",mod,Effects.WARM)
	for entry in Keys.rolls(_item,_reader,_traits,_traits.affixes.size()):
		_row(cells,entry.word,_reader.tier_label(entry.tier),entry.mod,entry.tone)
	var rune := String(_item.get("rune_id",""))
	var law := String(_item.get("law_id",""))
	if not rune.is_empty():
		panel.add_child(Emblems.with_icon(rune,_label(_reader.rune_title(rune),Color("8aefda"))))
	if not law.is_empty():
		panel.add_child(Emblems.with_icon(law,_label(_reader.law_title(law),Effects.WARM)))
	return panel


func _row(grid: GridContainer, word: String, rank: String, mod: Dictionary, tone: Color) -> void:
	var stat := String(mod.get("parameter",""))
	if stat not in Effects.STATS:
		return
	grid.add_child(Ui.icon_node(Icons.icon(stat),Vector2(24,24),false,TextureRect.STRETCH_SCALE))
	grid.add_child(_label(word,tone.lightened(0.16)))
	grid.add_child(_label(rank,tone))
	grid.add_child(_label(_reader.gear_stat(stat),Shell.BONE))
	var value := _label(Effects.amount(mod),Effects.LIGHT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(value)


func _label(word: String, hue: Color, points := 18) -> Label:
	var label := Label.new()
	label.text = word
	label.add_theme_font_override("font",Shell.data_font())
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",hue)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label
