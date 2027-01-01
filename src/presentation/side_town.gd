class_name SideTown
extends Control
## Hearthside's walkable street. The game root owns route and profile changes.

signal contract_requested
signal character_requested
signal story_requested
signal conversation_read(entry_id: String)
signal title_requested
signal feature_requested(feature_id: String)

const ShellTheme := preload("res://src/presentation/shell_theme.gd")
const UiKit := preload("res://src/presentation/ui_kit.gd")
const Notes := preload("res://src/presentation/road_notes.gd")
const HubObjectives := preload("res://src/presentation/base_hub/hub_objectives.gd")
const ArrowNotes := preload("res://src/presentation/arrow_notes.gd")
const TownDialogue := preload("res://src/presentation/town_dialogue.gd")
const TownInterface := preload("res://src/presentation/side_town/town_interface.gd")
const Tracks := preload("res://src/presentation/side_town/tracks.gd")
const SideArt := preload("res://src/presentation/side_art.gd")

const DESIGN_SIZE := Vector2(1280.0, 720.0)
const STREET_WIDTH := 2560.0
const FLOOR_Y := 535.0
const WALK_SPEED := 310.0
const START_X := 386.0
const STREET_MARGIN := 48.0
const FACILITY_REACH := 78.0
const TALK_REACH := 68.0
# A marker points to the subject. Approach from either side without
# walking through the person or standing inside a burning forge.
const TALK_STANDOFF := 60.0
const SHOP_STANDOFF := 68.0
const GROUND_CLICK_TOP := 302.0
const GROUND_CLICK_BOTTOM := 610.0

const STOPS := [
	{"id": "npc:mira", "x": 230.0},
	{"id": "contract", "x": 450.0},
	{"id": "npc:leia", "x": 640.0},
	{"id": "loadout", "x": 835.0},
	{"id": "npc:oren", "x": 1015.0},
	{"id": "forge", "x": 1200.0},
	{"id": "npc:taren", "x": 1390.0},
	{"id": "training", "x": 1570.0},
	{"id": "npc:iven", "x": 1755.0},
	{"id": "proxy", "x": 1940.0},
	{"id": "gate", "x": 2340.0},
]

const STREET_TALK := {
	"mira": [
		"I saved you a seat. Bring a blanket.",
		"I can boil the kettle twice now. Tea?",
		"The sled woke me. I’d forgotten that sound.",
		"Leave a note before you go. I still worry.",
		"Sit. Let me tell you about the winter the river froze solid.",
	],
	"leia": [
		"I count the breaths between the knocks in the pipe.",
		"Three knocks, then a hiss. That’s the water moving.",
		"Mira let me open the valve. Only a quarter turn.",
		"You keep the road open. I’ll take the night watch.",
		"Quiet, isn’t it? The pipes stopped knocking.",
	],
	"oren": [
		"My fingers stick to the buckle. Hold this end.",
		"Those gloves still fit? I left room for a lining.",
		"Found better gloves? Move Split Shot to the new pair in Loadout.",
		"Let the proxy bring in scrap. We’ll see what’s worth mending.",
		"First day in years I’ve mended a toy. A little wooden fox.",
	],
	"taren": [
		"I brought six sleds here last winter. One made it back.",
		"Take the east gate. I marked the turn with red cloth.",
		"Both runners held. Tomorrow we try a heavier load.",
		"Pick a bonus to look for. Your proxy can stop the patrol when it finds a match.",
		"Next sled has apples. Don’t tell Mira yet.",
	],
	"iven": [
		"One arrow. How many times can it hit before it fades?",
		"Try the same bow with a faster arrow. Count the generations.",
		"Pair Split Shot with Shared Prey. Can you get Chain Chance above 50%?",
		"Keep the charge the same and change the return path. Compare the fifth shot.",
		"I left the last page blank. What will you try next?",
	],
}

