extends RefCounted
## Only the last fallen room can identify a move. Never infer it from the
## contract, a build score or the last attack of an earlier room.
const Status := preload("res://src/presentation/player_facing_status.gd")
const HudText := preload("res://src/presentation/arena_hud/hud_text.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const Rules := preload("res://src/content/ranger_skill_rules.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Roads := preload("res://src/systems/farther_along.gd")
const MOVES := {
	"threshold_colossus":["slam","sweep","lane"],
	"charging_raider":["charge"], "fan_ranged":["fan"], "melee_pursuer":["contact"],
	"exposed_ground_zone":["exposed_ground_zone"], "moving_fireline":["moving_fireline"],
	"ironfall":["ironfall"], "prism":["prism"], "blight":["blight","drain"], "silence":["silence"],
}
const HAZARDS := {
	"ironfall":"Falling Hammer", "prism":"Prism Beam", "blight":"Blight Pool",
	"silence":"Silencing Pulse", "drain":"Withering Rot", "exposed_ground_zone":"Hazard Zone",
}
const TIPS := {
	"slam":"The fist aims where you stood. Keep moving until it lands.",
	"sweep":"As the red bar fills, press Shift to dodge through the sweep.",
	"lane":"Step into a gap between the five pillars. Stay there until they fade.",
	"charge":"When the tusks reach you, press Shift to dodge through the raider.",
	"fan":"Move between the three flames as the mage raises the staff.",
	"contact":"Hold Space and back away. Dodge through the hunter if you reach the edge.",
	"exposed_ground_zone":"Step clear of the glowing ground before it erupts.",
	"moving_fireline":"Move out of the fire’s path. Watch where the warning ends.",
	"ironfall":"Leave the marked ground. Watch for the next hammer.",
	"prism":"Slip between the beams. Watch for a second flash.",
	"silence":"Step outside the pulse to keep your mark and finish the shot.",
	"blight":"Leave the patch of rot as soon as it glows.",
	"drain":"The rot drains health each second. Focus your shots on the keeper.",
}
const IDEAS := {
	"growth_convergent":"Try Split Shot with Shared Prey at Iven’s Range.",
	"growth_critical":"Try more Chain Chance at Iven’s Range.",
	"targeting_range_short":"Try more Range to shoot from farther away.",
	"projectile_lifetime_short":"Raise Chain Duration at Iven’s Range.",
}


static func _positive(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value) and value>0


static func record(result: Dictionary) -> Dictionary:
	if result.get("outcome")!="defeat":
		return {}
	var rooms := Ui.as_array(result.get("room_results"))
	var room := Ui.as_dictionary(rooms.back()) if not rooms.is_empty() else result
	var hit := Ui.as_dictionary(room.get("finishing_blow"))
	var source: Variant = result.get("failure_reason")
	if room.get("outcome")!="defeat" or not source is String or not MOVES.has(source):
		return {}
	if room.get("failure_reason")!=source or hit.get("source")!=source or hit.get("attack") not in MOVES[source]:
		return {}
	if not _positive(hit.get("tick")) or room.get("death_tick")!=hit.tick:
		return {}
	if not _positive(hit.get("damage")) or not _positive(hit.get("health")) or hit.health>hit.damage:
		return {}
	return hit


static func opponent(source: String, hit: Dictionary) -> String:
	if source in HAZARDS and hit.get("attack")==source:
		return HAZARDS[source]
	if source=="threshold_colossus" and hit.get("site","") in Roads.SITES:
		return Roads.SITES[hit.site][1]
	return Status.failure_source_label(source)


static func move_name(hit: Dictionary) -> String:
	if hit.is_empty():
		return ""
	if hit.attack in HAZARDS:
		return HAZARDS[hit.attack]
	return Status.ATTACK_NAMES.get(hit.attack,Status.failure_source_label(hit.source))


static func details(result: Dictionary, hit: Dictionary) -> String:
	var source: Variant = result.get("failure_reason","")
	var actor := opponent(source if source is String else "",hit)
	var lines := PackedStringArray([Locale.text(actor)])
	if hit.is_empty():
		return "\n".join(lines)
	var move := move_name(hit)
	if move!=actor:
		lines.append(Locale.text(move))
	lines.append(Locale.text("%s HP  →  0")%HudText.plain_number(hit.health))
	var wait: Variant = hit.get("dodge_wait")
	if hit.get("dash")==true:
		lines.append(Locale.text("Mid-Dash"))
	elif hit.attack!="drain" and (wait is int or wait is float) and is_finite(wait) and wait>=0:
		var time := ceili(float(wait)*10/Rules.TICKS_PER_SECOND)/10.0
		lines.append(Locale.text("Dodge ready") if wait==0 else Locale.text("Dodge in %.1f s")%time)
	return "\n".join(lines)


static func idea(result: Dictionary, hit: Dictionary) -> String:
	if result.get("mode")=="Auto":
		return "Visit the Proxy Bay to adjust your next Auto run."
	if hit.get("dash")==true:
		return "Dash covers ground. Dodge protects you through a hit."
	if result.get("casts")==0:
		return "Hold Space to shoot while moving."
	if hit.get("source") in Status.ENEMY_FAILURE_SOURCE_LABELS:
		return "Pick a target with a click. Keep shooting as you move."
	if hit.get("source")=="threshold_colossus" and hit.get("site","")=="":
		var reason: Variant = Ui.as_dictionary(result.get("primary_bottleneck")).get("id")
		if reason is String:
			return IDEAS.get(reason,"")
	return ""
