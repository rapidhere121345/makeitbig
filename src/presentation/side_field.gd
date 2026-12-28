extends Control
## Scrolling field. Draw coordinates are in the fixed 1280 × 720 combat stage.
const Guardian := preload("res://src/presentation/spire_guardian.gd")
const Pixels := preload("res://src/presentation/hud_pixel_art.gd")
const Surface := preload("res://src/presentation/road_surface.gd")
const Art := preload("res://src/presentation/side_art.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
const Locale := preload("res://src/localization/game_locale.gd")
const Fx := preload("res://src/presentation/side_combat_fx.gd")
const Rules := preload("res://src/content/ranger_skill_rules.gd")
const FLOOR_Y := 515
const AMBER := Color("ffd58c")
const RED := Color("ff7056")
const MINT := Color("70fbd4")
var battle
var camera_left := 0.0
var death_time := 0.0
var _walk_distance := 0.0
var _last_x := INF
var _step_x := 0.0
var _step_tick := -1
var _hero_x := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = Art.light(battle.room.layout_id)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _process(delta: float) -> void:
	if battle.outcome == "defeat" and death_time < 0.65:
		death_time += delta
		queue_redraw()

func follow(fraction := 1.0) -> void:
	if battle.moving and battle.mobility.is_empty() and is_finite(_last_x):
		_walk_distance += minf(24, absf(battle.x - _last_x)*2.0)
	if battle.tick != _step_tick:
		_step_x = _last_x if is_finite(_last_x) else battle.x
		_step_tick = battle.tick
	_last_x = battle.x
	_hero_x = battle.x
	var center := 640.0
	if battle.boss_room and not battle.foes.is_empty():
		center -= clampf((battle.foes[0].x-battle.x)*0.52,-115,115)
	var road = battle.expedition
	if road != null:
		# Smooth only safe crossings. The instant a pack spawns the hero
		# and all warnings use the exact current simulation coordinates.
		if road.traveling and absf(_step_x-battle.x) < 12.0:
			_hero_x = lerpf(_step_x,battle.x,clampf(fraction,0,1))
		var a: Array = Art.SKY_LIGHT[road.layout]
		var b: Array = Art.SKY_LIGHT[road.destination]
		material.set_shader_parameter("sky", Color(a[0]).lerp(Color(b[0]), road.blend))
		material.set_shader_parameter("key", Color(a[1]).lerp(Color(b[1]), road.blend))
		camera_left = maxf(roundf(_hero_x*2-center), 0)
	else:
		camera_left = clampf(roundf(battle.x*2-center),0,battle.LENGTH*2-1280)
	queue_redraw()

func screen_x(value: float) -> float:
	return roundf(value*2)-camera_left

func target_at(point: Vector2) -> int:
	var nearest := INF
	var selected := 0
	for foe in battle.foes:
		if foe.hp <= 0:
			continue
		var height := _height(foe)
		var center := Vector2(screen_x(foe.x), FLOOR_Y - height * 0.5)
		var extent := Vector2(height * 0.45, height * 0.5)
		var visible_body := Rect2(center - extent, extent * 2).intersection(Rect2(0, 0, 1280, 720))
		if visible_body.has_area() and visible_body.grow(0.5).has_point(point):
			var distance := point.distance_squared_to(visible_body.get_center())
			if distance < nearest:
				nearest = distance
				selected = foe.id
	return selected


func _height(foe: Dictionary) -> float:
	return 285.0 if foe.boss else (139.0 if foe.elite else 101.0)


func _draw() -> void:
	if battle == null:
		return
	var time := float(battle.tick)/30
	var road = battle.expedition
	if road != null:
		Art.expedition_backdrop(self, road.layout, road.destination, road.blend, camera_left, time)
		Surface.draw(self, road.layout, camera_left, 1.0-road.blend if road.layout != road.destination else 1.0)
		if road.layout != road.destination:
			Surface.draw(self,road.destination,camera_left,road.blend)
		if is_finite(road.shrine_x):
			_wayside(screen_x(road.shrine_x), road.treasure, time)
		if road.traveling:
			_trail(time)
	else:
		Art.backdrop(self,battle.room.layout_id,camera_left,time)
		Surface.draw(self,battle.room.layout_id,camera_left,1.0)
	for a in battle.attacks:
		if a.start > battle.tick:
			continue
		var pct: float = 1.0 - float(a.due-battle.tick)/(a.due-a.start)
		var w: float = a.radius*4
		var left := screen_x(a.x)-w*0.5
		if a.kind in ["ironfall", "prism"]:
			_hunt_warning(a.kind, roundf(screen_x(a.x)), w, pct)
		var hunt: bool = a.kind in ["ironfall", "prism"]
		var r := Rect2(left, FLOOR_Y + 16 if hunt else FLOOR_Y - 6, w, 16 if hunt else 19)
		draw_rect(r.grow(2), Color("100d1cec"))
		draw_rect(r,Color("420d20cb"))
		var accent := MINT if a.kind == "prism" else AMBER if hunt else RED
		if a.kind in ["blight","silence"]:
			accent = Color("a4ff7f") if a.kind == "blight" else Color("e2aaff")
			for i in 11:
				var point := Vector2(left + w * (i + 0.5) / 11, FLOOR_Y - 68 * fmod(pct + i * 0.38,1.0))
				draw_rect(Rect2(point.round(),Vector2(4,8)), Color(accent,0.8))
		draw_rect(Rect2(r.position,Vector2(w*pct,r.size.y)), Color("3961ab") if a.kind == "prism" else Color("e43a35cb"))
		for j in range(0,int(w)-10,16):
			draw_line(Vector2(left+j,r.end.y-1),Vector2(left+j+10,r.position.y+1),Color(accent,0.8),3)
		draw_rect(r, Color("fff1c0") if pct > 0.72 else accent, false, 2)
		for edge in [left,left+w]:
			draw_line(Vector2(edge,r.position.y-10),Vector2(edge,r.end.y),accent,3)
	for fx in battle.effects:
		if fx.kind == "death":
			_fallen(fx)
	var current: Dictionary = battle.target()
	for foe in battle.foes:
		_enemy(foe,current.get("id",0)==foe.id,time)
	var feet := Vector2(screen_x(_hero_x),FLOOR_Y)
	var close: bool = battle.foes.any(func(foe): return absf(foe.x-battle.x) < 56.0)
	var pose := "run" if battle.moving else ("guard" if close else "idle")
	var stride := _walk_distance / 92.0
	var clock := stride/3.0 if battle.moving else time
	if battle.outcome=="defeat":
		pose = "dead"
		clock = death_time
	elif battle.mobility!="":
		pose = "dodge"
		clock = 0.0 if battle.motion_left >= 3 else 0.08
		# E Dash: long amber, unprotected streak. Shift Dodge: short teal shell.
		var dashing: bool = battle.mobility == "dash"
		if dashing:
			pose = "run"
			clock = 0.25
		var total := float(Rules.DASH_DURATION_TICKS if dashing else Rules.DODGE_DURATION_TICKS)
		var progress := clampf(1.0-float(battle.motion_left)/maxf(total,float(battle.motion_left)),0.0,1.0)
		if dashing:
			Fx.dash(self,feet,battle.facing,progress)
		# The trailing pose stays on the lane and never participates in targeting.
		for i in ([3,2,1] if dashing else [1]):
			var tail := feet-Vector2(battle.facing*i*(30 if dashing else 16),0)
			Actors.draw(self,"ranger",tail,114,battle.facing,pose,clock,0.05,0.24/i)
	elif battle.draw_id!=0 or battle.tick-battle.last_shot_tick < 5:
		pose = "quick" if close else "shoot"
		var impact: int = battle.release_tick if battle.draw_id!=0 else battle.last_shot_tick
		clock = float(battle.tick-impact)/30.0
	elif battle.tick-battle.last_damage < 5:
		pose = "hurt"
	Ground.draw_contact(self,feet-Vector2(0,4),Vector2(82,14),0.58)
	if battle.moving and pose in ["run","shoot","quick"]:
		Surface.footfall(self,feet,battle.facing,stride,road.layout if road != null else battle.room.layout_id)
	Actors.draw(self,"ranger",feet,114,battle.facing,pose,clock,0.65 if battle.tick-battle.last_damage<3 else 0)
	if battle.mobility == "dodge":
		var spent := clampf(1.0-float(battle.motion_left)/Rules.DODGE_DURATION_TICKS,0.0,1.0)
		Fx.dodge(self,feet,battle.facing,spent)
	var ready: Dictionary = battle.pickup_in_reach()
	for drop in battle.drops:
		var height := Gear.clearance(drop.position.x,road.shrine_x,road.treasure) if road != null else 0
		Gear.draw_drop(self,drop,Vector2(screen_x(drop.position.x),FLOOR_Y),battle.tick,
			drop.loot_entity_id == ready.get("loot_entity_id", ""),height)
	for arrow in battle.arrows:
		_flight(arrow)
	# Particles first, then every label, so numbers are never painted over.
	for fx in battle.effects:
		if fx.kind != "death":
			_effect(fx)
	# The very last edge marks are immune to particle and body occlusion.
	for warning in battle.attacks:
		if warning.start > battle.tick:
			continue
		var hunt: bool = warning.kind in ["ironfall","prism"]
		var y := FLOOR_Y + (31 if hunt else 12)
		for side in [-1,1]:
			var x: float = screen_x(warning.x) + side * float(warning.radius) * 2
			draw_line(Vector2(x,y),Vector2(x-side*9,y),Color("fff0bc"),2)
	for fx in battle.effects:
		if fx.kind != "death":
			_effect_label(fx)

# The simulation covers a full generation even for a return to the same
# target. Thread the two world positions together during its non-damaging turn.
func _flight(arrow: Dictionary) -> void:
	var target: Dictionary = battle.by_id(arrow.target)
	if target.is_empty():
		return
	var age: int = battle.tick - arrow.start
	var origin := screen_x(arrow.origin)
	var dest := screen_x(target.x)
	var dir: int = arrow.dir
	var initial: bool = arrow.generation == 0 and not arrow.get("redirect", false)
	var returning: bool = arrow.has("contact") and arrow.contact != arrow.origin and not arrow.redirect
	var end_y := _contact_height(target.boss)
	var start_y := _contact_height(arrow.get("source_boss", false))
	if returning:
		start_y = 121.0
		if age <= 1:
			var turn := maxf(1.0, float(arrow.start - arrow.turn_tick))
			var progress := clampf(1.0 + (age + 1) / turn, 0.0, 1.0)
			Fx.return_thread(self, Vector2(screen_x(arrow.contact), FLOOR_Y-end_y),
				Vector2(origin, FLOOR_Y-start_y), progress, age)
	if age < 0:
		return
	var travel := absf(screen_x(arrow.x) - origin)
	var remaining := absf(dest - screen_x(arrow.x))
	var advance := minf(1.0, travel / maxf(1.0, travel + remaining))
	if initial:
		# The released sprite holds its grip at (+52, -81). The first
		# simulation step has already elapsed when we see the projectile.
		var step: float = 2.0 * battle.stats.v / battle.RATE
		var grip := minf(55.0, absf(dest - origin))
		origin += dir * grip
		start_y = 81.0
		advance = maxf(0, travel - step) / maxf(1, travel + remaining - step)
	var span := absf(dest - origin)
	var lift := minf(30.0, span * 0.056)
	var altitude := lerpf(start_y, end_y, advance) + 4.0 * lift * advance * (1.0-advance)
	var slope := (start_y-end_y - 4.0 * lift * (1.0-2.0*advance)) / maxf(1,span)
	if initial and age == 0:
		slope = 0
	var tip := Vector2(lerpf(origin,dest,advance), FLOOR_Y-altitude).round()
	Fx.arrow(self,tip,dir,slope,arrow.crit,arrow.count,age)


func _contact_height(boss: bool) -> float:
	if not boss:
		return 63.0
	return 157.0 + roundf(sin(battle.tick/15.0)*8) if battle.spire != null else 173.0


# Read the same width, centre and warning clock as the ground stripes.
# The hanging press and split crystal remain above the actor silhouettes.
func _hunt_warning(kind: String, center: float, width: float, progress: float) -> void:
	var iron := kind == "ironfall"
	var light := Color("ffbb52") if iron else Color("8bfaff")
	var y := roundf(148.0 + progress * progress * (154 if iron else 54))
	draw_set_transform(Vector2(center, y))
	var height := FLOOR_Y - y
	draw_rect(Rect2(-width / 2, 0, width, height), Color(light, 0.035 + progress * 0.08))
	for side in [-1, 1]:
		var edge: float = side * (width / 2 - 2)
		draw_line(Vector2.ZERO, Vector2(edge, height), Color("11192f85"), 5)
		draw_line(Vector2.ZERO, Vector2(edge, height), Color(light, 0.75), 2)
	if iron:
		for side in [-1, 1]:
			for index in range(0, int(y) + 10, 14):
				var link := Rect2(side * 35 - 5, -index - 15, 10, 16)
				draw_rect(link, Color("160e20"), false, 5)
				draw_rect(link, Color("ab8563"), false, 2)
		_press()
	else:
		var facets := PackedVector2Array([Vector2(0,-32),Vector2(19,0),Vector2(0,32),Vector2(-19,0)])
		draw_polyline(PackedVector2Array([facets[0],facets[1],facets[2],facets[3],facets[0]]), Color("282353"), 8)
		draw_polygon(facets, PackedColorArray([Color.WHITE,Color("9872fc"),light,Color("32579f")]))
		draw_polyline(PackedVector2Array([facets[0],facets[1],facets[2],facets[3],facets[0]]), light, 3)
		draw_line(facets[0], facets[2], Color.WHITE, 3)
		draw_line(facets[1], facets[3], Color("c5dfff"), 2)
		draw_rect(Rect2(-5,32,10,height-32), Color("191454a0"))
		draw_rect(Rect2(-2,32,4,height-32), Color(light, 0.72 + progress * 0.25))
	draw_set_transform(Vector2.ZERO)


func _press() -> void:
	var metal := Color("251924")
	draw_rect(Rect2(-55,-18,110,40), metal)
	draw_rect(Rect2(-53,-15,106,28), Color("7b4838"))
	draw_rect(Rect2(-52,-15,104,3), AMBER)
	draw_rect(Rect2(-52,-10,104,19), Color("382838"))
	for side in [-1, 1]:
		for x in [15,23]:
			draw_rect(Rect2(x*side-2,-6,5,13), Color("da6531"))
			draw_rect(Rect2(x*side-1,-3,3,10), Color("fff7ad"))
		for x in [34,47]:
			draw_rect(Rect2(x*side-6,-21,12,39),metal)
			draw_rect(Rect2(x*side-4,-19,8,33),Color("91502b"))
			draw_rect(Rect2(x*side-4,-18,3,31),Color("e2a356"))
			for y in [-12,6]:
				draw_rect(Rect2(x*side-3,y,6,6),metal)
				draw_rect(Rect2(x*side-2,y,4,3),AMBER)
	var seal := PackedVector2Array([Vector2(0,-19),Vector2(14,-1),Vector2(0,17),Vector2(-14,-1)])
	draw_colored_polygon(seal,metal)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-14),Vector2(10,-1),Vector2(0,12),Vector2(-10,-1)]),AMBER)
	draw_rect(Rect2(-3,-7,6,11),Color("fffcd1"))
	draw_rect(Rect2(-52,16,104,3), Color("ffe891"))
	for x in range(-45,46,15):
		draw_colored_polygon(PackedVector2Array([Vector2(x-7,21),Vector2(x+7,21),Vector2(x,33)]),metal)
		draw_line(Vector2(x-5,21),Vector2(x,29),AMBER,3)


