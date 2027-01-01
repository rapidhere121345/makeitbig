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
var target := ""
var found_id := ""
var growth_change := ""
var _find_at_return := {}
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

func start(id: String, count: int, seek: bool, goal := "piercing_continuation") -> bool:
	if active() or _host.current_route != "immortality" or count not in [0,1,3]:
		return false
	var profile: Dictionary = _host.application_state.profile
	if seek and not Roads.can_seek(profile,goal):
		return false
	if not Roads.can_patrol(profile, id) or not _host.side_view:
		return false
	road = id
	limit = count
	until_found = seek
	target = goal if seek else ""
	found_id = ""
	growth_change = ""
	_find_at_return = {}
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
		"target":target, "found_id":found_id, "growth_change":growth_change, "find":_find_at_return.duplicate(true),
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
	elif until_found and _locate(drops):
		reason = "Tier III+ Chain Chance found!" if target == "piercing_continuation" else "Patrol found a match."
	elif limit > 0 and cleared >= limit:
		reason = "Patrol complete."
	else:
		_depart()
	_host.refresh_patrol(true)


func _locate(drops: Array) -> bool:
	# Compare against what the player wears at settlement. Only the first
	# matching tier is needed. For growth, keep the best item in this haul.
	var best_r := 0.0
	var best_hits: BigValue
	for item: Dictionary in drops:
		if target not in ["growth","hits"]:
			if Roads.is_find(item,target):
				found_id = item.instance_id
				_find_at_return = {"item":item.duplicate(true)}
				return true
			continue
		var preview: Dictionary = _host.application_state.preview_equip_item(item.instance_id)
		if not preview.ok:
			continue
		var now: Dictionary = preview.current_resolved
		var next: Dictionary = preview.resolved_build
		var before := float(now.R)
		var after := float(next.R)
		if target == "growth":
			if after <= maxf(best_r,before) or is_equal_approx(before,after):
				continue
			best_r = after
		else:
			if not Roads.raises_hits(now,next):
				continue
			var hits := Roads.shot_value(next)
			if best_hits != null and hits.compare(best_hits)<=0:
				continue
			best_hits = hits
		found_id = item.instance_id
		growth_change = "R  "+String.num(before,4)
		if not is_equal_approx(before,after):
			growth_change += " → "+String.num(after,4)
		_find_at_return = {"item":item.duplicate(true),"before":_forecast(now),"after":_forecast(next)}
	return not found_id.is_empty()


## Small, transient estimates. No borrowed build dictionaries in the
## receipt. Inspection still previews the item with the latest equipment.
static func _forecast(build: Dictionary) -> Dictionary:
	return {"generation_count":build.generation_count,"total_events":build.total_events.duplicate()}
