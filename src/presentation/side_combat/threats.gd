extends RefCounted
## Hazard silhouettes can slip behind the cast, but their hot edges stay in
## front of every effect. Both layers use the same snapped simulation bounds.
const Colossus := preload("colossus_strikes.gd")
const Omens := preload("omens.gd")
const Gleam := preload("gleam.gd")
const Flight := preload("flight.gd")
const Fx := preload("res://src/presentation/side_combat_fx.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
const Rules := preload("res://src/content/ranger_skill_rules.gd")
const BLOOD := Color("ff5442")
const IVORY := Color("fff8ca")
const CRUST := Color("210e1af7")


class Fissure:
	var left: float
	var right: float
	var y: float
	var direction: int
	var color: Color
	var progress: float
	var urgent: bool
	var occupied: bool
	var contact_ticks := -1
	var intercept := 0.0


var _lanes: Array[Fissure] = []
var _tracks := {}
var _previous := {}


func behind(field, floor_y: float, report: bool) -> void:
	_lanes.clear()
	_previous = _tracks
	_tracks = {}
	var sim = field.battle
	var time := float(sim.tick)/30
	var falling := {}
	# Spines of the press reach the road exactly on the hit. The support
	# chains and hanging relics leave with the same timing as the burst.
	for fx in sim.effects:
		var kind: String = fx.get("attack","")
		if not Omens.IDS.has(kind):
			continue
		var at := Vector2(field.screen_x(fx.x),floor_y)
		Omens.machine(field,kind,at,fx.radius*2,1,time,report,float(sim.tick-fx.start)/fx.life)
		falling[at.x] = true
	for a in sim.attacks:
		if a.start > sim.tick:
			continue
		var bounds: Vector2 = sim.strike_bounds(a)
		if not is_finite(bounds.x):
			continue
		var u := clampf(1.0-float(a.due-sim.tick)/maxi(1,a.due-a.start),0,1)
		var at := Vector2(field.screen_x(a.x),floor_y)
		var source: Dictionary = sim.by_id(a.source)
		var direction := int(source.get("dir",1))
		if a.kind == "fan" and not source.is_empty() and a.due-sim.tick<=Actors.CAST_TICKS:
			var flight := 1.0-float(a.due-sim.tick)/Actors.CAST_TICKS
			var start := Vector2(field.foe_screen_x(source),floor_y)+Actors.staff(0,direction,source.elite)
			Flight.fan(field,start,at,flight)
		if a.kind == "moving_fireline":
			_fireball(field,at,field.screen_x((bounds.x+bounds.y)*0.5),u,time)
		if Omens.IDS.has(a.kind) and not falling.has(at.x):
			Omens.machine(field,a.kind,at,float(a.radius)*2,u,time,report)
			falling[at.x] = true
		var key := Vector3i(a.source,a.due,hash(a.kind))
		var remaining: int = a.due-sim.tick
		var contact: int = sim.charge_contact_ticks(source,remaining) if a.kind=="charge" else remaining
		_open(field,floor_y,bounds,a.kind,direction,u,contact,key)
		if sim.boss_room and sim.spire==null and sim.site.is_empty() and a.kind in ["lane","slam"]:
			Colossus.windup(field,at,a.kind,a.radius*2,u)
	for foe in sim.foes:
		if foe.charge_end <= sim.tick:
			continue
		var remaining: Vector2 = sim.charge_bounds(foe)
		if is_finite(remaining.x):
			_open(field,floor_y,remaining,"charge",foe.dir,1.0,sim.charge_contact_ticks(foe),
				Vector3i(foe.id,foe.until,hash("charge")))


func _open(field, floor_y: float, bounds: Vector2, kind: String, direction: int, u: float, contact: int, key: Vector3i) -> void:
	var line := Fissure.new()
	line.left = field.screen_x(bounds.x)
	line.right = field.screen_x(bounds.y)
	if line.right < -48 or line.left > 1328:
		return
	var urgent := contact >= 0 and contact <= Rules.DODGE_DURATION_TICKS
	line.direction = direction if kind=="charge" else 0
	line.color = Omens.HUES.get(kind,BLOOD)
	if kind in ["moving_fireline","exposed_ground_zone"]:
		line.color = Color("ff8f32")
	elif kind == "charge":
		line.color = Color("ff404d")
		line.contact_ticks = contact
		line.intercept = field.ranger_screen_x()
	line.occupied = field.battle.x>=bounds.x and field.battle.x<=bounds.y
	line.progress = u
	line.urgent = urgent
	# Keep independent rhythms on separate courses of paving. Once a
	# warning appears it stays there, including the first frame of a dash.
	var reserved := Omens.IDS.has(kind) or kind in ["exposed_ground_zone","moving_fireline"]
	var track: int = _tracks.get(key,_previous.get(key,1 if reserved else 0))
	var busy := {}
	for other in _lanes:
		if other.right+3 >= line.left and other.left <= line.right+3:
			busy[roundi((other.y-floor_y-7)/20)] = true
	while busy.has(track):
		track += 1
	line.y = floor_y+7+mini(track,4)*20
	_tracks[key] = track
	_lanes.append(line)
	var clock: int = field.battle.tick
	var width := line.right-line.left
	var center := Vector2(roundf((line.left+line.right)*0.5),line.y)
	var tint := line.color
	# Broad low light on the paving beneath a few sparks. The glow never
	# joins the neighbouring lane even when the safe gap is only 16 px.
	var h := 56.0 + (26.0 if urgent else 0.0)
	Gleam.draw(field,Gleam.LAMP,center-Vector2(0,6),width,h*2,Color(tint,0.62+u*0.32))
	for i in range(8,int(width)-6,11):
		var x := line.left+i
		var t := fposmod(0.077*clock+0.937*i,1)
		var hot := tint.lerp(IVORY,0.52*u)
		var heat := (1-t) * (0.45+u*0.55)
		Gleam.draw(field,Gleam.LAMP,Vector2(x,line.y-7),24.0,(32+22*u)*(1.0-t*0.62),Color(tint,heat))
		if i%3 == 0:
			var spark := Vector2(x-4*t,line.y-7-t*(27+34*u)).round()
			field.draw_rect(Rect2(spark,Vector2(2,6)),Color(hot,heat))
	if line.direction != 0:
		var count := maxi(1,int(width/92))
		for i in count:
			var v := (i+0.20+0.62*fposmod(clock/12.0,1.0))/count
			var x := lerpf(line.left,line.right,v if direction>0 else 1-v)
			var p := Vector2(roundf(x),line.y-26)
			for s in [-1,1]:
				var base := p+Vector2(-direction*10,s*7)
				field.draw_line(p,base,CRUST,7)
				field.draw_line(p,base,IVORY if urgent else Color("ff9664"),3)


# The slowed controls example and the field use identical timing marks.
static func dodge_example(c: CanvasItem, center: Vector2, half: float, progress: float, urgent: bool) -> void:
	var f := Fissure.new()
	f.left = center.x-half
	f.right = center.x+half
	f.y = center.y
	f.color = BLOOD
	f.occupied = true
	f.progress = clampf(progress,0.,1.)
	f.urgent = urgent
	_strip(c,f)


func in_front(c: CanvasItem) -> void:
	for f in _lanes:
		_strip(c,f)


static func _strip(c: CanvasItem, f: Fissure) -> void:
	var left := f.left
	var right := f.right
	var w := right-left
	var y := f.y
	var span := Vector2(roundf((left+right)*0.5),y)
	var color := f.color
	var hot := color.lerp(IVORY,0.82 if f.urgent else 0.40)
	var dark := Color("2a1327").lerp(color,0.22)
	# A pointed fissure with inward-closing fronts. A raider lights
	# it in travel order, then eats the lit tail as he passes.
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(left,y),Vector2(left+8,y-6),Vector2(right-8,y-6),
		Vector2(right,y),Vector2(right-8,y+8),Vector2(left+8,y+8)]),CRUST)
	c.draw_rect(Rect2(left+6,y-3,w-12,8),dark)
	c.draw_rect(Rect2(left+5,y-1,w-10,2),color)
	for i in range(11,int(w)-10,6):
		var x := left+i
		var r := roundf(10.0*pow(Fx.hash01(i,7),2.0))
		var flame := Vector2(x,y-4-r)
		var distance := 2*minf(i,w-i)/w
		if f.direction!=0:
			distance = float(i)/w if f.direction>0 else 1.0-float(i)/w
		var lit := f.progress >= distance
		c.draw_rect(Rect2(flame,Vector2(4,6+r)),Color(color,0.67 if lit else 0.26))
		if r >= 6:
			c.draw_rect(Rect2(flame+Vector2(4,3),Vector2(2,6)),Color(color,0.65 if lit else 0.2))
	if f.direction == 0:
		var arm := roundf((w*0.5-5)*f.progress)
		_light(c,left+5,left+5+arm,y,color,hot)
		_light(c,right-5-arm,right-5,y,color,hot)
		if f.occupied:
			_fangs(c,f,span)
		Gleam.draw(c,Gleam.SHARD,span,39,23,CRUST)
		Gleam.draw(c,Gleam.SHARD,span,23,16,hot)
		if f.urgent:
			Gleam.star(c,span,36,IVORY)
	else:
		var a := roundf((w-10)*f.progress)
		var x := left+5 if f.direction==1 else right-5-a
		_light(c,x,x+a,y,color,hot)
		_contact_cue(c,f)
	for side in [-1,1]:
		var at := left if side < 0 else right
		var root := Vector2(at,y+4)
		var tip := Vector2(at,y-25 if f.urgent else y-17)
		var blade := PackedVector2Array([root,tip,Vector2(at-side*8,y-4)])
		c.draw_polyline(PackedVector2Array([root,tip,blade[2],root]),CRUST,4)
		c.draw_colored_polygon(blade,color)
		c.draw_line(root,tip,hot,2)
		Gleam.star(c,tip,16 if f.urgent else 9,hot)


