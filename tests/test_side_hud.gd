extends SceneTree
## The side-view HUD should only occupy space for actions the player can use.
const Locale := preload("res://src/localization/game_locale.gd")
const Hud := preload("res://src/presentation/arena_hud.gd")
const Glyph := preload("res://src/presentation/hud_glyph.gd")
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	Locale.select("en")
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
	var resource := hud.find_child("ResourceLabel",true,false) as Label
	var mark_icon := hud.find_child("RoadBoon",true,false) as Control
	_expect(not resource.visible and not mark_icon.visible,"no empty power meter")
	for waves in [3,1,0]:
		hud.present(scene.merged({"peak_arrows":512,"might_waves":waves}))
		var line: String = ["Peak  ·  512 arrows","Damage +40%  ·  1 fight","","Damage +40%  ·  3 fights"][waves]
		_expect(mark_icon.visible and resource.visible and resource.text==line and
			mark_icon.get_rect().end.x<=resource.position.x,"power takes priority then restores the peak")
	Locale.select("zh_CN")
	hud.present(scene.merged({"might_waves":2}))
	_expect(resource.text==Locale.text("Damage +40%%  ·  %d fights") % 2 and not "fight" in resource.text,
		"remaining fights translate without losing the percent sign")
	Locale.select("en")
	hud.present(scene)
	_expect(not resource.visible and not mark_icon.visible,"power cleared for the next expedition")
	_offer_checks(hud,scene)
	_ground_checks(hud,scene)
	var skill_note := hud.find_child("SkillNote",true,false) as Control
	_expect(skill_note!=null and not skill_note.visible and skill_note.mouse_filter==Control.MOUSE_FILTER_IGNORE,
		"skill notes wait for a hover and stay transparent to clicks")
	_expect(report.get_tooltip().is_empty() and primary.get_tooltip().is_empty()
		and primary.accessibility_description.contains("Hold to shoot"),"one visible tip with accessible text")
	_expect(hud.is_pointer_over_interface(pause.get_global_rect().get_center()), "pause click leaked to playfield")
	var inside_report := Vector2(1050, 165)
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
	scene.target_direction = -1
	hud.present(scene)
	_expect(cue.visible and cue.text.begins_with("A"), "move left toward a distant foe")
	scene.target_direction = 1
	hud.present(scene)
	_expect(cue.visible and cue.text.ends_with("D"), "move right toward a distant foe")
	scene.danger = true
	hud.present(scene)
	_expect(cue.text == "Incoming strike", "an attack overrides movement advice")
	var focus := {"title":"Ember Mage","elite":true,"kind":"fan_ranged",
		"hp":1.25,"total":690.0,"action":"fan","ticks":1}
	var badge := hud.find_child("EnemyCrest",true,false) as Control
	hud.present(scene.merged({"inspected":focus}))
	_expect(cue.text=="Incoming strike" and badge.visible,"inspecting an enemy never hides urgent danger")
	var near := scene.merged({"inspected":focus,"attack_target_in_range":true,"danger":false},true)
	hud.present(near)
	_expect(cue.visible and cue.text=="Three Flames  ·  0.1 s" and heading.text=="Elite Ember Mage   ·   2 / 690",
		"show the pointed enemy and live cast without rounding its life to zero")
	var timer := hud.find_child("OptionalClock",true,false) as Label
	hud.present(scene.merged({"speed_goal":29.4}))
	_expect(timer.visible and "30 s" in timer.text and cue.visible and "Incoming" in cue.text,
		"danger must not hide a running time goal")
	hud.present(near.merged({"speed_goal":-0.1}))
	_expect(timer.visible and timer.text=="Full loot on victory" and "Three Flames" in cue.text,
		"the end of the time goal preserves combat cues")
	Locale.select("zh_CN")
	hud.present(near.merged({"speed_goal":0.01}))
	_expect(timer.visible and timer.text==Locale.text("Optional  ·  %d s") % 1,"live translation during the last second")
	hud.present(near)
	_expect(not timer.visible,"the time goal ends with the marked fight")
	_expect(Locale.text("Three Flames") in cue.text and Locale.text("Ember Mage") in heading.text,
		"translate the focused enemy and its attack together")
	Locale.select("en")
	hud.present(scene)
	_expect(not badge.visible and heading.text=="Snowbound Road","restore the road on exit")
	scene.danger = false
	scene.selected_mode = "Auto"
	hud.present(scene)
	_expect(not cue.visible,"never direct an Auto player to move")
	var best := hud.find_child("BestShot",true,false) as Control
	_expect(not best.visible,"auto shows no chain without a second hit")
	scene.best_shot = {"hits":19,"waves":[1,2,4,8,4],"length":5,"stop":"lost","age":10}
	hud.present(scene)
	_expect(best.visible and best.accessibility_name.contains("19 hits") and best.accessibility_name.contains("1 → 2 → 4 → 8 → 4")
		and not hud.is_pointer_over_interface(best.get_global_rect().get_center()),"observing a real chain must not intercept a click")
	Locale.select("zh_CN")
	hud.present(scene)
	_expect(not best.accessibility_name.contains("Best shot") and best.accessibility_name.contains("19"),"frozen shot stayed in English")
	Locale.select("en")
	hud.present(scene.merged({"battle_over":true}))
	_expect(not best.visible,"a record cannot cover the end of the fight")
	scene.selected_mode = "Manual"
	hud.present(scene)
	_expect(not best.visible,"a record cannot cover the manual belt")
	scene.erase("best_shot")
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
	var combo := scene.duplicate(true)
	combo.merge({"combo_step":1,"mark_target_in_range":true,"stored_damage":24.5},true)
	hud.present(combo)
	_expect("Quickdraw" in mark.tooltip_text and "+24.5" in primary.tooltip_text,"mark cue and stored payload")
	combo.combo_step = 2
	hud.present(combo)
	_expect("Quickdraw" in dash.tooltip_text and "Quickdraw" not in mark.tooltip_text,"second key takes the cue")
	combo.combo_step = 3
	hud.present(combo)
	_expect("20%" in primary.tooltip_text and "+24.5" in primary.tooltip_text,"empowered bow with a stored charge")
	combo["can_seal"] = true
	hud.present(combo)
	_expect("Quickdraw" not in primary.tooltip_text and "charge" in primary.tooltip_text,"the Spire seal takes priority")
	hud.present(scene)
	_expect("Quickdraw" not in primary.tooltip_text and "Stored Shot" not in primary.tooltip_text,"strip retired talents")
	scene.merge({"has_boss": true, "boss_ratio_known": true, "boss_ratio": 0.6, "boss_cue": "Slam"}, true)
	hud.present(scene)
	_expect(not journey.visible and bar.visible and bar.value == 60 and cue.visible and cue.text == "Slam", "boss cue and life bar")
	var last := scene.duplicate(true)
	last.merge({"boss_ratio":0.00000001, "phase_threshold":0.6, "awakened":true},true)
	hud.present(last)
	var boss_text := hud.find_child("BossHpLabel",true,false) as Label
	var card := hud.find_child("BossFrame",true,false) as Control
	_expect(boss_text.text=="<0.1%" and bar.value>0.0,"a living boss never reads as dead")
	last.merge({"boss_ratio":0.0,"battle_over":true,"battle_victory":true,"end_age":18},true)
	hud.present(last)
	_expect(card.modulate.a==0.0 and bar.value==0.0, "spent boss card clears during the fall")
	hud.present(scene)
	_expect(card.modulate.a==1.0,"next encounter restores the boss card")
	scene.merge({"can_seal":false,"mark_target_in_range":true,"cooldown_ticks":{
		"hunter_mark":14,"dash":26,"basic_dodge":30},"hunter_mark_cooldown_seconds":7.0/30,
		"dash_cooldown_seconds":13.0/30},true)
	hud.present(scene)
	for id in ["DodgeButton","Skill2Button","Skill3Button"]:
		_expect(is_equal_approx(hud.skill_cooldown_progress(id),0.5),id+" uses the live duration")
	scene.hunter_mark_cooldown_seconds = 0
	hud.present(scene)
	_expect(mark.disabled and "Seal" in mark.tooltip_text,"cannot seal without charge")
	scene.dash_cooldown_seconds = 0
	hud.present(scene)
	_expect(dash.disabled and "seal first" in dash.tooltip_text,"Dash requires a live seal")
	scene.sealed = true
	hud.present(scene)
	_expect(not dash.disabled and "Return" in dash.tooltip_text,"Dash returns an active seal")
	scene.sealed = false
	scene.can_seal = true
	scene.direct_release = true
	hud.present(scene)
	_expect(not dash.visible and dash.disabled,"direct release has no Dash step")
	_expect(not mark.disabled and "at once" in mark.tooltip_text,"seal ready for an immediate release")
	scene.selected_mode = "Auto"
	hud.present(scene)
	_expect(not primary.is_visible_in_tree() and not hud.is_pointer_over_interface(Vector2(600, 640)), "Auto dock blocked playfield")
	scene.merge({"battle_over": true, "battle_victory": true, "loot_prompt_text": "Loot to the left"}, true)
	hud.present(scene)
	_expect(pause.symbol.is_empty() and pause.text == "Finish Task" and hud.input_feedback_text() == "Loot to the left", "loot and continue")
	var seal := hud.find_child("RoadSeal",true,false)
	_expect(seal.visible and not pause.visible,"Auto proceeds without a finish prompt")
	scene.merge({"selected_mode":"Manual","finish_offered":true},true)
	hud.present(scene)
	_expect(seal.visible and pause.visible and "gear" in pause.tooltip_text,"show the choice to leave uncollected equipment")
	scene.merge({"finish_offered":false, "loot_prompt_text":"", "end_age":22},true)
	hud.present(scene)
	_expect(seal.visible and not pause.visible and hud.input_feedback_text()=="","empty road proceeds automatically")
	scene.battle_over = false
	hud.present(scene)
	_expect(not seal.visible and pause.visible and pause.symbol=="pause","the next leg restores its controls")
	_test_spire(hud, scene, cue)
	hud.free()
	Locale.shutdown()
	await process_frame
	await process_frame
	for reason in failures:
		printerr("- ", reason)
	print("PASS test_side_hud.gd" if failures.is_empty() else "FAIL test_side_hud.gd")
	quit(0 if failures.is_empty() else 1)


