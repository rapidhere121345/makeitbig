class_name EquipmentBackpackGrid
extends VBoxContainer
## Fixed-height, paged equipment picker. Every inventory item owns one icon cell;
## the caller owns the single shared detail surface and gameplay actions.

signal item_inspected(instance_id: String)
signal item_activated(instance_id: String)
signal comparison_changed(pin: String, cue: String)
signal page_changed(page_index: int, page_count: int)

const Shell = preload("res://src/presentation/shell_theme.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")

const CELL_SIZE := Vector2(76, 76)
const CELL_GAP := 6
const PAGER_HEIGHT := 34.0
const CANDLE := Color("ffdc9e")


## A live comparison beside the icon replaces the floating item tooltip.
## Keep the full description on the button for assistive technologies.
class CompareButton extends Button:
	func _get_tooltip(_point: Vector2) -> String:
		return ""


## The engraved mount behind every piece of gear on the bench and at the forge.
## It paints only: focus, clicks and tooltips stay with the control that owns it.
##
## traits describe what separates two items of the same base:
## {"affixes": [{"tier": int, "parameter": String, "color": Color}], "rune": bool, "law": bool}
class ItemSocket extends Control:
	const Seals := preload("res://src/presentation/art/pair_seals.gd")
	const GOLD := Color("efb968")
	const GLINT := Color("ffe3a1")
	const Art := preload("res://src/presentation/art/art_sets.gd")
	const STAMPS := preload(Art.NORTHSTAR_V01+"/affix_marks.png")
	const WELLS := preload(Art.NORTHSTAR_V01+"/socket_wells.png")
	const MARKS := ["p","T","v","d","turn","damage","critical_chance","max_health"]
	const MAX_MARKS := 4

	var traits: Dictionary = {}
	var vacant := false
	var pinned := false:
		set(value):
			pinned = value
			_repaint()
	var lit := false:
		set(value):
			lit = value
			_repaint()
	var hovered := false:
		set(value):
			hovered = value
			_repaint()

	func _init(item_traits: Dictionary = {}, is_vacant := false) -> void:
		name = "ItemSocket"
		traits = item_traits
		vacant = is_vacant
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rim(self, Rect2(Vector2.ZERO, size), lit, hovered, vacant)
		draw_marks(self, traits, minf(size.x, size.y))
		if lit and pinned:
			# Pin lives below the corner marks, above a possible Worn badge.
			var p := Vector2(size.x-14, size.y-31)
			draw_rect(Rect2(p-Vector2(8,8),Vector2(16,16)),Color("0c1421"))
			draw_rect(Rect2(p-Vector2(3,5),Vector2(6,6)),GOLD)
			draw_rect(Rect2(p-Vector2(5,1),Vector2(10,2)),GOLD)
			draw_rect(Rect2(p,Vector2(1,6)),GLINT)
		var seat := Vector2(size.x - 12, 12)
		if bool(traits.get("rune", false)):
			draw_rune(self, seat)
			seat.y += 14
		if bool(traits.get("law", false)):
			draw_law(self, seat)

	# The well sits under the icon, so the host paints it and has to follow.
	func _repaint() -> void:
		queue_redraw()
		var host := get_parent() as Control
		if host != null:
			host.queue_redraw()

	static func draw_well(canvas: Control, area: Rect2, selected: bool, hot: bool, empty: bool) -> void:
		var column := 1 if empty or (hot and not selected) else 0
		var row := 1 if empty or selected else 0
		var crop := Rect2(Vector2(column,row)*76.0, Vector2(76,76))
		canvas.draw_texture_rect_region(WELLS, area, crop)


	static func draw_rim(canvas: Control, area: Rect2, selected: bool, hot: bool, empty: bool) -> void:
		if empty or (not selected and not hot): return
		var arm := 16 if selected else 11
		var tone := GLINT if selected else GOLD
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			var dir := Vector2.ONE - 2*corner
			var p := area.position + corner * area.size
			var a := Vector2(dir.x,0)
			var b := Vector2(0,dir.y)
			var cut := PackedVector2Array([p+a*arm+b,p+a*7+b,p+a+b*7,p+a+b*arm])
			canvas.draw_polyline(cut, tone, 2.0)
			if selected:
				canvas.draw_rect(Rect2(p+dir*5.0-Vector2.ONE,Vector2(2,2)),GLINT)


	static func draw_marks(canvas: Control, item_traits: Dictionary, extent: float) -> void:
		var rolls: Array = item_traits.get("affixes", [])
		if rolls.is_empty(): return
		# Leave room for the two unique effects, the pin and the Worn tag.
		var count := mini(MAX_MARKS, rolls.size())
		var cell := minf(16.0,floorf((extent - 8.0)/count))
		if cell < 12.0:
			draw_traits(canvas, Vector2(5,5), item_traits,3,5)
			return
		var regions: Array[Rect2] = []
		for i in count:
			var region := mark_region(rolls[i])
			if not region.has_area():
				draw_traits(canvas, Vector2(5,5), item_traits,3,5)
				return
			regions.append(region)
		for i in count:
			canvas.draw_texture_rect_region(STAMPS,Rect2(4,4+i*cell,cell,cell),regions[i])


	static func mark_region(affix: Dictionary) -> Rect2:
		var index := MARKS.find(String(affix.get("parameter", "")))
		var tier := int(affix.get("tier", 0))
		if index < 0 or tier < 1 or tier > MAX_MARKS:
			return Rect2()
		return Rect2(Vector2(index, tier-1)*16, Vector2(16,16))


	## One row per affix, one pip per tier. The colour names the affix family, so
	## two items with equal tiers still read as different rolls.
	static func draw_traits(canvas: Control, origin: Vector2, item_traits: Dictionary, pip: float, step: float) -> void:
		var row := 0
		for affix: Dictionary in item_traits.get("affixes", []):
			if row >= MAX_MARKS:
				return
			var tier := clampi(int(affix.tier), 0, MAX_MARKS)
			var at := origin + Vector2(0, row * step)
			canvas.draw_rect(Rect2(at - Vector2.ONE, Vector2(maxi(tier, 1) * step - (step - pip) + 2, pip + 2)), Color("05080be6"))
			for index in tier:
				canvas.draw_rect(Rect2(at + Vector2(index * step, 0), Vector2(pip, pip)), affix.color)
			row += 1

	static func draw_rune(canvas: Control, center: Vector2) -> void:
		Seals.mark(canvas,center,false)

	static func draw_law(canvas: Control, center: Vector2) -> void:
		Seals.mark(canvas,center,true)


