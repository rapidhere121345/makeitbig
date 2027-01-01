extends "res://tests/test_facility_screen.gd"
## Inspecting a transfer, a different slot or a possible salvage never commits it.
const Trials := preload("res://src/presentation/facility/trial_labels.gd")
const Resolver := preload("res://src/systems/build_resolver.gd")
const Reports := preload("res://src/systems/training_report_builder.gd")
const Plot := preload("res://src/presentation/facility/lineage_plot.gd")
const Counts := preload("res://src/presentation/count_text.gd")
const Forecast := preload("res://src/presentation/facility/arrow_projection.gd")
var errors: Array[String] = []
var activity: Array[String] = []
var panel: FacilityScreen


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.gui_embed_subwindows = true
	panel = FacilityScreenScript.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.action_requested.connect(func(_place: String, key: String, _args: Dictionary):
		activity.append(key))
	await _settle()
	await _equipment()
	await _worn_reading()
	await _pending_effect()
	await _threshold()
	await _growth_feedback()
	await _anvil()
	await _small_anvil()
	_trial_names()
	await _range_test()
	await _reward_links()
	panel.free()
	if errors.is_empty():
		print("PASS  test_side_workshops.gd")
		quit(0)
		return
	for message in errors:
		printerr("- ",message)
	quit(1)


func _settle() -> void:
	for _frame in 4:
		await process_frame


func _click(id: String) -> void:
	var button := panel.find_child(id,true,false) as BaseButton
	if not button or not button.is_visible_in_tree() or button.disabled:
		errors.append("Missing action " + id)
		return
	button.pressed.emit()
	await _settle()


func _equipment() -> void:
	var data := _salvage_snapshot()
	data.expedition = true
	data.ranger_level = 1
	data.resolved_build["R"] = 1.22
	data.resolved_build["generation_count"] = 80
	var bow: Dictionary = data.equip_previews["loot:bow/2"]
	bow.resolved_build = {"final_parameters":bow.final_parameters,"R":0.54,"generation_count":80}
	var source := data.duplicate(true)
	panel.present("loadout",{},{},"",data)
	await _settle()
	_expect(panel.find_children("Technique_*","Button",true,false).size()==2, "missing level techniques", errors)
	var warning := panel.find_child("ArrowChange",true,false) as Label
	_expect(warning and warning.visible and warning.text.contains("Split Shot inactive"), "comparison hid the split loss", errors)
	await _click("CandidateFiltersToggle")
	var filters := panel.find_child("CandidateFilterDialog",true,false) as AcceptDialog
	_expect(filters and filters.visible and filters.find_children("FindAffix_*","Button",true,false).size()==8,
		"word index must explain all eight bonuses",errors)
	await _click("FindAffix_seeking_distance")
	_expect(panel.candidate_query.family=="seeking_distance" and filters.visible,
		"reading a stat must filter gear in place",errors)
	await _click("ClearGuideFilters")
	_expect(panel.candidate_query.family=="" and filters.gui_get_focus_owner()==filters.find_child("CandidateFamilyFilter",true,false),
		"clear in the index restores the filter and keyboard",errors)
	filters.get_ok_button().pressed.emit()
	await _settle()
	var search := panel.find_child("CandidateKeywordFilter",true,false) as LineEdit
	var sort := panel.find_child("CandidateSort",true,false) as OptionButton
	sort.item_selected.emit(1)
	search.text = "Missing equipment"
	search.text_changed.emit(search.text)
	await _settle()
	var empty := panel.find_child("FilteredBag",true,false) as Control
	_expect(empty and empty.is_visible_in_tree() and panel.loadout_backpack_items.size()==1,
		"unmatched search hides spares and keeps worn gear",errors)
	await _click("ShowHiddenGear")
	_expect(search.text.is_empty() and search.has_focus() and panel.candidate_query.sort=="highest_tier"
		and panel.loadout_backpack_items.size()>1 and not panel.find_child("FilteredBag",true,false),
		"return to all spares without changing the sort or losing keyboard focus",errors)
	await _click("CandidateFiltersReset")
	await _click("Technique_frost")
	_expect(panel.skill_detail_dialog.visible and panel.skill_detail_dialog.has_node("RangerGuide"), "guide for locked action",errors)
	panel.skill_detail_dialog.hide()
	await _settle()
	await _click("ClosedSlotReferenceToggle")
	var dialog := panel.item_detail_dialog
	_expect(dialog.visible and dialog.find_children("CompareSlot_*","Button",true,false).size()==4 and
		dialog.find_children("Unavailable_*","Label",true,false).size()==8,"the slot rack must distinguish available and reserved",errors)
	await _click("CompareSlot_main_hand")
	_expect(not dialog.visible and panel.focus_slot=="main_hand","compare slot",errors)
	await _click("FullItemDetails_loot_bow_2")
	var reader := dialog.get_node_or_null("ItemInspector") as Control
	var formula := dialog.find_child("ProjectionEquation",true,false) as Label
	_expect(reader and reader.visible and formula and formula.text.contains("0.54"),"the detailed forecast must follow the inspected bow",errors)
	var exchange := dialog.find_child("ChanceExchange",true,false) as GridContainer
	var chance := PackedStringArray()
	if exchange:
		for text: Label in exchange.find_children("*","Label",true,false):
			chance.append(text.text)
	_expect(exchange and exchange.is_visible_in_tree() and "+7 points" in chance and "0" in chance
		and "61%  →  54%" in chance, "inspector must explain the lost chance bonus", errors)
	dialog.hide()
	await _settle()
	await _click("Salvage_loot_bow_2")
	var salvage := panel.salvage_dialog
	_expect(salvage.visible and salvage.get_cancel_button().has_focus() and salvage.has_node("ItemInspector"), "salvage starts on Cancel",errors)
	_expect(not salvage.find_child("ChanceExchange",true,false),"salvage cannot promise an equip forecast",errors)
	salvage.canceled.emit()
	salvage.hide()
	await _settle()
	_expect(panel.pending_salvage.is_empty() and data==source and activity.is_empty(),"inspection changed a workshop",errors)


