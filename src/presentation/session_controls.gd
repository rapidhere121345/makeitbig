extends VBoxContainer
## A compact reference for the current controls. Read the paused battle
## once on open, including any changes to the Mark and Dash operations.
const Example := preload("res://src/presentation/contract/technique_preview.gd")
const Keys := preload("res://src/presentation/keyboard_hints.gd")
const Skills := preload("res://src/presentation/combat_skill_icons.gd")
const Glyphs := preload("res://src/presentation/art/enamel_icons.gd")
const Pilot := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/automaton.png")
const Gold := Color("ffda90")
const Ivory := Color("fff2da")
const Dim := Color("b7cce1")
const Town := [
	["Left-click","Walk to a stop"],["E","Interact nearby"],
	["Tab","Next stop"],["Shift + Tab","Previous stop"],
	["Enter","Approach selection"],["J","Journal","journal"],
	["C","Character","talents"],["P","Patrol & Trials","gate"],
]
const Classic := [
	["WASD","Move"],["Left-click","Target and shoot"],["Space","Aim assist"],
	["Shift / Right-click","Dodge"],["Q","Hunter's Mark"],["E","Dash"],
	["Tab","Battle Report"],["Esc","Pause / Resume"],["F1","Settings"],["F11","Fullscreen"],
]


func _init() -> void:
	name = "ControlsSection"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",7)


func show_for(side_view: bool, context: Dictionary) -> void:
	for node in get_children():
		remove_child(node)
		node.queue_free()
	if not side_view:
		_heading("Controls","Classic View")
		_bindings(Classic,"ControlsGrid")
		return
	var active := not context.is_empty()
	var spire: bool = context.get("spire",false)
	var auto: bool = context.get("auto",false)
	var drill: bool = context.get("drill",false)
	var title := "The Silent Spire" if spire else "Training" if drill else "Combat"
	_heading(title,("Auto" if auto else "Manual") if active else "Side View")
	if auto:
		_auto_plan(context)
		_label(self,"Your proxy moves, fires and dodges. Choose Manual before departure to take control.",20,Ivory)
		_bindings([["Tab","Battle Report","report"],["PgUp / PgDn","Change page"]],"ControlsGrid")
		_label(self,"The first page shows landed hits. The second shows what stopped the arrows.",18,Dim)
		if not spire:
			_hit_key()
		return
	var controls := [
		["A / D   ← →","Move"],["Left-click","Target and shoot"],
		["Space","Hold to shoot","piercing_arrow"],["Ctrl / Shift","Dodge","basic_dodge"],
		["Right-click","Dodge"],["F1" if drill else "Esc","Pause / Resume"],
	]
	if drill:
		_drill(context.get("lesson",{}),controls)
		return
	var equipped: Array = context.get("skills",["hunter_mark","dash"])
	if "hunter_mark" in equipped:
		controls.append(["Q","Seal charge" if spire else "Hunter's Mark","hunter_mark"])
	if "dash" in equipped and not context.get("release",false):
		controls.append(["E","Release seal" if spire else "Dash","dash"])
	for id in RangerSkillRules.TECHNIQUES:
		var rule: Dictionary = RangerSkillRules.TECHNIQUES[id]
		if not active or context.level>=rule.level:
			controls.append([rule.key,rule.title,id])
	if not spire and not context.get("proof",false):
		controls.append(["F","Collect","cache"])
		controls.append(["Enter","Leave remaining gear"])
	controls.append(["Tab","Battle Report","report"])
	controls.append(["PgUp / PgDn","Change page"])
	_bindings(controls,"ControlsGrid")
	if not active:
		_heading("Hearthside","")
		_bindings(Town,"TownKeys")
	elif spire:
		var tip := "Hold Space + Q. Dodge the violet pulses with Shift." if context.release else "Hold Space + Q + E. Dodge the violet pulses with Shift."
		_label(self,tip,19,Gold)
	elif not context.get("proof",false):
		_label(self,"Hold Space to advance between packs. Hold F to pick up gear as you pass.",19,Gold)
	if active and not spire and "dash" in equipped:
		_label(self,"Dodge protects you. Dash travels farther but leaves you exposed.",18,Dim)

	if active and not spire:
		_hit_key()


class BurstKey extends Control:
	const Readings := preload("res://src/presentation/side_combat/callouts.gd")
	const Shell := preload("res://src/presentation/shell_theme.gd")
	const Flight := preload("res://src/presentation/side_combat/flight.gd")
	const GROUP := 16
	var row := 0

	func _draw() -> void:
		var y := roundf(size.y*0.5)
		var font := Shell.data_font()
		if row==2:
			draw_texture_rect_region(Flight.PLUMES,Rect2(6,y-16,48,33),Rect2(0,0,48,33))
			draw_texture_rect_region(Flight.PLUMES,Rect2(62,y-16,48,33),Rect2(0,33,48,33))
			return
		var value := Readings.compact("1040") if row==0 else str(GROUP)
		var points := Readings.critical_size(GROUP) if row==0 else Readings.group_size(GROUP)
		var w := ceili(font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x)
		if row==0:
			Readings.draw_amount(self,Vector2(roundf((116-18-w)*0.5),y),value,w,points,Readings.GOLD,true)
		else:
			Readings.draw_bundle(self,Vector2(roundf((116-31-w)*0.5),y),value,w,1.0,points)


