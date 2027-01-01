extends VBoxContainer
## The road can leave a mixed receipt. The reward tray contains only
## equipment kept. Count a loss only for gear the Ranger picked up.
const Gear := preload("res://src/presentation/side_gear.gd")
const Names := preload("res://src/localization/gear_names.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")


static func lost_items(result: Dictionary) -> Array[Dictionary]:
	var lost: Array[Dictionary] = []
	var rooms := Ui.as_array(result.get("room_results"))
	if rooms.is_empty() or result.get("outcome")!="defeat" or not result.get("expedition",false):
		return lost
	var last := Ui.as_dictionary(rooms.back())
	if last.get("outcome")!="defeat":
		return lost
	var receipt := Ui.as_dictionary(last.get("room_loot_settlement"))
	var seen := {}
	for entry in Ui.as_array(receipt.get("entities")):
		var drop := Ui.as_dictionary(entry)
		if drop.get("state")!="forfeited_by_defeat" or drop.get("picked_by")!="ranger":
			continue
		var when: Variant = drop.get("picked_tick")
		if not (when is float or when is int) or not is_finite(when) or when<0:
			continue
		var item := Ui.as_dictionary(drop.get("item"))
		var id: Variant = item.get("instance_id")
		if not id is String or id.is_empty() or seen.has(id) or not Names.BASES.has(item.get("base_item_id")):
			continue
		seen[id] = true
		lost.append(item)
	return lost


func _init() -> void:
	name = "LostGear"
	size_flags_horizontal = SIZE_EXPAND_FILL
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation",0)
	hide()


func present(result: Dictionary) -> void:
	Ui.clear_children_immediate(self)
	var lost := lost_items(result)
	visible = not lost.is_empty()
	if not visible:
		return
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_END
	line.add_theme_constant_override("separation",9)
	add_child(line)
	var caption := _label(tr("Lost on the road") if lost.size()==1 else tr("%d lost on the road")%lost.size(),Color("ffaf91"))
	caption.name = "LossCaption"
	line.add_child(caption)
	var all := PackedStringArray()
	for item in lost:
		var base: String = item.base_item_id
		var title := tr(Names.title(item,Names.BASES[base][0]))
		all.append(title)
		if all.size()>4:
			continue
		var image := TextureRect.new()
		image.texture = Gear.icon(base)
		image.texture_filter = TEXTURE_FILTER_NEAREST
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.custom_minimum_size = Vector2(30,30)
		image.tooltip_text = title
		line.add_child(image)
		if lost.size()<=2:
			var word := _label(title,Color("fff0d8"))
			word.name = "LostItem%d"%all.size()
			line.add_child(word)
	line.tooltip_text = "\n".join(all)
	var note := _label("Gear from cleared stretches stays in your bag.",Color("c5d3dc"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(note)


func _label(value: String, ink: Color) -> Label:
	var note := Label.new()
	note.text = value
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size",18)
	note.add_theme_color_override("font_color",ink)
	return note
