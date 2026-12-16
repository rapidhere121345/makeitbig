extends RefCounted
## One world unit is two logical screen pixels. Positions, collision, windups
## and pickups all share the same horizontal axis and 30 Hz clock.
const Skills := preload("res://src/content/ranger_skill_rules.gd")
const Profiles := preload("res://src/content/early_enemy_profile_registry.gd")
const Loot := preload("res://src/game/combat_room_loot.gd")
const Items := preload("res://src/content/early_item_registry.gd")
const Director := preload("res://src/game/encounter_director.gd")
const Result := preload("res://src/game/combat_room_result.gd")
const Build := preload("res://src/game/application/build_resolution.gd")
const RATE := Skills.TICKS_PER_SECOND
const LENGTH := 940.0
const EDGE := 32.0
const CHARGE_STEP := 26.0
const CHARGE_RADIUS := 28.0
const WALK_STEP := 138.0 / RATE
const BOSS := "threshold_colossus"
const ACTIONS := {"melee_pursuer":"contact", "fan_ranged":"fan", "charging_raider":"charge"}
const LABELS := {"melee_pursuer":"Melee Pursuer", "fan_ranged":"Fan Ranged", "charging_raider":"Charging Raider", BOSS:"Threshold Colossus"}
const WINDUPS := ["slam", "sweep", "lane"]

class Placement extends RoomLootPlacementPort:
	func is_position_clear(position: Vector2, radius: float) -> bool:
		return position.is_finite() and position.y == 0 and position.x >= radius and position.x <= LENGTH - radius

var config: Dictionary
var room: Dictionary
var build: Dictionary
var stats: Dictionary
var talents: Dictionary
var skills: Array
var profiles := Profiles.new()
var loot := Loot.new()
var tick := 0
var x := 410.0
var facing := 1
var moving := false
var hp := 0.0
var maximum := 0.0
var auto := false
var smoke_driver := false
var band := 0.0
var prioritise := false
var rng := RandomNumberGenerator.new()
var foes: Array[Dictionary] = []
var waves: Array = []
var next_wave := -1
var last_id := 0
var attacks: Array[Dictionary] = []
var arrows: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var sounds: Array[Dictionary] = []
var drops: Array = []
var counters := {"attack":0, "dodge":0, "dash":0, "mark":0}
var pending := {}
var mobility := ""
var motion_left := 0
var velocity := 0.0
var aim_id := 0
var draw_id := 0
var release_tick := 0
var last_shot_tick := -100
var marked := 0
var mark_end := 0
var rhythm := 0
var first_critical := true
var reserve := 0.0
var shots := 0
var hits := 0
var defeated := 0
var last_damage := -100
var damage_source := ""
var outcome := ""
var end_tick := 0
var boss_room := false
var event_id := 0
var loot_queued := false
var bonus_time := false

func start(data: Dictionary) -> Dictionary:
	config = data.duplicate(true)
	room = config.get("room", {})
	var context: Dictionary = config.get("framework_context", {})
	build = context.get("resolved_build", {})
	if not Build.is_valid_resolved_build(build) or config.get("mode") not in ["Manual", "Auto"]:
		return {"ok":false, "error":"invalid_side_session"}
	if not Director.validate_room(room, preload("res://src/runtime/world/room_catalog.gd").new()).is_empty() or not profiles.load_all().is_empty():
		return {"ok":false, "error":"invalid_room"}
	config.resolved_build = build
	stats = build.final_parameters
	talents = build.get("talent_capabilities", {})
	skills = context.active_build.get("skills", [])
	maximum = float(stats.max_health)
	hp = maximum
	auto = config.mode == "Auto"
	smoke_driver = bool(config.get("automation_smoke",false))
	if auto:
		var proxy: Dictionary = context.get("resolved_proxy_build", {})
		if proxy.is_empty():
			return {"ok":false, "error":"invalid_resolved_proxy_build"}
		for core in proxy.get("cores", []):
			if core.behavior_id == "distance_keeping_gait":
				band = {"near":0.34, "mid":0.57, "far":0.78}[core.settings.distance_band]
			if core.behavior_id == "marking_prism":
				prioritise = true
	var seed_value := int(config.get("seed", 1))
	rng.seed = seed_value + int(config.get("room_index", 0)) * 101
	if room.has("loot_slots"):
		var items := Items.new()
		if not items.load_all().is_empty():
			return {"ok":false, "error":"loot_item_registry_unavailable"}
		var loaded := loot.configure(room, room.room_id, seed_value, items, Placement.new())
		if not loaded.ok:
			return loaded
	boss_room = room.get("boss_id", "") == BOSS
	var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/rooms/combat/encounter_waves.json"))
	for wave in authored.rooms.get(room.room_id, {}).get("waves", []):
		var kinds := []
		for spawn in wave.spawns:
			for _index in int(spawn.count):
				kinds.append(spawn.archetype_id)
		waves.append({"kinds":kinds, "delay":int(wave.next_wave_delay_ticks)})
	if waves.is_empty():
		waves.append({"kinds":[BOSS] if boss_room else room.enemy_ids, "delay":0})
	_spawn_wave()
	return {"ok":true}