var _profile: Dictionary = {}
var _last_result: Dictionary = {}
var _status_message := ""
var _campaign_snapshot: Dictionary = {}
var _character_snapshot: Dictionary = {}
var _story_snapshot: Dictionary = {}
var _unlock_reasons: Dictionary = {}
var _conversations: Dictionary = {}
var _objectives := HubObjectives.new(self)
var _ui := TownInterface.new()
var _dialogue: TownDialogue
var _shot: SideArt.ConversationView
var _canvas: Control
var _ready_for_input := false
var _patrol := {}

var _hero_x := START_X
var _camera_left := 0.0
var _facing := 1
var _walking := false
var _tracks := Tracks.new()
var _time := 0.0
var _click_target := INF
var _destination_id := ""
var _focus_id := ""
var _nearby_id := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = SideArt.light("town")
	theme = ShellTheme.create()
	_canvas = Control.new()
	_canvas.name = "TownCanvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.size = DESIGN_SIZE
	add_child(_canvas)
	# Put the shortcuts away while talking so both actors remain in view.
	var shortcuts := Control.new()
	shortcuts.name = "StreetShortcuts"
	shortcuts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shortcuts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.add_child(shortcuts)
	_ui.build(shortcuts, STOPS)
	_ui.stop_pressed.connect(_on_stop_pressed)
	_ui.walk_pressed.connect(_walk_to_stop)
	_ui.header_buttons.depart.pressed.connect(_on_stop_pressed.bind("gate"))
	_ui.header_buttons.chapter.pressed.connect(func(): feature_requested.emit("immortality"))
	_ui.prompt_pressed.connect(_activate_prompt)
	_ui.character_requested.connect(func(): character_requested.emit())
	_ui.story_requested.connect(func(): story_requested.emit())
	_ui.news_toggled.connect(func(): _set_news_open(not information_details_expanded()))
	_ui.settings_requested.connect(_open_settings)
	_ui.title_requested.connect(func(): title_requested.emit())

	_dialogue = TownDialogue.new()
	_dialogue.above_street = true
	_canvas.add_child(_dialogue)
	_dialogue.visibility_changed.connect(func(): shortcuts.visible = not _dialogue.visible)
	_dialogue.finished.connect(func(entry_id: String):
		if not entry_id.is_empty():
			conversation_read.emit(entry_id))
	_dialogue.dismissed.connect(func():
		_shot = null
		_refresh_street()
		queue_redraw())
	resized.connect(_fit_canvas)
	_ready_for_input = true
	_fit_canvas()
	_apply_presentation()
	_focus_initial_stop.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _ready_for_input:
		_apply_presentation()


func _fit_canvas() -> void:
	_canvas.scale = size / DESIGN_SIZE
	queue_redraw()


func warmth_stage() -> int:
	return preload("res://src/presentation/hearth_journey.gd").stage(_profile)


func _draw() -> void:
	material.set_shader_parameter("street_scroll",_camera_left)
	material.set_shader_parameter("winter_time", _time)
	var stage := warmth_stage()
	material.set_shader_parameter("heating", stage/4.0)
	SideArt.draw_town(self, size, _camera_left, _hero_x, street_facing(), _walking,
		STOPS, _time, stage, _tracks, _shot)


