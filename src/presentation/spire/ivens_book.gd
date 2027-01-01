extends RefCounted
## Iven compares the operations at equal charge. Combat records live in
## a separate panel, so a predicted term never becomes a personal best.
const UiKit := preload("res://src/presentation/ui_kit.gd")
const Ink := preload("workshop_style.gd")
const Path := preload("res://src/systems/spire_path.gd")
const Trial := preload("res://src/systems/spire_sequence.gd")
const Chronicle := preload("res://src/presentation/art/chronicle_art.gd")
const Story := preload("res://src/presentation/town_dialogue.gd")
const ENTRIES := [
	["10^100","A power of ten. The raised number is the count of zeros."],
	["exp10^2(100)","Start with 100. Raise ten to that power, then raise ten to the result."],
	["10 ↑↑ 3","Stack three tens. Read the powers from the top down."],
	["3 ↑^4 3","Four up-arrows. One ↑ means a power, two make a tower. Each extra ↑ repeats the previous operation."],
	["F^2(27)","F(27) puts 27 ↑ signs between two threes. Use that answer as the next count and repeat once."],
	["g64","Start with four ↑ signs. Each answer sets the next count. The 64th answer is Graham’s number."],
]


static func _heading(parent: Control, caption: String, id: String, close: Callable) -> void:
	var top := Ink.row(parent)
	Ink.label(top,caption,26,Ink.GOLD)
	Ink.action(top,id,parent.tr("Back"),close)
	Ink.rule(parent,true)


static func _plate(parent: Control, picture: Texture2D, pixels: Vector2) -> void:
	var frame := TextureRect.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.texture = picture
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.custom_minimum_size = pixels
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(frame)


static func glossary(col: VBoxContainer, close: Callable) -> void:
	_heading(col,col.tr("Iven’s notation"),"CloseNotes",close)
	var note := Ink.row(col,14)
	_plate(note,Story.portrait_for_line({"npc":"iven"},""),Vector2(72,90))
	Ink.label(note,col.tr("Iven  ·  We ran out of paper. Read what the marks tell you to do."),20,Ink.PALE,true)
	for i in ENTRIES.size():
		Ink.rule(col)
		var band := Ink.row(col,14)
		band.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var ink := Ink.JADE if i==ENTRIES.size()-1 else Ink.GOLD
		var value := Ink.term(band,"Symbol"+str(i),ENTRIES[i][0],ink,23,"%s",HORIZONTAL_ALIGNMENT_CENTER)
		value.custom_minimum_size.x = 128
		value.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		Ink.label(band,col.tr(ENTRIES[i][1]),18,Ink.PALE,true)


## Check the same links as a cast. Only suggest parts that
## the player owns and can use without researching a second socket.
static func repair(kit: Array, owned: Array) -> String:
	if Trial.linked(kit):
		return ""
	for index in [4,1,2]:
		for part in Path.PARTS[index]:
			if part==kit[index] or part not in owned:
				continue
			var alternative := kit.duplicate()
			alternative[index] = part
			if Trial.linked(alternative):
				return part
	return ""


static func compare(col: VBoxContainer, data: Dictionary, site: String, close: Callable) -> void:
	_heading(col,col.tr("Iven’s workbench"),"CloseTest",close)
	Ink.label(col,col.tr("%s  ·  First five casts")%col.tr(Path.ROUTES[site][0]),18,Ink.GOLD,true)
	Ink.label(col,col.tr("Start each cast with 100 charge and three beats. No interruptions."),18,Ink.DIM,true)
	var lanes := Ink.row(col,14)
	lanes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in 2:
		var kit: Array = data.kits[side]
		var hue := Ink.GOLD if side==0 else Ink.JADE
		var lane := Ink.stripe(lanes,hue,8)
		lane.alignment = BoxContainer.ALIGNMENT_BEGIN
		var title := "%s  ·  %s"%["A" if side==0 else "B",col.tr(Ink.sequence_name(kit))]
		Ink.label(lane,title,22,hue).name = "TestName%d"%side
		var marks := Ink.row(lane,3)
		for i in kit.size():
			var socket := Ink.emblem(marks,kit[i],34)
			socket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if kit[i]==data.kits[1-side][i]:
				socket.modulate = Color("d2d5e3")
		var series := Trial.sample(kit)
		if series.is_empty():
			Ink.rule(lane)
			Ink.label(lane,col.tr("Seal and Dash do not match"),20,Ink.AMBER,true)
			var part := repair(kit,data.owned)
			if part!="":
				var note := Ink.row(lane)
				Ink.emblem(note,part,38)
				Ink.label(note,col.tr("Try %s")%col.tr(Path.NAMES[part][0]),18,Ink.PALE,true)
			continue
		var trial := Trial.rehearsal(site,kit)
		Ink.label(lane,Ink.test_reading(col,trial),18,Ink.JADE if trial.won else Ink.AMBER,true).name = "Trial%d"%side
		for i in series.size():
			Ink.rule(lane)
			var row := Ink.row(lane)
			row.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var index := Ink.label(row,"%02d"%(i+1),18,Ink.DIM)
			index.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			Ink.term(row,"Sample%d_%d"%[side,i],series[i],hue if i==4 else Ink.PALE,24)
	Ink.label(col,col.tr("Full terms before splitting. Gear and enemy pressure change how often you can cast."),18,Ink.DIM,true)


static func prayer(col: VBoxContainer, close: Callable) -> void:
	_heading(col,col.tr("Endless Prayer"),"ClosePrayer",close)
	Ink.gap(col)
	var shelf := Ink.row(col,0)
	shelf.alignment = BoxContainer.ALIGNMENT_CENTER
	_plate(shelf,Chronicle.scene("spire"),Vector2(448,224))
	var line := Ink.label(col,"1 + 1/2 + 1/3 + 1/4 + …",24,Ink.JADE)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var punch := Ink.label(col,col.tr("For some unknown reason, this thing no longer works."),20,Ink.PALE,true)
	punch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ink.gap(col)


static func review(col: VBoxContainer, data: Dictionary, site: String, restore: Callable, close: Callable) -> void:
	_heading(col,col.tr(Path.ROUTES[site][0]),"CloseRecord",close)
	var record := Path.best_run(data,site)
	Ink.label(col,col.tr("%s best  ·  %.2f s")%[col.tr("Auto" if data.auto else "Manual"),record.tick/30.],21,Ink.GOLD)
	var slot := int(data.active)
	for i in Path.SOCKETS.size():
		var part: String = record.kit[i]
		var changed: bool = part!=data.kits[slot][i]
		Ink.rule(col)
		var row := Ink.row(col,12)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		Ink.emblem(row,part,42)
		Ink.label(row,col.tr(Path.SOCKETS[i]),19,Ink.DIM)
		var current := Ink.label(row,col.tr(Path.NAMES[part][0]),20,Ink.JADE if changed else Ink.PALE)
		current.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Ink.label(row,"◆" if changed else "◇",18,Ink.JADE if changed else Ink.DIM).size_flags_horizontal = Control.SIZE_SHRINK_END
	Ink.rule(col)
	Ink.label(col,col.tr("Green parts will change. Only sequence %s will be replaced.")%("A" if slot==0 else "B"),18,Ink.DIM,true)
	var use := Ink.action(col,"LoadRecord",col.tr("Use best kit"),restore)
	UiKit.set_action_disabled(use, data.kits[slot]==record.kit)
	if not use.disabled:
		Ink.Shell.apply_primary_button(use)
