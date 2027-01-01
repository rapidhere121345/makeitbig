extends SceneTree
## A fresh Ranger reaches R > 1 and defeats the Threshold Colossus
## using campaign rewards, repeatable hunts, forging and talents.
##
## Everything goes through the shipped game. The opening drill takes real keys,
## every contract is fought to its result by a manual input driver on the seed
## the contract board suggests, equipment arrives as campaign rewards or
## settlement drops, and every equip, salvage, forge and talent choice is the
## facility action its own screen emits. No calibration preset is selected, no
## ItemInstance is written by the test and the profile is never edited.
##
## Continuation chance p and reproduction R (R = 2p once Split Shot and
## Shared Prey are both equipped):
##   fixed starter                      p 0.31  R 0.31  convergent
##   Split Shot gloves (quest 03)   p 0.25  R 0.25  still missing the mark
##   Shared Prey ring (quest 05)     p 0.25  R 0.50  branches, odds too low
##   quiver drop, refined to tier II    p 0.32  R 0.64
##   side-hunt drops, two inscriptions  p 0.46  R 0.92
##   targeted-hunt bow                  p 0.49  R 0.98
##   bow refined to tier IV             p 0.52  R 1.04  exponential
##   gloves inscribed, four talents     p 0.58  R 1.16, more generations

const Root := preload("res://src/game/game_root.tscn")
const Room := preload("res://src/game/side_room.gd")
const Town := preload("res://src/presentation/side_town.gd")
const Assert := preload("res://tests/helpers/assert.gd")

const CONTINUATION := "piercing_continuation"
const CHAPTER := [
	"mainline_01_first_hunt", "mainline_02_priority_under_pressure", "mainline_03_first_elite",
	"mainline_04_hazard_and_forge", "mainline_05_growth_gate",
]
const SIDE_HUNT := "side_affix_and_law_tallies"
const TARGETED_HUNT := "side_targeted_equipment"
const COLOSSUS := "threshold_colossus"
## Three layer-one talents unlock the layer-two turn talent. None change p.
const TALENTS := ["ranger_steady_string", "ranger_long_breath", "ranger_keen_eye", "ranger_close_turn"]

var game
var failures: Array[String] = []
var saved_dir := ""
var last_combat_build := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	# The same target with the gear the profile starts with, for comparison.
	var baseline: Dictionary = _colossus_with_starter()
	saved_dir = ""
	_boot()
	_breakthrough(baseline)
	game.free()
	for failure in failures:
		printerr("- ", failure)
	print("PASS test_self_found_breakthrough.gd" if failures.is_empty() else "FAIL test_self_found_breakthrough.gd")
	quit(0 if failures.is_empty() else 1)


