extends Control
## Scrolling field. Draw coordinates are in the fixed 1280 × 720 combat stage.
const Art := preload("res://src/presentation/side_art.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const FLOOR_Y := 515
const AMBER := Color("ffd58c")
const RED := Color("ff7056")
const MINT := Color("70fbd4")
var battle
var camera_left := 0.0
var death_time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = Art.light(battle.room.layout_id)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _process(delta: float) -> void:
	if battle.outcome == "defeat" and death_time < 0.65:
		death_time += delta
		queue_redraw()

func follow() -> void:
	var center := 640.0
	if battle.boss_room and not battle.foes.is_empty():
		center -= clampf((battle.foes[0].x-battle.x)*0.52,-115,115)
	camera_left = clampf(roundf(battle.x*2-center),0,battle.LENGTH*2-1280)
	queue_redraw()

func screen_x(value: float) -> float:
	return roundf(value*2)-camera_left

func _draw() -> void:
	if battle == null:
		return
	var time := float(battle.tick)/30
	Art.backdrop(self,battle.room.layout_id,camera_left,time)
	for a in battle.attacks:
		var pct: float = 1.0 - float(a.due-battle.tick)/(a.due-a.start)
		var w: float = a.radius*4
		var left := screen_x(a.x)-w*0.5
		var r := Rect2(left,FLOOR_Y-6,w,19)
		draw_rect(r,Color("420d20cb"))
		draw_rect(Rect2(left,FLOOR_Y-6,w*pct,19),Color("e43a35cb"))
		for j in range(0,int(w)-10,16):
			draw_line(Vector2(left+j,FLOOR_Y+12),Vector2(left+j+10,FLOOR_Y-5),Color("ffac698e"),3)
		draw_rect(r,Color("ffbb80") if pct>0.72 else RED,false,2)
		for edge in [left,left+w]:
			draw_line(Vector2(edge,FLOOR_Y-17),Vector2(edge,FLOOR_Y+12),RED,3)
	for fx in battle.effects:
		if fx.kind == "death":
			_fallen(fx)
	var current: Dictionary = battle.target()
	for foe in battle.foes:
		_enemy(foe,current.get("id",0)==foe.id,time)
	var feet := Vector2(screen_x(battle.x),FLOOR_Y)
	var close: bool = battle.foes.any(func(foe): return absf(foe.x-battle.x) < 56.0)
	var pose := "run" if battle.moving else ("guard" if close else "idle")
	var clock := time
	if battle.outcome=="defeat":
		pose = "dead"
		clock = death_time
	elif battle.mobility!="":
		pose = "dodge"
		clock = 0.0 if battle.motion_left >= 3 else 0.08
		# The trailing pose stays on the lane and never participates in targeting.
		for i in [2,1]:
			var tail := feet-Vector2(battle.facing*i*21,0)
			Actors.draw(self,"ranger",tail,114,battle.facing,pose,clock,0.05,0.28/i)
	elif battle.draw_id!=0 or battle.tick-battle.last_shot_tick < 5:
		pose = "quick" if close else "shoot"
		var impact: int = battle.release_tick if battle.draw_id!=0 else battle.last_shot_tick
		clock = float(battle.tick-impact)/30.0
	elif battle.tick-battle.last_damage < 5:
		pose = "hurt"
	Ground.draw_contact(self,feet-Vector2(0,4),Vector2(82,14),0.58)
	Actors.draw(self,"ranger",feet,114,battle.facing,pose,clock,0.65 if battle.tick-battle.last_damage<3 else 0)
	for drop in battle.drops:
		Gear.draw_drop(self,drop,Vector2(screen_x(drop.position.x),FLOOR_Y),battle.tick)
	for arrow in battle.arrows:
		if arrow.start <= battle.tick:
			var target: Dictionary = battle.by_id(arrow.target)
			var elevation := 63.0
			if target.get("boss",false):
				elevation += 110.0*smoothstep(0.0,6.0,float(battle.tick-arrow.start))
			shaft(Vector2(screen_x(arrow.x),FLOOR_Y-roundf(elevation)),arrow.dir,arrow.count>1)
	for fx in battle.effects:
		if fx.kind != "death":
			_effect(fx)

func _fallen(fx: Dictionary) -> void:
	var age: int = battle.tick-fx.start
	var opacity := 1.0-smoothstep(0.55,1.0,float(age)/fx.life)
	var feet := Vector2(screen_x(fx.x),FLOOR_Y)
	var height := 285.0 if fx.boss else (139.0 if fx.elite else 101.0)
	Ground.draw_contact(self,feet-Vector2(0,3),Vector2(height,height*0.1),0.5*opacity)
	Actors.draw(self,fx.actor,feet,height,fx.facing,"dead",age/30.0,0.0,opacity)

func _enemy(foe: Dictionary, selected: bool, time: float) -> void:
	var feet := Vector2(screen_x(foe.x),FLOOR_Y)
	var h := 285.0 if foe.boss else (139.0 if foe.elite else 101.0)
	var margin := 272 if foe.boss else 140
	if feet.x < -margin or feet.x > 1280 + margin:
		_pointer(Vector2(clampf(feet.x,24,1256),440),RED)
		return
	var charging: bool = foe.charge_end > battle.tick
	var attacking: bool = foe.until>0 and battle.tick < maxi(foe.until,foe.charge_end)+8
	var pose := "walk" if foe.moving else "idle"
	var clock := time
	if charging:
		pose = "charge"
		clock = float(battle.tick-foe.until)/30.0
	elif attacking:
		pose = foe.action if foe.boss else "strike"
		clock = float(battle.tick-maxi(foe.until,foe.charge_end))/30.0
	elif not foe.boss and foe.flash > battle.tick:
		pose = "hurt"
	var kind: String = "threshold_colossus_awakened" if foe.phase==2 else foe.kind
	Ground.draw_contact(self,feet-Vector2(0,4),Vector2(h*0.83,h*0.14),0.58)
	Actors.draw(self,kind,feet,h,foe.dir,pose,clock,0.14 if foe.boss and foe.flash>battle.tick else (0.48 if foe.flash>battle.tick else 0))
	# Reserve the full rearing height throughout the charge so the bar stays put.
	var top := h*1.25 if foe.kind=="charging_raider" else h
	var bar := feet-Vector2(0,roundf(top)+20)
	if not foe.boss:
		var width := 110 if foe.elite else 80
		draw_rect(Rect2(bar.x-width*0.5-2,bar.y-2,width+4,11),Color("111421"))
		draw_rect(Rect2(bar.x-width*0.5,bar.y,width*foe.hp/foe.max,7),AMBER if foe.elite else RED)
	if selected and not foe.boss:
		_pointer(bar-Vector2(0,14),MINT if battle.marked==foe.id else AMBER)
	if battle.shielded(foe):
		draw_arc(feet-Vector2(0,h/2),h*0.58,0,TAU,36,Color("72cbff"),4)
	if foe.until > battle.tick and not foe.boss:
		_text("!",bar+Vector2(0.0 if not selected else 23.0,-14),RED)

func _pointer(center: Vector2, color: Color) -> void:
	for width in [8,4]:
		draw_polyline(PackedVector2Array([center+Vector2(-9,-6),center+Vector2(0,1),center+Vector2(9,-6)]),Color("151527") if width==8 else color,width)

func _text(value: String, p: Vector2, color: Color) -> void:
	var font := Shell.data_font()
	var start := p.round()-Vector2(90,0)
	draw_string_outline(font,start,value,HORIZONTAL_ALIGNMENT_CENTER,180,23,6,Color("181525"))
	draw_string(font,start,value,HORIZONTAL_ALIGNMENT_CENTER,180,23,color)

func _effect(fx: Dictionary) -> void:
	var t: float = float(battle.tick-fx.start)/fx.life
	var p := Vector2(screen_x(fx.x),FLOOR_Y)
	if battle.boss_room and fx.kind in ["hit","critical","phase"]:
		p.y -= 151
	if fx.kind=="strike":
		draw_rect(Rect2(p.x-2*fx.radius,p.y-55*t,4*fx.radius,54*t+6),Color(RED,0.65*(1-t)))
		for i in 7:
			var base := p + Vector2((i-3)*fx.radius*0.58,4)
			draw_line(base,base+Vector2(9,-105*t),Color(AMBER,1-t),5)
		return
	var tint := RED if fx.kind=="hurt" else (AMBER if fx.kind=="critical" else Color.WHITE)
	var label: String = fx.label
	if fx.kind == "phase":
		_text(Locale.text("Phase 2"),Vector2(clampf(p.x,95,1185),123),Color(AMBER,1.0-t*t))
		return
	if fx.kind == "block":
		label = Locale.text("Blocked")
	if label!="":
		_text(label,Vector2(clampf(p.x,58,1222),p.y-(170 if battle.boss_room else 207)-42*t),Color(tint,1.0-t*t))
	for i in 8:
		var ray := Vector2.from_angle(i*TAU/8+fx.start)
		var center: Vector2 = p-Vector2(0,63)+ray*(t*58)
		draw_line(center,center+ray*(14-10*t),Color(tint,1.0-t),3)

func shaft(tip: Vector2, dir: int, split: bool) -> void:
	# Keep the shaft behind the simulated tip. One set of fletching per flight.
	var back := Vector2(-dir,0)
	var tail := tip+back*42
	var edge := MINT if split else AMBER
	draw_line(tail,tip+back*4,Color("241729"),4)
	draw_line(tail,tip+back*4,AMBER,2)
	for side in [-1,1]:
		var offset := Vector2(0,side*3)
		draw_line(tail+back*3+offset,tail-back*7+offset,edge,2)
		draw_line(tip+back*7+offset,tip+back*3,edge,2)
	draw_line(tip+back*6,tip,Color("fffcdb"),2)
	if split:
		draw_line(tail+back*24,tail+back*4,Color(MINT,0.52),2)
