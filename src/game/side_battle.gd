extends RefCounted
## One world unit is two logical screen pixels. Positions, collision, windups
## and pickups all share the same horizontal axis and 30 Hz clock.
# A group lands or stops. This read-only event carries no live game objects.
signal shot_progress(release: int, landed: int, stop: String, at_tick: int)
const Bands := preload("res://src/content/proxy_range_rules.gd")
const Hunts := preload("res://src/systems/stonechannel.gd")
const Journey := preload("res://src/game/expedition.gd")
const Skills := preload("res://src/content/ranger_skill_rules.gd")
const Profiles := preload("res://src/content/early_enemy_profile_registry.gd")
const Loot := preload("res://src/game/combat_room_loot.gd")
const Items := preload("res://src/content/early_item_registry.gd")
const Director := preload("res://src/game/encounter_director.gd")
const Result := preload("res://src/game/combat_room_result.gd")
const Build := preload("res://src/game/application/build_resolution.gd")
const ArrowSampler := preload("res://src/systems/arrow_group_sampler.gd")
const RATE := Skills.TICKS_PER_SECOND
const LENGTH := 940.0
const EDGE := 32.0
const FIRELINE_STEP := 1.8
const CHARGE_STEP := 26.0
const CHARGE_RADIUS := 28.0
const WALK_STEP := 138.0 / RATE
const PHASE_TWO_AT := 0.60
const BOSS := "threshold_colossus"
const ACTIONS := {"melee_pursuer":"contact", "fan_ranged":"fan", "charging_raider":"charge"}
const LABELS := Profiles.DISPLAY_NAMES
const WINDUPS := ["slam", "sweep", "lane"]
# Multiplicity stays exactly representable when converted to float for damage.
# Even doubling the largest group fits in a signed integer before saturation.
const MAX_ARROW_COUNT := (1 << 53) - 1
const MAX_COUNTER := 9223372036854775807
const EMPTY_ARROW_TRACE := {
	"shots": 0, "hits": 0, "peak": 0, "generation": 0,
	"expired": 0, "lost": 0, "failed": 0, "blocked": 0,
}

class Placement extends RoomLootPlacementPort:
	var limit := LENGTH
	func is_position_clear(position: Vector2, radius: float) -> bool:
		return position.is_finite() and position.y == 0 and position.x >= radius and position.x <= limit - radius

var expedition: Journey
var right_edge := LENGTH - EDGE
var _authored_waves: Array = []
var _start_shots := 0
var _start_hits := 0
var _start_defeated := 0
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
var arrow_trace: Dictionary = EMPTY_ARROW_TRACE.duplicate()
var effects: Array[Dictionary] = []
var sounds: Array[Dictionary] = []
var drops: Array = []
var ranger_level := 1
var counters := {"volley":0, "frost":0, "attack":0, "dodge":0, "dash":0, "mark":0}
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
var pursuit_id := 0
var pursuit_end := 0
var rhythm := 0
var quickdraw_tick := -100
var first_critical := true
var reserve := 0.0
var shots := 0
var hits := 0
var defeated := 0
var last_damage := -100
var damage_source := ""
var finishing_blow := {}
var outcome := ""
var end_tick := 0
var boss_room := false
var guardian_health_limit := 0.0
var event_id := 0
var loot_queued := false
var bonus_time := false
var hunt_rank := 0
const Roads := preload("res://src/systems/farther_along.gd")
const Sequence := preload("res://src/systems/spire_sequence.gd")
const SpirePath := preload("res://src/systems/spire_path.gd")
var spire: Sequence
var immortal := false
var site := ""
var earned: Array[String] = []
var missed := false

