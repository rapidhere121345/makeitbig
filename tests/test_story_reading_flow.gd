extends SceneTree

const Locale := preload("res://src/localization/game_locale.gd")
const ChapterArt := preload("res://src/presentation/art/chronicle_art.gd")
const StoryScreenScript = preload("res://src/presentation/story_screen.gd")
const TownDialogueScript = preload("res://src/presentation/town_dialogue.gd")
const Assert := preload("res://tests/helpers/assert.gd")
const OPENING := {"completed_node_ids": ["tutorial_ranger_basics"]}
const COMPLETE := {
	"completed_node_ids": ["tutorial_ranger_basics", "mainline_01_first_hunt", "mainline_02_priority_under_pressure", "mainline_03_first_elite", "mainline_04_hazard_and_forge", "mainline_05_growth_gate", "threshold_colossus", "auto_certification"],
	"equipment_discovered": true, "growth_observed": true, "first_growth_state": "convergent",
	"exponential_observed": true, "proxy_unlocked": true, "early_game_complete": true,
}

var failures: Array[String] = []
var reads: Array[String] = []
var host: Control
var return_button: Button
var screen: StoryScreen


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	host = Control.new()
	host.size = Vector2(1280, 720)
	root.add_child(host)
	return_button = Button.new()
	return_button.text = "Return to town"
	host.add_child(return_button)
	return_button.grab_focus()
	screen = StoryScreenScript.new()
	host.add_child(screen)
	screen.entry_read.connect(func(id: String): reads.append(id))
	await _check_opening_completion_and_return()
	await _check_person_filter_and_restore()
	await _check_journal_completion()
	_check_page_illustrations()
	await _check_full_chapter_directory_and_layout()
	Locale.acquire()
	await _check_line_fit()
	await _check_journal_lights()
	await _check_field_notes()
	Locale.release()
	screen.hide()
	await _check_town_dialogue()
	host.queue_free()
	await _settle()
	for failure in failures: printerr("- " + failure)
	print("STORY_READING_FLOW ", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)


