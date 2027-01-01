extends CanvasLayer
## Embedded dialogs receive input from the outer Window, while their launch
## buttons live in a scaled SubViewport. Keep the two scales in step without
## moving exclusive keyboard focus into the world or stretching the artwork.
const Metal := preload("res://src/presentation/metal_controls.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const ID := &"modal_frame"
var _window: AcceptDialog
var _logical := Vector2i.ZERO
var _resizing := false
var _quarter := 0


# A dialog can close in the same frame that a gear, recipe or skill
# selection rebuilds its page. Check the opener when focus actually moves.
static func focus_next_frame(control: Control) -> void:
	if is_instance_valid(control):
		_focus_if_present.call_deferred(weakref(control))


static func _focus_if_present(target: WeakRef) -> void:
	var control := target.get_ref() as Control
	if control==null or control.is_queued_for_deletion() or not control.is_inside_tree():
		return
	if control.is_visible_in_tree() and (not control is BaseButton or not control.disabled):
		control.grab_focus()


static func present(dialog: AcceptDialog, logical: Vector2i) -> void:
	var frame = dialog.get_meta(ID) if dialog.has_meta(ID) else null
	if not is_instance_valid(frame):
		frame = new()
		frame.name = String(dialog.name) + "Veil"
		dialog.get_parent().add_child(frame)
		dialog.set_meta(ID, frame)
		frame.mount(dialog)
	frame.open(logical)


func mount(dialog: AcceptDialog) -> void:
	layer = 50
	hide()
	var ink := ColorRect.new()
	ink.color = Color("020814bf")
	ink.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window = dialog
	_window.theme = dialog.theme.duplicate() if dialog.theme != null else Shell.create()
	dialog.visibility_changed.connect(_sync)
	dialog.focus_exited.connect(_hold_exclusive_focus,CONNECT_DEFERRED)
	dialog.tree_exiting.connect(hide)
	get_tree().root.size_changed.connect(_recenter)
	if get_viewport() != get_tree().root:
		get_viewport().size_changed.connect(_recenter)


# Clicking the game outside an embedded popup can leave the button focused
# inside an inactive Window. Keep Escape on the exclusive child. Never
# raise the host on the desktop, or cover a second popup such as a picker.
func _hold_exclusive_focus() -> void:
	if not visible or not is_inside_tree() or not is_instance_valid(_window):
		return
	if not _window.visible or not _window.exclusive or not _window.is_embedded() or _window.has_focus():
		return
	var host := get_tree().root
	if not host.has_focus():
		return
	for popup in host.get_embedded_subwindows():
		if popup!=_window and popup.visible and popup.has_focus():
			return
	_window.grab_focus()


func open(logical: Vector2i) -> void:
	_logical = logical
	_window.min_size = Vector2i.ZERO
	var extent := _extent()
	_window.popup_centered(extent)
	_recenter()


func _sync() -> void:
	visible = _window.visible


func _extent() -> Vector2i:
	var placement := get_viewport().get_screen_transform()
	var root := get_tree().root
	var host := root.get_visible_rect().size
	var density := (root.get_screen_transform().affine_inverse() * placement).get_scale().x
	var factor := minf(density, minf((host.x-28.0)/_logical.x, (host.y-92.0)/_logical.y))
	factor = maxf(0.5, factor)
	var extent := Vector2i((Vector2(_logical)*factor).round())
	var size_code := clampi(roundi(factor*4),4,14)
	if size_code!=_quarter:
		_quarter = size_code
		Metal.caption(_window.theme, factor)
	_window.content_scale_factor = factor
	return extent


func _recenter() -> void:
	if visible and not _resizing:
		_fit.call_deferred()


func _fit() -> void:
	if not is_inside_tree() or not visible or not is_instance_valid(_window):
		return
	_resizing = true
	var host := get_tree().root.get_visible_rect().size
	_window.size = _extent()
	# Leave room for the embedded title strip above the dialog client area.
	_window.position = Vector2i(((host - Vector2(_window.size)) * 0.5).round()) + Vector2i(0,roundi(_quarter*5.25))
	_resizing = false
