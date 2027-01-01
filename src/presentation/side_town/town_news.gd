extends Control
## An illustrated bulletin for the latest visible change. The Journal owns
## the full record. Reading the bulletin never marks a conversation read.
signal dismissed
signal settings_requested
signal title_requested
signal journal_requested

const Frame := preload("res://src/presentation/result/result_engraving.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const Chronicle := preload("res://src/presentation/art/chronicle_art.gd")
const Dialogue := preload("res://src/presentation/town_dialogue.gd")
const GOLD := Color("f4c782")
const IVORY := Color("fff0d5")
const JADE := Color("79dcc9")
const CAPTION := Color("bdcfdf")
const RULE := Color("52718b80")
const RESIDENTS := ["mira","oren","taren","leia","mira"]
const REPORTS := [
	"I can keep the soup hot or the hall warm. Today it’s soup.",
	"That first load is stacked by the board. Dry wood, all of it.",
	"The sled came back twice today. I left the second load by the door.",
	"You can stay out all night now. You can still come home for supper.",
	"I took my gloves off to mend a coat. First time all winter."
]

const Notes := preload("res://src/presentation/road_notes.gd")
var _heading: Label
var profile: Label
var objective: Label
var status: Label
var settlement: Label
var progress: Label
var _close: Button
var _portrait: TextureRect
var _speaker: Label
var _comment: Label
var _record: Label
var _scene: TextureRect
var _recent: Label
var _body: Label
var _scroll: ScrollContainer
var _inbox: Label
var _talk: Label


func _init() -> void:
	name = "TownNewsOverlay"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color("020818c9")
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := Frame.folio()
	panel.name = "TownNewsFolio"
	panel.position = Vector2(128,48)
	panel.size = Vector2(1024,624)
	add_child(panel)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",10)
	panel.add_child(page)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation",20)
	page.add_child(heading)
	var title := _label(heading,"TownNewsTitle","Town News",28,GOLD)
	title.add_theme_font_override("font",Shell.ui_font())
	profile = _label(heading,"TownProfile","",20,CAPTION)
	profile.size_flags_horizontal = SIZE_EXPAND_FILL
	_close = UiKit.sized_button("Close","TownNewsClose",19)
	heading.add_child(_close)
	_close.pressed.connect(func(): dismissed.emit())
	_rule(page)
	var spread := HBoxContainer.new()
	spread.name = "TownNewsSpread"
	spread.add_theme_constant_override("separation",24)
	spread.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_child(spread)
	_build_brief(spread)
	_rule(spread, true)
	_build_news(spread)
	_rule(page)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",12)
	page.add_child(actions)
	var settings := UiKit.sized_button("Display and Sound F1","TownSettings",19)
	settings.pressed.connect(func(): settings_requested.emit())
	actions.add_child(settings)
	var title_action := UiKit.sized_button("Return to Title","ReturnToTitle",19)
	title_action.pressed.connect(func(): title_requested.emit())
	actions.add_child(title_action)
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	actions.add_child(spacer)
	var journal := UiKit.sized_button("Open Journal  [J]","TownNewsJournal",20)
	journal.pressed.connect(func(): journal_requested.emit())
	Shell.apply_primary_button(journal)
	journal.custom_minimum_size.x = 196
	actions.add_child(journal)
	_link_focus([_close,journal,settings,title_action])
	hide()


func _build_brief(spread: HBoxContainer) -> void:
	var left := VBoxContainer.new()
	left.name = "RangerBrief"
	left.custom_minimum_size.x = 352
	left.add_theme_constant_override("separation",9)
	spread.add_child(left)
	_scene = _picture(left,"TownBulletinArt",Vector2(352,176))
	_heading = _label(left,"TownObjectiveHeading","Current Target",18,GOLD)
	objective = _label(left,"TownNewsObjective","",22,IVORY,true)
	objective.add_theme_font_override("font",Shell.data_font())
	status = _label(left,"TownNewsStatus","",18,JADE,true)
	settlement = _label(left,"TownNewsSettlement","",18,CAPTION,true)
	progress = _label(left,"TownNewsProgress","",18,CAPTION,true)
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	left.add_child(space)
	_rule(left)
	_label(left,"TownHelp","A / D or click to walk\nTab to choose  ·  E to interact",18,CAPTION,true)


func _build_news(spread: HBoxContainer) -> void:
	_scroll = ScrollContainer.new()
	_scroll.name = "TownNewsScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.get_v_scroll_bar().focus_mode = FOCUS_NONE
	spread.add_child(_scroll)
	var story := VBoxContainer.new()
	story.add_theme_constant_override("separation",14)
	story.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(story)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	story.add_child(row)
	_portrait = _picture(row,"TownNewsPortrait",Vector2(88,110))
	_portrait.size_flags_vertical = SIZE_SHRINK_CENTER
	var quote := VBoxContainer.new()
	quote.size_flags_horizontal = SIZE_EXPAND_FILL
	quote.size_flags_vertical = SIZE_SHRINK_CENTER
	quote.add_theme_constant_override("separation",5)
	row.add_child(quote)
	_speaker = _label(quote,"TownNewsResident","",22,GOLD)
	_speaker.add_theme_font_override("font",Shell.ui_font())
	_comment = _label(quote,"TownNewsComment","",22,IVORY,true)
	_record = _label(story,"TownNewsRecord","",20,JADE,true)
	_rule(story)
	_recent = _label(story,"TownNewsRecent","",22,GOLD,true)
	_recent.add_theme_font_override("font",Shell.data_font())
	_body = _label(story,"TownNewsStory","",20,IVORY,true)
	_inbox = _label(story,"TownConversationsHeading","New conversations",18,GOLD)
	_talk = _label(story,"TownConversations","",19,CAPTION,true)


func report(stage: int, changes: Array, record: String, available: Array) -> void:
	var npc: String = RESIDENTS[stage]
	_speaker.text = Dialogue.NPC_NAMES[npc]
	_portrait.texture = Dialogue.portrait_for_line({"npc":npc}, "")
	_comment.text = REPORTS[stage]
	_record.text = record
	_record.visible = not record.is_empty()
	if changes.is_empty() or stage == 4:
		_scene.texture = Chronicle.scene("supper" if stage == 4 else "stool")
		_recent.text = "Outer heating restored" if stage == 4 else "Hearthside"
		_body.text = "Leia takes the watch. Mira has a seat by the door." if stage == 4 else ""
	else:
		var latest: Dictionary = changes.back()
		_scene.texture = Chronicle.observation(latest)
		_recent.text = String(latest.get("title","Around Hearthside"))
		_body.text = String(latest.get("text",latest.get("description","")))
	_body.visible = not _body.text.is_empty()
	var pending: Array[String] = []
	for entry: Dictionary in available:
		if not entry.get("is_read",false):
			pending.push_front("%s  ·  %s" % [tr(String(entry.get("npc_name",""))),tr(String(entry.get("title","")))])
	_inbox.visible = not pending.is_empty()
	_talk.visible = _inbox.visible
	_talk.text = "\n".join(pending)


func show_destination(notes: Notes) -> void:
	_heading.text = "Back home" if notes.home() else "Current Target"
	if notes.target.is_empty() or notes.home():
		return
	_recent.text = notes.place(notes.target)
	_body.text = notes.guidance()
	_body.show()
	if notes.immortal:
		_scene.texture = Chronicle.scene("spire")
	elif notes.target=="altar":
		_scene.texture = Chronicle.scene("ledger")


func open() -> void:
	show()
	_scroll.scroll_vertical = 0
	_close.grab_focus()


func navigate(key: Key) -> bool:
	match key:
		KEY_J:
			journal_requested.emit()
		KEY_PAGEUP, KEY_PAGEDOWN:
			_scroll.scroll_vertical += (1 if key == KEY_PAGEDOWN else -1)*maxi(80,int(_scroll.size.y)-40)
		KEY_HOME, KEY_END:
			_scroll.scroll_vertical = 0 if key == KEY_HOME else int(_scroll.get_v_scroll_bar().max_value)
		_:
			return false
	return true


static func _rule(parent: Control, upright := false) -> void:
	var rule := ColorRect.new()
	rule.color = RULE
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(1,0) if upright else Vector2(0,1)
	parent.add_child(rule)


static func _picture(parent: Control, id: String, extent: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.name = id
	art.custom_minimum_size = extent
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = TEXTURE_FILTER_NEAREST
	art.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art


static func _label(parent: Control, id: String, words: String, pixels: int, color: Color, wrapped := false) -> Label:
	var copy := UiKit.colored_label(words,pixels,color)
	copy.name = id
	copy.mouse_filter = MOUSE_FILTER_IGNORE
	if wrapped:
		copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(copy)
	return copy

static func _link_focus(buttons: Array[Button]) -> void:
	for index in buttons.size():
		var button := buttons[index]
		var previous := button.get_path_to(buttons[posmod(index - 1, buttons.size())])
		var next := button.get_path_to(buttons[(index + 1) % buttons.size()])
		button.focus_previous = previous
		button.focus_next = next
		button.focus_neighbor_top = previous
		button.focus_neighbor_bottom = next
		button.focus_neighbor_left = previous
		button.focus_neighbor_right = next
