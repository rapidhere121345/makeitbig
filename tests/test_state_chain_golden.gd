extends SceneTree
## Per-tick authoritative state golden. Runs fixed rooms headless (presentation
## off) in Auto and Manual mode and chains CombatStateSnapshotBuilder's state
## hash over every committed tick. The chains are pinned: they were identical
## before the room session redesign (bff166a) and after it, so any change to
## what the fixed tick computes, or to the hashed state, fails here even when
## the room outcome (the auto-smoke replay hash) stays the same.
##
## Update a pinned chain only for an intended gameplay or state-hash change,
## and say so in the commit.
##   godot --headless --path . --script res://tests/test_state_chain_golden.gd

const Builder := preload("res://src/game/combat_state_snapshot_builder.gd")
const Runtime := preload("res://src/game/combat_room_runtime.gd")
const Items := preload("res://src/content/early_item_registry.gd")
const Resolver := preload("res://src/systems/build_resolver.gd")
const Content := preload("res://src/content/content_registry.gd")
const ProxyBuild := preload("res://src/systems/proxy_build.gd")

const MAX_TICKS := 4000
const ROOMS := [
	{"room_id": "probe.mixed", "layout_id": "corridor", "objective_id": "clear", "hazard_ids": ["moving_fireline"], "enemy_ids": ["melee_pursuer", "fan_ranged", "charging_raider"], "elite_rule_ids": [], "boss_id": "", "drop_tags": ["equipment_general", "inscribe_tally"]},
	{"room_id": "probe.elite", "layout_id": "rectangle_arena", "objective_id": "hunt_elite", "hazard_ids": [], "enemy_ids": ["melee_pursuer"], "elite_rule_ids": ["periodic_barrier", "summon_reinforcements"], "boss_id": "", "drop_tags": []},
	{"room_id": "probe.boss", "layout_id": "rectangle_arena", "objective_id": "hunt_elite", "hazard_ids": ["moving_fireline"], "enemy_ids": [], "elite_rule_ids": [], "boss_id": "threshold_colossus", "drop_tags": ["proxy_core_fixed"]},
]
## room_id/mode -> [ticks, battle_over, battle_victory, chain]
## Each tick includes authored item and preset text. The Split Shot and
## Shared Prey copy changes only that digest. Substituting the previous
## digest recovered all six prior chains across 5,846 ticks. See
## docs/playtest/NORTHSTAR_20261231.md for the verification.
const EXPECTED := {
	"probe.mixed/Auto": [44, true, true, "bf9f7ebfe6277552c2abc49b2cfa3102859faae57689c4bd13d71c0ec90bd0ca"],
	"probe.mixed/Manual": [263, true, false, "68d75a0fe83aabe5879273a450cba2177fa7f0fd17da8b72c0f081e059f15c0c"],
	"probe.elite/Auto": [66, true, true, "a693abf14ea55070c0e0d05a21a3389f5fdc79a8b5b5ce3486731791b8004ea4"],
	"probe.elite/Manual": [542, true, false, "fdc2916dc09b03f374619c2b5950054be96d1a5b7862b34f927001439f965205"],
	"probe.boss/Auto": [931, true, false, "87376f6402ec3f446bac52c7d5bf6bb9594d285b9e4fca8c7b8d594543fe4348"],
	"probe.boss/Manual": [4000, false, false, "1b124ab76e4777ab9e764bc502207a7297cb0cd27c517161b1b0481b36ef6e48"],
}

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var items = Items.new()
	var item_errors: Array = items.load_all()
	var content = Content.new()
	var content_errors: Array = content.load_all()
	if not item_errors.is_empty() or not content_errors.is_empty():
		failures.append("content failed to load: %s %s" % [str(item_errors), str(content_errors)])
		_finish()
		return
	var compiled: Dictionary = ProxyBuild.compile({"cores": ["near_enemy_horizon", "direct_gait", "single_key_execution", "short_trace_memory"]}, content.cores)
	var proxy: Dictionary = compiled.get("value", {})
	var build: Dictionary = Resolver.new(items).resolve_fixture("calibration_convergent")
	if not bool(compiled.get("ok", false)) or not bool(build.get("ok", false)):
		failures.append("fixture builds failed to resolve")
		_finish()
		return
	for room: Dictionary in ROOMS:
		for mode: String in ["Auto", "Manual"]:
			_check_room(room, build, proxy, mode)
	_finish()


func _check_room(room: Dictionary, build: Dictionary, proxy: Dictionary, mode: String) -> void:
	var key := "%s/%s" % [room.room_id, mode]
	var runtime = Runtime.new()
	root.add_child(runtime)
	runtime.set_process(false)
	var started: Dictionary = runtime.start_session({
		"contract_id": "probe.contract", "mode": mode, "preset_id": String(build.get("growth_classification", "convergent")),
		"seed": 52969, "room_index": 0, "room_count": 1, "presentation_enabled": false, "room": room.duplicate(true),
		"framework_context": {"contract_wins": 3, "active_build": {"skills": ["piercing_arrow", "hunter_mark", "dash"]}, "resolved_build": build, "resolved_proxy_build": proxy},
	})
	if not bool(started.get("ok", false)):
		failures.append("%s: room failed to start: %s" % [key, str(started)])
		root.remove_child(runtime)
		runtime.free()
		return
	var arena = runtime.get("room_instance")
	arena.set_process(false)
	var chain := Builder.hash_runtime(arena, "probe")
	var ticks := 0
	while ticks < MAX_TICKS and not bool(arena.session.is_battle_over()):
		arena.step_tick()
		ticks += 1
		chain = (chain + Builder.hash_runtime(arena, "probe")).sha256_text()
	var actual := [ticks, bool(arena.session.is_battle_over()), bool(arena.session.is_battle_victory()), chain]
	if actual != EXPECTED[key]:
		failures.append("%s: state chain changed: expected %s, got %s" % [key, str(EXPECTED[key]), str(actual)])
	root.remove_child(runtime)
	runtime.free()


func _finish() -> void:
	for message in failures:
		printerr(message)
	print("STATE_CHAIN_GOLDEN ", "pass" if failures.is_empty() else "fail", " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
