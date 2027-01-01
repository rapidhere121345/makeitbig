class_name StoryScreen
extends Control
## An illustrated winter chronicle: ink-blue steel folios, candle-gold selection
## cues, resident portraits, and fixed-page reading without scrolling lists.

signal closed
signal patrol_requested
signal entry_read(entry_id: String)

const Prose := preload("res://src/presentation/chronicle_prose.gd")
const Frame := preload("res://src/presentation/result/result_engraving.gd")
const StoryProgressionScript = preload("res://src/systems/story_progression.gd")
const ShellTheme = preload("res://src/presentation/shell_theme.gd")
const TownDialogueScript = preload("res://src/presentation/town_dialogue.gd")
const Glyphs := preload("res://src/presentation/hud_pixel_art.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const TAB_ICONS := {"Target": "contract", "Dialogue": "talk", "Journal": "journal", "Daily Life": "gate", "Field Notes":"star"}
const RoadNotes := preload("res://src/presentation/road_notes.gd")
const FieldNotes := preload("res://src/presentation/field_notes.gd")
const FIELD_TAB := 4
const StoryLights := preload("res://src/presentation/story_lights.gd")
const Chronicle := preload("res://src/presentation/art/chronicle_art.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")

const OBJECTIVE_HINTS := {
	"clear_outer_road": "Choose First Hunt at the East Gate.",
	"learn_priority_and_dodge": "Shoot the mage first. Dodge through the raider’s charge.",
	"compare_first_real_find": "Select a piece in your bag to see how it changes your shot.",
	"inspect_growth_report": "Fire a test shot at Iven’s Range. Change one setting and watch the curve.",
	"choose_targeted_contract": "Check the rewards at the Contract Board before you leave.",
	"make_keep_or_salvage_choice": "Preview a change at the Tempering Anvil. Salvage spare gear in Loadout.",
	"challenge_threshold_colossus": "At the East Gate, choose the Colossus. Watch the floor before it strikes.",
	"configure_first_auto": "See how the proxy chooses a target and keeps its distance.",
	"finish_contemporary_recovery": "Choose First Delivery. See how the proxy handles a Tusk Raider.",
	"chapter_one_epilogue": "The old road is open. The next hunts await at the Contract Board.",
}
const TABS: Array[String] = ["Target", "Dialogue", "Journal", "Daily Life"]
const LIST_PAGE_SIZE := 4
const TOWN_PAGE_SIZE := 4
const TITLE_FONT_SIZE := 28
const BODY_FONT_SIZE := 22
const NOTE_FONT_SIZE := 18

const INK_STEEL_RAIL := Color("0d1620cc")
const INK_STEEL_WELL := Color("0a131cd8")
const INK_STEEL_CARD := Color("121e2aa6")
const INK_STEEL_HOVER := Color("1b2b3ce3")
const INK_STEEL_SELECTED := Color("203244f2")
const INK_STEEL_QUIET := Color("0c141d66")
const INK_STEEL_DISABLED := Color("09101788")
const CANDLE_GOLD := Color("e6ba73")
const CANDLE_GOLD_SOFT := Color("c49654")
const CANDLE_GOLD_EDGE := Color("b88b4aa6")
const IVORY_BODY := Color("f0e6d2")
const IVORY_BRIGHT := Color("fff2d6")
const SLATE_SECONDARY := Color("a8bccd")
const SLATE_RULE := Color("5a738a7a")
const JADE_PROVEN := Color("68ccb8")
const JADE_EDGE := Color("4ea896a6")

var progression: StoryProgression

var _state: Dictionary = {}
var _saved_story: Dictionary = {}
var _progress_snapshot: Dictionary = {}
var _root: Control
var _title_label: Label
var _objective_label: Label
var _tab_row: VBoxContainer
var _body: VBoxContainer
var _tab := 0
var _notes := RoadNotes.new({})
var _site := ""
var _conversation_id := ""
var _conversation_page := 0
var _conversation_list_page := 0
var _conversation_filter := ""
var _conversation_unread_only := true
var _journal_unread_only := true
var _return_focus: WeakRef
var _journal_id := ""
var _journal_page := 0
var _journal_list_page := 0
var _town_page := 0


func _init(story_progression: StoryProgression = null) -> void:
	progression = story_progression if story_progression != null else StoryProgressionScript.new()


func _ready() -> void:
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and not is_ancestor_of(owner):
		_return_focus = weakref(owner)
	custom_minimum_size = Vector2(1280, 720)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ShellTheme.create()
	ShellTheme.add_backdrop(self, "sanctuary")
	_build()
	if not _state.is_empty():
		_select_latest_entries()
		_clamp_selections()
		_rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _body != null and not _state.is_empty():
		# Rebuild after the translation notification has crossed the tree. Otherwise
		# the newly wrapped labels can set the entire folio to their zero-width height.
		_rebuild.call_deferred()


func present(progress_snapshot: Dictionary, saved_story: Dictionary, journey: Dictionary = {}) -> void:
	_notes = RoadNotes.new(journey)
	_site = _notes.target if not _notes.target.is_empty() else "patrol"
	if _notes.count>0 or _notes.immortal:
		_tab = FIELD_TAB
	elif _tab==FIELD_TAB:
		_tab = 0
	_progress_snapshot = progress_snapshot.duplicate(true)
	_saved_story = progression.normalize_saved_story(saved_story)
	_state = progression.evaluate(_progress_snapshot, _saved_story)
	if _body == null:
		return
	show()
	_select_latest_entries()
	_clamp_selections()
	_rebuild("reading")


func current_state() -> Dictionary:
	return _state.duplicate(true)


func saved_story() -> Dictionary:
	return _saved_story.duplicate(true)


func _build() -> void:
	_root = Control.new()
	_root.name = "StoryScreenRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var margin := MarginContainer.new()
	margin.name = "CodexMargins"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_root.add_child(margin)
	var column := VBoxContainer.new()
	column.name = "CodexColumn"
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var heading := HBoxContainer.new()
	heading.name = "CodexHeading"
	heading.add_theme_constant_override("separation", 16)
	column.add_child(heading)
	var title_block := VBoxContainer.new()
	title_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_block.add_theme_constant_override("separation", 4)
	heading.add_child(title_block)
	_title_label = _label("Chronicle  ·  Act I  ·  Remaining Warmth", TITLE_FONT_SIZE, IVORY_BRIGHT)
	_title_label.name = "StoryTitle"
	_title_label.theme_type_variation = "DisplayLabel"
	title_block.add_child(_title_label)
	_objective_label = _label("", NOTE_FONT_SIZE, SLATE_SECONDARY)
	_objective_label.name = "CurrentObjective"
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_block.add_child(_objective_label)
	var close := _button("Close Esc", "CloseStory", NOTE_FONT_SIZE)
	close.custom_minimum_size = Vector2(134, 44)
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_style_chrome_button(close)
	close.pressed.connect(_emit_closed)
	heading.add_child(close)

	var workspace := HBoxContainer.new()
	workspace.name = "CodexWorkspace"
	workspace.add_theme_constant_override("separation", 14)
	workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(workspace)

	_tab_row = VBoxContainer.new()
	_tab_row.name = "StoryTabs"
	_tab_row.custom_minimum_size = Vector2(168, 0)
	_tab_row.add_theme_constant_override("separation", 8)
	workspace.add_child(_tab_row)
	var tab_caption := _label("Chapter", NOTE_FONT_SIZE, SLATE_SECONDARY)
	tab_caption.name = "ChapterCaption"
	_tab_row.add_child(tab_caption)
	for index in range(TABS.size()):
		var tab := _make_tab(TABS[index])
		tab.name = "StoryTab_%s" % TABS[index]
		tab.custom_minimum_size = Vector2(164, 58)
		tab.pressed.connect(_select_tab.bind(index))
		_tab_row.add_child(tab)

	var book_panel := Frame.folio(false)
	book_panel.name = "StoryBook"
	book_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.add_child(book_panel)
	var book_margin := MarginContainer.new()
	book_margin.add_theme_constant_override("margin_left", 22)
	book_margin.add_theme_constant_override("margin_right", 22)
	book_margin.add_theme_constant_override("margin_top", 16)
	book_margin.add_theme_constant_override("margin_bottom", 16)
	book_panel.add_child(book_margin)
	_body = VBoxContainer.new()
	_body.name = "StoryBody"
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	book_margin.add_child(_body)


func _make_tab(text_value: String) -> Button:
	var button := _button("Objective" if text_value == "Target" else text_value, "StoryTab", BODY_FONT_SIZE)
	button.icon = Glyphs.texture("talk") if text_value == "Dialogue" else Enamel.get_icon(TAB_ICONS[text_value])
	button.expand_icon = true
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_constant_override("h_separation", 9)
	button.add_theme_constant_override("icon_max_width", 30)
	button.toggle_mode = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return button


func _select_tab(index: int) -> void:
	_tab = clampi(index,0,TABS.size()-1 if _notes.pages.is_empty() else FIELD_TAB)
	_clamp_selections()
	_rebuild("reading")


func _emit_closed() -> void:
	hide()
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and is_ancestor_of(owner):
		owner.release_focus()
	var previous = _return_focus.get_ref() if _return_focus != null else null
	if is_instance_valid(previous) and previous.is_inside_tree() and previous.is_visible_in_tree():
		previous.grab_focus()
	closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if key == KEY_ESCAPE:
		_emit_closed()
	elif key==KEY_P and not _notes.pages.is_empty():
		get_viewport().set_input_as_handled()
		patrol_requested.emit()
		return
	elif key in [KEY_E, KEY_PAGEUP, KEY_PAGEDOWN] and _tab==FIELD_TAB:
		var page := _notes.pages.find(_site) + (-1 if key==KEY_PAGEUP else 1)
		if page>=0 and page<_notes.pages.size():
			_show_site(_notes.pages[page])
	elif key in [KEY_E, KEY_PAGEUP, KEY_PAGEDOWN] and _tab in [1, 2]:
		var detail := find_child("ConversationDetail" if _tab == 1 else "JournalDetail", true, false)
		if detail != null:
			var next := detail.find_child("NextPage", true, false) as Button
			var read := detail.find_child("ReadConversation" if _tab == 1 else "ReadJournal", true, false) as Button
			var previous := detail.find_child("PreviousPage", true, false) as Button
			if key == KEY_PAGEUP:
				if _can_focus(previous): previous.pressed.emit()
			elif _can_focus(next):
				next.pressed.emit()
			elif key == KEY_E and _can_focus(read):
				read.pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _rebuild(focus_target: String = "") -> void:
	var owner := get_viewport().gui_get_focus_owner()
	var focus_path := get_path_to(owner) if owner != null and is_ancestor_of(owner) else NodePath("")
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var objective: Dictionary = _state.get("current_objective", {})
	_sync_notes_tab()
	_title_label.text = "Chronicle  ·  Act I  ·  Remaining Warmth"
	if _tab==FIELD_TAB:
		_title_label.text = "Chronicle  ·  The Silent Spire" if _site in RoadNotes.Spire.ROUTES or _site=="home" else "Chronicle  ·  Act II  ·  Farther Along"
	_objective_label.visible = _tab in [1,2,3]
	_objective_label.text = String(objective.get("text", "Complete the Starting Exercises"))
	for index in range(TABS.size()):
		var button := _tab_row.get_node("StoryTab_%s" % TABS[index]) as Button
		button.set_pressed_no_signal(index == _tab)
		var unread := 0
		if index in [1, 2]:
			var entries: Array = _state.get("available_conversations" if index == 1 else "journal_entries", [])
			unread = _unread_count(entries)
			button.text = "%s\nUnread %d" % [TABS[index], unread]
		_style_tab(button, index == _tab, unread)
	match _tab:
		0: _render_objective()
		1: _render_conversations()
		2: _render_journal()
		3: _render_town()
		FIELD_TAB:
			var book := FieldNotes.new()
			_body.add_child(book)
			book.present(_notes,_site)
			book.page_selected.connect(_show_site)
			book.patrol_requested.connect(patrol_requested.emit)
	if focus_target != "reading" and not focus_path.is_empty():
		var replacement := get_node_or_null(focus_path) as Control
		if _can_focus(replacement):
			replacement.grab_focus()
			return
	_focus_reading()


func _can_focus(control: Control) -> bool:
	return control != null and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE \
		and (not control is BaseButton or not control.disabled)


func _sync_notes_tab() -> void:
	var button := _tab_row.get_node_or_null("StoryTab_Field") as Button
	var first := _tab_row.get_node("StoryTab_Target") as Button
	first.text = "Act I" if not _notes.target.is_empty() else "Objective"
	if _notes.pages.is_empty():
		if button:
			button.free()
		return
	if not button:
		button = _make_tab("Field Notes")
		button.name = "StoryTab_Field"
		button.custom_minimum_size = Vector2(164,58)
		button.pressed.connect(_select_tab.bind(FIELD_TAB))
		_tab_row.add_child(button)
	button.set_pressed_no_signal(_tab==FIELD_TAB)
	_style_tab(button,_tab==FIELD_TAB,0)


func _show_site(site: String) -> void:
	if site not in _notes.pages:
		return
	_site = site
	_rebuild("reading")


func _focus_reading() -> void:
	if _tab==FIELD_TAB:
		var current := _body.find_child("Visit_"+_site,true,false) as Button
		if _can_focus(current):
			current.grab_focus()
			return
	var detail := find_child("ConversationDetail" if _tab == 1 else "JournalDetail", true, false)
	if _tab in [1, 2] and detail != null:
		for node_name: String in ["NextPage", "ReadConversation", "ReadJournal", "PreviousPage"]:
			var control := detail.find_child(node_name, true, false) as Control
			if _can_focus(control):
				control.grab_focus()
				return
	var fallback := find_child("ConversationUnreadFilter" if _tab == 1 else "JournalUnreadFilter", true, false) as Control
	if not _can_focus(fallback): fallback = find_child("CloseStory", true, false) as Control
	if _can_focus(fallback): fallback.grab_focus()


func _render_objective() -> void:
	var objective: Dictionary = _state.get("current_objective", {})
	var spread := HBoxContainer.new()
	spread.name = "ObjectiveSpread"
	spread.size_flags_vertical = Control.SIZE_FILL
	spread.add_theme_constant_override("separation", 26)
	_body.add_child(spread)

	var prose_col := VBoxContainer.new()
	prose_col.name = "ObjectiveProseColumn"
	prose_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prose_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prose_col.size_flags_stretch_ratio = 1.38
	prose_col.add_theme_constant_override("separation", 10)
	spread.add_child(prose_col)

	var goal_id := String(objective.get("id", ""))
	prose_col.add_child(_chapter_heading("Chapter complete" if goal_id == "chapter_one_epilogue" else "Chapter Objective"))
	var headline := _label(String(objective.get("text", "")), TITLE_FONT_SIZE, IVORY_BRIGHT)
	headline.name = "ObjectiveHeadline"
	headline.theme_type_variation = "DisplayLabel"
	prose_col.add_child(headline)
	var source := String(objective.get("text", ""))
	headline.resized.connect(_balance_headline.bind(headline, source))
	if OBJECTIVE_HINTS.has(goal_id):
		var message := String(OBJECTIVE_HINTS[goal_id])
		if goal_id=="chapter_one_epilogue" and not _notes.target.is_empty():
			message = "Open Field Notes for your next route." if not _notes.home() else "Field Notes now holds the story of your return."
		var guidance := _note_label(message)
		guidance.name = "ObjectiveGuidance"
		prose_col.add_child(guidance)

	var journals: Array = _state.get("journal_entries", [])
	if not journals.is_empty():
		var latest: Dictionary = journals[journals.size() - 1]
		var pages: Array = latest.get("pages", [])
		if not pages.is_empty():
			prose_col.add_child(_v_spacer(6))
			prose_col.add_child(_ink_rule(true))
			prose_col.add_child(_v_spacer(4))
			var excerpt_head := HBoxContainer.new()
			excerpt_head.add_theme_constant_override("separation", 12)
			prose_col.add_child(excerpt_head)
			var excerpt_title := _label(String(latest.get("title", "Journal")), BODY_FONT_SIZE, CANDLE_GOLD)
			excerpt_title.name = "LatestJournalTitle"
			excerpt_head.add_child(excerpt_title)
			var entry_type := String(latest.get("entry_type", ""))
			if not entry_type.is_empty():
				var type_label := _note_label(entry_type)
				type_label.autowrap_mode = TextServer.AUTOWRAP_OFF
				type_label.size_flags_horizontal = Control.SIZE_SHRINK_END
				type_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				excerpt_head.add_child(type_label)
			var excerpt := _reading_label(String(pages[0]), IVORY_BODY)
			excerpt.add_theme_constant_override("line_spacing", 9)
			prose_col.add_child(excerpt)
			prose_col.add_child(_v_spacer(8))
			var open_latest := _button("Open entry", "OpenLatestJournal", NOTE_FONT_SIZE)
			open_latest.custom_minimum_size = Vector2(174, 44)
			open_latest.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			_style_chrome_button(open_latest, true)
			open_latest.pressed.connect(_open_journal.bind(latest))
			prose_col.add_child(open_latest)

	var side_col := VBoxContainer.new()
	side_col.name = "ObjectivePlateColumn"
	side_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_col.size_flags_stretch_ratio = 1.0
	side_col.add_theme_constant_override("separation", 10)
	spread.add_child(side_col)

	side_col.add_child(_illustrated_plate(
		_story_art(journals.back() if not journals.is_empty() else {}, 0),
		"ObjectiveIllustration",
		Vector2(300, 180)
	))

	var unread_stack := VBoxContainer.new()
	unread_stack.name = "ObjectiveUnreadStack"
	unread_stack.add_theme_constant_override("separation", 8)
	side_col.add_child(unread_stack)
	for index in [1, 2]:
		var entries: Array = _state.get("available_conversations" if index == 1 else "journal_entries", [])
		var count := _unread_count(entries)
		var caption := "Browse dialogue" if index == 1 else "Browse journal"
		if count:
			caption = ("Read conversations   ·   %d new" if index == 1 else "Read journal   ·   %d new") % count
		var unread := _button(caption, "OpenUnread_%d" % index, NOTE_FONT_SIZE)
		unread.alignment = HORIZONTAL_ALIGNMENT_LEFT
		unread.custom_minimum_size = Vector2(220, 44)
		_style_chrome_button(unread, count > 0, count == 0)
		unread.pressed.connect(func():
			if index == 1:
				_conversation_filter = ""
				_conversation_unread_only = count > 0
			else:
				_journal_unread_only = count > 0
			_select_latest_entries()
			_select_tab(index)
		)
		unread_stack.add_child(unread)

	var changes: Array = _state.get("town_changes", [])
	if not changes.is_empty():
		var latest_change: Dictionary = changes[changes.size() - 1]
		side_col.add_child(_v_spacer(2))
		side_col.add_child(_ink_rule(true))
		var town_note := VBoxContainer.new()
		town_note.name = "ObjectiveHamletNote"
		town_note.add_theme_constant_override("separation", 4)
		side_col.add_child(town_note)
		town_note.add_child(_chapter_heading("Around Hearthside"))
		var change_title := _page_label(String(latest_change.get("title", "")), NOTE_FONT_SIZE, IVORY_BODY)
		town_note.add_child(change_title)
		var change_desc := _note_label(String(latest_change.get("description", "")))
		town_note.add_child(change_desc)

	if not journals.is_empty():
		var lights := StoryLights.new()
		_body.add_child(lights)
		lights.show_lights(journals)
		lights.open_entry.connect(_open_journal)


func _open_journal(entry: Dictionary) -> void:
	_journal_unread_only = false
	_select_entry(entry, false)
	_select_tab(2)


# A centred break keeps the final word of a long heading off its own line.
# Reuse native word wrapping when a direct break cannot fit the copy.
func _balance_headline(label: Label, source: String) -> void:
	if label.size.x < 10.0:
		return
	var text := tr(source)
	var font := label.get_theme_font("font")
	var best := text
	var span := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FONT_SIZE).x
	if span > label.size.x:
		for index in text.length():
			if text[index] != " ":
				continue
			var left := text.left(index)
			var right := text.substr(index + 1)
			var width := maxf(font.get_string_size(left, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FONT_SIZE).x,
				font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FONT_SIZE).x)
			if width < span and width <= label.size.x:
				span = width
				best = left + "\n" + right
	if best != label.text:
		label.text = best


