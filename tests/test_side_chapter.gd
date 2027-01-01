extends SceneTree
## The shipped entry scene, real contracts, room commits, loot and ending.
## No geometry replay overrides or debug progression shortcuts.
const Locale := preload("res://src/localization/game_locale.gd")
const Root := preload("res://src/game/game_root.tscn")
const Room := preload("res://src/game/side_room.gd")
const Town := preload("res://src/presentation/side_town.gd")
const Hit := preload("res://src/presentation/result/last_hit.gd")
const Chapter := ["mainline_01_first_hunt","mainline_02_priority_under_pressure",
	"mainline_03_first_elite","mainline_04_hazard_and_forge","mainline_05_growth_gate",
	"threshold_colossus","auto_certification"]
const STONECHANNEL_HUNTS := {
	"stonechannel_ironfall": {"mode": "Manual", "seed": 311, "family": "maximum_health"},
	"stonechannel_prism": {"mode": "Auto", "seed": 52969, "family": "piercing_continuation"},
}
const STONECHANNEL_RANKS := 3
var game
var failures: Array[String] = []
var frames := {}
var captures := false
var picked := false
var chapter_caches := 0
var phase_two := false
var saved_dir := "user://side-chapter-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	call_deferred("_run")

func _expect(check: bool, reason: String) -> bool:
	if not check:
		failures.append(reason)
	return check

func _boot() -> void:
	game = Root.instantiate()
	game.save_directory_path = saved_dir
	game.playtest_logging_enabled = false
	var args := PackedStringArray(["--game-flow-smoke"])
	if not captures:
		args.append("--presentation-off")
	game.initialize(args)
	root.add_child(game)

func _run() -> void:
	captures = "--side-shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	root.size = Vector2i(1280,720)
	_boot()
	await _play()
	if captures:
		await create_timer(1.2).timeout
	game.free()
	if captures:
		await process_frame
		await process_frame
	for reason in failures:
		printerr("- ",reason)
	print("PASS test_side_chapter.gd" if failures.is_empty() else "FAIL test_side_chapter.gd")
	quit(0 if failures.is_empty() else 1)

func _shot(label: String) -> void:
	if not captures or frames.has(label):
		return
	frames[label] = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://build/current/side-review/"+label+".png"
	_expect(root.get_texture().get_image().save_png(path)==OK,"save "+label)