func _trail(time: float) -> void:
	for i in 3:
		var pos := Vector2(1172 + i * 20, FLOOR_Y - 36)
		var tint := Color(AMBER, 0.62 + sin(time * 4 - i) * 0.32)
		draw_texture_rect(Pixels.texture("right"), Rect2(pos, Vector2(14, 26)), false, tint)


func _wayside(at: float, cache: bool, time: float) -> void:
	var feet := Vector2(at, FLOOR_Y)
	var accent := AMBER if cache else MINT
	Ground.draw_pool(self, feet, 74, accent, 0.48)
	if cache:
		Ground.draw_contact(self, feet, Vector2(60, 10), 0.72)
		draw_texture_rect(Pixels.texture("cache"), Rect2(feet - Vector2(34, 52), Vector2(68, 56)), false)
	else:
		Art.stand(self, 4, at, FLOOR_Y, 136)
	for i in 13:
		var rise := fposmod(i * 0.37 + time * 0.55, 1.0)
		var mote := feet + Vector2(36 * sin(i * 7.2 + time), -rise * 105)
		draw_rect(Rect2(mote.round(), Vector2(3, 3)), Color(accent, 1 - rise))
	_pointer(feet - Vector2(0, (78 if cache else 151) + 4 * sin(time * 4)), accent)


