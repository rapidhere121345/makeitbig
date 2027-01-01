extends GridContainer
## Every action has one stable place in the Loadout. A locked skill can
## still open the field guide, which shows its actual condition.
const Seals := preload("res://src/presentation/art/pair_seals.gd")
const Readings := preload("res://src/presentation/contract/guide_readings.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Icons := preload("res://src/presentation/combat_skill_icons.gd")
const Seal := preload("res://src/presentation/contract/dispatch_art.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")

signal requested(id: String)


func _init(book: Readings, narrow: bool) -> void:
	name = "LoadoutSkillStrip"
	columns = 1 if narrow else 2
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_constant_override("h_separation",2)
	add_theme_constant_override("v_separation",2)
	for id: String in Readings.ORDER:
		if id!="build":
			_add_action(id,book)


func _add_action(id: String, book: Readings) -> void:
	var locked := book.unlocks.has(id)
	var button := Button.new()
	button.name = ("Technique_" if id in Readings.Rules.TECHNIQUES else "SkillSummary_")+id
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.custom_minimum_size.y = 51
	button.icon = Icons.emblem(id,32)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size",18)
	button.add_theme_constant_override("h_separation",8)
	button.add_theme_color_override("font_color",Color("a3b6c8") if locked else Color("fff0d4"))
	button.add_theme_color_override("icon_normal_color",Color("8996a6") if locked else Color.WHITE)
	for state: String in ["normal","hover","pressed"]:
		var active := state!="normal"
		var fill := Color("193949") if active else Color("060e19bf") if locked else Color("10212fd9")
		var box := Ui.flat_style(fill,Color("e8bc6f") if active else Color("304656"),0,0,Vector4(6,1,4,1))
		box.border_width_bottom = 2 if active else 1
		button.add_theme_stylebox_override(state,box)
	var title: String = book.titles[id]
	var binding: String = book.keys[id]
	var seconds := book.seconds(Readings.Rules.cooldown_ticks(id, book.talents))
	var line := "%s   %s" % [binding,seconds]
	if locked:
		line = "Locked"
		if id in Readings.Rules.TECHNIQUES:
			line = "Unlocks at Lv.%d" % Readings.Rules.TECHNIQUES[id].level
		var lock := Ui.icon_node(Seal.stamp(Seal.LOCKED),Vector2(18,18),false,TextureRect.STRETCH_SCALE)
		lock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		lock.offset_left = 22
		lock.offset_right = 40
		lock.offset_top = -21
		lock.offset_bottom = -3
		button.add_child(lock)
	button.text = "%s\n%s" % [title,line]
	button.tooltip_text = book.unlocks.get(id,title)
	button.pressed.connect(_choose.bind(id))
	add_child(button)


func _choose(id: String) -> void:
	requested.emit(id)


## Tall windows have room to show which effects are on the Ranger right
## now. The selection in the bag is only a preview.
static func worn_effects(parent: Container, book: Readings, screen) -> void:
	var kit := HBoxContainer.new()
	kit.name = "WornEffects"
	kit.add_theme_constant_override("separation",8)
	parent.add_child(kit)
	var current: Dictionary = screen.facility_data.resolved_build
	for kind: String in ["Rune","Law"]:
		var well := HBoxContainer.new()
		well.size_flags_horizontal = SIZE_EXPAND_FILL
		kit.add_child(well)
		var ids: Array = current.get("rune_ids" if kind=="Rune" else "law_ids",[])
		var cell: Texture2D
		if not ids.is_empty():
			cell = Seals.icon(ids[0])
			if cell==null:
				cell = screen.art.icon(screen.art.canonical_id(kind.to_lower(),ids[0]))
		if cell!=null:
			var glyph := Ui.icon_node(cell,Vector2(32,32),true,TextureRect.STRETCH_SCALE)
			glyph.size_flags_vertical = SIZE_SHRINK_CENTER
			well.add_child(glyph)
		var names := PackedStringArray()
		for word: String in book.names[kind]:
			names.append(kit.tr(word))
		var label := Ui.colored_label(kit.tr(kind)+"\n"+", ".join(names),18,Color("f5daaa") if cell else Shell.NEUTRAL)
		label.add_theme_constant_override("line_spacing",-4)
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		well.add_child(label)
	var note := "A chain sends two arrows onward." if book.successors==2 else "A chain sends one arrow onward."
	var hint := Ui.colored_label(note,18,Color("94e7d8") if book.successors==2 else Shell.NEUTRAL)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(hint)