func _check_opening_completion_and_return() -> void:
	screen.present(OPENING, {})
	await _settle()
	_expect(_button("StoryTab_Dialogue").text == "Dialogue\nUnread 2" and _button("StoryTab_Journal").text == "Journal\nUnread 1", "opening unread counts include unavailable entries")
	_expect(_button("StoryTab_Target").text == "Objective" and _has_text(screen, "Choose First Hunt"), "objective lost its route-specific guidance")
	_button("OpenLatestJournal").pressed.emit()
	await _settle()
	_expect(_selected_id("JournalList") == "JournalEntry_journal_p00_place_by_the_door" and reads.is_empty(), "opening an excerpt marked it read or showed another entry")
	_button("StoryTab_Target").pressed.emit()
	await _settle()
	_button("OpenUnread_1").pressed.emit()
	await _settle()
	_expect(_selected_id("ConversationList") == "Conversation_talk_p00_leia_stool", "newest unread entry was not selected in its directory")
	_expect(_focus_name() == "NextPage", "conversation did not focus forward paging")
	var scene := screen.find_child("ConversationIllustration", true, false) as TextureRect
	_expect(scene != null and scene.texture == ChapterArt.scene("stool"), "conversation did not show its chapter artwork")
	_expect(not _button("ReadConversation").is_visible_in_tree(), "premature completion competes with Next")
	await _key(KEY_ENTER)
	_expect((screen.find_child("ConversationSpeakerCaption", true, false) as Label).text == "Mira"
		and not _speech().is_empty() and not _speech().begins_with("Mira: ") and reads.is_empty() and _focus_name() == "NextPage", "Enter did not advance exactly one page without marking read")
	scene = screen.find_child("ConversationIllustration", true, false) as TextureRect
	_expect(scene.texture == ChapterArt.scene("needle"), "the reply still showed the previous page")
	_expect((screen.find_child("ConversationTitle", true, false) as Label).text == "Where the Stool Goes",
		"the conversation header misattributes Mira's reply to Leia")
	_expect((screen.find_child("ConversationSpeakerRole", true, false) as Label).text == "Winter Tower Keeper", "the quoted speaker inherited the other character's role")
	await _key(KEY_PAGEDOWN)
	await _key(KEY_PAGEDOWN)
	_expect(reads.is_empty() and _focus_name() == "ReadConversation" and _button("ReadConversation").is_visible_in_tree(), "Page Down submitted or hid the final receipt")
	await _key(KEY_PAGEUP)
	_expect(_focus_name() == "NextPage" and reads.is_empty(), "Page Up failed to return to the previous page")
	await _key(KEY_ESCAPE)
	_expect(not screen.visible and reads.is_empty() and root.gui_get_focus_owner() == return_button, "early codex close marked read or trapped focus")
	screen.present(OPENING, {})
	await _settle()
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	_expect(reads.is_empty() and _focus_name() == "ReadConversation", "final conversation page did not focus explicit completion")
	await _key(KEY_ENTER)
	_expect(reads == ["talk_p00_leia_stool"], "conversation completion did not emit exactly one stable ID")
	_expect(_selected_id("ConversationList") == "Conversation_talk_p00_mira_door" and _focus_name() == "NextPage", "completion did not select the next unread entry and reset its page/focus")
	_expect(_button("StoryTab_Dialogue").text == "Dialogue\nUnread 1", "conversation count did not update after completion")
	for _page in range(3): await _key(KEY_E)
	_expect(reads.size() == 1 and _focus_name() == "ReadConversation", "E paging produced an early conversation receipt")
	await _key(KEY_E)
	_expect(reads == ["talk_p00_leia_stool", "talk_p00_mira_door"], "E completion changed the wrong entry")
	_expect(_button("StoryTab_Dialogue").text == "Dialogue\nUnread 0" and screen.find_child("ConversationDetail", true, false) == null, "completed unread directory retained a stale detail")
	_expect(_has_text(screen, "All available dialogue has been heard") and _focus_name() == "ConversationUnreadFilter", "empty unread directory did not offer a focused way to reread")
	await _key(KEY_ENTER)
	_button("StoryTab_Target").pressed.emit()
	await _settle()
	_expect(_button("OpenUnread_1").text == "Browse dialogue", "read archive links still promise unread entries")
	_button("OpenUnread_1").pressed.emit()
	await _settle()
	_expect(_selected_id("ConversationList") != "" and _has_text(screen, "Read ·"), "keyboard unread toggle did not restore rereading")


func _check_person_filter_and_restore() -> void:
	screen.present(OPENING, {"read_entry_ids": ["talk_p00_mira_door"]})
	await _settle()
	_set_unread(true, true)
	await _settle()
	_expect(_button("StoryTab_Dialogue").text == "Dialogue\nUnread 1", "restored read state did not control unread count")
	_select_person("Mira")
	await _settle()
	_expect(screen.find_child("ConversationPersonFilter", true, false) != null and _has_text(screen, "This resident has no unread dialogue"), "empty person filter removed its controls or explanation")
	_expect((screen.find_child("ConversationUnreadFilter", true, false) as CheckButton).text == "Unread Only 0 / 1", "person count did not reflect evaluated resident entries")
	_set_unread(true, false)
	await _settle()
	_expect(_selected_id("ConversationList") == "Conversation_talk_p00_mira_door", "all entries did not retain the person filter")
	var before := reads.duplicate()
	for _page in range(3): await _key(KEY_E)
	_expect(_button("ReadConversation").disabled, "rereading offered a duplicate read receipt")
	_button("ReadConversation").pressed.emit()
	_expect(reads == before, "disabled reread callback emitted another receipt")
	_button("StoryTab_Journal").pressed.emit()
	await _settle()
	_button("StoryTab_Dialogue").pressed.emit()
	await _settle()
	screen.present({"completed_node_ids": ["tutorial_ranger_basics", "mainline_01_first_hunt"]}, screen.saved_story())
	await _settle()
	var filter := screen.find_child("ConversationPersonFilter", true, false) as OptionButton
	_expect(filter.get_item_text(filter.selected) == "Mira" and _selected_id("ConversationList") == "Conversation_talk_p00_mira_door", "tabs or snapshot refresh lost the selected person")
	_select_person("All Characters")
	_set_unread(true, true)
	await _settle()
	_expect(screen.find_child("Conversation_talk_p00_mira_door", true, false) == null and _button("StoryTab_Dialogue").text == "Dialogue\nUnread 2", "combined all-person/unread filter included a read or unavailable conversation")