func _process(delta: float) -> void:
	_time += delta
	if _interactions_blocked():
		_walking = false
	else:
		var direction := Input.get_axis("move_left", "move_right")
		if not is_zero_approx(direction):
			move_hero(Vector2(direction, 0), delta)
		elif is_finite(_click_target):
			_move_toward(_click_target, WALK_SPEED * delta)
			if is_equal_approx(_hero_x, _click_target):
				_click_target = INF
		else:
			_walking = false
	if _tracks.make_room(STOPS,_hero_x,_facing,_walking,delta,TALK_STANDOFF):
		for stop: Dictionary in STOPS:
			if String(stop.id).begins_with("npc:"):
				_ui.place_sign(stop.id,float(stop.x)-_camera_left+_tracks.offset(stop.id).x)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _ready_for_input or not is_visible_in_tree() or is_dialogue_open():
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if information_details_expanded():
		if key == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_set_news_open(false)
		elif key==KEY_P and _ui.header_buttons.chapter.visible:
			get_viewport().set_input_as_handled()
			feature_requested.emit("immortality")
		elif _ui.news.navigate(key):
			get_viewport().set_input_as_handled()
		return
	match key:
		KEY_TAB:
			get_viewport().set_input_as_handled()
			_cycle_focus(event.shift_pressed)
		KEY_P:
			if _ui.header_buttons.chapter.visible:
				get_viewport().set_input_as_handled()
				feature_requested.emit("immortality")
		KEY_C:
			get_viewport().set_input_as_handled()
			character_requested.emit()
		KEY_J:
			get_viewport().set_input_as_handled()
			story_requested.emit()
		KEY_E:
			get_viewport().set_input_as_handled()
			activate_nearby_interaction()
		KEY_ENTER, KEY_SPACE:
			if _focus_id.begins_with("npc:") or _is_facility(_focus_id):
				get_viewport().set_input_as_handled()
				_on_stop_pressed(_focus_id)
		KEY_ESCAPE:
			if not _focus_id.is_empty():
				get_viewport().set_input_as_handled()
				_clear_focus()
				_refresh_street()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var point: Vector2 = event.position / _canvas.scale
		var over_stop := not _interactions_blocked() and point.y >= GROUND_CLICK_TOP and point.y < FLOOR_Y \
				and not _stop_near(point.x + _camera_left,true).is_empty()
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if over_stop else CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if click_at_design_point(event.position / _canvas.scale):
			accept_event()


func present(profile: Dictionary, last_result: Dictionary = {}, status_message: String = "", campaign_snapshot: Dictionary = {}) -> void:
	_profile = profile.duplicate(true)
	_last_result = last_result.duplicate(true)
	_campaign_snapshot = campaign_snapshot.duplicate(true)
	_status_message = status_message
	if _ready_for_input:
		_apply_presentation()


func present_adventure(character: Dictionary, story: Dictionary) -> void:
	_character_snapshot = character.duplicate(true)
	_story_snapshot = story.duplicate(true)
	if _ready_for_input:
		_apply_presentation()


func show_patrol(state: Dictionary) -> void:
	_patrol = state
	if not _ready_for_input:
		return
	_ui.chapter.present(bool(_profile.get("progression",{}).get("threshold_colossus_defeated",false)),
		state, bool(_profile.get("immortality",{}).get("unlocked",false)))


