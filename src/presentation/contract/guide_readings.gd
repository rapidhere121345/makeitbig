extends RefCounted
## Only values available before departure. Field bonuses and Spire rules
## are deliberately left out of these ordinary road readings.
const Rules := preload("res://src/content/ranger_skill_rules.gd")
const Build := preload("res://src/presentation/contract_build_text.gd")
const Cells := preload("res://src/presentation/arena_hud/hud_skill_cells.gd")
const ORDER := ["build","piercing_arrow","hunter_mark","dash","basic_dodge","volley","frost"]
const GATES := {
	"hunter_mark":"Clear Main 01 · First Hunt",
	"dash":"Clear Main 02 · Raiders and Mages",
}
const STATS := preload("res://src/presentation/player_readable_build.gd").COMPACT_LABELS
var stats: Dictionary
var talents: Dictionary
var titles := {"build":"Current Loadout"}
var keys := {}
var unlocks := {}
var names := {}
var report := "Unverified"
var ratio := ""
var readings := {}
var level := 1
var successors := 1


func configure(snapshot: Dictionary, ranger_level: int, registry: EarlySkillRegistry, readable: PlayerReadableBuild) -> void:
	var resolved: Dictionary = snapshot.get("resolved_build", {})
	var build: Dictionary = snapshot.get("active_build", snapshot)
	level = ranger_level
	stats = resolved.get("final_parameters", {})
	talents = resolved.get("talent_capabilities", {})
	successors = 2 if float(resolved.get("R", 0.0)) > float(stats.get("p", 0.0)) else 1
	report = Build.growth_conclusion(resolved, snapshot.get("training", {}))
	var record := Build.matched_training_report(snapshot.get("training",{}),resolved.get("build_fingerprint",""))
	var r: Variant = record.get("R",record.get("r"))
	ratio = ""
	if report != "Unverified" and (r is int or r is float) and is_finite(r) and r>=0:
		ratio = "%.2f" % r
	var active := Build.component_values(build, resolved, "skills", "skill_id")
	unlocks.clear()
	for slot: Dictionary in Cells.SKILL_SLOTS:
		var id: String = slot.slot_id
		keys[id] = Cells.SLOT_PRIMARY_KEYS[slot.node_name]
		titles[id] = registry.get_skill(id).get("name","Skill")
		if id in GATES and id not in active:
			unlocks[id] = GATES[id]
	for id: String in Rules.TECHNIQUES:
		var info: Dictionary = Rules.TECHNIQUES[id]
		titles[id] = info.title
		keys[id] = info.key
		if level < int(info.level):
			unlocks[id] = "Unlocks at Lv.%d" % info.level
	readings.clear()
	for key: String in STATS:
		var value := readable.format_parameter_value(key,stats.get(key))
		readings[key] = value.trim_suffix(" distance units")
	var runes := Build.component_values(build,resolved,"runes","rune_ids")
	var laws := Build.component_values(build,resolved,"laws","law_ids")
	if laws.is_empty():
		laws = Build.component_values(build,resolved,"rules","law_ids")
	if laws.is_empty():
		laws = Build.component_values(build,resolved,"law","law_ids")
	names.Rune = runes.map(readable.rune_title) if not runes.is_empty() else ["None"]
	names.Law = laws.map(readable.law_title) if not laws.is_empty() else ["None"]


func _number(value: float) -> String:
	return ("%.2f" % value).trim_suffix("0").trim_suffix("0").trim_suffix(".")


func seconds(ticks: int) -> String:
	return "%s s" % _number(float(ticks) / Rules.TICKS_PER_SECOND)


func figures(id: String) -> Dictionary:
	var cooldown := seconds(Rules.cooldown_ticks(id,talents))
	match id:
		"piercing_arrow":
			return {"Cooldown":cooldown,"Range":readings.d,"Chain Chance":readings.p}
		"basic_dodge":
			var distance := Rules.DODGE_SPEED * Rules.DODGE_DURATION_TICKS / Rules.TICKS_PER_SECOND
			return {"Cooldown":cooldown,"Distance":str(roundi(distance)),"Invulnerable":seconds(Rules.DODGE_DURATION_TICKS)}
		"dash":
			return {"Cooldown":cooldown,"Distance":str(int(Rules.DASH_TOTAL_DISTANCE)),"Travel Time":seconds(Rules.dash_duration_ticks(talents))}
		"hunter_mark":
			var reach := float(stats.get("d",0)) * Rules.HUNTER_MARK_RANGE_MULTIPLIER
			return {"Cooldown":cooldown,"Range":_number(reach),"Duration":seconds(Rules.mark_duration_ticks(talents))}
		"volley","frost":
			var rule: Dictionary = Rules.TECHNIQUES[id]
			return {"Cooldown":cooldown,"Radius":str(int(rule.radius)),"Damage":"%d%%" % roundi(rule.power*100)}
	return {}


func guidance(id: String) -> Array[String]:
	match id:
		"piercing_arrow":
			var growth := "Chain Chance lets a hit send another arrow onward. All arrows share the first shot’s timer."
			if successors == 2:
				growth = "Split Shot and Shared Prey send two arrows when a hit chains. Both share one timer, even without a mark."
			return ["Hold Space for assisted aim. Click a foe or its health bar to fire at it. Click empty ground to switch back.", growth]
		"hunter_mark":
			return ["Mark one enemy. Your hits deal 25% more damage to it, including Volley and Frost Ring.",
				"Without a selected target, assisted aim prefers the marked enemy in bow range. Mark reaches farther than your arrows."]
		"dash":
			return ["Dash in the direction you move or face. Use it to close a gap or get clear before a strike.",
				"Dash gives no protection. It cancels an unfinished draw. Start another shot when you land."]
		"basic_dodge":
			return ["Press Shift, Ctrl or the right mouse button to roll in the direction you move or face.",
				"Roll just before the gold markers meet. The shield lasts through the roll. A roll cancels your draw."]
		"volley":
			return ["Rain arrows on a target in bow range. Every enemy inside the marked area takes damage.",
				"Aim for the middle of a pack. Volley hits once per enemy and starts no arrow chains."]
		"frost":
			return ["Burst ice around the Ranger. Freeze ordinary enemies for 1.5 s and interrupt their attacks.",
				"Use it as a raider bears down. Bosses and elites take damage but keep attacking."]
	return []
