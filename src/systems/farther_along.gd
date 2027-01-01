extends RefCounted

const PATROLS := {
	"side_targeted_equipment": "Gear Hunt",
	"side_affix_and_law_tallies": "Arrow Gear and Tokens",
	"stonechannel_ironfall": "Ironfall",
	"stonechannel_prism": "Prism Ford",
}

static func can_patrol(profile: Dictionary, id: String) -> bool:
	var progress: Dictionary = profile.progression
	return PATROLS.has(id) and progress.proxy_unlocked and int(progress.repeatable_completion_counts.get(id,0)) > 0

const TARGETS := {
	"growth":"Stop for more arrows per hit (R)",
	"hits":"Stop for 10% more expected hits per shot",
	"piercing_continuation": "Stop at Tier III+ Chain Chance",
	"projectile_lifetime": "Stop at Tier III+ Chain Duration",
	"projectile_speed": "Stop at Tier III+ Arrow Speed",
	"seeking_distance": "Stop at Tier III+ Range",
	"turn_response": "Stop at Tier III+ Turn Time",
	"carrier_power": "Stop at Tier III+ Damage",
	"critical_chance": "Stop at Tier III+ Crit Chance",
	"maximum_health": "Stop at Tier III+ Max Health",
	"three": "Stop at 3 or more affixes"
}

static func can_seek(profile: Dictionary, target: String) -> bool:
	return target in TARGETS and not (target=="maximum_health" and profile.get("immortality",{}).get("unlocked",false))


static func is_find(item: Dictionary, target := "piercing_continuation") -> bool:
	if target in ["growth","hits"] or not TARGETS.has(target):
		return false
	if target == "three":
		return item.affixes.size() >= 3
	for affix in item.affixes:
		if affix.family_id == target and int(affix.tier) >= 3:
			return true
	return false

## Compare the resolved builds independently of the display precision.
## No extra rolls, equipment swaps or recorded trials are needed.
static func shot_value(build: Dictionary) -> BigValue:
	var raw: Dictionary = build.get("total_events",{})
	if not raw.has("layer") or not raw.has("magnitude"):
		return null
	return BigValue.from_components(int(raw.layer),float(raw.magnitude))


static func raises_hits(before: Dictionary, after: Dictionary) -> bool:
	var current := shot_value(before)
	var next := shot_value(after)
	if current == null or next == null or current.is_zero() or next.compare(current) <= 0:
		return false
	# Form the threshold as a sum so exact decimal boundaries such as
	# 100 -> 110 are inclusive for ordinary counts.
	var threshold := current.add(current.multiply(BigValue.from_float(.1)))
	return next.compare(threshold) >= 0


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