func _test_spire(hud, scene: Dictionary, cue: Label) -> void:
	var spool := {"charge":16, "cost":30, "beats":2, "loops":0, "breaks":0,
		"retained":false, "remaining":0, "window":165, "notice":"", "split":false, "silenced":false}
	scene.merge({"immortal":true,"weave":spool,"can_seal":false,"direct_release":false,
		"damage":"0","boss_maximum":"3 ↑↑ 3","spire_clock":"0:30"},true)
	hud.present(scene)
	var health := hud.find_child("HeroHealthBar",true,false) as ProgressBar
	var step := hud.find_child("CastStep",true,false) as Label
	var peak := hud.find_child("RunningPeak",true,false) as Control
	_expect(health.value==16 and health.max_value==30 and not cue.visible,"charge replaces life below Immortal")
	var indicator := hud.find_child("ReturnWindow",true,false) as Label
	spool.ward = 116
	hud.present(scene)
	_expect(indicator.text=="Ward held","a quick cast cannot erase a ward response")
	spool.ward = 90
	hud.present(scene)
	_expect(indicator.text=="","ward message clears on cooldown")
	_expect(step.is_visible_in_tree() and "Space" in step.text,"charge hint")
	scene.merge({"target_direction":1,"attack_target_in_range":false,"attack_held":true},true)
	hud.present(scene)
	_expect(step.text=="Close the gap  →  D","out of bow range overrides held fire")
	scene.target_direction = -1
	hud.present(scene)
	_expect(step.text=="A  ←  Close the gap","reverse course after crossing the guardian")
	scene.attack_target_in_range = true
	scene.attack_held = false
	spool.charge = 31
	hud.present(scene)
	_expect("Space" in step.text and "2/3" in step.text and "31/30" not in step.text,
		"show missing beats once the charge bar is full")
	scene.selected_mode = "Auto"
	hud.present(scene)
	_expect(step.text=="Beats  2/3","Auto reports the gap without a manual key")
	scene.selected_mode = "Manual"
	spool.beats = 3
	scene.can_seal = true
	hud.present(scene)
	_expect(step.text.begins_with("Q") and health.value==30,"three beats open the seal")
	spool.charge = 0
	spool.remaining = 137
	scene.sealed = true
	scene.can_seal = false
	hud.present(scene)
	_expect(step.text.begins_with("E") and health.value==30,"sealed charge retained through Dash")
	scene.merge({"arrow_run":{"hits":7859559993,"peak":595762770},"spire_clock":"2:23"},true)
	spool.loops = 41
	spool.merge({"crown":true, "breaks":2, "streak":0},true)
	hud.present(scene)
	_expect(indicator.text=="Chain  0   ·   Breaks  2","a break removes the previous streak")
	spool.streak = 3
	spool.retained = true
	hud.present(scene)
	_expect(indicator.text=="Chain  3   ·   Breaks  2","live chain counts only uninterrupted returns")
	spool.path = "Turning path"
	hud.set_summary_visible(true)
	hud.present(scene)
	var report = hud.find_child("LiveReport",true,false)
	_expect(report.get_node("Reading6").text=="7,859,559,993" and report.get_node("Reading6").tooltip_text=="7859559993","large counts are grouped and exact")
	_expect(report.get_node("Field3").text=="Total returns" and report.get_node("Reading3").text=="41","show the sequence instead of kills")
	report.flip()
	_expect(report.get_node("Reading1").text=="Turning path" and report.get_node("Reading2").text=="4.6 s","see the actual path and time remaining")
	hud.set_summary_visible(false)
	scene.merge({"damage":"3 ↑↑ 3","battle_over":true,"battle_victory":true,"end_age":18},true)
	hud.present(scene)
	_expect(hud.find_child("BossFrame",true,false).modulate.a==0.0,"victory retires the clock")
	_expect(peak.is_visible_in_tree() and peak.position.y>80 and not step.visible,"final expression takes the stage")
	hud.set_summary_visible(true)
	hud.present(scene)
	_expect(not peak.is_visible_in_tree(),"open summary has priority over final expression")
	scene.merge({"damage":"g64","boss_maximum":"g64","summit_time":58.033,"end_age":31},true)
	hud.present(scene)
	var nameplate := hud.find_child("Graham",true,false) as Label
	_expect(peak.is_visible_in_tree() and nameplate.text=="Graham’s number" and nameplate.visible,"the summit shows the exact peak over the closed ledger")
	scene.damage = "F^64(27) / 2"
	hud.present(scene)
	_expect(nameplate.text=="Beyond Graham’s number" and peak.term=="F^64(27) / 2","preserve a larger split strike")
	hud.set_summary_visible(false)
	scene.erase("summit_time")
	scene.erase("weave")
	scene.erase("spire_clock")
	scene.immortal = false
	hud.present(scene)
	_expect(not peak.is_visible_in_tree() and health.max_value==100,"ordinary road restores the life display")
	var colossus := scene.duplicate(true)
	colossus.merge({"battle_over":false,"has_boss":true,"awakened":true,"g":93,
		"objective_label":"Defeat Colossus","arrow_run":{"hits":1,"generation":0}},true)
	hud.set_summary_visible(true)
	hud.present(colossus)
	_expect(report.get_node("Reading8").text=="G0" and report.get_node("Reading11").text=="G93",
		"live peak and full-range forecast must use Training's G0 origin")
	report.flip()
	_expect(report.get_node("Reading0").text=="Defeat Colossus" and report.get_node("Reading2").text=="Phase 2",
		"the Colossus report should identify the active phase")
	hud.set_summary_visible(false)
	var proof := scene.duplicate(true)
	proof.merge({"battle_over":false,"proof_marks":3,"proof_missed":true,"proof_interval":2},true)
	hud.set_summary_visible(true)
	hud.present(proof)
	report.flip()
	_expect(report.get_node("Reading0").text=="Earned" and report.get_node("Reading1").text=="Missed" and
		report.get_node("Reading2").text=="Pending","three proof intervals shown independently")
	hud.set_summary_visible(false)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _offer_checks(hud: Control, scene: Dictionary) -> void:
	var clasp = hud.find_child("ShrineOffer",true,false)
	var text := hud.find_child("InputFeedbackLabel",true,false) as Label
	for pair in [[false,3.5],[true,3.5],[true,0.0],[false,0.0]]:
		for lang in ["en","zh_CN","en"]:
			Locale.select(lang)
			var info := {"treasure":pair[0],"health":pair[1]}
			var prompt := Locale.text("Walk past")
			hud.present(scene.merged({"loot_prompt_text":prompt,"shrine_offer":info},true))
			_expect(clasp.visible and clasp.span<=clasp.size.x and not text.visible,"one visible shrine prompt")
			_expect(clasp.accessibility_description==prompt,"accessible shrine line")
			var parts: Array = clasp.segments
			var keys := parts.map(func(p):return p.sign)
			var words := parts.map(func(p):return p.name)
			_expect(keys.has("key")==((not pair[0]) and pair[1]>0.0),"F belongs only to a choice")
			_expect(keys.has("heart")==bool(pair[1]>0.0) and keys.has("ember"),"only applicable gifts appear")
			_expect(words.has(prompt) and words.has(Locale.text("Damage +40%")),"live translation of the same offer")
			if pair[1]>0.0:
				_expect(words.has(Locale.text("+%s HP")%"3.5"),"fractional recovery is preserved")
	hud.present(scene.merged({"loot_prompt_text":"F  ·  Gear","loot_prompt_state":"near"},true))
	_expect(not clasp.visible and text.visible,"nearby gear still has priority")
	hud.present(scene)


