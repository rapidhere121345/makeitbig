extends HBoxContainer
## Show the resolver's ordinary build estimate. A finite expiry still limits
## the number of generations. This pane never writes a Training record.
const Pair := preload("split_pair.gd")
const Ink := preload("res://src/presentation/facility_widgets.gd")
const Branch := preload("res://src/presentation/contract/arrow_branch.gd")
const Jade := Color("86e5ca")
const Gold := Color("ffd297")
const Warning := Color("ff987d")


func _init() -> void:
	name = "ArrowProjection"
	texture_filter = TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation",16)
	size_flags_horizontal = SIZE_EXPAND_FILL


static func split_active(build: Dictionary) -> bool:
	return float(build.get("R",0.0)) > float(build.get("final_parameters",{}).get("p",0.0))


static func bridge(before: Dictionary, after: Dictionary) -> String:
	if not before.has("R") or not after.has("R"):
		return ""
	if split_active(before) and not split_active(after):
		return "Split Shot inactive. A chain sends one arrow."
	if not split_active(before) and split_active(after):
		return "Split Shot active. A chain sends two arrows."
	if before.R <= 1.0 and after.R > 1.0:
		return "Above 1. Each generation can now grow on average."
	if before.R > 1.0 and after.R <= 1.0:
		return "This brings the average to one arrow or less per hit."
	return ""


func present(build: Dictionary, worn: bool, compact := false, pending_forge := false) -> void:
	for child in get_children():
		child.free()
	visible = build.has("R") and build.get("final_parameters",{}).has("p")
	if not visible:
		return
	var split := split_active(build)
	var sample := Branch.new(split)
	sample.size_flags_vertical = SIZE_SHRINK_CENTER
	if compact:
		sample.custom_minimum_size.y = 72
	add_child(sample)
	var explanation := VBoxContainer.new()
	explanation.add_theme_constant_override("separation",4)
	explanation.alignment = BoxContainer.ALIGNMENT_CENTER
	explanation.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(explanation)
	var caption := Ink.note_label("Worn · Expected arrows per hit" if worn else "If equipped · Expected arrows per hit")
	if pending_forge:
		caption.text = "After forging · Expected arrows per hit"
	explanation.add_child(caption)
	var steps := 2 if split else 1
	var calculation := Ink.body_label("%s%%  ×  %s  =  %s" % [
		String.num(100.0*build.final_parameters.p,3),steps,String.num(build.R,4)],
		Jade if build.R > 1.0 else Gold)
	calculation.name = "ProjectionEquation"
	calculation.add_theme_font_size_override("font_size",25)
	explanation.add_child(calculation)
	if compact:
		return
	var note := "Pair Split Shot with Shared Prey to send two arrows when a hit chains."
	if split:
		note = "Each generation grows on average until the arrows expire." if build.R>1.0 else "Each chain sends two arrows. Raise Chain Chance above 50% to grow."
	explanation.add_child(Ink.note_label(note))


## The comparison owns its full height. Only borrow the unused area below it,
## so a diagram will never push the changed rows or the actions off screen.
func accompany(surface: ScrollContainer, comparison: Control) -> void:
	surface.resized.connect(refresh_fit.bind(surface,comparison))
	comparison.minimum_size_changed.connect(refresh_fit.bind(surface,comparison))
	refresh_fit(surface,comparison)


func refresh_fit(surface: ScrollContainer, comparison: Control) -> void:
	if not is_instance_valid(surface) or not is_instance_valid(comparison):
		return
	if get_child_count()==0:
		hide()
		return
	visible = surface.size.y >= comparison.get_combined_minimum_size().y + 86


static func describe(before: Dictionary, after: Dictionary, readable: PlayerReadableBuild, profile: Dictionary = {}) -> Label:
	var change := bridge(before,after)
	var loss := float(before.get("R",0.0)) > float(after.get("R",0.0))
	var pending := false
	if change.is_empty():
		for pair in [["rune_ids","Rune"],["law_ids","Law"]]:
			for id: String in before.get(pair[0],[]):
				if id not in after.get(pair[0],[]):
					var title := readable.rune_title(id) if pair[0]=="rune_ids" else readable.law_title(id)
					change = String(TranslationServer.translate("Replaces %s. The effect stays on the old item.")) % TranslationServer.translate(title)
					loss = true
			for id: String in after.get(pair[0],[]):
				if id not in before.get(pair[0],[]):
					var title := readable.rune_title(id) if pair[0]=="rune_ids" else readable.law_title(id)
					change = String(TranslationServer.translate("Adds %s to this build.")) % TranslationServer.translate(title)
					loss = false
					if not split_active(after) and id in ["breeding_split","pack_hunt_mark"]:
						change = Pair.missing(profile,id=="pack_hunt_mark")
						pending = true
	var label := Ink.note_label(change)
	label.name = "ArrowChange"
	label.add_theme_color_override("font_color",Gold if pending else (Warning if loss else Jade))
	label.visible = not change.is_empty() and not after.is_empty()
	return label
