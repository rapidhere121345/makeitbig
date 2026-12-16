extends SceneTree
## The side-view HUD should only occupy space for actions the player can use.
const Hud := preload("res://src/presentation/arena_hud.gd")
const Glyph := preload("res://src/presentation/hud_glyph.gd")
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var hud := Hud.new(true)
	root.add_child(hud)
	var scene := {
		"room_display_name": "Snowbound Road", "room_count": 2, "journey_progress": 0.25, "has_boss": false,
		"player_health": 99, "player_health_max": 100, "has_target": true,
		"attack_target_label": "Raider", "attack_target_health": 12,
		"attack_target_maximum_health": 24, "attack_target_in_range": true,
		"dodge_cooldown_seconds": 0.5,
	}
	hud.present(scene)
	await process_frame
	await process_frame
	var heading := hud.find_child("EncounterHeading", true, false) as Label
	var bar := hud.find_child("BossHealthBar", true, false) as ProgressBar
	var status := hud.find_child("HeroStatusLabel", true, false) as Label
	var cue := hud.find_child("BossStateLabel", true, false) as Label
	var primary := hud.find_child("Skill1Button", true, false) as Button
	var mark := hud.find_child("Skill2Button", true, false) as Button
	var dash := hud.find_child("Skill3Button", true, false) as Button
	var dodge := hud.find_child("DodgeButton", true, false) as Button
	var pause := hud.find_child("ReturnButton", true, false) as Glyph
	var report := hud.find_child("SummaryToggleButton", true, false) as Glyph
	var journey := hud.find_child("JourneyProgress", true, false) as Control
	_expect(journey.visible and journey.get("fraction") == 0.25, "journey progression")
	_expect(heading.text == "Snowbound Road" and heading.tooltip_text == heading.text and not bar.visible and not cue.visible, "duplicate target HUD")
	_expect(not status.visible and hud.combat_layout_report().critical_visible, "routine hero state")
	_expect(pause.symbol == "pause" and pause.tooltip_text == "Pause Esc" and report.symbol == "report", "utility controls")
	_expect(hud.is_pointer_over_interface(pause.get_global_rect().get_center()), "pause click leaked to playfield")
	var inside_report := Vector2(1050, 300)
	_expect(not hud.is_pointer_over_interface(inside_report), "closed report intercepted shot")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	root.push_input(tab)
	_expect(report.active and hud.is_pointer_over_interface(inside_report), "Tab failed to open live report")
	report.pressed.emit()
	_expect(not report.active and not hud.is_pointer_over_interface(inside_report), "click failed to close report")
	_expect(primary.is_visible_in_tree() and not mark.visible and not dash.visible, "empty slots should fold")
	_expect(primary.get_global_rect().get_center().x + dodge.get_global_rect().get_center().x == 1280, "dock alignment")
	_expect(not primary.get_node("SkillName").visible and primary.get_node("PrimaryKey").visible, "skill binding")
	_expect(dodge.get_node("SkillState").text == "0.5" and hud.skill_cooldown_progress("DodgeButton") > 0, "dodge countdown")
	scene.merge({"hunter_mark_equipped": true, "dash_equipped": true, "player_health": 20,
		"attack_target_in_range": false}, true)
	hud.present(scene)
	await process_frame
	_expect(mark.visible and dash.visible and cue.visible and cue.text == "Out of Range", "loadout and range cue")
	_expect(status.visible and hud.combat_layout_report().hero_health_warning, "critical health warning")
	var volley := hud.find_child("volley", true, false) as Button
	var frost := hud.find_child("frost", true, false) as Button
	_expect(not volley.visible and not frost.visible, "techniques appeared before unlock")
	scene.merge({"ranger_level":3, "attack_target_in_range":true, "nearest_distance":60.0},true)
	hud.present(scene)
	_expect(volley.visible and not volley.disabled and not frost.visible, "level 3 technique")
	var requests: Array[String] = []
	hud.technique_requested.connect(func(key: String): requests.append(key))
	volley.pressed.emit()
	scene.merge({"ranger_level":5,"volley_ticks":90}, true)
	hud.present(scene)
	await process_frame
	_expect(frost.visible and not frost.disabled and volley.disabled, "level 5 technique")
	_expect(is_equal_approx(hud.skill_cooldown_progress("volley"), 0.5), "technique cooldown")
	frost.pressed.emit()
	_expect(requests == ["volley","frost"], "technique signals")
	_expect(primary.get_global_rect().get_center().x + frost.get_global_rect().get_center().x == 1280, "expanded dock alignment")
	_expect("Evade damage" in dodge.tooltip_text and "still take damage" in dash.tooltip_text, "mobility descriptions")
	_expect(hud.is_pointer_over_interface(frost.get_global_rect().get_center()), "technique click leaked to playfield")
	scene.merge({"has_boss": true, "boss_ratio_known": true, "boss_ratio": 0.6, "boss_cue": "Slam"}, true)
	hud.present(scene)
	_expect(not journey.visible and bar.visible and bar.value == 60 and cue.visible and cue.text == "Slam", "boss cue and life bar")
	scene.selected_mode = "Auto"
	hud.present(scene)
	_expect(not primary.is_visible_in_tree() and not hud.is_pointer_over_interface(Vector2(600, 640)), "Auto dock blocked playfield")
	scene.merge({"battle_over": true, "battle_victory": true, "loot_prompt_text": "Loot to the left"}, true)
	hud.present(scene)
	_expect(pause.symbol.is_empty() and pause.text == "Finish Task" and hud.input_feedback_text() == "Loot to the left", "loot and continue")
	hud.free()
	for reason in failures:
		printerr("- ", reason)
	print("PASS test_side_hud.gd" if failures.is_empty() else "FAIL test_side_hud.gd")
	quit(0 if failures.is_empty() else 1)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
