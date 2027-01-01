extends ConfirmationDialog
## The destructive choice is deliberately secondary. The portrait and
## level identify what the player is about to replace.
const Modal := preload("res://src/presentation/modal_frame.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Art := preload("res://src/presentation/art/art_sets.gd")
const PORTRAIT := preload(Art.NORTHSTAR_V01+"/voices/ranger.png")
const CONTENT := Vector2i(632,278)
var _identity: Label


func _ready() -> void:
	name = "ReplaceJourney"
	title = "Start a new journey?"
	ok_button_text = "Replace save"
	cancel_button_text = "Keep my journey"
	var panel := Frame.new(Frame.Kind.REPORT, Vector4(20,16,22,16))
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",22)
	panel.add_child(row)
	var face := TextureRect.new()
	face.name = "SavePortrait"
	face.texture = PORTRAIT
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(116,145)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(face)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation",10)
	row.add_child(stack)
	_identity = Label.new()
	_identity.name = "SavedRanger"
	_identity.theme_type_variation = "DisplayLabel"
	_identity.add_theme_color_override("font_color",Color("ffdc95"))
	_identity.add_theme_font_size_override("font_size",26)
	stack.add_child(_identity)
	var loss := Label.new()
	loss.name = "ReplacementCost"
	loss.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loss.text = "Starting over replaces your saved Ranger, gear and story progress."
	loss.add_theme_font_size_override("font_size",21)
	loss.add_theme_color_override("font_color",Color("fff1d9"))
	stack.add_child(loss)
	var stay := get_cancel_button()
	var start := get_ok_button()
	stay.name = "KeepJourney"
	start.name = "ReplaceSave"
	for button: Button in [start,stay]:
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.custom_minimum_size = Vector2(236,50)
	Shell.apply_primary_button(stay)
	start.add_theme_color_override("font_color",Color("ffb799"))
	start.add_theme_color_override("font_hover_color",Color("ffe0cc"))
	start.add_theme_stylebox_override("hover",Shell.primary_button_style(Color("e38a79")))
	start.add_theme_stylebox_override("pressed",Shell.primary_button_style(Color("ad5948")))


func open_for(identity: String) -> void:
	_identity.text = identity
	Modal.present(self,CONTENT)
	get_cancel_button().grab_focus()