func start(data: Dictionary) -> Dictionary:
	finishing_blow = {}
	arrow_trace = EMPTY_ARROW_TRACE.duplicate()
	pursuit_id = 0
	pursuit_end = 0
	config = data.duplicate(true)
	room = config.get("room", {})
	hunt_rank = int(config.get("room_plan", {}).get("hunt_rank", 0))
	var context: Dictionary = config.get("framework_context", {})
	immortal = context.get("immortal", false)
	site = context.get("proof_site", "")
	ranger_level = int(context.get("ranger_level", 1))
	build = context.get("resolved_build", {})
	if not Build.is_valid_resolved_build(build) or config.get("mode") not in ["Manual", "Auto"]:
		return {"ok":false, "error":"invalid_side_session"}
	if not Director.validate_room(room, preload("res://src/runtime/world/room_catalog.gd").new()).is_empty() or not profiles.load_all().is_empty():
		return {"ok":false, "error":"invalid_room"}
	config.resolved_build = build
	stats = build.final_parameters
	talents = build.get("talent_capabilities", {})
	skills = context.active_build.get("skills", [])
	if context.has("spire_site"):
		if not immortal or not boss_setup(context):
			return {"ok":false, "error":"invalid_spire_setup"}
	maximum = float(stats.max_health)
	hp = maximum if expedition == null else minf(hp, maximum)
	_start_shots = shots
	_start_hits = hits
	_start_defeated = defeated
	outcome = ""
	bonus_time = false
	loot.reset()
	drops.clear()
	prioritise = false
	band = 0.0
	auto = config.mode == "Auto"
	smoke_driver = bool(config.get("automation_smoke",false))
	if auto:
		var proxy: Dictionary = context.get("resolved_proxy_build", {})
		if proxy.is_empty():
			return {"ok":false, "error":"invalid_resolved_proxy_build"}
		for core in proxy.get("cores", []):
			if core.behavior_id == "distance_keeping_gait":
				band = Bands.RETREAT[core.settings.distance_band]
			if core.behavior_id == "marking_prism":
				prioritise = true
	var seed_value := int(config.get("seed", 1))
	rng.seed = seed_value + int(config.get("room_index", 0)) * 101
	if config.has("room_plan") and expedition == null:
		expedition = Journey.new()
		right_edge = 1000000.0
	# Arm equipment caches once. Ranked hunts always use their authored slots.
	if expedition != null and hunt_rank == 0:
		var armed := loot.arm_caches(room, seed_value, clampi(1 + ranger_level / 4, 1, 3))
		if not armed.ok:
			return armed
	if room.has("loot_slots") and not loot.enabled():
		var items := Items.new()
		if not items.load_all().is_empty():
			return {"ok":false, "error":"loot_item_registry_unavailable"}
		var placement := Placement.new()
		placement.limit = right_edge + EDGE
		var loaded := loot.configure(room, room.room_id, seed_value, items, placement)
		if not loaded.ok:
			return loaded
	boss_room = room.get("boss_id", "") == BOSS
	guardian_health_limit = 0.0
	_authored_waves.clear()
	var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/rooms/combat/encounter_waves.json"))
	for wave in authored.rooms.get(room.room_id, {}).get("waves", []):
		var kinds := []
		for spawn in wave.spawns:
			for _index in int(spawn.count):
				kinds.append(spawn.archetype_id)
		_authored_waves.append({"kinds":kinds, "delay":int(wave.next_wave_delay_ticks)})
	if _authored_waves.is_empty():
		_authored_waves.append({"kinds":[BOSS] if boss_room else room.enemy_ids, "delay":0})
	if expedition != null:
		expedition.begin_leg(self)
		if not expedition.traveling:
			expedition.prepare_encounter(self)
			_spawn_wave()
	else:
		waves = _authored_waves.duplicate(true)
		_spawn_wave()
	return {"ok":true}

func boss_setup(context: Dictionary) -> bool:
	var id := String(context.spire_site)
	var data: Dictionary = context.get("spire", {})
	if room.get("boss_id") != BOSS or not SpirePath.valid(data) or not SpirePath.available(data,id):
		return false
	spire = Sequence.new(id, data.kits[int(data.active)], stats.T)
	# The three endgame skill branches are fitted together on the Spire screen.
	skills = ["piercing_arrow","hunter_mark","dash"]
	return true

var wave_delay := 0
func _spawn_wave() -> void:
	if expedition != null and waves.is_empty():
		waves = _authored_waves.duplicate(true)
	var wave: Dictionary = waves.pop_front()
	wave_delay = wave.delay
	next_wave = -1
	for i in wave.kinds.size():
		var offset: float = [183.0, -218.0, 277.0][i % 3] + floori(i / 3.0) * 48
		if x < 180.0 or x > LENGTH - 180.0:
			offset = (1 if x < 180 else -1) * (154 + i * 60)
		var elite: bool = not room.elite_rule_ids.is_empty()
		if expedition != null:
			offset = expedition.spawn_offset(i)
			elite = expedition.rare or (expedition.finale() and (elite or not boss_room))
		_spawn(wave.kinds[i], x + offset, i == 0 and elite)

func _spawn(kind: String, at: float, elite: bool) -> void:
	last_id += 1
	var boss := kind == BOSS
	var profile = null if boss else profiles.resolve(kind).value
	var health: float = 54000.0 if boss else profile.resolved_health(elite)
	if boss and site != "":
		health = {"iron": 28000.0, "prism": 18000.0, "blight": 22000.0, "hush": 24000.0}[site]
	if expedition != null and not boss:
		health *= 1.0 + 0.32 * float(expedition.cleared) / expedition.total
		if hunt_rank > 0:
			health *= 1.0 + 0.18 * hunt_rank + (0.6 if elite else 0.0)
	if boss:
		guardian_health_limit = health
	foes.append({"id":last_id, "kind":kind, "x":clampf(at, EDGE, right_edge), "dir":-1 if at>x else 1,
		"hp":health, "max":health, "profile":profile, "elite":elite, "boss":boss, "phase":1,
		"next":tick + (26 if boss else 9), "cycle":0, "action":"", "until":0, "flash":0, "moving":false,
		"charge_end":0, "charge_to":0.0, "summoned":false, "hit":false})

func by_id(id: int) -> Dictionary:
	for foe in foes:
		if foe.id == id and foe.hp > 0:
			return foe
	return {}

func nearest_distance() -> float:
	var distance := INF
	for foe in foes:
		distance = minf(distance, absf(foe.x - x))
	return distance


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

# A spent mark guides the next draws only. Explicit aim takes priority and
# neither Auto's movement nor a fresh Mark borrows this targeting window.
func shot_target() -> Dictionary:
	if pursuit_id != 0 and aim_id == 0 and marked == 0 and tick < pursuit_end:
		var remembered := by_id(pursuit_id)
		if not remembered.is_empty() and absf(remembered.x-x) <= stats.d:
			return remembered
	return target()


