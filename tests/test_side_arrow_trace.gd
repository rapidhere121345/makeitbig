extends SceneTree

const Battle := preload("res://src/game/side_battle.gd")
const ShotRecord := preload("res://src/systems/shot_record.gd")
const Sampler := preload("res://src/systems/arrow_group_sampler.gd")
const Registry := preload("res://src/content/early_item_registry.gd")
const Resolver := preload("res://src/systems/build_resolver.gd")
const Skills := preload("res://src/content/ranger_skill_rules.gd")
const Assert := preload("res://tests/helpers/assert.gd")

const SEED := 311

var failures: Array[String] = []
var registry := Registry.new()


func _initialize() -> void:
	var errors: Array[String] = registry.load_all()
	Assert.expect(errors.is_empty(), "arrow fixture item registry: %s" % str(errors), failures)
	if errors.is_empty():
		_test_large_landed_group()
		_test_stop_reasons()
		_test_saturated_group()
	_test_overlapping_shots()
	_test_seeded_small_samples()
	_test_seeded_large_samples()
	for failure in failures:
		printerr("- ", failure)
	print("PASS test_side_arrow_trace.gd" if failures.is_empty() else "FAIL test_side_arrow_trace.gd")
	quit(0 if failures.is_empty() else 1)


func _setup(probability: float) -> Dictionary:
	var split: Dictionary = registry.item_instances.reward_mainline_03_breeding_split_gloves
	var mark: Dictionary = registry.item_instances.reward_mainline_05_pack_hunt_mark_ring
	var build := Resolver.new(registry).resolve({
		"p": probability, "T": 8.0 / Battle.RATE, "v": 1200.0, "d": 40.0,
		"turn": 0.0, "damage": 20.0, "max_health": 100.0,
	}, {"gloves": split, "ring_1": mark}, "piercing_arrow")
	return {
		"mode": "Manual", "seed": SEED,
		"room": {
			"room_id": "test_side_arrow_trace", "layout_id": "rectangle_arena", "objective_id": "clear",
			"hazard_ids": [], "enemy_ids": [], "elite_rule_ids": [],
			"boss_id": Battle.BOSS, "drop_tags": [],
		},
		"framework_context": {"resolved_build": build, "active_build": {"skills": ["piercing_arrow"]}},
	}


func _start(battle: Battle, setup: Dictionary) -> Dictionary:
	var started := battle.start(setup)
	Assert.expect(started.ok, "start side arrow encounter: %s" % str(started), failures)
	if not started.ok:
		return {}
	var foe: Dictionary = battle.foes[0]
	foe.x = battle.x + 20.0
	foe.next = 10000
	return foe


