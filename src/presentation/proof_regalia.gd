extends RefCounted
## One atlas per proof, with a shared foot pivot and distinct spell tells.
## All sample clocks come from the simulation, including the embers.
const Actors := preload("res://src/presentation/side_actors.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const ART := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/actions/"
const SHEETS := {
	"iron":preload(ART+"ironwarden.png"),
	"prism":preload(ART+"prismatic.png"),
	"blight":preload(ART+"woodkeeper.png"),
	"hush":preload(ART+"tollkeeper.png")
}
const MARCH := {"iron":preload(ART+"ironmarch.png"),"blight":preload(ART+"woodmarch.png")}
const HEAT := [Vector2(-130,-38),Vector2(-115,-58),Vector2(-113,-70),Vector2(-120,-50),Vector2(-120,-60),Vector2(-121,-63)]
const COLOR := {"iron":Color("ff8936"),"prism":Color("67f5ff"),
	"blight":Color("dfff57"),"hush":Color("eda0ff")}
const CELL := Vector2(480,360)
const FOOT := Vector2(240,332)
const LIGHTS := {
	"iron":[Vector2(-135,-8), Vector2(-154,-122), Vector2(-100,-223), Vector2(-144,-2), Vector2(-157,-88)],
	"prism":[Vector2(-1,-137),Vector2(-3,-121),Vector2(-2,-133),Vector2(-2,-137),Vector2(-4,-143)],
	"blight":[Vector2(-1,-118),Vector2(-8,-124),Vector2(-1,-145),Vector2(11,-99),Vector2(-9,-115)],
	"hush":[Vector2(-82,-30),Vector2(-61,-107),Vector2(-117,-173),Vector2(-44,-124),Vector2(-130,-108)]
}
const CROWN := {"iron":Vector2(-30,-207),"prism":Vector2(-6,-205),
	"blight":Vector2(-56,-182),"hush":Vector2(-14,-210)}


static func region(frame: int) -> Rect2:
	return Rect2(Vector2(frame%3,frame/3)*CELL,CELL)


static func pose_index(remaining: int) -> int:
	if remaining>12:
		return 1
	if remaining>0:
		return 2
	if remaining>=-4:
		return 3
	if remaining>=-9:
		return 4
	return 0


static func draw(canvas: CanvasItem, site: String, feet: Vector2, foe: Dictionary,
		tick: int, pick: Actors.Silhouette, stride: float) -> void:
	var elapsed := tick/30.0
	var frame := pose_index(int(foe.until)-tick) if int(foe.until)>0 else 0
	var point := feet
	var sign_x := 1 if foe.dir<0 else -1
	var sheet: Texture2D = SHEETS[site]
	var glow: Color = COLOR[site]
	var windup := frame==2
	var burst := frame==3
	var moving: bool = foe.moving and frame==0
	var walking: bool = moving and MARCH.has(site)
	if walking:
		sheet = MARCH[site]
		frame = posmod(floori(stride*6),6)
	elif site=="prism":
		point.y -= 19+roundf(5*sin(elapsed*3.0))+int(windup)*10
		if moving:
			frame = [0,1,4,4,1,0][tick/4%6]
	elif site=="hush":
		point.y -= 9+roundf(6*sin(elapsed*2.0))+int(windup)*8
		if moving:
			point.y -= 4
	var flash := .23 if int(foe.flash)>tick else 0.0
	var tint := Color.WHITE.lerp(glow,.115 if foe.phase==2 else .0)
	if burst:
		flash += .15
	if windup:
		Gleam.glow(canvas,point-Vector2(0,144),370,Color(glow,.23))
	_stamp(canvas,sheet,point,sign_x,frame,Color(tint.r+flash,tint.g+flash,tint.b+flash),pick)
	var light: Vector2 = HEAT[frame] if walking and site=="iron" else LIGHTS[site][0 if walking else frame]
	var at := point+light*Vector2(sign_x,1)
	var strength := .38+.11*sin(tick*.18)+(.19 if windup else 0.0)
	Gleam.glow(canvas,at,105 if windup else 71,Color(glow,strength))
	if windup or burst:
		Gleam.star(canvas,at,41 if windup else 66,Color(glow,.88))
	if site=="hush" and not burst:
		var other := point+Vector2(point.x-at.x,at.y-point.y)
		Gleam.glow(canvas,other,85,Color(glow,strength))
	if burst and site in ["hush","prism"]:
		var beat := float(tick-int(foe.until))/5.0
		var ring := 32+95*beat
		for size in [ring,ring-12]:
			canvas.draw_arc(at,size,0,TAU,32,Color(glow,.74-beat*.7),3)
	if site=="iron":
		_stack(canvas,point,0 if walking else frame,sign_x,elapsed)
	elif site=="blight":
		_leaves(canvas,point,elapsed,glow)


static func _stamp(canvas: CanvasItem, sheet: Texture2D, point: Vector2, facing: int,
		frame: int, tint: Color, pick: Actors.Silhouette) -> void:
	var dest := Rect2((point-FOOT).round(),Vector2(CELL.x*facing,CELL.y))
	var source := region(frame)
	canvas.draw_texture_rect_region(sheet,dest,source,tint)
	if pick:
		pick.sheet = sheet
		pick.source = source
		pick.destination = dest


static func fallen(canvas: CanvasItem, site: String, feet: Vector2, facing: int, age: float) -> void:
	var shade: Color = COLOR[site].lerp(Color("413449"),minf(1.0,age*1.4))
	var fade := 1.0-smoothstep(.48,1.,age)
	var tint := Color.WHITE.lerp(shade,age)
	_stamp(canvas,SHEETS[site],feet,-facing,5,Color(tint,fade),null)


static func _stack(c: CanvasItem, at: Vector2, frame: int, direction: int, t: float) -> void:
	var smoke := [Vector2(5,-272),Vector2(-1,-270),Vector2(57,-236),Vector2(6,-265),Vector2(-1,-260)]
	for side in [-1,1]:
		var start: Vector2 = at+(smoke[frame]+Vector2(side*20,-side*5))*Vector2(direction,1)
		for k in 7:
			var v := fposmod(t*1.45+.37*k+.16*side,1.)
			var p := start+Vector2(9*sin(k+t*3)-v*direction*18,-66*v).round()
			var light := Color("ffce78").lerp(Color("ff562d"),v)
			c.draw_rect(Rect2(p,Vector2(3,6)),Color(light,1.-v))


static func _leaves(c: CanvasItem, at: Vector2, time: float, hue: Color) -> void:
	for i in 11:
		var t := fposmod(time*.69+.30*i,1.0)
		var x := sin(i*43)*(120+39*t)+sin(i+6*t)*11
		var y := t*180-218+15*sin(i)
		var pos := at+Vector2(x,y).round()
		var leaf := Color(hue if i%3 else Color("ff9253"),.9*sin(t*PI))
		c.draw_rect(Rect2(pos,Vector2(5,3)),leaf)
		c.draw_rect(Rect2(pos+Vector2(-2,2),Vector2(3,2)),leaf)