func _advance_mark() -> void:
	if pursuit_id != 0 and (tick >= pursuit_end or by_id(pursuit_id).is_empty()):
		pursuit_id = 0
	if marked == 0:
		return
	var prey := by_id(marked)
	if prey.is_empty():
		marked = 0
		return
	var grace := int(talents.get("lost_mark_candidate_ticks", 0))
	if tick < mark_end and (grace == 0 or absf(prey.x-x) <= stats.d * Skills.HUNTER_MARK_RANGE_MULTIPLIER):
		return
	if grace > 0:
		pursuit_id = marked
		pursuit_end = tick + grace
	marked = 0
	mark_end = 0


func shielded(foe: Dictionary) -> bool:
	return foe.elite and "periodic_barrier" in room.elite_rule_ids and tick % Director.ELITE_BARRIER_PERIOD_TICKS < Director.ELITE_BARRIER_ACTIVE_TICKS

func _auto_intent() -> Dictionary:
	var action := {}
	var t := target()
	if t.is_empty() and site.is_empty():
		if expedition != null and expedition.traveling and drops.is_empty():
			action.move = 1.0
		if not drops.is_empty():
			action.move = signf(drops[0].position.x - x)
			action.pickup = true
		return action
	var dx: float = t.get("x",x) - x
	var dist := absf(dx)
	if dist > stats.d * Bands.APPROACH:
		action.move = signf(dx)
	elif not t.is_empty() and dist < stats.d * band and x > EDGE+15 and x < right_edge-15:
		action.move = -signf(dx)
	action.attack = true
	action.mark = prioritise
	if spire != null:
		action.mark = spire.can_mark(tick)
		action.dash = spire.sealed != null and dist <= stats.d
		if action.dash:
			action.move = signf(dx)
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
	# In an immortal run, preserve Dodge for interruptions. Do not start
	# Dash through a warning the Ranger cannot clear before it lands.
	if spire != null:
		for pulse in attacks:
			var wait: int = pulse.due - tick
			if pulse.kind not in ["silence","prism"] or pulse.start > tick or wait > 9:
				continue
			action.dash = false
			action.move = 0
			if absf(x-pulse.x) <= pulse.radius:
				var escape := signf(x-pulse.x)
				if escape == 0 or x + escape*85 < EDGE or x + escape*85 > right_edge:
					escape = 1.0 if x < LENGTH*0.5 else -1.0
				action.move = escape
				action.dodge = wait <= 2 and counters.dodge == 0
				return action
		return action
	var soonest := 2147483647
	for a in attacks:
		if a.start > tick:
			continue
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
		if exit_x < EDGE or exit_x > right_edge:
			dir = -dir
		action.move = dir
		action.dodge = counters.dodge == 0
	return action

func step(input: Dictionary) -> void:
	if outcome in ["defeat","abandoned","timeout"]:
		return
	tick += 1
	sounds.clear()
	# Commit at the next tick boundary, before a new movement input can
	# carry the Ranger beyond a pickup accepted at the edge of its radius.
	if loot_queued:
		var receipts := loot.process_pickups(tick,hp,Vector2(x,0),outcome!="",outcome=="victory")
		for receipt in receipts:
			if receipt.ok:
				var count: int = receipt.item.affixes.size()
				var fx := _effect(receipt.entity.position.x,"pickup",67+14*maxi(0,count-1))
				fx.base_id = receipt.item.base_item_id
				fx.title = loot.item_name(receipt.entity,immortal)
				fx.affixes = count
				fx.modifiers = loot.inspect_drop(receipt.entity,immortal).get("modifiers",[])
				fx.modifier = fx.modifiers.front() if not fx.modifiers.is_empty() else {}
				_sound("equipment_collected")
		_refresh_drops()
		loot_queued = false
	effects = effects.filter(func(fx): return tick - fx.start < fx.life)
	for key in counters:
		counters[key] = maxi(0, counters[key] - 1)
	_advance_mark()
	if spire != null and outcome == "":
		spire.advance(tick)
	var action := _auto_intent() if auto or smoke_driver else input.duplicate()
	if action.has("aim"):
		aim_id = action.aim
	if by_id(aim_id).is_empty():
		aim_id = 0
	if expedition != null and not auto and not smoke_driver and action.get("attack", false) and action.get("move", 0) == 0:
		# Held fire carries the Ranger through a cleared stretch. A directional
		# input always overrides it, including when returning for a drop.
		if expedition.traveling or (outcome == "victory" and expedition.cleared < expedition.total):
			action.move = 1.0
	if spire != null:
		if spire.sealed == null or action.get("dodge",false):
			action.erase("dash")
			pending.erase("dash")
		elif action.get("dash",false):
			var foe := target()
			if not foe.is_empty():
				action.move = 1.0 if foe.x >= x else -1.0
	# A held key can gather equipment while moving. Only the fresh pickup
	# press is passed to the shrine as a choice to heal.
	var collect := bool(action.get("pickup",false)) or bool(action.get("gather",false))
	_player(action)
	if spire != null and outcome == "":
		if spire.dash_target != 0 and motion_left == 0:
			var receiver := by_id(spire.dash_target)
			if not receiver.is_empty() and absf(receiver.x-x) <= stats.d:
				spire.dash(tick)
			else:
				spire.dash_target = 0
		if spire.ledger.won and not foes.is_empty():
			_kill(foes[0])
		elif tick >= spire.limit:
			_end("timeout")
			return
	if outcome == "" and expedition != null and expedition.traveling:
		expedition.advance(self, action)
		if not expedition.traveling:
			_spawn_wave()
		_pickup(collect)
		return
	if outcome == "":
		if tick == next_wave:
			_spawn_wave()
		_flight()
		if (expedition == null or expedition.finale()) and room.objective_id == "hunt_elite" and "periodic_barrier" in room.elite_rule_ids and not foes.any(func(f): return f.elite):
			foes.clear()
		if foes.is_empty() and next_wave < 0 and (site.is_empty() or tick > Roads.DURATION):
			if waves.is_empty():
				if expedition != null:
					attacks.clear()
					_close_flights("cleared")
					draw_id = 0
					if not expedition.cleared_pack(self):
						_pickup(collect)
						return
				_end("victory")
			else:
				next_wave = tick + maxi(wave_delay, 1)
		if outcome == "":
			_enemies()
			_threats()
			if hp <= 0 and not immortal:
				_end("defeat")
			elif site != "" and tick <= Roads.DURATION and tick % Roads.INTERVAL == 0:
				if not missed:
					earned.append(site + str(tick / Roads.INTERVAL))
				missed = false
				if site != "blight":
					hp = minf(maximum, hp + maximum * 0.15)
	_pickup(collect)

