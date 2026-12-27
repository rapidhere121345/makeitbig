extends RefCounted
## Rotating stone vanes enclose a hollow core. Each payment flashes the
## perimeter. The aperture and the seals collapse on the final blow.
const Path := preload("res://src/systems/spire_path.gd")
const GEMS := ["6cece3","ffcc76","ff8551","aacaff","8eedbd","c696ff"]
const INK := Color("120f22")
const RIM := Color("f7ce88")

static func draw(canvas: CanvasItem, run, feet: Vector2, tick: int, death := 0.0) -> void:
	var time := tick/30.0
	var stage := Path.ROADS.find(run.id)
	var tint := Color(GEMS[stage])
	var center := (feet - Vector2(0,157+sin(time*2)*8)).round()
	var scale := 1.0-smoothstep(0,1,death)
	if scale <= 0.01:
		return
	var flash := maxf(0,1.0-(tick-int(run.notice_tick))/13.0)
	var radius := scale*(114+flash*9)
	var sides := stage+5
	# A segmented basalt casing floats around the polished mechanism.
	for i in sides:
		var angle := time*0.22 + i*TAU/sides
		var length := radius*(1.04 + 0.10*sin(time*1.8+i))
		var half := 2.15/sides
		var sector := PackedVector2Array()
		for point in [Vector2(-half,0.83),Vector2(-half,1.08),Vector2(-half*0.54,1.16),
				Vector2(half*0.46,1.16),Vector2(half,1.09),Vector2(half,0.83)]:
			sector.append((center+Vector2.from_angle(angle+point.x)*length*point.y).round())
		if length < 12.0:
			continue
		canvas.draw_colored_polygon(sector,Color("362a40"))
		canvas.draw_colored_polygon(PackedVector2Array([sector[0],sector[1],sector[2],sector[3]]),Color("80524b"))
		canvas.draw_line(sector[1],sector[2],Color("bb794e"),5)
		canvas.draw_line(sector[2],sector[3],RIM,3)
		var axis := Vector2.from_angle(angle)
		for j in [-1,1]:
			var stud: Vector2 = center + axis*length*1.035 + axis.orthogonal()*j*length*half*0.65
			canvas.draw_rect(Rect2(stud.round()-Vector2(4,4),Vector2(8,8)),INK)
			canvas.draw_rect(Rect2(stud.round()-Vector2(2,2),Vector2(4,4)),tint)
	for i in range(6,0,-1):
		canvas.draw_circle(center,radius*(1+i*0.09),Color(tint,0.038))
	for i in 36:
		var t := fmod(time*0.34+i*0.47,1.0)
		var point := feet - Vector2(cos(i*7.63+time*0.44)*radius*(0.6+t*0.73),t*310)
		canvas.draw_rect(Rect2(point.round(),Vector2(3,6)),Color(tint,sin(t*PI)*scale))
	for ring in 2:
		var r := radius*(1.0 if ring == 0 else 0.76)
		if r < 10.0:
			continue
		var angle := time*(0.22 if ring == 0 else -0.32)
		var polygon := PackedVector2Array()
		for i in sides+1:
			polygon.append((center+Vector2.from_angle(angle+i*TAU/sides)*r).round())
		canvas.draw_polyline(polygon, INK,7.0)
		canvas.draw_polyline(polygon, RIM if ring == 0 else tint,2.0)
		for i in sides:
			var axis := Vector2.from_angle(angle+i*TAU/sides)
			var wing := axis.orthogonal()*r*0.135
			var tip := center+axis*r*1.25
			var base := center+axis*r*0.68
			var v := polygon[i]
			var stone := PackedVector2Array([tip,v+wing,base,v-wing,tip])
			canvas.draw_colored_polygon(stone, INK)
			canvas.draw_colored_polygon(PackedVector2Array([tip,v+wing,base,v]),tint.darkened(0.56))
			canvas.draw_polyline(stone, RIM if ring == 0 else tint,2.0)
			canvas.draw_rect(Rect2(v-Vector2(3,3),Vector2(6,6)),Color.WHITE if flash>0.5 else tint)
	for i in 6:
		canvas.draw_circle(center,radius*(0.63-i*0.04),Color(tint,0.11))
	canvas.draw_circle(center,radius*0.44,INK)
	canvas.draw_circle(center,radius*0.44,tint,false,4.0)
	for i in 14:
		var a := time*0.8 + TAU*i/14
		var radial := Vector2.from_angle(a)
		canvas.draw_line(center+radial*radius*0.47,center+radial*radius*0.55,tint,3.0)
	var light := Color.WHITE.lerp(tint,0.58-flash*0.5)
	var dx := Vector2(9,0)*scale
	var dy := Vector2(0,32+9*flash)*scale
	canvas.draw_colored_polygon(PackedVector2Array([center-dy,center+dx,center+dy,center-dx]),light)
	canvas.draw_line(center-dy,center+dy,Color.WHITE,3)
	if flash > 0.0:
		canvas.draw_circle(center,scale*(138-76*flash),Color(tint,flash),false,3)
		canvas.draw_line(center-dx*13,center+dx*13,Color(light,flash),3)
