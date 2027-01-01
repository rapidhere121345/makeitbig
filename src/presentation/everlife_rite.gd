extends HBoxContainer
## The consequences are shown before confirmation and again after the save
## succeeds. The two states share one conversion record from the game shell.
signal accept
signal ascend

const Names := preload("res://src/localization/gear_names.gd")
const Values := preload("res://src/presentation/facility/inscriptions.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const View := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/vigil.png")
const Vigil := preload("res://src/presentation/vigil.gdshader")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const JADE := Color("88ebcc")
const GOLD := Color("ffd894")
const BONE := Color("fff0da")
const SILVER := Color("c4d8ec")
const EFFECTS := {"piercing_continuation":"p","carrier_power":"damage","projectile_lifetime":"T",
	"turn_response":"turn","critical_chance":"critical_chance"}

var _index := 0
var _changes: Array = []
var _art: TextureRect
var _piece: Label
var _replacement: Label
var _exchange: Label
var _position: Label
var _names: PlayerReadableBuild


func setup(record: Dictionary, saved: bool) -> void:
	name = "EverlifeRite"
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",14)
	var image := TextureRect.new()
	image.name = "Vigil"
	image.texture_filter = TEXTURE_FILTER_NEAREST
	image.texture = View
	image.material = ShaderMaterial.new()
	image.material.shader = Vigil
	image.material.set_shader_parameter("awakened",1.0 if saved else 0.0)
	image.size_flags_horizontal = SIZE_EXPAND_FILL
	image.size_flags_stretch_ratio = .414
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(image)
	var frame := Frame.folio(true)
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = .586
	add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",5 if record.totals.size()>2 else 10)
	frame.add_child(column)
	_text(column,"Mira  ·  Keeper of the outer watch",GOLD,22)
	if saved:
		_text(column,"“I put your medicine back in the cabinet. Leia filled the pouch with nuts.”",BONE,22)
		_text(column,"Your life is safe. At the Silent Spire, a single interruption can still break your chain.",SILVER)
	else:
		_text(column,"“Leave the medicine here. Once you take the heart, you can’t give it back.”",BONE,22)
		_text(column,"Immortality is permanent. You can’t die, but a hit can still knock you back or interrupt an attack.",SILVER)
	_divide(column)
	_text(column,"Health rolls converted" if saved else "What happens to my gear?",JADE,22)
	_text(column,"Each Max Health bonus becomes an attack bonus of the same tier. This also applies to future drops.",BONE)
	_tally(column,record,saved)
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(space)
	if saved:
		_text(column,"Your first challenge awaits in the Twin-Seal Archive.",JADE)
	else:
		_text(column,"No tokens spent. You can leave and decide later.",GOLD)
	var action := Button.new()
	action.text = "The Silent Spire" if saved else "Accept permanent Immortality"
	action.name = "OpenSpire" if saved else "ConfirmEverlife"
	action.custom_minimum_size.y = 54
	action.pressed.connect(ascend.emit if saved else accept.emit)
	Shell.apply_primary_button(action)
	column.add_child(action)


func _text(parent: Control, value: String, tint: Color, points := 18) -> Label:
	var label := Ui.colored_label(value,points,tint)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if parent is VBoxContainer:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _divide(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = Color("ac7f5382")
	line.custom_minimum_size.y = 1
	parent.add_child(line)


func _tally(parent: Control, record: Dictionary, saved: bool) -> void:
	var totals: Dictionary = record.totals
	if totals.is_empty():
		_text(parent,"No health rolls to convert.",SILVER)
		return
	var grid := GridContainer.new()
	grid.name = "ConvertedAffixes"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",28)
	grid.add_theme_constant_override("v_separation",6)
	parent.add_child(grid)
	for family in EFFECTS:
		if not totals.has(family):
			continue
		var row := HBoxContainer.new()
		row.name = "Conversion_"+family
		row.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation",8)
		grid.add_child(row)
		var param: String = EFFECTS[family]
		var icon := Ui.icon_node(Icons.icon(param),Vector2(32,32),true,TextureRect.STRETCH_SCALE)
		row.add_child(icon)
		_text(row,Names.STATS[param],BONE)
		var count := _text(row,"× %d" % int(totals[family]),GOLD,22)
		count.size_flags_horizontal = SIZE_SHRINK_END
	_pieces(parent,record.changes)
	var current := float(record.current.R)
	var after := float(record.after.R)
	if not is_equal_approx(current,after):
		var projection := _text(parent,tr("Equipped growth  ·  R  %s  →  %s") % [String.num(current,4),String.num(after,4)],JADE,22)
		projection.name = "EverlifeGrowth"
	elif not _changes.is_empty() and not _changes[0].equipped:
		var context := "All affected items were in your bag. Your equipped gear is unchanged." if saved else "Your equipped gear has no Max Health bonuses. Only items in your bag will change."
		_text(parent,context,SILVER)

func _pieces(parent: VBoxContainer, changes: Array) -> void:
	_names = PlayerReadableBuild.new()
	_changes = changes
	var panel := Frame.new(Frame.Kind.ITEM,Vector4(14,10,14,10))
	panel.name = "AffectedGear"
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	panel.add_child(row)
	_art = Ui.icon_node(null,Vector2(64,64),true,TextureRect.STRETCH_SCALE)
	row.add_child(_art)
	var description := VBoxContainer.new()
	description.alignment = BoxContainer.ALIGNMENT_CENTER
	description.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(description)
	_piece = _text(description,"",GOLD,18)
	_piece.name = "EverlifeOriginal"
	_replacement = _text(description,"",JADE,18)
	_replacement.name = "EverlifeReplacement"
	_exchange = _text(description,"",BONE,18)
	if _changes.size()>1:
		_turn(row,-1)
		_position = _text(row,"",SILVER)
		_position.size_flags_horizontal = SIZE_SHRINK_CENTER
		_position.custom_minimum_size.x = 64
		_position.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_turn(row,1)
	_show_piece(0)


func _turn(parent: Control, step: int) -> void:
	var button := Button.new()
	button.name = "NextChange" if step>0 else "PreviousChange"
	button.text = "›" if step>0 else "‹"
	button.tooltip_text = "Next Item" if step>0 else "Previous Item"
	button.custom_minimum_size = Vector2(46,46)
	button.size_flags_vertical = SIZE_SHRINK_CENTER
	button.pressed.connect(_show_piece.bind(step))
	parent.add_child(button)


func _show_piece(step: int) -> void:
	_index = posmod(_index+step,_changes.size())
	var item: Dictionary = _changes[_index]
	if _position:
		_position.text = "%d / %d" % [_index+1,_changes.size()]
	_art.texture = Gear.icon(item.base)
	var book = _names.item_registry
	var base: String = book.base_items[item.base].name
	var target: String = Names.STATS[EFFECTS[item.family]]
	var before := Names.title({"base_item_id":item.base,"affixes":item.get("previous",[])},base)
	var after := Names.title({"base_item_id":item.base,"affixes":item.get("replacement",[])},base)
	_piece.text = "%s  ·  %s" % [tr(before),tr("Equipped" if item.equipped else "In Bag")]
	_replacement.visible = before != after
	_replacement.text = "→  "+tr(after)
	var health := Values.amount(book.modifier_for_affix("maximum_health",item.tier))
	var gain := Values.amount(book.modifier_for_affix(item.family,item.tier))
	_exchange.text = "%s  %s  →  %s  %s  ·  %s" % [tr("Max Health"),health,tr(target),gain,tr(_names.tier_label(item.tier))]