func _breakthrough(baseline: Dictionary) -> void:
	if not _fresh_save():
		return
	var starter: Dictionary = _train("fixed starter")
	if not _expect_reading(starter, 0.31, 0.31, "convergent"):
		return

	# The new gloves trade the starter continuation bonus for the split rune.
	_play(CHAPTER[0])
	_play(CHAPTER[1])
	_play(CHAPTER[2])
	_equip(_reward("gloves", "breeding_split"), "Split Shot gloves")
	var split: Dictionary = _resolved("Split Shot gloves")
	if not _expect_reading(split, 0.25, 0.25, "convergent"):
		return
	_expect("branch_target_history" in (split.get("missing_interfaces", []) as Array), "split gloves alone still miss the mark interface")

	_play(CHAPTER[3])
	_play(CHAPTER[4])
	_equip(_reward("ring_1", "pack_hunt_mark"), "Shared Prey ring")
	var marked: Dictionary = _resolved("Shared Prey ring")
	if not _expect_reading(marked, 0.25, 0.50, "convergent"):
		return
	_expect((marked.get("missing_interfaces", []) as Array).is_empty(), "both interfaces connected by the campaign rewards")
	_expect(_tallies() == {"inscribe": 1, "rewrite": 1, "refine": 1}, "quest 04 funds one forge operation of each kind")

	# Refine the quiver from the first hunt.
	_equip(_owned("off_hand", [[CONTINUATION, 1]]), "tier I continuation quiver")
	if not _expect_reading(_resolved("continuation quiver"), 0.31, 0.62, "convergent"):
		return
	_forge(_owned("off_hand", [[CONTINUATION, 1]]), "refine", CONTINUATION, 2, 1, "refine quiver to tier II")

	if not _expect_reading(_resolved("refined quiver"), 0.32, 0.64, "convergent"):
		return

	# Hunt for a better quiver and Law Tokens.
	for attempt in range(6):
		_play(SIDE_HUNT)
	_try_effects()
	_equip(_owned("off_hand", [[CONTINUATION, 3], ["projectile_lifetime", 2], ["turn_response", 1]]), "tier III continuation quiver")
	_expect_reading(_resolved("tier III quiver"), 0.34, 0.68, "convergent")
	_equip(_owned("main_hand", [["seeking_distance", 4]]), "targeting bow")
	_forge(_owned("main_hand", [["seeking_distance", 4]]), "inscribe", CONTINUATION, 1, 1, "inscribe tier I continuation on the bow")
	_expect_reading(_resolved("inscribed bow"), 0.40, 0.80, "convergent")
	# Salvage spare gear to pay for the next inscription.
	_salvage_unusable("inscribe", 3)
	_forge(_reward("ring_1", "pack_hunt_mark"), "inscribe", CONTINUATION, 1, 3, "inscribe tier I continuation on the mark ring")
	_expect_reading(_resolved("inscribed mark ring"), 0.46, 0.92, "convergent")
	# A targeted hunt bow and one refinement cross the threshold.
	for attempt in range(3):
		_play(TARGETED_HUNT)
	_equip(_owned("main_hand", [["seeking_distance", 3], [CONTINUATION, 3]]), "targeted hunt bow")
	_expect_reading(_resolved("targeted hunt bow"), 0.49, 0.98, "convergent")
	_salvage_unusable("refine", 1)
	_forge(_owned("main_hand", [["seeking_distance", 3], [CONTINUATION, 3]]), "refine", CONTINUATION, 4, 1, "refine bow to tier IV")
	_expect_reading(_resolved("tier IV bow"), 0.52, 1.04, "exponential")
	# The breakthrough survives a real reload before anything else is done to it.
	var crossed: Dictionary = game.application_state.resolved_build_snapshot()
	_reload()
	_expect(game.application_state.resolved_build_snapshot() == crossed, "exponential build survives save and reload unchanged")
	_expect_reading(_train("reloaded breakthrough"), 0.52, 1.04, "exponential")
	if not failures.is_empty():
		return

	_salvage_unusable("inscribe", 5)
	_forge(_reward("gloves", "breeding_split"), "inscribe", CONTINUATION, 1, 5, "gloves")
	_expect_reading(_resolved("gloves"), 0.58, 1.16, "exponential")
	var before_talents: Dictionary = game.application_state.resolved_build_snapshot()
	for id in TALENTS:
		_talent(id)
	var after_talents: Dictionary = game.application_state.resolved_build_snapshot()
	_expect(is_equal_approx(float(after_talents.R), float(before_talents.R)), "talents leave R alone")
	_expect(int(after_talents.generation_count) > int(before_talents.generation_count),
		"talents buy generations: %d -> %d" % [int(before_talents.generation_count), int(after_talents.generation_count)])
	_expect(float(after_talents.total_events_float) > float(before_talents.total_events_float),
		"more generations of the same R mean more expected events")
	var final_build := _resolved("after talents")

	# Fight the same Colossus on the seed the board suggests.
	var result: Dictionary = _play(COLOSSUS)
	if not _expect(String(result.get("outcome", "")) == "victory", "the self-found build must defeat the Threshold Colossus"):
		return
	_expect(last_combat_build == String(final_build.build_fingerprint), "combat used the self-found build")
	var boss: Dictionary = _boss_room(result)
	var plain: Dictionary = _boss_room(baseline)
	print("Colossus ticks ", plain.get("ticks"), " -> ", boss.get("ticks"), "    ", boss.get("arrow_trace"))
	_expect(int(boss.get("ticks", 0)) * 2 < int(plain.get("ticks", 0)), "the exponential build halves the Colossus room time")
	_expect(int(boss.get("casts", 0)) * 2 < int(plain.get("casts", 0)), "the exponential build halves the arrows needed")
	if _expect(boss.has("arrow_trace") and plain.has("arrow_trace"), "both fights recorded their arrows"):
		_expect(int(boss.arrow_trace.peak) > 1 and int(boss.arrow_trace.generation) > int(plain.get("arrow_trace", {}).get("generation", 0)),
			"combat shows branching groups and deeper generations")

	# Nothing in the run came from a calibration preset.
	_expect(String(game.application_state.active_build_snapshot().active_build.preset_id) == "custom", "no preset was selected")
	var calibrated: Array[String] = []
	for item_value in game.application_state.profile.inventory.equipment:
		var item: Dictionary = item_value
		if String(item.source.type) == "calibration":
			calibrated.append(String(item.instance_id))
	_expect(calibrated.is_empty(), "calibration equipment entered the inventory: %s" % [calibrated])
	_expect("threshold_colossus" in (game.application_state.profile.progression.completed_node_ids as Array), "the boss counts as completed")


	# Manual players can earn every part before attempting Auto certification.
	game.open_facility("immortality")
	for site in ["iron", "prism", "blight", "hush"]:
		if not _expect(game.start_proof(site, false), "manual proof " + site):
			return
		var fight = game.current_screen
		fight.set_process(false)
		for step in 5000:
			fight.step_tick(_manual(fight.battle), false)
			if fight.finished:
				break
		print("MANUAL PROOF ",site," ",fight.battle.outcome," ",fight.battle.hp," ",fight.battle.earned)
		_expect(fight.finished and game.Roads.complete(game.application_state.profile.immortality.proofs,site), "manual proof earned " + site)
	_expect(game.confirm_everlife() and game.application_state.profile.progression.auto_contract_wins == 0, "self-found Manual Everlife")
	if not _expect(game.open_spire(),"self-found Spire"):
		return
	# Stay on the same custom gear. Hold the three skills and reserve
	# dodge for the pulses that can still interrupt an immortal Ranger.
	var route := {"archive":[],"loom":["echo"],"kiln":["crown"],
		"vault":["fold","script"],"gauge":[],"zero":["order"]}
	for id in route:
		for part in route[id]:
			_expect(game.spire_choice("equip",part),"self-found "+part)
		if not _expect(game.start_spire(id),"Manual "+id):
			return
		var fight = game.current_screen
		fight.set_process(false)
		var sim = fight.battle
		for i in 5500:
			var action := _manual(sim)
			action.dash = true
			action.dodge = false
			for pulse in sim.attacks:
				if pulse.kind in ["silence","prism"] and pulse.due - sim.tick <= 2 and absf(sim.x-pulse.x) <= pulse.radius:
					action.dodge = true
			fight.step_tick(action,false)
			if fight.finished:
				break
		print("SELF FOUND ",id," ",sim.spire.report(sim.end_tick))
		if not _expect(fight.finished and not sim.auto and game.application_state.profile.spire.wins.has(id), "self-found victory " + id):
			return
	_expect(game.application_state.profile.spire.ending == 1 and game.application_state.profile.spire.best == [0,0,64,4],"Manual Graham hit")