func _worn_reading() -> void:
	var data := _real_loadout_snapshot()
	data.expedition = true
	var original := data.duplicate(true)
	panel.present("loadout",{},{},"",data)
	await _settle()
	await _click("SlotFocus_main_hand")
	var summary := panel.find_child("CandidateFilterSummary",true,false) as Label
	_expect(summary and summary.text=="Spares  1","worn bow counted twice",errors)
	var worn := panel.find_child("SlotFocus_main_hand",true,false) as Button
	_expect(worn and worn.tooltip_text.contains("Chain Chance") and not worn.tooltip_text.contains("Continuation Chance"),
		"the worn slot must use the same name as its stat",errors)
	var pair := panel.find_child("GearComparison",true,false) as Control
	_expect(pair and pair.accessibility_name.contains("Echoing") and pair.accessibility_name.contains("Chain Chance"),
		"the name and actual stat must travel together",errors)
	await _click("BackpackItem_equipped_main")
	var cloth := panel.find_child("KitCloth",true,false) as Control
	var key := panel.find_child("GearWordKey",true,false) as Control
	_expect(key and key.accessibility_name.contains("/ 4 affixes"),"worn gear should show forge space without a second key",errors)
	_expect(cloth and cloth.accessibility_name.begins_with("Chain Chance"),"teach the leading roll on worn items",errors)
	await _click("SlotFocus_ring_1")
	summary = panel.find_child("CandidateFilterSummary",true,false)
	_expect(summary and summary.text=="No spares","a worn ring is not a spare",errors)
	cloth = panel.find_child("KitCloth",true,false)
	_expect(cloth and cloth.size.y>=118 and cloth.accessibility_name.begins_with("Max Health"),
		"plain gear should teach the base bonus",errors)
	panel.present("loadout",{"immortality":{"unlocked":true}},{},"",data)
	await _settle()
	await _click("SlotFocus_ring_1")
	cloth = panel.find_child("KitCloth",true,false)
	_expect(cloth and cloth.accessibility_name.contains(PlayerReadableBuild.EVERLIFE_HINT),
		"avoid telling an immortal Ranger they can still fall",errors)
	worn = panel.find_child("SlotFocus_ring_1",true,false)
	_expect(worn and worn.tooltip_text.contains("Max Health (inactive)") and worn.tooltip_text.contains("×1.12"),
		"Everlife keeps the ring's multiplier as a dormant base stat",errors)
	var comparison := EquipmentComparison.new(true,true)
	comparison.present({"max_health":100},{"max_health":112})
	_expect(comparison.get_child(6).text=="112" and comparison.get_child(7).text=="Inactive"
		and comparison.get_child(7).tooltip_text==PlayerReadableBuild.EVERLIFE_HINT,
		"raw health must not be marked as an upgrade after Everlife",errors)
	comparison.free()
	_expect(activity.is_empty() and data==original,"inspecting worn gear changed the build",errors)


