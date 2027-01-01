extends SceneTree
## The workbench may simulate a cast. Only a committed choice spends
## points or changes a sequence, and only a fight sets a personal best.
const Workshop := preload("res://src/presentation/spire_screen.gd")
const Ink := preload("res://src/presentation/spire/workshop_style.gd")
const Book := preload("res://src/presentation/spire/ivens_book.gd")
const Path := preload("res://src/systems/spire_path.gd")
const Sequence := preload("res://src/systems/spire_sequence.gd")
var data := Path.fresh()
var screen: Workshop
var errors: Array[String] = []
var decisions := 0
var route := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	screen = Workshop.new()
	root.add_child(screen)
	screen.choice.connect(_select)
	screen.depart.connect(_depart)
	screen.present(data,"")
	await process_frame
	_check(_control("Rehearsal").text=="Test  ·  Goal in 1 cast","read the first goal from the loaded kit")
	_check(_control("Effect3").text.contains("No Dash") and _control("Effect4").text.contains("No return"),
		"direct Mark should explain why the Crown and return path have no effect")
	_check(_control("FirstSequence")!=null,"first-time route lesson")
	_check(_control("SequenceName").text=="Single power","show the first operation")
	_check(_control("Fixed1").visible and not _control("Part1").visible,"a single choice has no dropdown")
	_check(_control("Part0").visible and _control("Part0").item_count==2,"available nocks")
	_check(root.gui_get_focus_owner()==_control("Site"),"starts in destination selector")
	var before := data.duplicate(true)
	_press("Guide")
	_check(_control("Symbol5").term==Path.goal("zero").label(),"last guide example matches actual goal")
	_press("CloseNotes")
	_check(root.gui_get_focus_owner()==_control("Guide"),"restore opener")
	_press("compare")
	_check(_control("Trial0").text==_control("Trial1").text,"equal kits give the same result")
	_check(_control("TestName1").text.ends_with(_control("SequenceName").text),"A and B have matching names")
	_check(_control("Sample0_0").term==Sequence.sample(data.kits[0])[0],"forecast term uses real operation")
	_press("CloseTest")
	_check(data==before and decisions==0,"opening reference pages leaves profile untouched")
	_prepare()
	_research()
	_records()
	_all_repairs()
	_workbench()
	await process_frame
	screen.free()
	for error in errors:
		printerr(error)
	print("PASS test_spire_workshop.gd" if errors.is_empty() else "FAIL test_spire_workshop.gd")
	quit(0 if errors.is_empty() else 1)


func _prepare() -> void:
	for site in ["archive","loom"]:
		data.wins[site] = 1
		for part in Path.REWARDS[site]:
			Path.grant(data,part)
	_check(Path.change(data,"equip","echo"),"echo unlocked")
	data.study = 3
	var fight := Sequence.new("loom",data.kits[0],1.)
	fight.charge = 100
	fight.mark(20)
	fight.dash(24)
	data.last = fight.report(24)
	_check(data.last.won,"two powers clear Loom")
	data.best = data.last.peak
	Path.record_win(data,data.last,false)
	data = JSON.parse_string(JSON.stringify(data))
	_check(Path.valid(data),"legacy numeric types")
	screen.present(data,"")
	_pick("Site","loom")
	_check(_control("Review")!=null,"best run available")
	_check(_control("PeakCast").term==data.last.first,"recorded hit")
	_check(_control("SpireTrophy")==null,"missing item has no inspect shortcut")


func _research() -> void:
	var before := data.duplicate(true)
	_pick("Research","prism")
	_check(data==before and _control("StudyPreview").text==Path.NAMES.prism[1],"preview, no spend")
	_check(_control("StudySource").text.contains(Path.ROUTES.vault[0]),"identifies alternate source before spending")
	_press("Guide")
	_press("CloseNotes")
	_check(_control("StudyPreview").text==Path.NAMES.prism[1],"reference pages preserve study choice")
	_press("Study")
	_check(data.study==1 and "prism" in data.owned and data.kits==before.kits,"grant without equip")
	_pick("Site","zero")
	_check(_control("TargetTerm").term==Path.goal("zero").label() and
		_control("TargetTerm").text.contains("Graham’s number"),"summit explains the symbol before departure")
	_check(_control("FirstClear").text.contains("Split clasp"),"unowned part still offered")
	_pick("Site","loom")
	_check(_control("Study").disabled,"insufficient points")
	_pick("Part1","prism")
	_check(data.kits[0][1]=="prism" and _control("SequenceWarning")!=null,"catch a broken pairing")
	_check(_control("Effect2").text.contains("Turning path") and _control("Effect4").text.contains("Echo step"),
		"show the incompatible parts beside the controls that change them")
	_check(root.gui_get_focus_owner()==_control("Part1"),"focus restored after equip")
	_press("compare")
	_check(_control("Trial0")==null and _control("Trial1").text.contains("Below goal"),"incompatible and short read differently")
	_check(_control("Sample0_0")==null and _control("Sample1_4")!=null,"only valid sample calculated")
	_press("CloseTest")
	_pick("Part1","ink")
	_check(_control("SequenceWarning")==null,"repaired")
	_check(Path.valid(data),"valid after research and equip")


