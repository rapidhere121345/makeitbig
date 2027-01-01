extends "res://tests/test_side_arrow_trace.gd"
## The talent emblems describe behaviour in the playable side-view route.
const Authority := preload("res://src/game/application_state.gd")
const Progression := preload("res://src/systems/character_progression.gd")
const ProgressionView := preload("res://src/presentation/character_screen.gd")
var choices := {}
var first_points := {}
const Report := preload("res://src/presentation/arena_hud/live_report.gd")


func _initialize() -> void:
	var errors := registry.load_all()
	Assert.expect(errors.is_empty(), "gear registry: %s" % str(errors), failures)
	if errors.is_empty():
		for learned in [false,true]:
			for key in ["dash","dodge"]:
				for drawn in [true,false]:
					_windrunner(key,learned,drawn)
			_pursuit(learned,false)
			_pursuit(learned,true)
		_quickdraw(false)
		_quickdraw(true)
		_windrunner_dead()
		_forecasts()
	call_deferred("_insight")


func _ranger() -> Battle:
	var sim := Battle.new()
	_start(sim,_setup(0.5))
	sim.stats.d = 400.0
	sim.skills = ["hunter_mark","piercing_arrow","dash"]
	sim.foes[0].x = sim.x+300.0
	return sim


func _quickdraw(cancel: bool) -> void:
	var sim := _ranger()
	sim.talents.three_skill_rhythm_windup_ticks = 4
	sim.step({"attack":true})
	Assert.expect(sim.rhythm==1 and sim.quickdraw_age()==-1,"first draw requests Mark",failures)
	sim.step({"mark":true})
	Assert.expect(sim.rhythm==2,"successful Mark requests Dash",failures)
	sim.step({"dash":true,"move":1.0})
	Assert.expect(sim.rhythm==3,"Dash arms Quickdraw",failures)
	for i in 15:
		if sim.motion_left==0 and sim.counters.attack==0:
			break
		sim.step({})
	sim.step({"attack":true})
	Assert.expect(sim.quickdraw_age()==0 and sim.release_tick-sim.tick==4,"accepted Quickdraw opens the crest",failures)
	sim.step({"dodge":cancel})
	for i in 3:
		sim.step({})
	Assert.expect(sim.quickdraw_age()==(-1 if cancel else 4),"only a completed draw keeps its flash",failures)


func _windrunner(key: String, learned: bool, drawn: bool) -> void:
	var sim := _ranger()
	sim.talents.mobility_preserves_mark_and_lineage = learned
	sim.step({"mark":true,"attack":drawn})
	var expiry := sim.mark_end
	var focus := sim.marked
	var action := {"move":1.0,"attack":not drawn}
	action[key] = true
	sim.step(action)
	while sim.motion_left>0:
		sim.step({})
	Assert.expect(sim.shots==0 and sim.marked==focus and sim.mark_end==expiry,
			"movement never fires early or extends a mark", failures)
	var launch_position := sim.x
	var release_position := -1.0
	for i in 8:
		sim.step({})
		if sim.last_shot_tick==sim.tick and not sim.arrows.is_empty():
			release_position = sim.arrows.front().origin
	Assert.expect(sim.shots==int(learned), "drawn=%s learned=%s %s" % [drawn,learned,key], failures)
	if learned:
		Assert.expect(release_position==launch_position,
			"release from the Ranger's final position",failures)
	else:
		Assert.expect(sim.counters.attack==0,"normal interruption refunds the draw",failures)


func _windrunner_dead() -> void:
	var sim := _ranger()
	sim.talents.mobility_preserves_mark_and_lineage = true
	sim.step({"attack":true})
	sim.step({"dodge":true})
	sim.foes.clear()
	sim._spawn("melee_pursuer",sim.x+75,false)
	for i in 8:
		sim.step({})
	Assert.expect(sim.shots==0 and sim.draw_id==0,"never substitute a new foe for a locked draw",failures)


