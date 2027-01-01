extends "res://src/presentation/route_book.gd"
## The loadout is edited in town. Only the game shell can commit a change.
signal back
signal choice(key: String, value: String)
signal depart(id: String)
signal compare_prize(item_id: String, context: Dictionary)
const Panorama := preload("res://src/presentation/ending_panorama.gd")
const Path := preload("res://src/systems/spire_path.gd")
var _data := {}
var _site := ""
var _message := ""
var last_item := {}
var prize_equipped := false
enum Page { SITE, REVIEW, FORECAST, NOTES, REWARD, PRAYER }
const Trial := preload("res://src/systems/spire_sequence.gd")
const Ledger := preload("res://src/presentation/spire/last_cast.gd")
const Ink := preload("res://src/presentation/spire/workshop_style.gd")
const Bench := preload("res://src/presentation/spire/sequence_bench.gd")
const Book := preload("res://src/presentation/spire/ivens_book.gd")
const Card := preload("res://src/presentation/spire/guardian_card.gd")
var _mode := Page.SITE
var _focus := "Site"
var _return_to := "Site"


func present(data: Dictionary, message: String, review: Dictionary = {}) -> void:
	_data = data
	_message = message
	if _site=="":
		_site = "zero"
		for road in Path.ROADS:
			if not data.wins.has(road) and Path.available(data,road):
				_site = road
				break
		if not data.last.is_empty() and not data.last.won:
			_site = data.last.id
	var returning: String = review.get("site","")
	if returning in Path.ROADS and Path.available(data,returning):
		_site = returning
		# Salvaging the prize removes the shortcut as well as its details.
		if not last_item.is_empty() and last_item.instance_id==review.get("item_id",""):
			_mode = Page.REWARD
			_return_to = "SpireTrophy"
			_focus = "ComparePrize"
	_rebuild(review.get("research",""))


func _notification(what: int) -> void:
	if what==NOTIFICATION_TRANSLATION_CHANGED and not _data.is_empty() and is_inside_tree():
		var focus := get_viewport().gui_get_focus_owner()
		if focus and _page.is_ancestor_of(focus):
			_focus = focus.name
		_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _mode!=Page.SITE:
			_close()
		else:
			back.emit()


func _open(page: Page, origin: String, focus: String) -> void:
	if _mode==page:
		_close()
		return
	_mode = page
	_return_to = origin
	_focus = focus
	_rebuild()


func _close() -> void:
	_mode = Page.SITE
	_focus = _return_to
	_rebuild()


func _change(key: String, value: String, origin := "") -> void:
	_focus = origin if origin!="" else key
	choice.emit(key,value)


func _recall() -> void:
	_mode = Page.SITE
	_change("recall","","Recall")


func _restore() -> void:
	_mode = Page.SITE
	_change("load_best",_site,"Challenge")


func _research_choice() -> String:
	var study := _page.find_child("Research",true,false) as OptionButton
	return study.get_item_metadata(study.selected) if study and study.selected>=0 else ""


func _go_to_prize() -> void:
	if _mode==Page.REWARD and not last_item.is_empty():
		compare_prize.emit(last_item.instance_id,{"site":_site, "research":_research_choice()})