func _records() -> void:
	_press("kit")
	var original: Array = data.kits[0].duplicate()
	_press("Review")
	_press("LoadRecord")
	_check(data.active==1 and data.kits[1]==data.last.kit and data.kits[0]==original,"only replace active sequence")
	_check(_control("Challenge").has_focus(),"ready to retry with best kit")
	_press("auto")
	_check(_control("Review")==null,"Manual record stays separate")
	_pick("Site","zero")
	_press("Challenge")
	_check(route=="zero","send selected route")


func _workbench() -> void:
	var kit_a := ["steel","script","fold","crown","order","guard"]
	var baseline := kit_a.duplicate()
	for pair in [["vault",2],["gauge",3],["zero",66]]:
		var trial := Sequence.rehearsal(pair[0],kit_a)
		_check(trial.won and trial.casts==pair[1],"goal %s"%pair[0])
	_check(kit_a==baseline,"test preserves socket choices")
	kit_a[4] = "surge"
	kit_a[5] = "spring"
	_check(Sequence.rehearsal("zero",kit_a).casts==67,"Quick clasp with a long path")
	kit_a[4] = "order"
	kit_a[2] = "echo"
	kit_a[5] = "twin"
	_check(Sequence.rehearsal("zero",kit_a).casts==64,"Split clasp echoes")
	kit_a[4] = "height"
	_check(Sequence.rehearsal("zero",kit_a).broken,"invalid Echo path")
	var short := Sequence.rehearsal("loom",Path.fresh().kits[0])
	_check(not short.broken and not short.won and short.casts==Sequence.TEST_LIMIT,"the starter falls short of the second target")
	for seal in Path.PARTS[1]:
		for step in Path.PARTS[2]:
			for crown in Path.PARTS[3]:
				for path in Path.PARTS[4]:
					var kit := ["steel",seal,step,crown,path,"guard"]
					var series := Sequence.sample(kit)
					var valid: bool = step=="release" or (step=="fold" and seal!="ink") or (step=="echo" and (seal=="ink" or path=="order"))
					_check(series.size()==(5 if valid else 0),"operation compatibility %s"%str(kit))
					_check(Sequence.linked(kit)==valid and (Ink.sequence_name(kit)=="Broken link")==not valid,
						"name matches actual casts for %s"%str(kit))
					if valid and (step=="release" or crown=="open"):
						_check(not Ink.sequence_name(kit).contains("loop"),"a direct cast does not return")
					for ward in ["spring","twin"]:
						kit[5] = ward
						_check(Sequence.sample(kit)==series,"uninterrupted operation %s"%str(kit))


func _all_repairs() -> void:
	var owned: Array = []
	for pieces in Path.PARTS:
		owned.append_array(pieces)
	for seal in Path.PARTS[1]:
		for step in Path.PARTS[2]:
			for path in Path.PARTS[4]:
				var kit := ["steel",seal,step,"crown",path,"guard"]
				var available := kit+["ink","release"]
				for set_of_parts in [available,owned]:
					var copy := kit.duplicate()
					var fix := Book.repair(copy,set_of_parts)
					_check(copy==kit,"probe does not mutate")
					if not Sequence.sample(kit).is_empty():
						_check(fix.is_empty(),"no unnecessary repair")
						continue
					_check(fix in set_of_parts,"repair is owned")
					for i in Path.PARTS.size():
						if fix in Path.PARTS[i]:
							copy[i] = fix
					_check(not Sequence.sample(copy).is_empty(),"repair works")


func _control(id: String):
	return screen.find_child(id,true,false)


func _pick(id: String, key: String) -> void:
	var picker: OptionButton = _control(id)
	for i in picker.item_count:
		if picker.get_item_metadata(i)==key and not picker.is_item_disabled(i):
			picker.select(i)
			picker.item_selected.emit(i)
			return
	_check(false,"missing selection "+key)


func _press(id: String) -> void:
	var button: Button = _control(id)
	if button==null or button.disabled:
		_check(false,"unavailable "+id)
		return
	button.pressed.emit()


func _depart(site: String) -> void:
	route = site


func _select(key: String, value: String) -> void:
	decisions += 1
	_check(Path.change(data,key,value),"choice "+key)
	screen.present(data,"")


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors.append(message)
