extends "res://src/presentation/route_book.gd"
## A patrol continues after this screen closes. All decisions return to the
## game shell so the screen never owns a simulation or mutates the save.
signal back
signal patrol_requested(road: String, limit: int, target: String)
signal loadout_requested
signal inspect_requested
signal stop_requested
signal proof_requested(site: String, auto: bool)
signal confirmed
signal spire_requested

const UiKit := preload("res://src/presentation/ui_kit.gd")
const Roads := preload("res://src/systems/farther_along.gd")
const Modal := preload("res://src/presentation/modal_frame.gd")
const Gate := preload("res://src/presentation/proof_gate.gd")
const Watch := preload("res://src/presentation/patrol_watch.gd")
const Ledger := preload("res://src/presentation/patrol_ledger.gd")
const Emblem := preload("res://src/presentation/art/enamel_icons.gd")
const Warning := preload("res://src/presentation/report_evidence_mark.gd")
const LastHit := preload("res://src/presentation/result/last_hit.gd")
const Rite := preload("res://src/presentation/everlife_rite.gd")
var _record := {}
var _accepted := false
var _profile := {}
var _state := {}
var _ledger: Ledger
var _watch
var _restore_focus := ""
var _confirming := false
var _auto := false
var _selection := ""
var _count := 1
var _target := ""
var _message := ""
var _last_hit := {}

func present(profile: Dictionary, state: Dictionary, message: String, record: Dictionary = {}, battle = null, loss: Dictionary = {}) -> void:
	_watch = battle
	_record = record
	_accepted = profile.immortality.unlocked and not record.is_empty()
	_profile = profile
	_state = state
	if state.active or (_selection.is_empty() and state.road != ""):
		_selection = state.road
		_count = state.limit
		_target = state.get("target","")
	_last_hit = LastHit.record(loss)
	_message = message
	_rebuild()

func return_from_proof(automated: bool, fought: String, record: Dictionary) -> void:
	_auto = automated
	_restore_focus = fought
	if Roads.complete(record.proofs,fought):
		for site in Roads.SITES:
			if not Roads.complete(record.proofs,site):
				_restore_focus = site
				break
		if Roads.ready(record.proofs):
			_restore_focus = "OpenSpire" if record.unlocked else "ReviewEverlife"


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _profile.is_empty():
		_rebuild()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()

func _cancel() -> void:
	if _confirming or _accepted:
		_confirming = false
		_accepted = false
		_rebuild()
	else:
		back.emit()

func _rebuild() -> void:
	var prior := get_viewport().gui_get_focus_owner()
	if prior!=null and _restore_focus=="" and _page.is_ancestor_of(prior):
		_restore_focus = String(prior.name)
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	_ledger = null
	var header := _row(_page)
	var title := _line(header, tr("Immortality" if _accepted else ("Everlife Altar" if _confirming else "Act II  ·  Farther Along")), 28, GOLD)
	title.add_theme_font_override("font", Shell.ui_font())
	if _profile.immortality.unlocked and not _confirming and not _accepted:
		var onward := _button(header, "The Silent Spire", func(): spire_requested.emit())
		onward.name = "OpenSpire"
		onward.custom_minimum_size.x = 248
		UiKit.set_action_disabled(onward, _state.active)
		Shell.apply_primary_button(onward)
	var close := _button(header, "Patrol & Trials" if _accepted else ("Cancel" if _confirming else "Hearthside"), _cancel)
	close.name = "CloseChapter"
	close.grab_focus()
	if _confirming or _accepted:
		_altar()
		_restore_focus = "ReviewEverlife"
		return
	var spread := _row(_page)
	spread.size_flags_vertical = SIZE_EXPAND_FILL
	var controls := _column(spread, 0.42, false)
	var proofs := _column(spread, 0.58, false)
	controls.add_theme_constant_override("separation",8)
	proofs.add_theme_constant_override("separation",7)
	_patrol(controls)
	_proofs(proofs)
	var story := tr("Iven  ·  I can run the road again. What should I look for?")
	if _profile.immortality.unlocked:
		story = tr("Mira returns your medicine to the shared cabinet. Your old pouch holds nuts now.")
	elif Roads.ready(_profile.immortality.proofs):
		story = tr("Iven  ·  All four records are here. The choice is yours.")
	if _state.active:
		story = tr("Return to Hearthside to work on your build. Stop the patrol before a new fight.")
	elif not _message.is_empty():
		story = tr(_message)
	if not _state.active and not _last_hit.is_empty():
		_trial_note()
	else:
		_line(_page, story, 19, GOLD).name = "TrialNote"
	if _restore_focus!="" and not _restore_focus.begins_with("@"):
		var focus := _page.find_child(_restore_focus,true,false) as BaseButton
		if focus!=null and not focus.disabled:
			Modal.focus_next_frame(focus)
	_restore_focus = ""

