class_name CombatRoomLoot
extends RefCounted

## Composition adapter for the single room-loot authority.
##
## Main owns the room lifecycle and input boundary, while
## TargetCombatRoomLoot owns every loot entity, pickup request, deterministic
## materialization and settlement transition.  This adapter preserves the
## room-facing protocol used by the game shell without keeping a second ledger.

const Roads := preload("res://src/systems/farther_along.gd")
const Names := preload("res://src/localization/gear_names.gd")
const AuthorityScript := preload("res://src/runtime/combat/combat_room_loot_rebuild.gd")
const GeneratorScript := preload("res://src/systems/equipment_drop_generator.gd")
const PlacementPortScript := preload("res://src/runtime/world/room_loot_placement_port.gd")
const CoreResult := preload("res://src/core/result.gd")

## Rare expedition packs may leave this many bonus caches per room.
const CACHE_PREFIX := "cache_"
const CACHE_SLOTS := ["cache_rare_1", "cache_rare_2"]
const CACHE_RADIUS := 24.0
## Matches the side room's walk-past distance for an ignored drop.
const CACHE_LEFT_BEHIND := 365.0

var _authority: TargetCombatRoomLoot = null
var _items: EarlyItemRegistry
var _bonus_only := false
var _left_caches := {}


class CachePlacement extends PlacementPortScript:
	func is_position_clear(position: Vector2, radius: float) -> bool:
		return position.is_finite() and position.y == 0 and position.x >= radius


func reset() -> void:
	_authority = null
	_items = null
	_bonus_only = false
	_left_caches.clear()


## Adds bonus cache slots for a side-view expedition room. Authored slots are
## kept as they are; equipment tags come from the room and `quality` comes
## from the run. Rooms without equipment tags (tutorial, tallies, boss) stay
## unchanged. Call before anything has spawned.
func arm_caches(room: Dictionary, root_seed: int, quality: int) -> Dictionary:
	if _authority != null and not (_authority.snapshot().get("entities", []) as Array).is_empty():
		return CoreResult.failure("loot_caches_after_spawn")
	var tags: Array = []
	for value in room.get("drop_tags", []):
		if value is String and (String(value) in GeneratorScript.GENERAL_TAGS or GeneratorScript.SLOT_TAGS.has(value) or GeneratorScript.FAMILY_TAGS.has(value)):
			tags.append(String(value))
	if tags.is_empty() or String(room.get("boss_id", "")) != "":
		return {"ok": true, "error": "", "enabled": enabled()}
	tags.append(GeneratorScript.quality_tag(quality))
	var authored: Array = (room.get("loot_slots", []) as Array).duplicate(true) if room.get("loot_slots", []) is Array else []
	var slots := authored.duplicate(true)
	for slot_id in CACHE_SLOTS:
		slots.append({"slot_id": slot_id, "source": "enemy_death", "tags": tags.duplicate(), "pickup_radius": CACHE_RADIUS, "guaranteed": false})
	var armed := room.duplicate(true)
	armed["loot_slots"] = slots
	var items := preload("res://src/content/early_item_registry.gd").new()
	if not items.load_all().is_empty():
		return CoreResult.failure("loot_item_registry_unavailable")
	var previous := _authority
	var original := _items
	var configured := configure(armed, String(room.get("room_id", "")), root_seed, items, CachePlacement.new())
	if not bool(configured.get("ok", false)):
		_authority = previous
		_items = original
		return configured
	_bonus_only = authored.is_empty()
	return configured


## Available drops, authored before bonus caches, then by id. A cache the
## Ranger has walked more than CACHE_LEFT_BEHIND past stays left for the rest
## of the room, including after a later spawn or the room's end.
func visible_drops(player_x: float) -> Array:
	if _authority == null:
		return []
	var authored := []
	var caches := []
	for entity in _authority.snapshot().get("entities", []):
		if not entity is Dictionary or String(entity.get("state", "")) != "available":
			continue
		var entity_id := String(entity.get("loot_entity_id", ""))
		if not String(entity.get("slot_id", "")).begins_with(CACHE_PREFIX):
			authored.append(entity)
		elif _left_caches.has(entity_id):
			continue
		elif player_x - float((entity.get("position", Vector2.ZERO) as Vector2).x) > CACHE_LEFT_BEHIND:
			_left_caches[entity_id] = true
		else:
			caches.append(entity)
	return authored + caches


## Spawns the next free bonus cache at a rare kill; false when none remain.
func spawn_cache(tick: int, source_entity_id: int, position: Vector2) -> bool:
	if _authority == null:
		return false
	var spawned := _authority.snapshot().get("spawned_slots", {}) as Dictionary
	for slot_id in CACHE_SLOTS:
		if spawned.has(slot_id):
			continue
		var result := spawn_for_source(tick, "enemy_death", source_entity_id, position, slot_id)
		return bool(result.get("ok", false))
	return false


