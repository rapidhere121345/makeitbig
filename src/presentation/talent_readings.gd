extends VBoxContainer
## The selected point has two possible directions. Show exactly which one
## the action below will take, and calculate the values from the worn gear.
const Estimate := preload("res://src/presentation/shot_estimate.gd")
const Measures := preload("res://src/presentation/art/stat_icons.gd")
const Marks := preload("res://src/presentation/art/hunt_icons.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const UI := preload("res://src/presentation/ui_kit.gd")
const Rules := preload("res://src/content/ranger_skill_rules.gd")
const JADE := Color("85edc8")
const GOLD := Color("ffdb94")
const SUMMARIES := {
	"steady_string":"Arrow speed rises by 10%. A shorter trip can fit more generations into one shot.",
	"long_breath":"Your arrows and their descendants share 8% more time before they expire.",
	"keen_eye":"Hunter’s Mark (+25% to damage) lasts 10% longer.",
	"light_step":"Dash takes slightly longer to cover the same ground. You can still take damage.",
	"recovery_pose":"Dodge cooldown falls by 8%. Each dodge still protects you for the same time.",
	"close_turn":"Arrow turn time drops by 8%. A shorter turn leaves more time for the chain to grow.",
	"continuation_calibration":"Each point of Chain Chance above 100% raises damage by 1.2%.",
	"defocused_tracking":"For half a second after a mark fades, Piercing Arrow still prefers that target. The damage bonus ends with the mark.",
	"wind_slice_stance":"This stance is sealed. You can reach the final tier without it.",
	"lineage_sense":"Open the battle report with Tab. On page three, drag the slider to see how much time each generation leaves.",
	"last_generation_loading":"When an arrow expires in flight, carry 15% of its damage into your next shot. Only the strongest charge counts.",
	"three_skill_rhythm":"Draw with Space, mark with Q, then Dash with E. Your next draw takes 20% less time.",
	"wind_walker":"Dodge or Dash without losing your draw. Your shot waits until you land. Marks keep their usual duration.",
	"critical_hunter":"Your first critical shot can chain for two more generations after time runs out.",
	"near_far_hunting":"Near cuts Turn Time by 10%. Mid adds 10% Range. Far adds 10% Chain Duration."
}
const FIELDS := {
	"steady_string":["v","generations"], "long_breath":["T","generations"],
	"keen_eye":["mark"], "light_step":["dash"], "recovery_pose":["dodge"],
	"close_turn":["turn","generations"], "continuation_calibration":["efficiency","damage"],
	"defocused_tracking":["grace"], "lineage_sense":["insight"],
	"last_generation_loading":["saved"], "three_skill_rhythm":["draw"],
	"wind_walker":["preserved"], "critical_hunter":["critical","critical_chance"]
}
const HEADINGS := {
	"v":"Arrow Speed","generations":"Generations","T":"Chain Duration","d":"Range",
	"mark":"Mark duration","dash":"Dash duration","dodge":"Dodge cooldown","turn":"Turn Time",
	"efficiency":"Damage per extra point","p":"Chain Chance","damage":"Damage","grace":"Pursuit","insight":"Report pages",
	"saved":"Damage stored","draw":"Combo draw","preserved":"Keep draw",
	"critical":"Extra generations","critical_chance":"Crit Chance"
}
const STANCES := {"near":"turn","mid":"d","far":"T"}


static func summary(id: String, fallback: String) -> String:
	return SUMMARIES.get(id.trim_prefix("ranger_"),fallback)


func _init() -> void:
	name = "TalentForecast"
	add_theme_constant_override("separation",2)


func present(snapshot: Dictionary,node: Dictionary,expedition := false) -> void:
	UI.clear_children_immediate(self)
	visible = false
	if node.is_empty():
		return
	var now: Dictionary = snapshot.get("talent_readings",{})
	var after: Dictionary = snapshot.get("talent_forecasts",{}).get(node.id,{})
	if now.is_empty():
		return
	# A locked talent can still explain the current stat. Never invent a
	# projection for an allocation or refund the Ranger cannot make.
	var baseline := after.is_empty()
	if baseline:
		after = now
	var key := String(node.id).trim_prefix("ranger_")
	var fields: Array = FIELDS.get(key,[])
	if key=="near_far_hunting":
		fields = [STANCES.get(snapshot.stance,"d"),"generations"]
	if key=="critical_hunter" and not expedition:
		fields = ["critical"]
	var waiting := ""
	if key=="continuation_calibration" and (baseline or is_equal_approx(now.damage,after.damage)):
		fields = ["p","damage"]
		if not baseline or now.p<1.0:
			waiting = "No damage bonus with this gear."
	elif expedition and key=="critical_hunter" and float(now.critical_chance)==0:
		waiting = "Equip gear with Crit Chance first."
	elif expedition and snapshot.has("equipped_skills"):
		var skills: Array = snapshot.equipped_skills
		if key in ["keen_eye","defocused_tracking","three_skill_rhythm"] and "hunter_mark" not in skills:
			waiting = "Requires Hunter’s Mark (Main 01)."
		elif key in ["light_step","three_skill_rhythm"] and "dash" not in skills:
			waiting = "Requires Dash (Main 02)."
	if fields.is_empty():
		return
	visible = true
	var tone := GOLD if node.allocated else JADE
	var heading := "On your Ranger" if baseline else "After refund" if node.allocated else "After learning"
	var label := UI.colored_label(heading,18,Shell.NEUTRAL if baseline else tone)
	label.name = "TalentForecastHeading"
	if not waiting.is_empty():
		label.text = waiting
		label.add_theme_color_override("font_color",GOLD)
	add_child(label)
	for field: String in fields:
		var same: bool = now[field]==after[field]
		var row := HBoxContainer.new()
		row.name = "Estimate_"+field
		add_child(row)
		var glyph := Measures.icon(field)
		if glyph==null:
			glyph = Measures.icon("split") if field=="generations" else Marks.emblem(node.id)
		var icon := UI.icon_node(glyph,Vector2(24,24),false,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		icon.texture_filter = TEXTURE_FILTER_NEAREST
		row.add_child(icon)
		var name_label := UI.colored_label(HEADINGS[field],18,Shell.NEUTRAL)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var before := UI.colored_label(format(field,now[field]),18,Shell.BONE)
		before.name = "Current"
		row.add_child(before)
		if not same:
			row.add_child(UI.colored_label(" → ",18,Shell.NEUTRAL))
			var future := UI.colored_label(format(field,after[field]),18,tone)
			future.name = "Projected"
			row.add_child(future)

	if "generations" in fields:
		_shot_estimate(now,after,tone)


func _shot_estimate(now: Dictionary, after: Dictionary, tone: Color) -> void:
	var change := Estimate.change(now,after)
	if change.is_empty():
		return
	var row := HBoxContainer.new()
	row.name = "Estimate_Hits"
	add_child(row)
	var icon := UI.icon_node(Measures.icon("p"),Vector2(24,24),false,TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	row.add_child(icon)
	var label := UI.colored_label("Est. hits per shot",18,Shell.NEUTRAL)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var amount := UI.colored_label(change.before,18,Shell.BONE)
	row.add_child(amount)
	row.add_child(UI.colored_label(" → ",18,Shell.NEUTRAL))
	var future := UI.colored_label(change.after,18,tone)
	row.add_child(future)
	for part: Label in [label,amount,future]:
		part.mouse_filter = Control.MOUSE_FILTER_PASS
	label.tooltip_text = Estimate.HELP
	amount.tooltip_text = change.full_before
	future.tooltip_text = change.full_after + "  (" + change.delta + ")"


static func format(field: String,value: Variant) -> String:
	match field:
		"mark","dash","dodge","grace","draw":
			return "%.3f s"%(float(value)/Rules.TICKS_PER_SECOND)
		"T","turn":
			return "%.3f s"%float(value)
		"efficiency":
			return format("percent",float(value))+"%"
		"p","saved","critical_chance":
			return format("percent",float(value)*100.0)+"%"
		"insight":
			return "3" if value else "2"
		"preserved":
			return String(TranslationServer.translate("Yes" if value else "No"))
	return str(int(value)) if is_equal_approx(float(value),roundf(float(value))) else String.num(float(value),2)