var wave_delay := 0
func _spawn_wave() -> void:
	var wave: Dictionary = waves.pop_front()
	wave_delay = wave.delay
	next_wave = -1
	for i in wave.kinds.size():
		var offset: float = [183.0, -218.0, 277.0][i % 3] + floori(i / 3.0) * 48
		if x < 180.0 or x > LENGTH - 180.0:
			offset = (1 if x < 180 else -1) * (154 + i * 60)
		_spawn(wave.kinds[i], x + offset, i == 0 and not room.elite_rule_ids.is_empty())

func _spawn(kind: String, at: float, elite: bool) -> void:
	last_id += 1
	var boss := kind == BOSS
	var profile = null if boss else profiles.resolve(kind).value
	var health: float = 54000.0 if boss else profile.resolved_health(elite)
	foes.append({"id":last_id, "kind":kind, "x":clampf(at, EDGE, LENGTH-EDGE), "dir":-1 if at>x else 1,
		"hp":health, "max":health, "profile":profile, "elite":elite, "boss":boss, "phase":1,
		"next":tick + (26 if boss else 9), "cycle":0, "action":"", "until":0, "flash":0, "moving":false,
		"charge_end":0, "charge_to":0.0, "summoned":false, "hit":false})

func by_id(id: int) -> Dictionary:
	for foe in foes:
		if foe.id == id and foe.hp > 0:
			return foe
	return {}

func target() -> Dictionary:
	var best := {}
	var score := INF
	for foe in foes:
		if foe.hp <= 0:
			continue
		var distance := absf(foe.x - x)
		if distance <= float(stats.d):
			if foe.id == aim_id or (aim_id == 0 and foe.id == marked):
				return foe
			if auto and prioritise and (foe.elite or foe.kind == "fan_ranged"):
				distance -= LENGTH
		if distance < score:
			best = foe
			score = distance
	return best

func shielded(foe: Dictionary) -> bool:
	return foe.elite and "periodic_barrier" in room.elite_rule_ids and tick % Director.ELITE_BARRIER_PERIOD_TICKS < Director.ELITE_BARRIER_ACTIVE_TICKS

func _auto_intent() -> Dictionary:
	var action := {}
	var t := target()
	if t.is_empty():
		if not drops.is_empty():
			action.move = signf(drops[0].position.x - x)
			action.pickup = true
		return action
	var dx: float = t.x - x
	var dist := absf(dx)
	if dist > stats.d * 0.88:
		action.move = signf(dx)
	elif dist < stats.d * band and x > EDGE+15 and x < LENGTH-EDGE-15:
		action.move = -signf(dx)
	action.attack = true
	action.mark = prioritise
	if motion_left > 0:
		return action
	# A charge warning marks the start of movement, not a damage event.
	# Cross the raider while invulnerable only when its next step can hit.
	for foe in foes:
		if foe.charge_end <= tick or foe.hit:
			continue
		var approaching := move_toward(foe.x, foe.charge_to, CHARGE_STEP)
		if absf(approaching-x) <= CHARGE_RADIUS + WALK_STEP:
			action.dodge = counters.dodge == 0
			action.move = -foe.dir if action.dodge else foe.dir
			return action
	var soonest := 2147483647
	for a in attacks:
		var remaining: int = a.due - tick
		var offset: float = x - a.x
		if a.kind == "charge" or remaining >= soonest or absf(offset) > a.radius + WALK_STEP:
			continue
		if counters.dodge == 0 and remaining > 2:
			continue
		soonest = remaining
		var dir := signf(offset)
		if dir == 0.0:
			dir = -1.0 if x > LENGTH*0.5 else 1.0
		var exit_x: float = a.x + dir * (a.radius + WALK_STEP)
		if exit_x < EDGE or exit_x > LENGTH-EDGE:
			dir = -dir
		action.move = dir
		action.dodge = counters.dodge == 0
	return action