func configure(
	room: Dictionary,
	room_id: String,
	root_seed: int,
	item_registry,
	placement_port: Variant
) -> Dictionary:
	reset()
	if not room.has("loot_slots"):
		return {"ok": true, "error": "", "enabled": false}
	var slots_value: Variant = room.get("loot_slots")
	if not slots_value is Array:
		return CoreResult.failure("invalid_loot_slots")
	if (slots_value as Array).is_empty():
		return {"ok": true, "error": "", "enabled": false}
	if item_registry == null:
		return CoreResult.failure("loot_item_registry_unavailable")
	if not placement_port is PlacementPortScript:
		return CoreResult.failure("loot_placement_port_required")
	var generator := GeneratorScript.new(item_registry)
	var authority := AuthorityScript.new()
	var configured: Dictionary = authority.configure(room_id, root_seed, slots_value, generator, placement_port)
	if not bool(configured.get("ok", false)):
		return configured
	_authority = authority
	_items = item_registry
	return {"ok": true, "error": "", "enabled": true}


# Everlife changes health rolls on handoff. Preview that same conversion
# without writing to a drop, to a pickup receipt or to the loot authority.
func _shown_item(item: Dictionary, immortal: bool) -> Dictionary:
	if immortal:
		for affix: Dictionary in item.get("affixes",[]):
			if affix.family_id=="maximum_health":
				var preview := item.duplicate(true)
				Roads.convert_health(preview)
				return preview
	return item


func item_name(drop: Dictionary, immortal := false) -> String:
	var base_id := String(drop.item.base_item_id)
	if _items==null:
		return ""
	var base := String(_items.base_items.get(base_id,{}).get("name",""))
	return Names.title(_shown_item(drop.item,immortal),base)


# Use the materialized drop. A look at the gear cannot open another slot,
# roll again, claim it, or trigger one of the placement rules.
func inspect_drop(drop: Dictionary, immortal := false) -> Dictionary:
	if _items==null or drop.is_empty():
		return {}
	var item := _shown_item(drop.item,immortal)
	var base: Dictionary = _items.base_items.get(item.base_item_id,{})
	if base.is_empty():
		return {}
	var modifiers: Array[Dictionary] = []
	for affix: Dictionary in item.get("affixes",[]):
		var modifier := _items.modifier_for_affix(affix.family_id,affix.tier)
		if modifier.is_empty() or modifier.parameter not in Names.STATS:
			return {}
		modifiers.append(modifier)
	return {"words":Names.title_words(item,base.name),"modifiers":modifiers}


func leading_modifier(item: Dictionary, immortal := false) -> Dictionary:
	var affixes: Array = _shown_item(item,immortal).get("affixes",[])
	if _items == null or affixes.is_empty():
		return {}
	return _items.modifier_for_affix(affixes[0].family_id,affixes[0].tier)


func enabled() -> bool:
	return _authority != null


func has_unsettled_entities() -> bool:
	if _authority == null:
		return false
	var settlement: Dictionary = _authority.settlement_snapshot()
	if not settlement.is_empty():
		return false
	return not (_authority.snapshot().get("entities", []) as Array).is_empty()


func spawn_for_source(tick: int, source: String, source_entity_id: int, position: Vector2, slot_id: String = "") -> Dictionary:
	if _authority == null or not position.is_finite():
		return CoreResult.failure("room_loot_disabled")
	if source not in ["enemy_death", "wave_clear"]:
		return CoreResult.failure("invalid_loot_source")
	var source_key := "wave_clear" if source_entity_id <= 0 else "enemy/%d" % source_entity_id
	var result: Dictionary = _authority.spawn(tick, {
		"tick": tick,
		"room_id": _authority.room_id,
		"source": source,
		"source_entity_key": source_key,
		"position": position,
		"slot_id": slot_id,
	})
	return result


func request_pickup(tick: int, active: bool, battle_over: bool, battle_victory: bool, loot_entity_id: String) -> Dictionary:
	if _authority == null:
		return CoreResult.failure("room_loot_disabled")
	# A victory ends combat but leaves the room open for an explicit loot window.
	# Defeat closes the room immediately and never permits a queued pickup.
	if not active or (battle_over and not battle_victory):
		return CoreResult.failure("loot_pickup_room_inactive")
	var result: Dictionary = _authority.request_pickup(tick, "ranger", loot_entity_id.strip_edges())
	if bool(result.get("ok", false)):
		result["accepted"] = true
		result["queued"] = true
	else:
		result["accepted"] = false
	return result


func process_pickups(tick: int, player_health: float, player_position: Vector2, battle_over: bool, battle_victory: bool) -> Array[Dictionary]:
	if _authority == null:
		return []
	return _authority.commit_pickups(tick, player_health, player_position, battle_over, battle_victory)


func settle(outcome: String) -> Dictionary:
	if _authority == null:
		return {"ok": true, "error": "", "enabled": false, "settlement": {}}
	var settled: Dictionary = _authority.settle(outcome)
	if not bool(settled.get("ok", false)):
		return CoreResult.failure("loot_settlement_failed:%s" % String(settled.get("error", "invalid_receipt")))
	var receipt := settled.duplicate(true)
	if _bonus_only:
		receipt["bonus_only"] = true
	return {"ok": true, "error": "", "enabled": true, "settlement": receipt}


func settlement_snapshot() -> Dictionary:
	if _authority == null:
		return {}
	return _authority.settlement_snapshot()


func snapshot() -> Dictionary:
	if _authority == null:
		return {"enabled": false, "entities": [], "events": [], "settlement": {}}
	var result: Dictionary = _authority.snapshot()
	result["enabled"] = true
	return result
