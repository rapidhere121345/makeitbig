extends HBoxContainer
## Stops come from the contract, not the seed. Random stretches are only
## chosen on departure, and other scenery can appear between the stops.
const Dispatch := preload("res://src/presentation/contract/dispatch_art.gd")
const Icons := preload("res://src/presentation/art/enamel_icons.gd")
const GOLD := Color("ffd897")
const INK := Color("a9c2d5")
const IVORY := Color("fff5de")
const JADE := Color("87e1cb")
var _road := VBoxContainer.new()
var _content := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _init() -> void:
	name = "RouteBook"
	add_theme_constant_override("separation",24)
	texture_filter = TEXTURE_FILTER_NEAREST
	_road.name = "Waypoints"
	_road.custom_minimum_size.x = 310
	_road.add_theme_constant_override("separation",8)
	add_child(_road)
	_scroll.name = "ReadingScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.focus_mode = FOCUS_ALL
	add_child(_scroll)
	_content.name = "Details"
	_content.size_flags_horizontal = SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation",9)
	_scroll.add_child(_content)


static func has_clock(route: Dictionary) -> bool:
	for room: Dictionary in route.get("room_sequence",[]):
		if room.get("objective_id","")=="timed_break":
			return true
	return "timed_break" in route.get("room_template",{}).get("objective_ids",[])


static func clock_note() -> String:
	return "Optional  ·  Clear the pack in %d s when the clock appears. Loot stays the same." % EarlyCampaignRegistry.SPEED_GOAL_SECONDS


func present(registry: EarlyCampaignRegistry, id: String, title: String, story: String, objectives: String,
		risk: String, rewards: String, progress: String) -> void:
	for group in [_road,_content]:
		for child in group.get_children():
			group.remove_child(child)
			child.queue_free()
	_scroll.scroll_vertical = 0
	var definition := registry.get_node(id)
	var rooms: Array = definition.get("room_sequence",[])
	var rolled := rooms.is_empty()
	var stops: Array = definition.get("room_template",{}).get("layout_ids",[]).duplicate()
	if not rolled:
		stops.clear()
		for leg in rooms:
			stops.append(leg.layout_id)
	if stops.is_empty():
		stops.append("snowbound_road")
	var head := _line(_road,"Possible scenery" if rolled else "Known stops",18,INK)
	head.name = "RouteType"
	for place: String in stops:
		var copy: String = registry.layout_info(place).get("display_name","Snowbound Road")
		var view := Dispatch.postcard(place,copy,66)
		_road.add_child(view)
	_line(_content,title,28,IVORY)
	_line(_content,story,20,INK)
	var goals := objectives.split("\n",false,1)
	_section("contract",goals[0] if goals.size()>1 else "Combat Objectives")
	_line(_content,goals[1] if goals.size()>1 else objectives,22,IVORY)
	if has_clock(definition):
		_line(_content,clock_note(),18,INK)
	if not risk.is_empty():
		_line(_content,risk,18,Color("ffb997"))
	_section("cache","Rewards")
	var receipt := _line(_content,rewards,20,GOLD)
	receipt.name = "RouteAndRewards"
	if not progress.is_empty():
		receipt.text += "\n" + progress
	receipt.add_theme_constant_override("line_spacing",4)


func _line(parent: Container, copy: String, pixels: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.mouse_filter = MOUSE_FILTER_IGNORE
	if pixels >= 28:
		label.theme_type_variation = "DisplayLabel"
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_constant_override("line_spacing",2)
	label.add_theme_color_override("font_color",ink)
	parent.add_child(label)
	return label


func _section(kind: String, caption: String) -> void:
	var rule := ColorRect.new()
	rule.custom_minimum_size.y = 1
	rule.color = Color("62503b")
	_content.add_child(rule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	_content.add_child(row)
	var icon := TextureRect.new()
	icon.texture = Icons.get_icon(kind)
	icon.custom_minimum_size = Vector2(32,32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.add_child(icon)
	var label := _line(row,caption,22,JADE)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
