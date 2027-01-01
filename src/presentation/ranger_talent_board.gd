class_name RangerTalentBoard
extends Control
## All fifteen Ranger talents share a single board with point gates between tiers.
##
## The board owns only presentation.  Allocation state comes from authoritative
## node dictionaries and every interaction remains a normal focusable Button.

signal talent_selected(talent_id: String)
signal action_focus_requested

const ProgressionIconsScript = preload("res://src/presentation/progression_icons.gd")
const Hunt := preload("res://src/presentation/art/hunt_icons.gd")
const Inlay := preload("res://src/presentation/arena_hud/engraved_meter.gd")
const Signs := preload("res://src/presentation/contract/dispatch_art.gd")
const SharedPalette := preload("res://src/presentation/palette.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")

const SLATE_DEEP := Color("0c1c30")
const LEARNED := Color("175457")
const BRASS := Color("ffce80")
const JADE := Color("7df7cb")
const BLUE := Color("80c0ff")
const BONE := SharedPalette.BONE
const NEUTRAL := Color("bbcade")
const INK := SharedPalette.SLATE_INK
const NODE_SIZE := Vector2(64, 64)
const MEDALLION_RADIUS := 36.0
const ROW_LABEL_WIDTH := 64.0
const ROW_LABEL_GUTTER := 88.0

var _buttons: Array[Button] = []
var _tier_headings: Array[Label] = []
var _gate_labels: Array[Label] = []
var _nodes_by_tier: Dictionary = {}
var _selected_id := ""
var _interactive := true
var _icons = ProgressionIconsScript.new()


func _init() -> void:
	custom_minimum_size = Vector2(680, 420)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_icons.load_icons()
	_build()


func _notification(what: int) -> void:
	if what == Control.NOTIFICATION_RESIZED:
		_layout()


func present(nodes_by_tier: Dictionary, selected_id: String, interactive: bool) -> void:
	_nodes_by_tier = nodes_by_tier.duplicate(true)
	_selected_id = selected_id
	_interactive = interactive
	_sync_buttons()
	_layout()
	queue_redraw()


func node_button(talent_id: String) -> Button:
	for button in _buttons:
		if String(button.get_meta("talent_id", "")) == talent_id:
			return button
	return null


func icons_ready() -> bool:
	return _icons.is_ready()


func icons_pending_reason() -> String:
	return _icons.pending_reason


func set_progression_icons(reader: RefCounted) -> void:
	_icons = reader
	if not _nodes_by_tier.is_empty():
		_sync_buttons()


func _build() -> void:
	for tier in range(3):
		var heading := Label.new()
		heading.name = "TalentTierHeading_%d" % (tier + 1)
		heading.add_theme_font_size_override("font_size", 22)
		heading.add_theme_color_override("font_color", BRASS)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_constant_override("outline_size",4)
		heading.add_theme_constant_override("line_spacing",-3)
		heading.add_theme_color_override("font_outline_color",INK)
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(heading)
		_tier_headings.append(heading)
		if tier > 0:
			var gate := Label.new()
			gate.name = "TalentTierGate_%d" % (tier + 1)
			gate.add_theme_font_size_override("font_size", 18)
			gate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gate.add_theme_color_override("font_color", BRASS)
			gate.add_theme_constant_override("outline_size",3)
			gate.add_theme_color_override("font_outline_color",INK)
			gate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			gate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			gate.custom_minimum_size = Vector2(64, 40)
			gate.mouse_filter = Control.MOUSE_FILTER_PASS
			add_child(gate)
			_gate_labels.append(gate)
		for slot in range(5):
			var button := Button.new()
			button.name = "TalentSlot_%d_%d" % [tier + 1, slot + 1]
			button.focus_mode = Control.FOCUS_ALL
			button.toggle_mode = true
			button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			button.mouse_entered.connect(queue_redraw)
			button.mouse_exited.connect(queue_redraw)
			button.focus_entered.connect(queue_redraw)
			button.focus_entered.connect(_focus_talent.bind(button))
			button.gui_input.connect(_button_input.bind(button))
			button.focus_exited.connect(queue_redraw)
			button.clip_text = true
			button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			button.add_theme_font_size_override("font_size", 22)
			button.pressed.connect(_on_button_pressed.bind(button))
			add_child(button)
			var mark := Label.new()
			mark.name = "AllocationMark"
			mark.position = Vector2(47, -11)
			mark.size = Vector2(28,28)
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			mark.add_theme_constant_override("outline_size",3)
			mark.add_theme_color_override("font_outline_color",INK)
			mark.add_theme_stylebox_override("normal",UiKit.flat_style(Color("091627"),Color("9f7c50"),1,14,Vector4.ZERO))
			mark.add_theme_font_size_override("font_size", 19)
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(mark)
			var lock := TextureRect.new()
			lock.name = "Closed"
			lock.position = Vector2(48,-6)
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock.texture = Signs.stamp(Signs.LOCKED)
			button.add_child(lock)
			## The medallion's own text stays empty: names live in a separate
			## caption lane under the circle, so long titles never clip.
			var name_label := Label.new()
			name_label.name = "TalentName"
			name_label.add_theme_font_size_override("font_size", 18)
			name_label.add_theme_color_override("font_outline_color", INK)
			name_label.add_theme_constant_override("outline_size", 2)
			name_label.add_theme_constant_override("line_spacing", -8)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_label.mouse_filter = Control.MOUSE_FILTER_STOP
			name_label.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			name_label.gui_input.connect(_caption_input.bind(button))
			button.add_child(name_label)
			_buttons.append(button)