## A standalone mount for one icon, used outside the bag. `icon` may be null.
static func mounted(icon: Control, extent: float, traits: Dictionary = {}, vacant := false, lit := false) -> PanelContainer:
	var seat := PanelContainer.new()
	seat.custom_minimum_size = Vector2(extent, extent)
	seat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if icon != null:
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seat.add_child(center)
		center.add_child(icon)
	var socket := _add_socket(seat, traits, vacant)
	socket.lit = lit
	return seat


## Repeat the marks at reading size beside the full title. The two words
## describe only the first two affixes. Slots three and four still matter.
static func named_legend(traits: Dictionary) -> Control:
	var regions: Array[Rect2] = []
	for affix: Dictionary in traits.get("affixes", []):
		var region := ItemSocket.mark_region(affix)
		if not region.has_area():
			return trait_legend(traits)
		regions.append(region)
		if regions.size()==ItemSocket.MAX_MARKS:
			break
	var legend := Control.new()
	legend.name = "ItemTraitMarks"
	legend.mouse_filter = Control.MOUSE_FILTER_PASS
	legend.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gems := int(bool(traits.get("rune", false))) + int(bool(traits.get("law", false)))
	legend.custom_minimum_size = Vector2(regions.size() * 21 + gems * 16, 28)
	legend.visible = legend.custom_minimum_size.x > 0
	legend.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	legend.draw.connect(func() -> void:
		for i in regions.size():
			legend.draw_texture_rect_region(ItemSocket.STAMPS, Rect2(i*21,4,20,20), regions[i])
		var at := Vector2(regions.size()*21+8,14)
		if bool(traits.get("rune", false)):
			ItemSocket.draw_rune(legend,at)
			at.x += 16
		if bool(traits.get("law", false)):
			ItemSocket.draw_law(legend,at))
	return legend


## The same affix, rune and law marks at reading size, beside an item's name.
static func trait_legend(traits: Dictionary) -> Control:
	var legend := Control.new()
	legend.name = "ItemTraitMarks"
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var affixes: Array = traits.get("affixes", [])
	var width := 0.0
	for affix: Dictionary in affixes:
		width = maxf(width, clampi(int(affix.tier), 1, ItemSocket.MAX_MARKS) * 7.0)
	var gems := int(bool(traits.get("rune", false))) + int(bool(traits.get("law", false)))
	legend.custom_minimum_size = Vector2(width + gems * 16.0, 28)
	legend.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	legend.visible = legend.custom_minimum_size.x > 0
	legend.draw.connect(func() -> void:
		var height := mini(affixes.size(), ItemSocket.MAX_MARKS) * 7.0 - 2.0
		ItemSocket.draw_traits(legend, Vector2(0, roundf((legend.size.y - height) * 0.5)), traits, 5, 7)
		var at := Vector2(width + 8, legend.size.y * 0.5)
		if bool(traits.get("rune", false)):
			ItemSocket.draw_rune(legend, at)
			at.x += 16
		if bool(traits.get("law", false)):
			ItemSocket.draw_law(legend, at))
	return legend


