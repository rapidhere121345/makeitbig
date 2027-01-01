extends "res://src/presentation/contract/technique_preview.gd"
## A slowed example of the two decisions the player can alter. Range is
## normalized to the strip. Only the caption uses the equipped bow's units.
const REACH := 432.0
var prioritise := false
var mark_ready := false
var retreat := 0.0


func _init() -> void:
	super()
	name = "ProxyExample"
	action = "proxy"
	custom_minimum_size.y = 142


func _paint() -> void:
	if size.x<1 or size.y<1:
		return
	var view := Rect2(-_plane.position/_plane.scale,size/_plane.scale)
	_plane.draw_texture_rect(Landscape.SKY[0],Rect2(-530,112,1728,720),false,Color("939db7"))
	Road.draw(_plane,Landscape.LAYOUTS[0],620)
	_plane.draw_rect(view,Color("0c16292f"))
	var first := Vector2(410,FLOOR_Y)
	var archer := Vector2(517,FLOOR_Y)
	var foe := archer if prioritise else first
	var end := minf(294.0,foe.x-REACH*retreat)
	var t := elapsed-0.32
	var travel := clampf(t/.76,0,1)
	var ranger := Vector2(roundf(lerpf(294.0,end,travel)),FLOOR_Y)
	var moving := travel>0 and travel<1 and end<293
	var draw := fposmod(t-.86,1.14)
	var ready := t>=.86
	var released := draw-.44
	var hit := released-.27
	var pose := "walk" if moving else ("shoot" if ready and draw<.74 else "watch")
	if retreat>0:
		var boundary := roundf(foe.x-retreat*REACH)
		var ink := Color("92ffeb") if ranger.x<=boundary else Color("ffbf72")
		var x := boundary
		var floor_line := FLOOR_Y+12
		_plane.draw_rect(Rect2(boundary,floor_line-2,foe.x-boundary,5),Color("041329c0"))
		while x<foe.x:
			_plane.draw_rect(Rect2(x,floor_line,minf(9,foe.x-x),2),ink)
			x += 13
		for stop in [boundary,foe.x]:
			_plane.draw_rect(Rect2(stop-1,floor_line-4,3,9),ink)
	_shadow(ranger)
	Actors.draw(_plane,"ranger",ranger,108,1,pose,-elapsed if moving else (released*.37 if ready else elapsed))
	for target: Vector2 in [first,archer]:
		_shadow(target)
		var wounded := foe==target and ready and hit>=0 and hit<.23
		Actors.draw(_plane,"melee_pursuer" if target==first else "fan_ranged",target,98,-1,
				"hurt" if wounded else "idle",maxf(0,hit) if wounded else elapsed,
				maxf(.0,.49-2.4*hit) if wounded else 0.)
	# The arrowhead marks priority. A jade eye denotes an actual Hunter's Mark.
	if t>0:
		var tone := Color("ffe39c")
		var y := FLOOR_Y-113+roundf(3*sin(t*5))
		_plane.draw_polygon(PackedVector2Array([Vector2(foe.x-10,y-9),Vector2(foe.x+10,y-9),Vector2(foe.x,y)]),[tone])
		if prioritise and mark_ready:
			Flight.mark(_plane,foe,98,1.0-t/6.0,t)
	if ready:
		var tip := foe-Vector2(0,54)
		if released>=0 and hit<0:
			Flight.arrow(_plane,ranger+Vector2(42,-62),tip,released/.27,1,false,1,roundi(draw*30),true)
		elif hit>=0:
			Fx.arrow_hit(_plane,tip,1,1,false,hit/.45,1)
	var fade := 1.0-smoothstep(0,.28,minf(elapsed,LOOP-elapsed))
	_plane.draw_rect(view,Color(Color("081321"),fade*.90))
	for y in [view.position.y,view.end.y-1]:
		_plane.draw_rect(Rect2(view.position.x,y,view.size.x,1),Color("98704a"))