func _play() -> void:
	game.start_new_game("ranger")
	if not _expect(game.current_screen is Room,"opening drill uses the shipped lane"):
		return
	var drill = game.current_screen
	drill.set_process(false)
	await _shot("drill")
	if captures:
		Locale.select("zh_CN")
		await _shot("drill-zh")
		Locale.select("en")
	_check_techniques(drill.battle.config)
	_check_gathering(drill.battle.config)
	_check_battle(drill.battle.config)
	# Feed the real input map and let the room consume each fixed step.
	for i in 45:
		if i == 0:
			_key(KEY_D, true)
		if i == 10:
			_key(KEY_D, false)
		if i == 11:
			_key(KEY_SHIFT, true)
		if i == 12:
			_key(KEY_SHIFT, false)
		if i == 16:
			_key(KEY_SPACE, true)
		drill._process(1.0/30)
	_key(KEY_SPACE, false)
	var series := drill.guide.find_child("HitsFromOneShot",true,false) as Label
	_expect(series and series.visible and "2 hits" in series.text, "first shot returned once on this seed")
	var chance := drill.guide.find_child("ChainChance",true,false) as Label
	_expect(chance and "31%" in chance.text, "show the equipped Chain Chance on the first return")
	drill.hud.set_summary_visible(true)
	_expect(series and not series.visible, "the report must not obscure an active lesson")
	drill.hud.set_summary_visible(false)
	for i in 57:
		drill.step_tick({"attack":true},false)
	_expect(drill.battle.hits>=5 and drill.battle.defeated==0 and drill.battle.foes.size()==1 and
			drill.battle.outcome=="" and drill.battle.drops.is_empty() and drill.battle.attacks.is_empty(),
			"repeat practice never kills, rewards or attacks")
	if not _expect(drill.goal.visible,"walk, dodge and projectile contact unlock town"):
		return
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	if not _expect(game.current_screen is Town,"drill reaches Hearthside"):
		return
	await _shot("street")
	if captures:
		Locale.select("zh_CN")
		await _shot("street-zh")
		Locale.select("en")
	game.current_screen.set_hero_position(Vector2(1580,535))
	await _shot("shops")
	game.open_facility("training")
	game.leave_facility()
	_expect(absf(game.current_screen.get_hero_position().x-1580)<1,"return to same spot on street")
	for id in Chapter:
		if id=="threshold_colossus":
			game.open_facility("loadout")
			game.request_facility_action("loadout","select_ranger_build",{"preset_id":"exponential"})
			game.leave_facility()
			game.open_facility("training")
			game.request_facility_action("training","run_training_trial")
			game.leave_facility()
		game.open_contract()
		if id == "auto_certification" and not _check_stonechannel_lock():
			return
		var result: Dictionary = game.launch_contract({"contract_id":id,"mode":"Auto" if id=="auto_certification" else "Manual","seed":311})
		if not _expect(result.ok and game.current_route=="arena", "launch %s %s" % [id,result.get("error","")]):
			return
		var room = game.current_screen.get("_current_runtime")
		if not _expect(room is Room,"side expedition for "+id):
			return
		var guide: Dictionary = game.current_screen.help_context()
		_expect(guide==room.help_context() and guide.auto==room.battle.auto and guide.level==room.battle.ranger_level,
			"contract pause reports the active room and learned skills")
		room.set_process(false)
		var sim = room.battle
		var confirmations: Array[int] = []
		room.gear_secured.connect(func(n: int): confirmations.append(n))
		var previous_index := 0
		var previous_x: float = sim.x
		var previous_tick := 0
		var caches := {}
		var statue := INF
		var rose := false
		var lessons := {}
		var warnings := {}
		for i in 30000:
			if sim.boss_room and not rose:
				if sim.expedition.traveling:
					if not is_finite(statue):
						statue = sim.expedition.next_x + sim.expedition.guardian_offset
						_expect(sim.expedition.guardian_offset>0.0,"the gate sentry is visible on approach")
				elif not sim.foes.is_empty():
					_expect(absf(sim.foes[0].x-statue)<32.0, "the Colossus rises at its statue")
					rose = true
			if sim.boss_room and not sim.foes.is_empty() and sim.foes[0].phase==2 and sim.attacks.any(func(a): return a.source>0):
				phase_two = true
			if captures and i==48:
				await _shot("auto" if sim.auto else sim.room.layout_id)
			if captures and sim.boss_room and phase_two and not sim.attacks.is_empty():
				await _shot("awakened")
			if captures and not sim.drops.is_empty():
				await _shot("pickup")
			var cue := ""
			if sim.boss_room and not sim.foes.is_empty():
				var guardian: Dictionary = sim.foes[0]
				if guardian.until==sim.tick+2 and not warnings.has(guardian.action):
					cue = guardian.action
			room.step_tick({} if sim.auto else _manual(sim), not cue.is_empty() or (captures and i % 6 == 0))
			if not cue.is_empty() and not room.finished and not sim.foes.is_empty():
				var moves := {"lane":"Five Pillars","sweep":"Wide Sweep","slam":"Ground Slam"}
				var text := Room.colossus_cue(sim.foes[0],sim.tick)
				_expect(text==moves.get(cue,"?")+"  ·  0.1 s",
					"final dodge window names the strike and stays above zero for "+cue)
				if room.hud!=null:
					var state := room.hud.find_child("BossStateLabel",true,false) as Label
					_expect(state.visible and state.text==text,"HUD shows live "+cue+" warning")
				warnings[cue] = true
			if id == Chapter[0] and sim.expedition.cleared < 4:
				for unit in sim.foes:
					if unit.kind != "melee_pursuer":
						lessons[unit.kind] = true
			for drop in sim.drops:
				if String(drop.slot_id).begins_with("cache_"):
					caches["%d/%s" % [sim.config.room_index, drop.loot_entity_id]] = true
			if sim.config.room_index != previous_index:
				_expect(not room.finished and game.current_screen.get("_current_runtime") == room, "scene changed in transit")
				_expect(absf(sim.x - previous_x) < 32.0 and sim.tick == previous_tick + 1, "journey reset at checkpoint")
				previous_index = sim.config.room_index
				room.set_process(false)
			previous_x = sim.x
			previous_tick = sim.tick
			if room.finished:
				break
		if id == Chapter[0]:
			_expect(lessons.has_all(["charging_raider","fan_ranged"]), "first hunt introduces both threats by pack four")
		if id=="threshold_colossus":
			_expect(rose,"witness the end of the gate watch")
		chapter_caches += caches.size()
		print("SIDE ",sim.room.room_id," ",sim.outcome," ticks=",sim.tick," hp=",sim.hp," shots=",sim.shots," hits=",sim.hits," caches=",caches.size(),
			" drops=",game.application_state.last_result.get("rewards",{}).get("equipment_drop_count",0) if room.finished else 0)
		if not _expect(room.finished and sim.outcome=="victory","room stalled or lost "+sim.room.room_id):
			return
		_expect(sim.tick >= (2700 if sim.ranger_level >= 3 else 3300) and sim.tick <= 5400, "scripted expedition outside about 2-3 minutes (90 s floor with techniques): "+id)
		_expect(sim.expedition.cleared == sim.expedition.total and sim.x > 6000, "journey ended short")
		if sim.loot.enabled() and not sim.loot.settlement_snapshot().get("items",[]).is_empty():
			picked = true
		if not _expect(game.current_route=="result","settled "+id):
			return
		var settled: Dictionary = game.application_state.last_result
		_expect(confirmations.reduce(func(total,n):return total+n,0)==settled.get("road_pickups",[]).size(),
			"only committed gear gets a bag confirmation "+id)
		if id=="threshold_colossus":
			var review := game.current_screen.find_child("ContractAgainButton",true,false) as Button
			_expect(review and review.text=="Review Auto Trial" and game.application_state.profile.proxy_build.cores.size()==4,
				"four installed starter cores lead straight to the trial")
		if id in [Chapter[3],Chapter[4]]:
			_expect(settled.room_results.any(func(leg):return leg.rewards.get("bonus_earned",false)),
				"the marked pack has its own speed goal "+id)
		var trace: Dictionary = settled.get("arrow_run", {})
		var live: Dictionary = room.live_arrow_record()
		for key in Room.Battle.EMPTY_ARROW_TRACE:
			_expect(live.get(key,-1)==trace.get(key,-2),"Tab differs from settlement for "+key+" in "+id)
		if id==Chapter[0] or id==Chapter[6]:
			var best: Dictionary = settled.room_results.back().get("best_shot",{})
			var row := game.current_screen.find_child("BestShotLine",true,false) as Label
			_expect(best.get("hits",0)>1 and best.hits<=trace.hits and row!=null and row.visible,
				"the best shot did not reach the report from "+id)
		var arrow_shots := 0
		for leg: Dictionary in settled.get("room_results", []):
			arrow_shots += int(leg.get("arrow_trace", {}).get("shots", 0))
		_expect(arrow_shots > 0 and arrow_shots <= sim.shots and trace.get("shots", -1) == arrow_shots and trace.get("hits", 0) > 0, "all legs counted "+id)
		if id=="threshold_colossus":
			_expect(warnings.size()==3,"all three Colossus warnings appeared in play")
		_expect(settled.get("arrow_record", 0) >= trace.get("peak", 1), "record missing "+id)
		print("ARROWS ", id, " ", trace)
		await _shot("rewards")
		if id==Chapter[0] and not await _review_from_sheet():
			return
		if id=="auto_certification":
			var after: Label = game.current_screen.find_child("NextStepLabel",true,false)
			_expect(after.visible and after.text.contains("Auto Patrol"),"show the Act II patrol shortcut at the end of Act I")
			game.open_ending()
			_expect(game.current_route=="ending","Auto certification reaches ending")
			await _shot("ending")
		else:
			game.leave_result()
			if id in [Chapter[2], Chapter[4]]:
				if not await _compare_split_reward(id==Chapter[2]):
					return
	_expect(phase_two,"boss enters phase two")
	_expect(picked,"real pickup settled")
	_expect(chapter_caches > 0, "launched chapter sessions arm and open rare-pack caches")
	var best: int = game.application_state.last_result.get("arrow_record", 0)
	if not _save_and_reload("chapter completion"):
		return
	_expect(best > 0 and game.application_state.last_result.get("arrow_record", 0) == best, "arrow record after reload")
	await _shot("stonechannel-town")
	game.open_facility("immortality")
	_expect(not game.patrol.start("stonechannel_prism", 1, false), "no patrol before a first clear")
	_expect(not game.confirm_everlife(), "the altar needs four proofs")
	game.leave_facility()
	if (await _play_repeatable("side_targeted_equipment", "Manual", 311)).is_empty():
		return
	if (await _play_repeatable("side_affix_and_law_tallies", "Auto", 52969)).is_empty():
		return
	for id in STONECHANNEL_HUNTS:
		if not await _play_stonechannel_ranks(id):
			return
	if not _save_and_reload("Stonechannel completions"):
		return
	for id in STONECHANNEL_HUNTS:
		_expect(_repeatable_completions(id) == STONECHANNEL_RANKS,
			"all victories persist after reload for " + id)
	# A repeat stays at Rank III. An interrupted hunt grants no victory or gear.
	game.open_contract()
	var hunt_id := "stonechannel_ironfall"
	var gear_before: int = game.application_state.profile.inventory.equipment.size()
	var repeat: Dictionary = game.launch_contract({"contract_id": hunt_id, "mode": "Manual", "seed": 522})
	if not _expect(repeat.ok and game.current_route == "arena", "mastered hunt replay"):
		return
	var runtime = game.current_screen.get("_current_runtime")
	runtime.set_process(false)
	var battle = runtime.battle
	_expect(battle.hunt_rank == 3, "rank cap")
	var start_x: float = battle.x
	for tick in 35:
		runtime.step_tick({}, false)
	_expect(battle.hp < battle.maximum and battle.x < start_x, "unavoided iron strike pushes the Ranger back")
	game.current_screen.request_abandon()
	_expect(_repeatable_completions(hunt_id) == 3 and game.application_state.profile.inventory.equipment.size() == gear_before,
		"abandoning a hunt must not advance it or grant gear")
	if not _save_and_reload("before patrol"):
		return
	await _farther()


