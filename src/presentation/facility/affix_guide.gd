extends VBoxContainer
## One row per actual roll. The same family applies even when it is a third
## or fourth bonus and therefore has no word in the title.
signal picked(family: String)

const Names := preload("res://src/localization/gear_names.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const JADE := Color("8bead4")
const GOLD := Color("ffd59b")
const DEFAULT_NOTE := "The first two bonuses name the item. Pick a row to find that stat, even on items with extra bonuses."
const COLUMN := [45,201,333,472]
const SPAN := 554
var _rows := {}
var _note := Label.new()
var _selected := ""
var _hover := ""


func _init() -> void:
	name = "AffixGuide"
	custom_minimum_size.x = SPAN
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",3)
	var header := Control.new()
	header.custom_minimum_size.y = 31
	add_child(header)
	for i in 4:
		_word(header,["Stat","Prefix","Suffix","In Bag"][i],COLUMN[i],GOLD,31)
	var order := 0
	for key: String in Names.FAMILIES:
		_add_row(key,order)
		order += 1
	_note.name = "AffixExplanation"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color",Shell.BONE)
	_note.add_theme_font_size_override("font_size",18)
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.size_flags_vertical = SIZE_EXPAND_FILL
	_note.custom_minimum_size.y = 62
	add_child(_note)
	_explain("")


func _add_row(family: String, index: int) -> void:
	var entry: Array = Names.FAMILIES[family]
	var row := Button.new()
	row.name = "FindAffix_"+family
	row.custom_minimum_size = Vector2(SPAN,38)
	row.toggle_mode = true
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.accessibility_name = Names.STATS[entry[0]]
	var quiet := Color("0d1823c0") if index%2==0 else Color("182b3790")
	for state: String in ["normal","hover","pressed","hover_pressed","focus"]:
		var on := state.contains("pressed")
		var focus := state=="focus"
		var fill := Color("19433f") if on else Color("263d50") if state=="hover" else quiet
		var box := Ui.flat_style(Color.TRANSPARENT if focus else fill,GOLD if focus else JADE,2 if focus else 0)
		if on:
			box.border_width_left = 4
		row.add_theme_stylebox_override(state,box)
	var icon := Ui.icon_node(Icons.icon(entry[0]),Vector2(32,32),true,TextureRect.STRETCH_SCALE)
	icon.position = Vector2(7,3)
	icon.size = Vector2(32,32)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(icon)
	_word(row,Names.STATS[entry[0]],COLUMN[0],Shell.BONE)
	_word(row,entry[1],COLUMN[1],JADE)
	_word(row,entry[2],COLUMN[2],GOLD)
	var count := _word(row,"",COLUMN[3]+7,Shell.NEUTRAL)
	count.name = "OwnedRolls"
	row.mouse_entered.connect(_preview.bind(family))
	row.focus_entered.connect(_preview.bind(family))
	row.mouse_exited.connect(_settle.bind(family))
	row.focus_exited.connect(_settle.bind(family))
	row.pressed.connect(_choose.bind(family))
	add_child(row)
	_rows[family] = row


func _word(parent: Control, value: String, x: int, ink: Color, height := 38) -> Label:
	var label := Ui.colored_label(value,18,ink)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.position.x = x
	label.size.y = height
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func count_gear(items: Array[Dictionary]) -> void:
	var counts := {}
	for item in items:
		var found := {}
		for affix in item.get("affixes",[]):
			found[affix.get("family_id","")] = true
		for family in found:
			counts[family] = counts.get(family,0)+1
	for family in _rows:
		var count := _rows[family].get_node("OwnedRolls") as Label
		count.text = str(counts.get(family,0))
		count.add_theme_color_override("font_color",JADE if counts.has(family) else Shell.NEUTRAL)


func select(family: String) -> void:
	_selected = family
	for key in _rows:
		(_rows[key] as Button).set_pressed_no_signal(family==key)
	_explain(family)


func _choose(family: String) -> void:
	picked.emit("" if _selected==family else family)


func _preview(family: String) -> void:
	_hover = family
	_explain(family)


func _settle(family: String) -> void:
	if family==_hover:
		_hover = ""
		_explain(_selected)


func _explain(family: String) -> void:
	_note.text = Names.HINTS[Names.FAMILIES[family][0]] if family in Names.FAMILIES else DEFAULT_NOTE
