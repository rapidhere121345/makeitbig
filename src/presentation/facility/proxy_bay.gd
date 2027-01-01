extends HBoxContainer
## The two adjustable slots face the rehearsal strip. Execution and memory
## currently have one core each, so the last pair is informational.
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Icons := preload("res://src/presentation/art/core_icons.gd")
const Lamp := preload("res://src/presentation/facility/proxy_lens.gdshader")
const Bands := preload("res://src/content/proxy_range_rules.gd")
const Drill := preload("res://src/presentation/facility/proxy_drill.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const IVORY := Color("fff2d9")
const JADE := Color("88f2da")
const GOLD := Color("ffd487")
const SILVER := Color("c3d7e9")
const DIM := Color("a6bace")
const BAND_NAMES := {"near":"Near","mid":"Mid","far":"Far"}
const CoreNames := preload("res://src/localization/core_names.gd")
const EFFECT := CoreNames.EFFECT


var _screen
var _unlocked: bool
var _installed: Array[String]
var _catalog: Dictionary
var _owned := {}
var _band := "mid"
var _gait := false
var _reach: float
var _prism := false
var _mark := false


func setup(screen, proxy: Dictionary, cores: Array[String], unlocked: bool) -> void:
	name = "ProxyBay"
	texture_filter = TEXTURE_FILTER_NEAREST
	_screen = screen
	_installed = cores
	_unlocked = unlocked
	_catalog = proxy.get("catalog",{})
	for item in proxy.get("inventory",[]):
		if item is Dictionary:
			_owned[item.get("id","")] = true
	_prism = "marking_prism" in cores
	_gait = "distance_keeping_gait" in cores
	_band = proxy.get("build",{}).get("settings",{}).get("distance_keeping_gait",{}).get("distance_band","mid")
	if _band not in Bands.RETREAT:
		_band = "mid"
	var data: Dictionary = screen.facility_data
	_reach = float(data.get("resolved_build",{}).get("final_parameters",{}).get("d",0.0))
	_mark = "hunter_mark" in data.get("active_build",{}).get("skills",[])
	var extent: Vector2 = screen.layout_frame
	custom_minimum_size = Vector2(extent.x,extent.y+14)
	add_theme_constant_override("separation",14)
	var left := _column("ProxyAuto" if _unlocked else "ProxyLocked")
	left.get_parent().custom_minimum_size.x = roundf(.418*extent.x)
	_rehearsal(left, int(data.get("progression",{}).get("auto_contract_wins",0)))
	var right := _column("ProxyInventory")
	right.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	_pair(right,"Targeting","near_enemy_horizon","marking_prism")
	_pair(right,"Movement","direct_gait","distance_keeping_gait")
	_distance(right)
	var fixed := _row(right)
	fixed.name = "FixedCores"
	for core in ["single_key_execution","short_trace_memory"]:
		_socket(fixed,core,true)


func _column(id: String) -> VBoxContainer:
	var frame := Frame.folio()
	frame.name = id
	add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	frame.add_child(column)
	return column


func _rehearsal(left: VBoxContainer, wins: int) -> void:
	var caption := _row(left)
	_text(caption,"Auto ready" if _unlocked else "Sealed",JADE if _unlocked else GOLD,22)
	if _unlocked:
		_text(caption,tr("Auto wins  %d") % wins,SILVER).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var machine := TextureRect.new()
	machine.name = "ProxyChassis"
	machine.texture = Icons.CHASSIS
	machine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	machine.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	machine.size_flags_vertical = SIZE_EXPAND_FILL
	machine.material = ShaderMaterial.new()
	machine.material.shader = Lamp
	machine.material.set_shader_parameter("powered",1.0 if _unlocked else 0.0)
	left.add_child(machine)
	var headline := _row(left)
	_text(headline,"Tactic preview",GOLD,22)
	var drill := Drill.new()
	drill.prioritise = _prism
	drill.mark_ready = _mark
	drill.retreat = Bands.RETREAT[_band] if _gait else 0.0
	left.add_child(drill)
	var hint := "Defeat the Threshold Colossus in Manual to unlock Auto."
	if _unlocked:
		if _prism:
			hint = "Marks the Ember Mage, then fires through the nearer foe." if _mark else "Aims past the nearer foe at the Ember Mage."
		else:
			hint = "The nearer foe draws the first shot."
	_text(left,hint,IVORY,18,true).custom_minimum_size.y = 47


func _pair(parent: VBoxContainer, title: String, common: String, earned: String) -> void:
	_text(parent,title,GOLD,22)
	var row := _row(parent)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	_socket(row,common)
	_socket(row,earned)


func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	parent.add_child(row)
	return row


func _text(parent: Node, content: String, tint: Color, points := 18, wrap := false) -> Label:
	var text := Ui.colored_label(content,points,tint)
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	if wrap:
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(text)
	return text


func _socket(row: HBoxContainer, id: String, fixed := false) -> void:
	var active := _unlocked and id in _installed
	var open := _unlocked and _owned.has(id)
	var plate := PanelContainer.new()
	plate.name = "Core_"+id
	plate.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	plate.size_flags_horizontal = SIZE_EXPAND_FILL
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(plate)
	var title: String = CoreNames.TITLES.get(id,_catalog.get(id,{}).get("name",""))
	var state := "Installed" if active else "Install"
	if not open:
		state = "Sealed"
		if id=="marking_prism":
			state = "First Auto win"
		elif id=="distance_keeping_gait":
			state = "Second Auto win"
	if not fixed:
		var choose := Button.new()
		choose.name = "ProxyEquip_"+id
		Ui.set_action_disabled(choose, not open)
		choose.accessibility_name = "%s · %s" % [tr(title),tr(state)]
		choose.accessibility_description = tr(EFFECT[id])
		if open and not active:
			choose.pressed.connect(_screen.on_payload_action_pressed.bind("equip_proxy_core",{"core_id":id}))
		_illuminate(choose,active)
		plate.add_child(choose)
	var body := MarginContainer.new()
	body.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	for edge in ["left","right","top","bottom"]:
		body.add_theme_constant_override("margin_"+edge,2 if fixed else 10)
	plate.add_child(body)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation",6)
	body.add_child(stack)
	var caption := _row(stack)
	var icon := TextureRect.new()
	icon.name = "CoreIcon_"+id
	icon.texture = Icons.emblem(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2.ONE*(48 if fixed else 64)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	icon.self_modulate = Color.WHITE if open else Color("8992a9")
	caption.add_child(icon)
	var details := VBoxContainer.new()
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	caption.add_child(details)
	_text(details,title,IVORY if open else SILVER,18 if fixed else 22,true)
	if not fixed:
		_text(details,state,JADE if active else (GOLD if open else DIM))
	_text(stack,EFFECT[id],SILVER if open else DIM,18,true)


func _distance(parent: VBoxContainer) -> void:
	var nameplate := "Retreat distance"
	if _gait and _reach>0:
		nameplate = tr("Step back within %d units  ·  Bow range %d") % [roundi(_reach*Bands.RETREAT[_band]),roundi(_reach)]
	_text(parent,nameplate,GOLD,22)
	if not _gait:
		var message := "Install Backstep Boots to choose Near, Mid or Far."
		if not _unlocked or not _owned.has("distance_keeping_gait"):
			message = "Win twice in Auto to set a retreat distance."
		_text(parent,message,SILVER,18,true).custom_minimum_size.y = 46
		return
	var bar := _row(parent)
	bar.name = "ProxyDistanceBand"
	for band in BAND_NAMES:
		var pick := Button.new()
		pick.text = tr("%s  %d%%") % [tr(BAND_NAMES[band]),roundi(100*Bands.RETREAT[band])]
		pick.name = "ProxyDistanceBand_"+band
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		pick.custom_minimum_size.y = 46
		_illuminate(pick,band==_band)
		if band!=_band:
			pick.pressed.connect(_screen.on_payload_action_pressed.bind("configure_proxy_core",
					{"core_id":"distance_keeping_gait","settings":{"distance_band":band}}))
		bar.add_child(pick)


func _illuminate(button: Button, active: bool) -> void:
	button.add_theme_color_override("font_color",JADE if active else IVORY)
	button.mouse_default_cursor_shape = CURSOR_ARROW if button.disabled or active else CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var edge := Color("485566")
		var background := Color("192939")
		if active:
			background = Color("103333")
			edge = Color("489f91")
		elif state=="disabled":
			background = Color("0d1722")
			edge = Color("303f50")
		elif state in ["hover","pressed","hover_pressed"]:
			background = Color("443321")
			edge = GOLD
		var style := StyleBoxFlat.new()
		style.bg_color = background
		style.border_color = GOLD if state=="focus" else edge
		style.draw_center = state!="focus"
		style.set_border_width_all(2 if state=="focus" else 1)
		if active:
			style.border_width_left = 4
		button.add_theme_stylebox_override(state,style)