func _apply_presentation() -> void:
	if not _patrol.is_empty():
		show_patrol(_patrol)
	_unlock_reasons = _objectives._derive_unlock_reasons()
	for id: String in _unlock_reasons:
		_unlock_reasons[id] = HubObjectives.STREET_HINTS.get(id,_unlock_reasons[id])
	_conversations.clear()
	for entry: Dictionary in _story_snapshot.get("available_conversations", []):
		var id := "npc:" + String(entry.get("npc", ""))
		if not _conversations.has(id) or int(entry.get("stage", 0)) >= int(_conversations[id].get("stage", 0)):
			_conversations[id] = entry

	# Unread journal scenes always take precedence. Street talk has no
	# journal id and therefore never creates or consumes a read receipt.
	for resident in STREET_TALK:
		var key: String = "npc:"+resident
		if not _conversations.has(key) or _conversations[key].get("is_read",false):
			_conversations[key] = {"npc":resident, "npc_name":TownDialogue.NPC_NAMES[resident],
				"title":"By the hearth", "id":"", "pages":[STREET_TALK[resident][warmth_stage()]]}
	var raw_class := String(_profile.get("initial_class", "ranger"))
	var class_label := String({"ranger": "Ranger", "alchemist": "Alchemist", "mage": "Mage"}.get(raw_class, raw_class))
	_ui.news.profile.text = "Lv.%d · %s" % [int(_character_snapshot.get("level", 1)), class_label]
	_ui.objective.text = _objectives._displayed_objective_text()
	var narrative_objective := UiKit.as_dictionary(_story_snapshot.get("current_objective", {}))
	_ui.objective.tooltip_text = String(narrative_objective.get("text", _ui.objective.text))
	var notes := Notes.new(_profile)
	if not notes.target.is_empty():
		_ui.objective.text = notes.heading()
		_ui.objective.tooltip_text = notes.guidance()
	_ui.news.objective.text = _ui.objective.text
	var points := int(_character_snapshot.get("points_available", 0))
	var unread := 0
	for entry: Dictionary in _story_snapshot.get("journal_entries", []):
		if not bool(entry.get("is_read", false)):
			unread += 1
	_ui.set_shortcuts(points, unread)
	var news_status := _objectives._localized_status(_status_message)
	_ui.news.status.text = news_status
	_ui.news.status.visible = not news_status.is_empty()
	_ui.news.settlement.text = _objectives._settlement_text()
	_ui.news.settlement.visible = not _last_result.is_empty()
	_ui.news.progress.text = notes.hunts_summary() if notes.hunts>=0 else get_progress_text()
	_ui.news.progress.visible = notes.hunts>=0 or (_ui.news.progress.text.contains("✓") and notes.target.is_empty())
	var run := ArrowNotes.readings(_last_result)
	_ui.news.report(warmth_stage(),_story_snapshot.get("town_changes",[]),
		ArrowNotes.hearthside_record(run,_profile.get("spire",{})),
		_story_snapshot.get("available_conversations",[]))
	_ui.news.show_destination(notes)
	_update_signs()
	_refresh_street()


func move_hero(direction: Vector2, delta: float) -> void:
	if _interactions_blocked() or not direction.is_finite() or not is_finite(delta) or delta <= 0.0:
		return
	if is_zero_approx(direction.x):
		return
	_click_target = INF
	_clear_focus()
	var distance := clampf(direction.x, -1.0, 1.0) * WALK_SPEED * delta
	_move_toward(_hero_x + distance, absf(distance))


func _move_toward(target: float, distance: float) -> void:
	var previous := _hero_x
	_place_hero(Vector2(move_toward(_hero_x, target, distance), FLOOR_Y))
	_walking = not is_equal_approx(previous, _hero_x)
	if _walking:
		_facing = 1 if _hero_x > previous else -1
		_tracks.advance(previous,_hero_x,_time)


func travel_snapshot() -> Dictionary:
	return {
		"position": get_hero_position(),
		"facing": "east" if _facing > 0 else "west",
		"destination": _destination_id,
	}


func restore_travel(snapshot: Dictionary) -> void:
	var point: Variant = snapshot.get("position")
	var facing := String(snapshot.get("facing", ""))
	if not point is Vector2 or not point.is_finite() or facing not in ["east", "west"]:
		return
	var destination := String(snapshot.get("destination", ""))
	_destination_id = destination if not _find_stop(destination).is_empty() else ""
	_facing = 1 if facing == "east" else -1
	_click_target = INF
	_walking = false
	set_hero_position(point)


func set_hero_position(point: Vector2) -> void:
	_tracks.reset()
	_clear_focus()
	_place_hero(point)


func _place_hero(point: Vector2) -> void:
	if not point.is_finite():
		return
	_hero_x = clampf(point.x, STREET_MARGIN, STREET_WIDTH - STREET_MARGIN)
	_camera_left = clampf(_hero_x - DESIGN_SIZE.x * 0.5, 0.0, STREET_WIDTH - DESIGN_SIZE.x)
	if _ready_for_input:
		_refresh_street()
	queue_redraw()


func get_hero_position() -> Vector2:
	return Vector2(_hero_x, FLOOR_Y)


func get_world_feature_position(id: String) -> Vector2:
	var stop := _find_stop(id)
	return Vector2(float(stop.x), FLOOR_Y) if not stop.is_empty() else Vector2.ZERO


