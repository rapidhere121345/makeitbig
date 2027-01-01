extends VBoxContainer
## A lit mounting for item inspection. The same icon and trait marks stay
## visible from the first pickup to the workshop.
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Grid := preload("res://src/presentation/equipment_backpack_grid.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
var _mount: PanelContainer
var _badge: TextureRect
var _label: Label


func _init() -> void:
	name = "ItemPlinth"
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_BEGIN
	add_theme_constant_override("separation",10)
	_mount = Frame.new(Frame.Kind.MOUNT,Vector4(28,28,28,28))
	_mount.size_flags_horizontal = SIZE_SHRINK_CENTER
	add_child(_mount)
	_badge = Ui.icon_node(null,Vector2(96,96),false,TextureRect.STRETCH_SCALE)
	_mount.add_child(_badge)
	_label = Label.new()
	_label.name = "ItemSlot"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size",20)
	_label.add_theme_color_override("font_color",Color("f5d499"))
	add_child(_label)


func present(item: Dictionary, traits: Dictionary) -> void:
	_badge.texture = Gear.icon(String(item.get("base_item_id","")))
	visible = _badge.texture!=null
	if not visible:
		return
	_label.text = String(Readable.SLOT_LABELS.get(String(item.get("slot","")),"Unknown Slot"))
	var old := get_node_or_null("ItemTraitMarks")
	if old:
		old.free()
	var marks := Grid.trait_legend(traits)
	marks.size_flags_horizontal = SIZE_SHRINK_CENTER
	add_child(marks)