func _rebuild(selected := "") -> void:
	if selected=="":
		selected = _research_choice()
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	if _message!="":
		Ink.label(_page,tr(_message),18,Ink.AMBER)
	if _data.ending>0 and _data.ending<=Path.SCENES.size():
		_ending(int(_data.ending)-1)
		return
	_top()
	var spread := _row(_page)
	spread.size_flags_vertical = SIZE_EXPAND_FILL
	Bench.new().mount(_folio(spread,.514),_data,_mode==Page.FORECAST,
		_open.bind(Page.FORECAST,"compare","CloseTest"),_change,selected)
	var right := _folio(spread,.486)
	right.add_theme_constant_override("separation",6)
	if _mode==Page.REVIEW and Path.best_run(_data,_site).is_empty():
		_mode = Page.SITE
	match _mode:
		Page.FORECAST: Book.compare(right,_data,_site,_close)
		Page.NOTES: Book.glossary(right,_close)
		Page.REWARD: Ledger.detail(right,_data,last_item,_close,_go_to_prize,prize_equipped)
		Page.REVIEW: Book.review(right,_data,_site,_restore,_close)
		Page.PRAYER: Book.prayer(right,_close)
		_: _route(right)
	var target := _page.find_child(_focus,true,false) as Control
	if target==null:
		target = _page.find_child("Site",true,false) as Control
	if target==null:
		target = _page.find_child("kit",true,false) as Control
	if target!=null and target.is_visible_in_tree():
		target.grab_focus()


func _folio(parent: Control, ratio: float) -> VBoxContainer:
	var panel := Frame.new(Frame.Kind.REPORT,Vector4(22,19,22,20))
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	panel.mouse_filter = MOUSE_FILTER_STOP
	parent.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	return column


