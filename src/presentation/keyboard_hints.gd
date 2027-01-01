extends HBoxContainer
## Reuse the combat belt key in menus. Physical markings such as Enter
## stay on the key, while the action beside it uses the current language.
const Art := preload("res://src/presentation/art/art_sets.gd")
const KEY := preload(Art.NORTHSTAR_V01+"/keycap.png")
const STEEL := Color("c9d6e5")
const PAPER := Color("ffdf9f")


static func keycap(mark: String, localized := false) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cap.custom_minimum_size = Vector2(34,30)
	var edge := StyleBoxTexture.new()
	edge.texture = KEY
	edge.texture_margin_left = 10
	edge.texture_margin_right = 10
	edge.texture_margin_top = 7
	edge.texture_margin_bottom = 7
	edge.content_margin_left = 10
	edge.content_margin_right = 10
	edge.content_margin_top = 1
	edge.content_margin_bottom = 2
	cap.add_theme_stylebox_override("panel",edge)
	var text := Label.new()
	text.name = "KeyFace"
	text.text = mark
	if not localized:
		text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.theme_type_variation = "DataLabel"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size",18)
	text.add_theme_color_override("font_color",PAPER)
	cap.add_child(text)
	return cap


func _init(items: Array, centered := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if centered:
		alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation",16)
	for pair in items:
		var group := HBoxContainer.new()
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_theme_constant_override("separation",7)
		add_child(group)
		for key in pair[0]:
			group.add_child(keycap(key))
		var action := Label.new()
		action.name = "Action"
		action.text = pair[1]
		action.mouse_filter = Control.MOUSE_FILTER_IGNORE
		action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		action.add_theme_font_size_override("font_size",18)
		action.add_theme_color_override("font_color",STEEL)
		group.add_child(action)
