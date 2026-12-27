extends RefCounted
## A patrol owns an isolated combat snapshot. Its only write to the live
## profile is the ordinary settlement at the end of a whole contract.
const Runner := preload("res://src/game/contract_run_controller.gd")
const Room := preload("res://src/game/side_room.gd")
const Roads := preload("res://src/systems/farther_along.gd")
var runner: Runner
var room: Room
var road := ""
var limit := 0
var until_found := false
var cleared := 0
var items := 0
var peak := 0
var last_trace := {}
var reason := ""
var _elapsed := 0.0
var _host: GameRoot

func _init(host: GameRoot) -> void:
	_host = host

func active() -> bool:
	return is_instance_valid(runner)

func start(id: String, count: int, seek: bool) -> bool:
	if active() or _host.current_route != "immortality" or count not in [0,1,3]:
		return false
	var profile: Dictionary = _host.application_state.profile
	if not Roads.can_patrol(profile, id) or not _host.side_view:
		return false
	road = id
	limit = count
	until_found = seek
	cleared = 0
	items = 0
	peak = 0
	last_trace = {}
	_elapsed = 0.0
	return _depart()

func _depart() -> bool:
	var counts: Dictionary = _host.application_state.profile.progression.repeatable_completion_counts
	var plan := _host.contract_flow.plan_run({"contract_id": road, "mode": "Auto", "seed": 52969 + int(counts.get(road, 0))})
	reason = "Check your proxy and equipment."
	if not plan.ok:
		return false
	plan.config.presentation_enabled = false
	runner = Runner.new()
	# GameRoot supplies the only clock. No rendering, inputs or offline ticks.
	runner.process_mode = Node.PROCESS_MODE_DISABLED
	_host.add_child(runner)
	room = Room.new()
	runner.room_runtime_factory = func(): return room
	runner.completed.connect(_settle)
	if not runner.start_session(plan.config).ok:
		if not room.get_parent() and not room.is_queued_for_deletion():
			room.free()
		stop(reason)
		return false
	reason = ""
	return true

func advance(delta: float) -> void:
	if not active():
		return
	_elapsed += clampf(delta, 0, 0.25)
	while _elapsed >= 1.0 / 30.0 and active():
		_elapsed -= 1.0 / 30.0
		var packs: int = room.battle.expedition.cleared
		room.step_tick({}, false)
		if active() and packs != room.battle.expedition.cleared:
			_host.refresh_patrol()
		if active() and room.battle.tick >= 30 * 900:
			stop("Hunt stalled. Check your build.")

func stop(message := "Patrol stopped.") -> void:
	if active():
		runner.queue_free()
	runner = null
	room = null
	reason = message

func snapshot() -> Dictionary:
	return {"active":active(), "road":road, "reason":reason, "limit":limit, "seek":until_found,
		"cleared":cleared, "items":items, "peak":peak, "last_trace":last_trace.duplicate(),
		"packs":room.battle.expedition.cleared if active() else 0,
		"total":room.battle.expedition.total if active() else 0}


func _settle(result: Dictionary) -> void:
	var config := runner.current_config
	stop("Patrol interrupted.")
	if result.outcome not in ["victory","defeat"]:
		return
	var state = _host.application_state
	if not state.prepare_contract(config).ok or not state.begin_session().ok:
		return
	var receipt: Dictionary = state.complete_session(result)
	if not receipt.ok:
		state.abandon_session()
		return
	var drops: Array = receipt.result.rewards.equipment_drops
	items += drops.size()
	last_trace = receipt.result.get("arrow_run", {}).duplicate()
	peak = maxi(peak, int(last_trace.get("peak", 0)))
	if result.outcome == "victory":
		cleared += 1
	if _host.persist("saved","base") != "saved":
		reason = "Save failed. Patrol paused."
	elif result.outcome != "victory":
		reason = "Defeat. Try a different build."
	elif until_found and drops.any(Roads.is_find):
		reason = "Tier III+ continuation found!"
	elif limit > 0 and cleared >= limit:
		reason = "Patrol complete."
	else:
		_depart()
	_host.refresh_patrol(true)
