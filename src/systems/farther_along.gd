extends RefCounted

const PATROLS := {
	"side_targeted_equipment": "Targeted Equipment",
	"side_affix_and_law_tallies": "Affixes & Law Tallies",
	"stonechannel_ironfall": "Ironfall",
	"stonechannel_prism": "Prism Ford",
}

static func can_patrol(profile: Dictionary, id: String) -> bool:
	var progress: Dictionary = profile.progression
	return PATROLS.has(id) and progress.proxy_unlocked and int(progress.repeatable_completion_counts.get(id,0)) > 0

static func is_find(item: Dictionary) -> bool:
	for affix in item.affixes:
		if affix.family_id == "piercing_continuation" and int(affix.tier) >= 3:
			return true
	return false

const SITES := {
	"iron": ["Ironfall Galleries", "Iron Warden", "quarry_pass", "Dodge the hammer or withstand the knockback."],
	"prism": ["Prism Court", "Prismatic Matrix", "river_crossing", "Avoid every blue beam in each interval."],
	"blight": ["Blight Gardens", "Blight Keeper", "ruined_village", "No recovery. Keep moving out of the rot."],
	"hush": ["Hushed Hall", "Sequence Breaker", "snowbound_road", "A pulse breaks your draw and clears your mark."],
}
const INTERVAL := 240
const DURATION := INTERVAL * 3
const FAMILIES := ["piercing_continuation", "carrier_power", "projectile_lifetime", "turn_response", "critical_chance"]

static func complete(proofs: Array, id: String) -> bool:
	for part in 4:
		if id + str(part) not in proofs:
			return false
	return true

static func ready(proofs: Array) -> bool:
	for site in SITES:
		if not complete(proofs, site):
			return false
	return true

static func valid(record: Dictionary) -> bool:
	var seen := {}
	for entry in record.proofs:
		if not entry is String or entry.left(-1) not in SITES or entry.right(1) not in ["0","1","2","3"] or seen.has(entry):
			return false
		seen[entry] = true
	return not record.unlocked or ready(record.proofs)

## Every candidate fits both gloves and rings. At most three other
## properties are occupied. Keep tier, slot, item identity and forge seed.
static func convert_health(item: Dictionary) -> String:
	var used := []
	for affix in item.affixes:
		used.append(affix.family_id)
	for affix in item.affixes:
		if affix.family_id == "maximum_health":
			for family in FAMILIES:
				if family not in used:
					affix.family_id = family
					return family
	return ""

static func retire_health(items: Array) -> Dictionary:
	var totals := {}
	for item in items:
		var name := convert_health(item)
		if not name.is_empty():
			totals[name] = totals.get(name, 0) + 1
	return totals