func _pending_effect() -> void:
	# Two identical candidates. The second starts on another page at 720p.
	var data := _real_loadout_snapshot()
	data.expedition = true
	var gloves: Dictionary = data.inventory_equipment[2]
	for idx in 9:
		var target: Dictionary = gloves.duplicate(true)
		target.instance_id = "alternate_"+str(idx)
		data.inventory_equipment.append(target)
		var forecast: Dictionary = data.equip_previews["loot:bow/2"].duplicate(true)
		forecast.resolved_build = {"final_parameters":forecast.final_parameters,"R":0.54,"generation_count":80}
		forecast.transfer = {"source_id":gloves.instance_id,"effect":"breeding_split","resolved_build":data.resolved_build.duplicate(true)}
		data.equip_previews[target.instance_id] = forecast
	gloves.rune_id = "breeding_split"
	var initial := data.duplicate(true)
	panel.present("loadout",{},{},"",data)
	await _settle()
	await _click("SlotFocus_gloves")
	var grid := panel.find_child("EquipmentBackpack",true,false) as EquipmentBackpackGrid
	grid.show_item("alternate_8")
	grid.item_inspected.emit("alternate_8")
	await _settle()
	var option := panel.find_child("MoveEffect",true,false) as CheckBox
	if not option:
		errors.append("no effect transfer for gloves")
		return
	option.button_pressed = true
	var confirm := panel.find_child("MoveEquip_alternate_8",true,false) as Button
	if not confirm:
		errors.append("no confirmation for selected pair")
		return
	confirm.grab_focus()
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1280,720)]:
		root.size = size
		panel.notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
		await _settle()
		grid = panel.find_child("EquipmentBackpack",true,false) as EquipmentBackpackGrid
		option = panel.find_child("MoveEffect",true,false) as CheckBox
		confirm = panel.find_child("MoveEquip_alternate_8",true,false) as Button
		_expect(grid.get_cell("alternate_8")!=null and panel.loadout_backpack_selection=="alternate_8",
			"reflow changed the selected candidate at "+str(size),errors)
		_expect(option and option.button_pressed and confirm and confirm.is_visible_in_tree() and confirm.has_focus(),
			"lost transfer choice or keyboard target at "+str(size),errors)
	grid.item_inspected.emit("alternate_7")
	await _settle()
	option = panel.find_child("MoveEffect",true,false) as CheckBox
	_expect(option and not option.button_pressed,"consent to transfer cannot follow another item",errors)
	_expect(data==initial and activity.is_empty(),"reflow changed gear",errors)
	await _click("SlotFocus_main_hand")


func _threshold() -> void:
	var rising := {"R":1.04,"final_parameters":{"p":0.52}}
	var holding := {"R":1.00,"final_parameters":{"p":0.50}}
	var falling := {"R":0.98,"final_parameters":{"p":0.49}}
	_expect(Forecast.bridge(falling,holding).is_empty(), "one arrow per hit is not growth",errors)
	_expect(Forecast.bridge(holding,rising).contains("Above 1"),"missing breakthrough preview",errors)
	_expect(Forecast.bridge(rising,falling).contains("or less"),"missing fall below one",errors)
	_expect(Forecast.bridge({},rising).is_empty(), "no baseline must give no claim",errors)


