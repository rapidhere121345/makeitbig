extends SceneTree
## Side-view town travel, route guards, dialogue receipts and keyboard access.

const Locale := preload("res://src/localization/game_locale.gd")
const Glyph := preload("res://src/presentation/hud_glyph.gd")
const Town := preload("res://src/presentation/side_town.gd")
const Assert := preload("res://tests/helpers/assert.gd")
const PROFILE := {"initial_class": "ranger", "progression": {"proxy_unlocked": false}}
const CAMPAIGN := {"next_mainline_node_id": "mainline_01_first_hunt", "earned_reward_tags": []}
const ADVENTURE := {
	"available_conversations": [
		{"id": "talk_previous", "npc": "mira", "npc_name": "Mira", "title": "The Door",
			"stage": 0, "pages": ["Mira: Welcome."]},
		{"id": "talk_current", "npc": "mira", "npc_name": "Mira", "title": "The Door",
			"stage": 1, "pages": ["Mira: Come in.", "Wanderer: Thank you."]},
	],
	"journal_entries": [{"is_read": false}],
}

var _failures: Array[String] = []
var _destinations: Array[String] = []
var _conversations: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := Control.new()
	host.size = Town.DESIGN_SIZE
	root.add_child(host)
	var town := Town.new()
	town.present(PROFILE, {}, "", CAMPAIGN)
	town.present_adventure({"level": 2, "points_available": 1}, ADVENTURE)
	town.contract_requested.connect(func(): _destinations.append("contract"))
	town.feature_requested.connect(func(id: String): _destinations.append(id))
	town.character_requested.connect(func(): _destinations.append("character"))
	town.story_requested.connect(func(): _destinations.append("story"))
	town.conversation_read.connect(func(id: String): _conversations.append(id))
	host.add_child(town)
	town.set_process(false)
	await process_frame
	await process_frame

	_expect(town.get_hero_position() == Vector2(Town.START_X, Town.FLOOR_Y), "town did not use the street entry")
	_expect(town.get_nearby_feature_id() == "contract"
		and town.get_next_objective_text() == "Contract Board: First Hunt", "first objective and entry proximity disagree")
	_expect(root.gui_get_focus_owner() == town.get_landmark("contract"), "contract board lacked initial focus")
	_expect(town.get_navigation_state("forge").reason == "Clear Main 04 · Hazards and the Forge"
		and town.get_navigation_state("proxy").reason == "Defeat the Threshold Colossus", "one of the real facility gates was lost")

	var board := town.get_landmark("contract") as Glyph
	var journal := town.find_child("OpenStory", true, false) as Glyph
	var prompt := town.find_child("TownProximityPrompt", true, false) as Button
	_expect(board.active and board.text.is_empty() and not board.accessibility_name.is_empty(), "board icon missing name or selection")
	_expect(journal.notified and journal.text.is_empty() and not journal.tooltip_text.is_empty(), "journal unread marker")
	_expect((town.get_landmark("forge") as Glyph).locked and prompt.visible and "Contract Board" in prompt.text, "lock marker or nearby prompt")
	Locale.select("zh_CN")
	await process_frame
	_expect(prompt.text == (tr("E · Open %s") % tr("Contract Board")).get_slice(" · ", 1)
			and not "Contract Board" in prompt.text, "board kept its old language")
	Locale.select("en")
	await process_frame
	_expect(prompt.text == "Open Contract Board", "board did not return to English")
	var mira := town.get_landmark("npc:mira") as Glyph
	var oren := town.get_landmark("npc:oren") as Glyph
	_expect(mira.notified and not oren.notified, "street chat and unread conversations share a marker")
	_expect("E" in prompt.accessibility_name and "Contract Board" in prompt.accessibility_name, "action key missing from the accessible prompt")
	_tap(KEY_E)
	_tap(KEY_C)
	_tap(KEY_J)
	_expect(_destinations == ["contract", "character", "story"], "nearby E, C or J failed to emit its route")
	_tap(KEY_TAB)
	_expect(root.gui_get_focus_owner() == town.get_landmark("loadout"), "Tab skipped the next available stop")
	_tap(KEY_ENTER)
	_expect(town.wayfinding_report().id == "loadout" and _destinations.size() == 3
		and town.get_hero_position().x == Town.START_X, "selecting a distant facility teleported or opened it")
	town._process(0.83)
	_expect(town.nearby_resident_id()=="leia" and prompt.disabled and "Loadout" in prompt.text,
		"a passing resident replaced the walk destination")
	town._process(2.0)
	var rack := town.get_world_feature_position("loadout").x
	_expect(town.wayfinding_report().arrived and town.get_hero_position().x == rack - Town.SHOP_STANDOFF
		and town.wayfinding_report().camera_left > 0, "walk did not stop at the near edge of the rack")
	_tap(KEY_E)
	_expect(_destinations.back() == "loadout", "E did not open the approached loadout")

	var travel := town.travel_snapshot()
	town.move_hero(Vector2(0, 1), 1.0)
	_expect(town.travel_snapshot() == travel, "vertical input moved the side-view avatar")
	Input.action_press("move_right")
	town._process(1.0)
	Input.action_release("move_right")
	_expect(town.get_hero_position().x > 835.0, "right input did not advance horizontally")
	town.restore_travel(travel)
	_expect(town.travel_snapshot() == travel, "route restoration lost position, facing or destination")

	var ground := Vector2(475, 566)
	var point_before := town.get_hero_position()
	var target_x := ground.x + float(town.wayfinding_report().camera_left)
	_expect(town.click_at_design_point(ground), "street did not accept a ground click")
	town._process(2.0)
	_expect(town.get_hero_position() == Vector2(target_x, Town.FLOOR_Y)
		and town.get_hero_position() != point_before, "ground click ignored the scrolled camera")

	var leia := town.get_world_feature_position("npc:leia")
	for side in [-1,1]:
		town.set_hero_position(leia+Vector2(4*side,0))
		var old_travel := town.travel_snapshot()
		town._process(0.65)
		_expect(town.nearby_resident_id()=="leia" and town.street_facing()==-side,
			"Ranger did not turn toward the resident who stepped aside")
		_expect(town.travel_snapshot().facing==old_travel.facing,"conversation reversed stored travel")

	town.set_hero_position(Vector2(540, Town.FLOOR_Y))
	_expect(not prompt.visible, "idle street retained a nearby prompt")
	town.set_hero_position(town.get_world_feature_position("forge"))
	_expect(prompt.disabled and prompt.text.contains("Main 04") and prompt.text.contains("Hazards and the Forge"),
		"locked forge hint does not identify the contract")
	_expect(not town.activate_nearby_feature() and _destinations.back() == "loadout", "locked forge opened")
	town.set_hero_position(town.get_world_feature_position("proxy"))
	_expect(not town.activate_nearby_feature() and _destinations.back() == "loadout", "locked Proxy Bay opened")
	town.present({"initial_class": "ranger", "progression": {"proxy_unlocked": true}}, {}, "",
		{"earned_reward_tags": ["law_forge_unlock"]})
	_expect(town.activate_nearby_feature() and _destinations.back() == "proxy", "first Colossus reward did not open the Proxy Bay")
	town.set_hero_position(town.get_world_feature_position("forge"))
	_expect(town.activate_nearby_feature() and _destinations.back() == "forge", "forge reward did not open the anvil")
	town.set_hero_position(town.get_world_feature_position("training"))
	_expect(prompt.text.contains("Iven’s Range"),"use the name of the range on its sign and action")
	_expect(town.activate_nearby_feature() and _destinations.back() == "training", "Training route did not open")

	# Approaching from either side should leave both silhouettes visible.
	for side in [-1, 1]:
		var resident := town.get_world_feature_position("npc:mira")
		town.set_hero_position(resident + Vector2(138*side,0))
		_expect(town.navigation_card_activated("npc:mira"), "select resident")
		town._process(1.0)
		_expect(town.get_hero_position().x == resident.x+side*Town.TALK_STANDOFF
			and town.nearby_resident_id()=="mira" and not town.is_dialogue_open(),
			"resident walk occluded Mira, overshot, or auto-opened dialogue")
		var resting := resident+Vector2(14*side,0)
		town.set_hero_position(resting)
		for i in 24:
			town._process(1.0/30.0)
		_expect(town.get_hero_position()==resting and town.nearby_resident_id()=="mira"
			and mira.get_rect().get_center().x==resting.x-side*Town.TALK_STANDOFF,
			"stepping aside blocked conversation or moved the player")
		town.move_hero(Vector2(side,0),0.30)
		town._process(0.6)
		_expect(mira.get_rect().get_center().x==resident.x, "Mira did not step back")
	town.set_hero_position(town.get_world_feature_position("npc:mira"))
	_tap(KEY_E)
	_expect(town.is_dialogue_open() and town.dialogue_report().entry_id == "talk_current", "nearby E did not open the current resident conversation")
	var shortcuts := town.find_child("StreetShortcuts", true, false) as Control
	var talk := town.find_child("DialoguePanel", true, false) as PanelContainer
	_expect(not shortcuts.visible and talk.get_rect().end.y < 380, "street controls or dialogue cover the speakers")
	_expect(absf(town.get_hero_position().x - mira.get_rect().get_center().x) >= Town.TALK_STANDOFF, "talk opened on overlapping figures")
	travel = town.travel_snapshot()
	town.move_hero(Vector2.RIGHT, 1.0)
	_expect(town.travel_snapshot() == travel, "town moved during resident dialogue")
	_tap(KEY_ESCAPE)
	_expect(shortcuts.visible and not town.is_dialogue_open() and _conversations.is_empty(), "dismissing a conversation lost controls or marked it read")
	_tap(KEY_E)
	_tap(KEY_E)
	_tap(KEY_E)
	_expect(not town.is_dialogue_open() and _conversations == ["talk_current"], "completing a conversation did not emit one read receipt")

	town.set_hero_position(town.get_world_feature_position("npc:iven"))
	Locale.select("zh_CN")
	await process_frame
	_tap(KEY_E)
	_expect(town.is_dialogue_open() and town.dialogue_report().pages == 1,"resident without a journal scene can speak")
	var speech := town.find_child("DialogueSpeech", true, false) as Label
	var role := town.find_child("DialogueRole", true, false) as Label
	var line: String = Town.STREET_TALK.iven[town.warmth_stage()]
	_expect(not (town.find_child("DialoguePrevious", true, false) as Button).visible,
		"one-line chat offered a previous line")
	_expect(speech.text == line and tr(speech.text) != line and tr(role.text) == tr("Chronicler")+" · "+tr("By the hearth"),
		"street dialogue failed to translate or baked the translation into its source")
	Locale.select("en")
	await process_frame
	_expect(tr(speech.text) == line and tr(role.text) == "Chronicler · By the hearth",
		"resident kept the original locale after a live switch")
	_tap(KEY_E)
	_expect(_conversations == ["talk_current"],"street conversation must not mark a journal page")
	var news := town.find_child("TownNews", true, false) as Button
	news.pressed.emit()
	travel = town.travel_snapshot()
	town.move_hero(Vector2.RIGHT, 1.0)
	_expect(town.information_details_expanded() and town.travel_snapshot() == travel, "News did not pause the street")
	_tap(KEY_ESCAPE)
	_expect(not town.information_details_expanded() and root.gui_get_focus_owner() == news, "Escape did not close News and restore focus")

	news.pressed.emit()
	_tap(KEY_TAB)
	_expect(root.gui_get_focus_owner() == town.find_child("TownNewsJournal",true,false), "journal is not reachable by keyboard")
	_tap(KEY_J)
	_expect(not town.information_details_expanded() and _destinations.back()=="story"
			and _conversations==["talk_current"] and town.travel_snapshot()==travel,
		"the journal shortcut moved the player or consumed an unread entry")
	var before_gate := _destinations.size()
	var gate := town.find_child("WalkToGate", true, false) as Button
	_expect(gate.tooltip_text == "Walk to the East Gate" and gate.accessibility_name == gate.tooltip_text,
		"gate shortcut should describe walking before arrival")
	gate.pressed.emit()
	_expect(town.wayfinding_report().id == "gate" and _destinations.size() == before_gate, "departure must walk first")
	town._process(10.0)
	_expect(town.get_nearby_feature_id() == "gate" and prompt.visible, "gate does not offer a departure")
	_expect(gate.tooltip_text == "Choose Contract" and gate.accessibility_name == gate.tooltip_text,
		"gate shortcut should describe contract selection after arrival")
	Locale.select("zh_CN")
	await process_frame
	var leave := tr("E · Leave Hearthside")
	_expect(gate.accessibility_name == tr("Choose Contract") and gate.accessibility_description == gate.accessibility_name,
		"gate shortcut retained its old language")
	_expect(prompt.text == leave.get_slice(" · ", 1) and prompt.accessibility_name == leave
			and not "Leave" in prompt.text, "gate label and action key disagree on language")
	Locale.select("en")
	await process_frame
	_expect(prompt.text == "Leave Hearthside", "gate did not return to English")
	Locale.shutdown()
	_tap(KEY_E)
	_expect(_destinations.back() == "contract", "gate did not open hunt selection")
	town.set_hero_position(Vector2(Town.STREET_WIDTH, Town.FLOOR_Y))
	_expect(is_equal_approx(float(town.wayfinding_report().camera_left), Town.STREET_WIDTH - Town.DESIGN_SIZE.x),
		"the camera reveals beyond the street")
	host.size = Vector2(1600, 900)
	await process_frame
	var bounds := Rect2(Vector2.ZERO, host.size)
	for id in ["contract", "loadout", "forge", "training", "proxy", "gate"]:
		var landmark := town.get_landmark(id)
		_expect(not landmark.visible or bounds.encloses(landmark.get_global_rect()), "resized sign escaped the town canvas: " + id)
	var previous := town.find_child("TownPreviousStop", true, false) as Button
	_expect(previous.visible, "no previous offscreen stop was offered")
	var end_position := town.get_hero_position()
	previous.pressed.emit()
	_expect(town.get_hero_position() == end_position and not town.wayfinding_report().id.is_empty(),
		"offscreen navigation did not set a walking destination")
	town._process(10.0)
	_expect(town.get_hero_position().x < end_position.x and town.wayfinding_report().arrived,
		"offscreen navigation did not walk to its stop")
	_expect(gate.tooltip_text == "Walk to the East Gate" and gate.accessibility_name == gate.tooltip_text,
		"gate shortcut did not return to walking when the Ranger left")
	var progress := PROFILE.duplicate(true)
	_expect(town.warmth_stage() == 0, "opening cold")
	progress.progression.completed_node_ids = ["mainline_01_first_hunt"]
	town.present(progress)
	_expect(town.warmth_stage() == 1, "first delivery")
	var patrol := town.find_child("FartherAlong", true, false) as Button
	town.show_patrol({"active":false,"reason":""})
	_expect(not patrol.visible, "patrol shown before defeating the Colossus")
	progress.progression.threshold_colossus_defeated = true
	town.present(progress)
	_expect(town.warmth_stage() == 2, "salvage road")
	_expect(patrol.text == patrol.tr("Patrol & Trials  [P]"), "shortcut does not say what P unlocks")
	town.show_patrol({"active":true,"packs":5,"total":18,"reason":""})
	_expect(patrol.visible and "5/18" in patrol.text and "packs" in patrol.accessibility_name, "patrol status missed the latest pack")
	for i in 18:
		_tap(KEY_TAB)
		if patrol.has_focus():
			break
	_expect(patrol.has_focus(), "the patrol link is skipped by Tab")
	_tap(KEY_ENTER)
	_expect(_destinations.back()=="immortality", "patrol cannot be activated from focus")
	progress.progression.early_game_complete = true
	progress.progression.repeatable_completion_counts = {"stonechannel_ironfall":10,"stonechannel_prism":3}
	progress.immortality = {"unlocked":false,"proofs":["iron3"]}
	town.present(progress)
	var goal := town.find_child("TownNewsObjective",true,false) as Label
	var optional := town.find_child("TownNewsProgress",true,false) as Label
	_expect("1/16" in goal.text and "6/6" in optional.text,"completed hunts obscured active trial marks")
	progress.immortality = {"unlocked":true}
	town.present(progress)
	_expect(town.warmth_stage() == 3, "Everlife")
	town.show_patrol({"active":false,"reason":""})
	_expect(patrol.text == patrol.tr("Patrol & Spire  [P]"), "shortcut does not point to the Spire")
	progress.spire = {"ending":6}
	town.present(progress)
	_expect(town.warmth_stage() == 4, "outer heating")
	_expect(goal.text==town.tr("Outer heating restored"),"town still requests trial marks after the ending")
	# A rapid facility -> street -> board route can retire the street within
	# the same frame it entered. Its deferred focus must leave the board alone.
	var transient := Town.new()
	transient.present(PROFILE, {}, "", CAMPAIGN)
	host.add_child(transient)
	transient.set_hero_position(transient.get_world_feature_position("training"))
	transient.hide()
	transient.queue_free()
	var destination_screen := preload("res://src/presentation/contract_screen.gd").new()
	host.add_child(destination_screen)
	await process_frame
	await process_frame
	_expect(root.gui_get_focus_owner()==destination_screen.find_child("ContractPicker",true,false),"hidden town stole the new board's focus")
	host.free()
	for failure in _failures:
		printerr("- " + failure)
	if _failures.is_empty():
		print("PASS  test_side_town.gd")
	quit(0 if _failures.is_empty() else 1)


func _tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)


func _expect(ok: bool, message: String) -> void:
	Assert.expect(ok, message, _failures)