func _check_journal_completion() -> void:
	screen.present(OPENING, {})
	_button("StoryTab_Journal").pressed.emit()
	await _settle()
	_set_unread(false, true)
	await _settle()
	var before := reads.duplicate()
	_button("JournalEntry_journal_p00_place_by_the_door").pressed.emit()
	await _settle()
	_button("ReadJournal").pressed.emit()
	_expect(reads == before and _button("ReadJournal").disabled, "journal selection or premature callback marked read")
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	_expect(reads == before and _focus_name() == "ReadJournal", "last journal page auto-marked read or lost completion focus")
	await _key(KEY_ESCAPE)
	_expect(reads == before and screen.saved_story().read_entry_ids.is_empty(), "closing on final journal page produced a receipt")
	screen.present(OPENING, {})
	await _settle()
	for _page in range(2): await _key(KEY_E)
	await _key(KEY_ENTER)
	_expect(reads.size() == before.size() + 1 and reads.back() == "journal_p00_place_by_the_door", "journal explicit completion did not emit one stable ID")
	_expect(_button("StoryTab_Journal").text == "Journal\nUnread 0" and _has_text(screen, "All available journal entries have been read") and _focus_name() == "JournalUnreadFilter", "journal completion left stale selection/count/focus")
	_set_unread(false, false)
	await _settle()
	_expect(_selected_id("JournalList") == "JournalEntry_journal_p00_place_by_the_door", "journal could not be reread")
	for _page in range(2): await _key(KEY_E)
	_expect(_button("ReadJournal").disabled and reads.size() == before.size() + 1, "journal reread changed receipts")
	screen.present({}, {})
	await _settle()
	_expect(_has_text(screen, "No journal entries yet") and screen.find_child("JournalUnreadFilter", true, false) != null, "no-unlocked-journal state removed filter or explanation")
	_button("StoryTab_Dialogue").pressed.emit()
	await _settle()
	_expect(_has_text(screen, "No one is available to talk right now") and screen.find_child("ConversationPersonFilter", true, false) != null, "no-unlocked-conversation state removed filter or explanation")


func _check_line_fit() -> void:
	var copy := "Just enough to replace each arrow we lose. On average, mind you."
	var label := StoryScreenScript.Prose.new()
	label.theme = screen.theme
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 22)
	label.size = Vector2(400,160)
	host.add_child(label)
	var original := Locale.current()
	for lang in ["zh_CN","en"]:
		Locale.select(lang)
		await _settle()
		var n := label.get_total_character_count()
		_expect(label.text == copy and label.get_line_count() == 2 and label.get_visible_line_count() == 2,
			"balancing the prose changed copy or height")
		_expect(n > 5 and label.get_character_bounds(n-5).position.y == label.get_character_bounds(n-1).position.y,
			"the last line left a few characters on their own")
	label.size.x = 900
	await _settle()
	_expect(label.get_line_count() == 1 and label.get_theme_stylebox("normal").get_content_margin(SIDE_RIGHT) <= 0,
		"reading inset did not clear after widening the window")
	label.free()
	Locale.select(original)