func _growth_feedback() -> void:
	var data := _real_loadout_snapshot()
	data.expedition = true
	var growing := {"growth_classification":"exponential","R":1.04,"total_events":{"layer":0,"magnitude":972.87}}
	var steady := {"growth_classification":"critical","R":1.00}
	var fading := {"growth_classification":"convergent","R":0.52,"total_events":{"layer":0,"magnitude":2.08}}
	for pair in [[growing,fading],[fading,steady],[steady,growing],[growing,growing],[{},{}]]:
		data.growth_change = {"before":pair[0],"after":pair[1]}
		panel.present("loadout",{},{},"",data)
		await _settle()
		var change := panel.find_child("GrowthChange",true,false) as Control
		var visible: bool = pair[0]!=pair[1]
		_expect(change and change.is_visible_in_tree()==visible,"only changed growth states need a banner",errors)
		if visible and change:
			var loss: bool = pair[1] == fading
			var text := change.accessibility_name
			_expect(text.contains("Fading") and text.contains("÷") if loss else text.contains("Steady") and not text.contains("Est. hits"),
				"show loss, steady state and absent estimates faithfully",errors)
			var viewport := panel.find_child("FacilityCardsScroll",true,false) as ScrollContainer
			_expect(viewport and not viewport.get_v_scroll_bar().visible,"feedback should fit the existing header",errors)
	_expect(activity.is_empty(),"viewing a growth change must never commit an action",errors)


func _anvil() -> void:
	var data := _forge_snapshot(false)
	data.expedition = true
	var wearer := {"active_build":{"equipped_item_ids":{"main_hand":"equipped_main"}}}
	panel.present("forge",wearer,{},"",data)
	await _settle()
	_expect(panel.find_children("Sample_*","HBoxContainer",true,false).size()==3 and
		not panel.find_child("ForgeReveal",true,false),"locked anvil must offer examples only",errors)
	data.unlocked = true
	panel.present("forge",wearer,{},"",data)
	await _settle()
	var sockets := panel.find_children("OpenSocket_*","MarginContainer",true,false)
	_expect(sockets.size()+data.target_item.affixes.size()==LawForgeScript.MAX_AFFIXES,"incorrect engraving capacity",errors)
	_expect(panel.find_child("ForgeOperation_inscribe",true,false).focus_mode == Control.FOCUS_NONE,
		"selected forge operation should be skipped by Tab",errors)
	panel.find_child("ForgeReveal",true,false).grab_focus()
	data = _forge_snapshot(true,true)
	data.expedition = true
	panel.present("forge",wearer,{},"Law Token forecast complete",data)
	await _settle()
	_expect(panel.find_child("ForgeSelectCandidate",true,false).has_focus() and panel.get_visible_text().contains("No tokens spent"), "free preview stranded keyboard focus",errors)
	data = _forge_snapshot(true,true,"candidate-2")
	data.expedition = true
	var choice: Dictionary = data.session.candidates[1]
	var comparison: Dictionary = choice.build_comparison
	comparison.current_build = {"R":0.98,"final_parameters":{"p":0.49}}
	comparison.result_build = {"R":1.04,"final_parameters":{"p":0.52}}
	var original := data.duplicate(true)
	panel.present("forge",wearer,{},"",data)
	await _settle()
	_expect(panel.find_child("ForgeFullResultDetail",true,false).has_focus(), "selecting a candidate should focus inspection before spending",errors)
	var notice := panel.find_child("ArrowChange",true,false) as Label
	var cost := panel.find_child("ForecastDebit",true,false) as Label
	_expect(notice and notice.text.contains("Above 1"),"forge hid the change in expected growth",errors)
	_expect(cost and cost.text.contains("3 → 1"),"missing forecast balance",errors)
	_expect(activity.is_empty() and data==original,"forge preview changed the snapshot",errors)
	await _click("ForgeCancelSelection")
	_expect(activity==["forge_cancel"],"rejecting a forecast must never commit",errors)


