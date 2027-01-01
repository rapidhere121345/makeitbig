extends RefCounted
## Shared type hierarchy for the sequence, forecasts and results.
const Trial := preload("res://src/systems/spire_sequence.gd")
const Notation := preload("notation.gd")
const Parts := preload("res://src/presentation/art/spire_parts.gd")
const Path := preload("res://src/systems/spire_path.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const GOLD := Color("ffdc95")
const PALE := Color("fff4d9")
const DIM := Color("c1d2e1")
const JADE := Color("86f1ce")
const AMBER := Color("ffad82")
const INK := Color("0c1627")


## Name the operation in both columns. A Crown on a direct shot or a
## return path that never receives a value must not change the title.
static func sequence_name(kit: Array) -> String:
	if not Trial.linked(kit):
		return "Broken link"
	if kit[2]=="release":
		return "Single power" if kit[1]=="ink" else "Fixed at 27"
	var loop: bool = kit[3]=="crown"
	if kit[1]=="ink":
		return "Power tower" if loop else "Two powers"
	if kit[2]=="echo":
		return "Echo loop" if loop else "27 up-arrows"
	if not loop:
		return "One fold"
	if kit[4]=="height":
		return "Steady folds"
	return "3-fold loop" if kit[4]=="order" else "4-fold loop"


static func test_reading(view: Control, trial: Dictionary) -> String:
	if trial.broken:
		return view.tr("Test  ·  Broken link")
	if not trial.won:
		return view.tr("Test  ·  Below goal after %d casts")%trial.casts
	return view.tr("Test  ·  Goal in 1 cast") if trial.casts==1 else view.tr("Test  ·  Goal in %d casts")%trial.casts


static func row(parent: Control, gap := 10) -> HBoxContainer:
	var band := HBoxContainer.new()
	band.add_theme_constant_override("separation",gap)
	band.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(band)
	return band


static func col(parent: Control, gap := 4) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(box)
	return box


static func rule(parent: Control, bright := false) -> void:
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = Color("b0834f") if bright else Color("47536a91")
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


static func gap(parent: Control) -> void:
	var blank := Control.new()
	blank.size_flags_vertical = Control.SIZE_EXPAND_FILL
	blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(blank)


static func label(parent: Control, value: String, px := 18, ink := PALE, wrap := false) -> Label:
	var line := Label.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.text = value
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if px>=26:
		line.theme_type_variation = "DisplayLabel"
	if wrap:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size",px)
	line.add_theme_color_override("font_color",ink)
	line.add_theme_constant_override("line_spacing",1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(line)
	return line


static func compact(button: Button, pixels := 18, height := 40) -> void:
	var kind := "OptionButton" if button is OptionButton else "Button"
	button.custom_minimum_size.y = height
	button.add_theme_font_size_override("font_size",pixels)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		var skin := button.get_theme_stylebox(state,kind).duplicate() as StyleBox
		skin.content_margin_top = 2
		skin.content_margin_bottom = 2
		button.add_theme_stylebox_override(state,skin)


static func action(parent: Control, id: String, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.pressed.connect(callback)
	parent.add_child(button)
	compact(button)
	return button


static func term(parent: Control, id: String, number: String, ink: Color, px := 23,
		mask := "%s", alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Notation:
	var face := Notation.new()
	face.name = id
	face.align = alignment
	face.display(number,ink,px,mask)
	face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	face.custom_minimum_size.y = ceilf(px*1.41)
	parent.add_child(face)
	return face


static func emblem(parent: Control, key: String, pixels: int) -> TextureRect:
	var sprite := Parts.image(key,pixels)
	sprite.mouse_filter = Control.MOUSE_FILTER_PASS
	sprite.tooltip_text = parent.tr(Path.NAMES[key][0])+"\n"+parent.tr(Path.NAMES[key][1])
	parent.add_child(sprite)
	return sprite


static func stripe(parent: Control, hue: Color, inset := 10) -> VBoxContainer:
	var rail := PanelContainer.new()
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(INK.lerp(hue,.07),.8)
	glass.border_width_left = 3
	glass.border_color = Color(hue,.89)
	glass.content_margin_left = inset+3
	glass.content_margin_right = inset
	glass.content_margin_top = 6
	glass.content_margin_bottom = 6
	rail.add_theme_stylebox_override("panel",glass)
	parent.add_child(rail)
	return col(rail)