func _try_effects() -> void:
	for slot in ["gloves", "ring_1"]:
		var profile: Dictionary = game.application_state.profile
		var worn: String = profile.active_build.equipped_item_ids[slot]
		var drop := ""
		var obtained := {}
		for item in profile.inventory.equipment:
			if item.slot == slot and item.source.type == "campaign_drop":
				drop = item.instance_id
				obtained = item.duplicate(true)
				break
		if not _expect(not drop.is_empty(), "replacement drop for " + slot):
			return
		var preview: Dictionary = game.application_state.move_effect(drop, worn, false)
		_expect(preview.ok and game.application_state.profile == profile, "transfer preview is read only")
		if not preview.ok:
			return
		var receipt := {"expedition":true,"rewards":{"equipment_drops":[obtained]}}
		var options: Dictionary = game.route_snapshots.reward_previews(receipt).get(drop,{})
		_expect(options.get("transfer",{}).get("build")==preview.resolved_build
			and options.get("candidate")==game.application_state.preview_equip_item(drop).resolved_build
			and profile==game.application_state.profile,"receipt offers the same two builds without equipping "+slot)
		_expect(not game.application_state.move_effect(drop, profile.active_build.equipped_item_ids.main_hand, true).ok, "reject wrong slot")
		game.open_facility("loadout")
		var result: Dictionary = game.request_facility_action("loadout", "equip_item", {"instance_id":drop, "move_from":worn})
		_expect(result.ok and result.resolved_build == preview.resolved_build, "commit matches transfer preview")
		game.leave_facility()
		_reload()
		_expect(game.application_state.resolved_build_snapshot().build_fingerprint == preview.resolved_build.build_fingerprint, "transferred build survives reload")
		_expect(_reward(slot, preview.effect) == drop, "only the replacement carries the effect")
		_expect(game.route_snapshots.reward_previews(receipt).is_empty(),"receipt lost its old transfer option")
		_expect(not game.application_state.move_effect(drop, worn, true).ok, "reject stale transfer")
		_expect(game.application_state.move_effect(worn, drop, true).ok, "reverse transfer")
		_expect(game.application_state.profile.inventory.equipment == profile.inventory.equipment, "exact restoration")