func _test_large_landed_group() -> void:
	var battle := Battle.new()
	var record := ShotRecord.new()
	battle.shot_progress.connect(record.observe)
	var setup := _setup(1.0)
	var foe := _start(battle, setup)
	if foe.is_empty():
		return
	var field := preload("res://src/presentation/side_field.gd").new()
	field.battle = battle
	field.camera_left = roundf(foe.x*2) - 500
	Assert.expect(field.target_at(Vector2(500,400)) == foe.id and field.target_at(Vector2(500,92)) == 0,
		"body selection ignores clicks above a target", failures)
	var near: float = foe.x
	for direction in [-1,1]:
		foe.x = battle.x + direction*float(battle.stats.d)
		Assert.expect(field.beyond_reach(foe.id).is_empty(),"the edge of the bow range is reachable",failures)
		foe.x += direction
		Assert.expect(field.beyond_reach(foe.id).get("id",0)==foe.id,"one step farther gives a direction cue",failures)
	foe.x = near
	Assert.expect(field.beyond_reach(-1).is_empty(),"never warn about a missing enemy",failures)
	field.free()
	var initial_health: float = foe.hp
	var reference := RandomNumberGenerator.new()
	reference.seed = SEED
	var critical := reference.randf() < float(battle.stats.critical_chance)
	var power := float(battle.stats.damage) * (1.5 if critical else 1.0)
	battle.step({"attack": true})
	for _tick in Skills.PIERCING_ARROW_WINDUP_TICKS:
		battle.step({})
	Assert.expect(battle.arrow_trace.shots == 1 and battle.arrow_trace.hits == 1
		and battle.arrow_trace.peak == 1 and battle.arrow_trace.generation == 0,
		"the first landed group is the root from one player shot", failures)
	Assert.expect(battle.effects.any(func(fx): return fx.has("burst_tick") and not fx.follow_up),
		"the bow starts the chain with its own impact",failures)
	if not battle.arrows.is_empty():
		var returning := battle.arrows[0]
		Assert.expect(returning.contact == foe.x and returning.origin != foe.x and returning.turn_tick == battle.tick,
			"same-target turn retains its contact and origin for the return trace",failures)
	for _tick in 8:
		battle.step({})
	Assert.expect(foe.hp == initial_health - 511 * power and battle.hits == 511,
		"256 co-located arrows must really land at generation 8 and deal 256 impacts", failures)
	var impacts := battle.effects.filter(func(fx): return fx.has("burst_tick"))
	Assert.expect(impacts.size() == 1 and impacts[0].burst_size == 256 and impacts[0].follow_up and impacts[0].direction == 1
		and impacts[0].burst_tick == battle.tick, "one directional burst follows the growing group", failures)
	battle.step({})
	var best := record.reading(battle.tick)
	Assert.expect(best=={"hits":511,"waves":[1,2,4,8,16,32,64,128,256],"length":9,"stop":"expired","age":1},
		"record only groups that land, including the first shot and the killing hit",failures)
	var trace := battle.arrow_trace
	Assert.expect(trace == {
		"shots": 1, "hits": 511, "peak": 256, "generation": 8,
		"expired": 1, "lost": 0, "failed": 0, "blocked": 0,
	}, "shared expiry counts one stopped group and excludes its 512 pending arrows: %s" % str(trace), failures)
	Assert.expect(battle.arrows.is_empty(), "the shared lifetime still stops flight", failures)

	battle._end("abandoned")
	battle.foes.clear()
	_start(battle, setup)
	Assert.expect(battle.arrow_trace == Battle.EMPTY_ARROW_TRACE and trace.hits == 511,
		"start resets the trace for the new leg and keeps the previous trace snapshot intact", failures)


func _test_overlapping_shots() -> void:
	var record := ShotRecord.new()
	record.observe(30,1,"",1)
	record.observe(31,1,"",1)
	record.observe(32,1,"failed",1)
	Assert.expect(record.reading(1).is_empty() and record.best_hits()==0,"do not pool launches or advertise single hits",failures)
	record.observe(30,2,"",2)
	var first := record.reading(2)
	record.observe(31,2,"failed",3)
	record.observe(30,4,"lost",4)
	var best := record.reading(6)
	Assert.expect(first.hits==3 and first.waves==[1,2] and first.stop=="","previous frame changed under a new hit",failures)
	Assert.expect(record.best_hits()==7 and best.hits==7 and best.waves==[1,2,4] and best.age==2 and best.stop=="lost",
		"keep the first tie and the real cause of the best shot ending",failures)
	record.observe(40,1,"",7)
	record.observe(40,10,"",8)
	record.observe(40,0,"blocked",9)
	best = record.reading(10)
	Assert.expect(best.hits==11 and best.stop=="blocked" and best.age==2 and best.length==2,
		"a shield must not add an extra generation",failures)
	for i in 2000:
		record.observe(60,Battle.MAX_ARROW_COUNT,"",10+i)
	record.observe(60,0,"cleared",2010)
	best = record.reading(2010)
	Assert.expect(best.hits==Battle.MAX_COUNTER and best.waves.size()==ShotRecord.LIMIT and best.length==2000
		and best.stop=="cleared","long chains need bounded history and a non-negative total",failures)


