extends VBoxContainer
## The selectors preview the exact saved kit. Studying a part unlocks
## its socket choice without silently replacing an equipped part.
const Links := preload("sequence_links.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const Ink := preload("workshop_style.gd")
const Path := preload("res://src/systems/spire_path.gd")
signal change_requested(key: String, value: String, origin: String)
var _icons: Array[TextureRect] = []


static func menu(parent: Control, key: String, width := 220) -> OptionButton:
	var picker := UiKit.picker()
	picker.name = key
	picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker.custom_minimum_size.x = width
	picker.fit_to_longest_item = false
	parent.add_child(picker)
	Ink.compact(picker,19,36)
	return picker


func mount(parent: VBoxContainer, data: Dictionary, compare: bool, open_test: Callable, change: Callable, selected := "") -> void:
	change_requested.connect(change)
	name = "SequenceBench"
	add_theme_constant_override("separation",4)
	size_flags_vertical = SIZE_EXPAND_FILL
	parent.add_child(self)
	var bar := Ink.row(self)
	var active := int(data.active)
	var kit: Array = data.kits[active]
	var hue := Ink.GOLD if active==0 else Ink.JADE
	Ink.label(bar,tr("Sequence  %s")%("A" if active==0 else "B"),25,hue).size_flags_horizontal = SIZE_SHRINK_BEGIN
	var style := Ink.sequence_name(kit)
	Ink.label(bar,tr(style),19,Ink.AMBER if style=="Broken link" else Ink.DIM).name = "SequenceName"
	Ink.action(bar,"compare",tr("Close test" if compare else "Test A / B"),open_test)
	Ink.action(bar,"kit",tr("Switch kit"),change_requested.emit.bind("kit","","kit"))
	for i in kit.size():
		Ink.rule(self,i==0)
		_slot(i,kit,data.owned)
	add_child(Links.new(_icons,kit))
	Ink.rule(self,true)
	var options := Path.research_options(data)
	if not options.is_empty():
		_research(options,data.study,selected)
	else:
		var advice := "All research complete. Try another sequence." if data.wins.has("loom") else "Clear Threefold Loom to choose a research project."
		var row := Ink.row(self)
		Ink.label(row,tr(advice),18,Ink.GOLD,true)
		Ink.label(row,tr("Study points  %d")%data.study,18,Ink.DIM).size_flags_horizontal = SIZE_SHRINK_END


# These are the active connections in a particular sequence. Leave the
# general description on the picker so the player can compare alternatives.
static func connection(kit: Array, index: int) -> String:
	var direct: bool = kit[2]=="release"
	var loop: bool = not direct and kit[3]=="crown"
	var pattern: bool = kit[1]!="ink"
	if index==1 and not pattern and loop and kit[2]=="echo":
		return "After a return, spend 10 charge to add a power of ten."
	if index==2:
		if kit[2]=="echo":
			if not pattern:
				return "Dash raises ten to the power stored by Mark."
			if kit[4]!="order":
				return "A pattern needs Turning path for Echo step."
			return "Dash uses the pattern to count the ↑ signs."
		if kit[2]=="fold" and not pattern:
			return "Fold step needs Pattern seal or Prism seal."
	if index==3 and direct:
		return "No Dash result to carry into the next cast."
	if index==4:
		if direct:
			return "No return until a step feeds the Crown."
		if kit[2]=="echo":
			if not pattern:
				return "Ember seal stacks powers on every path."
			if kit[4]=="order":
				return "The first Dash places 27 ↑ signs between two threes."
			return "Use Turning path to carry a pattern through Echo step."
		if not loop:
			return "Equip Crown of Return to keep folding."
	if index==5 and direct and kit[5]=="spring":
		return "No Dash to speed up with Loose string."
	return Path.NAMES[kit[index]][1]


func _slot(index: int, kit: Array, owned: Array) -> void:
	var equipped: String = kit[index]
	var row := Ink.row(self,12)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	var icon := Ink.emblem(row,equipped,48)
	_icons.append(icon)
	var inactive: bool = kit[2]=="release" and (index in [3,4] or (index==5 and kit[5]=="spring"))
	if inactive:
		icon.modulate = Color("adb5be")
	var panel := Ink.col(row,1)
	var top := Ink.row(panel)
	Ink.label(top,tr(Path.SOCKETS[index]),20,Ink.DIM if inactive else Ink.GOLD)
	var choices := menu(top,"Part"+str(index))
	for part in Path.PARTS[index]:
		if part not in owned:
			continue
		var position := choices.item_count
		choices.add_item(tr(Path.NAMES[part][0]))
		choices.set_item_metadata(position,part)
		choices.get_popup().set_item_tooltip(position,tr(Path.NAMES[part][1]))
		if equipped==part:
			choices.select(position)
	choices.accessibility_name = tr(Path.SOCKETS[index])
	choices.item_selected.connect(_equip.bind(choices))
	UiKit.set_action_disabled(choices, choices.item_count==1)
	if choices.disabled:
		choices.hide()
		var fixed := Ink.label(top,tr(Path.NAMES[equipped][0]),19,Ink.PALE)
		fixed.name = "Fixed"+str(index)
		fixed.custom_minimum_size = choices.custom_minimum_size
		fixed.size_flags_horizontal = SIZE_SHRINK_END
		fixed.mouse_filter = MOUSE_FILTER_STOP
		fixed.tooltip_text = tr("Win a fight or study another part to change this socket.")
	var line := connection(kit,index)
	choices.accessibility_description = tr(line)
	var copy := Ink.label(panel,tr(line),18,Ink.DIM,true)
	copy.name = "Effect"+str(index)


func _equip(index: int, choices: OptionButton) -> void:
	change_requested.emit("equip",choices.get_item_metadata(index),String(choices.name))


func _research(options: Array[String], study: int, selected: String) -> void:
	var row := Ink.row(self)
	var icon := Ink.emblem(row,options[0],48)
	var body := Ink.col(row,1)
	var head := Ink.row(body)
	Ink.label(head,tr("Study points  %d")%study,19,Ink.JADE)
	var list := menu(head,"Research",186)
	for part in options:
		list.add_item(tr(Path.NAMES[part][0]))
		list.set_item_metadata(list.item_count-1,part)
		list.get_popup().set_item_tooltip(list.item_count-1,tr(Path.NAMES[part][1]))
		if part==selected:
			list.select(list.item_count-1)
	var button := Ink.action(head,"Study",tr("Study  −2"),_study.bind(list))
	UiKit.set_action_disabled(button, study<2)
	button.tooltip_text = tr("Win a hunt or a Spire fight to earn one study point.")
	var caption := Ink.label(body,tr(Path.NAMES[options[0]][1]),18,Ink.PALE,true)
	caption.name = "StudyPreview"
	var alternate := Ink.label(body,"",18,Ink.GOLD,true)
	alternate.name = "StudySource"
	list.item_selected.connect(_preview.bind(list,icon,caption,alternate))
	_preview(list.selected,list,icon,caption,alternate)


func _preview(index: int, list: OptionButton, icon: TextureRect, caption: Label, alternate: Label) -> void:
	var key: String = list.get_item_metadata(index)
	icon.texture = Ink.Parts.emblem(key)
	caption.text = tr(Path.NAMES[key][1])
	icon.tooltip_text = tr(Path.NAMES[key][0])+"\n"+caption.text
	alternate.text = ""
	for site in Path.ROADS:
		if key in Path.REWARDS[site]:
			alternate.text = tr("Free on first clear  ·  %s")%tr(Path.ROUTES[site][0])
			break


func _study(list: OptionButton) -> void:
	change_requested.emit("study",list.get_item_metadata(list.selected),"Research")