func _ground_checks(hud: Control, scene: Dictionary) -> void:
	var panel = hud.find_child("GroundTerms",true,false)
	var loot := preload("res://src/game/combat_room_loot.gd").new()
	var receipt := loot.arm_caches({"room_id":"gear","drop_tags":["equipment_general"]},311,3)
	if not receipt.ok:
		_expect(false,"gear fixture")
		return
	var drop := {"item":{"base_item_id":"turnfeather_gloves","affixes":[
		{"family_id":"piercing_continuation","tier":4},{"family_id":"projectile_lifetime","tier":4},
		{"family_id":"maximum_health","tier":4}]}}
	var reading := loot.inspect_drop(drop)
	for lang in ["zh_CN","en"]:
		Locale.select(lang)
		var title := "F  ·  "+Locale.text(loot.item_name(drop))
		var view := scene.merged({"loot_prompt_state":"near","loot_prompt_text":title,"ground_terms":reading},true)
		hud.present(view)
		_expect(panel.visible and panel.accessibility_name==title,"inspection identifies the same item")
		_expect(panel.stats.size()==3 and panel.stat_width<=panel.size.x and panel.words.size()==3,
			"prefix, suffix and third bonus inside the road")
		_expect(panel.words[0].color==panel.stats[0].color and panel.words[2].color==panel.stats[1].color,
			"item words match their actual effects")
		_expect(panel.accessibility_description.contains("+45%"),"normal Max Health value")
		var converted := loot.inspect_drop(drop,true)
		hud.present(view.merged({"immortal":true,"ground_terms":converted},true))
		_expect(panel.stats[2].text==Locale.text("Damage")+"  +36%" and reading.modifiers[2].parameter=="max_health",
			"Everlife shows the fallback Damage roll and leaves the source alone")
		var wide := drop.duplicate(true)
		wide.item.affixes[2] = {"family_id":"critical_chance","tier":4}
		var whole := loot.inspect_drop(wide)
		hud.present(view.merged({"ground_terms":whole},true))
		_expect(panel.visible and panel.stats.size()==3 and panel.stat_width<=panel.size.x
			and panel.accessibility_description.contains("+25"),"the two longest chance rolls must fit with duration")
		hud.present(view.merged({"input_feedback":"Move east"},true))
		_expect(not panel.visible,"higher priority feedback")
	hud.present(scene)
	_expect(not panel.visible,"one item cannot leave a stale inspection")
