class_name RangerSkillRules
extends RefCounted

## Single mechanical source for the early ranger actions. Combat consumes these
## constants directly; player-facing content repeats the values only as a
## validated projection so prose and authority cannot drift silently.

const TICKS_PER_SECOND := 30

const PIERCING_ARROW_COOLDOWN_TICKS := 13
const PIERCING_ARROW_WINDUP_TICKS := 5
const PIERCING_ARROW_RECOVERY_TICKS := 5
const PIERCING_ARROW_ACTION_TICKS := PIERCING_ARROW_WINDUP_TICKS + PIERCING_ARROW_RECOVERY_TICKS
## Combat event stream source id of the Ranger's released arrows.
const PIERCING_ARROW_SOURCE_ID := "ranger/piercing_arrow"
const ACTION_INPUT_BUFFER_TICKS := 4
const MOBILITY_INPUT_BUFFER_TICKS := 3

const DODGE_SPEED := 650.0
const DODGE_DURATION_TICKS := 5
const DODGE_COOLDOWN_TICKS := 35

const HUNTER_MARK_RANGE_MULTIPLIER := 1.5
const HUNTER_MARK_DURATION_TICKS := 180
const HUNTER_MARK_COOLDOWN_TICKS := 240
const HUNTER_MARK_DAMAGE_MULTIPLIER := 1.25
const P_OVERFLOW_DAMAGE_BASE_EFFICIENCY := 1.0

const DASH_DURATION_TICKS := 6
const DASH_COOLDOWN_TICKS := 90
const DASH_TOTAL_DISTANCE := 180.0

# These techniques unlock with XP in side-view combat and never consume a build slot.
const TECHNIQUES := {
	"volley": {"level":3, "key":"R", "title":"Volley", "radius":110.0,
		"cooldown_ticks":180, "power":1.8, "life":18,
		"tip":"Rain arrows on the target and nearby enemies."},
	"frost": {"level":5, "key":"X", "title":"Frost Ring", "radius":190.0,
		"cooldown_ticks":270, "power":0.8, "life":22,
		"tip":"Hit nearby foes and freeze ordinary enemies for 1.5 s."},
}
const FREEZE_TICKS := 45

const CONTENT_FACTS := {
	"piercing_arrow": {
		"cooldown_ticks": PIERCING_ARROW_COOLDOWN_TICKS,
		"duration_ticks": PIERCING_ARROW_ACTION_TICKS,
		"displacement_units": 0.0,
		"speed_units_per_second": 0.0,
		"invulnerable": false,
	},
	"hunter_mark": {
		"cooldown_ticks": HUNTER_MARK_COOLDOWN_TICKS,
		"duration_ticks": HUNTER_MARK_DURATION_TICKS,
		"displacement_units": 0.0,
		"speed_units_per_second": 0.0,
		"invulnerable": false,
	},
	"dash": {
		"cooldown_ticks": DASH_COOLDOWN_TICKS,
		"duration_ticks": DASH_DURATION_TICKS,
		"displacement_units": DASH_TOTAL_DISTANCE,
		"speed_units_per_second": 0.0,
		"invulnerable": false,
	},
	"basic_dodge": {
		"cooldown_ticks": DODGE_COOLDOWN_TICKS,
		"duration_ticks": DODGE_DURATION_TICKS,
		"displacement_units": 0.0,
		"speed_units_per_second": DODGE_SPEED,
		"invulnerable": true,
	},
}


## The same rounded ticks drive side-view actions, the belt and the field guide.
static func cooldown_ticks(action: String, talents: Dictionary) -> int:
	if action == "basic_dodge":
		var reduction := float(talents.get("dodge_cooldown_reduction", 0))
		return maxi(1, roundi(DODGE_COOLDOWN_TICKS * (1.0 - reduction)))
	return int(CONTENT_FACTS.get(action, TECHNIQUES.get(action, {})).get("cooldown_ticks", 0))


static func mark_duration_ticks(talents: Dictionary) -> int:
	return roundi(HUNTER_MARK_DURATION_TICKS * (1.0 + float(talents.get("hunter_mark_duration_multiplier", 0))))


static func dash_duration_ticks(talents: Dictionary) -> int:
	return maxi(1, roundi(DASH_DURATION_TICKS * (1.0 + float(talents.get("dash_duration_multiplier", 0)))))
