extends HBoxContainer
## The board reads the same slot order, technique thresholds and shortcuts
## as the field. A promised first-clear skill is never mixed into the belt.
const Icons := preload("res://src/presentation/combat_skill_icons.gd")
const Cells := preload("res://src/presentation/arena_hud/hud_skill_cells.gd")
const Rules := preload("res://src/content/ranger_skill_rules.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Setting := preload("res://src/presentation/arena_hud/skill_setting.gd")
var _caps: Array[Control] = []


func _init() -> void:
	name = "EquippedSkillIcons"
	size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_CENTER
	add_theme_constant_override("separation",6)
	texture_filter = TEXTURE_FILTER_NEAREST


func present(active: Array, registry: EarlySkillRegistry, level: int) -> void:
	_caps.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var slots: Array[Dictionary] = []
	for slot: Dictionary in Cells.SKILL_SLOTS:
		var id := String(slot.slot_id)
		if id!="basic_dodge" and id not in active:
			continue
		var data := registry.get_skill(id)
		if data.is_empty():
			continue
		var tip := ""
		if id=="basic_dodge":
			tip = "Short roll · Evades damage"
		if id=="dash":
			tip = "Long dash · No protection"
		slots.append({"id":id,"title":data.name,"key":Cells.SLOT_PRIMARY_KEYS[slot.node_name],"tip":tip})
	for id: String in Rules.TECHNIQUES:
		var rule: Dictionary = Rules.TECHNIQUES[id]
		if rule.level<=level:
			slots.append({"id":id,"title":rule.title,"key":rule.key,"tip":rule.tip})
	for item in slots:
		_slot(item,96 if slots.size()<=3 else 64)


func mode(index: int) -> void:
	for cap in _caps:
		cap.visible = index==0


func _slot(item: Dictionary, pixels: int) -> void:
	var cell := VBoxContainer.new()
	cell.name = "Belt_"+item.id
	cell.size_flags_horizontal = SIZE_EXPAND_FILL
	cell.alignment = BoxContainer.ALIGNMENT_BEGIN
	cell.add_theme_constant_override("separation",2)
	add_child(cell)
	var icon := TextureRect.new()
	icon.name = "Emblem"
	icon.texture = Icons.emblem(item.id,pixels)
	icon.custom_minimum_size = Vector2(pixels,pixels)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = SIZE_SHRINK_CENTER
	icon.tooltip_text = item.tip if item.tip!="" else item.title
	icon.mouse_filter = MOUSE_FILTER_PASS
	cell.add_child(icon)
	var key := TextureRect.new()
	key.name = "Binding"
	key.texture = Setting.KEY
	key.mouse_filter = MOUSE_FILTER_IGNORE
	key.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	key.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	key.custom_minimum_size = Vector2(66,25)
	key.size_flags_horizontal = SIZE_SHRINK_CENTER
	cell.add_child(key)
	_caps.append(key)
	var key_label := Label.new()
	key_label.text = item.key
	key_label.add_theme_font_override("font",Shell.data_font())
	key_label.add_theme_font_size_override("font_size",18)
	key_label.add_theme_color_override("font_color",Color("ffdfad"))
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.mouse_filter = MOUSE_FILTER_IGNORE
	key.add_child(key_label)
	key_label.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var label := Label.new()
	label.text = item.title
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.name = "SkillName_"+item.id
	label.add_theme_font_size_override("font_size",18)
	label.add_theme_constant_override("line_spacing",0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(label)