func _small_anvil() -> void:
	# A scrollable table can be present but so short that even its first
	# line is clipped. Check visible data at the smallest logical size.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1024,576)
	root.add_child(viewport)
	var bench := FacilityScreenScript.new()
	viewport.add_child(bench)
	await _settle()
	for worn in [true,false]:
		var data := _forge_snapshot(true,true,"candidate-2")
		data.expedition = true
		data.law_tallies.rewrite = 1
		data.session.affordable_count = 1
		for draft in data.session.candidates:
			draft.target_is_equipped = worn
			draft.preview_impact = "current_build_immediate" if worn else "equip_after_commit"
			draft.build_comparison.current_build = {"R":0.61,"generation_count":66}
			draft.build_comparison.result_build = {"R":draft.build_comparison.result_parameters.p,"generation_count":72}
		var original := data.duplicate(true)
		var wearer := {"active_build":{"equipped_item_ids":{"main_hand":"equipped_main" if worn else "loot:bow/6"}}}
		bench.present("forge",wearer,{},"",data)
		await _settle()
		await _settle()
		var scroll := bench.find_child("ForecastChanges",true,false) as ScrollContainer
		var table := bench.find_child("ForgeBuildComparison",true,false) as GridContainer
		var decision := bench.find_child("ForgeBrowseSelectionState",true,false) as Label
		var payment := bench.get_action_button("ForgeConfirmSelection") as Button
		_expect(decision and decision.text.contains("Lasting Ash Longbow"),"rewrite must name the resulting bow",errors)
		_expect(payment and payment.disabled and payment.text.contains("Need 2") and payment.text.contains("Have 1")
			and original==data,"a short balance must block payment without changing the candidate",errors)
		_expect(scroll and scroll.focus_mode==Control.FOCUS_ALL and table and table.get_child_count()>=12,
			"missing keyboard access to the long forged comparison",errors)
		if scroll and table and table.get_child_count()>=12:
			var heading := table.get_child(2) as Label
			_expect(heading.text==("After forging" if worn else "When Equipped") and heading.get_line_count()==1,
				"compact forecast must distinguish a worn item from a stored one",errors)
			for i in 12:
				var cell := table.get_child(i) as Label
				_expect(scroll.get_global_rect().grow(0.5).encloses(cell.get_global_rect()),
					"first two forecast rows must be visible without scrolling: "+cell.text,errors)
	viewport.queue_free()
	await _settle()


func _trial_names() -> void:
	var duplicate := {"R":"0.98","ratio":0.98,"p":0.49,"branches":2,"g":93,"hits":"42.51","growth_curve":[]}
	var growing := {"R":"1.04","ratio":1.04,"p":0.52,"branches":2,"g":93,"hits":"972.87","growth_curve":[]}
	var other := duplicate.duplicate(true)
	other.growth_curve = [{"generation":0,"events_display":"1"}]
	var rows := [duplicate,growing,duplicate.duplicate(true),other]
	var original := rows.duplicate(true)
	var choices := Trials.order(rows)
	_expect(choices.size()==3 and choices[0].ratio==1.04 and choices[1].copies==2 and choices[2].copies==1,
		"group identical readings only, in descending growth order",errors)
	var button := Trials.new(choices)
	panel.add_child(button)
	_expect(button.get_item_text(0).contains("Growing Split") and button.get_item_text(0).contains("52% × 2")
		and button.get_item_text(1).contains("Fading Split") and button.get_item_icon(1).get_width()==28,
		"trial name must distinguish opposite sides of the threshold",errors)
	_expect(button.change(duplicate,{"R":1.04,"p":0.52,"g":93}).contains("49% → 52%"),
		"missing explanation of growth",errors)
	_expect(Trials.tone(1.0)==1 and Trials.branches(0.5,1.0)==2 and Trials.branches(1.0,1.0)==1,
		"a steady arrow may come from two different setups",errors)
	for value in [null,"0.5",NAN,INF,0,-1,1.5,[],{}]:
		_expect(Trials.branches(value,1.0)==0,"unusable chance must give a neutral badge",errors)
	_expect(Trials.branches(0.42,1.0)==0 and rows==original,"invented or modified training evidence",errors)
	button.recall(1)
	_expect(button.selected==1 and button.tooltip_text.contains("2"),"lost duplicate trial count",errors)
	button.free()