static func _add_socket(seat: PanelContainer, traits: Dictionary, vacant: bool) -> ItemSocket:
	var socket := ItemSocket.new(traits, vacant)
	seat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	seat.add_child(socket)
	seat.draw.connect(func() -> void:
		ItemSocket.draw_well(seat, Rect2(Vector2.ZERO, seat.size), socket.lit, socket.hovered, socket.vacant))
	return socket

## Comparisons can stay pinned while the pointer crosses other occupied
## cells on the way to an action. Arrow navigation always inspects its cell.
var pin_on_click := false
var _pinned_id := ""
var _selected_id := ""
var _cells: Dictionary = {}
var _sockets: Dictionary = {}
var _hovered_id := ""
var _focused_id := ""
var _entries: Array = []
var _columns := 4
var _rows := 2
var _node_prefix := "Backpack"
var _page_index := 0
var _grid: GridContainer
var _viewport: Control
var _pager: HBoxContainer
var _previous_button: Button
var _page_label: Label
var _next_button: Button


func configure(entries: Array, selected_id: String, columns: int = 4, node_prefix: String = "Backpack", rows: int = 2) -> void:
	_selected_id = selected_id
	_entries = entries.duplicate(true)
	_columns = maxi(1, columns)
	_rows = maxi(1, rows)
	_node_prefix = node_prefix
	name = "EquipmentBackpack"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)

	_viewport = Control.new()
	_viewport.name = "EquipmentBackpackViewport"
	_viewport.custom_minimum_size = Vector2(0, float(_rows) * CELL_SIZE.y + float(_rows - 1) * CELL_GAP)
	_viewport.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport.clip_contents = true
	_viewport.mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport.gui_input.connect(_on_viewport_input)
	_viewport.resized.connect(_layout_grid)
	_viewport.draw.connect(_draw_vacant_sockets)
	add_child(_viewport)

	_grid = GridContainer.new()
	_grid.name = "EquipmentBackpackCells"
	_grid.columns = _columns
	_grid.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", CELL_GAP)
	_grid.add_theme_constant_override("v_separation", CELL_GAP)
	_viewport.add_child(_grid)

	_pager = HBoxContainer.new()
	_pager.name = "EquipmentBackpackPager"
	_pager.custom_minimum_size.y = PAGER_HEIGHT
	_pager.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pager.add_theme_constant_override("separation", 6)
	add_child(_pager)
	_previous_button = Button.new()
	_previous_button.name = "BackpackPreviousPage"
	_previous_button.text = "<" if _columns == 2 else "Prev"
	_previous_button.tooltip_text = "Previous Page"
	_previous_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	_previous_button.custom_minimum_size.x = 32.0 if _columns == 2 else 72.0
	_previous_button.focus_mode = Control.FOCUS_ALL
	_previous_button.pressed.connect(_change_page.bind(-1))
	_pager.add_child(_previous_button)
	_page_label = Label.new()
	_page_label.name = "BackpackPageLabel"
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page_label.add_theme_font_size_override("font_size", 18)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pager.add_child(_page_label)
	_next_button = Button.new()
	_next_button.name = "BackpackNextPage"
	_next_button.text = ">" if _columns == 2 else "Next"
	_next_button.tooltip_text = "Next Page"
	_next_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	_next_button.custom_minimum_size.x = 32.0 if _columns == 2 else 72.0
	_next_button.focus_mode = Control.FOCUS_ALL
	_next_button.pressed.connect(_change_page.bind(1))
	_pager.add_child(_next_button)
	for button: Button in [_previous_button, _next_button]:
		_apply_pager_style(button)

	var selected_index := _entry_index(_selected_id)
	if selected_index >= 0:
		_page_index = selected_index / _page_capacity()
	_render_page()
	call_deferred("_layout_grid")


func select_item(instance_id: String) -> void:
	_selected_id = instance_id
	for raw_id in _sockets:
		var socket: ItemSocket = _sockets[raw_id]
		socket.lit = String(raw_id) == _selected_id
		socket.pinned = _pinned_id == raw_id