func click_at_design_point(point: Vector2) -> bool:
	if _interactions_blocked() or point.y < GROUND_CLICK_TOP or point.y > GROUND_CLICK_BOTTOM 			or point.x < 0 or point.x > DESIGN_SIZE.x:
		return false
	var world_x := point.x + _camera_left
	if point.y < FLOOR_Y:
		var id := _stop_near(world_x,true)
		if not id.is_empty():
			_on_stop_pressed(id)
			return true
	_clear_focus()
	_destination_id = ""
	_click_target = clampf(world_x, STREET_MARGIN, STREET_WIDTH - STREET_MARGIN)
	_refresh_street()
	return true


func get_nearby_feature_id() -> String:
	return _nearby_id if _is_facility(_nearby_id) else ""


# A resident may step aside after the Ranger stops on their mark.
# Looking at them should leave the saved direction of travel alone.
func street_facing() -> int:
	if _walking or not _nearby_id.begins_with("npc:"):
		return _facing
	var gap := get_world_feature_position(_nearby_id).x + _tracks.offset(_nearby_id).x - _hero_x
	return int(signf(gap)) if absf(gap)>=28.0 else _facing


func nearby_resident_id() -> String:
	return _nearby_id.trim_prefix("npc:") if _nearby_id.begins_with("npc:") else ""


func activate_nearby_feature() -> bool:
	return _activate_stop(get_nearby_feature_id())


func activate_nearby_interaction() -> bool:
	return _activate_stop(_nearby_id)


func _activate_stop(id: String) -> bool:
	if _interactions_blocked() or id.is_empty() or id != _nearby_id:
		return false
	_click_target = INF
	_walking = false
	_destination_id = id
	_focus_stop(id)
	if id.begins_with("npc:"):
		var opened := _dialogue.open_conversation(_conversations[id])
		if opened:
			var dx := get_world_feature_position(id).x - _hero_x
			_tracks.take_place(id, dx, _facing, TALK_STANDOFF)
			var home := _hero_x + dx - _camera_left
			var host := home + _tracks.offset(id).x
			_ui.place_sign(id, host)
			_shot = SideArt.ConversationView.new(_hero_x - _camera_left, host, home, _dialogue.guest_id)
			_dialogue.frame_street(_shot.light)
			_ui.prompt.hide()
			queue_redraw()
		return opened
	if _unlock_reasons.has(id):
		_refresh_street()
		return false
	if id in ["contract","gate"]:
		contract_requested.emit()
	else:
		feature_requested.emit(id)
	return true


func _on_stop_pressed(id: String) -> void:
	if _interactions_blocked() or not _can_select(id):
		return
	if id == _nearby_id:
		_activate_stop(id)
	else:
		_walk_to_stop(id)


func _walk_to_stop(id: String) -> void:
	if _interactions_blocked() or not _can_select(id):
		return
	_clear_focus()
	_destination_id = id
	var stop_x := float(_find_stop(id).x)
	var gap := TALK_STANDOFF if id.begins_with("npc:") else SHOP_STANDOFF
	var approach := clampf(_hero_x-stop_x, -gap, gap)
	_click_target = stop_x if id=="gate" else stop_x + approach
	_refresh_street()


func _activate_prompt() -> void:
	if _can_select(_focus_id) and _focus_id != _nearby_id:
		_walk_to_stop(_focus_id)
	else:
		activate_nearby_interaction()


func is_dialogue_open() -> bool:
	return _dialogue != null and _dialogue.is_open()


func dialogue_report() -> Dictionary:
	return _dialogue.dialogue_report() if _dialogue != null else {"open": false}


func talk_to_resident(resident_id: String) -> bool:
	return _activate_stop("npc:" + resident_id)


func information_details_expanded() -> bool:
	return _ui.news != null and _ui.news.visible


func _set_news_open(open: bool) -> void:
	_ui.news.visible = open
	if open:
		_click_target = INF
		_walking = false
		_ui.prompt.hide()
		_ui.news.open()
	else:
		_focus_stop("news")


