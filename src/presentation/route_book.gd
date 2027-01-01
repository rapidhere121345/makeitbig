extends Control
const Shell := preload("res://src/presentation/shell_theme.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Art := preload("res://src/presentation/side_art.gd")
const GOLD := Color("f4cd8b")
const JADE := Color("82ead5")
var _page: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Shell.create()
	Shell.add_backdrop(self, "contract_screen")
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Text can measure a character per line before a rebuilt page has a width.
	# Refit to the stage once the containers know the actual line count.
	margin.resized.connect(_fit_page.bind(margin),CONNECT_DEFERRED)
	margin.minimum_size_changed.connect(_fit_page.bind(margin),CONNECT_DEFERRED)
	for edge in ["left","right","bottom","top"]:
		margin.add_theme_constant_override("margin_" + edge, 32 if edge in ["left","right"] else 20)
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 14)
	margin.add_child(_page)

func _fit_page(margin: MarginContainer) -> void:
	if not is_inside_tree() or not is_instance_valid(margin):
		return
	var fit := size.max(margin.get_combined_minimum_size())
	if margin.size!=fit:
		margin.size = fit


func _column(parent: Control, ratio: float, warm: bool) -> VBoxContainer:
	var panel := Frame.folio(warm)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	return col

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	return row

func _line(parent: Control, value: String, pixels: int, ink := Shell.BONE) -> Label:
	var line := Label.new()
	line.text = value
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if parent is VBoxContainer else TextServer.AUTOWRAP_OFF
	line.add_theme_font_size_override("font_size", pixels)
	line.add_theme_color_override("font_color", ink)
	line.size_flags_horizontal = SIZE_EXPAND_FILL
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(line)
	return line

func _button(parent: Control, key: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = tr(key)
	button.custom_minimum_size = Vector2(96, 44)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