func step(input: Dictionary) -> void:
	if outcome == "defeat" or outcome == "abandoned":
		return
	tick += 1
	# Commit at the next tick boundary, before a new movement input can
	# carry the Ranger beyond a pickup accepted at the edge of its radius.
	if loot_queued:
		loot.process_pickups(tick,hp,Vector2(x,0),outcome!="",outcome=="victory")
		_refresh_drops()
		loot_queued = false
	effects = effects.filter(func(fx): return tick - fx.start < fx.life)
	sounds.clear()
	for key in counters:
		counters[key] = maxi(0, counters[key] - 1)
	if tick >= mark_end or by_id(marked).is_empty():
		marked = 0
	var action := _auto_intent() if auto or smoke_driver else input
	if action.has("aim"):
		aim_id = action.aim
	if by_id(aim_id).is_empty():
		aim_id = 0
	_player(action)
	if outcome == "":
		if tick == next_wave:
			_spawn_wave()
		_flight()
		if room.objective_id == "hunt_elite" and "periodic_barrier" in room.elite_rule_ids and not foes.any(func(f): return f.elite):
			foes.clear()
		if foes.is_empty() and next_wave < 0:
			if waves.is_empty():
				_end("victory")
			else:
				next_wave = tick + maxi(wave_delay, 1)
		if outcome == "":
			_enemies()
			_threats()
			if hp <= 0:
				_end("defeat")
	_pickup(action.get("pickup",false))

func _player(action: Dictionary) -> void:
	var move := clampf(float(action.get("move", 0)), -1.0, 1.0)
	moving = move != 0.0
	if motion_left == 0:
		mobility = ""
	for key in ["dodge", "dash", "attack"]:
		var buffer := Skills.ACTION_INPUT_BUFFER_TICKS if key == "attack" else Skills.MOBILITY_INPUT_BUFFER_TICKS
		if action.get(key, false) and counters[key] <= buffer:
			pending[key] = {"until":tick+buffer, "dir":move}
		if pending.has(key) and pending[key].until < tick:
			pending.erase(key)
	if mobility == "":
		if moving:
			facing = int(signf(move))
		for key in ["dodge","dash"]:
			if not pending.has(key) or counters[key] > 0 or (key == "dash" and not "dash" in skills):
				continue
			var dir := int(signf(pending[key].dir))
			if dir == 0:
				dir = facing
			mobility = key
			pending.erase(key)
			if key == "dodge":
				counters.dodge = maxi(1, roundi(Skills.DODGE_COOLDOWN_TICKS * (1.0 - float(talents.get("dodge_cooldown_reduction",0)))))
				motion_left = Skills.DODGE_DURATION_TICKS
				velocity = dir * Skills.DODGE_SPEED / RATE
				_sound("attack_resolved", "ranger", "avoided")
			else:
				counters.dash = Skills.DASH_COOLDOWN_TICKS
				motion_left = maxi(1,roundi(Skills.DASH_DURATION_TICKS * (1.0 + float(talents.get("dash_duration_multiplier",0)))))
				velocity = dir * Skills.DASH_TOTAL_DISTANCE / motion_left
				rhythm = 3 if rhythm == 2 else 0
			if draw_id != 0:
				draw_id = 0
				counters.attack = 0
			facing = dir
			break
	if motion_left > 0:
		x = clampf(x + velocity, EDGE, LENGTH-EDGE)
		motion_left -= 1
		return
	x = clampf(x + move * WALK_STEP, EDGE, LENGTH-EDGE)
	if outcome != "":
		return
	var t := target()
	if action.get("mark", false) and "hunter_mark" in skills and counters.mark == 0 and not t.is_empty() and absf(t.x - x) <= stats.d * Skills.HUNTER_MARK_RANGE_MULTIPLIER:
		marked = t.id
		mark_end = tick + roundi(Skills.HUNTER_MARK_DURATION_TICKS * (1.0 + float(talents.get("hunter_mark_duration_multiplier", 0))))
		counters.mark = Skills.HUNTER_MARK_COOLDOWN_TICKS
		rhythm = 2 if rhythm == 1 else 0
	if draw_id != 0:
		var locked := by_id(draw_id)
		if locked.is_empty():
			draw_id = 0
			counters.attack = 0
		else:
			facing = 1 if locked.x >= x else -1
			if tick >= release_tick:
				_release(locked)
				draw_id = 0
	if pending.has("attack") and counters.attack == 0 and not t.is_empty() and absf(t.x - x) <= stats.d:
		pending.erase("attack")
		draw_id = t.id
		facing = 1 if t.x >= x else -1
		var delay := Skills.PIERCING_ARROW_WINDUP_TICKS
		if rhythm == 3:
			delay = int(talents.get("three_skill_rhythm_windup_ticks", delay))
		rhythm = 1
		release_tick = tick + delay
		counters.attack = Skills.PIERCING_ARROW_COOLDOWN_TICKS