func _check_journal_lights() -> void:
	var state := COMPLETE.duplicate(true)
	state.equipment_discovered = false
	var saved := {"schema_version":1, "read_entry_ids":["journal_p03_more_then_no_more"]}
	screen.present(state, saved)
	_button("StoryTab_Target").pressed.emit()
	await _settle()
	var before := reads.size()
	var original := Locale.current()
	for language in ["zh_CN", original]:
		Locale.select(language)
		await _settle()
		_check_bounds(screen, Rect2(Vector2.ZERO, host.size), "objective in "+language)
	var lights := screen.find_child("JournalLights",true,false) as Control
	_expect(lights != null and lights.find_children("JournalLamp_*","Button",true,false).size() == 9,
		"one light per available journal entry")
	if lights == null: return
	_expect(lights.find_child("JournalLamp_2",true,false) == null, "absent discovery revealed a shortcut")
	for child: Control in lights.get_children():
		_expect(lights.get_global_rect().encloses(child.get_global_rect()), "cropped journal light")
	var lamp := _button("JournalLamp_3")
	lamp.grab_focus()
	await _settle()
	_expect(_has_text(lights, "More, Then No More"), "lamp preview did not follow keyboard focus")
	await _key(KEY_ENTER)
	_expect(_selected_id("JournalList") == "JournalEntry_journal_p03_more_then_no_more",
		"opening a read entry must ignore the unread filter")
	_button("StoryTab_Target").pressed.emit()
	await _settle()
	_button("JournalLamp_9").grab_focus()
	await _key(KEY_ENTER)
	_expect(_selected_id("JournalList") == "JournalEntry_journal_p09_open_again", "lamp opened the wrong index page")
	_expect(screen.saved_story() == saved and reads.size() == before, "opening a lamp marked a page read")


func _check_page_illustrations() -> void:
	for kind in ["convergent", "critical", "exponential", ""]:
		var state := screen.progression.evaluate(COMPLETE.merged({"first_growth_state":kind}, true), {})
		var covers := {}
		for entry in state.journal_entries + state.available_conversations:
			var id := String(entry.id)
			var sequence: Array = ChapterArt.PAGES.get(id, [])
			_expect(sequence.size() >= entry.pages.size(), "missing story art for "+id)
			for index in entry.pages.size():
				var image := ChapterArt.page(entry, index, kind)
				_expect(image != null and image.resource_path.begins_with(ChapterArt.SHELF)
					and image.get_size() == Vector2(256,128), "missing illustration for %s / %d" % [id, index])
				if image != null: covers[image.resource_path] = true
		_expect(covers.size() >= 30, "story illustrations collapsed to generic covers")
		var chart: String = {"convergent":"fades", "critical":"holds", "exponential":"branches"}.get(kind, "bullseye")
		for id in ["journal_p03_more_then_no_more", "talk_p03_iven_where_stopped"]:
			var image := ChapterArt.page({"id":id}, 1 if id.begins_with("journal") else 0, kind)
			_expect(image == ChapterArt.scene(chart), "Iven forgot the first trial in "+id)
	var doorway := {"id":"journal_p09_open_again"}
	for pair in [[0,"boots"], [1,"warmth"], [2,"tongs"], [3,"supper_table"]]:
		_expect(ChapterArt.page(doorway, pair[0]) == ChapterArt.scene(pair[1]), "the last meal was out of order")
	_expect(ChapterArt.page({"stage":0}, 0) == ChapterArt.scene("stool"), "a legacy entry lost its chapter image")