func _render_conversations() -> void:
	var conversations := _filtered_conversations()
	var selected := _find_by_id(conversations, _conversation_id)
	var split := HBoxContainer.new()
	split.name = "ConversationSplit"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	_body.add_child(split)

	var rail := PanelContainer.new()
	rail.name = "ConversationIndexRail"
	rail.custom_minimum_size.x = 368
	rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail.add_theme_stylebox_override("panel", _rail_style())
	split.add_child(rail)

	var list := VBoxContainer.new()
	list.name = "ConversationList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	rail.add_child(list)
	list.add_child(_chapter_heading("Companions"))
	_add_person_filter(list)
	_add_unread_filter(list, true)
	list.add_child(_ink_rule(true))
	if conversations.is_empty():
		var message := "No one is available to talk right now." if (_state.get("available_conversations", []) as Array).is_empty() else "This resident has no unread dialogue. Switch characters or disable Unread Only to review."
		if _conversation_filter.is_empty() and not (_state.get("available_conversations", []) as Array).is_empty():
			message = "All available dialogue has been heard. Disable Unread Only to review."
		list.add_child(_v_spacer(6))
		list.add_child(_reading_label(message, SLATE_SECONDARY))
		return
	var page_count := _page_count(conversations.size(), LIST_PAGE_SIZE)
	_conversation_list_page = clampi(_conversation_list_page, 0, page_count - 1)
	var start := _conversation_list_page * LIST_PAGE_SIZE
	for index in range(start, mini(start + LIST_PAGE_SIZE, conversations.size())):
		var conversation: Dictionary = conversations[index]
		var button := _entry_button("Conversation_%s" % String(conversation.id))
		var is_read := bool(conversation.get("is_read", false))
		var is_selected := String(conversation.id) == _conversation_id
		button.icon = TownDialogueScript.portrait_for_line(conversation, "")
		button.add_theme_constant_override("icon_max_width", 32)
		button.text = tr(String(conversation.npc_name)) + "  ·  " + tr(String(conversation.title))
		button.tooltip_text = button.text + "  ·  " + tr("Read" if is_read else "Unread")
		button.set_pressed_no_signal(is_selected)
		_style_entry_button(button, is_selected, is_read)
		button.pressed.connect(func():
			_select_entry(conversation, true)
			_rebuild("reading")
		)
		list.add_child(button)
	list.add_child(_flex_spacer())
	_add_page_controls(list, _conversation_list_page, page_count, func(page: int):
		_select_entry(conversations[page * LIST_PAGE_SIZE], true)
		_rebuild()
	, "Dialogue Index", false)

	var detail_margin := MarginContainer.new()
	detail_margin.name = "ConversationDetailMargin"
	detail_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_margin.add_theme_constant_override("margin_left", 14)
	detail_margin.add_theme_constant_override("margin_right", 8)
	detail_margin.add_theme_constant_override("margin_top", 4)
	detail_margin.add_theme_constant_override("margin_bottom", 4)
	split.add_child(detail_margin)

	var detail := VBoxContainer.new()
	detail.name = "ConversationDetail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 10)
	detail_margin.add_child(detail)

	var header := _label(
		String(selected.get("title", "")),
		TITLE_FONT_SIZE,
		IVORY_BRIGHT
	)
	header.name = "ConversationTitle"
	header.theme_type_variation = "DisplayLabel"
	detail.add_child(header)

	var pages: Array = selected.get("pages", [])
	_conversation_page = clampi(_conversation_page, 0, maxi(0, pages.size() - 1))
	var current_line := String(pages[_conversation_page])
	var line_parts := TownDialogueScript.speaker_line(selected, current_line)
	var portrait_tex := TownDialogueScript.portrait_for_line(selected, current_line)
	var resident := String(line_parts.speaker) != "Wanderer"

	var scene := _illustrated_plate(_story_art(selected, _conversation_page), "ConversationIllustration", Vector2(0, 54))
	scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(scene)

	var reading_row := HBoxContainer.new()
	reading_row.name = "ConversationReadingRow"
	reading_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	reading_row.add_theme_constant_override("separation", 22)
	detail.add_child(reading_row)

	var portrait_col := VBoxContainer.new()
	portrait_col.name = "ConversationPortraitColumn"
	portrait_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait_col.add_theme_constant_override("separation", 8)
	reading_row.add_child(portrait_col)

	var portrait_frame := PanelContainer.new()
	portrait_frame.name = "ConversationPortraitFrame"
	portrait_frame.add_theme_stylebox_override("panel", _portrait_well_style(resident))
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_col.add_child(portrait_frame)

	var portrait := TextureRect.new()
	portrait.name = "ConversationPortrait"
	portrait.custom_minimum_size = Vector2(128, 160)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait.texture = portrait_tex
	portrait_frame.add_child(portrait)

	var speaker_caption := _page_label(
		String(line_parts.speaker),
		NOTE_FONT_SIZE,
		CANDLE_GOLD if resident else SLATE_SECONDARY
	)
	speaker_caption.name = "ConversationSpeakerCaption"
	speaker_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_col.add_child(speaker_caption)

	var reading := VBoxContainer.new()
	reading.name = "ConversationReading"
	reading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reading.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reading.add_theme_constant_override("separation", 10)
	reading_row.add_child(reading)
	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 12)
	reading.add_child(meta_row)
	var speaker_id := TownDialogueScript.portrait_id_for_line(selected, current_line)
	var role := _note_label(String(TownDialogueScript.NPC_ROLES.get(speaker_id, "Ranger")))
	role.name = "ConversationSpeakerRole"
	meta_row.add_child(role)
	var is_entry_read := bool(selected.get("is_read", false))
	var status := _page_label("Read · Available to Review" if is_entry_read else "Unread", NOTE_FONT_SIZE, JADE_PROVEN if is_entry_read else CANDLE_GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	status.size_flags_horizontal = Control.SIZE_SHRINK_END
	meta_row.add_child(status)
	reading.add_child(_ink_rule(true))
	var speech := _reading_label(String(line_parts.speech), IVORY_BODY)
	speech.name = "ConversationSpeech"
	speech.add_theme_constant_override("line_spacing", 6)
	speech.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speech.custom_minimum_size.y = 110
	reading.add_child(speech)

	detail.add_child(_ink_rule(true))
	var footer := _add_page_controls(detail, _conversation_page, pages.size(), func(page: int):
		_conversation_page = page
		_rebuild()
	, "Page", true)
	_add_read_completion(footer, selected, _conversation_page, true)


func _filtered_conversations() -> Array:
	var result: Array = []
	for conversation: Dictionary in _state.get("available_conversations", []):
		if not _conversation_filter.is_empty() and String(conversation.npc) != _conversation_filter:
			continue
		if not _conversation_unread_only or not bool(conversation.get("is_read", false)):
			result.append(conversation)
	return result


func _add_person_filter(parent: Node) -> void:
	var filter := UiKit.picker()
	filter.name = "ConversationPersonFilter"
	filter.custom_minimum_size.y = 42
	filter.add_theme_font_size_override("font_size", NOTE_FONT_SIZE)
	filter.add_theme_color_override("font_color", IVORY_BODY)
	filter.add_theme_color_override("font_hover_color", IVORY_BRIGHT)
	filter.add_theme_stylebox_override("normal", _chrome_button_style(INK_STEEL_WELL, SLATE_RULE, 1, SLATE_RULE))
	filter.add_theme_stylebox_override("hover", _chrome_button_style(INK_STEEL_HOVER, CANDLE_GOLD_SOFT, 2, CANDLE_GOLD_EDGE))
	filter.add_theme_stylebox_override("pressed", _chrome_button_style(INK_STEEL_SELECTED, CANDLE_GOLD, 3, CANDLE_GOLD))
	filter.add_theme_stylebox_override("focus", _focus_box())
	filter.add_item("All Characters")
	var ids: Array[String] = [""]
	var available := {}
	for conversation: Dictionary in _state.get("available_conversations", []):
		available[String(conversation.npc)] = true
	for npc: String in TownDialogueScript.NPC_NAMES:
		if not available.has(npc): continue
		ids.append(npc)
		filter.add_item(String(TownDialogueScript.NPC_NAMES[npc]))
	filter.select(maxi(0, ids.find(_conversation_filter)))
	filter.item_selected.connect(func(index: int):
		_conversation_filter = ids[index]
		_conversation_id = ""
		_clamp_selections()
		_rebuild()
	)
	parent.add_child(filter)


func _render_journal() -> void:
	var entries := _filtered_journals()
	var selected := _find_by_id(entries, _journal_id)
	var split := HBoxContainer.new()
	split.name = "JournalSplit"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	_body.add_child(split)

	var rail := PanelContainer.new()
	rail.name = "JournalIndexRail"
	rail.custom_minimum_size.x = 368
	rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail.add_theme_stylebox_override("panel", _rail_style())
	split.add_child(rail)

	var list := VBoxContainer.new()
	list.name = "JournalList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	rail.add_child(list)
	list.add_child(_chapter_heading("Record Index"))
	_add_unread_filter(list, false)
	list.add_child(_ink_rule(true))
	if entries.is_empty():
		var message := "No journal entries yet. Entries are recorded automatically after combat; reading is optional." if (_state.get("journal_entries", []) as Array).is_empty() else "All available journal entries have been read. Disable Unread Only to review."
		list.add_child(_v_spacer(6))
		list.add_child(_reading_label(message, SLATE_SECONDARY))
		return
	var page_count := _page_count(entries.size(), LIST_PAGE_SIZE)
	_journal_list_page = clampi(_journal_list_page, 0, page_count - 1)
	var start := _journal_list_page * LIST_PAGE_SIZE
	for index in range(start, mini(start + LIST_PAGE_SIZE, entries.size())):
		var entry: Dictionary = entries[index]
		var button := _entry_button("JournalEntry_%s" % String(entry.id))
		var is_read := bool(entry.get("is_read", false))
		var is_selected := String(entry.id) == _journal_id
		button.icon = _story_art(entry, 0)
		button.add_theme_constant_override("icon_max_width", 80)
		button.text = tr(String(entry.get("title", "")))
		button.set_pressed_no_signal(is_selected)
		button.tooltip_text = tr(String(entry.get("title", ""))) + "  ·  " + tr("Read" if is_read else "Unread")
		_style_entry_button(button, is_selected, is_read)
		button.pressed.connect(func():
			_select_entry(entry, false)
			_rebuild("reading")
		)
		list.add_child(button)
	list.add_child(_flex_spacer())
	_add_page_controls(list, _journal_list_page, page_count, func(page: int):
		_select_entry(entries[page * LIST_PAGE_SIZE], false)
		_rebuild()
	, "Record Index", false)

	var detail_margin := MarginContainer.new()
	detail_margin.name = "JournalDetailMargin"
	detail_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_margin.add_theme_constant_override("margin_left", 14)
	detail_margin.add_theme_constant_override("margin_right", 14)
	detail_margin.add_theme_constant_override("margin_top", 4)
	detail_margin.add_theme_constant_override("margin_bottom", 4)
	split.add_child(detail_margin)

	var detail := VBoxContainer.new()
	detail.name = "JournalDetail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 10)
	detail_margin.add_child(detail)

	var title := _label(String(selected.get("title", "")), TITLE_FONT_SIZE, IVORY_BRIGHT)
	title.name = "JournalTitle"
	title.theme_type_variation = "DisplayLabel"
	detail.add_child(title)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 12)
	detail.add_child(meta_row)
	var entry_type := String(selected.get("entry_type", ""))
	if not entry_type.is_empty():
		meta_row.add_child(_note_label(entry_type))
	else:
		meta_row.add_child(_flex_spacer(true))
	var is_entry_read := bool(selected.get("is_read", false))
	var status_label := _page_label("Read" if is_entry_read else "Unread", NOTE_FONT_SIZE, JADE_PROVEN if is_entry_read else CANDLE_GOLD)
	status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	status_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	meta_row.add_child(status_label)
	detail.add_child(_ink_rule(true))

	var pages: Array = selected.get("pages", [])
	_journal_page = clampi(_journal_page, 0, maxi(0, pages.size() - 1))
	var scene := _illustrated_plate(_story_art(selected, _journal_page), "JournalIllustration", Vector2(0, 32))
	scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(scene)
	var prose_pad := MarginContainer.new()
	prose_pad.add_theme_constant_override("margin_top", 2)
	prose_pad.add_theme_constant_override("margin_right", 18)
	detail.add_child(prose_pad)
	var entry_text := _reading_label(String(pages[_journal_page]), IVORY_BODY)
	entry_text.name = "JournalProse"
	entry_text.add_theme_constant_override("line_spacing", 7)
	entry_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	entry_text.custom_minimum_size.y = 124
	prose_pad.add_child(entry_text)

	detail.add_child(_ink_rule(true))
	var footer := _add_page_controls(detail, _journal_page, pages.size(), func(page: int):
		_journal_page = page
		_rebuild()
	, "Page", true)
	_add_read_completion(footer, selected, _journal_page, false)