func _sync_buttons() -> void:
	var index := 0
	var prior := 0
	for tier in range(1, 4):
		var nodes: Array = _nodes_by_tier.get(tier, []) as Array
		for slot in range(5):
			var button := _buttons[index]
			index += 1
			if slot >= nodes.size():
				button.name = "TalentSlot_%d_%d" % [tier, slot + 1]
				button.text = "Empty"
				(button.get_node("TalentName") as Label).text = ""
				button.icon = null
				button.disabled = true
				button.visible = false
				button.set_meta("talent_id", "")
				continue
			var node: Dictionary = nodes[slot]
			var node_id := String(node.get("id", ""))
			button.name = "TalentNode_%s" % node_id
			button.visible = true
			button.set_meta("talent_id", node_id)
			button.text = ""
			(button.get_node("TalentName") as Label).text = String(node.get("name", node_id))
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 48)
			button.add_theme_constant_override("icon_separation", 0)
			var original: Texture2D = _icons.icon("talent.%s" % node_id)
			button.icon = Hunt.emblem(node_id,original) if _icons.is_ready() else null
			button.disabled = not _interactive
			button.set_pressed_no_signal(node_id == _selected_id)
			button.accessibility_name = tr(String(node.get("name", node_id)))
			button.tooltip_text = button.accessibility_name
			_apply_node_style(button, node, node_id == _selected_id)
			var mark := button.get_node("AllocationMark") as Label
			var learned := bool(node.get("allocated",false))
			mark.visible = learned or bool(node.get("can_allocate",false))
			mark.text = "✓" if learned else "+"
			mark.add_theme_color_override("font_color", JADE if learned else BRASS)
			button.get_node("Closed").visible = not mark.visible
		# Row labels deliberately carry no gate copy: the shared gate below is the
		# only place that describes the tier-total rule.
		_tier_headings[tier - 1].text = "%s\n%s" % ["Ⅰ" if tier == 1 else ("Ⅱ" if tier == 2 else "Ⅲ"), "Start" if tier == 1 else ("Hunt" if tier == 2 else "Key")]
		_tier_headings[tier - 1].tooltip_text = "Beginnings" if tier == 1 else ("Deep Hunt" if tier == 2 else "Mastery")
		if tier > 1:
			var gate := _gate_labels[tier - 2]
			var limit := 3 if tier==2 else 8
			gate.text = "%d / %d pts" % [mini(limit,prior),limit]
			gate.tooltip_text = "Spend 3 points in Tier I to open Tier II." if tier==2 else \
				"Spend 8 points across Tiers I and II to open Tier III."
			gate.add_theme_color_override("font_color",JADE if prior>=limit else BRASS)
		for node: Dictionary in nodes:
			prior += int(node.get("allocated",false))


func _layout() -> void:
	var index := 0
	for tier in range(3):
		var heading := _tier_headings[tier]
		heading.position = Vector2(8, _row_y(tier + 1) - 33.0)
		heading.size = Vector2(ROW_LABEL_WIDTH, 66)
		if tier > 0:
			var gate_label := _gate_labels[tier - 1] as Label
			# Thresholds occupy the left gutter between the two row headings.
			var midpoint := (_row_y(tier) + _row_y(tier + 1)) * 0.5
			gate_label.position = Vector2(2, midpoint - 25.0)
			gate_label.size = Vector2(84, 50)
		for slot in range(5):
			var button := _buttons[index]
			index += 1
			var center := node_center(tier + 1, slot)
			button.position = (center - NODE_SIZE * 0.5).round()
			button.size = NODE_SIZE
			## Name lane: centered under the medallion, as wide as the slot
			## spacing allows without touching the neighbour's circle.
			var lane := button.get_node("TalentName") as Label
			var lane_width := clampf(usable_slot_spacing() - 8.0, 96.0, 176.0)
			# A dedicated caption below the entire 64px medallion silhouette.
			# A 140px row reserves 66px for three lines, independently of icon size.
			lane.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			lane.position = Vector2((NODE_SIZE.x - lane_width) * 0.5, 70.0)
			lane.size = Vector2(lane_width, 66.0)


func node_center(tier: int, slot: int) -> Vector2:
	# Reserve a real left gutter for the row tag.  Its right edge clears the
	# visible medallion ring, rather than merely the button's rectangular hitbox.
	var x_margin := ROW_LABEL_GUTTER
	var usable_width := maxf(180.0, size.x - x_margin - 16.0)
	var x := x_margin + usable_width * (float(slot) + 0.5) / 5.0
	var y := _row_y(tier)
	return Vector2(x, y)


