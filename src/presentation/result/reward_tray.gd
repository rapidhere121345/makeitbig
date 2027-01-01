extends HBoxContainer
## Browse the original receipt in place. A short window keeps the keys within
## reach even when an expedition yields many more items than fit in the lane.

const Gear := preload("res://src/presentation/side_gear.gd")
const Grid := preload("res://src/presentation/equipment_backpack_grid.gd")
const Traits := preload("res://src/presentation/facility/item_detail.gd")
const WINDOW := 6

signal chosen(index: int)

class Pick extends Button:
	var source_index := -1
	var subject: Texture2D
	var traits: Dictionary
	var selected := false
	var caption := ""

	func _init() -> void:
		custom_minimum_size = Vector2(56,56)
		texture_filter = TEXTURE_FILTER_NEAREST
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		for state in ["normal","hover","pressed","focus"]:
			add_theme_stylebox_override(state,empty)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var hot := is_hovered() or has_focus()
		var area := Rect2(Vector2.ZERO,size)
		Grid.ItemSocket.draw_well(self,area,selected,hot,false)
		if subject:
			draw_texture_rect(subject,area.grow(-6),false,Color.WHITE if hot or selected else Color("c0c9de"))
		else:
			draw_string(get_theme_default_font(),Vector2(0,36),str(source_index+1),HORIZONTAL_ALIGNMENT_CENTER,size.x,20)
		Grid.ItemSocket.draw_rim(self,area,selected,hot,false)
		Grid.ItemSocket.draw_marks(self,traits,minf(size.x,size.y))
		if traits.get("rune",false):
			Grid.ItemSocket.draw_rune(self,Vector2(size.x-11,10))
		if traits.get("law",false):
			Grid.ItemSocket.draw_law(self,Vector2(size.x-11,10))
		if selected:
			draw_rect(Rect2(9,size.y-5,size.x-18,3),Color("7bf3d8"))
		if has_focus():
			draw_rect(area.grow(-1),Color("ffdc8c"),false,2)

var _entries: Array
var _traits: Array[Dictionary] = []
var _titles: Array[String] = []


func _init() -> void:
	name = "RewardTray"
	add_theme_constant_override("separation",6)


func prepare(entries: Array, model, families: Dictionary) -> void:
	_entries = entries
	_titles.clear()
	_traits.clear()
	for item in entries:
		_titles.append(model.display_name(item))
		_traits.append(Traits.item_traits(item,families))
	while get_child_count() < mini(WINDOW,entries.size()):
		var pick := Pick.new()
		pick.name = "ReceiptPick%d" % get_child_count()
		pick.pressed.connect(_choose.bind(pick))
		pick.gui_input.connect(_navigate.bind(pick))
		add_child(pick)


func show_index(index: int, focus := false) -> void:
	var first := clampi(index-WINDOW/2,0,maxi(0,_entries.size()-WINDOW))
	for i in get_child_count():
		var pick := get_child(i) as Pick
		var n := i+first
		pick.visible = n<_entries.size()
		if not pick.visible:
			pick.source_index = -1
			continue
		pick.source_index = n
		pick.subject = Gear.icon(String(_entries[n].get("base_item_id","")))
		pick.traits = _traits[n]
		pick.caption = _titles[n]
		pick.selected = n==index
		pick.queue_redraw()
		if pick.selected and focus and is_visible_in_tree():
			pick.grab_focus()
	refresh_names()


func refresh_names() -> void:
	for node in get_children():
		var pick := node as Pick
		if pick.visible:
			pick.tooltip_text = "%d / %d   ·   %s" % [pick.source_index+1,_entries.size(),tr(pick.caption)]
			pick.accessibility_name = pick.tooltip_text


func _navigate(event: InputEvent, pick: Pick) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var step := int(event.is_action("ui_right")) - int(event.is_action("ui_left"))
	if step == 0:
		return
	var other := pick.source_index + step
	if other >= 0 and other < _entries.size():
		pick.accept_event()
		chosen.emit(other)


func _choose(pick: Pick) -> void:
	# A receipt reuses its buttons. Ignore releases from the previous page.
	if pick.visible and pick.source_index>=0 and pick.source_index<_entries.size():
		chosen.emit(pick.source_index)