func _render_town() -> void:
	var changes: Array = _state.get("town_changes", [])
	if changes.is_empty():
		var empty_col := VBoxContainer.new()
		empty_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty_col.add_theme_constant_override("separation", 12)
		_body.add_child(empty_col)
		var empty_head := _label("Around Hearthside", TITLE_FONT_SIZE, IVORY_BRIGHT)
		empty_head.theme_type_variation = "DisplayLabel"
		empty_col.add_child(empty_head)
		empty_col.add_child(_ink_rule(true))
		empty_col.add_child(_reading_label("No changes in the hamlet for now.", SLATE_SECONDARY))
		return
	var column := VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	_body.add_child(column)
	var heading := _label("Around Hearthside", TITLE_FONT_SIZE, IVORY_BRIGHT)
	heading.name = "TownHeading"
	heading.theme_type_variation = "DisplayLabel"
	column.add_child(heading)
	column.add_child(_ink_rule(true))

	var page_count := _page_count(changes.size(), TOWN_PAGE_SIZE)
	_town_page = clampi(_town_page, 0, page_count - 1)
	var start := _town_page * TOWN_PAGE_SIZE
	var end_index := mini(start + TOWN_PAGE_SIZE, changes.size())
	var visible_count := end_index - start

	if visible_count == 1:
		var spread := HBoxContainer.new()
		spread.name = "TownSpread"
		spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
		spread.add_theme_constant_override("separation", 24)
		column.add_child(spread)
		spread.add_child(_town_change_entry(changes[start]))
		var plate := _illustrated_plate(Chronicle.observation(changes[start]), "DailyLifeIllustration", Vector2(440, 230))
		plate.size_flags_horizontal = Control.SIZE_SHRINK_END
		plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		spread.add_child(plate)
	elif visible_count == 2:
		var pair := HBoxContainer.new()
		pair.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pair.add_theme_constant_override("separation", 20)
		column.add_child(pair)
		for index in range(start, end_index):
			var entry := VBoxContainer.new()
			entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			entry.add_theme_constant_override("separation", 10)
			pair.add_child(entry)
			entry.add_child(_illustrated_plate(Chronicle.observation(changes[index]), "DailyLifeIllustration", Vector2(0, 194)))
			entry.add_child(_town_change_entry(changes[index]))
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 14)
		column.add_child(grid)
		for index in range(start, end_index):
			grid.add_child(_town_change_entry(changes[index], true))

	column.add_child(_ink_rule(true))
	_add_page_controls(column, _town_page, page_count, func(page: int):
		_town_page = page
		_rebuild()
	, "Page", false)