## Horizontal pitch between slot centres — the width budget a name lane can use
## without reaching into the neighbouring medallion.
func usable_slot_spacing() -> float:
	var x_margin := ROW_LABEL_GUTTER
	return maxf(180.0, size.x - x_margin - 16.0) / 5.0


func _row_y(tier: int) -> float:
	var row_height := size.y / 3.0
	return maxf(42, floorf(44.0 + (row_height - 150.0) * 0.5)) + float(tier - 1) * row_height


func _draw() -> void:
	if _nodes_by_tier.is_empty():
		return
	draw_rect(Rect2(0,0,81,size.y),Color("06152398"))
	draw_rect(Rect2(81,8,1,size.y-16),Color("58657594"))
	var invested := 0
	for tier in range(1,4):
		var nodes: Array = _nodes_by_tier[tier]
		if tier > 1:
			var limit := 3 if tier==2 else 8
			var gate := _gate_labels[tier-2]
			var at := gate.position+Vector2(gate.size.x*0.5-1,gate.size.y-3)
			for n in limit:
				var loc := at+Vector2(9*(n-(limit-1)*0.5),0)
				Inlay.stone(self,loc.round(),4,JADE if n<invested else Color("506781"))
		var y := _row_y(tier)
		draw_rect(Rect2(82,y-1,size.x-85,2),Color("5983b076"))
		for slot in mini(5,nodes.size()):
			var index := (tier-1)*5+slot
			var node: Dictionary = nodes[slot]
			var learned := bool(node.get("allocated",false))
			if learned:
				invested += 1
			var center := node_center(tier,slot).round()
			var button := _buttons[index]
			var color := JADE if learned else BRASS if node.get("can_allocate",false) else Color("647894")
			var key := bool(node.get("keystone",false))
			if button.is_hovered() or button.has_focus():
				color = BLUE
			# Cast shadow, narrow brass edge and inlay reflect the same light
			# as the mounted gems in the equipment screen.
			draw_circle(center+Vector2(0,2),MEDALLION_RADIUS+3,Color("030612df"))
			for band in [37,34]:
				draw_arc(center,band,0,TAU,32,color.darkened(0.55 if band==37 else 0.28),2)
			draw_arc(center,36,-2.8,-0.7,20,color,2)
			if key:
				for side in [-1,1]:
					Inlay.stone(self,center+Vector2(side*37,0),7,color)
					Inlay.stone(self,center+Vector2(side*45,0),3,color)
			if button.button_pressed:
				for n in 4:
					var a := n*PI*0.5
					draw_arc(center,40,a-.48,a+.48,10,Color("ffdf88"),2)
					Inlay.stone(self,(center+Vector2.from_angle(a)*40).round(),5,Color("ffefaf"))
			elif button.is_hovered() or button.has_focus():
				draw_arc(center,40,0,TAU,32,BLUE,2)


func _apply_node_style(button: Button, node: Dictionary, selected: bool) -> void:
	var learned := bool(node.get("allocated", false))
	var available := bool(node.get("can_allocate", false))
	var fill := LEARNED if learned else SLATE_DEEP
	var ink := JADE if learned else BRASS if available else Color("526785")
	var shine := Color("ffd384") if selected else ink
	button.add_theme_stylebox_override("normal", _node_box(fill,shine,1))
	button.add_theme_stylebox_override("hover", _node_box(fill.lightened(.14),BLUE,2))
	button.add_theme_stylebox_override("pressed", _node_box(fill.lightened(.09),shine,2))
	button.add_theme_stylebox_override("hover_pressed", _node_box(fill.lightened(.16),BLUE,2))
	button.add_theme_stylebox_override("disabled", _node_box(fill,ink,1))
	button.add_theme_stylebox_override("focus", _node_box(Color.TRANSPARENT,BLUE,2))
	button.add_theme_color_override("icon_normal_color",Color.WHITE if learned or available else Color("98a2af"))
	for mode in ["hover","pressed","hover_pressed","focus"]:
		button.add_theme_color_override("icon_%s_color"%mode,Color.WHITE)
	var title := button.get_node("TalentName") as Label
	title.add_theme_color_override("font_color",JADE if learned else BRASS if selected else BONE if available else NEUTRAL)


func _node_box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := UiKit.flat_style(fill,border,width,32,Vector4(4,4,4,4))
	box.anti_aliasing = false
	return box


func _find_node(talent_id: String) -> Dictionary:
	for tier in range(1, 4):
		for node in _nodes_by_tier.get(tier, []) as Array:
			if String((node as Dictionary).get("id", "")) == talent_id:
				return node
	return {}




func _focus_talent(button: Button) -> void:
	if not button.disabled and button.get_meta("talent_id","")!=_selected_id:
		_on_button_pressed(button)


func _button_input(event: InputEvent, button: Button) -> void:
	if button.disabled:
		return
	if event is InputEventKey and event.keycode in [KEY_ENTER,KEY_KP_ENTER] and event.pressed and not event.echo:
		button.accept_event()
		action_focus_requested.emit()


func _caption_input(event: InputEvent, button: Button) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not button.disabled:
		button.grab_focus()
		button.accept_event()


func _on_button_pressed(button: Button) -> void:
	talent_selected.emit(String(button.get_meta("talent_id", "")))