# The same rules feed the combat counters and the sweep on each icon.
func cooldown_ticks(id: String) -> int:
	if spire != null:
		if id == "dash":
			return 17 if "spring" in spire.kit else 26
		if id == "hunter_mark":
			return 14
	return Skills.cooldown_ticks(id, talents)


func mark_duration_ticks() -> int:
	return Skills.mark_duration_ticks(talents)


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
				counters.dodge = cooldown_ticks("basic_dodge")
				motion_left = Skills.DODGE_DURATION_TICKS
				velocity = dir * Skills.DODGE_SPEED / RATE
				_sound("attack_resolved", "ranger", "avoided")
			else:
				_sound("dash_started")
				counters.dash = cooldown_ticks("dash")
				motion_left = Skills.dash_duration_ticks(talents)
				velocity = dir * Skills.DASH_TOTAL_DISTANCE / motion_left
				if spire != null:
					spire.dash_target = marked
					velocity = dir * 64.0 / motion_left
				rhythm = 3 if rhythm == 2 else 0
			if draw_id != 0 and not talents.get("mobility_preserves_mark_and_lineage", false):
				draw_id = 0
				counters.attack = 0
			facing = dir
			break
	if motion_left > 0:
		if pending.has("attack") and talents.get("mobility_preserves_mark_and_lineage", false):
			pending.attack.until += 1
		x = clampf(x + velocity, EDGE, right_edge)
		motion_left -= 1
		return
	x = clampf(x + move * WALK_STEP, EDGE, right_edge)
	if outcome != "":
		return
	var t := target()
	for key in Skills.TECHNIQUES:
		if action.get(key, false) or auto:
			if _technique(key, t):
				t = target()
				break
	if spire != null and not spire.can_mark(tick):
		action.erase("mark")
	if action.get("mark", false) and "hunter_mark" in skills and counters.mark == 0 and not t.is_empty() and absf(t.x - x) <= stats.d * Skills.HUNTER_MARK_RANGE_MULTIPLIER:
		pursuit_id = 0
		marked = t.id
		mark_end = tick + mark_duration_ticks()
		counters.mark = cooldown_ticks("hunter_mark")
		if spire != null:
			spire.mark(tick)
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
	if pending.has("attack") and counters.attack == 0:
		t = shot_target()
		if t.is_empty() or absf(t.x - x) > stats.d:
			return
		pending.erase("attack")
		draw_id = t.id
		facing = 1 if t.x >= x else -1
		var delay := Skills.PIERCING_ARROW_WINDUP_TICKS
		quickdraw_tick = -100
		if rhythm == 3:
			delay = int(talents.get("three_skill_rhythm_windup_ticks", delay))
			if delay < Skills.PIERCING_ARROW_WINDUP_TICKS:
				quickdraw_tick = tick
		rhythm = 1
		release_tick = tick + delay
		counters.attack = cooldown_ticks("piercing_arrow")

func _technique(key: String, aim: Dictionary) -> bool:
	var rule: Dictionary = Skills.TECHNIQUES[key]
	if ranger_level < rule.level or counters[key] > 0 or aim.is_empty():
		return false
	var frost := key == "frost"
	if not frost and absf(aim.x - x) > stats.d:
		return false
	var center: float = x if frost else aim.x
	var targets := foes.filter(func(f): return absf(f.x - center) <= rule.radius)
	if targets.is_empty():
		return false
	if auto and targets.size() < 2:
		# Save the ring for a close threat, and the volley for packs or a boss.
		if (frost and absf(targets[0].x - x) > 80.0) or (not frost and not aim.boss):
			return false
	counters[key] = rule.cooldown_ticks
	shots += 1
	var effect := _effect(center,key,rule.life,"",rule.radius)
	effect.boss = aim.boss
	effect.direction = facing
	_sound("frost_cast" if key == "frost" else "volley_cast")
	var power: float = rule.power * stats.damage
	if expedition != null and expedition.charges > 0:
		power *= Journey.MIGHT
	for foe in targets:
		if shielded(foe):
			_effect(foe.x, "block", 12, "", 0.0, foe.id)
			continue
		if frost and not foe.boss and not foe.elite:
			attacks = attacks.filter(func(a): return a.source != foe.id)
			foe.charge_end = 0
			foe.until = 0
			foe.next = maxi(foe.next, tick + Skills.FREEZE_TICKS)
			foe.frozen_until = tick + Skills.FREEZE_TICKS
		_damage_target(foe, power, 1, false)
	return true