func _open_settings() -> void:
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is SessionMenuHost:
			var menu: Node = ancestor.get_session_menu()
			if menu != null:
				if information_details_expanded():
					_set_news_open(false)
				menu.open_menu()
			return
		ancestor = ancestor.get_parent()


func _interactions_blocked() -> bool:
	return not _ready_for_input or is_dialogue_open() or information_details_expanded()


func get_next_objective_text() -> String:
	var notes := Notes.new(_profile)
	return _objectives._next_objective_text() if notes.target.is_empty() else notes.heading()


func get_progress_text() -> String:
	return _objectives._early_progress_text(UiKit.as_dictionary(_profile.get("progression", {})))


func get_landmark(id: String) -> Button:
	return _ui.stops.get(id)


func get_navigation_state(id: String) -> Dictionary:
	if not _is_facility(id):
		return {}
	return {"id": id, "title": _stop_title(id), "locked": _unlock_reasons.has(id), "reason": _unlock_reasons.get(id, "")}


func navigation_card_activated(id: String) -> bool:
	if _interactions_blocked() or not _can_select(id):
		return false
	_on_stop_pressed(id)
	return true


func get_prompt_rect() -> Rect2:
	return _ui.prompt.get_rect() if _ui.prompt != null else Rect2()


func wayfinding_report() -> Dictionary:
	return {
		"id": _destination_id,
		"arrived": not _destination_id.is_empty() and _destination_id == _nearby_id,
		"camera_left": _camera_left,
	}


func _refresh_street() -> void:
	var previous := _nearby_id
	_nearby_id = _stop_near(_hero_x)
	if previous != _nearby_id:
		if previous == "gate" or _nearby_id == "gate":
			_ui.set_at_gate(_nearby_id == "gate")
		_update_sign(previous)
		_update_sign(_nearby_id)
	var left_id := ""
	var right_id := ""
	for stop: Dictionary in STOPS:
		var id := String(stop.id)
		var screen_x := float(stop.x) - _camera_left+_tracks.offset(id).x
		_ui.place_sign(id, screen_x)
		if _ui.sign_visible(id) or not _can_select(id):
			continue
		if screen_x < DESIGN_SIZE.x * 0.5:
			left_id = id
		elif right_id.is_empty():
			right_id = id
	if _can_select(_focus_id) and not _ui.sign_visible(_focus_id):
		if float(_find_stop(_focus_id).x) < _camera_left + DESIGN_SIZE.x * 0.5:
			left_id = _focus_id
		else:
			right_id = _focus_id
	_ui.set_edges(left_id, _stop_title(left_id), right_id, _stop_title(right_id))
	_refresh_prompt()


func _refresh_prompt() -> void:
	if _interactions_blocked():
		_ui.prompt.hide()
		return
	if _can_select(_focus_id) and _focus_id != _nearby_id:
		_ui.set_prompt(tr("Enter · Walk to %s") % tr(_stop_title(_focus_id)), true)
	elif is_finite(_click_target) and not _destination_id.is_empty() and _nearby_id != _destination_id:
		var place := tr(_stop_title(_destination_id))
		_ui.set_prompt(place+"  →" if _click_target > _hero_x else "←  "+place, false)
	elif _nearby_id.is_empty():
		_ui.set_prompt("", false)
	elif _unlock_reasons.has(_nearby_id):
		_ui.set_prompt("%s · %s" % [tr("Locked"), tr(String(_unlock_reasons[_nearby_id]))], false)
	elif _nearby_id == "gate":
		_ui.set_prompt(tr("E · Leave Hearthside"), true)
	elif _nearby_id.begins_with("npc:"):
		_ui.set_prompt(tr("E · Talk to %s") % tr(_stop_title(_nearby_id)), true)
	else:
		_ui.set_prompt(tr("E · Open %s") % tr(_stop_title(_nearby_id)), true)


func _update_signs() -> void:
	for stop: Dictionary in STOPS:
		_update_sign(String(stop.id))