func _review_from_sheet() -> bool:
	var original: Dictionary = game.application_state.last_result.duplicate(true)
	var before: Dictionary = game.application_state.profile.duplicate(true)
	var receipt = game.current_screen
	var impact := receipt.find_child("RewardChanges",true,false) as Control
	var first: Dictionary = receipt.result.rewards.equipment_drops[0]
	var id: String = first.instance_id
	var calculated: Dictionary = game.application_state.preview_equip_item(id)
	if not _expect(impact.is_visible_in_tree() and receipt.reward_previews.has(id)
			and calculated.resolved_build==receipt.reward_previews[id].candidate
			and calculated.current_resolved==receipt.reward_previews[id].current,
			"First Hunt compares the actual drop with the current Ranger"):
		return false
	var reading := impact.accessibility_name
	var stale: Dictionary = receipt.result.duplicate(true)
	stale.rewards.equipment_drops[0].affixes = [{"family_id":"critical_chance","tier":4}]
	_expect(not game.route_snapshots.reward_previews(stale).has(id),"old affixes must not borrow today's preview")
	var detail := receipt.find_child("EquipmentDetailButton",true,false) as Button
	if not _expect(detail and detail.is_visible_in_tree(),"First Hunt item details"):
		return false
	detail.grab_focus()
	detail.pressed.emit()
	await process_frame
	var inspect := receipt.find_child("EquipmentDetailReview",true,false) as Button
	var close := receipt.find_child("EquipmentDetailClose",true,false) as Button
	if not _expect(close.has_focus() and inspect.is_visible_in_tree(),"close first with optional inspection"):
		return false
	_key(KEY_TAB,true)
	_key(KEY_TAB,false)
	await process_frame
	if not _expect(inspect.has_focus(),"Tab into the receipt shortcut"):
		return false
	_key(KEY_ENTER,true)
	_key(KEY_ENTER,false)
	await process_frame
	if not _expect(game.current_route=="loadout" and not game.current_screen.loadout_review_instance_id.is_empty(),"locate the settled drop"):
		return false
	_key(KEY_ESCAPE,true)
	_key(KEY_ESCAPE,false)
	for i in 3:
		await process_frame
	return _expect(game.current_route=="result" and game.application_state.last_result==original
		and game.current_screen.find_child("RewardChanges",true,false).accessibility_name==reading
		and game.application_state.profile==before,"reviewing a drop must preserve its receipt, preview and the bag")


## Start from the earned item in the bag. Preview and Back must leave the
## active gear, previous trials and one-time campaign rewards untouched.
func _compare_split_reward(gloves: bool) -> bool:
	var before: Dictionary = game.application_state.profile.duplicate(true)
	var slot := "gloves" if gloves else "ring_1"
	var effect := "breeding_split" if gloves else "pack_hunt_mark"
	game.open_facility("training")
	await process_frame
	var page = game.current_screen
	var link := page.find_child("CompareGloves" if gloves else "CompareRing",true,false) as Button
	if not _expect(link and link.is_visible_in_tree(),"missing link to "+slot):
		return false
	link.pressed.emit()
	await process_frame
	if not _expect(game.current_route=="loadout" and game.current_screen.focus_slot==slot,"range opened the wrong slot"):
		return false
	var owner := false
	for piece: Dictionary in before.inventory.equipment:
		if piece.get("rune_id" if gloves else "law_id","")==effect:
			owner = game.current_screen.loadout_backpack_selection==piece.instance_id
	var warning := game.current_screen.find_child("ArrowChange",true,false) as Label
	_expect(owner,"range selected a different item in the same slot")
	_expect(warning and warning.visible and warning.text.contains("Main 05" if gloves else "in your bag"),
		"first piece must explain how to activate the pair")
	game.current_screen.base_requested.emit()
	await process_frame
	_expect(game.current_route=="training" and before==game.application_state.profile,"return to unchanged trial and inventory")
	game.leave_facility()
	return failures.is_empty()


