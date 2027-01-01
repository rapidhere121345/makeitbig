extends RefCounted
## Place the enamel at the same screen coordinate as the 48-pixel button.
## The brackets and the enamel remain in the street when the camera cuts
## the button off at the edge. They are scenery, with no separate hit area.
const Enamel := preload("res://src/presentation/art/enamel_icons.gd")
const Art := preload("res://src/presentation/art/art_sets.gd")
const MOUNTS := preload(Art.NORTHSTAR_V01+"/signboards.png")
const HEIGHT := {"gate":264, "contract":285, "loadout":275, "forge":247, "training":309, "proxy":265}
const ORDER := ["contract","loadout","forge","training","proxy","gate"]
const EDGE_INSET := 24.0
const CELL := Vector2(64,48)


static func in_view(x: float) -> bool:
	return x >= EDGE_INSET+24. and x <= 1280.-EDGE_INSET-24.


static func draw(canvas: CanvasItem, id: String, x: float, painted := false) -> void:
	var index := ORDER.find(id)
	if index<0:
		return
	var center := Vector2(x,HEIGHT[id]+24)
	var start := center-Vector2(65,33)
	var cut := Rect2(Vector2(index%3,index/3)*CELL,CELL)
	canvas.draw_texture_rect_region(MOUNTS,Rect2(start,CELL*2.),cut)
	if painted or not in_view(x):
		canvas.draw_texture_rect(Enamel.get_icon(id),Rect2(center-Vector2(16,16),Vector2(32,32)),false)