func _colossus_with_starter() -> Dictionary:
	_boot()
	if not _fresh_save():
		return {}
	for id in CHAPTER:
		_play(id)
	var starter := _resolved("boss baseline")
	_expect_reading(starter, 0.31, 0.31, "convergent")
	var result: Dictionary = _play(COLOSSUS)
	_expect(last_combat_build == String(starter.build_fingerprint),
		"baseline fought with the fixed starter")
	game.free()
	return result


func _boss_room(result: Dictionary) -> Dictionary:
	var rooms: Array = result.get("room_results", [])
	return (rooms.back() as Dictionary).duplicate(true) if not rooms.is_empty() else {}


func _boot() -> void:
	game = Root.instantiate()
	if saved_dir.is_empty():
		saved_dir = "user://self-found-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	game.save_directory_path = saved_dir
	game.playtest_logging_enabled = false
	game.initialize(PackedStringArray(["--game-flow-smoke", "--presentation-off"]))
	root.add_child(game)


func _fresh_save() -> bool:
	game.start_new_game("ranger")
	if not _expect(game.current_screen is Room, "a new profile opens on the shipped drill"):
		return false
	var drill = game.current_screen
	drill.set_process(false)
	for step in range(45):
		if step == 0:
			_key(KEY_D, true)
		if step == 10:
			_key(KEY_D, false)
		if step == 11:
			_key(KEY_SHIFT, true)
		if step == 12:
			_key(KEY_SHIFT, false)
		if step == 16:
			_key(KEY_SPACE, true)
		drill._process(1.0 / 30)
	_key(KEY_SPACE, false)
	if not _expect(drill.goal.visible, "walk, dodge and one hit complete the drill"):
		return false
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	return _expect(game.current_screen is Town, "the drill leads to Hearthside")


## Persist into the isolated directory, mount a fresh root and continue, so the
## round trip goes through the save codec exactly as a restart does.
func _reload() -> void:
	var saved: Dictionary = game.save_store.save(game.application_state.persistent_payload("base"))
	if not _expect(bool(saved.get("ok", false)), "save after the breakthrough"):
		return
	game.free()
	_boot()
	if game.current_route == "title":
		game.continue_game()
	_expect(game.current_screen is Town, "reload lands in Hearthside")