func show_item(instance_id: String) -> void:
	var index := _entry_index(instance_id)
	if index < 0:
		return
	var target_page := index / _page_capacity()
	if target_page != _page_index:
		_page_index = target_page
		_render_page()
	select_item(instance_id)


func get_cell(instance_id: String) -> PanelContainer:
	return _cells.get(instance_id, null) as PanelContainer


func inspected_item_id() -> String:
	return _focused_id if not _focused_id.is_empty() else _hovered_id


func page_index() -> int:
	return _page_index


func page_count() -> int:
	return maxi(1, ceili(float(_entries.size()) / float(_page_capacity())))


func set_page(index: int) -> void:
	var target := clampi(index, 0, page_count() - 1)
	if target == _page_index:
		return
	var pager := _next_button if target > _page_index else _previous_button
	var from_pager := pager.has_focus()
	_page_index = target
	_render_page()
	if from_pager and pager.disabled:
		var first := _grid.find_child("BackpackItem_*", true, false) as Button
		if first != null:
			first.grab_focus()


func visible_instance_ids() -> Array[String]:
	var ids: Array[String] = []
	for id in _cells:
		ids.append(String(id))
	return ids


func _page_capacity() -> int:
	return _columns * _rows


func _entry_index(instance_id: String) -> int:
	for index in _entries.size():
		var entry: Variant = _entries[index]
		if entry is Dictionary and String((entry as Dictionary).get("instance_id", "")) == instance_id:
			return index
	return -1


func _render_page() -> void:
	if _grid == null:
		return
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.free()
	_cells.clear()
	_sockets.clear()
	_hovered_id = ""
	_focused_id = ""
	_pinned_id = ""
	_update_cue()
	_page_index = clampi(_page_index, 0, page_count() - 1)
	var first := _page_index * _page_capacity()
	var last := mini(_entries.size(), first + _page_capacity())
	for index in range(first, last):
		var raw_entry: Variant = _entries[index]
		if raw_entry is Dictionary:
			_add_entry(_grid, raw_entry as Dictionary, _node_prefix)
	UiKit.set_action_disabled(_previous_button, _page_index <= 0)
	UiKit.set_action_disabled(_next_button, _page_index >= page_count() - 1)
	_page_label.text = "%d / %d" % [_page_index + 1, page_count()]
	_pager.visible = page_count() > 1
	_viewport.queue_redraw()
	page_changed.emit(_page_index, page_count())
	call_deferred("_layout_grid")


func _layout_grid() -> void:
	if _grid == null or _viewport == null:
		return
	_grid.position = Vector2.ZERO
	_grid.size = _viewport.size


func _change_page(offset: int) -> void:
	set_page(_page_index + offset)


func _on_viewport_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not (event as InputEventMouseButton).pressed:
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_change_page(-1)
		accept_event()
	elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_change_page(1)
		accept_event()


func _add_entry(grid: GridContainer, entry: Dictionary, node_prefix: String) -> void:
	var instance_id := String(entry.get("instance_id", "")).strip_edges()
	if instance_id.is_empty():
		return
	var token := _stable_token(instance_id)
	var cell := PanelContainer.new()
	cell.name = "BackpackCell_%s" % token
	cell.custom_minimum_size = CELL_SIZE
	cell.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	grid.add_child(cell)
	_cells[instance_id] = cell

	var icon_value: Variant = entry.get("icon", null)
	if icon_value is Texture2D:
		var icon_center := CenterContainer.new()
		icon_center.name = "BackpackIconCenter_%s" % token
		icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon_center)
		var icon := TextureRect.new()
		icon.name = String(entry.get("icon_node_name", "%sIcon_%s" % [node_prefix, token]))
		icon.texture = icon_value as Texture2D
		icon.custom_minimum_size = Vector2(64, 64)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_meta("canonical_id", String(entry.get("canonical_id", "")))
		icon_center.add_child(icon)

	var socket := _add_socket(cell, UiKit.as_dictionary(entry.get("traits", {})), false)
	socket.lit = instance_id == _selected_id
	_sockets[instance_id] = socket

	var status := String(entry.get("status_label", ""))
	if not status.is_empty():
		var overlay := Control.new()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(overlay)
		var badge := PanelContainer.new()
		badge.name = "BackpackStatus_%s" % token
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		var tall_stack: bool = socket.traits.get("affixes", []).size() >= 3
		badge.offset_left = 20 if tall_stack else 3
		badge.offset_right = -2 if tall_stack else -3
		badge.offset_top = -20
		badge.offset_bottom = -3
		# A taller fallback face has to grow into the tile, never out of it.
		badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var background := StyleBoxFlat.new()
		background.bg_color = Color("0a0f14d1")
		badge.add_theme_stylebox_override("panel", background)
		overlay.add_child(badge)
		var label := Label.new()
		label.text = String({"Equipped": "Worn", "This Run": "New"}.get(status, status))
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", CANDLE if status == "Equipped" else Shell.PROXY if status == "This Run" else Shell.BONE)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(label)

	var button := CompareButton.new() if pin_on_click else Button.new()
	button.name = "BackpackItem_%s" % token
	button.flat = true
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_stylebox_override("focus", UiKit.flat_style(Color.TRANSPARENT, CANDLE, 2))
	button.tooltip_text = String(entry.get("tooltip", entry.get("display_name", "Equipment")))
	if not status.is_empty():
		button.tooltip_text += "\n" + status
	button.accessibility_name = tr(button.tooltip_text)
	button.mouse_entered.connect(_hover_entered.bind(instance_id))
	button.mouse_exited.connect(_hover_exited.bind(instance_id))
	button.focus_entered.connect(_focus_entered.bind(instance_id))
	button.focus_exited.connect(_focus_exited.bind(instance_id))
	button.pressed.connect(_activate.bind(instance_id))
	cell.add_child(button)