func _release(foe: Dictionary) -> void:
	last_shot_tick = tick
	shots += 1
	var crit := rng.randf() < float(stats.get("critical_chance", 0.0))
	var payload := float(stats.damage) * (1.5 if crit else 1.0) + reserve
	reserve = 0.0
	var extra := 0
	if crit and first_critical:
		first_critical = false
		extra = int(talents.get("first_critical_bonus_generations", 0))
	arrows.append({"x":x, "target":foe.id, "start":tick, "expiry":tick+roundi(stats.T*RATE),
		"bonus":extra, "damage":payload, "crit":crit, "count":1, "dir":facing})
	_sound("projectile_spawned")

func _flight() -> void:
	var keep: Array[Dictionary] = []
	for arrow in arrows:
		if tick < arrow.start:
			keep.append(arrow)
			continue
		var foe := by_id(arrow.target)
		if foe.is_empty():
			foe = target()
			if foe.is_empty() or absf(foe.x - arrow.x) > stats.d:
				continue
			arrow.target = foe.id
		if tick > arrow.expiry and arrow.bonus <= 0:
			reserve = maxf(reserve, arrow.damage * float(talents.get("expiry_payload_retention",0)))
			continue
		var dx: float = foe.x - arrow.x
		arrow.dir = 1 if dx >= 0 else -1
		var speed: float = stats.v / RATE
		arrow.x = move_toward(arrow.x, foe.x, speed)
		if absf(dx) > speed + (32 if foe.boss else 9):
			keep.append(arrow)
			continue
		if shielded(foe):
			_effect(foe.x, "block", 12)
			_sound("attack_resolved", "", "blocked")
			continue
		var multiplier := Skills.HUNTER_MARK_DAMAGE_MULTIPLIER if foe.id == marked else 1.0
		var amount: float = arrow.damage * multiplier * arrow.count
		foe.hp = maxf(0,foe.hp-amount)
		foe.flash = tick+3
		hits += arrow.count
		_effect(foe.x, "critical" if arrow.crit else "hit", 18, str(roundi(amount)))
		_sound("damage_applied")
		if foe.hp == 0:
			_kill(foe)
		# Equal-position descendants share a flight. Count successful branches
		# separately, so high growth never allocates an exponential sprite tree.
		var count := 0
		for _i in int(arrow.count):
			if rng.randf() < stats.p:
				count += 2 if build.R > stats.p else 1
		if count == 0:
			continue
		var next := {}
		var best_distance := float(stats.d)
		for other in foes:
			var distance := absf(other.x - foe.x)
			if other.id != foe.id and distance <= best_distance:
				next = other
				best_distance = distance
		if next.is_empty() and foe.hp > 0:
			next = foe
		if next.is_empty():
			continue
		if tick > arrow.expiry:
			arrow.bonus -= 1
		arrow.count = mini(128,count)
		arrow.target = next.id
		arrow.x = foe.x
		arrow.start = tick + maxi(1,ceili(stats.turn*RATE))
		if next.id == foe.id:
			# A returning arrow has to cover the build's full generation
			# distance. Repeated contact must not bypass shared flight time.
			arrow.x -= arrow.dir * float(stats.d)
		keep.append(arrow)
	arrows = keep