func _range_test() -> void:
	var resolved := Resolver.new().resolve_fixture("calibration_convergent")
	var other := Resolver.new().resolve_fixture("calibration_exponential")
	var saved := Reports.build_report(other,"exponential")
	var bank := {other.build_fingerprint:saved}
	bank["unrelated"] = saved
	var data := {"expedition":true,"resolved_build":resolved,"training":{"reports_by_fingerprint":bank}}
	activity.clear()
	panel.present("training",{},{},"",data)
	await _settle()
	var marks := panel.find_children("EffectSeal","TextureRect",true,false)
	_expect(marks.size()==2,"each half of the split has a mark",errors)
	for mark: TextureRect in marks:
		var row := mark.get_parent().get_parent() as Control
		var bounds := mark.get_global_rect()
		_expect(mark.texture and mark.size==Vector2(32,32) and row.get_global_rect().grow(1).encloses(bounds),
			"the effect mark slipped into the next equipment row",errors)
	_expect(not panel.training_trace and not panel.find_child("TryChance",true,false),"untrained range borrowed a record",errors)
	panel.find_child("RunTrainingTrial",true,false).grab_focus()
	await _click("RunTrainingTrial")
	_expect(activity==["run_training_trial"],"training action did not launch",errors)
	var own := Reports.build_report(resolved,"convergent")
	bank[resolved.build_fingerprint] = own
	var snapshot := data.duplicate(true)
	panel.present("training",{},{},"Training dummy trial complete",data)
	await _settle()
	_expect(panel.find_child("RunTrainingTrial",true,false).has_focus(), "showing the trial lost keyboard focus",errors)
	var graph := panel.training_trace as Plot
	if not graph:
		errors.append("missing growth chart")
		return
	var measured: Dictionary = graph.trace_report()
	_expect(measured.drawing and measured.point_count==6 and measured.generations.back()==own.g,"range lost a saved sample",errors)
	var current := roundi(100.0*resolved.final_parameters.p)
	var change := "%d%% → %d%%" % [current,current+2]
	_expect(panel.get_action_button("TryChance").text.contains(change) and Reports.trial_chance(0.99)==1.0,
		"preview must give the actual percentage change, including the cap",errors)
	for id in ["TryChance","TrySpeed","TryLifetime"]:
		var toggle := panel.get_action_button(id)
		toggle.button_pressed = true
	await _settle()
	var expected := Reports.experiment(resolved,true,true,true)
	_expect(own.R<1 and expected.ratio>1 and panel.get_visible_text().contains("Exponential in preview") and
		panel.get_visible_text().contains(expected.expected),"workbench hid the threshold or total",errors)
	var gain := panel.find_child("TrainingHitFactor",true,false) as Label
	var final_hits: float = expected.growth_curve.back().events_float
	_expect(gain.visible and gain.text.contains("Preview") and is_equal_approx(graph.total_factor(),float(own.event_count)/final_hits),
		"preview needs both full totals",errors)
	_expect(graph.reading_at(own.g+1,false).is_empty(),"expired generations must not count",errors)
	_expect(graph.reading_at(own.g,false).events_display==own.event_count_display,"chart altered recorded total",errors)
	var prior := -1
	var index := graph.next_marker(0,KEY_HOME)
	var last := graph.next_marker(0,KEY_END)
	var series: Array = own.growth_curve+expected.growth_curve
	for step in series.size():
		var generation := int(series[index].generation)
		_expect(generation>prior,"keyboard must step in generation order",errors)
		prior = generation
		if index==last:
			break
		index = graph.next_marker(index,KEY_RIGHT)
	_expect(prior==maxi(own.g,expected.turns),"End should reach the longer chain",errors)
	_expect(measured==graph.trace_report() and expected.growth_curve.size()==6 and expected.growth_curve[-1].generation==expected.turns,
		"comparison must not overwrite the equipped trace",errors)
	await _click("TrainingDetailsToggle")
	_expect(panel.item_detail_dialog.visible and panel.item_detail_dialog.has_node("RangeNotes"),"no sample table",errors)
	panel.item_detail_dialog.hide()
	panel.get_action_button("SavedBuildToggle").button_pressed = true
	await _settle()
	var picker := panel.find_child("SavedBuildSelector",true,false) as OptionButton
	_expect(picker.get_item_text(0).contains("Growing Split") and picker.get_item_icon(0)!=null
		and panel.find_child("TrialDifference",true,false).text.contains("Chain Chance"),"unnamed saved trial",errors)
	var reading := panel.find_child("ExperimentReading",true,false).get_child(3) as Label
	_expect(picker.item_count==1 and reading.is_visible_in_tree() and reading.text == Counts.compact(saved.event_count)
		and reading.tooltip_text.contains(saved.event_count_display),"comparison must show only the saved build and retain its recorded total",errors)
	_expect(graph.reading_at(saved.g,true).events_display==saved.event_count_display,
		"formatting an estimate changed the saved reading",errors)
	_expect(gain.visible and gain.text.contains("Saved trial") and is_equal_approx(graph.total_factor(),float(own.event_count)/saved.event_count),
		"saved comparison needs its own hit factor",errors)
	for alternate: bool in [true,false]:
		var report := saved if alternate else own
		var sample := graph.reading_at(3,alternate)
		var truth := Reports.expected_cumulative_events(report.R,3)
		_expect(not sample.is_empty() and is_equal_approx(sample.magnitude,truth.magnitude),
			"read both lines at the same generation",errors)
	panel.get_action_button("SavedBuildToggle").button_pressed = false
	var reset: Button = panel.get_action_button("ResetWorkbench")
	reset.grab_focus()
	await _click("ResetWorkbench")
	_expect(reset.focus_mode == Control.FOCUS_NONE and panel.get_action_button("TryChance").has_focus(),
		"clearing the preview should return focus to the first experiment",errors)
	_expect(not gain.visible and is_nan(graph.total_factor()),"stale comparison",errors)
	_expect(not panel.get_action_button("TryChance").button_pressed and measured==graph.trace_report(),"trial did not reset",errors)
	_expect(activity==["run_training_trial"] and snapshot==data,"an experiment wrote to game state",errors)
	data.resolved_build = other
	panel.present("training",{},{},"",data)
	await _settle()
	var locale := preload("res://src/localization/game_locale.gd")
	var previous := locale.current()
	var line := panel.find_child("TrainingReading",true,false)
	var units := []
	for language in ["en","zh_CN","en"]:
		locale.select(language)
		await _settle()
		var printed: String = line.get_child(3).text
		units.append(printed)
		_expect(printed==Counts.compact(saved.event_count),"equipped trial uses current count units",errors)
		_expect(line.get_child(2).text==locale.text("G%d")%saved.g,"generation updates with the count",errors)
	_expect(units[0]!=units[1] and units[0]==units[2],"equipped units switch both ways",errors)
	locale.select(previous)
	locale.shutdown()