func _fallen(fx: Dictionary) -> void:
	var age: int = battle.tick-fx.start
	var opacity := 1.0-smoothstep(0.55,1.0,float(age)/fx.life)
	var feet := Vector2(screen_x(fx.x),FLOOR_Y)
	var height := 285.0 if fx.boss else (139.0 if fx.elite else 101.0)
	Ground.draw_contact(self,feet-Vector2(0,3),Vector2(height,height*0.1),0.5*opacity)
	if fx.boss and battle.spire != null:
		Guardian.draw(self,battle.spire,feet,battle.tick,float(age)/fx.life)
	else:
		Actors.draw(self,fx.actor,feet,height,fx.facing,"dead",age/30.0,0.0,opacity)
	if fx.boss:
		Fx.boss_embers(self,feet,float(age)/fx.life,int(fx.start))

func _enemy(foe: Dictionary, selected: bool, time: float) -> void:
	var feet := Vector2(screen_x(foe.x),FLOOR_Y)
	var h := _height(foe)
	var margin := 272 if foe.boss else 140
	if feet.x < -margin or feet.x > 1280 + margin:
		_pointer(Vector2(clampf(feet.x,24,1256),440),RED)
		return
	var charging: bool = foe.charge_end > battle.tick
	var attacking: bool = foe.until>0 and battle.tick < maxi(foe.until,foe.charge_end)+8
	var pose := "walk" if foe.moving else "idle"
	var clock: float = time + (int(foe.id) % 9) * 0.137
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
	var frozen_until: int = int(foe.get("frozen_until",0))
	var tint := Color.WHITE
	if foe.boss and battle.site != "":
		tint = {"iron":Color("ffb173"),"prism":Color("7ceaff"),"blight":Color("9bff6f"),"hush":Color("ce98ff")}[battle.site]
		var center := feet - Vector2(0,h*0.74)
		for i in 8:
			var point := center + Vector2.from_angle(time * 0.42 + i * PI / 4.0) * (h * 0.47)
			draw_rect(Rect2(point.round()-Vector2(5,5),Vector2(10,10)), Color(tint,0.4))
			draw_rect(Rect2(point.round()-Vector2(2,2),Vector2(4,4)), tint)
	if foe.boss and battle.spire != null:
		Guardian.draw(self,battle.spire,feet,battle.tick)
		if battle.spire.last_term != "":
			_text(battle.spire.last_term + (" / 2" if battle.spire.pending != null else ""),feet-Vector2(0,335),AMBER)
	else:
		Actors.draw(self,kind,feet,h,foe.dir,pose,clock,0.14 if foe.boss and foe.flash>battle.tick else (0.48 if foe.flash>battle.tick else 0),1.0,tint)
	# Reserve the full rearing height throughout the charge so the bar stays put.
	var top := h*1.46 if foe.kind=="charging_raider" else h
	var bar := feet-Vector2(0,roundf(top)+20)
	if not foe.boss:
		var width := 110 if foe.elite else 80
		draw_rect(Rect2(bar.x-width*0.5-2,bar.y-2,width+4,11),Color("111421"))
		draw_rect(Rect2(bar.x-width*0.5,bar.y,width*foe.hp/foe.max,7),AMBER if foe.elite else RED)
	if not foe.boss and frozen_until > battle.tick:
		Fx.frozen(self,feet,h,clampf(float(frozen_until-battle.tick)/Rules.FREEZE_TICKS,0.0,1.0),int(foe.id))
	if battle.marked == foe.id:
		var mark_total := float(Rules.HUNTER_MARK_DURATION_TICKS)
		Fx.mark(self,feet,h,clampf(float(battle.mark_end-battle.tick)/mark_total,0.0,1.0),time)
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
	draw_string_outline(font,start,value,HORIZONTAL_ALIGNMENT_CENTER,180,23,6,Color(Color("181525"),color.a))
	draw_string(font,start,value,HORIZONTAL_ALIGNMENT_CENTER,180,23,color)

