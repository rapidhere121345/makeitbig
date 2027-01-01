extends VBoxContainer
## Oren's before and after examples on first unlocking the Anvil.
## This is a reading aid and has no reference to the player's inventory.
const Names := preload("res://src/localization/gear_names.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Portrait := preload("res://art/production/p1/northstar_v01/voices/oren.png")
const Mint := preload("res://src/presentation/art/law_tokens.gd")
const Reader := preload("res://src/presentation/player_readable_build.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const GOLD := Color("ffd893")
const BONE := Color("fff0d1")
const STONE := Color("b9cddd")
const ECHO := "piercing_continuation"
const SWIFT := "projectile_speed"


func _init() -> void:
	name = "ForgeExamples"
	add_theme_constant_override("separation",3)
	hide()


static func unlocked(result: Dictionary) -> bool:
	return result.get("expedition",false) and "law_forge_unlock" in result.get("first_reward_tags",[])


func present(reader: Reader) -> void:
	Ui.clear_children_immediate(self)
	var caption := _row(self)
	_mark(caption,Gear.icon("ashwood_longbow"),36)
	_word(caption,tr("Oren’s examples")+"   ·   "+tr("Ash Longbow"),GOLD,22)
	for operation: String in Mint.ORDER:
		var seam := ColorRect.new()
		seam.custom_minimum_size.y = 1
		seam.color = Color("6f593b")
		add_child(seam)
		var line := _row(self)
		_mark(line,Mint.icon(operation),48)
		var heading := _word(line,operation.capitalize(),BONE,21)
		heading.custom_minimum_size.x = 99
		_example(line,reader,"" if operation=="inscribe" else ECHO,1,false)
		_word(line,"→",GOLD,22)
		_example(line,reader,SWIFT if operation=="rewrite" else ECHO,2 if operation=="refine" else 1,true)
	var hint := _word(self,"Preview for free. Spend tokens when you confirm.",STONE)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _example(line: Container, reader: Reader, family: String, tier: int, result: bool) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation",1)
	line.add_child(col)
	if family.is_empty():
		_word(col,"Open affix slot",STONE)
		return
	var mod: Dictionary = reader.item_registry.modifier_for_affix(family,tier)
	var top := _row(col)
	_mark(top,Icons.icon(mod.parameter),24)
	var title := tr(Names.affix_word(family,0))+"   "+tr(reader.tier_label(tier))
	_word(top,title,Color("91edcb") if result else BONE,20)
	_word(col,Gear.stat(mod),BONE if result else STONE)


func _row(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	parent.add_child(row)
	return row


func _mark(parent: Container, emblem: Texture2D, pixels: int) -> void:
	var icon := Ui.icon_node(emblem, Vector2.ONE*pixels,false,TextureRect.STRETCH_SCALE)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	parent.add_child(icon)


func _word(parent: Container, copy: String, hue: Color, pixels := 18) -> Label:
	var text := Label.new()
	text.text = copy
	text.add_theme_font_size_override("font_size",pixels)
	text.add_theme_color_override("font_color",hue)
	parent.add_child(text)
	return text
