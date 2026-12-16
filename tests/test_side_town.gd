extends SceneTree
## Side-view town travel, route guards, dialogue receipts and keyboard access.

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
	_expect(town.get_navigation_state("forge").reason == "Needs forge reward"
		and town.get_navigation_state("proxy").reason == "First Colossus Kill", "one of the real facility gates was lost")

	var board := town.get_landmark("contract") as Glyph
	var journal := town.find_child("OpenStory", true, false) as Glyph
	var prompt := town.find_child("TownProximityPrompt", true, false) as Button
	_expect(board.active and board.text.is_empty() and not board.accessibility_name.is_empty(), "board icon missing name or selection")
	_expect(journal.notified and journal.text.is_empty() and not journal.tooltip_text.is_empty(), "journal unread marker")
	_expect((town.get_landmark("forge") as Glyph).locked and prompt.visible and "Contract Board" in prompt.text, "lock marker or nearby prompt")
	_tap(KEY_E)
	_tap(KEY_C)
	_tap(KEY_J)
	_expect(_destinations == ["contract", "character", "story"], "nearby E, C or J failed to emit its route")
	_tap(KEY_TAB)
	_expect(root.gui_get_focus_owner() == town.get_landmark("loadout"), "Tab skipped the next available stop")
	_tap(KEY_ENTER)
	_expect(town.wayfinding_report().id == "loadout" and _destinations.size() == 3
		and town.get_hero_position().x == Town.START_X, "selecting a distant facility teleported or opened it")
	town._process(2.0)
	_expect(town.wayfinding_report().arrived and town.get_hero_position().x == 835.0
		and town.wayfinding_report().camera_left > 0, "tab-selected walk did not arrive or scroll")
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

	town.set_hero_position(Vector2(540, Town.FLOOR_Y))
	_expect(not prompt.visible, "idle street retained a nearby prompt")
	town.set_hero_position(town.get_world_feature_position("forge"))
	_expect(not town.activate_nearby_feature() and _destinations.back() == "loadout", "locked forge opened")
	town.set_hero_position(town.get_world_feature_position("proxy"))
	_expect(not town.activate_nearby_feature() and _destinations.back() == "loadout", "locked Proxy Bay opened")
	town.present({"initial_class": "ranger", "progression": {"proxy_unlocked": true}}, {}, "",
		{"earned_reward_tags": ["law_forge_unlock"]})
	_expect(town.activate_nearby_feature() and _destinations.back() == "proxy", "first Colossus reward did not open the Proxy Bay")
	town.set_hero_position(town.get_world_feature_position("forge"))
	_expect(town.activate_nearby_feature() and _destinations.back() == "forge", "forge reward did not open the anvil")
	town.set_hero_position(town.get_world_feature_position("training"))
	_expect(town.activate_nearby_feature() and _destinations.back() == "training", "Training route did not open")

	town.set_hero_position(town.get_world_feature_position("npc:mira"))
	_tap(KEY_E)
	_expect(town.is_dialogue_open() and town.dialogue_report().entry_id == "talk_current", "nearby E did not open the current resident conversation")
	travel = town.travel_snapshot()
	town.move_hero(Vector2.RIGHT, 1.0)
	_expect(town.travel_snapshot() == travel, "town moved during resident dialogue")
	_tap(KEY_ESCAPE)
	_expect(not town.is_dialogue_open() and _conversations.is_empty(), "dismissing a conversation marked it read")
	_tap(KEY_E)
	_tap(KEY_E)
	_tap(KEY_E)
	_expect(not town.is_dialogue_open() and _conversations == ["talk_current"], "completing a conversation did not emit one read receipt")

	var news := town.find_child("TownNews", true, false) as Button
	news.pressed.emit()
	travel = town.travel_snapshot()
	town.move_hero(Vector2.RIGHT, 1.0)
	_expect(town.information_details_expanded() and town.travel_snapshot() == travel, "News did not pause the street")
	_tap(KEY_ESCAPE)
	_expect(not town.information_details_expanded() and root.gui_get_focus_owner() == news, "Escape did not close News and restore focus")

	var gate := town.find_child("WalkToGate", true, false) as Button
	gate.pressed.emit()
	_expect(town.wayfinding_report().id == "gate" and _destinations.back() == "training", "departure must walk first")
	town._process(10.0)
	_expect(town.get_nearby_feature_id() == "gate" and prompt.visible, "gate does not offer a departure")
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
