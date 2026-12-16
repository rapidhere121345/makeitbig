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
var game
var failures: Array[String] = []
var frames := {}
var captures := false
var picked := false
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
	game.free()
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
		var result: Dictionary = game.launch_contract({"contract_id":id,"mode":"Auto" if id=="auto_certification" else "Manual","seed":311})
		if not _expect(result.ok and game.current_route=="arena", "launch %s %s" % [id,result.get("error","")]):
			return
		var count := 0
		while game.current_route=="arena" and count<4:
			count += 1
			var room = game.current_screen.get("_current_runtime")
			if not _expect(room is Room,"side room for "+id):
				return
			room.set_process(false)
			var sim = room.battle
			for i in 5400:
				if sim.boss_room and not sim.foes.is_empty() and sim.foes[0].phase==2 and sim.attacks.any(func(a): return a.source>0):
					phase_two = true
				if captures and i==48:
					await _shot("auto" if sim.auto else sim.room.layout_id)
				if captures and sim.boss_room and phase_two and not sim.attacks.is_empty():
					await _shot("awakened")
				if captures and not sim.drops.is_empty():
					await _shot("pickup")
				room.step_tick({} if sim.auto else _manual(sim))
				if room.finished:
					break
			print("SIDE ",sim.room.room_id," ",sim.outcome," ticks=",sim.tick," hp=",sim.hp," shots=",sim.shots," hits=",sim.hits)
			if not _expect(room.finished and sim.outcome=="victory","room stalled or lost "+sim.room.room_id):
				return
			if sim.loot.enabled() and not sim.loot.settlement_snapshot().get("items",[]).is_empty():
				picked = true
		if not _expect(game.current_route=="result","settled "+id):
			return
		await _shot("rewards")
		if id=="auto_certification":
			game.open_ending()
			_expect(game.current_route=="ending","Auto certification reaches ending")
			await _shot("ending")
		else:
			game.leave_result()
	_expect(phase_two,"boss enters phase two")
	_expect(picked,"real pickup settled")
	# Smoke sessions suppress automatic writes. Persist the real result into
	# this run's isolated save directory, then mount a fresh scene from it.
	_expect(game.save_store.save(game.application_state.persistent_payload("base")).ok,"write isolated save")
	game.free()
	_boot()
	if game.current_route=="title":
		game.continue_game()
	_expect(game.current_screen is Town and game.application_state.is_auto_mode_unlocked(),"saved campaign reloads in town")

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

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
	if sim.outcome=="victory" and not sim.drops.is_empty():
		action.move = signf(sim.drops[0].position.x-sim.x)
		action.pickup = true
	return action