func _town_change_entry(change: Dictionary, with_image := false) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "TownChange_%s" % String(change.id)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.add_theme_stylebox_override("panel", _observation_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	if with_image:
		var plate := _illustrated_plate(Chronicle.observation(change), "ObservationArt", Vector2(118, 110))
		plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.add_child(plate)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 4)
	card_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(card_column)
	var title := _reading_label(String(change.get("title", "")), IVORY_BRIGHT)
	card_column.add_child(title)
	var desc := _note_label(String(change.get("description", "")))
	desc.add_theme_constant_override("line_spacing", 3)
	card_column.add_child(desc)
	return card


func _filtered_journals() -> Array:
	var entries: Array = _state.get("journal_entries", [])
	return entries.filter(func(entry: Dictionary): return not _journal_unread_only or not bool(entry.get("is_read", false)))


func _unread_count(entries: Array) -> int:
	return entries.filter(func(entry: Dictionary): return not bool(entry.get("is_read", false))).size()


func _add_unread_filter(parent: Node, conversation: bool) -> void:
	var entries: Array = _state.get("available_conversations" if conversation else "journal_entries", [])
	if conversation and not _conversation_filter.is_empty():
		entries = entries.filter(func(entry: Dictionary): return String(entry.npc) == _conversation_filter)
	var filter := CheckButton.new()
	filter.name = "ConversationUnreadFilter" if conversation else "JournalUnreadFilter"
	filter.text = "Unread Only %d / %d" % [_unread_count(entries), entries.size()]
	filter.add_theme_font_size_override("font_size", NOTE_FONT_SIZE)
	filter.add_theme_color_override("font_color", SLATE_SECONDARY)
	filter.add_theme_color_override("font_hover_color", IVORY_BRIGHT)
	filter.add_theme_color_override("font_pressed_color", CANDLE_GOLD)
	filter.add_theme_color_override("font_hover_pressed_color", IVORY_BRIGHT)
	filter.add_theme_stylebox_override("normal", _chrome_button_style(Color.TRANSPARENT, Color.TRANSPARENT, 0))
	filter.add_theme_stylebox_override("hover", _chrome_button_style(INK_STEEL_HOVER, CANDLE_GOLD_SOFT, 2))
	filter.add_theme_stylebox_override("hover_pressed", _chrome_button_style(INK_STEEL_HOVER, CANDLE_GOLD, 2))
	filter.add_theme_stylebox_override("pressed", _chrome_button_style(Color.TRANSPARENT, Color.TRANSPARENT, 0))
	filter.add_theme_stylebox_override("focus", _focus_box())
	filter.set_pressed_no_signal(_conversation_unread_only if conversation else _journal_unread_only)
	filter.toggled.connect(func(enabled: bool):
		if conversation: _conversation_unread_only = enabled
		else: _journal_unread_only = enabled
		_clamp_selections()
		_rebuild()
	)
	parent.add_child(filter)