func _effect_point(fx: Dictionary) -> Vector2:
	var p := Vector2(screen_x(fx.x),FLOOR_Y)
	if battle.boss_room and fx.kind in ["hit","critical","block","phase"]:
		p.y -= _contact_height(true) - 63.0
	return p

func _effect(fx: Dictionary) -> void:
	var t: float = float(battle.tick-fx.start)/fx.life
	var p := _effect_point(fx)
	var seed := int(fx.start)*31+int(fx.x)
	match fx.kind:
		"prism", "ironfall":
			Fx.hunt_impact(self,fx.kind,p,2*fx.radius,t,seed)
		"strike":
			draw_rect(Rect2(p.x-2*fx.radius,p.y-55*t,4*fx.radius,54*t+6),Color(RED,0.65*(1-t)))
			for i in 7:
				var base := p + Vector2((i-3)*fx.radius*0.58,4)
				draw_line(base,base+Vector2(9,-105*t),Color(AMBER,1-t),5)
		"phase":
			Fx.phase(self,p-Vector2(0,63),t)
		"volley":
			Fx.volley(self,Vector2(p.x,FLOOR_Y),2*fx.radius,t,seed)
		"frost":
			Fx.frost(self,Vector2(p.x,FLOOR_Y),2*fx.radius,t,seed)
		"pickup":
			var height := Gear.clearance(fx.x,fx.shrine_x,fx.treasure)
			Gear.collect(self,fx.base_id,p-Vector2(0,43+height),Vector2(screen_x(_hero_x),FLOOR_Y-69),t)
		"release":
			var origin := p - Vector2(fx.radius*2,81)
			var end := p - Vector2(0,_contact_height(battle.boss_room))
			draw_line(origin,end,Color(AMBER,0.66*(1-t)),3)
		"expire":
			for i in 5:
				var pos := p - Vector2((i-2)*9*t, 63-(6+i*3)*t)
				Fx.px(self,pos,3,Color(MINT,1-t))
		"hit", "critical":
			var contact := p - Vector2(0,63)
			if fx.has("burst_tick"):
				var age: int = battle.tick - fx.burst_tick
				if age < 10:
					Fx.arrow_hit(self, contact, fx.direction, fx.burst_size, fx.kind == "critical",
						age / 10.0, int(fx.burst_tick)*31 + int(fx.target_id))
			else:
				Fx.impact(self,fx.kind,contact,t,seed)
		"heal", "boost":
			pass
		_:
			Fx.impact(self,fx.kind,p-Vector2(0,63),t,seed)

