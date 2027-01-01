extends RefCounted
## Use the same nine-slices and fittings for keyboard, mouse and dialogs.
## Never share mutable StyleBoxes with a control that can change its margins.
const Art := preload("res://src/presentation/art/art_sets.gd")
const Loader := preload("res://src/content/art/texture_loader.gd")
const MIDNIGHT := Color("0b1421")
const STROKE := Color("ab7a49")
const PALE := Color("ebdfc9")
const GLINT := Color("ffe3a1")
const JADE := Color("65d3c3")
static var _textures := {}


static func texture(key: String) -> Texture2D:
	if not _textures.has(key):
		var path := Art.NORTHSTAR_V01.path_join(key + ".png")
		_textures[key] = Loader.load_imported_first(path).texture
	return _textures[key]


static func action(role: String, tint := Color.WHITE) -> StyleBoxTexture:
	var skin := StyleBoxTexture.new()
	skin.texture = texture("action_" + role)
	skin.modulate_color = tint
	var cap := 22 if role == "primary" else 8
	skin.texture_margin_left = cap
	skin.texture_margin_right = cap
	skin.texture_margin_top = 8
	skin.texture_margin_bottom = 8
	skin.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	skin.content_margin_left = 16
	skin.content_margin_right = 16
	skin.content_margin_top = 12
	skin.content_margin_bottom = 12
	return skin


static func focus() -> StyleBoxTexture:
	var skin := StyleBoxTexture.new()
	skin.texture = texture("focus")
	skin.texture_margin_left = 16
	skin.texture_margin_right = 16
	skin.texture_margin_top = 7
	skin.texture_margin_bottom = 7
	skin.content_margin_left = 0
	skin.content_margin_right = 0
	skin.content_margin_top = 0
	skin.content_margin_bottom = 0
	return skin


