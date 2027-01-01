extends SceneTree
## Expedition bonus caches: rare pack leaders may leave up to two extra
## equipment pickups. Caches never take an authored slot and never replace the
## room's own settlement roll.

const Loot := preload("res://src/game/combat_room_loot.gd")
const Settlement := preload("res://src/game/application/room_drop_settlement.gd")
const Items := preload("res://src/content/early_item_registry.gd")
const Assert := preload("res://tests/helpers/assert.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	_test_cache_only_room(failures)
	_test_authored_room_keeps_its_slot(failures)
	_test_rooms_without_equipment_stay_closed(failures)
	_test_settlement_keeps_room_roll(failures)
	_test_room_quality(failures)
	_test_everlife_preview(failures)
	if failures.is_empty():
		print("PASS  test_expedition_loot.gd")
		quit(0)
		return
	for failure in failures:
		printerr("- %s" % failure)
	printerr("FAIL  test_expedition_loot.gd")
	quit(1)


func _room(tags: Array, extra := {}) -> Dictionary:
	var room := {"room_id": "expedition_cache_room", "drop_tags": tags, "boss_id": ""}
	room.merge(extra, true)
	return room


func _test_everlife_preview(failures: Array[String]) -> void:
	var loot := Loot.new()
	var armed: Dictionary = loot.arm_caches(_room(["equipment_general"]),311,3)
	_expect(armed.ok,"open the Everlife preview catalog",failures)
	var ring := {"base_item_id":"vitality_ring","affixes":[{"family_id":"maximum_health","tier":1}]}
	var drop := {"item":ring}
	var before := drop.duplicate(true)
	var handoff := before.duplicate(true)
	Loot.Roads.convert_health(handoff.item)
	_expect(loot.item_name(drop)=="Stout Vitality Ring" and loot.item_name(drop,true)=="Echoing Vitality Ring",
		"the postgame floor must show the converted prefix",failures)
	_expect(loot.inspect_drop(drop,true)==loot.inspect_drop(handoff)
		and loot.leading_modifier(ring,true)==loot.leading_modifier(handoff.item)
		and loot.leading_modifier(ring,true).parameter=="p" and drop==before,
		"inspection and pickup both predict the handoff without mutating the roll",failures)


func _test_cache_only_room(failures: Array[String]) -> void:
	var loot := Loot.new()
	var armed: Dictionary = loot.arm_caches(_room(["equipment_general"]), 311, 2)
	_expect(bool(armed.get("ok", false)) and loot.enabled(), "equipment road arms bonus caches", failures)
	_expect(not bool(loot.spawn_for_source(10, "enemy_death", 4, Vector2(500, 0)).get("ok", false)),
		"an ordinary death must not open a bonus cache", failures)
	_expect(loot.spawn_cache(11, 5, Vector2(600, 0)) and loot.spawn_cache(12, 6, Vector2(700, 0)), "two rare leaders open two caches", failures)
	_expect(not loot.spawn_cache(13, 7, Vector2(800, 0)), "a third cache must not spawn", failures)
	var drops: Array = loot.visible_drops(650.0)
	_expect(drops.size() == 2, "both caches are available pickups", failures)
	# Walk 400 past the first cache: it is left, and stays left on return,
	# after a later spawn and after the room ends.
	_expect(loot.visible_drops(1000.0).size() == 1, "a cache walked 365+ past is left behind", failures)
	_expect(loot.visible_drops(600.0).size() == 1, "a left cache never reappears", failures)
	drops = loot.visible_drops(700.0)
	var before: Dictionary = loot.snapshot()
	var reading := loot.inspect_drop(drops[0])
	_expect(" ".join(reading.words).strip_edges()==loot.item_name(drops[0]) and
		reading.modifiers.size()==drops[0].item.affixes.size() and
		reading.modifiers.front()==loot.leading_modifier(drops[0].item),
		"ground name and affixes come from the real item",failures)
	_expect(loot.snapshot()==before, "inspection cannot collect or reroll a cache",failures)
	var picked: Dictionary = loot.request_pickup(14, true, false, false, String(drops[0].loot_entity_id))
	_expect(bool(picked.get("ok", false)), "cache pickup accepted", failures)
	var missed := loot.process_pickups(15, 100.0, Vector2(800, 0), false, false)
	_expect(missed.size() == 1 and not missed[0].ok and loot.visible_drops(700).size() == 1,
		"rejected pickup leaves the drop and gives no success receipt", failures)
	loot.request_pickup(16, true, false, false, String(drops[0].loot_entity_id))
	var collected := loot.process_pickups(17, 100.0, Vector2(700, 0), false, false)
	_expect(collected.size() == 1 and collected[0].ok and collected[0].item == drops[0].item
		and not loot.item_name(drops[0]).is_empty(), "the prompt and receipt identify the collected item", failures)
	_expect(loot.visible_drops(700.0).is_empty(), "picked and left caches are both gone", failures)
	var receipt: Dictionary = loot.settle("victory")
	var settlement: Dictionary = receipt.get("settlement", {})
	_expect(bool(settlement.get("bonus_only", false)), "cache-only settlement is flagged as bonus", failures)
	var items: Array = settlement.get("items", [])
	_expect(items.size() == 1, "only the picked cache settles; the walked-past cache is left", failures)
	var registry := Items.new()
	registry.load_all()
	for item in items:
		_expect(registry.validate_item_instance(item).is_empty(), "cache item is a legal ItemInstance", failures)
		_expect(int(item.affixes[0].tier) >= 2, "quality 2 cache keeps its tier floor", failures)


func _test_authored_room_keeps_its_slot(failures: Array[String]) -> void:
	var loot := Loot.new()
	var authored := [{"slot_id": "elite_equipment_drop", "source": "enemy_death", "tags": ["equipment_general", "gloves"],
		"pickup_radius": 24.0, "guaranteed": true, "guarantee_family": "carrier_power"}]
	var armed: Dictionary = loot.arm_caches(_room(["equipment_general"], {"loot_slots": authored}), 311, 1)
	_expect(bool(armed.get("ok", false)), "authored room arms caches", failures)
	_expect(loot.spawn_cache(5, 3, Vector2(400, 0)), "rare leader opens a cache in an authored room", failures)
	var spawned: Dictionary = loot.spawn_for_source(9, "enemy_death", 8, Vector2(900, 0))
	_expect(bool(spawned.get("ok", false)) and String(spawned.entity.slot_id) == "elite_equipment_drop",
		"the finale kill still fills the authored slot", failures)
	var drops: Array = loot.visible_drops(500.0)
	_expect(drops.size() == 2 and String(drops[0].slot_id) == "elite_equipment_drop", "authored drop is listed before caches", failures)
	var battle := preload("res://src/game/side_battle.gd").new()
	battle.drops = drops
	battle.x = 400.0
	_expect(battle.pickup_in_reach() == drops[1], "near cache takes priority over a distant authored drop", failures)
	battle.x = 900.0
	_expect(battle.pickup_in_reach() == drops[0], "authored reward can still be collected", failures)
	battle.x = 700.0
	_expect(battle.pickup_in_reach().is_empty(), "no prompt between distant drops", failures)
	_expect(loot.visible_drops(2000.0).size() == 1 and String(loot.visible_drops(2000.0)[0].slot_id) == "elite_equipment_drop",
		"walking past never hides an authored drop", failures)
	_expect(not bool(loot.settle("victory").settlement.get("bonus_only", false)), "authored settlement still replaces the room roll", failures)


func _test_rooms_without_equipment_stay_closed(failures: Array[String]) -> void:
	for tags in [["starter_fixed"], ["inscribe_tally", "rewrite_tally"]]:
		var loot := Loot.new()
		loot.arm_caches(_room(tags), 1, 1)
		_expect(not loot.enabled(), "no caches on %s" % str(tags), failures)
	var boss := Loot.new()
	boss.arm_caches(_room(["equipment_general"], {"boss_id": "threshold_colossus"}), 1, 1)
	_expect(not boss.enabled(), "no caches in the boss arena", failures)


func _test_settlement_keeps_room_roll(failures: Array[String]) -> void:
	var item := {"instance_id": "drop_x"}
	var result := {"room_results": [
		{"room_loot_settlement": {"ok": true, "outcome": "victory", "items": [item], "bonus_only": true}},
		{"room_loot_settlement": {"ok": true, "outcome": "victory", "items": []}},
	]}
	var covered := {}
	var collected: Array = Settlement._collect_room_loot_items(result, covered)
	_expect(collected.size() == 1, "cache items are collected", failures)
	_expect(not covered.has(0) and covered.has(1), "bonus caches keep the room roll; authored ledgers replace it", failures)


func _test_room_quality(failures: Array[String]) -> void:
	var fresh := {"progression": {"completed_node_ids": ["tutorial_ranger_basics"]}}
	var late := {"progression": {"completed_node_ids": ["a", "b", "c", "d", "e", "f", "g"]}}
	_expect(Settlement.room_quality(fresh, {}) == 0, "first contract drops start at quality 0", failures)
	_expect(Settlement.room_quality(late, {}) == 2, "late chapter one drops reach quality 2", failures)
	_expect(Settlement.room_quality(fresh, {"hunt_rank": 3}) == 2, "Stonechannel rank raises quality", failures)
	_expect(Settlement.room_quality(late, {"hunt_rank": 3}) == 3, "quality clamps at 3", failures)


func _expect(condition: bool, message: String, failures: Array[String]) -> void: Assert.expect(condition, message, failures)