## The contract board fills its hidden seed field from the same snapshot.
func _board_seed(contract_id: String) -> int:
	for node in game.route_snapshots.campaign_contract_snapshot().get("nodes", []):
		if String(node.get("id", "")) == contract_id and node.has("suggested_seed"):
			return int(node.suggested_seed)
	return int(game.DEFAULT_CONTRACT.seed)


func _play(contract_id: String) -> Dictionary:
	game.open_contract()
	var seed_value := _board_seed(contract_id)
	var launched: Dictionary = game.launch_contract({"contract_id": contract_id, "mode": "Manual", "seed": seed_value})
	if not _expect(bool(launched.get("ok", false)), "launch %s: %s" % [contract_id, launched.get("error", "")]):
		return {}
	var room = game.current_screen.get("_current_runtime")
	if not _expect(room is Room, "a side expedition opens for " + contract_id):
		return {}
	room.set_process(false)
	var sim = room.battle
	var start_tick: int = sim.tick
	for step in range(60000):
		room.step_tick(_manual(sim), false)
		if room.finished:
			break
	if not _expect(game.current_route == "result", "%s settles on the result screen" % contract_id):
		return {}
	var result: Dictionary = game.application_state.last_result
	last_combat_build = sim.build.build_fingerprint
	var rewards: Dictionary = result.get("rewards", {})
	print("FIGHT %-30s seed=%d %s ticks=%d hp=%d/%d tallies+=%s%s" % [
		contract_id, seed_value, result.get("outcome", ""), sim.tick - start_tick, sim.hp, sim.maximum,
		rewards.get("law_tallies_delta", {}),
		" pity=" + String(rewards.get("pity_guarantee_family", "")) if not String(rewards.get("pity_guarantee_family", "")).is_empty() else "",
	])
	_expect(String(result.get("outcome", "")) == "victory", "%s must be won in Manual play" % contract_id)
	game.leave_result()
	return result


## Reads the road like a player: hold fire and the mark, close on the target,
## dodge a telegraphed strike when it is about to land, and collect drops.
func _manual(sim) -> Dictionary:
	var action := {"attack": true, "mark": true, "move": 0}
	var target: Dictionary = sim.target()
	if not target.is_empty() and absf(target.x - sim.x) > sim.stats.d * 0.8:
		action.move = signf(target.x - sim.x)
	for strike in sim.attacks:
		if strike.due - sim.tick <= 2 and absf(sim.x - strike.x) < strike.radius + 4 and strike.kind != "contact":
			action.dodge = true
			action.move = 1 if sim.x < sim.LENGTH / 2 else -1
	if sim.expedition != null and sim.expedition.traveling and sim.hp < sim.maximum * 0.8:
		action.pickup = true
	if sim.outcome == "victory" and not sim.drops.is_empty():
		action.move = signf(sim.drops[0].position.x - sim.x)
		action.pickup = true
	return action


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _resolved(step: String) -> Dictionary:
	var resolved: Dictionary = game.application_state.resolved_build_snapshot()
	if _expect(bool(resolved.get("ok", false)), "the active build resolves after %s" % step):
		print("BUILD %-34s p=%.4f R=%.4f g=%d %s runes=%s laws=%s" % [
			step, float(resolved.final_parameters.p), float(resolved.R), int(resolved.generation_count),
			resolved.growth_classification, resolved.rune_ids, resolved.law_ids,
		])
	return resolved


func _train(step: String) -> Dictionary:
	game.open_facility("training")
	var trial: Dictionary = game.request_facility_action("training", "run_training_trial", {})
	game.leave_facility()
	if not _expect(bool(trial.get("ok", false)), "training trial after %s: %s" % [step, trial.get("error", "")]):
		return {}
	var report: Dictionary = trial.report
	print("TRAIN %-34s %s" % [step, report.get("report", "")])
	return report