func _patrol(box: VBoxContainer) -> void:
	var heading := _line(box, tr("Auto patrol"), 24, JADE)
	heading.custom_minimum_size.y = 50
	heading.add_theme_font_override("font",Shell.ui_font())
	var match_id := String(_state.get("found_id",""))
	var matched := match_id!="" and (_profile.inventory.equipment as Array).any(func(item):return item.instance_id==match_id)
	if match_id!="" and not matched:
		_state = _state.duplicate()
		_state.found_id = ""
		_state.reason = "This find is no longer in your bag."
	var watch: Watch
	if not matched:
		watch = Watch.new()
		box.add_child(watch)
	if _state.active:
		watch.connect_field(_watch)
		_receipts(box)
		var count := tr(["One hunt","Three hunts","Repeat until stopped"][[1,3,0].find(_count)])
		var goal := tr(Roads.TARGETS[_target]) if Roads.TARGETS.has(_target) else tr("No loot filter")
		_line(box,count+"   ·   "+goal,18,GOLD)
		_line(box,tr("New gear takes effect next hunt. Closing the game ends the patrol."),18)
		var controls := _row(box)
		var loadout := _button(controls,"Loadout",func(): loadout_requested.emit())
		loadout.name = "PatrolLoadout"
		loadout.icon = Emblem.get_icon("loadout")
		loadout.size_flags_horizontal = SIZE_EXPAND_FILL
		Shell.apply_primary_button(loadout)
		var stop := _button(controls,"Stop patrol",func(): stop_requested.emit())
		stop.name = "StopPatrol"
		stop.tooltip_text = tr("Keep settled loot. Leave the current hunt.")
		return
	if _state.road=="" and _state.reason=="":
		_line(box,tr("Clear a road once to send your proxy back. Keep playing in town while it hunts."),19)
	else:
		_receipts(box)
	var first := _choices(box)
	if _state.road=="" and _state.reason=="":
		_line(box,tr("New gear takes effect next hunt. Closing the game ends the patrol."),18,GOLD)
	var actions := _row(box)
	if matched:
		var inspect := _button(actions, "Inspect find", func(): inspect_requested.emit())
		inspect.name = "InspectFind"
		inspect.size_flags_horizontal = SIZE_EXPAND_FILL
		Shell.apply_primary_button(inspect)
	var send := _button(actions, "Start patrol", func(): patrol_requested.emit(_selection, _count, _target))
	send.size_flags_horizontal = SIZE_EXPAND_FILL
	send.name = "StartPatrol"
	UiKit.set_action_disabled(send, first < 0)
	if not matched:
		Shell.apply_primary_button(send)


func _choices(box: VBoxContainer) -> int:
	var select := UiKit.picker()
	select.name = "PatrolRoad"
	box.add_child(select)
	var first := -1
	for id in Roads.PATROLS:
		var available := Roads.can_patrol(_profile, id)
		var index := select.item_count
		select.add_item(tr(Roads.PATROLS[id]) if available else tr("%s · Clear first") % tr(Roads.PATROLS[id]))
		select.set_item_metadata(index, id)
		select.set_item_disabled(index, not available)
		if available and (first < 0 or id == _selection):
			first = index
	if first < 0:
		select.add_item(tr("Clear a side contract first"))
		select.select(select.item_count - 1)
	else:
		select.select(first)
		_selection = select.get_item_metadata(first)
	UiKit.set_action_disabled(select, first<0)
	select.item_selected.connect(func(i): _selection = select.get_item_metadata(i))
	var repeat := UiKit.picker()
	repeat.name = "PatrolLimit"
	box.add_child(repeat)
	for name_key in ["One hunt","Three hunts","Repeat until stopped"]:
		repeat.add_item(tr(name_key))
	repeat.select([1,3,0].find(_count))
	UiKit.set_action_disabled(repeat, first<0)
	repeat.item_selected.connect(func(i): _count = [1,3,0][i])
	var seek := UiKit.picker()
	seek.name = "PatrolTarget"
	seek.fit_to_longest_item = false
	seek.add_item(tr("No loot filter"))
	seek.set_item_metadata(0,"")
	if not Roads.can_seek(_profile,_target):
		_target = ""
	for key in Roads.TARGETS:
		if not Roads.can_seek(_profile,key):
			continue
		seek.add_item(tr(Roads.TARGETS[key]))
		seek.set_item_metadata(seek.item_count-1,key)
		if key == _target:
			seek.select(seek.item_count-1)
	UiKit.set_action_disabled(seek, first < 0)
	seek.item_selected.connect(func(i): _target = seek.get_item_metadata(i))
	box.add_child(seek)
	return first


