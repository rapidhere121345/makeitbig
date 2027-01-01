class_name RouteSnapshots
extends RefCounted

## Route snapshot builders extracted from GameRoot. These assemble the loadout
## facility data, the campaign contract board, and the active-build view,
## reading application state, the last contract and the prototype-debug seed
## override through GameRoot's public API.
const CharacterProgressionScript = preload("res://src/systems/character_progression.gd")
const EarlyCampaignRegistryScript = preload("res://src/content/early_campaign_registry.gd")
const ProfileRules := preload("res://src/game/application/profile_rules.gd")
const Settlement := preload("res://src/game/application/room_drop_settlement.gd")
const Hunts := preload("res://src/systems/stonechannel.gd")
const EarlyItemRegistryScript = preload("res://src/content/early_item_registry.gd")

var _root: GameRoot


func _init(root: GameRoot) -> void:
	_root = root


## An old receipt is permanent. Only compare unmodified items which still
## belong to this Ranger, and only for the handful of drops on this receipt.
func reward_previews(receipt: Dictionary) -> Dictionary:
	var rewards: Variant = receipt.get("rewards")
	if not receipt.get("expedition",false) or not rewards is Dictionary:
		return {}
	var drops: Variant = rewards.get("equipment_drops")
	if not drops is Array or drops.is_empty():
		return {}
	var previews := {}
	var profile: Dictionary = _root.application_state.profile
	for drop in drops:
		if not drop is Dictionary or not drop.get("instance_id") is String:
			continue
		var id: String = drop.instance_id
		if id.is_empty() or previews.has(id) or ProfileRules.owned_equipment(profile,id)!=drop:
			continue
		var preview: Dictionary = _root.application_state.preview_equip_item(id)
		if preview.get("ok",false) and preview.slot==drop.get("slot"):
			var pair := {"current":preview.current_resolved,"candidate":preview.resolved_build}
			if preview.slot in ["ring_1","gloves"]:
				var worn: String = profile.active_build.equipped_item_ids.get(preview.slot,"")
				var move: Dictionary = _root.application_state.move_effect(id,worn,false)
				if move.ok:
					pair["transfer"] = {"effect":move.effect,"build":move.resolved_build}
			previews[id] = pair
	return previews


func loadout_facility_snapshot() -> Dictionary:
	var snapshot: Dictionary = _root.application_state.early_game_snapshot().duplicate(true)
	if not bool(snapshot.get("ok", false)):
		return snapshot
	var profile_snapshot: Dictionary = _root.application_state.profile
	snapshot["expedition"] = _root.side_view
	snapshot["ranger_level"] = CharacterProgressionScript.snapshot(profile_snapshot.get("character", {})).level
	var inventory_value: Variant = profile_snapshot.get("inventory", {})
	var inventory: Dictionary = inventory_value if inventory_value is Dictionary else {}
	var equipment_value: Variant = inventory.get("equipment", [])
	snapshot["inventory_equipment"] = (equipment_value as Array).duplicate(true) if equipment_value is Array else []
	snapshot["resolved_build"] = _root.application_state.resolved_build_snapshot().duplicate(true)
	var equip_previews := {}
	var salvage_previews := {}
	for item_value in (snapshot.inventory_equipment as Array):
		if not item_value is Dictionary:
			continue
		var instance_id := String((item_value as Dictionary).get("instance_id", ""))
		var preview: Dictionary = _root.application_state.preview_equip_item(instance_id)
		if bool(preview.get("ok", false)):
			if preview.slot in ["gloves", "ring_1"]:
				var source_id := String(profile_snapshot.active_build.equipped_item_ids.get(preview.slot, ""))
				var move: Dictionary = _root.application_state.move_effect(instance_id, source_id, false)
				if move.ok:
					preview["transfer"] = move
			equip_previews[instance_id] = preview.duplicate(true)
		var salvage: Dictionary = _root.application_state.salvage_item_preview(instance_id)
		if bool(salvage.get("ok", false)):
			salvage_previews[instance_id] = salvage.duplicate(true)
	snapshot["equip_previews"] = equip_previews
	snapshot["salvage_previews"] = salvage_previews
	snapshot["equipment_slots"] = EarlyItemRegistryScript.EQUIPMENT_SLOTS.duplicate()
	snapshot["prototype_open_slots"] = EarlyItemRegistryScript.PROTOTYPE_OPEN_SLOTS.duplicate()
	var registry = EarlyItemRegistryScript.new()
	var load_errors: Array[String] = registry.load_all()
	if not load_errors.is_empty():
		snapshot["loadout_errors"] = load_errors.duplicate()
		return snapshot
	snapshot["base_items"] = registry.base_items.duplicate(true)
	snapshot["affix_families"] = registry.affix_families.duplicate(true)
	return snapshot