func _farther() -> void:
	game.open_facility("immortality")
	await _shot("farther")
	if captures:
		Locale.select("zh_CN")
		await _shot("farther-zh")
		Locale.select("en")
	_expect(not game.patrol.start("stonechannel_prism",0,true,"invalid"),"reject an unknown target")
	var baseline := {"total_events":{"layer":0,"magnitude":100.0}}
	var boundary := {"total_events":{"layer":0,"magnitude":110.0}}
	var slight := {"total_events":{"layer":0,"magnitude":109.9999}}
	_expect(game.Roads.raises_hits(baseline,boundary) and not game.Roads.raises_hits(baseline,slight)
		and not game.Roads.raises_hits(baseline,{}) and not game.Roads.raises_hits(boundary,baseline),
		"compare at ten percent before rounding")
	_expect(game.Roads.raises_hits({"total_events":{"layer":1,"magnitude":600.0}},
		{"total_events":{"layer":1,"magnitude":601.0}}),"compare beyond finite floats")
	_expect(_patrol_filter("maximum_health") and _patrol_filter("hits"),"mortal filters")
	_expect(game.Roads.is_find({"affixes":[{"family_id":"maximum_health","tier":3}]},"maximum_health"),
		"health filter checks the actual affix")
	var example := {"affixes":[{"family_id":"projectile_speed","tier":2},{"family_id":"carrier_power","tier":3}]}
	_expect(game.Roads.is_find(example,"carrier_power") and not game.Roads.is_find(example,"projectile_speed") and not game.Roads.is_find(example,"three"),"filter checks every affix and its tier")
	if not _expect(game.patrol.start("stonechannel_prism", 3, false), "start patrol"):
		return
	var same_hunt=game.patrol.room.battle
	var watched_tick: int = same_hunt.tick
	game.refresh_patrol(true)
	var feed = game.current_screen.find_child("LivePatrol",true,false)
	_expect(feed!=null and is_same(feed.battle,same_hunt) and same_hunt.tick==watched_tick,
		"the patrol window reads the same battle without stepping it")
	var shortcut = game.current_screen.find_child("PatrolLoadout",true,false)
	if not _expect(shortcut!=null,"work on a build during a hunt"):
		return
	shortcut.pressed.emit()
	_expect(game.current_route=="loadout" and game.patrol.active() and is_same(game.patrol.room.battle,same_hunt),
		"quick loadout never restarts the patrol")
	game.leave_facility()
	await _shot("patrol-town")
	game.open_facility("training")
	var initial: String = game.patrol.room.battle.build.build_fingerprint
	_expect(game.application_state.run_training_trial().ok, "training while proxy runs")
	_expect(game.application_state.select_ranger_build("critical").ok, "change loadout during patrol")
	var changed: String = game.application_state.resolved_build_snapshot().build_fingerprint
	_expect(changed != initial and game.patrol.room.battle.build.build_fingerprint == initial, "frozen build")
	for i in 2200:
		game.patrol.advance(0.25)
		if game.patrol.cleared == 1 and game.patrol.active():
			_expect(game.patrol.room.battle.build.build_fingerprint == changed, "next departure uses new build")
		if not game.patrol.active():
			break
	print("PATROL ", game.patrol.snapshot())
	_expect(game.patrol.snapshot().last_trace.get("hits",0) > 0, "patrol keeps the last completed hunt for comparison")
	_expect(game.current_route == "training" and game.patrol.cleared == 3 and game.patrol.items == 9 and not game.patrol.active(), "patrol settled three trips")
	_expect(_repeatable_completions("stonechannel_prism") == 6, "tracked three real clears")
	game.application_state.select_ranger_build("exponential")
	game.leave_facility()
	game.open_facility("immortality")
	_expect(game.patrol.start("stonechannel_ironfall",0,false), "continuous hunt starts")
	game.patrol.advance(0.25)
	_expect(not game.start_proof("iron",true), "no simultaneous foreground fight")
	game.patrol.stop()
	_expect(_repeatable_completions("stonechannel_ironfall") == 3, "stop earns no clear")
	if not _expect(game.start_proof("iron",false), "start manual proof"):
		return
	var attempt = game.current_screen
	attempt.set_process(false)
	for tick in 245:
		attempt.step_tick(_manual(attempt.battle),false)
	for tick in 1200:
		if attempt.finished:
			break
		attempt.step_tick({},false)
	_expect(attempt.battle.outcome == "defeat" and "iron1" in game.application_state.profile.immortality.proofs, "first interval banked after defeat")
	var strike := game.current_screen.find_child("TrialStrike",true,false) as Label
	_expect(strike!=null and strike.text.contains(Locale.text(Hit.move_name(attempt.battle.finishing_blow))),
		"show the last trial strike after a partial victory")
	if not _save_and_reload("partial proof"):
		return
	_expect("iron1" in game.application_state.profile.immortality.proofs and not game.patrol.active(), "partial record survived reboot without offline patrols")
	game.open_facility("immortality")
	if not _expect(game.patrol.start("stonechannel_prism",0,true), "hunt with a stop filter"):
		return
	game.refresh_patrol(true)
	await _shot("patrol-active")
	for i in 4500:
		game.patrol.advance(0.25)
		if not game.patrol.active():
			break
	_expect(not game.patrol.active() and game.patrol.reason == "Tier III+ Chain Chance found!" and game.application_state.last_result.rewards.equipment_drops.any(game.Roads.is_find), "real high-tier continuation stops repeat")
	if game.patrol.active():
		game.patrol.stop()
	var match_id: String = game.patrol.found_id
	var inspect = game.current_screen.find_child("InspectFind",true,false)
	if _expect(inspect != null and not match_id.is_empty(), "locate a matching reward"):
		var worn: Dictionary = game.application_state.profile.active_build.duplicate(true)
		inspect.pressed.emit()
		_expect(game.current_route == "loadout" and game.current_screen.loadout_review_instance_id == match_id, "review the same patrol drop")
		_expect(game.application_state.profile.active_build == worn, "inspect never equips")
		game.leave_facility()
		game.open_facility("immortality")
	var untouched: Dictionary = game.application_state.profile.active_build.duplicate(true)
	if _expect(game.patrol.start("stonechannel_prism",3,true,"growth"),"hunt for growth"):
		for i in 2200:
			game.patrol.advance(0.25)
			if not game.patrol.active():
				break
		print("GROWTH FIND ",game.patrol.growth_change)
		if _expect(not game.patrol.found_id.is_empty(),"real growth match"):
			var growth_reading = game.current_screen.find_child("PatrolEffect",true,false)
			_expect(growth_reading!=null and growth_reading.text.contains(game.patrol.growth_change),
				"receipt identifies the improvement found on that hunt")
			var preview: Dictionary = game.application_state.preview_equip_item(game.patrol.found_id)
			_expect(preview.ok and preview.resolved_build.R > preview.current_resolved.R,"higher R on equip")
			_expect(game.application_state.profile.active_build == untouched,"growth search leaves gear unchanged")
			await _shot("patrol-growth")
	if _expect(game.patrol.start("stonechannel_prism",0,true,"hits"),"patrol for more hits per shot"):
		# This search spans several returns. The loop has its own deadline
		# so a broken stop condition fails without hanging the suite.
		for step in 9000:
			if not game.patrol.active():
				break
			game.patrol.advance(.25)
		var receipt: Dictionary = game.patrol.snapshot()
		print("SHOT ESTIMATE ",receipt.cleared," hunts  ",receipt.growth_change)
		if _expect(not receipt.active and not receipt.found_id.is_empty(),"real expected-hit match"):
			var preview: Dictionary = game.application_state.preview_equip_item(receipt.found_id)
			_expect(preview.ok and receipt.find.before.total_events==preview.current_resolved.total_events
				and receipt.find.after.total_events==preview.resolved_build.total_events
				and preview.resolved_build.total_events_float >= preview.current_resolved.total_events_float*1.10,
				"patrol match is a real gain when equipped")
			_expect(game.current_screen.find_child("PatrolExpectedHits",true,false)!=null and
				game.application_state.profile.active_build==untouched,"patrol estimates never equip the find")
			receipt.find.clear()
			_expect(not game.patrol.snapshot().find.is_empty(),"isolated patrol receipt")
	_expect(game.application_state.everlife_preview().is_empty(),"altar sealed before the proofs")
	for site in ["hush","blight","prism","iron"]:
		if not _expect(game.start_proof(site, true), "start proof "+site):
			return
		var fight = game.current_screen
		fight.set_process(false)
		var maximum := float(fight.battle.foes[0].max)
		for tick in 8000:
			fight.step_tick({}, (captures and tick % 6 == 0) or fight.battle.tick==game.Roads.DURATION)
			if tick == 12:
				await _shot("proof-"+site)
			if fight.battle.tick==game.Roads.DURATION+1 and fight.battle.foes.is_empty() and fight.hud!=null:
				fight.hud.set_summary_visible(true)
				var report = fight.hud.find_child("LiveReport",true,false)
				var line = report.find_child("Reading2",true,false)
				var flags = fight.hud.find_child("ProofProgress",true,false)
				var bank = fight.hud.find_child("BossHpLabel",true,false)
				_expect(line.text==str(roundi(maximum)),site+" lost the damage total after death")
				_expect(flags.visible and bank.text=="4 / 4",site+" final mark missing at victory")
				fight.hud.set_summary_visible(false)
			if fight.finished:
				break
		var mode = game.current_screen.find_child("ProofMode",true,false)
		_expect(mode!=null and mode.get_node("TrialAuto").button_pressed and
			not mode.get_node("TrialManual").button_pressed,"return keeps Auto as the only selected trial mode")
		print("PROOF ", site, " ", fight.battle.outcome, " ",fight.battle.tick," ",fight.battle.hp," ",fight.battle.earned)
		if not _expect(fight.finished and game.Roads.complete(game.application_state.profile.immortality.proofs,site), "real proof "+site):
			return
	await _shot("all-proofs")
	var gear: Array = game.application_state.profile.inventory.equipment
	var predicted := gear.duplicate(true)
	var before_rite := gear.duplicate(true)
	var totals: Dictionary = game.Roads.retire_health(predicted)
	_expect(not totals.is_empty(), "health rolls present before confirmation")
	var altar: Dictionary = game.application_state.everlife_preview()
	if not _expect(not altar.is_empty() and altar.totals == totals,"altar previews actual family counts"):
		return
	_expect(game.application_state.profile.inventory.equipment==before_rite,"preview leaves all rolls untouched")
	var seen := {}
	for row in altar.changes:
		seen[row.family] = seen.get(row.family,0)+1
		_expect(row.previous.size()==row.replacement.size() and row.previous!=row.replacement,
			"altar keeps the actual name parts before and after the change")
	_expect(seen==totals and altar.current.R==game.application_state.resolved_build_snapshot().R,
		"itemized preview accounts for bag and worn gear")
	game.current_screen.find_child("ReviewEverlife", true, false).pressed.emit()
	await _shot("altar")
	for language in ["zh_CN","en"]:
		Locale.select(language)
		for frame in 4:
			await process_frame
		var button := game.current_screen.find_child("ConfirmEverlife",true,false) as Button
		var stage := game.current_screen as Control
		_expect(button!=null and stage.get_global_rect().encloses(button.get_global_rect()),
			"changing language keeps the permanent choice on the stage in "+language)
		if language=="zh_CN":
			await _shot("altar-zh")
	game.current_screen.find_child("ConfirmEverlife", true, false).pressed.emit()
	if not _expect(game.application_state.profile.immortality.unlocked and not game.confirm_everlife(), "one permanent choice"):
		return
	_expect(game.application_state.profile.inventory.equipment == predicted, "same slot and tier after conversion")
	_expect(altar.after.R==game.application_state.resolved_build_snapshot().R and
		game.application_state.everlife_preview().is_empty(),"permanent conversion matches forecast and closes altar")
	await _shot("everlife")
	await _shot("spire-entry")
	if not _save_and_reload("permanent choice"):
		return
	game.open_facility("immortality")
	_expect(not _patrol_filter("maximum_health") and _patrol_filter("hits") and
		not game.patrol.start("stonechannel_ironfall",0,true,"maximum_health"),
		"retired health rolls cannot leave a patrol searching forever")
	if not _expect(game.start_proof("iron",false), "immortal proof replay"):
		return
	var replay = game.current_screen
	replay.set_process(false)
	for i in 900:
		replay.step_tick({}, captures and i % 6 == 0)
		if i == 160:
			await _shot("immortal")
	_expect(replay.battle.immortal and replay.battle.hp == replay.battle.maximum and replay.battle.last_damage > 600 and replay.battle.x != 410, "immune to death but still displaced")
	replay.request_abandon()
	_expect(game.patrol.start("stonechannel_ironfall", 1, false), "immortal patrol")
	for i in 1000:
		game.patrol.advance(0.25)
		if not game.patrol.active():
			break
	_expect(game.patrol.items == 3 and game.Roads.retire_health(game.application_state.profile.inventory.equipment).is_empty(), "new health drops retired")
	await _spire()