func _check_full_chapter_directory_and_layout() -> void:
	screen.present(COMPLETE, {})
	_set_unread(true, true)
	await _settle()
	var state := screen.current_state()
	_expect(state.available_conversations.size() == 28 and state.journal_entries.size() == 10, "complete evaluated chapter lost conversations/journals")
	var images := {}
	for entry in state.journal_entries:
		var texture := ChapterArt.journal(entry)
		_expect(texture != null and texture.get_size() == Vector2(256, 128), "journal illustration missing for " + entry.id)
		if texture == null: continue
		_expect(not images.has(texture.resource_path), "different story events reused a scene")
		images[texture.resource_path] = true
	for change in state.town_changes:
		var texture := ChapterArt.observation(change)
		_expect(change.id in ChapterArt.OBSERVATIONS and texture != null and images.has(texture.resource_path),
			"Daily Life must point to the corresponding chapter art")
	var seen: Array[String] = []
	for _group in range(7):
		var list := screen.find_child("ConversationList", true, false)
		for child in list.get_children():
			if child is Button and String(child.name).begins_with("Conversation_"):
				seen.append(String(child.name))
		_expect(_selected_id("ConversationList") != "", "directory page hid its selected conversation")
		var previous := list.find_child("PreviousPage", true, false) as Button
		_expect(previous.focus_mode == (Control.FOCUS_NONE if previous.disabled else Control.FOCUS_ALL),
			"directory Tab order disagrees with page availability")
		if not previous.disabled:
			previous.grab_focus()
			await _key(KEY_ENTER)
	_expect(seen.size() == 28, "directory paging did not expose all 28 conversations")
	for viewport_size in [Vector2(1280, 720), Vector2(1600, 900)]:
		host.size = viewport_size
		await _settle()
		for tab in ["Target", "Dialogue", "Journal", "Daily Life"]:
			_button("StoryTab_" + tab).pressed.emit()
			await _settle()
			_check_bounds(screen, Rect2(Vector2.ZERO, viewport_size), tab)
	host.size = Vector2(1280, 720)
	_button("StoryTab_Dialogue").pressed.emit()
	await _settle()
	var read_count_before := reads.size()
	for _entry in range(28):
		var selected_id := _selected_id("ConversationList")
		_expect(not selected_id.is_empty(), "unread completion lost the directory selection")
		var entry := _entry_for(selected_id.trim_prefix("Conversation_"), screen.current_state().available_conversations)
		for _page in range(entry.get("pages", []).size()): await _key(KEY_E)
		_expect(_button("StoryTab_Dialogue").text == "Dialogue\nUnread %d" % (27 - _entry), "unread count drifted during chapter completion")
	_expect(reads.size() == read_count_before + 28 and screen.saved_story().read_entry_ids.size() == 28, "chapter completion dropped or duplicated stable receipts")
	_expect(screen.current_state().current_objective == state.current_objective and screen.current_state().town_changes == state.town_changes, "reading changed objective or town progression")


func _check_field_notes() -> void:
	var saved := screen.saved_story()
	var read_count := reads.size()
	var route := {"progression":{"threshold_colossus_defeated":true,"early_game_complete":true},"immortality":{"proofs":["prism3"],"unlocked":false}}
	screen.present(COMPLETE,saved,route)
	await _settle()
	_expect(_focus_name()=="Visit_prism" and _has_text(screen,"1/4"),"resume a partial trial with its earned marks")
	_expect(_button("Visit_altar")==null and _button("Visit_zero")==null,"a locked route appeared in the notes")
	await _key(KEY_PAGEUP)
	_expect(_focus_name()=="Visit_iron","previous trial by keyboard")
	await _key(KEY_E)
	_expect(_focus_name()=="Visit_prism","next trial by keyboard")
	var marks: Array[String] = []
	for site in StoryScreenScript.RoadNotes.Trials.SITES:
		for i in 4:
			marks.append(site+str(i))
	route.immortality.proofs = marks
	screen.present(COMPLETE,saved,route)
	await _settle()
	_expect(_focus_name()=="Visit_altar" and _button("Visit_archive")==null,"the altar requires an explicit choice")
	route.immortality.unlocked = true
	route.spire = {"wins":{"archive":1,"loom":1},"ending":0}
	screen.present(COMPLETE,saved,route)
	await _settle()
	_expect(_focus_name()=="Visit_kiln" and _button("Visit_zero") and not _button("Visit_vault"),"show the Loom shortcut without giving away later halls")
	route.spire.wins = {"archive":1,"loom":1,"kiln":1,"vault":2,"gauge":1,"zero":1}
	route.spire.ending = 1
	screen.present(COMPLETE,saved,route)
	await _settle()
	_expect(_focus_name()=="Visit_zero" and _button("Visit_home")==null,"hide the return scene until the ending is complete")
	route.spire.ending = 6
	var before := route.duplicate(true)
	var original := Locale.current()
	for language in ["en","zh_CN"]:
		Locale.select(language)
		screen.present(COMPLETE,saved,route)
		await _settle()
		_expect(_focus_name()=="Visit_home","finish the road at home")
		var links: Array[String] = []
		for link in screen.find_children("Visit_*","Button",true,false):
			links.append(link.name)
		_expect(links.size()==13,"the last page must include every unlocked route")
		for name_of_page in links:
			var button := _button(name_of_page)
			_expect(button.icon and not button.accessibility_name.is_empty(),"unlabelled route")
			button.pressed.emit()
			await _settle()
			_check_bounds(screen,Rect2(Vector2.ZERO,host.size),name_of_page)
			for key in ["FieldVoice","FieldTip"]:
				var line := screen.find_child(key,true,false) as Label
				_expect(line and not line.text.is_empty(),"missing late story text")
				if language=="zh_CN" and line:
					_expect(line.text.unicode_at(0)>255,"untranslated field notes "+name_of_page)
			_expect(_focus_name()==name_of_page,"turning a page lost the selected place")
	Locale.select(original)
	_expect(screen.saved_story()==saved and reads.size()==read_count and route==before,"browsing Field Notes changed the save")
	screen.present(OPENING,saved)
	await _settle()
	_expect(not _button("StoryTab_Field"),"field notes from another save appeared in the opening")