func _select_entry(entry: Dictionary, conversation: bool) -> void:
	var entries := _filtered_conversations() if conversation else _filtered_journals()
	var index := entries.find(entry)
	if conversation:
		_conversation_id = String(entry.id)
		_conversation_page = 0
		_conversation_list_page = maxi(0, index) / LIST_PAGE_SIZE
	else:
		_journal_id = String(entry.id)
		_journal_page = 0
		_journal_list_page = maxi(0, index) / LIST_PAGE_SIZE


func _add_read_completion(row: HBoxContainer, entry: Dictionary, page: int, conversation: bool) -> void:
	var is_read := bool(entry.get("is_read", false))
	var ready := not is_read and page >= (entry.get("pages", []) as Array).size() - 1
	var read := _button(
		"Read" if is_read else "Mark read  ·  E",
		"ReadConversation" if conversation else "ReadJournal",
		NOTE_FONT_SIZE
	)
	read.custom_minimum_size = Vector2(158, 44)
	read.visible = page == (entry.get("pages", []) as Array).size() - 1
	UiKit.set_action_disabled(read, not ready)
	read.tooltip_text = "Record after the last page; closing early will not mark it read."
	if ready:
		ShellTheme.apply_primary_button(read)
		read.add_theme_color_override("font_color", IVORY_BRIGHT)
		read.add_theme_stylebox_override("focus", _focus_box())
	elif is_read:
		_style_chrome_button(read, false, true)
		read.add_theme_color_override("font_disabled_color", JADE_PROVEN)
	else:
		_style_chrome_button(read)
	read.pressed.connect(_complete_reading.bind(String(entry.id), conversation))
	row.add_child(read)