func _expect_reading(reading: Dictionary, p: float, r: float, state: String) -> bool:
	if not _expect(not reading.is_empty(), "expected a training report or build snapshot"):
		return false
	return _expect(absf(float(reading.get("p", reading.get("final_parameters", {}).get("p", 0.0))) - p) < 0.0005
		and absf(float(reading.R) - r) < 0.0005 and String(reading.get("state", reading.get("growth_classification", ""))) == state,
		"expected p=%.2f R=%.2f %s, got p=%s R=%s %s" % [
			p, r, state, reading.get("p", reading.get("final_parameters", {}).get("p")), reading.R,
			reading.get("state", reading.get("growth_classification", "")),
		])


func _equip(instance_id: String, step: String) -> void:
	if not _expect(not instance_id.is_empty(), "the equipment for '%s' was never found in the inventory" % step):
		return
	game.open_facility("loadout")
	var changed: Dictionary = game.request_facility_action("loadout", "equip_item", {"instance_id": instance_id})
	game.leave_facility()
	_expect(bool(changed.get("ok", false)), "equip %s: %s" % [step, changed.get("error", "")])


func _salvage_unusable(operation: String, wanted: int) -> void:
	# Keep the equipped items and anything that carries a rune or a Law.
	var profile: Dictionary = game.application_state.profile
	var worn: Array = (profile.active_build.equipped_item_ids as Dictionary).values()
	game.open_facility("loadout")
	for item_value in profile.inventory.equipment:
		if int(game.application_state.profile.resources.law_tallies.get(operation, 0)) >= wanted:
			break
		var item: Dictionary = item_value
		if String(item.slot) not in ["gloves", "ring_1"] or not String(item.rune_id).is_empty() or not String(item.law_id).is_empty():
			continue
		if String(item.instance_id) in worn:
			continue
		if String(game.application_state.salvage_item_preview(String(item.instance_id)).get("operation", "")) != operation:
			continue
		var salvaged: Dictionary = game.request_facility_action("loadout", "salvage_item", {"instance_id": item.instance_id})
		_expect(bool(salvaged.get("ok", false)) and String(salvaged.get("operation", "")) == operation, "salvage for %s: %s" % [operation, salvaged.get("error", "")])
	game.leave_facility()
	_expect(int(game.application_state.profile.resources.law_tallies.get(operation, 0)) >= wanted,
		"salvaging unusable drops must fund %d %s Law Tokens, have %s" % [wanted, operation, _tallies()])