func _check_town_dialogue() -> void:
	var partner := {"npc_name": "Mira", "npc": "mira"}
	_expect(TownDialogueScript.speaker_line(partner, "Mira: Keep the lamp lit.") == {
		"speaker": "Mira", "speech": "Keep the lamp lit.",
	}, "ASCII speaker delimiters did not separate the name from dialogue")
	_expect(TownDialogueScript.speaker_line(partner, "Wanderer: I will.") == {
		"speaker": "Wanderer", "speech": "I will.",
	}, "the player speaker was not recognized")
	_expect(TownDialogueScript.speaker_line(partner, "Remember: keep the lamp lit.").speech == "Remember: keep the lamp lit.",
		"a colon in ordinary prose was mistaken for a speaker delimiter")
	_expect(TownDialogueScript.speaker_line(partner, "Mira\uff1aKeep the lamp lit.").speech == "Keep the lamp lit.",
		"the legacy fullwidth speaker delimiter was no longer accepted")
	var dialogue = TownDialogueScript.new()
	host.add_child(dialogue)
	var close := dialogue.find_child("CloseDialogue", true, false) as Button
	var next := dialogue.find_child("DialogueNext", true, false) as Button
	_expect(close.get_node_or_null(close.focus_next) == next and next.get_node_or_null(next.focus_next) == close,
		"town startup did not construct a valid focus cycle in _ready")
	var town_reads: Array[String] = []
	dialogue.finished.connect(func(id: String): town_reads.append(id))
	var residents: Array = screen.progression.evaluate(OPENING, {}).available_conversations
	var entry := _entry_for("talk_p00_mira_door", residents)
	var by_door := _entry_for("talk_p00_leia_stool", residents)
	_expect(TownDialogueScript.visiting_resident(by_door) == "mira"
			and TownDialogueScript.visiting_resident(entry) == "",
		"the street scene lost a visiting speaker or duplicated the Ranger")
	return_button.grab_focus()
	_expect(dialogue.open_conversation(entry), "town conversation did not open")
	await _settle()
	_expect(_focus_name() == "DialogueNext", "town did not focus the next line on opening")
	await _key(KEY_ENTER)
	_expect((dialogue.find_child("DialogueRole", true, false) as Label).text.begins_with("Ranger · "),
		"the Ranger's reply kept the other speaker's role")
	_expect(dialogue.dialogue_report().page == 1 and town_reads.is_empty(), "town Enter advanced twice or marked read early")
	(dialogue.find_child("DialoguePrevious", true, false) as Button).grab_focus()
	await _key(KEY_ENTER)
	_expect(dialogue.dialogue_report().page == 0 and _focus_name() == "DialogueNext", "previous at first line stranded town focus")
	await _key(KEY_TAB)
	_expect(_focus_name() == "CloseDialogue", "town focus navigation escaped to an underlying control")
	await _key(KEY_ENTER)
	_expect(not dialogue.is_open() and town_reads.is_empty() and root.gui_get_focus_owner() == return_button, "town keyboard early close marked read or failed to restore focus")
	for viewport_size in [Vector2(1280, 720), Vector2(1600, 900)]:
		host.size = viewport_size
		return_button.grab_focus()
		dialogue.open_conversation(entry)
		await _settle()
		var panel := dialogue.find_child("DialoguePanel", true, false) as Control
		_expect(absf(panel.get_global_rect().get_center().x - viewport_size.x / 2.0) < 1.0, "town panel did not remain horizontally centered after resize")
		_expect(absf(panel.get_global_rect().end.y - (viewport_size.y - 102.0)) < 1.0, "town panel lost its bottom inset")
		_check_bounds(dialogue, Rect2(Vector2.ZERO, viewport_size), "town")
		for _page in range(entry.pages.size() - 1): await _key(KEY_E)
		_expect(town_reads.size() == (0 if viewport_size.x == 1280 else 1), "town final line was marked before explicit completion")
		await _key(KEY_ENTER)
		_expect(not dialogue.is_open() and root.gui_get_focus_owner() == return_button, "town completion failed to return focus")
	_expect(town_reads == [entry.id, entry.id], "town completion/reread did not preserve stable ID")
	dialogue.open_conversation(entry)
	await _key(KEY_ESCAPE)
	_expect(town_reads.size() == 2 and not dialogue.is_open(), "town Escape created another receipt")
	dialogue.queue_free()