func _complete_reading(entry_id: String, conversation: bool) -> void:
	var entries := _filtered_conversations() if conversation else _filtered_journals()
	var entry := _find_by_id(entries, entry_id)
	var page := _conversation_page if conversation else _journal_page
	if entry.is_empty() or bool(entry.get("is_read", false)) or page < (entry.get("pages", []) as Array).size() - 1:
		return
	var index := entries.find(entry)
	_saved_story = progression.mark_entry_read(_progress_snapshot, _saved_story, entry_id)
	_state = progression.evaluate(_progress_snapshot, _saved_story)
	var remaining := _filtered_conversations() if conversation else _filtered_journals()
	if _find_by_id(remaining, entry_id).is_empty() and not remaining.is_empty():
		_select_entry(remaining[mini(index, remaining.size() - 1)], conversation)
	_clamp_selections()
	_rebuild("reading")
	entry_read.emit(entry_id)


func _add_page_controls(parent: Node, page: int, count: int, change: Callable, context: String = "Page", emphasize_next: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "PageControls"
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var previous := _button("Previous", "PreviousPage", NOTE_FONT_SIZE)
	previous.custom_minimum_size = Vector2(158, 44) if emphasize_next else Vector2(88, 40)
	UiKit.set_action_disabled(previous, page <= 0)
	_style_chrome_button(previous)
	previous.pressed.connect(func(): change.call(page - 1))
	row.add_child(previous)
	var status := _note_label("%s %d / %d" % [context, page + 1, count])
	status.custom_minimum_size.x = 100
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(status)
	var next := _button("Next", "NextPage", NOTE_FONT_SIZE)
	next.custom_minimum_size = Vector2(158, 44) if emphasize_next else Vector2(78, 40)
	UiKit.set_action_disabled(next, page >= count - 1)
	_style_chrome_button(next, emphasize_next and not next.disabled)
	next.pressed.connect(func(): change.call(page + 1))
	row.add_child(next)
	previous.visible = count > 1
	next.visible = count > 1 and not (emphasize_next and next.disabled)
	if emphasize_next:
		previous.tooltip_text = "Previous page  ·  PgUp"
		next.tooltip_text = "Next page  ·  E / PgDn"
	else:
		row.visible = count > 1
	return row


func _clamp_selections() -> void:
	for conversation: bool in [true, false]:
		var entries := _filtered_conversations() if conversation else _filtered_journals()
		var id := _conversation_id if conversation else _journal_id
		var selected := _find_by_id(entries, id)
		if entries.is_empty():
			if conversation:
				_conversation_id = ""
				_conversation_page = 0
				_conversation_list_page = 0
			else:
				_journal_id = ""
				_journal_page = 0
				_journal_list_page = 0
			continue
		if selected.is_empty():
			_select_entry(entries.back(), conversation)
			selected = entries.back()
		var last_page := maxi(0, (selected.get("pages", []) as Array).size() - 1)
		if conversation:
			_conversation_page = clampi(_conversation_page, 0, last_page)
			_conversation_list_page = entries.find(selected) / LIST_PAGE_SIZE
		else:
			_journal_page = clampi(_journal_page, 0, last_page)
			_journal_list_page = entries.find(selected) / LIST_PAGE_SIZE


func _select_latest_entries() -> void:
	for conversation: bool in [true, false]:
		var entries := _filtered_conversations() if conversation else _filtered_journals()
		var unread := entries.filter(func(entry: Dictionary): return not bool(entry.get("is_read", false)))
		if not unread.is_empty(): entries = unread
		if not entries.is_empty(): _select_entry(entries.back(), conversation)


func _find_by_id(values: Array, id: String) -> Dictionary:
	for value in values:
		if value is Dictionary and String((value as Dictionary).get("id", "")) == id:
			return value
	return {}


func _page_count(item_count: int, page_size: int) -> int:
	return maxi(1, int(ceil(float(item_count) / float(page_size))))


func _story_art(entry: Dictionary, index: int) -> Texture2D:
	return Chronicle.page(entry, index, String(_progress_snapshot.get("first_growth_state", "")))


func _illustrated_plate(texture: Texture2D, art_name: String, minimum_size: Vector2) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.name = art_name + "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	frame.custom_minimum_size = minimum_size
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("081018")
	style.border_color = CANDLE_GOLD_EDGE
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	frame.add_theme_stylebox_override("panel", style)

	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(stage)

	var art := TextureRect.new()
	art.name = art_name
	art.texture = texture
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Chronicle.illuminate(art)
	stage.add_child(art)

	var mask := TextureRect.new()
	mask.name = art_name + "Vignette"
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mask.stretch_mode = TextureRect.STRETCH_SCALE
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(0.04, 0.07, 0.11, 0.24),
		Color(0.04, 0.07, 0.11, 0.0),
		Color(0.04, 0.07, 0.11, 0.18),
		Color(0.04, 0.07, 0.11, 0.74),
	])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0.5, 0.0)
	grad_tex.fill_to = Vector2(0.5, 1.0)
	grad_tex.width = 4
	grad_tex.height = 64
	mask.texture = grad_tex
	stage.add_child(mask)
	return frame