func _damage_target(foe: Dictionary, power: float, count: int, critical: bool, direction := 0, follow_up := false) -> void:
	var multiplier := Skills.HUNTER_MARK_DAMAGE_MULTIPLIER if foe.id == marked else 1.0
	var amount := power * multiplier * count
	if spire == null:
		# The straw round accepts ordinary impacts and returns for as
		# long as the player wants to practise. It cannot die or pay loot.
		if not foe.get("practice",false):
			foe.hp = maxf(0, foe.hp - amount)
	else:
		# A whole arrow group multiplied by an integer power is a
		# finite decimal coefficient, even when the product exceeds int64.
		spire.ledger.ordinary(roundi(power * multiplier), count)
		if spire.ledger.won:
			foe.hp = 0
	foe.flash = tick + 3
	hits = _add_impact_counts(hits, count)
	var displayed := MAX_COUNTER if amount >= float(MAX_COUNTER) else roundi(amount)
	var hit := _effect(foe.x, "critical" if critical else "hit", 18, str(displayed), 0.0, foe.id, count)
	# The label accumulates continuously. Let each spark fan travel before
	# restarting it, even when many groups land on consecutive ticks.
	if direction != 0 and tick - int(hit.get("burst_tick", -4)) >= 4:
		hit.burst_tick = tick
		hit.direction = direction
		hit.burst_size = count
		hit.follow_up = follow_up
	elif direction != 0 and count > hit.burst_size:
		# A bigger group may arrive while the previous sparks are in flight.
		hit.burst_size = count
		hit.follow_up = follow_up
		hit.direction = direction
	_sound("damage_applied")
	if foe.hp == 0:
		_kill(foe)


# Saturate totals before addition to keep very large impacts and labels finite.
static func _add_impact_counts(total: int, count: int) -> int:
	return total + mini(count, MAX_COUNTER - total)


## The crest follows one accepted draw through release. Losing the
## target or interrupting the draw extinguishes it immediately.
func quickdraw_age() -> int:
	if quickdraw_tick<0 or (draw_id==0 and last_shot_tick<quickdraw_tick):
		return -1
	return tick-quickdraw_tick


func _release(foe: Dictionary) -> void:
	last_shot_tick = tick
	shots += 1
	arrow_trace.shots += 1
	var crit := rng.randf() < float(stats.get("critical_chance", 0.0))
	var payload := float(stats.damage) * (1.5 if crit else 1.0) + reserve
	reserve = 0.0
	if expedition != null and expedition.charges > 0:
		payload *= Journey.MIGHT
	var extra := 0
	if crit and first_critical:
		first_critical = false
		extra = int(talents.get("first_critical_bonus_generations", 0))
	arrows.append({"shot":shots, "origin":x, "x":x, "target":foe.id, "start":tick, "expiry":tick+roundi(stats.T*RATE),
		"bonus":extra, "damage":payload, "crit":crit, "count":1, "dir":facing, "generation":0})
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
				arrow_trace.lost += 1
				shot_progress.emit(arrow.get("shot",0),0,"lost",tick)
				continue
			arrow.target = foe.id
			arrow.origin = arrow.x
			arrow.redirect = true
		if tick > arrow.expiry and arrow.bonus <= 0:
			_effect(arrow.x, "expire", 6)
			arrow_trace.expired += 1
			shot_progress.emit(arrow.get("shot",0),0,"expired",tick)
			reserve = maxf(reserve, arrow.damage * float(talents.get("expiry_payload_retention",0)))
			continue
		var dx: float = foe.x - arrow.x
		arrow.dir = 1 if dx >= 0 else -1
		var speed: float = stats.v / RATE
		arrow.x = move_toward(arrow.x, foe.x, speed)
		if absf(dx) > speed + (32 if foe.boss else 9):
			keep.append(arrow)
			continue
		if arrow.generation == 0 and arrow.start == tick:
			# A point-blank projectile may land before its first render.
			_effect(foe.x, "release", 3, "", foe.x - arrow.origin)
		if shielded(foe):
			arrow_trace.blocked += 1
			shot_progress.emit(arrow.get("shot",0),0,"blocked",tick)
			_effect(foe.x, "block", 12, "", 0.0, foe.id)
			_sound("attack_resolved", "", "blocked")
			continue
		var landed: int = arrow.count
		arrow_trace.hits = _add_impact_counts(arrow_trace.hits, landed)
		arrow_trace.peak = maxi(arrow_trace.peak, landed)
		arrow_trace.generation = maxi(arrow_trace.generation, arrow.generation)
		if spire != null:
			spire.contact(arrow.damage, landed, arrow.generation, arrow.crit, stats.v, moving)
		_damage_target(foe, arrow.damage, landed, arrow.crit, arrow.dir,
			arrow.generation > 0 or arrow.get("redirect", false))
		# Equal-position descendants share one flight and one integer count.
		var offspring := 2 if build.R > stats.p else 1
		var count := ArrowSampler.successes(landed, stats.p, rng) * offspring
		if count == 0:
			arrow_trace.failed += 1
			shot_progress.emit(arrow.get("shot",0),landed,"failed",tick)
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
			arrow_trace.lost += 1
			shot_progress.emit(arrow.get("shot",0),landed,"lost",tick)
			continue
		shot_progress.emit(arrow.get("shot",0),landed,"",tick)
		if tick > arrow.expiry:
			arrow.bonus -= 1
		arrow.count = mini(count, MAX_ARROW_COUNT)
		arrow.generation += 1
		arrow.target = next.id
		arrow.x = foe.x
		arrow.contact = foe.x
		arrow.turn_tick = tick
		arrow.source_boss = foe.boss
		arrow.redirect = false
		arrow.start = tick + maxi(1,ceili(stats.turn*RATE))
		if next.id == foe.id:
			# A returning arrow has to cover the build's full generation
			# distance. Repeated contact must not bypass shared flight time.
			arrow.x -= arrow.dir * float(stats.d)
		arrow.origin = arrow.x
		keep.append(arrow)
	arrows = keep

