extends VBoxContainer
## A receipt retains its original order and affixes even after a piece has
## been equipped, transferred or salvaged. Open the corresponding card by
## position rather than by title, since two drops can share the same name.
signal chosen(index: int)
const Ui := preload("res://src/presentation/ui_kit.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Marks := preload("res://src/presentation/art/stat_icons.gd")
const Names := preload("res://src/localization/gear_names.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Text := preload("res://src/presentation/result/result_text.gd")
const Cores := preload("res://src/localization/core_names.gd")
const FIRST := {
	"breeding_split_item":"Guide Gloves with Split Shot · Equip at Loadout",
	"pack_hunt_mark_item":"Hawkeye Ring with Shared Prey · Equip at Loadout",
	"early_campaign_complete":"The road to Stonechannel is open.",
}
const JADE := Color("8be9cc")
const GOLD := Color("ffdb99")
const PALE := Color("c5ddf3")


func _init() -> void:
	name = "EarnedGear"
	add_theme_constant_override("separation",2)
	size_flags_horizontal = SIZE_EXPAND_FILL


## Use the exact gear count, actual core and usable skill keys. The
## settlement's win delta is neither a career total nor a separate reward.
func summary(result: Dictionary, count: int, equipped: Callable) -> String:
	var rewards := Ui.as_dictionary(result.get("rewards",{}))
	var lines := PackedStringArray()
	var header := PackedStringArray()
	if count > 0:
		header.append(tr("1 item") if count==1 else tr("%d items")%count)
	var attempt := Text.coerce_int(rewards.get("repeatable_attempt_number",0))
	if attempt>0:
		header.append(tr("Run %d")%attempt)
	if not header.is_empty():
		lines.append("    ·    ".join(header))
	if Text.is_first_proxy_unlock(result,rewards):
		if Text.starter_ready(result,rewards):
			lines.append(tr("Your four starter cores are installed."))
			lines.append(tr("Choose the Auto Trial at the East Gate."))
		else:
			lines.append(tr("Check your cores at the Proxy Bay."))
	for tag in Ui.as_array(result.get("first_reward_tags",[])):
		if Text.FIRST_SKILL_CUES.has(tag):
			var skill: Dictionary = Text.FIRST_SKILL_CUES[tag]
			var cue := tr("New skill: %s")%tr(skill.name)
			if equipped.call(skill.skill_id,skill.slot_index):
				cue += "   ["+str(skill.key)+"]"
			lines.append(cue)
		elif FIRST.has(tag) or Text.FIRST_REWARD_LABELS.has(tag):
			lines.append(tr(FIRST.get(tag,Text.FIRST_REWARD_LABELS.get(tag,""))))
	for entry in Text.proxy_component_entries(result):
		var title: String = Cores.TITLES.get(entry.id,entry.get("name",""))
		if not title.is_empty():
			lines.append(tr("%s  ·  Install at the Proxy Bay")%tr(title))
	var tokens := PackedStringArray()
	var delta := Ui.as_dictionary(rewards.get("law_tallies_delta",{}))
	for key in ["inscribe","rewrite","refine"]:
		var n := Text.coerce_int(delta.get(key,0))
		if n:
			tokens.append(tr(key.capitalize())+"  %+d"%n)
	if not tokens.is_empty():
		lines.append("    ·    ".join(tokens))
	var speed := Text.speed_goals(result)
	if speed.y==1:
		lines.append(tr("Speed Clear met") if speed.x==1 else tr("Speed Clear missed  ·  Loot unchanged"))
	elif speed.y>1:
		lines.append(tr("Speed goals  %d / %d")%[speed.x,speed.y])
	var drop := Text.drop_line(result,rewards)
	if not drop.is_empty():
		lines.append(tr(drop))
	return "\n".join(lines) if not lines.is_empty() else tr(Text.NO_REWARD_TEXT)


func present(items: Array, model, selected: int) -> void:
	Ui.clear_children(self)
	if items.is_empty():
		return
	var guide := HBoxContainer.new()
	var caption := Ui.colored_label("Choose an item",18,GOLD)
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	guide.add_child(caption)
	guide.add_child(Ui.colored_label("Bonuses and tiers",18,PALE))
	add_child(guide)
	for index in items.size():
		_add_item(index,items[index],model.display_name(items[index]),index==selected,items.size()>=5)


func _add_item(index: int, item: Dictionary, title: String, selected: bool, compact: bool) -> void:
	var button := Button.new()
	button.name = "EarnedItem%d"%index
	button.custom_minimum_size.y = 40 if compact else 50
	button.accessibility_name = tr(title)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(chosen.emit.bind(index))
	button.texture_filter = TEXTURE_FILTER_NEAREST
	var quiet := Color("142632bf") if index%2==0 else Color("0b1824a8")
	for state: String in ["normal","pressed","focus","hover"]:
		var focus := state=="focus"
		var fill := Color("193942") if selected else quiet
		if state in ["pressed","hover"]:
			fill = Color("283c49")
		var well := Ui.flat_style(Color.TRANSPARENT if focus else fill,GOLD if focus else JADE,2 if focus else 0)
		if selected:
			well.border_width_left = 3
		button.add_theme_stylebox_override(state,well)
	add_child(button)
	var row := HBoxContainer.new()
	row.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	row.add_theme_constant_override("separation",8)
	button.add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 7
	row.offset_right = -8
	_emblem(row,Gear.icon(item.get("base_item_id","")),36 if compact else 42)
	var text := Ui.colored_label(title,20,GOLD if selected else Shell.BONE)
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(text)
	var clue := PackedStringArray([tr(title)])
	for pair in [["rune_id","breeding_split","Split Shot"],["law_id","pack_hunt_mark","Shared Prey"]]:
		if item.get(pair[0],"")!=pair[1]:
			continue
		clue.append(tr(pair[2]))
		if item.get("affixes",[]).size()<=2:
			row.add_child(_centered_word(pair[2],JADE))
	for affix in Ui.as_array(item.get("affixes",[])):
		if not affix is Dictionary or not affix.get("family_id","") in Names.FAMILIES:
			continue
		var stat: String = Names.FAMILIES[affix.family_id][0]
		var tier := int(affix.get("tier",0))
		if tier<1 or tier>4:
			continue
		var mark := ["I","II","III","IV"][tier-1] as String
		clue.append(tr(Names.STATS[stat])+"  "+tr("Tier "+mark))
		var bonus := HBoxContainer.new()
		bonus.custom_minimum_size.x = 56
		bonus.add_theme_constant_override("separation",3)
		row.add_child(bonus)
		_emblem(bonus,Marks.icon(stat),26)
		bonus.add_child(_centered_word(mark,GOLD if tier>=3 else PALE))
	row.add_child(_centered_word("›",GOLD))
	button.tooltip_text = "\n".join(clue)
	button.accessibility_description = button.tooltip_text


func _centered_word(word: String, ink: Color) -> Label:
	var label := Ui.colored_label(word,18,ink)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _emblem(parent: Control, icon: Texture2D, pixels: int) -> void:
	var art := Ui.icon_node(icon,Vector2.ONE*pixels,true,TextureRect.STRETCH_SCALE)
	art.size_flags_vertical = SIZE_SHRINK_CENTER
	parent.add_child(art)
