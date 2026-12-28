extends SceneTree
## The shipped entry scene, real contracts, room commits, loot and ending.
## No geometry replay overrides or debug progression shortcuts.
const Locale := preload("res://src/localization/game_locale.gd")
const Root := preload("res://src/game/game_root.tscn")
const Room := preload("res://src/game/side_room.gd")
const Town := preload("res://src/presentation/side_town.gd")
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
		room.set_process(false)
		var sim = room.battle
		var previous_index := 0
		var previous_x: float = sim.x
		var previous_tick := 0
		var caches := {}
		var lessons := {}
		for i in 30000:
			if sim.boss_room and not sim.foes.is_empty() and sim.foes[0].phase==2 and sim.attacks.any(func(a): return a.source>0):
				phase_two = true
			if captures and i==48:
				await _shot("auto" if sim.auto else sim.room.layout_id)
			if captures and sim.boss_room and phase_two and not sim.attacks.is_empty():
				await _shot("awakened")
			if captures and not sim.drops.is_empty():
				await _shot("pickup")
			room.step_tick({} if sim.auto else _manual(sim), captures and i % 6 == 0)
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
		var trace: Dictionary = settled.get("arrow_run", {})
		var arrow_shots := 0
		for leg: Dictionary in settled.get("room_results", []):
			arrow_shots += int(leg.get("arrow_trace", {}).get("shots", 0))
		_expect(arrow_shots > 0 and arrow_shots <= sim.shots and trace.get("shots", -1) == arrow_shots and trace.get("hits", 0) > 0, "all legs counted "+id)
		_expect(settled.get("arrow_record", 0) >= trace.get("peak", 1), "record missing "+id)
		print("ARROWS ", id, " ", trace)
		await _shot("rewards")
		if id=="auto_certification":
			game.open_ending()
			_expect(game.current_route=="ending","Auto certification reaches ending")
			await _shot("ending")
		else:
			game.leave_result()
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


func _farther() -> void:
	game.open_facility("immortality")
	await _shot("farther")
	if captures:
		Locale.select("zh_CN")
		await _shot("farther-zh")
		Locale.select("en")
	if not _expect(game.patrol.start("stonechannel_prism", 3, false), "start patrol"):
		return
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
	_expect(not game.patrol.active() and game.patrol.reason == "Tier III+ continuation found!" and game.application_state.last_result.rewards.equipment_drops.any(game.Roads.is_find), "real high-tier continuation stops repeat")
	if game.patrol.active():
		game.patrol.stop()
	for site in ["hush","blight","prism","iron"]:
		if not _expect(game.start_proof(site, true), "start proof "+site):
			return
		var fight = game.current_screen
		fight.set_process(false)
		for tick in 8000:
			fight.step_tick({}, captures and tick % 6 == 0)
			if tick == 12:
				await _shot("proof-"+site)
			if fight.finished:
				break
		print("PROOF ", site, " ", fight.battle.outcome, " ",fight.battle.tick," ",fight.battle.hp," ",fight.battle.earned)
		if not _expect(fight.finished and game.Roads.complete(game.application_state.profile.immortality.proofs,site), "real proof "+site):
			return
	await _shot("all-proofs")
	var gear: Array = game.application_state.profile.inventory.equipment
	var predicted := gear.duplicate(true)
	_expect(not game.Roads.retire_health(predicted).is_empty(), "health rolls present before confirmation")
	game.current_screen.find_child("ReviewEverlife", true, false).pressed.emit()
	await _shot("altar")
	if captures:
		Locale.select("zh_CN")
		await _shot("altar-zh")
		Locale.select("en")
	game.current_screen.find_child("ConfirmEverlife", true, false).pressed.emit()
	if not _expect(game.application_state.profile.immortality.unlocked and not game.confirm_everlife(), "one permanent choice"):
		return
	_expect(game.application_state.profile.inventory.equipment == predicted, "same slot and tier after conversion")
	await _shot("everlife")
	await _shot("spire-entry")
	if not _save_and_reload("permanent choice"):
		return
	game.open_facility("immortality")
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
	sim.expedition = Room.Battle.Journey.new()
	sim.expedition.traveling = true
	sim.expedition.next_x = sim.x + 350
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true
	runtime._input(key)
	runtime._process(1.0/30)
	_expect(not sim.loot_queued and not sim.drops.is_empty(), "holding F outside reach cannot take gear early")
	sim.x += 70
	sim.expedition.shrine_x = sim.x
	sim.hp = 10
	runtime._process(1.0/30)
	_expect(sim.loot_queued and sim.effects.is_empty(), "collection waits for the next tick to confirm")
	runtime._process(1.0/30)
	_expect(sim.drops.is_empty() and sim.effects.any(func(fx): return fx.kind == "pickup"),
		"running pickup confirms collected gear")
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


func _check_battle(config: Dictionary) -> void:
	var sim := Room.Battle.new()
	if not _expect(sim.start(config).ok, "test setup"):
		return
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
		_expect(defeat.outcome == "defeat" and defeat.finish().outcome == "defeat","idle ranger loses and settles")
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
	_expect(game.spire_choice("recall"),"review ending")