func _update_sign(id: String) -> void:
	if id.is_empty():
		return
	var title := _stop_title(id)
	var note := String(_conversations.get(id, {}).get("title", ""))
	if id == "gate":
		note = "Leave town and choose a hunt"
	elif _is_facility(id):
		note = _objectives._nav_status_text(id)
	var scene: Dictionary = _conversations.get(id,{})
	var unheard := not str(scene.get("id","")).is_empty() and not bool(scene.get("is_read",false))
	_ui.set_sign(id, title, tr(title) + "\n" + tr(note) if not note.is_empty() else title, _can_select(id), id == _nearby_id or id == _focus_id, _unlock_reasons.has(id), unheard)


func _cycle_focus(backward: bool) -> void:
	var ordered: Array[String] = []
	for stop: Dictionary in STOPS:
		var id := String(stop.id)
		if _can_select(id) and (_is_facility(id) or _conversations[id].id != ""):
			ordered.append(id)
	if _ui.chapter.visible:
		ordered.append("chapter")
	ordered.append_array(["depart", "talents", "journal", "news", "settings"])
	var index := ordered.find(_focus_id)
	if index < 0:
		for i in ordered.size():
			var button: Button = _ui.header_buttons.get(ordered[i], _ui.stops.get(ordered[i]))
			if button != null and button.has_focus():
				index = i
				break
	if index < 0 and backward:
		index = 0
	_focus_stop(ordered[posmod(index + (-1 if backward else 1), ordered.size())])


func _focus_initial_stop() -> void:
	# Returning from a facility and immediately opening a new route can
	# retire this street before its deferred focus runs.
	if not is_visible_in_tree() or is_queued_for_deletion():
		return
	if not _nearby_id.is_empty():
		_focus_stop(_nearby_id)
	elif not _destination_id.is_empty():
		_focus_stop(_destination_id)
	else:
		_focus_stop("contract")


func _focus_stop(id: String) -> void:
	if _interactions_blocked():
		return
	var previous := _focus_id
	_focus_id = id
	_update_sign_if_present(previous)
	_update_sign_if_present(id)
	_refresh_street()
	var button: Button = _ui.header_buttons.get(id, _ui.stops.get(id))
	if button != null and not button.visible:
		button = _ui.left if float(_find_stop(id).x) < _camera_left + DESIGN_SIZE.x * 0.5 else _ui.right
	if button != null and button.visible:
		button.grab_focus()


func _clear_focus() -> void:
	var previous := _focus_id
	_focus_id = ""
	_update_sign_if_present(previous)
	if is_inside_tree():
		var control := get_viewport().gui_get_focus_owner()
		if control != null and is_ancestor_of(control):
			control.release_focus()


func _update_sign_if_present(id: String) -> void:
	if _ui.stops.has(id):
		_update_sign(id)


func _stop_near(x: float, visible_body := false) -> String:
	var closest := ""
	var distance := INF
	for stop: Dictionary in STOPS:
		var id := String(stop.id)
		if not _can_select(id):
			continue
		var shift := _tracks.offset(id).x if visible_body else 0.0
		var gap := absf(float(stop.x)+shift-x)
		var reach := FACILITY_REACH if _is_facility(id) else TALK_REACH
		if id == "gate" and x > stop.x:
			reach = STREET_WIDTH - stop.x
		if gap <= reach and gap < distance:
			closest = id
			distance = gap
	return closest


func _stop_title(id: String) -> String:
	if id == "training":
		return "Iven’s Range"
	if id == "gate":
		return "East Gate"
	if id.begins_with("npc:"):
		return String(TownDialogue.NPC_NAMES.get(id.trim_prefix("npc:"), ""))
	return _objectives._nav_title(id)


func _can_select(id: String) -> bool:
	return _is_facility(id) or _conversations.has(id)


func _is_facility(id: String) -> bool:
	return not id.is_empty() and not id.begins_with("npc:") and not _find_stop(id).is_empty()


func _find_stop(id: String) -> Dictionary:
	for stop: Dictionary in STOPS:
		if stop.id == id:
			return stop
	return {}