func _pursuit(learned: bool, lost_range: bool) -> void:
	var sim := _ranger()
	var prey: Dictionary = sim.foes[0]
	if learned:
		sim.talents.lost_mark_candidate_ticks = 15
	sim.step({"mark":true})
	if lost_range:
		prey.x = sim.x+720
	else:
		sim.mark_end = sim.tick+1
	sim._spawn("melee_pursuer",sim.x+50,false)
	var close: Dictionary = sim.foes[1]
	close.next = 1000
	close.frozen_until = 1000
	sim.step({})
	if lost_range and not learned:
		Assert.expect(sim.marked==prey.id and not sim.pursuit_id, "default mark rules",failures)
		return
	Assert.expect(sim.marked==0 and sim.target().id==close.id,"lost mark grants no bonus or general priority",failures)
	if lost_range:
		Assert.expect(sim.shot_target().id==close.id,"never hit an out-of-range target",failures)
	prey.x = sim.x+250
	sim.aim_id = close.id
	Assert.expect(sim.shot_target().id==close.id,"manual aim wins",failures)
	sim.aim_id = 0
	for i in 13:
		sim.step({})
	sim.step({"attack":true})
	Assert.expect(sim.draw_id==(prey.id if learned else close.id),"last legal pursuit tick",failures)
	sim.step({})
	Assert.expect(sim.shot_target().id==close.id and sim.pursuit_id==0,"pursuit lasts exactly fifteen ticks",failures)


func _insight() -> void:
	if not choices.is_empty():
		await _talent_guidance()
		await _compare_stances()
	var panel := PanelContainer.new()
	root.add_child(panel)
	var report := Report.new()
	report.mount(panel)
	report.present({"growth_snapshot_details":false})
	report.flip()
	report.flip()
	Assert.expect(report.page==0,"base report still has two pages",failures)
	report.present({"growth_snapshot_details":true,"lifetime":3.1,"g":12,"growth_generation_time":0.25})
	report.handle_key(KEY_PAGEUP)
	report.handle_key(KEY_END)
	report.handle_key(KEY_MINUS)
	Assert.expect(report.page==2 and report.get_node("GenerationRuler").value==11 and
		report.get_node("Reading9").text=="0.350 s","inspect the lifetime of a complete generation", failures)
	report.flip()
	Assert.expect(not report.get_node("GenerationRuler").visible and report.page==0,
		"restore normal report", failures)
	panel.free()
	for failure in failures:
		printerr("- ",failure)
	print("PASS test_side_talents.gd" if failures.is_empty() else "FAIL test_side_talents.gd")
	quit(0 if failures.is_empty() else 1)


func _forecasts() -> void:
	var state := Authority.new()
	state.start_new_profile("ranger")
	state.complete_tutorial()
	var payload: Dictionary = state.persistent_payload("base")
	payload.profile.character.experience = Progression.threshold(20)
	Assert.expect(state.restore_persistent_payload(payload).ok,"XP fixture",failures)
	first_points = state.growth_snapshot(true)
	var route := ["steady_string","long_breath","keen_eye","close_turn","light_step",
		"recovery_pose","continuation_calibration","defocused_tracking","wind_walker","near_far_hunting"]
	for short: String in route:
		var id := "ranger_"+short
		var original: Dictionary = state.profile
		var inspection := state.growth_snapshot(true)
		var readings: Dictionary = inspection.talent_readings
		Assert.expect(id in inspection.talent_forecasts and state.profile==original,"inspect "+id,failures)
		if id not in inspection.talent_forecasts:
			return
		Assert.expect("ranger_wind_slice_stance" not in inspection.talent_forecasts,"sealed stance",failures)
		var learned := state.change_talent("allocate",id)
		Assert.expect(learned.ok,"allocate "+id,failures)
		var after := state.growth_snapshot(true)
		Assert.expect(inspection.talent_forecasts[id]==after.talent_readings,"commit matches "+id,failures)
		Assert.expect(after.talent_forecasts[id]==readings,"refund restores "+id,failures)
		Assert.expect(after.talent_readings.generations==state.resolved_build_snapshot().generation_count,
				"generation model uses worn gear", failures)
		Assert.expect(after.talent_readings.total_events==state.resolved_build_snapshot().total_events,
				"shot forecast must match the equipped build",failures)
		if short=="close_turn":
			Assert.expect("ranger_keen_eye" not in after.talent_forecasts,"tier gate protects investment",failures)
	for stance in ["far","near","mid"]:
		var snapshot := state.growth_snapshot(true)
		Assert.expect(snapshot.keystones==2 and "ranger_critical_hunter" not in snapshot.talent_forecasts,
				"two keystones",failures)
		var values: Dictionary = snapshot.stance_readings[stance]
		Assert.expect(state.change_talent("stance",stance).ok,"activate "+stance,failures)
		Assert.expect(values==state.growth_snapshot(true).talent_readings,"preview "+stance,failures)
	choices = state.growth_snapshot(true)


