extends Control
## Side-view combat keeps moving while Tab is open. The report stays in the
## sky. Readings from the expedition and forecasts have distinct headings.
const Readings := preload("res://src/presentation/side_combat/callouts.gd")
const Notation := preload("res://src/presentation/spire/notation.gd")
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Metal := preload("res://src/presentation/metal_controls.gd")
const Meter := preload("res://src/presentation/arena_hud/engraved_meter.gd")
const Marks := preload("res://src/presentation/proof_marks.gd")
const Phrases := preload("res://src/presentation/arena_hud/hud_text.gd")
const VIOLET := Color("d7bcff")
const GOLD := Color("ffdb92")
const JADE := Color("86f8d8")
const WHITE := Color("fbf1dc")
const BLUE := Color("bbcddf")
const COLUMN := 279
const WIDTH := 1184
const HEIGHT := 132
const Y := 92
var page := 0
var _art: Array[TextureRect] = []
var _names: Array[Label] = []
var _keys: Array[Label] = []
var _values: Array[Label] = []
var _terms: Array[Notation] = []
var _ruler: HSlider
var _switch: Button
var _current: Dictionary


func mount(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	panel.anchor_right = 0.0
	panel.offset_left = (1280-WIDTH)/2
	panel.offset_top = Y
	panel.offset_right = panel.offset_left+WIDTH
	panel.offset_bottom = Y+HEIGHT
	panel.mouse_filter = MOUSE_FILTER_STOP
	name = "LiveReport"
	panel.add_child(self)
	mouse_filter = MOUSE_FILTER_PASS
	texture_filter = TEXTURE_FILTER_NEAREST
	for col in 4:
		var x := 18+col*COLUMN
		var badge := TextureRect.new()
		badge.name = "Emblem%d" % col
		badge.mouse_filter = MOUSE_FILTER_IGNORE
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.position = Vector2(x,9)
		badge.size = Vector2(28,28)
		add_child(badge)
		_art.append(badge)
		_names.append(_label("Title%d"%col,Rect2(x+37,7,COLUMN-62,28),20,GOLD))
		for row in 3:
			var y := 43+row*26
			var id := 3*col+row
			_keys.append(_label("Field%d"%id,Rect2(x,y,140,26),18,BLUE))
			var value := _label("Reading%d"%id,Rect2(x+140,y,COLUMN-176,26),18,WHITE)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_values.append(value)
			if id<2:
				var term := Notation.new()
				term.name = "Expression"+str(id)
				term.align = HORIZONTAL_ALIGNMENT_RIGHT
				term.hide()
				add_child(term)
				_terms.append(term)
	_ruler = HSlider.new()
	_ruler.theme = Theme.new()
	Metal.apply_tracks(_ruler.theme)
	_ruler.name = "GenerationRuler"
	_ruler.focus_mode = FOCUS_NONE
	_ruler.value_changed.connect(_reading_at)
	_ruler.position = Vector2(COLUMN+23,72)
	_ruler.size = Vector2(2*COLUMN-44,42)
	_ruler.hide()
	add_child(_ruler)
	_switch = Button.new()
	_switch.name = "ReportPage"
	_switch.position = Vector2(WIDTH-57,16)
	_switch.size = Vector2(44,HEIGHT-32)
	_switch.focus_mode = FOCUS_NONE
	for state: String in ["normal","hover","pressed"]:
		var skin := Metal.action("calm" if state=="normal" else ("down" if state=="pressed" else "hover"))
		skin.set_content_margin_all(0)
		_switch.add_theme_stylebox_override(state,skin)
	_switch.add_theme_font_size_override("font_size",18)
	_switch.add_theme_color_override("font_color",GOLD)
	_switch.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_switch.pressed.connect(flip)
	add_child(_switch)


func _label(id: String, rect: Rect2, pts: int, tone: Color) -> Label:
	var out := Label.new()
	out.name = id
	out.mouse_filter = MOUSE_FILTER_PASS
	out.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	out.clip_text = true
	out.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	out.position = rect.position
	out.size = rect.size
	out.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	out.add_theme_font_size_override("font_size",pts)
	out.add_theme_color_override("font_color",tone)
	add_child(out)
	return out


func _draw() -> void:
	draw_rect(Rect2(1,1,size.x-2,size.y-2),Color("040912ec"))
	draw_rect(Rect2(3,3,size.x-6,size.y-6),Color("0d1a2aed"))
	draw_rect(Rect2(4,4,size.x-8,35),Color("182b41"))
	for y in [2,HEIGHT-4]:
		draw_rect(Rect2(9,y,size.x-18,1),Color("896140"))
		draw_rect(Rect2(34,y,size.x-68,1),Color("c39457"))
	for i in range(1,5):
		if i == 2 and _ruler.visible:
			continue
		var x := COLUMN*i+1
		draw_rect(Rect2(x,11,1,HEIGHT-22),Color("485363"))
		Meter.stone(self,Vector2(x,39),4,GOLD)
	for x in [7,WIDTH-8]:
		for y in [7,HEIGHT-8]:
			Meter.stone(self,Vector2(x,y),6,JADE)


func _head(column: int, emblem: String, title: String, tone := GOLD) -> void:
	_art[column].texture = Enamel.get_icon(emblem)
	_names[column].text = title
	_names[column].tooltip_text = title
	_names[column].add_theme_color_override("font_color",tone)


func _pair(i: int, key: String, value: String, tone := WHITE, exact := "") -> void:
	var info := _keys[i]
	var reading := _values[i]
	info.text = tr(key)
	reading.text = value
	var width := ceilf(reading.get_theme_font("font").get_string_size(
			value,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)
	var right := clampf(width+4.0,76,178 if i<3 and page==1 else 153)
	info.size.x = COLUMN-44-right
	reading.size.x = right
	reading.position.x = info.position.x+COLUMN-36-right
	reading.add_theme_color_override("font_color",tone)
	reading.tooltip_text = exact if not exact.is_empty() else value
	info.tooltip_text = info.text


func _term(i: int, caption: String, value: String, ink: Color) -> void:
	var info := _keys[i]
	var reading := _terms[i]
	info.text = tr(caption)
	info.tooltip_text = info.text
	info.size.x = maxf(info.get_theme_font("font").get_string_size(info.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x,74.)
	reading.position = info.position+Vector2(info.size.x+6,0)
	reading.size = Vector2(COLUMN-42-info.size.x,26)
	reading.display(value,ink,19)


func _count(i: int,key: String,value: Variant,tone:=WHITE) -> void:
	var exact := str(int(value)) if value!=null else "—"
	var short := Readings.compact(exact,12)
	if short.length()>10:
		var font := _keys[i].get_theme_font("font")
		var width := font.get_string_size(tr(key),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		if font.get_string_size(short,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>minf(148,COLUMN-width-49):
			short = Readings.compact(exact)
	_pair(i,key,short,tone,exact)


func snapshot() -> Dictionary:
	return _current


func _pages() -> int:
	return 3 if _current.get("growth_snapshot_details",false) else 2


func flip(direction := 1) -> void:
	page = posmod(page+direction,_pages())
	present(_current)


func handle_key(code: Key) -> bool:
	if code in [KEY_PAGEUP,KEY_PAGEDOWN]:
		flip(-1 if code==KEY_PAGEUP else 1)
		return true
	if page != 2:
		return false
	match code:
		KEY_HOME: _ruler.value = 0
		KEY_END: _ruler.value = _ruler.max_value
		KEY_MINUS,KEY_KP_SUBTRACT: _ruler.value -= 1
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD: _ruler.value += 1
		_: return false
	return true


func present(snapshot: Dictionary) -> void:
	_current = snapshot
	if not is_visible_in_tree():
		return
	var pages := _pages()
	if page >= pages:
		page = 0
	var formula := page==0 and snapshot.has("spire_clock")
	for i in _terms.size():
		_terms[i].visible = formula
		_values[i].visible = not formula
	var end := page == pages-1
	_switch.tooltip_text = tr("Live totals · PgDn") if end else tr("Flight details · PgDn" if page==0 else "Chain Insight · PgDn")
	_switch.accessibility_name = _switch.tooltip_text
	_switch.text = "%s\n%d/%d"%["←" if end else "→",page+1,pages]
	if _ruler.visible != (page==2):
		_ruler.visible = page==2
		for i in [4,5,7,8]:
			_keys[i].visible = page!=2
			_values[i].visible = page!=2
		queue_redraw()
	if page==2:
		_lineage()
		return
	var run: Dictionary = snapshot.get("arrow_run",{})
	if page==1:
		_details(snapshot,run)
		return
	var has_boss := bool(snapshot.get("has_boss",false))
	var time_trial := snapshot.has("spire_clock")
	var target := bool(snapshot.get("has_target",false))
	var enemy := String(snapshot.get("guardian","Threshold Colossus") if has_boss else snapshot.get("attack_target_label",""))
	_head(0,"training",tr(enemy) if not enemy.is_empty() else tr("No Target"))
	if time_trial:
		_term(0,"Best hit",str(snapshot.get("damage","—")),JADE)
		_term(1,"Goal",str(snapshot.get("boss_maximum","—")),WHITE)
		_pair(2,"Time left",str(snapshot.spire_clock))
	elif snapshot.has("proof_clock"):
		_pair(0,"Trial marks","%d / 4"%Marks.count_marks(snapshot.proof_marks),JADE)
		_pair(1,"Time left",str(snapshot.proof_clock))
		_pair(2,"Boss Damage",str(snapshot.damage))
	else:
		var hp := Phrases.plain_number(float(snapshot.get("attack_target_health",0)))
		var maximum := Phrases.plain_number(float(snapshot.get("attack_target_maximum_health",0)))
		_pair(0,"Health",hp+" / "+maximum if target else "—")
		var near := bool(snapshot.get("attack_target_in_range",false))
		_pair(1,"Bow",tr("In Range" if near else "Out of Range") if target else "—",JADE if near else GOLD)
		if has_boss:
			_pair(2,"Boss Damage",str(snapshot.get("damage","—")))
		else:
			_count(2,"Enemies left",snapshot.get("living_targets"))
	var seconds := maxi(0,int(snapshot.get("elapsed_seconds",0)))
	_head(1,"report",tr(str(snapshot.get("selected_mode","Manual")))+"   ·   %d:%02d"%[seconds/60,seconds%60])
	if snapshot.has("weave"):
		_count(3,"Total returns",snapshot.weave.loops,JADE)
		_count(4,"Breaks",snapshot.weave.breaks,GOLD if snapshot.weave.breaks else WHITE)
	else:
		_count(3,"Defeated",snapshot.get("defeated"))
		_count(4,"Casts",snapshot.get("casts"))
	_count(5,"Arrows fired",run.get("shots"))
	_head(2,"star",tr("Arrows landed"),JADE)
	_count(6,"Arrow hits",run.get("hits"))
	_count(7,"Largest group",run.get("peak"),JADE)
	_pair(8,"Peak generation",tr("G%d")%int(run.get("generation",0)) if run.get("hits",0)>0 else "—")
	_head(3,"inspect",tr("Build forecast"))
	_pair(9,"Arrows per hit (R)","%.2f"%snapshot.reproduction if snapshot.has("reproduction") else "—",GOLD)
	_pair(10,"Chain Chance","%.1f%%"%(100.0*float(snapshot.p)) if snapshot.has("p") else "—")
	_pair(11,"Last generation",tr("G%d")%int(snapshot.g) if snapshot.has("g") else "—")


func _status(value: String) -> String:
	var brief: Array[String] = []
	for id in value.split(","):
		var phrase: String = {
			"periodic_barrier:active":"Barrier up",
			"periodic_barrier:open":"Barrier down",
			"summon_reinforcements:ready":"Will summon",
			"summon_reinforcements:used":"Summoned",
			"moving_fireline":"Fireline",
			"ground-zone":"Zone",
			"exposed_ground_zone":"Zone",
		}.get(id,Phrases.encounter_status_text(id))
		brief.append(tr(phrase))
	return " · ".join(brief)


func _details(snapshot: Dictionary, run: Dictionary) -> void:
	if snapshot.has("weave"):
		_chain(snapshot.weave)
	elif snapshot.has("proof_marks"):
		_guardian(snapshot)
	else:
		_head(0,"contract",tr(String(snapshot.get("room_display_name","Training"))))
		var goal := tr(String(snapshot.get("objective_label","Clear All Targets")))
		if snapshot.has("speed_goal"):
			var left := float(snapshot.speed_goal)
			goal = tr("Clear in %d s")%ceili(left) if left>=0 else tr("Finish the fight")
		_pair(0,"Optional" if snapshot.get("speed_goal",-1.0)>=0 else "Goal",goal)
		var status := String(snapshot.get("hazard_status","None"))
		_pair(1,"Hazard",_status(status),WHITE,tr(Phrases.encounter_status_text(status)))
		if snapshot.get("has_boss",false):
			_pair(2,"Colossus",tr("Phase 2" if snapshot.get("awakened",false) else "Phase 1"),GOLD)
		else:
			status = String(snapshot.get("elite_status","None"))
			_pair(2,"Elite",_status(status),WHITE,tr(Phrases.encounter_status_text(status)))
	_head(1,"loadout",tr("Bow"))
	_pair(3,"Range","%.0f"%float(snapshot.get("distance",0.0)))
	_pair(4,"Arrow Speed","%.0f"%float(snapshot.get("arrow_speed",0.0)))
	_count(5,"Groups in flight",snapshot.get("in_flight"))
	_head(2,"light",tr("How chains end"),JADE)
	_count(6,"No follow-up",run.get("failed"))
	_count(7,"Target lost",run.get("lost"))
	_pair(8,"Expired / blocked","%d / %d"%[run.get("expired",0),run.get("blocked",0)])
	_head(3,"talents",tr("Flight model"))
	var life := float(snapshot.get("lifetime",0.0))
	var period := float(snapshot.get("growth_generation_time",0.0))
	_pair(9,"Chain Duration","%.2f s"%life)
	_pair(10,"Per generation","%.3f s"%period)
	_pair(11,"Time unused","%.3f s"%maxf(0.0,life-int(snapshot.get("g",0))*period))


func _chain(chain: Dictionary) -> void:
	_head(0,"contract",tr(chain.get("seal","Seal charge")),VIOLET)
	if chain.beats>=0:
		_pair(0,"Beats","%d / 3"%chain.beats,JADE if chain.beats==3 else WHITE)
	else:
		_pair(0,"Crown",tr("Equipped" if chain.get("crown",false) else "Open circuit"))
	_pair(1,"Path",tr(chain.get("path","Straight path")))
	_pair(2,"Return window","%.1f s"%(float(chain.remaining)/30.) if chain.remaining>0 else "—")


func _guardian(snapshot: Dictionary) -> void:
	_head(0,"contract",tr("Trial marks"),JADE)
	var active := int(snapshot.get("proof_interval",0))
	for i in 3:
		var earned := (int(snapshot.proof_marks)&(1<<(i+1)))!=0
		var state := "Earned"
		if not earned:
			state = "Missed" if active==0 or active>i+1 else "Pending"
			if active==i+1:
				state = "Missed" if snapshot.get("proof_missed",false) else "In progress"
		_pair(i,"%d–%d s"%[8*i,8*(i+1)],tr(state),JADE if earned else GOLD if state=="Missed" else WHITE)


# The range is the analytical model. Actual groups above it can still occur
# when a foe stands close to the Ranger or a keystone adds a generation.
func _lineage() -> void:
	_head(0,"talents",tr("Chain Insight"),JADE)
	_pair(0,"Chain Duration","%.3f s"%float(_current.lifetime))
	_pair(1,"Per generation","%.3f s"%float(_current.growth_generation_time))
	_pair(2,"Last generation",tr("G%d")%int(_current.g))
	_head(1,"training",tr("Flight model"))
	_head(2,"light",tr("− / +   Step through"))
	_head(3,"loadout",tr("Chain Duration"))
	_ruler.max_value = int(_current.g)
	_ruler.editable = _ruler.max_value>0
	_ruler.tooltip_text = tr("Drag or use − / + to change generation")
	_reading_at(_ruler.value)


func _reading_at(at: float) -> void:
	var span := float(_current.growth_generation_time)
	var elapsed := at*span
	var left := maxf(0.0,float(_current.lifetime)-elapsed)
	var later := maxi(0,int(_current.g)-int(at))
	_pair(3,"Generation","%d / %d"%[int(at),int(_current.g)],GOLD)
	_pair(6,"Time elapsed","%.3f s"%elapsed)
	_pair(9,"Remaining","%.3f s"%left,JADE)
	_count(10,"Generations left",later)
	_pair(11,"Time unused","%.3f s"%maxf(0.0,left-later*span))
