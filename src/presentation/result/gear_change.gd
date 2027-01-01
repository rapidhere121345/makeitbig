extends VBoxContainer
## Two consequences of equipping the find as it is, using the very same
## preview as Loadout. A loss of splitting beats any apparent stat gain.
const Compare := preload("res://src/presentation/equipment_comparison.gd")
const Arrow := preload("res://src/presentation/facility/arrow_projection.gd")
const Estimate := preload("res://src/presentation/shot_estimate.gd")
const Seals := preload("res://src/presentation/art/pair_seals.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Icons := preload("res://src/presentation/art/stat_icons.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")


func _init() -> void:
	name = "RewardChanges"
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",0)
	hide()


func present(preview: Dictionary, immortal: bool) -> void:
	Ui.clear_children_immediate(self)
	var facts := changes(preview,immortal)
	accessibility_name = ""
	visible = not facts.is_empty()
	if not visible:
		return
	var alternative := _move_estimate(preview)
	var title := "Equip only" if not alternative.is_empty() else "If equipped"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	add_child(row)
	row.add_child(_label(title,Color("ffdb99")))
	var description := PackedStringArray([tr(title)])
	for fact in facts:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation",6)
		row.add_child(box)
		var mark := Enamel.get_icon("training") if fact.key=="hits" else Icons.icon("split" if fact.key=="turns" else fact.key)
		if mark:
			box.add_child(Ui.icon_node(mark,Vector2(24,24),false,TextureRect.STRETCH_SCALE))
		var color := Compare.GAIN if fact.gain else Compare.LOSS
		box.add_child(_label(fact.title,Shell.BONE if not fact.value.is_empty() else color))
		if not fact.value.is_empty():
			var amount := _label(fact.value,color)
			amount.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
			amount.add_theme_font_override("font",Shell.data_font())
			box.add_child(amount)
		box.mouse_filter = MOUSE_FILTER_PASS
		box.tooltip_text = fact.hint
		description.append(tr(fact.title)+" "+fact.value)
		if facts.size()==2 and fact==facts.front():
			row.add_spacer(false)
	accessibility_name = "   ".join(description)
	if not alternative.is_empty():
		_add_transfer(alternative)


# Give the player the alternative before they dismiss a useful drop.
# The resolver has already checked ownership and whether this move is legal.
static func _move_estimate(preview: Dictionary) -> Dictionary:
	var transfer := Ui.as_dictionary(preview.get("transfer"))
	if not transfer.get("effect") in ["breeding_split","pack_hunt_mark"]:
		return {}
	var moved := Ui.as_dictionary(transfer.get("build"))
	if not Arrow.split_active(preview.current) or Arrow.split_active(preview.candidate) or not Arrow.split_active(moved):
		return {}
	var old := Estimate.total(preview.current)
	var next := Estimate.total(moved)
	if old==null or next==null:
		return {}
	var before := Estimate.Counts.estimate(old)
	var after := Estimate.Counts.estimate(next)
	return {"effect":transfer.effect,"before":before,"after":after,"gain":old.compare(next)<0,
		"equal":old.compare(next)==0}


func _add_transfer(change: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.name = "RewardTransfer"
	row.add_theme_constant_override("separation",6)
	add_child(row)
	row.add_child(Ui.icon_node(Seals.icon(change.effect),Vector2(24,24),false,TextureRect.STRETCH_SCALE))
	var title := "Move Shared Prey at Loadout" if change.effect=="pack_hunt_mark" else "Move Split Shot at Loadout"
	row.add_child(_label(title,Color("ffdb99")))
	row.add_spacer(false)
	row.tooltip_text = Estimate.HELP
	accessibility_name += "\n"+tr(title)+"   "
	if change.equal:
		var kept := tr("Keeps %s estimated hits per shot") % change.after
		row.add_child(_label(kept,Shell.BONE))
		accessibility_name += kept
		return
	row.add_child(_label("Est. hits per shot",Shell.BONE))
	var color := Compare.GAIN if change.gain else Compare.LOSS
	var amount := _label(change.before+" → "+change.after,color)
	amount.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	amount.add_theme_font_override("font",Shell.data_font())
	row.add_child(amount)
	accessibility_name += tr("Est. hits per shot")+" "+amount.text


func _label(value: String, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",18)
	label.add_theme_color_override("font_color",ink)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


static func changes(preview: Dictionary, immortal: bool) -> Array[Dictionary]:
	var now := Ui.as_dictionary(preview.get("current"))
	var next := Ui.as_dictionary(preview.get("candidate"))
	var worn := Ui.as_dictionary(now.get("final_parameters"))
	var possible := Ui.as_dictionary(next.get("final_parameters"))
	if not worn.has("p") or not possible.has("p") or not now.has("R") or not next.has("R"):
		return []
	var facts: Array[Dictionary] = []
	var split := Arrow.split_active(next)
	var switching := split != Arrow.split_active(now)
	if switching:
		facts.append({"key":"split","title":"Split Shot on" if split else "Split Shot off",
			"value":"","gain":split,"hint":Arrow.bridge(now,next)})
	var estimate := Estimate.change(now,next)
	if not estimate.is_empty():
		facts.append({"key":"hits","title":"Est. hits per shot","value":estimate.before+" → "+estimate.after,
			"gain":estimate.gain,"hint":Estimate.HELP})
	if not is_equal_approx(now.R,next.R):
		facts.append({"key":"split","title":"Arrows per hit","gain":next.R>now.R,
			"value":String.num(now.R,4)+" → "+String.num(next.R,4),
			"hint":"Expected arrows after one hit. Above 1, a generation grows on average."})
	for row in Compare.comparison_rows(worn,possible):
		if not row.changed or (immortal and row.key=="max_health") or (row.key=="p" and not facts.is_empty()):
			continue
		facts.append({"key":row.key,"title":row.label,"gain":row.improves,
			"value":row.before_text+" → "+row.after_value,
			"hint":Compare.Names.HINTS.get(row.key,"")})
	if estimate.is_empty() and now.has("generation_count") and next.has("generation_count") and now.generation_count!=next.generation_count:
		facts.append({"key":"turns","title":"Last generation","gain":next.generation_count>now.generation_count,
			"value":"%d → %d"%[now.generation_count,next.generation_count],
			"hint":"Possible turns at the build’s full range before the arrows expire."})
	# When a tradeoff exists, show it rather than two figures pointing the
	# same way. For a split change the hit estimate explains its scale.
	if facts.size()>2:
		if not switching:
			for fact in facts:
				if fact.gain!=facts[0].gain:
					facts[1] = fact
					break
		facts.resize(2)
	return facts