func _inspect(instance_id: String) -> void:
	select_item(instance_id)
	item_inspected.emit(instance_id)


func _hover_entered(instance_id: String) -> void:
	_hovered_id = instance_id
	_set_hovered(instance_id, true)
	_update_cue()
	if _pinned_id.is_empty():
		_inspect(instance_id)


func _hover_exited(instance_id: String) -> void:
	_set_hovered(instance_id, false)
	if _hovered_id == instance_id:
		_hovered_id = ""
	_update_cue()
	if _focused_id.is_empty():
		item_inspected.emit("")


func _focus_entered(instance_id: String) -> void:
	_focused_id = instance_id
	if _pinned_id != instance_id:
		_pinned_id = ""
	_update_cue()
	_inspect(instance_id)


func _focus_exited(instance_id: String) -> void:
	if _focused_id == instance_id:
		_focused_id = ""
	_update_cue()
	if _hovered_id.is_empty():
		item_inspected.emit("")


func _activate(instance_id: String) -> void:
	if pin_on_click:
		_pinned_id = "" if _pinned_id == instance_id else instance_id
	select_item(instance_id)
	_update_cue()
	item_inspected.emit(instance_id)
	item_activated.emit(instance_id)


func restore_pin(instance_id: String) -> void:
	if pin_on_click and not instance_id.is_empty() and _cells.has(instance_id):
		_pinned_id = instance_id
		select_item(instance_id)
		_update_cue()


func _update_cue() -> void:
	if not pin_on_click:
		return
	var cue := ""
	if not _hovered_id.is_empty():
		if _pinned_id.is_empty():
			cue = "Click to pin"
		elif _pinned_id==_hovered_id:
			cue = "Click to unpin"
		else:
			cue = "Click to switch"
	elif not _focused_id.is_empty():
		cue = "Enter to pin" if _pinned_id.is_empty() else "Enter to unpin"
	comparison_changed.emit(_pinned_id,cue)


func pinned_item() -> String:
	return _pinned_id


func _set_hovered(instance_id: String, hot: bool) -> void:
	var socket := _sockets.get(instance_id, null) as ItemSocket
	if socket != null:
		socket.hovered = hot


## Unfilled places keep their mounts, so a light bag still reads as a bag.
func _draw_vacant_sockets() -> void:
	for index in range(_cells.size(), _page_capacity()):
		var place := Rect2(Vector2(index % _columns, index / _columns) * (CELL_SIZE + Vector2.ONE * CELL_GAP), CELL_SIZE)
		ItemSocket.draw_well(_viewport, place, false, false, true)
		ItemSocket.draw_rim(_viewport, place, false, false, true)


## Paging is secondary to the bag, so its buttons keep a low profile.
func _apply_pager_style(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := Shell.panel_style({"normal": "button", "pressed": "selected"}.get(state, state))
		box.content_margin_left = 8
		box.content_margin_right = 8
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		button.add_theme_stylebox_override(state, box)


func _stable_token(value: String) -> String:
	var token := ""
	for index in value.length():
		var character := value.substr(index, 1)
		var code := character.unicode_at(0)
		var legal := code >= 48 and code <= 57 or code >= 65 and code <= 90 or code >= 97 and code <= 122 or character in ["_", "-"]
		token += character if legal else "_"
	return token