func _kill(foe: Dictionary) -> void:
	if foe.boss and site != "":
		earned.append(site + "0")
	defeated += 1
	foes.erase(foe)
	attacks = attacks.filter(func(a): return a.source != foe.id)
	# Keep only the visual facts needed after the enemy leaves the target list.
	effects.append({"x":foe.x,"kind":"death","start":tick,"life":24 if foe.boss else 14,
		"actor":foe.kind,"id":foe.id,"facing":foe.dir,"elite":foe.elite,"boss":foe.boss})
	_sound("death_applied")
	if loot.enabled() and (expedition == null or expedition.finale()):
		loot.spawn_for_source(tick, "enemy_death", foe.id, Vector2(foe.x,0))
		_refresh_drops()
	elif expedition != null and expedition.rare and foe.elite and loot.spawn_cache(tick, foe.id, Vector2(foe.x,0)):
		# A rare pack leader leaves a bonus equipment cache; the drop's own
		# glow and rise announce it.
		_refresh_drops()

func _enemies() -> void:
	for foe in foes.duplicate():
		foe.moving = false
		if foe.get("practice",false):
			continue
		var dx: float = x - foe.x
		var dir := 1 if dx >= 0.0 else -1
		if foe.elite and not foe.summoned and "summon_reinforcements" in room.elite_rule_ids and foe.hp <= foe.max * 0.5:
			foe.summoned = true
			_spawn("melee_pursuer", x + (165 if x < LENGTH/2 else -165), false)
		if foe.boss and foe.phase == 1 and foe.hp <= foe.max * PHASE_TWO_AT:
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
				_hurt(foe.profile.action("charge").damage, "charging_raider", "charge")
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
				foe.charge_to = clampf(foe.x+dir*245, EDGE, right_edge)
				_warn(foe.id, kind, (foe.charge_to+foe.x)*0.5, absf(foe.charge_to-foe.x)*0.5, warning, action.damage)

func _boss_attack(foe: Dictionary) -> void:
	var kind: String = WINDUPS[foe.cycle % 3]
	if spire != null:
		var patterns := {"archive":["slam","lane"], "loom":["sweep","lane","lane"],
			"kiln":["slam","sweep"], "vault":["lane","slam","lane"],
			"gauge":["lane","sweep"], "zero":["slam","lane","sweep","lane"]}
		var rotation: Array = patterns[spire.id]
		kind = rotation[foe.cycle % rotation.size()]
	elif site != "":
		kind = {"iron":"slam","prism":"lane","blight":"sweep","hush":"lane"}[site]
	var warning := Director.BOSS_WINDUP_TICKS - (5 if foe.phase == 2 else 0)
	foe.action = kind
	foe.cycle += 1
	foe.until = tick + warning
	foe.next = foe.until + Director.BOSS_RECOVERY_TICKS - (6 if foe.phase == 2 else 0)
	if spire != null:
		foe.next = foe.until + (41 if spire.id in ["zero","gauge"] else 58)
	match kind:
		"slam":
			_warn(foe.id,kind,x,56,warning,18)
		"sweep":
			_warn(foe.id,kind,foe.x + foe.dir * 94,125,warning,14)
		"lane":
			for offset in [-224,-112,0,112,224]:
				_warn(foe.id,kind,x+offset,32,warning,16)

# Each step is shorter than the contact diameter, so the first and last
# possible centres enclose one continuous danger zone. The first hit check
# happens one tick after the warning expires. A dodge also consumes it.
func _charge_steps(foe: Dictionary, priming: bool) -> int:
	if foe.is_empty() or (not priming and foe.hit):
		return 0
	return foe.profile.action("charge").active_ticks if priming else maxi(0, foe.charge_end-tick-1)


func charge_bounds(foe: Dictionary, priming := false) -> Vector2:
	var steps := _charge_steps(foe, priming)
	if steps == 0:
		return Vector2(INF, -INF)
	var first := move_toward(foe.x, foe.charge_to, CHARGE_STEP)
	var last := move_toward(foe.x, foe.charge_to, CHARGE_STEP * steps)
	return Vector2(minf(first, last) - CHARGE_RADIUS, maxf(first, last) + CHARGE_RADIUS)


## The first contact at the current Ranger position. Recheck each tick
## so moving, dodging and turning at a wall cannot leave a stale countdown.
## A running charge uses the remaining steps. Pass the ticks to launch
## while the raider is still winding up.
func charge_contact_ticks(foe: Dictionary, windup_ticks := -1) -> int:
	var steps := _charge_steps(foe, windup_ticks >= 0)
	if steps == 0:
		return -1
	var center: float = foe.x
	for i in steps:
		center = move_toward(center, foe.charge_to, CHARGE_STEP)
		if absf(center-x) < CHARGE_RADIUS:
			return maxi(0, windup_ticks)+i+1
	return -1