func _kill(foe: Dictionary) -> void:
	defeated += 1
	foes.erase(foe)
	attacks = attacks.filter(func(a): return a.source != foe.id)
	# Keep only the visual facts needed after the enemy leaves the target list.
	effects.append({"x":foe.x,"kind":"death","start":tick,"life":24 if foe.boss else 14,
		"actor":foe.kind,"facing":foe.dir,"elite":foe.elite,"boss":foe.boss})
	_sound("death_applied")
	if loot.enabled():
		loot.spawn_for_source(tick, "enemy_death", foe.id, Vector2(foe.x,0))
		_refresh_drops()

func _enemies() -> void:
	for foe in foes.duplicate():
		foe.moving = false
		var dx: float = x - foe.x
		var dir := 1 if dx >= 0.0 else -1
		if foe.elite and not foe.summoned and "summon_reinforcements" in room.elite_rule_ids and foe.hp <= foe.max * 0.5:
			foe.summoned = true
			_spawn("melee_pursuer", x + (165 if x < LENGTH/2 else -165), false)
		if foe.boss and foe.phase == 1 and foe.hp <= foe.max * 0.60:
			foe.phase = 2
			foe.action = ""
			foe.until = 0
			foe.next = tick + 6
			attacks = attacks.filter(func(a): return a.source != foe.id)
			_effect(foe.x, "phase", 32)
		if foe.charge_end > tick:
			foe.x = move_toward(foe.x, foe.charge_to, CHARGE_STEP)
			if absf(foe.x - x) < CHARGE_RADIUS and not foe.hit:
				foe.hit = true
				_hurt(foe.profile.action("charge").damage, "charging_raider")
			continue
		if tick < foe.next:
			continue
		foe.dir = dir
		if foe.boss:
			if absf(dx) > 205.0:
				foe.x += dir * 2.6
				foe.moving = true
				continue
			_boss_attack(foe)
			continue
		var kind: String = ACTIONS[foe.kind]
		var distance: float = {"contact":39.0,"charge":195.0,"fan":210.0}[kind]
		if absf(dx) > distance:
			var step_size: float = foe.profile.move_speed / RATE
			# Keep the second melee unit a body length behind the first.
			for other in foes:
				if other.id != foe.id and (other.x - foe.x)*dir > 0.0 and absf(other.x-foe.x)<49.0 and other.kind=="melee_pursuer":
					step_size = 0.0
			foe.x += dir * step_size
			foe.moving = true
			continue
		var action: Dictionary = foe.profile.action(kind)
		var warning := maxi(10, action.windup_ticks)
		foe.action = kind
		foe.until = tick + warning
		foe.next = foe.until + action.recovery_ticks + action.active_ticks + foe.profile.breath_ticks
		match kind:
			"contact":
				_warn(foe.id, kind, foe.x + dir*21, 29, warning, action.damage)
			"fan":
				for offset in [-74,0,74]:
					_warn(foe.id, kind, x+offset, 22, warning, action.damage)
			"charge":
				foe.charge_to = clampf(foe.x+dir*245, EDGE, LENGTH-EDGE)
				_warn(foe.id, kind, (foe.charge_to+foe.x)*0.5, absf(foe.charge_to-foe.x)*0.5, warning, action.damage)

func _boss_attack(foe: Dictionary) -> void:
	var kind: String = WINDUPS[foe.cycle % 3]
	var warning := Director.BOSS_WINDUP_TICKS - (5 if foe.phase == 2 else 0)
	foe.action = kind
	foe.cycle += 1
	foe.until = tick + warning
	foe.next = foe.until + Director.BOSS_RECOVERY_TICKS - (6 if foe.phase == 2 else 0)
	match kind:
		"slam":
			_warn(foe.id,kind,x,56,warning,18)
		"sweep":
			_warn(foe.id,kind,foe.x + foe.dir * 94,125,warning,14)
		"lane":
			for offset in [-224,-112,0,112,224]:
				_warn(foe.id,kind,x+offset,32,warning,16)

