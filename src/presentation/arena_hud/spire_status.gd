extends Control
## Side-view Spire only. The meter uses the live seal's cost. Pattern
## seals also require three beats, while a split can still have half due.
const Meter := preload("res://src/presentation/arena_hud/engraved_meter.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Parts := preload("res://src/presentation/art/spire_parts.gd")
const Notation := preload("res://src/presentation/spire/notation.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const JADE := Color("87ffdb")
const DAWN := Color("ffda8b")
const INK := Color("070d21")
const VIOLET := Color("ddb2ff")
const PALE := Color("fff0d4")
const RED := Color("ff977e")
var _threshold: Label
var _cue: Label
var _peak: Notation
var _target: Notation
var _returning: Label
var _hold := -1.
var _beats := -1
var _ward := -1
var _settled := false
var _age := 0


func _init() -> void:
	name = "SpireStatus"
	size = Vector2(1280,720)
	mouse_filter = MOUSE_FILTER_IGNORE
	_threshold = _readout("Graham",Rect2(208,28,864,57),HORIZONTAL_ALIGNMENT_CENTER,34)
	_threshold.add_theme_font_override("font",Shell.ui_font())
	_threshold.hide()
	_cue = _readout("CastStep",Rect2(100,58,262,31),HORIZONTAL_ALIGNMENT_LEFT,19)
	_peak = _formula("RunningPeak",Rect2(350,57,274,33),HORIZONTAL_ALIGNMENT_RIGHT)
	_target = _formula("GuardianGoal",Rect2(656,57,300,33),HORIZONTAL_ALIGNMENT_LEFT)
	_returning = _readout("ReturnWindow",Rect2(956,56,292,33),HORIZONTAL_ALIGNMENT_RIGHT,19)
	hide()


func _formula(id: String, rect: Rect2, alignment: HorizontalAlignment) -> Notation:
	var formula := Notation.new()
	formula.name = id
	formula.position = rect.position
	formula.size = rect.size
	formula.align = alignment
	formula.outline = 5
	add_child(formula)
	return formula


func _readout(id: String, rect: Rect2, alignment: HorizontalAlignment, pts: int) -> Label:
	var label := Label.new()
	label.name = id
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_override("font",Shell.data_font())
	label.add_theme_font_size_override("font_size",pts)
	label.add_theme_color_override("font_outline_color",INK)
	label.add_theme_constant_override("outline_size",5)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _word(label: Label, value: String, tint: Color) -> void:
	if label.text!=value:
		label.text = value
	if label.get_theme_color("font_color")!=tint:
		label.add_theme_color_override("font_color",tint)


func present(snapshot: Dictionary) -> void:
	visible = snapshot.has("weave")
	if not visible:
		return
	var data: Dictionary = snapshot.weave
	_beats = data.beats
	_ward = data.get("ward",-1)
	_hold = float(data.remaining)/maxi(1,data.window) if data.retained or snapshot.sealed else -1.
	var paid := bool(snapshot.battle_over)
	if paid!=_settled:
		_settled = paid
		_cue.visible = not paid
		_returning.visible = not paid
		_peak.align = HORIZONTAL_ALIGNMENT_CENTER if paid else HORIZONTAL_ALIGNMENT_RIGHT
		_peak.position = Vector2(280,76 if snapshot.has("summit_time") else 89) if paid else Vector2(350,57)
		_peak.size = Vector2(720,64) if paid else Vector2(274,33)
		_target.align = HORIZONTAL_ALIGNMENT_CENTER if paid else HORIZONTAL_ALIGNMENT_LEFT
		_target.position = Vector2(310,148) if paid else Vector2(656,57)
		_target.size.x = 660 if paid else 300
	_age = maxi(0,snapshot.get("end_age",0))
	var summit := paid and snapshot.has("summit_time")
	_threshold.visible = summit
	if summit:
		_threshold.modulate.a = smoothstep(17,26,_age)
		var exact: bool = snapshot.damage==snapshot.boss_maximum
		_word(_threshold,tr("Graham’s number" if exact else "Beyond Graham’s number"),DAWN)
	var goal := tr("Goal  %s")
	if paid:
		goal += "   ·   "+tr("Returns  %d")%data.loops+"   ·   "+tr("Breaks  %d")%data.breaks
	if summit:
		var caption := "%s   ·   "+tr("Returns  %d")%data.loops+"   ·   "+tr("Breaks  %d")%data.breaks
		_peak.display(snapshot.damage,JADE,51)
		_target.display(tr("%.2f s")%snapshot.summit_time,PALE,23,caption)
	else:
		_peak.display(snapshot.damage,JADE if snapshot.damage!="0" else PALE,43 if paid else 22,tr("Peak  %s"))
		_target.display(snapshot.boss_maximum,DAWN,22,goal)
	if not paid:
		_step(snapshot,data)
	queue_redraw()


func _step(snapshot: Dictionary, data: Dictionary) -> void:
	var auto: bool = snapshot.selected_mode=="Auto"
	var cue := tr("Charge  %d/%d")%[data.charge,data.cost]
	if data.charge>=data.cost and data.beats>=0 and data.beats<3:
		cue = tr("Beats  %d/3")%data.beats
	var tint := DAWN
	var needs_key := false
	var winding := false
	var outside: bool = not snapshot.get("mark_target_in_range" if snapshot.can_seal else "attack_target_in_range",true)
	var approach: bool = outside and not auto and snapshot.get("target_direction",0)!=0
	if snapshot.sealed:
		cue = tr("Sealed  %.1f s")%(data.remaining/30.0)
		tint = VIOLET
		winding = snapshot.get("dash_active",false) or float(snapshot.get("dash_cooldown_seconds",0.))>0
		needs_key = not auto and not winding
	elif data.split:
		cue = tr("Second hit pending")
		tint = VIOLET
	elif approach and not data.silenced:
		winding = true
		cue = tr("A  ←  Close the gap" if snapshot.target_direction<0 else "Close the gap  →  D")
		tint = DAWN
	elif snapshot.can_seal:
		winding = true
		if not snapshot.mark_target_in_range:
			cue = tr("Move into range")
		elif snapshot.hunter_mark_cooldown_seconds>0:
			cue = tr("Seal  %.1f s")%snapshot.hunter_mark_cooldown_seconds
		else:
			cue = tr("Release") if snapshot.direct_release else tr("Seal ready")
			tint = JADE
			needs_key = not auto
			winding = false
	elif data.silenced:
		cue = tr("Silenced")
		tint = RED
	if not auto and not winding and not data.split and not data.silenced:
		var key := ("E" if snapshot.sealed else "Q") if needs_key else tr("Space")
		cue = key+"   "+cue
	_word(_cue,cue,tint)
	var chain := int(data.get("streak",data.loops))
	var words := tr("Returns  %d")%chain if chain>0 or data.retained else ""
	tint = JADE
	if data.breaks>0 and data.get("crown",false):
		words = tr("Chain  %d   ·   Breaks  %d")%[chain,data.breaks]
		tint = JADE if chain>0 else PALE
	if data.notice=="" and _ward>95:
		words = tr("Ward held")
	elif data.notice!="":
		words = tr(data.notice)
		tint = JADE if data.notice=="Ward held" else RED
	_word(_returning,words,tint)


func _draw() -> void:
	if _settled:
		if _threshold.visible:
			Gleam.draw(self,Gleam.LAMP,Vector2(640,74),968,198,Color(INK,.94*_threshold.modulate.a))
		var crest := Vector2(640,109 if _threshold.visible else 124)
		Gleam.draw(self,Gleam.LAMP,crest,1000,247,Color(INK,.94))
		for side in [-1,1]:
			var at := crest+Vector2(side*maxf(219.,_peak.width_needed()*.5+40.),0)
			var width := 75*smoothstep(0,9,_age)
			Gleam.draw(self,Gleam.FLASH,at,88+width,6,Color(DAWN,.91))
			Meter.stone(self,at,9,DAWN)
			Gleam.star(self,at,31*(1.-smoothstep(3,21,_age)),PALE)
		return
	Meter.stone(self,Vector2(640,74),6,DAWN)
	if _ward>=0:
		var center := Vector2(227,27)
		var ready := _ward<=0
		var hue := Color.WHITE if ready else Color("858ba6")
		var ward := Parts.emblem("guard")
		draw_texture_rect(ward,Rect2(center-Vector2(15,15),Vector2(30,30)),false,hue)
		if not ready:
			draw_arc(center,15,-PI/2,TAU*(1.-_ward/120.)-PI/2,40,JADE,2)
	if _beats>=0:
		for i in 3:
			Meter.stone(self,Vector2(284+19*i,74),7,JADE if i<_beats else Color("415574"))
	if _hold>=0 and _returning.text!="":
		draw_rect(Rect2(1083,87,165,5),INK)
		draw_rect(Rect2(1084,88,roundf(163*_hold),3),VIOLET if _hold>.24 else RED)