func _top() -> void:
	var head := Ink.row(_page,12)
	Ink.label(head,tr("The Silent Spire"),30,Ink.GOLD).size_flags_horizontal = SIZE_SHRINK_BEGIN
	if _data.best==[0,0,0,0]:
		Ink.label(head,tr("Halls cleared  %d / 6")%_data.wins.size(),20,Ink.DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		Ink.term(head,"SpireBest",Path.reading(_data.best,_data.best_half),Ink.JADE,22,tr("Best hit  %s"),HORIZONTAL_ALIGNMENT_CENTER)
	Ink.action(head,"Guide",tr("Number guide"),_open.bind(Page.NOTES,"Guide","CloseNotes"))
	if _data.wins.has("archive"):
		Ink.action(head,"Prayer",tr("Endless Prayer"),_open.bind(Page.PRAYER,"Prayer","ClosePrayer"))
	if _data.ending>0:
		Ink.action(head,"Recall",tr("Replay ending"),_recall)
	Ink.action(head,"LeaveSpire",tr("Back"),back.emit)


func _route(col: VBoxContainer) -> void:
	var nav := Bench.menu(col,"Site")
	nav.add_theme_font_size_override("font_size",21)
	nav.custom_minimum_size.y = 42
	for road in Path.ROADS:
		var index := nav.item_count
		var marker := "◆" if _data.wins.has(road) else "◇"
		nav.add_item("%s   %02d    %s"%[marker,index+1,tr(Path.ROUTES[road][0])])
		nav.set_item_metadata(index,road)
		nav.set_item_disabled(index,not Path.available(_data,road))
		if road==_site:
			nav.select(index)
	nav.item_selected.connect(_select)
	var active: Array = _data.kits[int(_data.active)]
	Card.new().mount(col,_site,{},Trial.rehearsal(_site,active))
	Ink.label(col,tr(Path.ROUTES[_site][4]),19,Ink.PALE,true)
	if not _data.wins.has(_site):
		var finds := Ink.row(col,6)
		var names := PackedStringArray()
		for key in Path.REWARDS[_site]:
			if key in _data.owned:
				continue
			Ink.emblem(finds,key,32)
			names.append(tr(Path.NAMES[key][0]))
		var prize := "  +  ".join(names) if not names.is_empty() else tr("Equipment +1  ·  Study +1  ·  XP +%d")%400
		Ink.label(finds,tr("First clear  ·  %s")%prize,18,Ink.JADE,true).name = "FirstClear"
	var record := Path.best_run(_data,_site)
	if not record.is_empty():
		_record(col,record)
	Ledger.present(col,_data,last_item,_open.bind(Page.REWARD,"SpireTrophy","CloseReward"))
	var instruction := "Hold Space + Q. Dodge the violet pulses with Shift." if active[2]=="release" else "Hold Space + Q + E. Dodge the violet pulses with Shift."
	if _data.auto:
		instruction = "Auto uses your sequence and dodges incoming pulses."
	var fix := Book.repair(active,_data.owned)
	if fix!="":
		var alert := Ink.row(col,8)
		Ink.emblem(alert,fix,30)
		var words := tr("Seal and Dash conflict. Try %s.")%tr(Path.NAMES[fix][0])
		Ink.label(alert,words,18,Ink.AMBER,true).name = "SequenceWarning"
	else:
		Ink.label(col,tr(instruction),18,Ink.DIM,true)
	var row := Ink.row(col)
	var mode := Ink.action(row,"auto",tr("Auto" if _data.auto else "Manual"),_change.bind("auto",""))
	mode.custom_minimum_size.x = 142
	var start := Ink.action(row,"Challenge",tr("Challenge"),depart.emit.bind(_site))
	start.size_flags_horizontal = SIZE_EXPAND_FILL
	start.custom_minimum_size.y = 48
	start.add_theme_font_size_override("font_size",22)
	Shell.apply_primary_button(start)


func _record(col: VBoxContainer, record: Dictionary) -> void:
	var score := Ink.row(col,12)
	var left := Ink.col(score,0)
	Ink.label(left,tr("%s best  ·  %.2f s")%[tr("Auto" if _data.auto else "Manual"),record.tick/30.],20,Ink.GOLD)
	var goal := "Win without a break."
	if record.clean:
		goal = "Try another seal, Dash or return path." if not record.alternate else "Flawless  ·  Two paths found"
	Ink.label(left,tr(goal),18,Ink.JADE,true)
	Ink.action(score,"Review",tr("Review kit"),_open.bind(Page.REVIEW,"Review","CloseRecord"))


func _select(index: int) -> void:
	_site = Path.ROADS[index]
	_focus = "Site"
	_rebuild()


func _ending(i: int) -> void:
	var scene: Array = Path.SCENES[i]
	var vista := Panorama.new(i)
	vista.mount(_page)
	var panel := Frame.new(Frame.Kind.REWARDS if i >= 2 else Frame.Kind.REPORT, Vector4(32, 20, 32, 22))
	panel.name = "EndingDialogue"
	_page.add_child(panel)
	var row := _row(panel)
	row.add_theme_constant_override("separation", 28)
	var story := VBoxContainer.new()
	story.add_theme_constant_override("separation", 8)
	story.size_flags_horizontal = SIZE_EXPAND_FILL
	story.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(story)
	var header := _row(story)
	var title := _line(header,tr(scene[0]),32,GOLD)
	var story_line := String(scene[1])
	if i==0 and _data.wins.has("zero"):
		var latest: Dictionary = _data.last
		var peak := Path.reading(_data.best,_data.best_half)
		if latest.get("id")=="zero" and latest.get("won",false):
			peak = Path.reading(latest.peak,latest.half)
		if peak!="g64":
			story_line = Path.BEYOND
		Ink.term(header,"RecordedPeak",peak,Ink.JADE,26,tr("Iven’s record  ·  %s"),HORIZONTAL_ALIGNMENT_RIGHT)
	title.theme_type_variation = "DisplayLabel"
	_line(story, tr(story_line), 22)
	_line(story, tr(scene[2]), 22, JADE)
	var actions := VBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	row.add_child(actions)
	var marks := _line(actions, "◆  ".repeat(i+1) + "◇  ".repeat(Path.SCENES.size()-i-1), 18, GOLD)
	marks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marks.autowrap_mode = TextServer.AUTOWRAP_OFF
	marks.accessibility_name = tr("Page %d / %d") % [i+1, Path.SCENES.size()]
	var next := _button(actions, scene[3], func(): choice.emit("advance",""))
	next.name = "ContinueEnding"
	next.custom_minimum_size = Vector2(236, 54)
	Shell.apply_primary_button(next)
	next.grab_focus()