func _chapter_heading(text_value: String) -> Label:
	var label := _label(text_value, NOTE_FONT_SIZE, CANDLE_GOLD)
	label.name = "ChapterHeading"
	return label


func _reading_label(text_value: String, color: Color = IVORY_BODY) -> Label:
	return _page_label(text_value, BODY_FONT_SIZE, color, true)


func _note_label(text_value: String) -> Label:
	return _page_label(text_value, NOTE_FONT_SIZE, SLATE_SECONDARY)


func _page_label(text_value: String, font_size: int, color: Color = IVORY_BODY, prose := false) -> Label:
	var label := Prose.new() if prose else Label.new()
	label.text = text_value
	label.add_theme_constant_override("line_spacing", 8 if font_size == BODY_FONT_SIZE else 4)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _label(text_value: String, font_size: int, color: Color) -> Label:
	return _page_label(text_value, font_size, color)


func _button(text_value: String, node_name: String, font_size: int = BODY_FONT_SIZE) -> Button:
	return UiKit.sized_button(text_value, node_name, font_size)


func _entry_button(node_name: String) -> Button:
	var button := _button("", node_name, BODY_FONT_SIZE)
	button.toggle_mode = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(332, 56)
	button.expand_icon = true
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	button.add_theme_constant_override("h_separation", 10)
	button.add_theme_font_size_override("font_size", NOTE_FONT_SIZE)
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return button