func _patrol_filter(key: String) -> bool:
	var menu := game.current_screen.find_child("PatrolTarget",true,false) as OptionButton
	if menu != null:
		for i in menu.item_count:
			if menu.get_item_metadata(i) == key:
				return true
	return false


func _check_stonechannel_lock() -> bool:
	var progress: Dictionary = game.application_state.campaign_progress_snapshot()
	var locked: Array = progress.get("locked_node_ids", [])
	for id in STONECHANNEL_HUNTS:
		_expect(id in locked, id + " appears locked before Auto certification")
		# The Manual request exercises the campaign lock without the Auto gate.
		var result: Dictionary = game.launch_contract({"contract_id": id, "mode": "Manual", "seed": 311})
		if not _expect(not result.ok and result.get("error", "") == "contract_locked"
				and game.current_route == "contract", id + " rejects launch before Auto certification"):
			return false
	return true


func _save_and_reload(context: String) -> bool:
	# Smoke sessions suppress automatic writes. Persist into the isolated save
	# directory and mount a fresh root so the round trip goes through the codec.
	var saved: Dictionary = game.save_store.save(game.application_state.persistent_payload("base"))
	if not _expect(saved.ok, "save " + context):
		return false
	game.free()
	_boot()
	if game.current_route == "title":
		game.continue_game()
	return _expect(game.current_screen is Town and game.application_state.is_auto_mode_unlocked(),
		"reload in town after " + context)


func _play_stonechannel_ranks(id: String) -> bool:
	var hunt: Dictionary = STONECHANNEL_HUNTS[id]
	_expect(_repeatable_completions(id) == 0, "no prior victories for " + id)
	for rank in range(1, STONECHANNEL_RANKS + 1):
		var summary := await _play_repeatable(id, hunt.mode, hunt.seed)
		if summary.is_empty():
			return false
		var rank_label := "%s rank %d" % [id, rank]
		_expect(int(summary.get("hunt_rank", 0)) == rank, rank_label + " selected automatically")
		_expect(_repeatable_completions(id) == rank, rank_label + " records one victory")
		var matches := 0
		var drops: Array = summary.get("rewards", {}).get("equipment_drops", [])
		var affix_counts := []
		for drop in drops:
			affix_counts.append(drop.get("affixes", []).size())
			for affix in drop.get("affixes", []):
				if affix.get("family_id", "") == hunt.family:
					matches += 1
					break
		print("LOOT ", rank_label, " drops=", drops.size(), " affixes=", affix_counts, " caches=", summary.get("hunt_caches", -1))
		_expect(drops.size() == 3, "%s keeps exactly its three settlement items, got %d" % [rank_label, drops.size()])
		_expect(int(summary.get("hunt_caches", -1)) == 0, rank_label + " opens no bonus caches")
		_expect(matches >= rank, "%s needs %d targeted equipment drops, got %d" % [rank_label, rank, matches])
	return true


func _repeatable_completions(id: String) -> int:
	var counts: Dictionary = game.application_state.profile.progression.repeatable_completion_counts
	return int(counts.get(id, 0))


