extends Control
## Last look at the actual departure. A player can still change either
## choice without returning to town or losing the selected contract.
const Dispatch := preload("res://src/presentation/contract/dispatch_art.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const SET := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01
const VIEW := preload(SET + "/wayfarer.png")
var leave := Button.new()
var review := Button.new()


func _init() -> void:
	name = "ContractAcceptanceTransition"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 100
	modulate.a = 0.0
	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.color = Color("020811d7")
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(veil)


func present(contract: String, mode: String, scope: String) -> void:
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(center)
	var card := Frame.folio()
	card.name = "AcceptanceCard"
	card.custom_minimum_size.x = 686
	card.pivot_offset = Vector2(343,211)
	card.scale = Vector2(0.96,0.96)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.name = "Content"
	column.add_theme_constant_override("separation",11)
	card.add_child(column)
	var art := TextureRect.new()
	art.name = "DepartureScene"
	art.texture = VIEW
	art.custom_minimum_size.y = 218
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(art)
	var title := Label.new()
	title.text = contract
	title.name = "DepartureContract"
	title.theme_type_variation = "DisplayLabel"
	title.add_theme_font_size_override("font_size",28)
	title.add_theme_color_override("font_color",Shell.BONE)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var meta := HBoxContainer.new()
	meta.name = "DepartureTerms"
	meta.alignment = BoxContainer.ALIGNMENT_CENTER
	meta.add_theme_constant_override("separation",10)
	column.add_child(meta)
	var mark := TextureRect.new()
	mark.texture = Dispatch.stamp(Dispatch.COMBAT if mode=="Manual" else Dispatch.PROXY)
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	meta.add_child(mark)
	var path := Label.new()
	path.name = "DepartureMode"
	path.text = mode
	path.add_theme_color_override("font_color",Color("ffd88e"))
	path.add_theme_font_size_override("font_size",20)
	meta.add_child(path)
	var note := Label.new()
	note.text = scope
	note.name = "DepartureScope"
	note.add_theme_font_size_override("font_size",18)
	note.add_theme_color_override("font_color",Shell.NEUTRAL)
	meta.add_child(note)
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.custom_minimum_size = Vector2(4,2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.color = Shell.COPPER_DULL
	column.add_child(rule)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation",18)
	column.add_child(actions)
	review.name = "ReviewDepartureButton"
	review.text = "Back to board · Esc"
	leave.name = "ConfirmDepartureButton"
	leave.text = "Depart · Enter"
	Shell.apply_primary_button(leave)
	for button in [review,leave]:
		button.custom_minimum_size = Vector2(242,56)
		button.focus_mode = Control.FOCUS_ALL
		actions.add_child(button)
	for pair in [[review,leave],[leave,review]]:
		var link: NodePath = pair[0].get_path_to(pair[1])
		pair[0].focus_next = link
		pair[0].focus_previous = link
		pair[0].focus_neighbor_left = link
		pair[0].focus_neighbor_right = link