func _ink_rule(full_width: bool = false) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = SLATE_RULE if full_width else CANDLE_GOLD_EDGE
	rule.custom_minimum_size = Vector2(0, 1) if full_width else Vector2(180, 2)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL if full_width else Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func _v_spacer(pixels: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = pixels
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


func _flex_spacer(horizontal: bool = false) -> Control:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if horizontal:
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return spacer


func _focus_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color.TRANSPARENT
	box.border_color = CANDLE_GOLD
	box.set_border_width_all(1)
	box.border_width_left = 4
	box.set_corner_radius_all(2)
	return box


func _chrome_button_style(fill: Color, left_accent: Color, left_width: int, bottom_edge: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = left_accent if left_width > 0 else bottom_edge
	box.set_border_width_all(0)
	box.border_width_left = left_width
	if bottom_edge.a > 0.0 and left_width == 0:
		box.border_width_bottom = 1
	box.set_corner_radius_all(2)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _rail_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = INK_STEEL_RAIL
	box.border_color = SLATE_RULE
	box.set_border_width_all(0)
	box.border_width_right = 1
	box.content_margin_left = 14
	box.content_margin_right = 16
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	return box


func _portrait_well_style(active_npc: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = INK_STEEL_WELL
	box.border_color = CANDLE_GOLD_EDGE if active_npc else SLATE_RULE
	box.set_border_width_all(1)
	if active_npc:
		box.border_width_top = 2
	box.set_corner_radius_all(2)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


func _observation_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = INK_STEEL_CARD
	box.border_color = CANDLE_GOLD_SOFT
	box.set_border_width_all(0)
	box.border_width_left = 3
	box.set_corner_radius_all(2)
	box.content_margin_left = 10
	box.content_margin_right = 12
	box.content_margin_top = 9
	box.content_margin_bottom = 9
	return box


func _style_chrome_button(button: Button, emphasized: bool = false, proven: bool = false) -> void:
	var normal_fill := INK_STEEL_SELECTED if emphasized else INK_STEEL_CARD
	var left_color := CANDLE_GOLD if emphasized else JADE_EDGE if proven else SLATE_RULE
	var left_width := 3 if emphasized else 2 if proven else 1
	button.add_theme_stylebox_override("normal", _chrome_button_style(normal_fill, left_color, left_width))
	button.add_theme_stylebox_override("hover", _chrome_button_style(INK_STEEL_HOVER, CANDLE_GOLD, 3))
	button.add_theme_stylebox_override("pressed", _chrome_button_style(INK_STEEL_SELECTED, CANDLE_GOLD, 4))
	button.add_theme_stylebox_override("disabled", _chrome_button_style(INK_STEEL_DISABLED, SLATE_RULE if not proven else JADE_EDGE, 1))
	button.add_theme_stylebox_override("focus", _focus_box())
	button.add_theme_color_override("font_color", IVORY_BRIGHT if emphasized else JADE_PROVEN if proven else IVORY_BODY)
	button.add_theme_color_override("font_hover_color", IVORY_BRIGHT)
	button.add_theme_color_override("font_pressed_color", CANDLE_GOLD)
	button.add_theme_color_override("font_disabled_color", SLATE_SECONDARY)


func _style_tab(button: Button, selected: bool, unread_count: int = 0) -> void:
	var has_unread := unread_count > 0
	var normal_fill := INK_STEEL_SELECTED if selected else INK_STEEL_CARD if has_unread else INK_STEEL_QUIET
	var left_color := CANDLE_GOLD if selected else CANDLE_GOLD_SOFT if has_unread else SLATE_RULE
	var left_width := 4 if selected else 2 if has_unread else 1
	button.add_theme_stylebox_override("normal", _chrome_button_style(normal_fill, left_color, left_width))
	button.add_theme_stylebox_override("hover", _chrome_button_style(INK_STEEL_HOVER, CANDLE_GOLD, 4 if selected else 3))
	button.add_theme_stylebox_override("hover_pressed", _chrome_button_style(INK_STEEL_HOVER, CANDLE_GOLD, 4))
	button.add_theme_stylebox_override("pressed", _chrome_button_style(INK_STEEL_SELECTED, CANDLE_GOLD, 4))
	button.add_theme_stylebox_override("disabled", _chrome_button_style(INK_STEEL_DISABLED, SLATE_RULE, 1))
	button.add_theme_stylebox_override("focus", _focus_box())
	button.add_theme_color_override("font_color", IVORY_BRIGHT if selected else IVORY_BODY if has_unread else SLATE_SECONDARY)
	button.add_theme_color_override("font_hover_color", IVORY_BRIGHT)
	button.add_theme_color_override("font_hover_pressed_color", IVORY_BRIGHT)
	button.add_theme_color_override("font_pressed_color", IVORY_BRIGHT)


func _style_entry_button(button: Button, selected: bool, is_read: bool) -> void:
	var normal_fill := INK_STEEL_SELECTED if selected else INK_STEEL_QUIET if is_read else INK_STEEL_CARD
	button.add_theme_color_override("icon_normal_color", Color("b3bac7") if is_read else Color.WHITE)
	var left_color := CANDLE_GOLD if selected else SLATE_RULE if is_read else CANDLE_GOLD_SOFT
	var left_width := 4 if selected else 0 if is_read else 2
	button.add_theme_stylebox_override("normal", _chrome_button_style(normal_fill, left_color, left_width))
	button.add_theme_stylebox_override("hover", _chrome_button_style(INK_STEEL_HOVER, CANDLE_GOLD, 4 if selected else 2))
	button.add_theme_stylebox_override("hover_pressed", _chrome_button_style(INK_STEEL_HOVER, CANDLE_GOLD, 4))
	button.add_theme_stylebox_override("pressed", _chrome_button_style(INK_STEEL_SELECTED, CANDLE_GOLD, 4))
	button.add_theme_stylebox_override("focus", _focus_box())
	button.add_theme_color_override("font_color", IVORY_BRIGHT if selected else SLATE_SECONDARY if is_read else IVORY_BODY)
	button.add_theme_color_override("font_hover_color", IVORY_BRIGHT)
	button.add_theme_color_override("font_hover_pressed_color", IVORY_BRIGHT)
	button.add_theme_color_override("font_pressed_color", IVORY_BRIGHT)