func _play_repeatable(id: String, mode: String, seed_value: int) -> Dictionary:
	game.open_contract()
	var rank := mini(STONECHANNEL_RANKS, _repeatable_completions(id) + 1) if STONECHANNEL_HUNTS.has(id) else 0
	if rank > 0 and captures:
		var picker := game.current_screen.find_child("ContractPicker", true, false) as OptionButton
		for index in picker.item_count:
			if picker.get_item_metadata(index).id == id:
				picker.select(index)
				picker.item_selected.emit(index)
		_expect(picker.get_selected_metadata().id == id and picker.get_selected_metadata().hunt_rank == rank,
			"hunt picker rank "+id)
		if rank == 3:
			await _shot(id+"-board")
			Locale.select("zh_CN")
			picker.item_selected.emit(picker.selected)
			await _shot(id+"-zh")
			Locale.select("en")
	var result: Dictionary = game.launch_contract({"contract_id": id, "mode": mode, "seed": seed_value})
	if not _expect(result.ok and game.current_route == "arena",
			"repeatable launch %s: %s" % [id, result.get("error", "")]):
		return {}
	var room = game.current_screen.get("_current_runtime")
	if not _expect(room is Room, "repeatable side expedition " + id):
		return {}
	var sim = room.battle
	_expect(sim.auto == (mode == "Auto"), "repeatable combat mode " + id)
	room.set_process(false)
	var warnings := 0
	var hunt_caches := 0
	for i in 30000:
		if rank > 0 and i == 25:
			var kind := "ironfall" if id == "stonechannel_ironfall" else "prism"
			for hazard in sim.attacks:
				if hazard.kind == kind:
					warnings += 1
			if captures and rank == 3:
				room.step_tick({} if sim.auto else _manual(sim), true)
				await _shot(id)
				continue
		room.step_tick({} if sim.auto else _manual(sim), false)
		for drop in sim.drops:
			if String(drop.slot_id).begins_with("cache_"):
				hunt_caches += 1
		if room.finished:
			break
	if rank > 0:
		_expect(warnings == ([1,3,4] if id == "stonechannel_ironfall" else [3,5,8])[rank - 1],
			"rank pattern "+id+" "+str(rank))
		await _shot(id+"-result-"+str(rank))
	print("SIDE ", id, " ", sim.outcome, " ticks=", sim.tick, " hp=", sim.hp)
	if not _expect(game.current_route == "result" and sim.outcome == "victory", "repeatable route " + id):
		return {}
	var summary: Dictionary = game.application_state.last_result.duplicate(true)
	summary["hunt_caches"] = hunt_caches
	_expect(summary.get("expedition", false) and summary.casts == sim.shots and summary.defeated == sim.defeated,
		"repeatable expedition counters " + id)
	game.leave_result()
	return summary


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _check_gathering(config: Dictionary) -> void:
	var runtime := Room.new()
	var setup := config.duplicate(true)
	setup.presentation_enabled = false
	if not _expect(runtime.start_session(setup).ok, "running pickup setup"):
		runtime.free()
		return
	var sim := runtime.battle
	sim.loot.reset()
	sim.loot.arm_caches({"room_id":"gather", "drop_tags":["equipment_general"]},311,1)
	sim.loot.spawn_cache(0,5,Vector2(sim.x + 70,0))
	sim.drops = sim.loot.visible_drops(sim.x)
	var dropped: Dictionary = sim.drops[0]
	var item_name := sim.loot.item_name(dropped)
	_expect(runtime.inspect_nearby(dropped).is_empty(),"hide roll details with a pack on the road")
	sim.foes.clear()
	var start := sim.tick
	var traits := sim.loot.inspect_drop(dropped)
	_expect(not traits.is_empty(),"a real cache has readable bonuses")
	for action in ["moving","auto"]:
		for i in 8:
			_expect(runtime.inspect_nearby(dropped).is_empty(),"rolls wait until you stop")
			sim.tick += 1
		_expect(runtime.inspect_nearby(dropped)==traits,"the eighth resting tick shows all bonuses")
		sim[action] = true
		_expect(runtime.inspect_nearby(dropped).is_empty(),"stop inspecting during "+action)
		sim[action] = false
	sim.tick = start
	_expect(runtime.gear_prompt({}) == "Hold F for gear  →", "distant pickup guidance")
	var modifier := sim.loot.leading_modifier(dropped.item)
	var altar := preload("res://src/presentation/side_combat/omens.gd").clearance(dropped.position.x,sim.drops)
	_expect(absf(altar-dropped.position.x)>=47.0 and absf(altar-dropped.position.x)<Room.Battle.Journey.SHRINE_REACH,
		"shrine and gear are distinct within reach")
	sim.expedition = Room.Battle.Journey.new()
	sim.expedition.traveling = true
	sim.expedition.next_x = sim.x + 350
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	runtime._input(key)
	runtime._process(1.0/30)
	_expect(not sim.loot_queued and not sim.drops.is_empty(), "holding F outside reach cannot take gear early")
	_expect(runtime.gear_prompt({}) == "Move to " + item_name + "  →", "held key shows the route to equipment")
	sim.x += 70
	_expect(runtime.gear_prompt(sim.pickup_in_reach()) == item_name, "held key does not repeat F")
	sim.expedition.shrine_x = sim.x
	sim.hp = 10
	runtime._process(1.0/30)
	_expect(sim.loot_queued and sim.effects.is_empty(), "collection waits for the next tick to confirm")
	runtime._process(1.0/30)
	_expect(sim.drops.is_empty() and sim.effects.any(func(fx): return fx.kind == "pickup"),
		"running pickup confirms collected gear")
	var receipts := sim.effects.filter(func(fx): return fx.kind == "pickup")
	_expect(receipts.size()==1 and receipts[0].title==sim.loot.item_name(dropped)
		and receipts[0].affixes==dropped.item.affixes.size() and not modifier.is_empty()
		and receipts[0].modifier==modifier and receipts[0].modifiers==sim.loot.inspect_drop(dropped).modifiers,
		"the pickup includes the name and every rolled stat")
	_expect(sim.hp == 10 and is_finite(sim.expedition.shrine_x), "held F must not spend the shrine")
	key.pressed = false
	runtime._input(key)
	_expect(not runtime.gathering, "releasing F ends collection")
	key.pressed = true
	runtime._input(key)
	runtime._process(1.0/30)
	_expect(sim.hp > 10 and not is_finite(sim.expedition.shrine_x), "a new press can still take the shrine")
	runtime.release_manual_controls()
	_expect(not runtime.gathering, "suspending controls ends collection")
	var road := sim.expedition
	sim.hp = sim.maximum-3.5
	road.shrine_x = sim.x
	_expect(runtime.shrine_prompt()=="F  ·  Heal 3.5 HP     /     Walk past  ·  Damage +40%",
		"shrine shows the health that can actually be recovered")
	road.treasure = true
	_expect(runtime.shrine_prompt()=="Walk past  ·  Health +3.5 and damage +40%",
		"treasure grants both benefits without spending a key press")
	road.advance(sim,{"pickup":true})
	_expect(sim.hp==sim.maximum and road.charges==road.CHARGE_COUNT,"treasure grants exactly what was shown")
	_expect(road.claimed.size()==2 and road.claimed[0].healing and not road.claimed[0].power
		and road.claimed[1].treasure and road.claimed[1].healing and road.claimed[1].power
		and road.claimed[1].tick==sim.tick and road.claimed[1].x==sim.x,
		"one spent landmark for each claim with the right gift and position")
	road.advance(sim,{"pickup":true})
	_expect(road.claimed.size()==2,"no repeated opening without a new shrine")
	road.treasure = false
	for forever in [false,true]:
		sim.immortal = forever
		road.charges = 0
		road.shrine_x = sim.x
		_expect(runtime.shrine_prompt()=="Walk past  ·  Damage +40%", "no healing offer at full health")
		road.advance(sim,{"pickup":true})
		_expect(not is_finite(road.shrine_x) and road.charges==road.CHARGE_COUNT,
			"full health cannot waste the shrine")
	runtime.free()


func _check_techniques(config: Dictionary) -> void:
	var runtime := Room.new()
	var setup := config.duplicate(true)
	setup.framework_context.ranger_level = 2
	setup.presentation_enabled = false
	if not _expect(runtime.start_session(setup).ok, "technique setup"):
		runtime.free()
		return
	var sim := runtime.battle
	var victim: Dictionary = sim.foes[0]
	victim.next = 999
	victim.x = sim.x + 80
	victim.hp = 5000.0
	var second := victim.duplicate(true)
	second.id = 2
	second.x = sim.x + 150
	sim.foes.append(second)
	sim.step({"volley":true,"frost":true})
	_expect(sim.shots == 0 and sim.counters.volley == 0, "locked skill spent")
	sim.ranger_level = 3
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	runtime._input(key)
	runtime._process(1.0/30)
	_expect(sim.shots == 1 and sim.hits == 2 and victim.hp == second.hp, "R must hit the whole group")
	sim.step({"volley":true, "frost":true})
	_expect(sim.shots == 1, "cooldown or unlock bypass")
	sim.ranger_level = 5
	victim.charge_end = sim.tick + 15
	second.elite = true
	key.physical_keycode = KEY_X
	runtime._input(key)
	runtime._process(1.0/30)
	_expect(sim.shots == 2 and sim.hits == 4 and sim.counters.frost == 270, "X must hit nearby foes")
	_expect(victim.charge_end == 0 and victim.get("frozen_until",0) == sim.tick+45 and not second.has("frozen_until"), "freeze must stop charges and spare elite movement")
	sim.counters.volley = 0
	victim.x = sim.x + 500
	second.x = sim.x + 550
	sim.step({"volley":true})
	_expect(sim.shots == 2 and sim.counters.volley == 0, "invalid cast spent cooldown")
	runtime.free()


