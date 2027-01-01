extends HBoxContainer
## The four usable places are shortcuts to compare that slot. Reserved
## places are illustrations only. None implies another unlock in this act.
const Ui := preload("res://src/presentation/ui_kit.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Modal := preload("res://src/presentation/modal_frame.gd")
const Dispatch := preload("res://src/presentation/contract/dispatch_art.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")
const RACK := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/wardrobe.png")
const ORDER := [
	"main_hand","off_hand","gloves","ring_1",
	"head","chest","pants","leg_armor",
	"bracers","belt","ring_2","necklace",
]
const SLOT_TITLES := {"ring_1": "First Ring", "ring_2": "Second Ring"}
signal compared(slot: String)


func _init() -> void:
	name = "Wardrobe"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation",26)


static func emblem(slot: String) -> AtlasTexture:
	var index := ORDER.find(slot)
	if index < 0:
		return null
	var region := AtlasTexture.new()
	region.atlas = RACK
	region.region = Rect2(index%4*64, index/4*64,64,64)
	region.filter_clip = true
	return region


func present(snapshot: Dictionary, names: Dictionary, current: String) -> void:
	for child in get_children():
		child.free()
	var live: Array = snapshot.get("prototype_open_slots", [])
	var equipped: Dictionary = snapshot.get("active_build",{}).get("equipped_item_ids",{})
	var kit := _column("Compare Gear")
	var divider := ColorRect.new()
	divider.custom_minimum_size.x = 1
	divider.color = Color("3e505f")
	add_child(divider)
	var storage := _column("Unavailable to the Ranger")
	var rack := GridContainer.new()
	rack.columns = 2
	rack.add_theme_constant_override("h_separation",14)
	rack.add_theme_constant_override("v_separation",10)
	storage.add_child(rack)
	var focus: Button
	for id: String in ORDER:
		if id not in snapshot.get("equipment_slots",[]):
			continue
		var caption: String = SLOT_TITLES.get(id,Readable.SLOT_LABELS[id])
		if id in live:
			var piece: Dictionary = names.get(equipped.get(id,""), {})
			var button := _button(id,caption,piece)
			kit.add_child(button)
			if id==current or not focus:
				focus = button
		else:
			_reserved(rack,id,caption)
	Modal.present(get_parent() as AcceptDialog, Vector2i(898,504))
	if focus:
		Modal.focus_next_frame(focus)


func _column(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size",22)
	heading.add_theme_color_override("font_color",Color("ffd389"))
	column.add_child(heading)
	return column


func _button(id: String, caption: String, piece: Dictionary) -> Button:
	var button := Button.new()
	button.name = "CompareSlot_" + id
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 80
	button.add_theme_constant_override("h_separation",16)
	button.add_theme_font_size_override("font_size",20)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var image := Gear.icon(piece.get("base",""))
	button.icon = image if image != null else emblem(id)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",64)
	button.text = "%s\n%s" % [tr(caption),tr(piece.get("title","Unequipped"))]
	for state: String in ["normal","hover","pressed"]:
		var hot := state != "normal"
		var frame := Ui.flat_style(Color("234151") if hot else Color("102332"),Color("f9cc7c") if hot else Color("436078"),0,0,Vector4(12,4,12,4))
		frame.border_width_left = 3
		button.add_theme_stylebox_override(state,frame)
	button.pressed.connect(_select.bind(id))
	return button


func _select(id: String) -> void:
	(get_parent() as AcceptDialog).hide()
	compared.emit(id)


func _reserved(rack: GridContainer, id: String, caption: String) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = SIZE_EXPAND_FILL
	row.custom_minimum_size.y = 80
	row.add_theme_constant_override("separation",8)
	rack.add_child(row)
	var ghost := Ui.icon_node(emblem(id),Vector2.ONE*64,false,TextureRect.STRETCH_SCALE)
	ghost.self_modulate = Color("9daaba")
	row.add_child(ghost)
	var lock := Ui.icon_node(Dispatch.stamp(Dispatch.LOCKED),Vector2.ONE*22,false,TextureRect.STRETCH_SCALE)
	ghost.add_child(lock)
	lock.position = Vector2(40,40)
	var label := Label.new()
	label.name = "Unavailable_" + id
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size",18)
	label.add_theme_color_override("font_color",Shell.NEUTRAL)
	row.add_child(label)
