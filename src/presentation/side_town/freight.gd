extends RefCounted
## Taren's first delivery follows the old freight road above the roofs.
## The cart goes back empty. Successive legs are hidden at the bends.
const Art := preload("res://src/presentation/art/art_sets.gd")
const TEAM := preload(Art.NORTHSTAR_V01 + "/freight.png")
const Glow := preload("res://src/presentation/side_combat/gleam.gd")
const START := 519.0
const END := 935.0
const CELL := Vector2(24,22)
const SPEED := 18.0


static func road_y(x: float) -> float:
	return roundf(306.-(x-START)*.103)


static func draw(c: CanvasItem, far: float, time: float, stage: int) -> void:
	if stage<=0:
		return
	# Leave room on the curve between the lead cart and the rest of
	# the freight train as the crossing becomes safer.
	var walk := time*SPEED+145.
	_team(c,far,walk)
	if stage>=2:
		_team(c,far,walk-71.)
	if stage==4:
		_team(c,far,walk-142.)


static func _team(c: CanvasItem, far: float, distance: float) -> void:
	var span := END-START+160.
	var phase := fposmod(distance,span*2.)
	var home := phase<span
	var along := fmod(phase,span)
	var toward := -1 if home else 1
	var x := roundf(END-along if home else START+along)
	var alpha := smoothstep(START,START+32.,x)*(1.-smoothstep(END-38.,END,x))
	if alpha<=0.:
		return
	var horse := Vector2(x+12*toward-far,road_y(x+12*toward))
	var wagon := Vector2(x-12*toward-far,road_y(x-12*toward))
	var lantern := wagon+Vector2(10*toward,-14)
	var pose := floori(along/2.)%8
	var wheel := roundi(along*8./(PI*3.))%8
	var extent := CELL*Vector2(-toward,1)
	var light := Color(.96,.96,1.,alpha)
	# Connect the harness to the axle even when the two halves of the
	# crossing round the slope to different pixel rows.
	c.draw_line(horse-Vector2(0,7),wagon-Vector2(0,6),Color("182039",alpha),1.)
	c.draw_texture_rect_region(TEAM,Rect2(horse-Vector2(12,20),extent),Rect2(Vector2(pose,0)*CELL,CELL),light)
	c.draw_texture_rect_region(TEAM,Rect2(wagon-Vector2(12,20),extent),Rect2(Vector2(wheel,1 if home else 2)*CELL,CELL),light)
	Glow.glow(c,lantern,17,Color("ffa435",alpha*(.42+.08*sin(along*.4))))