func _test_stop_reasons() -> void:
	var battle := Battle.new()
	var foe := _start(battle, _setup(0.0))
	if foe.is_empty():
		return
	battle._release(foe)
	battle._flight()

	foe.elite = true
	battle.room.elite_rule_ids = ["periodic_barrier"]
	battle._release(foe)
	battle.arrows[0].count = 512
	battle.arrows[0].generation = 9
	battle._flight()

	battle._release(foe)
	battle.arrows[0].target = -1
	battle.arrows[0].x = -1000.0
	battle._flight()

	Assert.expect(battle.arrow_trace == {
		"shots": 3, "hits": 1, "peak": 1, "generation": 0,
		"expired": 0, "lost": 1, "failed": 1, "blocked": 1,
	}, "failed continuation, shielding and out-of-range retarget count once per group: %s" % str(battle.arrow_trace), failures)


func _test_saturated_group() -> void:
	var battle := Battle.new()
	var foe := _start(battle, _setup(1.0))
	if foe.is_empty():
		return
	battle._release(foe)
	battle.arrows[0].count = Battle.MAX_ARROW_COUNT - 3
	battle.arrows[0].damage = 0.000000000001
	battle.hits = Battle.MAX_COUNTER - 1
	battle.arrow_trace.hits = Battle.MAX_COUNTER - 1
	battle._flight()
	if battle.arrows.is_empty():
		failures.append("a deterministic oversized group must continue")
		return
	Assert.expect(battle.arrows.size() == 1 and battle.arrows[0].count == Battle.MAX_ARROW_COUNT,
		"oversized doubling saturates safely in one flight record", failures)
	battle.tick += 1
	battle.arrows[0].damage = 10000.0
	battle._flight()
	Assert.expect(foe.hp == 0.0 and battle.arrow_trace.peak == Battle.MAX_ARROW_COUNT,
		"a saturated group can land and kill", failures)
	Assert.expect(battle.hits == Battle.MAX_COUNTER and battle.arrow_trace.hits == Battle.MAX_COUNTER,
		"cumulative impact counts saturate before overflowing", failures)
	Assert.expect(battle.effects.any(func(effect): return effect.label == str(Battle.MAX_COUNTER)),
		"a huge impact remains readable as a finite integer damage label", failures)


func _test_seeded_small_samples() -> void:
	var actual := RandomNumberGenerator.new()
	var reference := RandomNumberGenerator.new()
	actual.seed = SEED
	reference.seed = SEED
	for probability in [0.0, 0.31, 0.61, 1.0]:
		for count in [1, 2, 31, 128]:
			var expected := 0
			for _trial in count:
				var roll := reference.randf()
				if probability == 1.0 or roll < probability:
					expected += 1
			var sampled := Sampler.successes(count, probability, actual)
			Assert.expect(sampled == expected and actual.state == reference.state,
				"small group %d at p=%s preserves one seeded draw per arrow" % [count, probability], failures)


func _test_seeded_large_samples() -> void:
	var first := RandomNumberGenerator.new()
	var second := RandomNumberGenerator.new()
	first.seed = SEED
	second.seed = SEED
	var count := 1 << 52
	var state := first.state
	Assert.expect(Sampler.successes(count, 0.0, first) == 0
		and Sampler.successes(count, 1.0, first) == count and first.state == state,
		"large deterministic endpoints require no draws", failures)

	var rare_probability := 1.0 / float(count)
	var rare_sum := 0
	for _sample in 1024:
		var rare := Sampler.successes(count, rare_probability, first)
		var reflected := Sampler.successes(count, 1.0 - rare_probability, second)
		Assert.expect(rare >= 0 and rare == count - reflected and first.state == second.state,
			"rare successes and reflected failures agree even at huge multiplicity", failures)
		rare_sum += rare
	Assert.expect(absf(float(rare_sum) / 1024 - 1.0) < 0.15,
		"rare continuation samples keep the expected mean", failures)

	var observed: Dictionary = {}
	for _sample in 32:
		var sampled := Sampler.successes(count, 0.61, first)
		var repeated := Sampler.successes(count, 0.61, second)
		Assert.expect(sampled >= 0 and sampled <= count and sampled == repeated and first.state == second.state,
			"large stochastic groups stay bounded and reproduce from the same seed", failures)
		observed[sampled] = true
	Assert.expect(observed.size() > 1, "large stochastic samples retain variation", failures)
