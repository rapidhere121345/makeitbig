extends Node2D
## Trace only the sockets that carry the current cast. The ward changes
## timing or protection and never consumes a result from the Crown.
const Trial := preload("res://src/systems/spire_sequence.gd")
const DARK := Color("121821")
const METAL := Color("946942")
const HONEY := Color("ffcd70")
const JADE := Color("5fdcca")
const EMBER := Color("ff9365")
var _points: Array[TextureRect]
var _last := 0
var _broken := false
var _loop := false
var _time := 0.


func _init(icons: Array[TextureRect], kit: Array) -> void:
	name = "SequenceLinks"
	_points = icons
	_broken = not Trial.linked(kit)
	_loop = not _broken and kit[2]!="release" and kit[3]=="crown"
	_last = 4 if _loop else 2
	if _loop and kit[1]=="ink":
		# All three path choices pass the same tower back from the Crown.
		_last = 3


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time = fmod(_time+minf(delta,.06),12.)
		queue_redraw()


func _node(index: int) -> Vector2:
	var icon := _points[index]
	return to_local(icon.get_global_rect().get_center()).round()


func _arrow(p: Vector2, shade: Color, dir := 1) -> void:
	for i in 3:
		var at := p+Vector2(0,i*2*dir)
		draw_rect(Rect2(at-Vector2(6-i*2,2),Vector2(12-i*4,5)),DARK)
	for i in 3:
		var at := p+Vector2(0,i*2*dir)
		draw_rect(Rect2(at-Vector2(5-i*2,1),Vector2(10-i*4,2)),shade)


func _draw() -> void:
	var first := _node(0)
	var last := _node(_last)
	if last.y-first.y<_last*54:
		return
	var phase := fposmod(_time*.5,1.)
	for i in _last:
		var top := _node(i)+Vector2(0,24)
		var bottom := _node(i+1)-Vector2(0,24)
		if bottom.y<top.y+8:
			continue
		var mid := ((top+bottom)*.5).round()
		var jade := i>=2
		var light := JADE if jade else HONEY
		draw_rect(Rect2(top-Vector2(2,0),Vector2(5,bottom.y-top.y)),DARK)
		draw_rect(Rect2(top-Vector2(1,0),Vector2(3,bottom.y-top.y)),Color("407c81") if jade else METAL)
		draw_rect(Rect2(top,Vector2(1,bottom.y-top.y)),light)
		if i==1 and _broken:
			draw_rect(Rect2(mid-Vector2(7,7),Vector2(15,15)),DARK)
			for j in range(-2,3):
				for dx: int in [-1,1]:
					draw_rect(Rect2(mid+Vector2(j*2*dx-1,j*2-1),Vector2(3,3)),EMBER)
			continue
		var lit := floori(phase*(_last+1))==i
		_arrow(mid-Vector2(0,2),Color("fff4de") if lit else light)
	if not _loop:
		return
	# Return along the outside of the icons to the next Mark.
	var from := last-Vector2(23,0)
	var to := _node(1)-Vector2(23,0)
	var y_span := from.y-to.y
	for n in 2:
		var x := from.x-5+n
		var rail := DARK if n==0 else Color("448782")
		var width := 4 if n==0 else 2
		draw_rect(Rect2(x,to.y+3,width,y_span-5),rail)
		for end: int in [-1,1]:
			var endpoint := from if end==1 else to
			for step in 3:
				draw_rect(Rect2(x+step*2,endpoint.y+(2-step)*2*(-end)-1,width,width),rail)
	var glint := from.lerp(to,phase).round()-Vector2(3,0)
	draw_rect(Rect2(glint-Vector2(1,2),Vector2(2,5)),JADE)
	_arrow(Vector2(from.x-3,roundf((from.y+to.y)*.5)),JADE,-1)