func _check_finishing_hit(config: Dictionary) -> void:
	_expect(Hit.MOVES.threshold_colossus==Room.Battle.WINDUPS,"the order shown after a loss follows the boss")
	for kind in Room.Battle.ACTIONS:
		_expect(Room.Battle.ACTIONS[kind] in Hit.MOVES[kind],"unknown enemy move "+kind)
	for case in ["exact","fraction","dodge","immortal","blight","cooling"]:
		var sim := Room.Battle.new()
		if not _expect(sim.start(config).ok,"wound setup"):
			return
		# The real +12% maximum health yields a tiny remainder after 96 damage.
		sim.hp = (100.0*1.12)-96.0
		sim.immortal = case=="immortal"
		if case=="fraction":
			sim.hp += 0.25
		if case=="cooling":
			sim.counters.dodge = 7
		if case=="blight":
			sim.site = "blight"
			sim.hp = 4.0
			sim.damage_source = "melee_pursuer"
		sim.attacks.append({"source":0,"kind":"ironfall","x":sim.x,"radius":88,"due":1,"start":0,"damage":16})
		sim.step({"dodge":case=="dodge"})
		if case in ["dodge","immortal","fraction"]:
			_expect(sim.outcome=="" and sim.finishing_blow.is_empty(),"spurious finishing hit "+case)
			_expect(is_equal_approx(sim.hp,0.25 if case=="fraction" else 16.0),"health after "+case)
			continue
		var result := sim.finish()
		var hit := Hit.record(result)
		var attack := "drain" if case=="blight" else "ironfall"
		_expect(sim.outcome=="defeat" and hit.get("attack")==attack and hit.get("tick")==1,"finishing attack "+case)
		_expect(hit.get("dodge_wait")== (6 if case=="cooling" else 0),"guard timing "+case)
		if case=="blight":
			_expect(result.get("failure_reason")=="blight","the drain kills first even with a second hit due")
		_expect(sim.start(config).ok and sim.finishing_blow.is_empty() and not Hit.record(result).is_empty(),
			"each leg owns its finishing move")


func _check_battle(config: Dictionary) -> void:
	_check_finishing_hit(config)
	var sim := Room.Battle.new()
	if not _expect(sim.start(config).ok, "test setup"):
		return
	var clock := Room.Battle.new()
	clock.expedition = Room.Battle.Journey.new()
	clock.expedition.encounter_tick = 1250
	clock.tick = 2150
	_expect(clock.speed_goal_ticks()==0,"the marked pack gets the full thirty seconds")
	clock.tick += 1
	_expect(clock.speed_goal_ticks()==-1,"speed goal expiry")
	clock.outcome = "victory"
	clock.end_tick = 2140
	_expect(clock.speed_goal_ticks()==10,"picking up gear never changes a met goal")
	sim.foes[0].x = sim.x+60
	sim.counters.dodge = 3
	sim.step({"attack":true, "dodge":true})
	_expect(sim.draw_id != 0, "cooling dodge allows a shot")
	sim.step({})
	sim.step({})
	_expect(sim.mobility == "dodge" and sim.draw_id == 0 and sim.counters.attack == 0, "buffered dodge refunds an interrupted draw")
	while sim.motion_left > 0:
		sim.step({"attack":true})
		_expect(sim.draw_id == 0, "no drawing during displacement")
	sim.step({})
	_expect(sim.draw_id != 0, "buffered shot starts on landing")
	sim.hunt_rank = 2
	sim.counters.frost = 30
	sim.counters.volley = 34
	sim.expedition = Room.Battle.Journey.new()
	sim.counters.dodge = 0
	sim.attacks = [{"kind":"ironfall","source":0,"due":sim.tick,"x":sim.x,"radius":80,"damage":8}]
	sim.step({"dodge":true})
	_expect(sim.counters.frost == 0 and sim.counters.volley > 0, "dodging iron refreshes only Frost Ring")
	sim.attacks = [{"kind":"prism","source":0,"due":sim.tick,"x":sim.x,"radius":80,"damage":8}]
	sim.step({})
	_expect(sim.counters.volley == 0, "dodging a beam refreshes Volley")
	sim.expedition = null
	_expect(sim.finish().outcome == "abandoned", "leaving mid-fight abandons room")
	# Give a raider a full approach with no other threats. The proxy must
	# wait through windup, then dodge during the actual crossing.
	var proxy := Room.Battle.new()
	var charge_config := config.duplicate(true)
	charge_config.room.enemy_ids = ["charging_raider"]
	if _expect(proxy.start(charge_config).ok, "charge setup"):
		proxy.auto = true
		proxy.counters.attack = 100
		var crossed := false
		for i in 40:
			proxy.step({})
			var raider: Dictionary = proxy.foes[0]
			if raider.charge_end == 0:
				_expect(proxy.mobility == "", "Auto waits for charge travel")
			if raider.hit and proxy.mobility == "dodge":
				crossed = true
		_expect(crossed and proxy.hp == proxy.maximum, "Auto dodges a moving raider at contact")
		proxy.foes[0].next = 1000
		proxy.counters.dodge = 30
		proxy.attacks.append({"source":0,"kind":"ground_zone","x":proxy.x+6,"radius":25,"due":proxy.tick+7,"start":proxy.tick,"damage":8})
		for i in 7:
			proxy.step({})
		_expect(proxy.hp == proxy.maximum, "Auto walks out of hazard while dodge cools down")
	var defeat := Room.Battle.new()
	if _expect(defeat.start(config).ok,"defeat setup"):
		for i in 2400:
			defeat.step({})
			if defeat.outcome != "":
				break
		var receipt := defeat.finish()
		_expect(defeat.outcome=="defeat" and receipt.outcome=="defeat" and not Hit.record(receipt).is_empty(),
			"idle ranger loses and settles the recorded move")
	for id in ["side_targeted_equipment", "side_affix_and_law_tallies"]:
		for seed_value in [1,311]:
			var planned := Room.Plan.build({"contract_id":id,"seed":seed_value,"mode":"Manual"})
			if not _expect(planned.ok, "repeatable contract "+id):
				continue
			for room in planned.plan.rooms:
				var setup := config.duplicate(true)
				setup.room = room
				setup.seed = seed_value
				setup.room_index = room.index
				setup.room_count = planned.plan.rooms.size()
				var encounter := Room.Battle.new()
				if not _expect(encounter.start(setup).ok, "repeatable room "+room.room_id):
					continue
				for i in 2700:
					encounter.step(_manual(encounter))
					if encounter.outcome != "":
						break
				_expect(encounter.outcome == "victory", "repeatable room cleared "+room.room_id)

func _manual(sim) -> Dictionary:
	var action := {"attack":true,"mark":true,"move":0}
	var target: Dictionary = sim.target()
	if not target.is_empty() and absf(target.x-sim.x)>sim.stats.d*0.8:
		action.move = signf(target.x-sim.x)
	for a in sim.attacks:
		if a.due-sim.tick<=2 and absf(sim.x-a.x)<a.radius+4 and a.kind!="contact":
			action.dodge = true
			action.move = 1 if sim.x<sim.LENGTH/2 else -1
	if sim.expedition != null and sim.expedition.traveling and sim.hp < sim.maximum * 0.8:
		action.pickup = true
	if sim.outcome=="victory" and not sim.drops.is_empty():
		action.move = signf(sim.drops[0].position.x-sim.x)
		action.pickup = true
	return action

const Spire := preload("res://src/systems/spire_path.gd")