static func _well(fill: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(width)
	return box


static func apply(theme: Theme, display: Font, reading: Font) -> void:
	var keyboard := focus()
	var resting := action("calm")
	var hover := action("hover")
	var pressed := action("down")
	for kind in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", kind, resting)
		theme.set_stylebox("hover", kind, hover)
		theme.set_stylebox("hover_pressed", kind, pressed)
		theme.set_stylebox("pressed", kind, pressed)
		theme.set_stylebox("disabled", kind, action("disabled"))
		theme.set_stylebox("focus", kind, keyboard)
		theme.set_color("font_focus_color", kind, GLINT)
		theme.set_color("font_hover_color", kind, GLINT)
		theme.set_color("font_pressed_color", kind, PALE)
	theme.set_icon("arrow", "OptionButton", texture("glyph_down"))
	theme.set_constant("arrow_margin", "OptionButton", 10)
	theme.set_icon("clear","LineEdit",texture("glyph_close"))
	theme.set_stylebox("normal", "LineEdit", action("down"))
	var typing := action("hover")
	theme.set_stylebox("focus", "LineEdit", typing)
	theme.set_color("caret_color", "LineEdit", GLINT)
	theme.set_color("selection_color", "LineEdit", Color("256777"))
	theme.set_color("font_selected_color", "LineEdit", Color.WHITE)
	for kind in ["CheckBox", "CheckButton"]:
		theme.set_font("font", kind, reading)
		theme.set_color("font_color", kind, PALE)
		theme.set_color("font_hover_color", kind, GLINT)
		theme.set_color("font_pressed_color", kind, JADE)
		theme.set_color("font_hover_pressed_color", kind, JADE)
		theme.set_icon("checked", kind, texture("glyph_checked"))
		theme.set_icon("unchecked", kind, texture("glyph_blank"))
		theme.set_icon("checked_disabled", kind, texture("glyph_checked"))
		theme.set_icon("unchecked_disabled", kind, texture("glyph_blank"))
	# Keep the same inset for every row. Only the chosen option carries a gem.
	if not _textures.has("spacer"):
		_textures.spacer = ImageTexture.create_from_image(Image.create_empty(22,22,false,Image.FORMAT_RGBA8))
	for key in ["radio_checked","radio_checked_disabled"]:
		theme.set_icon(key,"PopupMenu",texture("glyph_thumb"))
	for key in ["radio_unchecked","radio_unchecked_disabled"]:
		theme.set_icon(key,"PopupMenu",_textures.spacer)
	theme.set_constant("h_separation","PopupMenu",8)
	theme.set_stylebox("hover", "PopupMenu", hover)
	theme.set_color("font_color", "PopupMenu", PALE)
	theme.set_color("font_hover_color", "PopupMenu", GLINT)
	theme.set_color("font_disabled_color", "PopupMenu", Color("9dabbb"))
	theme.set_font_size("font_size", "PopupMenu", 20)
	theme.set_constant("v_separation", "PopupMenu", 10)
	var menu := _well(MIDNIGHT, STROKE, 1)
	menu.set_content_margin_all(8)
	theme.set_stylebox("panel", "PopupMenu", menu)
	theme.set_stylebox("panel", "PopupPanel", menu)
	theme.set_font("font", "TooltipLabel", reading)
	theme.set_color("font_color", "TooltipLabel", PALE)
	var note := _well(Color("091221fa"),Color("c49b60"),0)
	note.border_width_left = 3
	note.shadow_color = Color("000000bd")
	note.shadow_size = 4
	note.set_content_margin_all(8)
	note.content_margin_left = 14
	note.content_margin_right = 12
	theme.set_stylebox("panel","TooltipPanel",note)
	_window(theme, display)
	apply_tracks(theme)


static func _window(theme: Theme, display: Font) -> void:
	for type in ["Window","AcceptDialog","ConfirmationDialog"]:
		theme.set_font("title_font",type,display)
	theme.set_color("title_color", "Window", GLINT)
	caption(theme, 1.0)
	var body := _well(MIDNIGHT, Color("664b30"))
	body.content_margin_left = 16
	body.content_margin_right = 16
	body.content_margin_top = 12
	body.content_margin_bottom = 12
	theme.set_stylebox("panel", "AcceptDialog", body)
	theme.set_constant("buttons_separation", "AcceptDialog", 12)


## The embedded caption is drawn in host pixels. Quantize just the two small
## fittings so continuous resizing doesn't retain a texture for every width.
static func _fitting(key: String, multiple: int) -> Texture2D:
	if multiple == 4:
		return texture(key)
	var lookup := key + "@" + str(multiple)
	if not _textures.has(lookup):
		var image := texture(key).get_image()
		image.resize(roundi(image.get_width()*multiple/4.0),roundi(image.get_height()*multiple/4.0),Image.INTERPOLATE_NEAREST)
		_textures[lookup] = ImageTexture.create_from_image(image)
	return _textures[lookup]


static func caption(theme: Theme, density: float) -> void:
	var multiple := clampi(roundi(density*4.0),4,14)
	var factor := multiple / 4.0
	var frame := StyleBoxTexture.new()
	frame.texture = _fitting("window_steel",multiple)
	frame.texture_margin_left = roundf(64*factor)
	frame.texture_margin_right = frame.texture_margin_left
	frame.texture_margin_top = roundf(44*factor)
	frame.texture_margin_bottom = roundf(18*factor)
	frame.expand_margin_top = roundf(43*factor)
	frame.expand_margin_bottom = roundf(4*factor)
	frame.expand_margin_left = frame.expand_margin_bottom
	frame.expand_margin_right = frame.expand_margin_bottom
	frame.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	theme.set_stylebox("embedded_border", "Window", frame)
	theme.set_stylebox("embedded_unfocused_border", "Window", frame)
	for type in ["Window","AcceptDialog","ConfirmationDialog"]:
		theme.set_font_size("title_font_size",type,roundi(21*factor))
	theme.set_constant("title_height", "Window", roundi(43*factor))
	theme.set_constant("close_h_offset", "Window", roundi(30*factor))
	theme.set_constant("close_v_offset", "Window", roundi(32*factor))
	var glyph := _fitting("glyph_close",multiple)
	theme.set_icon("close", "Window", glyph)
	theme.set_icon("close_pressed", "Window", glyph)


static func apply_tracks(theme: Theme) -> void:
	var track := _well(Color("030d16"), Color("304254"))
	track.set_content_margin_all(4)
	var fill := _well(Color("257e7f"), Color("5bbfb4"))
	fill.set_content_margin_all(4)
	var lit := _well(Color("4baaa4"), GLINT)
	lit.set_content_margin_all(4)
	for axis in ["HSlider", "VSlider"]:
		theme.set_stylebox("slider", axis, track)
		theme.set_stylebox("grabber_area", axis, fill)
		theme.set_stylebox("grabber_area_highlight", axis, lit)
		theme.set_icon("grabber", axis, texture("glyph_thumb"))
		theme.set_icon("grabber_highlight", axis, texture("glyph_thumb"))
		theme.set_icon("grabber_disabled", axis, texture("glyph_blank"))
	var grip := _well(Color("987041"), Color("d4a35f"))
	grip.set_content_margin_all(5)
	var bright := _well(Color("d4a35f"), GLINT)
	bright.set_content_margin_all(5)
	for axis in ["HScrollBar", "VScrollBar"]:
		theme.set_stylebox("scroll", axis, track)
		theme.set_stylebox("scroll_focus", axis, track)
		theme.set_stylebox("grabber", axis, grip)
		theme.set_stylebox("grabber_highlight", axis, bright)
		theme.set_stylebox("grabber_pressed", axis, bright)
