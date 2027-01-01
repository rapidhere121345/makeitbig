extends Control
## A still diagram of one successful roll. Use the same shafts as on the road.
const Flight := preload("res://src/presentation/side_combat/flight.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
var split := false


func _init(two: bool) -> void:
	name = "SuccessfulRoll"
	split = two
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(200,88)


func _draw() -> void:
	var y := roundf(size.y*0.5)
	var impact := Vector2(83,y)
	draw_rect(Rect2(Vector2.ZERO,size),Color("07111d"))
	for i in 6:
		var h := 10 if i in [0,5] else 4
		var tone := Color("825631") if h==10 else Color("294156")
		draw_rect(Rect2(5+i*38,3,2,h),tone)
		draw_rect(Rect2(5+i*38,size.y-3-h,2,h),tone)
	Flight.stamp(self,Flight.ARROW,impact-Vector2(7,0),Vector2.RIGHT,2.0)
	Gleam.glow(self,impact,68,Color("eba12d91"))
	for step in [-1,1] if split else [0]:
		var tip := Vector2(188, y+float(step)*22)
		var ray := (tip-impact).normalized()
		var tone := Color("43ddbf")
		draw_line(impact,tip,Color(tone,0.7),2)
		Gleam.glow(self,tip,39,Color(tone,0.5))
		Flight.stamp(self,Flight.CHAIN,tip,ray,2.0)
	Gleam.star(self,impact,24,Color("fff7d9"))