func campaign_contract_snapshot(resolved: Dictionary = {}) -> Dictionary:
	var progress: Dictionary = _root.application_state.campaign_progress_snapshot()
	if not bool(progress.get("ok", false)):
		return progress
	var registry = EarlyCampaignRegistryScript.new()
	var load_errors: Array[String] = registry.load_campaign()
	if not load_errors.is_empty():
		return {"ok": false, "error": "campaign_content_invalid", "details": load_errors.duplicate()}
	var completed_value: Variant = progress.get("completed_node_ids", [])
	var available_value: Variant = progress.get("available_node_ids", [])
	var completed: Array = completed_value if completed_value is Array else []
	var available: Array = available_value if available_value is Array else []
	var profile_snapshot: Dictionary = _root.application_state.profile
	var progression_value: Variant = profile_snapshot.get("progression", {})
	var progression: Dictionary = progression_value if progression_value is Dictionary else {}
	var repeatable_counts_value: Variant = progression.get("repeatable_completion_counts", {})
	var repeatable_counts: Dictionary = repeatable_counts_value if repeatable_counts_value is Dictionary else {}
	var node_ids: Array[String] = registry.mainline_order()
	for side_id in _root.EARLY_SIDE_NODE_IDS:
		node_ids.append(side_id)
	if _root.side_view and "auto_certification" in completed:
		for hunt_id in Hunts.FAMILIES:
			node_ids.append(hunt_id)
	var last_contract: Dictionary = _root.last_contract
	var nodes: Array[Dictionary] = []
	for node_id in node_ids:
		var node: Dictionary = registry.get_node(node_id)
		if node.is_empty():
			continue
		var room_count := 1
		if node.has("room_sequence") and node.room_sequence is Array:
			room_count = maxi(1, (node.room_sequence as Array).size())
		elif node.has("room_template") and node.room_template is Dictionary:
			room_count = maxi(1, int((node.room_template as Dictionary).get("room_count", 1)))
		var node_snapshot := {
			"id": node_id,
			"kind": String(node.get("kind", "")),
			"available": node_id in available,
			"completed": node_id in completed,
			"repeatable": bool(node.get("repeatable", false)),
			"allowed_modes": (node.get("allowed_modes", []) as Array).duplicate(),
			"room_count": room_count,
			"drop_tags": (node.get("drop_tags", []) as Array).duplicate(),
			"first_reward_tags": (node.get("first_reward_tags", []) as Array).duplicate(),
			"experience_reward": CharacterProgressionScript.contract_experience(node_id, node_id not in completed),
			"unlock_prerequisites": (node.get("unlock_prerequisites", []) as Array).duplicate(),
		}
		if bool(node_snapshot.repeatable):
			var completion_count := maxi(0, int(repeatable_counts.get(node_id, 0)))
			var suggested_seed := int(_root.DEFAULT_CONTRACT.seed) + completion_count
			if String(last_contract.get("contract_id", "")) == node_id:
				suggested_seed = int(last_contract.get("seed", suggested_seed))
				var last_outcome := String(_root.application_state.last_result.get("outcome", "")).to_lower()
				if last_outcome in ["victory", "final_victory"]:
					suggested_seed = suggested_seed + 1 if suggested_seed < 2147483647 else -2147483648
			# These jobs never grant the prerequisite unlocks in the content
			# tags. Show the actual guaranteed property and its source.
			node_snapshot.first_reward_tags = []
			if node_id == Settlement.PITY_SIDE_CONTRACT_ID and node_snapshot.available:
				var current: Dictionary = _root.application_state.resolved_build_snapshot() if resolved.is_empty() else resolved
				node_snapshot["cycle_affix"] = Settlement.guaranteed_affix(current)
				var period := Settlement.PITY_TRIGGER_PERIOD
				node_snapshot["cycle_target"] = (completion_count / period + 1) * period
				node_snapshot["cycle_due"] = completion_count + 1 == node_snapshot.cycle_target
			elif node_id == "side_targeted_equipment":
				for room: Dictionary in node.get("room_template",{}).get("room_overrides",[]):
					for item: Dictionary in room.get("loot_slots",[]):
						if item.get("guaranteed",false) and item.has("guarantee_family"):
							node_snapshot["pickup_affix"] = item.guarantee_family
			if Hunts.FAMILIES.has(node_id):
				node_snapshot["hunt_rank"] = Hunts.rank_for(node_id, repeatable_counts)
			node_snapshot["completion_count"] = completion_count
			node_snapshot["next_attempt_number"] = completion_count + 1
			node_snapshot["suggested_seed"] = suggested_seed
		if _root.prototype_debug.has_seed:
			node_snapshot["suggested_seed"] = _root.prototype_debug.seed_override
		nodes.append(node_snapshot)
	var result := progress.duplicate(true)
	result["nodes"] = nodes
	return result


func active_build_from_snapshot(snapshot: Dictionary) -> Dictionary:
	var nested: Variant = snapshot.get("active_build", snapshot)
	return (nested as Dictionary).duplicate(true) if nested is Dictionary else {}
