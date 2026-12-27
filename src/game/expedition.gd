extends RefCounted
## One journey, one world coordinate and one encounter stream. Authored objectives
## are the last encounters of each reward interval. Travel never costs a cooldown
## reset or requires acknowledging a screen.
const MELEE := "melee_pursuer"
const RAIDER := "charging_raider"
const ARCHER := "fan_ranged"
const FIRST_HUNT := "mainline_01_first_hunt"
const ROUTES := ["snowbound_road", "river_crossing", "ruined_village", "quarry_pass"]
const PACKS := 18
const SHRINE_REACH := 86.0
const CHARGE_COUNT := 3
const MIGHT := 1.4

var rng := RandomNumberGenerator.new()
var cleared := 0
var total := 0
var leg_size := 0
var leg_cleared := 0
var leg_start_tick := 0
var encounter_tick := 0
var next_x := 0.0
var traveling := false
var shrine_x := INF
var treasure := false
var charges := 0
var rare := false
var layout := ""
var destination := ""
var blend := 0.0
var _leg_layouts: Array[String] = []
var _detours: Array = []
var _crossing_start := 0.0
var _frontier := 0.0


func begin_leg(sim) -> void:
	var index := int(sim.config.room_index)
	var rooms: Array = sim.config.room_plan.rooms
	if index == 0:
		rng.seed = int(sim.config.seed) ^ String(sim.config.contract_id).hash()
		total = PACKS + (2 if rooms.back().is_boss else 0)
		_detours = ROUTES.duplicate()
		for region in rooms:
			_detours.erase(region.layout_id)
	var stretches := rooms.size() - int(rooms.back().is_boss)
	if sim.boss_room:
		leg_size = 1
	else:
		var packs := total - int(rooms.back().is_boss)
		leg_size = packs / stretches + int(index < packs % stretches)
	leg_start_tick = sim.tick
	leg_cleared = 0
	var end_layout := String(sim.room.layout_id)
	_leg_layouts = [end_layout]
	# Visit unused scenery on the way, without circling back after each stop.
	if leg_size > 1 and not _detours.is_empty():
		var via: String = _detours.pop_at(rng.randi_range(0, _detours.size()-1))
		if index == 0:
			_leg_layouts.append(via)
		else:
			_leg_layouts.push_front(via)
	if index == 0:
		layout = _leg_layouts[0]
		destination = layout
		_frontier = sim.x
		next_x = sim.x
	else:
		_depart(sim)


func finale() -> bool:
	return leg_cleared == leg_size - 1


func near_shrine(x: float) -> bool:
	return traveling and absf(x - shrine_x) <= SHRINE_REACH


func _first_hunt(sim) -> bool:
	return String(sim.config.contract_id) == FIRST_HUNT


func _apply_first_hunt_pack(kinds: Array) -> void:
	# Introduce charge and fan separately. Later groups ask for both.
	var roles: Array = [[RAIDER], [ARCHER], [MELEE], [ARCHER], [RAIDER], [RAIDER, ARCHER]]
	var index := cleared-2 if cleared < 4 else 2 + (cleared-4)%4
	var front: Array = roles[index]
	for i in kinds.size():
		if i < front.size():
			kinds[i] = front[i]
		elif kinds[i] in front:
			kinds[i] = MELEE


func _depart(sim) -> void:
	traveling = true
	_crossing_start = sim.x
	_frontier = maxf(_frontier, sim.x)
	var gap := rng.randi_range(360, 500)
	var part := mini(_leg_layouts.size()-1, leg_cleared * _leg_layouts.size() / leg_size)
	destination = _leg_layouts[part]
	blend = 0.0
	treasure = rare or rng.randf() < 0.16
	shrine_x = sim.x + 168.0 if treasure or cleared % 3 == 0 or sim.boss_room else INF
	if _first_hunt(sim) and not is_finite(shrine_x) and sim.drops.is_empty():
		gap = 350 + roundi((gap - 360) * 40.0 / 140.0)
	next_x = _frontier + gap
	_frontier = next_x


func prepare_encounter(sim) -> void:
	traveling = false
	layout = destination
	blend = 0.0
	encounter_tick = sim.tick
	rare = not finale() and leg_cleared > 0 and (cleared % 5 == 3 or rng.randf() < 0.10)
	if finale():
		return
	var roster: Array = sim.room.enemy_ids
	var kinds: Array = []
	# Fewer, denser packs: two foes to open, then three or four with a mixed
	# front line. A rare pack trades a body for its elite leader.
	var count := 2
	if cleared >= 2:
		count = 3 if cleared % 3 == 0 else rng.randi_range(3, 4)
	if rare:
		count = 3
	for i in count:
		var kind: String = roster[rng.randi_range(0, roster.size()-1)]
		if i > 0 and kind != MELEE and kind in kinds:
			kind = MELEE
		kinds.append(kind)
	var pick := -1
	if cleared > 2 and cleared % 3 == 1:
		pick = rng.randi_range(0, 1)
	if _first_hunt(sim):
		if cleared >= 2:
			_apply_first_hunt_pack(kinds)
	elif pick >= 0:
		kinds[0] = RAIDER if pick else ARCHER
	sim.waves.append({"kinds": kinds, "delay": 0})


func spawn_offset(i: int) -> float:
	if cleared == 0:
		return 205.0 + 63.0 * i
	if i == 1 and cleared % 4 == 3:
		return -330.0
	return 302.0 + 59.0 * i + rng.randi_range(-12, 18)


func cleared_pack(sim) -> bool:
	# A small recovery on the road offsets attrition. Shrines provide the
	# larger heal, or an offensive choice that expires within the run.
	var boundary := finale()
	cleared += 1
	leg_cleared += 1
	charges = maxi(0, charges - 1)
	if cleared < total:
		sim.hp = minf(sim.maximum, sim.hp + ceilf(sim.maximum * 0.12))
	if not boundary:
		_depart(sim)
	return boundary


func advance(sim, action: Dictionary) -> void:
	if is_finite(shrine_x):
		var take: bool = bool(action.get("pickup", false)) and sim.pickup_in_reach().is_empty()
		if near_shrine(sim.x) and (take or sim.auto or sim.smoke_driver):
			var heal: bool = take if not (sim.auto or sim.smoke_driver) else sim.hp < sim.maximum * 0.76
			_claim(sim, heal)
		elif sim.x > shrine_x + SHRINE_REACH:
			_claim(sim, false)
	if destination != layout:
		blend = smoothstep(_crossing_start, next_x - 90.0, sim.x)
	if sim.x >= next_x:
		prepare_encounter(sim)


func _claim(sim, heal: bool) -> void:
	if heal or treasure:
		var before: float = sim.hp
		sim.hp = minf(sim.maximum, sim.hp + ceilf(sim.maximum * 0.40))
		if sim.hp > before:
			sim.show_recovery("+%d" % roundi(sim.hp - before))
	if not heal or treasure:
		charges = CHARGE_COUNT
		sim.show_recovery("+40%", true)
	shrine_x = INF