func _receipts(box: VBoxContainer) -> void:
	_ledger = Ledger.new()
	_ledger.inspect_requested.connect(inspect_requested.emit)
	box.add_child(_ledger)
	_ledger.setup(_profile,_state)
	if _state.get("found_id","")!="":
		_ledger.size_flags_vertical = SIZE_EXPAND_FILL


func update_status(data: Dictionary) -> void:
	_state = data
	if _ledger!=null:
		_ledger.report(data)


func _trial_note() -> void:
	var note := _row(_page)
	note.name = "TrialNote"
	var pin := Warning.new()
	pin.kind = "bottleneck"
	pin.set_warning(true)
	note.add_child(pin)
	var detail := tr(LastHit.move_name(_last_hit))
	if _last_hit.source=="threshold_colossus":
		detail = tr(LastHit.opponent(_last_hit.source,_last_hit))+"  ·  "+detail
	var title := _line(note,detail,19,GOLD)
	title.name = "TrialStrike"
	title.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var tip: String = "Visit the Proxy Bay to adjust your next Auto run." if _auto else LastHit.TIPS[_last_hit.attack]
	var hint := _line(note,tr(tip),19)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line(note,tr("Progress kept."),19,JADE).size_flags_horizontal = SIZE_SHRINK_END


func _proofs(box: VBoxContainer) -> void:
	var record: Dictionary = _profile.immortality
	var header := _row(box)
	var heading := _line(header, tr("Trials of Everlife"), 24, GOLD)
	heading.add_theme_font_override("font",Shell.ui_font())
	_trial_modes(header)
	_line(box,tr("Defeat each guardian and survive three 8-second intervals. Each mark is saved."),18)
	for site in Roads.SITES:
		var gate := Gate.new()
		box.add_child(gate)
		gate.setup(site,Roads.SITES[site],record.proofs,_state.active)
		gate.pressed.connect(_enter.bind(site))
	if record.unlocked:
		_line(box, tr("Immortal  ·  Leia still saves you breakfast."), 20, JADE)
	else:
		var altar := _button(box, "Review Everlife", func():
			_confirming = true
			_rebuild())
		altar.name = "ReviewEverlife"
		UiKit.set_action_disabled(altar, not Roads.ready(record.proofs) or _state.active or _record.is_empty())
		if not altar.disabled:
			Shell.apply_primary_button(altar)
		else:
			altar.icon = Emblem.get_icon("light")
			altar.text = tr("Everlife Altar  ·  %d / 16 marks")%record.proofs.size()


func _trial_modes(header: HBoxContainer) -> void:
	var modes := _row(header)
	modes.name = "ProofMode"
	modes.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for auto in [false, true]:
		var button := _button(modes, "Auto" if auto else "Manual", func(): _auto = auto)
		button.name = "TrialAuto" if auto else "TrialManual"
		button.custom_minimum_size = Vector2(122 if auto else 142, 46)
		button.accessibility_name = tr("Proxy fights the trial" if auto else "Fight the trial yourself")
		button.tooltip_text = tr("Stop the patrol before entering a trial.") if _state.active else button.accessibility_name
		button.add_theme_constant_override("icon_max_width", 28)
		button.texture_filter = TEXTURE_FILTER_NEAREST
		button.icon = Emblem.get_icon("proxy" if auto else "contract")
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = _auto == auto
		UiKit.set_action_disabled(button, _state.active)
		for state in ["pressed", "hover_pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("173846" if state=="pressed" else "214958")
			style.border_color = GOLD
			style.set_border_width_all(1)
			style.border_width_bottom = 3
			style.set_corner_radius_all(3)
			button.add_theme_stylebox_override(state, style)
			button.add_theme_color_override("font_"+state+"_color", GOLD)


func _enter(site: String) -> void:
	proof_requested.emit(site, _auto)

func _altar() -> void:
	var scene := Rite.new()
	_page.add_child(scene)
	scene.accept.connect(confirmed.emit)
	scene.ascend.connect(spire_requested.emit)
	scene.setup(_record,_accepted)