func _effect_label(fx: Dictionary) -> void:
	if battle.spire != null and fx.kind in ["hit","critical"]:
		return
	var t: float = float(battle.tick-fx.start)/fx.life
	var p := _effect_point(fx)
	var label: String = fx.get("label","")
	if label in ["Immortal","Silenced"]:
		label = Locale.text(label)
	match fx.kind:
		"prism", "ironfall", "strike":
			return
		"heal", "boost":
			var boost: bool = fx.kind == "boost"
			var location := p - Vector2(0, (186 if boost else 142) + 36 * t)
			_text(label, location, Color(AMBER if boost else MINT, 1.0-t*t))
			return
		"phase":
			return
		"block":
			label = Locale.text("Blocked")
	if label == "":
		return
	if fx.kind == "hurt":
		var ink := MINT if fx.get("label","") == "Immortal" else RED
		# Incoming and outgoing numbers need separate lanes at melee range.
		_text(label,Vector2(clampf(p.x,58,1222),FLOOR_Y-147-31*t),Color(ink,maxf(0.48,1.0-t*t)))
		return
	if fx.get("group",1) >= 4 and t < 0.8:
		var count := str(fx.group)
		if count.length() > 6:
			count = count[0] + "." + count.substr(1,2) + "e" + str(count.length()-1)
		_text("×" + count,p-Vector2(0,116+32*t),Color(MINT,1.0-t))
	if fx.kind == "critical":
		p.y -= 26
	var tint := AMBER if fx.kind=="critical" else Color.WHITE
	_text(label,Vector2(clampf(p.x,58,1222),p.y-(170 if battle.boss_room else 207)-42*t),Color(tint,1.0-t*t))
