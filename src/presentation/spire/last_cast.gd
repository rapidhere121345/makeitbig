extends RefCounted
## The note belongs to the previous opponent, even when the traveler
## advances. Show a real, still-owned reward only while its ID resolves.
const Ink := preload("workshop_style.gd")
const Card := preload("guardian_card.gd")
const Path := preload("res://src/systems/spire_path.gd")
const Tray := preload("res://src/presentation/result/reward_tray.gd")
const Traits := preload("res://src/presentation/facility/item_detail.gd")
const Stats := preload("res://src/presentation/facility/inscriptions.gd")
const Names := preload("res://src/localization/gear_names.gd")
const Gear := preload("res://src/presentation/side_gear.gd")


static func present(col: VBoxContainer, data: Dictionary, item: Dictionary, inspect: Callable) -> void:
	var run: Dictionary = data.last
	if run.is_empty() or run.tick==0:
		_first(col)
		return
	var hue := Ink.JADE if run.won else Ink.AMBER
	var paper := Ink.stripe(col,hue)
	paper.name = "SpireReceipt"
	var verdict := "Victory" if run.won else "Time up" if run.tick>=Path.ROUTES[run.id][3] else "Withdrew"
	var title := Ink.row(paper)
	Ink.label(title,col.tr("Last run  ·  %s")%col.tr(Path.ROUTES[run.id][0]),19)
	Ink.label(title,col.tr("%s  ·  %.2f s")%[col.tr(verdict),run.tick/30.],19,hue).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var panel := Ink.row(paper)
	var content := Ink.col(panel,1)
	if not item.is_empty() and run.won:
		var readable := PlayerReadableBuild.new()
		var link := _socket(panel,item,readable,56)
		link.name = "SpireTrophy"
		link.tooltip_text = col.tr("Inspect  ·  %s")%_name(col,item,readable)
		link.accessibility_name = link.tooltip_text
		link.pressed.connect(inspect)
		# Put the shortcut at the leading edge of the readout.
		panel.move_child(link,0)
	_result(content,run)
	if run.won:
		var xp := 400 if int(data.wins[run.id])==1 else 180
		Ink.label(content,col.tr("Equipment +1  ·  Study +1  ·  XP +%d")%xp,18,hue)
	Ink.label(paper,col.tr(Path.LINES[run.id] if run.won else run.note),18,Ink.PALE,true)


static func _result(content: VBoxContainer, run: Dictionary) -> void:
	var row := Ink.row(content,5)
	for i in [1,2,4]:
		Ink.emblem(row,run.kit[i],27)
	if run.first!="":
		var peak := Path.reading(run.peak,run.half)
		var first: String = run.first+(" / 2" if run.kit[5]=="twin" else "")
		if first!=peak:
			Ink.term(row,"FirstCast",first,Ink.DIM,20,"%s",HORIZONTAL_ALIGNMENT_CENTER)
			Ink.label(row,"→",19,Ink.DIM).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			Ink.term(row,"PeakCast",peak,Ink.GOLD,21,"%s",HORIZONTAL_ALIGNMENT_CENTER)
		else:
			Ink.term(row,"PeakCast",peak,Ink.GOLD,21,content.tr("Peak  %s"),HORIZONTAL_ALIGNMENT_CENTER)
	var numbers := "%s    %s"%[content.tr("Returns  %d")%run.loops,content.tr("Breaks  %d")%run.breaks]
	Ink.label(row,numbers,18,Ink.DIM).size_flags_horizontal = Control.SIZE_SHRINK_END


static func _first(col: VBoxContainer) -> void:
	var card := Ink.stripe(col,Ink.GOLD)
	card.name = "FirstSequence"
	Ink.label(card,col.tr("Iven’s first lesson"),22,Ink.GOLD)
	for step in [["steel","Land arrows to fill the charge meter."],
			["ink","When Mark lights up, seal the charge with Q."],
			["release","Loose string fires the seal for you. No Dash needed."]]:
		var row := Ink.row(card)
		Ink.emblem(row,step[0],29)
		Ink.label(row,col.tr(step[1]),18,Ink.PALE,true)


static func _name(parent: Control, item: Dictionary, readable: PlayerReadableBuild) -> String:
	var base: String = readable.item_registry.base_items[item.base_item_id].name
	return parent.tr(Names.title(item,base))


static func _socket(parent: Control, item: Dictionary, readable: PlayerReadableBuild, pixels: int) -> Tray.Pick:
	var socket := Tray.Pick.new()
	socket.selected = true
	socket.subject = Gear.icon(item.base_item_id)
	socket.traits = Traits.item_traits(item,readable.item_registry.affix_families)
	socket.custom_minimum_size = Vector2(pixels,pixels)
	socket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(socket)
	return socket


static func detail(col: VBoxContainer, data: Dictionary, item: Dictionary, close: Callable,
		inspect: Callable, equipped: bool) -> void:
	var readable := PlayerReadableBuild.new()
	var head := Ink.row(col)
	Ink.label(head,col.tr(Path.ROUTES[data.last.id][0]),26,Ink.GOLD)
	Ink.action(head,"CloseReward",col.tr("Back"),close)
	Card.new().mount(col,data.last.id,data.last)
	var row := Ink.row(col,16)
	var socket := _socket(row,item,readable,80)
	socket.focus_mode = Control.FOCUS_NONE
	socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Ink.col(row)
	Ink.label(title,_name(col,item,readable),23,Ink.PALE,true).name = "SpirePrizeName"
	var controls := Ink.row(title)
	Ink.label(controls,col.tr("Equipped" if equipped else "In bag"),18,Ink.DIM,true)
	Ink.action(controls,"ComparePrize",col.tr("Loadout" if equipped else "Compare at Loadout"),inspect)
	var properties := Stats.new()
	col.add_child(properties)
	properties.present(item,readable,socket.traits,true)
	Ink.rule(col)
	Ink.label(col,col.tr("Sequence used"),20,Ink.GOLD)
	var route := Ink.row(col,6)
	for part in data.last.kit:
		var slot := Ink.col(route)
		slot.alignment = BoxContainer.ALIGNMENT_BEGIN
		Ink.emblem(slot,part,48).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		Ink.label(slot,col.tr(Path.NAMES[part][0]),18,Ink.PALE,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
