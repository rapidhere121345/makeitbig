extends RefCounted
## A read-only companion to the talent catalogue. Use the actual resolver with
## a copy of the talent list. Equipment, the save and the active build stay put.
const Build := preload("build_resolution.gd")
const Compiler := preload("res://src/systems/talent_build.gd")
const Rules := preload("res://src/content/ranger_skill_rules.gd")


static func attach(profile: Dictionary, snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	var compiler := Compiler.new()
	var raw: Dictionary = profile.talents
	var now := _resolve(profile,raw)
	if now.is_empty():
		return
	snapshot["talent_readings"] = now
	snapshot["equipped_skills"] = profile.active_build.get("skills",[]).duplicate()
	snapshot["talent_forecasts"] = {}
	snapshot["stance_readings"] = {}
	var keys := 0
	for tree: Dictionary in snapshot.trees:
		if not tree.available:
			continue
		for node: Dictionary in tree.nodes:
			if node.keystone and node.allocated:
				keys += 1
			if not node.allocated and not node.can_allocate:
				continue
			var candidate := raw.duplicate(true)
			if node.allocated:
				candidate.allocated_ids.erase(node.id)
				var test := compiler.validate(candidate,snapshot.points_earned,snapshot.unlocked_classes)
				if not test.ok:
					continue
			else:
				candidate.allocated_ids.append(node.id)
			var next := _resolve(profile,candidate)
			if not next.is_empty():
				snapshot.talent_forecasts[node.id] = next
	snapshot["keystones"] = keys
	if snapshot.stance_available:
		for stance in ["near","mid","far"]:
			var candidate := raw.duplicate(true)
			candidate.stance = stance
			snapshot.stance_readings[stance] = _resolve(profile,candidate)


static func _resolve(profile: Dictionary, talents: Dictionary) -> Dictionary:
	var draft := profile.duplicate()
	draft.talents = talents
	var result := Build.resolve_active_build(draft,profile.active_build)
	if not result.ok:
		return {}
	var modifiers: Dictionary = result.talent_capabilities
	var values: Dictionary = result.final_parameters.duplicate()
	values["generations"] = result.generation_count
	values["total_events"] = result.total_events.duplicate()
	values["period"] = result.generation_time
	values["draw"] = modifiers.get("three_skill_rhythm_windup_ticks",Rules.PIERCING_ARROW_WINDUP_TICKS)
	values["dash"] = Rules.dash_duration_ticks(modifiers)
	values["dodge"] = Rules.cooldown_ticks("basic_dodge",modifiers)
	values["mark"] = Rules.mark_duration_ticks(modifiers)
	values["critical"] = modifiers.get("first_critical_bonus_generations",0)
	values["saved"] = modifiers.get("expiry_payload_retention",0.0)
	values["grace"] = modifiers.get("lost_mark_candidate_ticks",0)
	values["preserved"] = bool(modifiers.get("mobility_preserves_mark_and_lineage",false))
	values["insight"] = bool(modifiers.get("growth_snapshot_details",false))
	values["efficiency"] = Rules.P_OVERFLOW_DAMAGE_BASE_EFFICIENCY+float(modifiers.get("p_overflow_damage_efficiency_bonus",0.0))
	return values
