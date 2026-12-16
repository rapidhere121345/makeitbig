extends RefCounted
## A hunt's saved win count is its only persistent state. Each clear raises
## the pressure and focuses one more of the three settlement rolls.
const IRON := "stonechannel_ironfall"
const PRISM := "stonechannel_prism"
const FAMILIES := {IRON: "maximum_health", PRISM: "piercing_continuation"}
const MAX_RANK := 3


static func rank_for(contract_id: String, counts: Dictionary) -> int:
	if not FAMILIES.has(contract_id):
		return 0
	return 1 + clampi(int(counts.get(contract_id, 0)), 0, MAX_RANK - 1)


static func prepare(plan: Dictionary, counts: Dictionary) -> void:
	var rank := rank_for(plan.contract_id, counts)
	if rank == 0:
		return
	plan.hunt_rank = rank
	for index in rank:
		plan.rooms[index].guarantee_family = FAMILIES[plan.contract_id]