func _fireline_step(at_tick: int) -> float:
	return FIRELINE_STEP if (at_tick / Director.HAZARD_CYCLE_TICKS) % 2 == 0 else -FIRELINE_STEP


func strike_bounds(strike: Dictionary) -> Vector2:
	if strike.kind == "charge":
		return charge_bounds(by_id(strike.source), true)
	var center: float = strike.x
	if strike.kind == "moving_fireline":
		# The moving spark is harmless until impact. Mark its landing place.
		for t in range(tick + 1, strike.due + 1):
			center += _fireline_step(t)
	return Vector2(center - strike.radius, center + strike.radius)


func _warn(source: int, kind: String, center: float, radius: float, delay: int, damage: float) -> void:
	var start := tick + maxi(0, delay - 27) if kind in ["ironfall", "prism"] else tick
	attacks.append({"source":source,"kind":kind,"x":center,"radius":radius,"start":start,"due":tick+delay,"damage":damage})

# Lock all strike positions when the warning begins. An Ironfall impact
# breaks outwards. A prism volley sweeps the gaps in the previous row.
func _hunt_pattern() -> void:
	var period := 124 - 8 * hunt_rank
	if (tick - expedition.encounter_tick) % period != 8:
		return
	if config.contract_id == Hunts.IRON:
		_warn(0, "ironfall", x, 53, 27, 10)
		if hunt_rank >= 2:
			for side in [-1, 1]:
				_warn(0, "ironfall", x + side * 101, 42, 45, 8)
		if hunt_rank == 3:
			_warn(0, "ironfall", x, 40, 65, 8)
	else:
		for lane in [-1, 0, 1]:
			_warn(0, "prism", x + lane * 138, 27, 24, 8)
		if hunt_rank >= 2:
			for gap in [-69, 69]:
				_warn(0, "prism", x + gap, 26, 46, 8)
		if hunt_rank == 3:
			for lane in [-1, 0, 1]:
				_warn(0, "prism", x + lane * 138, 26, 68, 8)


# The arena keeps firing even after a fast kill. At 8, 16 and 24 seconds
# the player banks the current interval independently of the guardian.
func _proof_pattern() -> void:
	var phase := mini(2, (tick - 1) / Roads.INTERVAL)
	var beat := (tick - 1) % Roads.INTERVAL
	match site:
		"iron":
			if beat % 60 == 0:
				_warn(0, "ironfall", x, 76 + phase * 10, 23, 15 + phase * 2)
				if phase > 0:
					for side in [-1,1]:
						_warn(0,"ironfall",x + side * 89, 38 + 7 * phase, 39, 10)
		"prism":
			if beat % 60 == 0:
				for lane in range(-1 - phase, 2 + phase):
					_warn(0, "prism", x + lane * 112, 24, 26, 12)
		"blight":
			# Sustained rot lasts until the keeper falls. Faster kills
			# leave a larger margin for the final intervals.
			if beat % 30 == 0 and not foes.is_empty() and not immortal:
				_wound(4, "blight", "drain")
				_effect(x, "hurt", 18, "-4")
			if beat % 48 == 0:
				_warn(0, "blight", x, 43 + phase * 6, 19, 11)
		"hush":
			if beat % 80 == 0:
				_warn(0, "silence", x, 100 + phase * 22, 25, 12)
				if phase == 2:
					_warn(0, "silence", x, 120, 43, 6)


func _threats() -> void:
	if spire != null:
		var period := 156 if spire.id == "zero" else 211
		if tick % period == 55:
			_warn(0, "silence", x, 76, 26, 0)
			if spire.id in ["vault","gauge","zero"]:
				for side in [-1,1]:
					_warn(0, "prism", x + 112 * side, 34, 45, 0)
	elif site != "":
		_proof_pattern()
	elif hunt_rank > 0:
		_hunt_pattern()
	elif tick % Director.HAZARD_CYCLE_TICKS == 22:
		for hazard in room.hazard_ids:
			_warn(0,hazard,x,39,Director.HAZARD_WARNING_TICKS,8)
	for a in attacks.duplicate():
		if a.kind == "moving_fireline":
			a.x += _fireline_step(tick)
		if a.due > tick:
			continue
		attacks.erase(a)
		var source := by_id(a.source)
		if a.kind == "charge" and not source.is_empty():
			source.charge_end = tick + source.profile.action("charge").active_ticks + 1
			source.hit = false
			continue
		var impact := _effect(a.x, a.kind if a.kind in ["ironfall", "prism"] else "strike", 8, "", a.radius)
		impact.attack = a.kind
		impact.direction = int(source.get("dir", 1))
		if absf(x - a.x) <= a.radius:
			if hunt_rank >= 2 and mobility == "dodge" and a.kind in ["ironfall","prism"]:
				var skill := "frost" if a.kind == "ironfall" else "volley"
				if counters[skill] > 0:
					counters[skill] = 0
					show_recovery("Frost ready" if skill == "frost" else "Volley ready",true)
			var before := last_damage
			_hurt(a.damage, a.kind if source.is_empty() else source.kind, a.kind)
			if site == "prism" and a.kind == "prism" and mobility != "dodge":
				missed = true
			if spire != null and a.kind in ["silence","prism"] and mobility != "dodge":
				spire.struck(tick)
				if spire.silence_until > tick:
					draw_id = 0
					marked = 0
					counters.attack = maxi(17,counters.attack)
			elif a.kind == "silence" and mobility != "dodge":
				draw_id = 0
				marked = 0
				rhythm = 0
				counters.attack = maxi(18, counters.attack)
				pending.erase("attack")
				_effect(x, "hurt", 22, "Silenced")
			if a.kind == "ironfall" and last_damage != before:
				x = clampf(x + (32 if x > a.x else -32), EDGE, right_edge)

