extends VBoxContainer
## The same three pieces of silver appear here and on the forge bench.
## Counts come only from this run, even when the bag already holds tokens.
const ResultText := preload("res://src/presentation/result/result_text.gd")
const TokenIcons := preload("res://src/presentation/art/law_tokens.gd")
const Widgets := preload("res://src/presentation/result/result_widgets.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Art := preload("res://src/presentation/art/art_sets.gd")
const LastHit := preload("res://src/presentation/result/last_hit.gd")
const Lesson := preload("res://src/presentation/result/field_lesson.gd")
const REST := preload(Art.NORTHSTAR_V01+"/respite.png")
const FORGE := preload(Art.NORTHSTAR_V01+"/tallies.png")
const Branch := preload("res://src/presentation/contract/arrow_branch.gd")
const TOKENS := {
	"inscribe":["Inscribe","Add an affix"],
	"rewrite":["Rewrite","Replace an affix"],
	"refine":["Refine","Raise an affix tier"],
}


func _init() -> void:
	name = "RewardInset"
	add_theme_constant_override("separation",12)


func present(result: Dictionary, rewards: Dictionary, empty: bool) -> void:
	Ui.clear_children_immediate(self)
	visible = false
	var awards := Ui.as_dictionary(rewards.get("law_tallies_delta",{}))
	var total := 0
	for key in TOKENS:
		total += maxi(ResultText.coerce_int(awards.get(key,0)),0)
	if total > 0:
		visible = true
		if empty:
			add_child(_plate(FORGE))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		add_child(row)
		for key in TOKENS:
			var count := ResultText.coerce_int(awards.get(key,0))
			if count > 0:
				_show_token(row,key,count,empty)
	elif empty and result.get("outcome","") == "defeat":
		visible = true
		add_child(_plate(REST))
		if result.get("expedition",false):
			var hit := LastHit.record(result)
			if not hit.is_empty():
				_show_lesson(hit,recovery_hint(result))
				return
			var title := Widgets.report_note("Before you set out again")
			title.add_theme_color_override("font_color",Color("ffd593"))
			title.add_theme_font_size_override("font_size",22)
			add_child(title)
			add_child(Widgets.report_note(recovery_hint(result)))


func _show_lesson(hit: Dictionary, advice: String) -> void:
	var line := HBoxContainer.new()
	line.name = "FieldLesson"
	line.add_theme_constant_override("separation",18)
	add_child(line)
	var scene := Lesson.new(hit)
	line.add_child(scene)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation",6)
	line.add_child(copy)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation",8)
	copy.add_child(heading)
	var title := Widgets.report_note(LastHit.move_name(hit))
	title.name = "LastAttack"
	title.add_theme_color_override("font_color",Color("ffda95"))
	title.add_theme_font_size_override("font_size",22)
	heading.add_child(title)
	var damage := Widgets.report_note("%s damage"%LastHit.HudText.plain_number(hit.damage))
	damage.name = "HitDamage"
	damage.autowrap_mode = TextServer.AUTOWRAP_OFF
	damage.size_flags_horizontal = Control.SIZE_SHRINK_END
	damage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	damage.add_theme_color_override("font_color",Color("ffad8e"))
	heading.add_child(damage)
	var hint := Widgets.report_note(advice)
	hint.name = "Countermove"
	copy.add_child(hint)
	line.resized.connect(func(): scene.visible = line.size.x>=500)


func explain_pair(item: Dictionary) -> void:
	var old := get_node_or_null("Pairing")
	if old:
		old.free()
	visible = get_child_count()>0
	if visible or Ui.as_dictionary(item.get("source",{})).get("type","")!="campaign_first_reward":
		return
	var gloves: bool = item.get("rune_id")=="breeding_split"
	if not gloves and item.get("law_id")!="pack_hunt_mark":
		return
	visible = true
	var pair := HBoxContainer.new()
	pair.name = "Pairing"
	pair.add_theme_constant_override("separation",16)
	add_child(pair)
	var drawing := Branch.new(true)
	drawing.custom_minimum_size = Vector2(200,76)
	drawing.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pair.add_child(drawing)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.add_child(box)
	var caption := Widgets.report_note("Split Shot  +  Shared Prey")
	caption.add_theme_font_size_override("font_size",22)
	caption.add_theme_color_override("font_color",Color("80ead1"))
	box.add_child(caption)
	var hint := "Find the ring in Main 05. With both effects, a successful roll sends two arrows onward." if gloves else "Wear both to split arrows. At Iven’s Range, try Chain Chance above 50%."
	box.add_child(Widgets.report_note(hint))


static func recovery_hint(result: Dictionary) -> String:
	if result.get("mode","")=="Auto":
		return "Visit the Proxy Bay to adjust your next Auto run."
	var hit := LastHit.record(result)
	if not hit.is_empty() and hit.attack in LastHit.TIPS:
		return LastHit.TIPS[hit.attack]
	if int(result.get("casts",-1))==0:
		return "Hold Space to shoot while moving. Use Shift to dodge an incoming strike."
	match String(result.get("failure_reason","")):
		"fan_ranged": return "Watch the Ember Mage’s staff. Dodge through the fire as it reaches you."
		"charging_raider": return "Wait for the charge, then dodge through the raider."
		"melee_pursuer": return "Keep shooting as you retreat. Dodge through the pack if you run out of space."
	return "Watch the ground. Step out of the warning or dodge just before the hit."


func _plate(texture: Texture2D) -> TextureRect:
	var art := TextureRect.new()
	art.name = "OutcomeArt"
	art.texture = texture
	art.texture_filter = TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size = Vector2(0,197)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	return art


func _show_token(parent: HBoxContainer, key: String, count: int, featured: bool) -> void:
	var row := HBoxContainer.new()
	row.name = "Earned_"+key
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",9)
	parent.add_child(row)
	var texture := TokenIcons.icon(key)
	if texture:
		row.add_child(Widgets.icon_node(texture,false))
	var copy := VBoxContainer.new()
	copy.add_theme_constant_override("separation",1)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation",8)
	copy.add_child(head)
	var label := Widgets.report_note(TOKENS[key][0])
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.add_theme_font_size_override("font_size",22 if featured else 18)
	head.add_child(label)
	var amount := Widgets.heading("+%d" % count)
	amount.add_theme_color_override("font_color",Color("ffdb95"))
	head.add_child(amount)
	if featured:
		var note := Widgets.report_note(TOKENS[key][1])
		note.add_theme_color_override("font_color",Color("bfcdd9"))
		copy.add_child(note)