# Highlight only the occupied strip with two inlaid fangs. They meet at
# impact. A charge instead tracks the point where the moving body connects.
static func _fangs(c: CanvasItem, f: Fissure, center: Vector2) -> void:
	var travel := 0.5*(f.right-f.left)-14.
	if travel<1.0:
		return
	var d := roundf(6.+travel*(1.-f.progress))
	var cap := IVORY if f.urgent else Color("ffe997")
	for side in [-1,1]:
		var p := center+Vector2(side*d,0)
		for i in 4:
			var height := i*2+3
			var pos := p+Vector2(side*i*2,-height)
			c.draw_rect(Rect2(pos-Vector2(2,2),Vector2(6,height*2+4)),CRUST)
		for i in 4:
			var height := i*2+3
			var pos := p+Vector2(side*i*2,-height)
			c.draw_rect(Rect2(pos,Vector2(2,height*2)),cap if i<3 else f.color)


# Track the crossing under the Ranger, rather than the far end of the
# lane. The two teeth meet when standing here would mean a hit. Moving
# out of the path immediately puts out the contact light.
static func _contact_cue(c: CanvasItem, f: Fissure) -> void:
	if f.contact_ticks < 1:
		return
	var p := Vector2(roundf(f.intercept),f.y+1)
	var heat := clampf(1.0 - f.contact_ticks/21.0,0,1)
	var ember := f.color.lerp(IVORY,0.80 if f.urgent else 0.20)
	var gap := 8.0+floorf((1.0-heat)*48)
	if f.urgent:
		Gleam.glow(c,p,74,Color("ff7518d9"))
	for side in [-1,1]:
		var point := p + Vector2(side*gap,0)
		for line in 6:
			var h := 3+2*line
			var at := point + Vector2(line*2*side,-h)
			c.draw_rect(Rect2(at-Vector2(2,2),Vector2(6,2*h+4)),CRUST)
		for line in 5:
			var h := 3+2*line
			var at := point + Vector2(line*2*side,-h)
			c.draw_rect(Rect2(at,Vector2(2,2*h)),ember if line<3 else BLOOD)
	Gleam.draw(c,Gleam.SHARD,p,24,33,CRUST)
	Gleam.draw(c,Gleam.SHARD,p,15,23,ember)
	if f.urgent:
		Gleam.star(c,p,53,IVORY)


static func _light(c: CanvasItem, start: float, finish: float, y: float, color: Color, hot: Color) -> void:
	if finish <= start:
		return
	var w := finish-start
	c.draw_rect(Rect2(start,y-3,w,7),color)
	c.draw_rect(Rect2(start,y-2,w,3),hot)


static func _fireball(c: CanvasItem, at: Vector2, destination: float, u: float, time: float) -> void:
	var p := at-Vector2(0,(1-u)*159)
	Gleam.glow(c,p,73,Color("ff572ac0"))
	Gleam.draw(c,Gleam.RAY,p,37,49,Color("ffde8e"))
	for i in 7:
		var t := fposmod(time*2.5+0.36*i,1)
		var step := Vector2(signf(at.x-destination)*27+10.0*sin(i),-61)
		Gleam.star(c,p+step*t,15*(1-t),Color("ff8533"))