# The slow drain bypasses Dodge and the normal hit lock. Both paths
# leave the same receipt, only on the transition from living to fallen.
func _wound(amount: float, source: String, attack: String) -> void:
	var before := hp
	# A 12% Health bonus can produce 112.00000000000001. An exact
	# 16 HP hit must end at zero, without rounding real fractions away.
	var remainder := hp-amount
	hp = remainder if remainder>1.0e-9 else 0.0
	if before>0 and hp==0:
		finishing_blow = {"source":source,"attack":attack,"tick":tick,"site":site,
			"health":minf(before,amount),"damage":amount,"dash":mobility=="dash","dodge_wait":counters.dodge}


func _hurt(amount: float, source: String, attack: String) -> void:
	if mobility == "dodge" or tick-last_damage < 8:
		return
	if not immortal:
		_wound(amount,source,attack)
	last_damage = tick
	damage_source = source
	_effect(x, "hurt", 18, "Immortal" if immortal else "-%d" % roundi(amount))
	_sound("damage_applied", "ranger")

func show_recovery(label: String, boost := false) -> void:
	_effect(x, "boost" if boost else "heal", 34, label)


func _effect(at: float, kind: String, life: int, label: String = "", radius: float = 0.0,
		target_id := 0, group := 1) -> Dictionary:
	# Resolve overlapping hits as one readable total per impact cluster.
	if kind in ["hit", "critical"]:
		for fx in effects:
			if fx.kind == kind and fx.get("target_id",0) == target_id and absf(fx.x-at)<30 and tick-fx.start<12:
				fx.label = str(_add_impact_counts(int(fx.label), int(label)))
				fx.start = tick
				fx.x = at
				fx.group = maxi(fx.group, group)
				return fx
	var effect := {"target_id":target_id,"group":group,"x":at,"kind":kind,"start":tick,"life":life,"label":label,"radius":radius}
	effects.append(effect)
	return effect

func _sound(kind: String, target_id: String = "", result: String = "") -> void:
	event_id += 1
	sounds.append({"event_id":event_id,"type":kind,"target_id":target_id,"outcome":result})

func _refresh_drops() -> void:
	# Authored room drops come first; caches walked well past stay left.
	drops = loot.visible_drops(x)

# Keep authored rewards first when several drops are within reach.
func pickup_in_reach() -> Dictionary:
	for item in drops:
		if absf(item.position.x - x) <= item.pickup_radius:
			return item
	return {}

func _pickup(requested: bool) -> void:
	if drops.is_empty():
		return
	if expedition != null:
		_refresh_drops()
		if drops.is_empty():
			return
	if requested or auto:
		var item := pickup_in_reach()
		if not item.is_empty():
			loot_queued = loot.request_pickup(tick,true,outcome!="",outcome=="victory",item.loot_entity_id).ok

## The optional goal runs only during the marked fight. Time on the
## road and time spent picking up a reward are outside its clock.
func speed_goal_ticks() -> int:
	var stop := end_tick if outcome!="" else tick
	var start_tick := expedition.encounter_tick if expedition != null else 0
	return Director.TIMED_BREAK_BONUS_TICKS - (stop - start_tick)


func _close_flights(reason: String) -> void:
	for arrow in arrows:
		shot_progress.emit(arrow.get("shot",0),0,reason,tick)
	arrows.clear()


func _end(result: String) -> void:
	outcome = result
	end_tick = tick
	attacks.clear()
	_close_flights("cleared" if result=="victory" else "ended")
	draw_id = 0
	if result == "victory":
		bonus_time = room.objective_id == "timed_break" and speed_goal_ticks()>=0
		if loot.enabled():
			loot.spawn_for_source(tick,"wave_clear",0,Vector2(x,0))
			_refresh_drops()

func finish(abandon := false) -> Dictionary:
	if abandon or outcome == "":
		_end("abandoned")
	var receipt := loot.settle(outcome)
	if not receipt.ok:
		return {"outcome":"error","error":receipt.error}
	var rules := preload("res://src/game/combat_room_rules.gd").new()
	rules.reset_for_room(room,true,config.mode,config.seed,{})
	var ticks := end_tick - expedition.leg_start_tick if expedition != null else end_tick
	if outcome != "abandoned":
		rules.project_terminal(outcome=="victory",bonus_time,float(ticks)/RATE,shots-_start_shots,defeated-_start_defeated)
	var state := rules.snapshot()
	var fallen := outcome=="defeat" and not finishing_blow.is_empty()
	var result := Result.build(config, {"sim_tick":ticks, "elapsed":float(ticks)/RATE,
		"shots":shots-_start_shots, "arrow_hits":hits-_start_hits, "defeated":defeated-_start_defeated, "last_damage_source_id":finishing_blow.source if fallen else damage_source,
		"last_damage_tick":finishing_blow.tick if fallen else last_damage, "room_loot_settlement":receipt.settlement,
		"battle_report":state.report,"room_reward_snapshot":state.room_reward_snapshot}, outcome)
	if fallen and result.get("outcome")=="defeat":
		result["finishing_blow"] = finishing_blow.duplicate()
	return result
