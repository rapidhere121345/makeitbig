extends RefCounted
## Match each overhead bar to an attacker by silhouette, even when
## the charge crosses a second monster at the same world position.
const PACK := preload("art_sets.gd").NORTHSTAR_V01
const ART := preload(PACK+"/crests.png")
const PLACES := {"melee_pursuer":0,"charging_raider":1,"fan_ranged":2}


static func draw(canvas: CanvasItem, kind: String, at: Vector2, size := 24) -> void:
	if kind not in PLACES:
		return
	var region := Rect2(24*PLACES[kind],0,24,24)
	var target := Rect2((at-Vector2.ONE*size*0.5).round(),Vector2.ONE*size)
	canvas.draw_texture_rect_region(ART,target,region)