func _button(node_name: String) -> Button:
	return screen.find_child(node_name, true, false) as Button


func _set_unread(conversation: bool, enabled: bool) -> void:
	var toggle := screen.find_child("ConversationUnreadFilter" if conversation else "JournalUnreadFilter", true, false) as CheckButton
	toggle.button_pressed = enabled


func _select_person(text: String) -> void:
	var filter := screen.find_child("ConversationPersonFilter", true, false) as OptionButton
	for index in range(filter.item_count):
		if filter.get_item_text(index) == text:
			filter.item_selected.emit(index)
			return
	_expect(false, "person filter missing " + text)


func _selected_id(list_name: String) -> String:
	var list := screen.find_child(list_name, true, false)
	if list == null: return ""
	for child in list.get_children():
		if child is Button and child.toggle_mode and child.button_pressed and (String(child.name).begins_with("Conversation_") or String(child.name).begins_with("JournalEntry_")):
			return String(child.name)
	return ""


func _entry_for(id: String, entries: Array) -> Dictionary:
	for entry: Dictionary in entries:
		if entry.id == id: return entry
	return {}


func _speech() -> String:
	return (screen.find_child("ConversationSpeech", true, false) as Label).text


func _focus_name() -> String:
	var owner := root.gui_get_focus_owner()
	return String(owner.name) if owner != null else ""


func _has_text(node: Node, text: String) -> bool:
	if node is Label or node is Button:
		if text in node.text: return true
	for child in node.get_children():
		if _has_text(child, text): return true
	return false


func _check_bounds(node: Node, bounds: Rect2, context: String) -> void:
	if node is Control and node.is_visible_in_tree():
		var rect: Rect2 = node.get_global_rect()
		_expect(bounds.grow(1.0).encloses(rect), "%s %s escaped %s: %s" % [context, node.name, bounds.size, rect])
	for child in node.get_children(): _check_bounds(child, bounds, context)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await _settle()


func _settle() -> void:
	for _frame in range(3): await process_frame


func _expect(condition: bool, message: String) -> void: Assert.expect(condition, message, failures)