func _talent_guidance() -> void:
	var screen := ProgressionView.new()
	screen.expedition_mode = true
	root.add_child(screen)
	screen.present(first_points)
	var gate := screen.find_child("TalentTierGate_2",true,false) as Label
	Assert.expect(gate.text=="0 / 3 pts","show progress before spending a point",failures)
	(screen.find_child("TalentNode_ranger_light_step",true,false) as Button).pressed.emit()
	await process_frame
	var title := screen.find_child("TalentForecastHeading",true,false) as Label
	Assert.expect(title.text.contains("Dash (Main 02)"),"flag a skill the Ranger has not learned",failures)
	(screen.find_child("TalentNode_ranger_close_turn",true,false) as Button).pressed.emit()
	await process_frame
	title = screen.find_child("TalentForecastHeading",true,false) as Label
	Assert.expect(title.text=="On your Ranger" and not screen.find_child("TalentForecast",true,false).find_child("Projected",true,false),
		"an unavailable point shows just the current readings",failures)
	screen.present(choices)
	(screen.find_child("TalentNode_ranger_continuation_calibration",true,false) as Button).pressed.emit()
	await process_frame
	title = screen.find_child("TalentForecastHeading",true,false) as Label
	Assert.expect(gate.text=="3 / 3 pts" and title.text=="No damage bonus with this gear."
			and screen.find_child("Estimate_p",true,false)!=null,
		"below overflow show the real chance and no bonus: %s / %s"%[gate.text,title.text],failures)
	var refund := screen.find_child("RefundTalentButton",true,false) as Button
	Assert.expect(refund.disabled and (screen.find_child("SelectedTalentState",true,false) as Label).text.contains("Refund a later")
		and not screen.find_child("TalentForecast",true,false).find_child("Projected",true,false),
		"later investments protect the point and suppress an impossible refund",failures)
	screen.free()


func _compare_stances() -> void:
	var screen := ProgressionView.new()
	var before := choices.duplicate(true)
	screen.expedition_mode = true
	root.add_child(screen)
	screen.present(choices)
	var node := screen.find_child("TalentNode_ranger_near_far_hunting",true,false) as Button
	node.pressed.emit()
	await process_frame
	var comparison := screen.find_child("StanceComparison",true,false) as GridContainer
	var forecast := screen.find_child("TalentForecast",true,false) as Control
	Assert.expect(comparison.visible and comparison.get_child_count()==16 and not forecast.visible,
		"show three stance options together",failures)
	if comparison.get_child_count()==16:
		Assert.expect(comparison.get_child(8).text.contains("✓") and comparison.get_child(8).text.contains("Mid"),
			"active stance",failures)
	var refund := screen.find_child("RefundTalentButton",true,false) as Button
	refund.grab_focus()
	await process_frame
	Assert.expect(not comparison.visible and forecast.visible,"refund forecast only on request",failures)
	var far := screen.find_child("Stance_far",true,false) as Button
	far.grab_focus()
	await process_frame
	Assert.expect(comparison.visible and not forecast.visible and choices==before and far.tooltip_text.is_empty(),
		"looking at a different stance should leave the build and comparison intact",failures)
	screen.free()