## A transfer can give different gloves the same effect. The range should
## follow that individual piece, even if the first-clear base is still here.
func _reward_links() -> void:
	var profile := {"inventory":{"equipment":[
		{"slot":"gloves","instance_id":"first","base_item_id":"turnfeather_gloves","rune_id":""},
		{"slot":"gloves","instance_id":"later","base_item_id":"piercer_gloves","rune_id":"breeding_split"}]},
		"progression":{"completed_node_ids":["mainline_03_first_elite"]}}
	var build := Resolver.new().resolve_fixture("calibration_convergent")
	build.connected_interfaces = []
	var data := {"expedition":true,"resolved_build":build}
	var viewed: Array[String] = []
	panel.inspect_effect_requested.connect(func(id: String): viewed.append(id))
	panel.present("training",profile,{},"",data)
	await _settle()
	await _click("CompareGloves")
	_expect(viewed==["later"] and not panel.find_child("CompareRing",true,false),
		"training did not locate the current effect owner",errors)
	profile.inventory.equipment.pop_back()
	panel.present("training",profile,{},"",data)
	await _settle()
	var clue := panel.find_child("TrainingNextStepCard",true,false) as Label
	_expect(not panel.find_child("CompareGloves",true,false) and clue and clue.text.contains("salvaged"),
		"training advertised an already claimed and lost effect",errors)