func _hit_key() -> void:
	var example := GridContainer.new()
	example.name = "BurstLegend"
	example.columns = 2
	example.add_theme_constant_override("h_separation",10)
	example.add_theme_constant_override("v_separation",1)
	add_child(example)
	var legend := [
		"Total damage in a burst. Stars mark critical hits.",
		"Most arrows in one group during that burst.",
		"Jade wings at %d arrows. Gold edges at %d." % [BurstKey.Flight.WINGED,BurstKey.Flight.GILDED],
	]
	for i in legend.size():
		var sample := BurstKey.new()
		sample.row = i
		sample.texture_filter = Control.TEXTURE_FILTER_NEAREST
		sample.custom_minimum_size = Vector2(116,39)
		example.add_child(sample)
		_label(example,legend[i],18,Ivory)


func _drill(lesson: Dictionary, controls: Array) -> void:
	var step: int = lesson.get("step",-1)
	if step >= 0:
		var caption := HBoxContainer.new()
		caption.name = "LessonReady" if step==3 else "LessonInProgress"
		add_child(caption)
		if step==3:
			caption.add_child(Keys.keycap("Enter",false))
			_label(caption,"Enter Hearthside",21,Gold)
		else:
			caption.add_theme_constant_override("separation",9)
			var progress := _label(caption,"%d / 3" % [step+1],19,Dim)
			progress.autowrap_mode = TextServer.AUTOWRAP_OFF
			progress.size_flags_horizontal = SIZE_SHRINK_BEGIN
			for key in lesson.keys:
				caption.add_child(Keys.keycap(key,true))
			_label(caption,lesson.caption,21,Gold)
			var demo := Example.new()
			demo.action = ["walk","basic_dodge","piercing_arrow"][step]
			if lesson.approach!=0:
				demo.action = "west" if lesson.approach<0 else "walk"
			add_child(demo)
	_bindings(controls,"ControlsGrid")


func _auto_plan(context: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.name = "ActiveProxy"
	row.add_theme_constant_override("separation",14)
	add_child(row)
	var image := TextureRect.new()
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.custom_minimum_size = Vector2(228,170)
	image.texture = Pilot
	row.add_child(image)
	var notes := VBoxContainer.new()
	notes.size_flags_horizontal = SIZE_EXPAND_FILL
	notes.alignment = BoxContainer.ALIGNMENT_CENTER
	notes.add_theme_constant_override("separation",7)
	row.add_child(notes)
	_label(notes,tr("Casts  %d    Hits  %d")%[context.casts,context.hits],21,Gold)
	if context.band>0.:
		_label(notes,tr("Retreat below %d%% of bow range.")%roundi(context.band*100),18,Ivory)
	if context.spire:
		_label(notes,"Seal on full charge." if context.release else "Seal on full charge, then Dash.",18,Dim)
	elif context.prioritise:
		_label(notes,"Favor elites and ranged attackers.",18,Dim)


func _heading(title: String, mode: String) -> void:
	var row := HBoxContainer.new()
	add_child(row)
	var caption := _label(row,title,22,Gold)
	caption.theme_type_variation = "DisplayLabel"
	if not mode.is_empty():
		var badge := _label(row,mode,18,Dim)
		badge.name = "ControlsModeBadge"
		badge.size_flags_horizontal = Control.SIZE_SHRINK_END
		badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = Color("526a8066")
	add_child(line)


func _label(parent: Node, caption: String, px: int, hue: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",hue)
	parent.add_child(label)
	return label


func _bindings(entries: Array, id: String) -> void:
	var grid := GridContainer.new()
	grid.name = id
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",5)
	add_child(grid)
	for entry in entries:
		var pair := HBoxContainer.new()
		pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_theme_constant_override("separation",8)
		grid.add_child(pair)
		pair.add_child(Keys.keycap(entry[0],entry[0]!="Enter"))
		if entry.size()>2:
			var art := TextureRect.new()
			art.name = "Binding_"+entry[2]
			art.custom_minimum_size = Vector2(32,32)
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var icon := Skills.emblem(entry[2],32)
			art.texture = icon if icon!=null else Glyphs.get_icon(entry[2])
			pair.add_child(art)
		_label(pair,entry[1],18,Ivory)