func _warn(source: int, kind: String, center: float, radius: float, delay: int, damage: float) -> void:
	attacks.append({"source":source,"kind":kind,"x":center,"radius":radius,"start":tick,"due":tick+delay,"damage":damage})

func _threats() -> void:
	if tick % Director.HAZARD_CYCLE_TICKS == 22:
		for hazard in room.hazard_ids:
			_warn(0,hazard,x,39,Director.HAZARD_WARNING_TICKS,8)
	for a in attacks.duplicate():
		if a.kind == "moving_fireline":
			a.x += 1.8 if (tick / Director.HAZARD_CYCLE_TICKS) % 2 == 0 else -1.8
		if a.due > tick:
			continue
		attacks.erase(a)
		var source := by_id(a.source)
		if a.kind == "charge" and not source.is_empty():
			source.charge_end = tick + source.profile.action("charge").active_ticks + 1
			source.hit = false
			continue
		_effect(a.x,"strike",8,"",a.radius)
		if absf(x - a.x) <= a.radius:
			_hurt(a.damage, a.kind if source.is_empty() else source.kind)

func _hurt(amount: float, source: String) -> void:
	if mobility == "dodge" or tick-last_damage < 8:
		return
	hp = maxf(0,hp-amount)
	last_damage = tick
	damage_source = source
	_effect(x, "hurt", 18, "-%d" % roundi(amount))
	_sound("damage_applied", "ranger")

func _effect(at: float, kind: String, life: int, label: String = "", radius: float = 0.0) -> void:
	# Resolve overlapping hits as one readable total per impact cluster.
	if kind in ["hit", "critical"]:
		for fx in effects:
			if fx.kind in ["hit","critical"] and absf(fx.x-at)<30 and tick-fx.start<12:
				fx.label = str(int(fx.label)+int(label))
				fx.start = tick
				fx.x = at
				if kind=="critical":
					fx.kind = kind
				return
	effects.append({"x":at,"kind":kind,"start":tick,"life":life,"label":label,"radius":radius})

func _sound(kind: String, target_id: String = "", result: String = "") -> void:
	event_id += 1
	sounds.append({"event_id":event_id,"type":kind,"target_id":target_id,"outcome":result})

func _refresh_drops() -> void:
	drops = loot.snapshot().entities.filter(func(e): return e.state == "available")

func _pickup(requested: bool) -> void:
	if drops.is_empty():
		return
	if requested or auto:
		for item in drops:
			if absf(item.position.x-x) <= item.pickup_radius:
				loot_queued = loot.request_pickup(tick,true,outcome!="",outcome=="victory",item.loot_entity_id).ok
				break

func _end(result: String) -> void:
	outcome = result
	end_tick = tick
	attacks.clear()
	arrows.clear()
	draw_id = 0
	if result == "victory":
		bonus_time = room.objective_id == "timed_break" and tick <= Director.TIMED_BREAK_BONUS_TICKS
		if loot.enabled():
			loot.spawn_for_source(tick,"wave_clear",0,Vector2(x,0))
			_refresh_drops()

func finish() -> Dictionary:
	if outcome == "":
		_end("abandoned")
	var receipt := loot.settle(outcome)
	if not receipt.ok:
		return {"outcome":"error","error":receipt.error}
	var rules := preload("res://src/game/combat_room_rules.gd").new()
	rules.reset_for_room(room,true,config.mode,config.seed,{})
	if outcome != "abandoned":
		rules.project_terminal(outcome=="victory",bonus_time,float(end_tick)/RATE,shots,defeated)
	var state := rules.snapshot()
	return Result.build(config, {"sim_tick":end_tick, "elapsed":float(end_tick)/RATE,
		"shots":shots, "arrow_hits":hits, "defeated":defeated, "last_damage_source_id":damage_source,
		"last_damage_tick":last_damage, "room_loot_settlement":receipt.settlement,
		"battle_report":state.report,"room_reward_snapshot":state.room_reward_snapshot}, outcome)