## The newly unlocked hall and the previous hall's prize belong to
## different fights. A comparison preserves both, including after reload.
func _review_spire_prize(prize: Dictionary) -> bool:
	var before: Dictionary = game.application_state.profile.duplicate(true)
	var workshop = game.current_screen
	var link := workshop.find_child("SpireTrophy",true,false) as Button
	var picker := workshop.find_child("Site",true,false) as OptionButton
	if not _expect(link and picker,"inspect won equipment"):
		return false
	var site: String = picker.get_item_metadata(picker.selected)
	link.pressed.emit()
	await process_frame
	var heading := workshop.find_child("SpirePrizeName",true,false) as Label
	var book := PlayerReadableBuild.new()
	var base: String = book.item_registry.base_items[prize.base_item_id].name
	var name := preload("res://src/localization/gear_names.gd").title(prize,base)
	if not _expect(heading and heading.text==workshop.tr(name),"prize includes the actual affixes"):
		return false
	_key(KEY_TAB,true)
	_key(KEY_TAB,false)
	await process_frame
	var inspect := workshop.find_child("ComparePrize",true,false) as Button
	if not _expect(inspect and inspect.has_focus(),"compare follows close"):
		return false
	_key(KEY_ENTER,true)
	_key(KEY_ENTER,false)
	await process_frame
	if not _expect(game.current_route=="loadout" and game.current_screen.focus_slot==prize.slot and
			game.current_screen.loadout_backpack_selection==prize.instance_id,"review exact Spire prize"):
		return false
	_key(KEY_ESCAPE,true)
	_key(KEY_ESCAPE,false)
	await process_frame
	workshop = game.current_screen
	inspect = workshop.find_child("ComparePrize",true,false) as Button
	if not _expect(inspect and inspect.has_focus() and before==game.application_state.profile,"return to unchanged prize"):
		return false
	_key(KEY_ESCAPE,true)
	_key(KEY_ESCAPE,false)
	await process_frame
	picker = workshop.find_child("Site",true,false)
	link = workshop.find_child("SpireTrophy",true,false)
	return _expect(link and link.has_focus() and picker and picker.get_item_metadata(picker.selected)==site,"restore selected hall")


func _spire() -> void:
	var initial := Spire.state(game.application_state.profile)
	_expect(initial.study == 1 and "twin" in initial.owned,"immortal patrol supplies Spire research and a clasp")
	if not _expect(game.open_spire(), "open Spire after Everlife"):
		return
	var inventory: int = game.application_state.profile.inventory.equipment.size()
	if not _expect(game.start_spire("archive"), "leave a Spire fight"):
		return
	game.current_screen.request_abandon()
	var aborted := Spire.state(game.application_state.profile)
	_expect(aborted.wins.is_empty() and aborted.study == initial.study and game.application_state.profile.inventory.equipment.size() == inventory,"no rewards for abandoning")
	_expect(not game.start_spire("zero") and not game.spire_choice("equip","order"), "no unearned parts")
	await _shot("spire-first")
	if captures:
		_expect(game.current_screen.find_child("Challenge",true,false).get_global_rect().end.y <= 720, "start control in view")
	var parts := {"archive":[],"loom":["echo"],"kiln":["crown"],"vault":["script","fold"],"gauge":[],"zero":["order"]}
	for id in Spire.ROADS:
		if id == "loom":
			_expect(game.spire_choice("auto"),"enable Auto")
		if id == "zero":
			if not _save_and_reload("before Spire Zero"):
				return
			game.open_facility("immortality")
			if not _expect(game.open_spire(), "return to Spire"):
				return
		for part in parts[id]:
			_expect(game.spire_choice("equip",part),"fit "+part)
		if id == "zero":
			await _shot("spire-bench")
			if captures:
				_expect(game.current_screen.find_child("Challenge",true,false).get_global_rect().end.y <= 720,"English Zero in view")
			if captures:
				Locale.select("zh_CN")
				await _shot("spire-bench-zh")
				_expect(game.current_screen.find_child("Challenge",true,false).get_global_rect().end.y <= 720,"Chinese Zero in view")
				Locale.select("en")
		var before: int = game.application_state.profile.inventory.equipment.size()
		if not _expect(game.start_spire(id),"challenge "+id):
			return
		var fight = game.current_screen
		fight.set_process(false)
		var sim = fight.battle
		for tick in 5500:
			var action: Dictionary = {} if sim.auto else _manual(sim)
			fight.step_tick(action,captures and tick%6==0)
			if fight.finished:
				break
			if id == "zero" and tick == 1030:
				await _shot("spire-zero")
			if id == "zero" and tick == 1270 and captures:
				Locale.select("zh_CN")
				await _shot("spire-zero-zh")
				Locale.select("en")
		print("SPIRE ",sim.spire.report(sim.end_tick))
		var data := Spire.state(game.application_state.profile)
		if not _expect(fight.finished and data.wins.has(id) and data.last.won and game.application_state.profile.inventory.equipment.size()==before+1,"resolve "+id):
			return
		var prize: Dictionary = game.application_state.last_spire_reward()
		_expect(prize==game.application_state.profile.inventory.equipment.back(),"receipt shows the actual "+id+" prize")
		if id in ["archive","kiln"] and not await _review_spire_prize(prize):
			return
		if id == "zero":
			_expect(Spire.N.restore(data.best).label()=="g64" and data.last.loops >= 65,"earned Graham hit")
	for i in 5:
		await _shot("spire-ending-"+str(i))
		if captures:
			Locale.select("zh_CN")
			await _shot("spire-ending-zh-"+str(i))
			Locale.select("en")
		if i == 1:
			if not _save_and_reload("socket"):
				return
			game.open_facility("immortality")
			_expect(game.open_spire() and game.application_state.profile.spire.ending==2,"resume ending")
		_expect(game.spire_choice("advance"),"advance ending")
	_expect(game.application_state.profile.spire.ending==6 and game.spire_choice("kit"),"play after ending")
	_expect(game.start_spire("zero"),"review with starter kit")
	var retry = game.current_screen
	retry.set_process(false)
	for i in 5450:
		retry.step_tick({},false)
		if retry.finished:
			break
	var final := Spire.state(game.application_state.profile)
	_expect(game.application_state.last_spire_reward().is_empty(),"timeout does not repeat an earlier prize")
	_expect(not final.last.won and final.wins.zero==1 and final.last.tick==5400,"records never become damage")
	for part in ["prism","echo","crown","order","twin"]:
		_expect(game.spire_choice("equip",part),"alternate "+part)
	if not _expect(game.start_spire("zero"),"different order source"):
		return
	retry = game.current_screen
	retry.set_process(false)
	for i in 5450:
		retry.step_tick({},false)
		if retry.finished:
			break
	final = Spire.state(game.application_state.profile)
	print("ALTERNATE ",final.last)
	_expect(final.last.won and final.wins.zero==2 and Spire.N.restore(final.best).compare(Spire.goal("zero"))>0,"alternate solution without Fold")
	var second: Dictionary = game.application_state.last_spire_reward()
	_expect(second==game.application_state.profile.inventory.equipment.back(),"second Zero prize is the right roll")
	var best := Spire.best_run(final,"zero")
	_expect(best.get("alternate",false) and best.tick <= final.last.tick,"second strategy and fastest win retained")
	_expect(Spire.valid(JSON.parse_string(JSON.stringify(final))),"records survive JSON reload")
	_expect(game.spire_choice("equip","feather") and game.spire_choice("load_best","zero"),"use personal best")
	_expect(game.application_state.profile.spire.kits[1]==best.kit,"restored kit")
	if not _save_and_reload("after alternate"):
		return
	_expect(game.application_state.last_spire_reward().get("instance_id","")==second.get("instance_id","new"),
		"exact receipt after reloading")
	var retained: Dictionary = game.application_state.profile.duplicate(true)
	if not _expect(game.open_story().ok,"read the return after a real reload"):
		return
	var patrol := game.current_screen.find_child("FieldPatrol",true,false) as Button
	if not _expect(patrol!=null and game.current_screen.find_child("Visit_home",true,false)!=null,
			"the completed campaign must reopen on the last Chronicle page"):
		return
	patrol.pressed.emit()
	_expect(game.current_route=="immortality" and retained==game.application_state.profile,"jump to the patrol without changing the save")
	_expect(game.open_spire(),"return after loading the alternate")
	_expect(game.spire_choice("recall"),"review ending")
