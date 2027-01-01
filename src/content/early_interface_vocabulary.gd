class_name EarlyInterfaceVocabulary
extends RefCounted

## The single shared player-facing vocabulary for early build interfaces.
## Systems keep raw ids for resolution and diagnostics; player copy asks here.

const PLAYER_NAMES := {
	"quick_draw": "Quick Draw",
	"piercing_continuation": "Arrow Chaining",
	"breedable_event": "Split Shot",
	"branch_hit_counter": "Branch Tally",
	"branch_target_history": "Shared Prey",
	"lineage_lifetime_pause": "Fleeting Shadow",
}


const ADVICE_GLOVES := "Wear gloves with Split Shot, then look for Shared Prey on a ring."
const ADVICE_RING := "Wear a ring with Shared Prey so a successful chain sends two arrows."
const ADVICE_CHAIN := "Look for gear that raises Chain Chance, then test again."
const ADVICE_CRITICAL := "Raise Chain Chance a little and test for exponential growth."
const ADVICE_COMBAT := "Try this build in a hunt and see how often the arrows hit."
const ADVICE_VERIFY := "Test this build again to see how its arrows chain."
const LEGACY_ADVICE := {
	"Add the Breedable Child Arrows interface so descendants can keep branching.": ADVICE_GLOVES,
	"Add the Branch Target History interface to keep tracking branched descendants.": ADVICE_RING,
	"Find affixes that increase continuation chance, then return to Training to verify.": ADVICE_CHAIN,
	"Try a small increase in continuation chance, then test whether growth exceeds critical.": ADVICE_CRITICAL,
	"Enter combat to check survival and hit consistency.": ADVICE_COMBAT,
	"Train again to verify this preset's continuation growth.": ADVICE_VERIFY,
}


static func advice_for_display(saved: String) -> String:
	# Only substitute known hints from older reports. Never rebuild or
	# overwrite the player's record from the build they wear today.
	if saved.begins_with("Add the missing interfaces: ") or (
		saved.begins_with("Look for gear with ") and saved.contains("Unknown Interface (")
	):
		return "Check the missing effects listed under Current Build."
	return LEGACY_ADVICE.get(saved,saved)


static func player_name(raw_id: String, diagnostic := false) -> String:
	var normalized_id := raw_id.strip_edges()
	var known_name := String(PLAYER_NAMES.get(normalized_id, "")).strip_edges()
	if not known_name.is_empty():
		return known_name
	return "Unknown Interface (%s)" % normalized_id if diagnostic else "Unknown Effect"


static func player_names() -> Dictionary:
	return PLAYER_NAMES.duplicate()