func _forge(instance_id: String, operation: String, family_id: String, tier: int, cost: int, step: String) -> void:
	if not _expect(not instance_id.is_empty(), "the forge target for '%s' was never found" % step):
		return
	game.open_facility("forge")
	var snapshot: Dictionary = game.application_state.forge_snapshot()
	var changed: Dictionary = game.request_facility_action("forge", "select_forge_item", {"instance_id": instance_id, "revision": int(snapshot.revision)})
	if _expect(bool(changed.get("ok", false)), "select forge target for %s: %s" % [step, changed.get("error", "")]):
		snapshot = game.application_state.forge_snapshot()
		changed = game.request_facility_action("forge", "select_forge_operation", {"operation": operation, "revision": int(snapshot.revision)})
		if _expect(bool(changed.get("ok", false)), "select %s for %s: %s" % [operation, step, changed.get("error", "")]):
			snapshot = game.application_state.forge_snapshot()
			changed = game.request_facility_action("forge", "forge_reveal", {"limit": 8, "revision": int(snapshot.revision)})
			_expect(bool(changed.get("ok", false)), "forecast %s for %s: %s" % [operation, step, changed.get("error", "")])
	var session: Dictionary = game.application_state.forge_snapshot().get("session", {})
	var candidate := {}
	while not session.is_empty():
		for value in session.get("candidates", []):
			var entry: Dictionary = value
			if String(entry.family_id) == family_id and int(entry.tier) == tier:
				candidate = entry
		if not candidate.is_empty() or not bool(session.get("has_more", false)):
			break
		var previous_count: int = session.get("candidates", []).size()
		changed = game.request_facility_action("forge", "forge_reveal_more", {"session_id": String(session.session_id), "limit": 8})
		session = game.application_state.forge_snapshot().get("session", {})
		if not _expect(changed.get("ok", false) and session.get("candidates", []).size() > previous_count, "forge preview made no progress"):
			break
	if candidate.is_empty():
		if not session.is_empty():
			game.request_facility_action("forge", "forge_cancel", {"session_id": String(session.session_id)})
		game.leave_facility()
		_expect(false, "no %s forecast offers %s tier %d for %s" % [operation, family_id, tier, step])
		return
	changed = game.request_facility_action("forge", "forge_select_candidate", {"session_id": String(session.session_id), "candidate_id": String(candidate.candidate_id)})
	if _expect(bool(changed.get("ok", false)), "select the forecast for %s: %s" % [step, changed.get("error", "")]):
		var crossing := operation == "refine" and family_id == CONTINUATION and tier == 4
		var header := game.current_screen.find_child("GrowthChange", true, false) as Control
		_expect(header and not header.visible, "selecting a forecast must never announce a change in worn gear")
		if crossing:
			var word := game.current_screen.find_child("ForgeAffixChange", true, false) as Label
			_expect(word and word.text.contains("of Echoes") and word.text.count("Chain Chance") == 1, "refine identifies the suffix without repeating the stat")
		changed = game.request_facility_action("forge", "forge_commit", {"session_id": String(session.session_id)})
		if _expect(bool(changed.get("ok", false)), "commit %s: %s" % [step, changed.get("error", "")]):
			_expect(header and header.visible == crossing, "a new growth state must be shown only when earned")
			if crossing and header:
				for reading in ["Fading","Exponential","0.98","1.04","Est. hits per shot","42.51","972.87","×22.88"]:
					_expect(header.accessibility_name.contains(reading), "confirmed first crossing lacks " + reading)
			print("FORGE %-34s %s %s tier %d for %d %s Law Tokens" % [step, operation, family_id, tier, int(changed.get("cost", 0)), operation])
			_expect(int(changed.get("cost", -1)) == cost, "%s costs %d %s Law Tokens, paid %d" % [step, cost, operation, int(changed.get("cost", -1))])
	game.leave_facility()


func _talent(id: String) -> void:
	game.open_character()
	var changed: Dictionary = game.change_character_talent("allocate", id)
	game.close_adventure_page()
	_expect(bool(changed.get("ok", false)), "allocate %s: %s" % [id, changed.get("details", changed.get("error", ""))])


func _tallies() -> Dictionary:
	return (game.application_state.profile.resources.law_tallies as Dictionary).duplicate(true)


## A campaign reward: the only gloves that carry the rune, the only ring that
## carries the law.
func _reward(slot: String, feature_id: String) -> String:
	for item_value in game.application_state.profile.inventory.equipment:
		var item: Dictionary = item_value
		if String(item.slot) == slot and (String(item.rune_id) == feature_id or String(item.law_id) == feature_id):
			return String(item.instance_id)
	return ""


## A settled drop in the given slot with exactly these affixes ([family, tier]).
func _owned(slot: String, affixes: Array) -> String:
	for item_value in game.application_state.profile.inventory.equipment:
		var item: Dictionary = item_value
		if String(item.slot) != slot or String(item.source.type) != "campaign_drop":
			continue
		var found: Array = []
		for affix in item.affixes:
			found.append([String(affix.family_id), int(affix.tier)])
		var wanted: Array = affixes.duplicate()
		found.sort()
		wanted.sort()
		if found == wanted:
			return String(item.instance_id)
	return ""


func _expect(condition: bool, message: String) -> bool:
	Assert.expect(condition, message, failures)
	return condition