extends "res://src/presentation/training_trace_view.gd"
## Sampled, cumulative expected hits. Gold marks belong to the equipped
## build. A second series shares the exact same scales, including the
## generation axis, so a longer lifetime can extend it to the right.
const Counts := preload("res://src/presentation/count_text.gd")
const Report := preload("res://src/systems/training_report_builder.gd")
const Gem := preload("res://src/presentation/arena_hud/engraved_meter.gd")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const GOLD := Color("ffcf79")
const JADE := Color("64edcd")
const AXIS := Color("b4cee2")
const GRID := Color("273e54")
const LEFT := 76
const ABOVE := 22
const BELOW := 36
var _second: Array[Dictionary] = []
var _main_path: Array[Dictionary] = []
var _overlay_path: Array[Dictionary] = []
var _nodes := PackedVector2Array()
var _selection := -1
var _span := Vector2.ZERO
var _last := 1.0
var _comparison := ""


func _init() -> void:
	name = "TrainingGrowthTrace"
	texture_filter = TEXTURE_FILTER_NEAREST
	focus_mode = FOCUS_ALL
	size_flags_vertical = SIZE_EXPAND_FILL
	mouse_default_cursor_shape = CURSOR_CROSS
	mouse_exited.connect(_clear_hover)
	focus_entered.connect(_select.bind(0))
	focus_exited.connect(_select.bind(-1))
	accessibility_name = "Cumulative expected hits by generation"


func overlay(samples: Array[Dictionary], main_ratio: float, alternate_ratio := -1.0, caption := "") -> void:
	_comparison = caption
	_second = []
	if _mode==MODE_LOG and samples.size()>=2 and samples.all(_numeric):
		_second = samples.duplicate()
	_main_path = _path(_points,main_ratio)
	_overlay_path = _path(_second,alternate_ratio)
	_selection = -1
	queue_redraw()


static func _numeric(point: Dictionary) -> bool:
	var value := float(point.get("magnitude",NAN))
	return is_finite(value) and value>0


## A trial comparison always refers to each curve's full lifespan, even if
## their last generations differ. The point readout below uses the same
## generation on both curves instead.
func total_factor() -> float:
	if _second.is_empty() or _points.is_empty():
		return NAN
	return float(_points.back().magnitude)/float(_second.back().magnitude)


## Join the published samples by the same finite-series rule the range
## used to make them. Old reports can carry a different rule or precision.
## In that case show only their recorded values. Keep the point selection
## bound to the saved samples in either case.
static func _path(samples: Array[Dictionary], ratio: float) -> Array[Dictionary]:
	if not is_finite(ratio) or ratio<0.0 or samples.size()<2 or samples.back().generation>512:
		return samples
	var previous := -1
	for sample in samples:
		if sample.generation<=previous or not is_finite(sample.magnitude):
			return samples
		var expected := Report.expected_cumulative_events(ratio,sample.generation)
		if not expected or expected.layer!=0 or not is_equal_approx(expected.magnitude,sample.magnitude):
			return samples
		previous = sample.generation
	var path: Array[Dictionary] = []
	for g in range(samples.front().generation,samples.back().generation+1):
		var total := Report.expected_cumulative_events(ratio,g)
		path.append({"generation":g,"magnitude":total.magnitude})
	return path


func _clear_hover() -> void:
	if not has_focus():
		_select(-1)


func _select(index: int) -> void:
	if _selection!=index:
		_selection = index
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _nodes.is_empty():
		return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed):
		var nearest := INF
		var target := -1
		for i in _nodes.size():
			var d: float = event.position.distance_squared_to(_nodes[i])
			if d<nearest:
				target = i
				nearest = d
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			grab_focus()
		_select(target if nearest<3600.0 or has_focus() else -1)
	if event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END]:
		_select(next_marker(_selection,event.keycode))
		accept_event()


## Mouse input can select either line. Keyboard input walks the combined
## timeline from left to right and visits coincident generations once.
func next_marker(current: int, key: Key) -> int:
	var order := {}
	var both := _points+_second
	for i in both.size():
		if not order.has(both[i].generation):
			order[both[i].generation] = i
	if order.is_empty():
		return -1
	order.sort()
	var generations := order.keys()
	if key==KEY_HOME or current<0 or current>=both.size():
		return order[generations[0]]
	if key==KEY_END:
		return order[generations[-1]]
	var at := generations.find(both[current].generation)
	return order[generations[posmod(at+(1 if key==KEY_RIGHT else -1),generations.size())]]


func _domain() -> void:
	_last = 1
	_span = Vector2(0,0)
	for series: Array in [_points,_second]:
		for point: Dictionary in series:
			_last = maxf(_last,point.generation)
			if _mode==MODE_LOG:
				var high := log(float(point.magnitude))/log(10.0)
				_span.x = minf(high,_span.x)
				_span.y = maxf(high,_span.y)
	if is_equal_approx(_span.x,_span.y):
		_span = Vector2(-0.25,0.25)
	elif _span.y>2.0:
		_span.y = ceilf(_span.y)


func _pos(point: Dictionary) -> Vector2:
	var x := float(point.generation)/_last
	var y := 0.5
	if _mode==MODE_LOG:
		var h := log(float(point.magnitude))/log(10.0)
		y = inverse_lerp(_span.x,_span.y,h)
	return Vector2(lerpf(LEFT,size.x-35,x),lerpf(size.y-BELOW,ABOVE,y)).round()


func _scale_label(n: float) -> String:
	if n >= 4 and n < 15:
		return Counts.compact(pow(10,roundi(n)))
	if n>=15:
		return "1e"+str(roundi(n))
	return String.num(pow(10,n),2).trim_suffix(".0")


func _axis_word(text: String, p: Vector2, align: float, hue := AXIS) -> void:
	var font := _font()
	p.x -= font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x*align
	draw_string(font,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,hue)


func _draw() -> void:
	_nodes.clear()
	if _points.size()<2 or size.x<180:
		return
	var paint := not _second.is_empty()
	_domain()
	draw_rect(Rect2(Vector2.ZERO,size),Color("081421"))
	var base := size.y-BELOW
	for i in 4:
		var tick := lerpf(_span.x,_span.y,i/3.0)
		if _span.x==0 and _span.y>=3:
			tick = roundf(tick)
		var y := roundf(lerpf(base,ABOVE,inverse_lerp(_span.x,_span.y,tick)))
		if _mode==MODE_LOG:
			_axis_word(_scale_label(tick),Vector2(59,y+6),1)
			draw_line(Vector2(LEFT-6,y),Vector2(size.x-22,y),GRID,1)
	var ticks: Array[Dictionary] = _points
	if paint and _second.back().generation>_points.back().generation:
		ticks = _second
	var last_x := -INF
	for i in ticks.size():
		var p := _pos(ticks[i])
		if p.x-last_x>60:
			draw_dashed_line(Vector2(p.x,ABOVE),Vector2(p.x,base+4),GRID,1,4)
			_axis_word(tr("G%d") % ticks[i].generation,Vector2(p.x,base+25),.5)
			last_x = p.x
	_series(_points,GOLD,false)
	if paint:
		_series(_second,JADE,true)
	if _selection>=0 and _selection<_nodes.size():
		_read_at(_selection)
	if has_focus():
		draw_rect(Rect2(Vector2.ONE,size-Vector2(2,2)),Color("daa05b"),false,2)


func _series(series: Array[Dictionary], tint: Color, alternate: bool) -> void:
	var line := PackedVector2Array()
	var path := _overlay_path if alternate else _main_path
	for point: Dictionary in path if path.size()>1 else series:
		line.append(_pos(point))
	var edge := line.duplicate()
	edge.append(Vector2(line[-1].x,size.y-BELOW+2))
	edge.append(Vector2(line[0].x,size.y-BELOW+2))
	var colors := PackedColorArray()
	for i in edge.size():
		colors.append(Color(tint,0.0 if i>=line.size() else .15))
	draw_polygon(edge,colors)
	draw_polyline(line,Color(tint,.13),7,true)
	if alternate:
		var dash := 0.0
		for i in range(1,line.size()):
			var lead := line[i-1]
			var span := lead.distance_to(line[i])
			var axis := lead.direction_to(line[i])
			var travel := 0.0
			while travel<span:
				var step := minf(span-travel,12-dash if dash>=7 else 7-dash)
				if dash<7:
					draw_line(lead+axis*travel,lead+axis*(travel+step),tint,2,true)
				travel += step
				dash = fposmod(dash+step,12.0)
	else:
		draw_polyline(line,tint,2,true)
	for i in series.size():
		var p := _pos(series[i])
		_nodes.append(p)
		var last := i==series.size()-1
		if last:
			Gleam.glow(self,p,63,Color(tint,0.48))
		if alternate:
			draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),Color("09232d"))
			draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),tint,false,2)
		else:
			Gem.stone(self,p,9 if last else 6,tint)


## Use a recorded value first. Only a complete set of samples consistent
## with the model can fill gaps between points. Never extend an expired chain.
func reading_at(generation: int, alternate: bool) -> Dictionary:
	var samples := _second if alternate else _points
	for node in samples:
		if node.generation==generation:
			return node
	var path := _overlay_path if alternate else _main_path
	if path.is_empty():
		return {}
	var index := generation-int(path.front().generation)
	if index<0 or index>=path.size() or path[index].generation!=generation:
		return {}
	var entry: Dictionary = path[index].duplicate()
	entry.events_display = BigValue.from_float(entry.magnitude).to_short_string(4)
	return entry


func _read_at(index: int) -> void:
	var alternate := index>=_points.size()
	var node: Dictionary = _second[index-_points.size()] if alternate else _points[index]
	var hue := JADE if alternate else GOLD
	var p := _nodes[index]
	var reading := tr("G%d  ·  %s hits") % [node.generation,node.events_display]
	var other := reading_at(node.generation,not alternate)
	if not other.is_empty() and size.y>=94 and size.x>=395:
		_pair(node if not alternate else other,other if not alternate else node,hue)
		return
	var width := minf(size.x-8,_width(reading)+24)
	var origin := Vector2(clampf(p.x-width/2,4,size.x-width-4),p.y-50 if p.y>61 else p.y+14)
	var box := Rect2(origin,Vector2(width,35))
	draw_rect(box,Color("0c1728"))
	draw_rect(box,hue,false,1)
	draw_arc(p,11,0,TAU,16,hue,1)
	_axis_word(reading,box.get_center()+Vector2(0,6),.5,hue)


func _width(word: String) -> float:
	return _font().get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x


func _pair(main: Dictionary, second: Dictionary, hue: Color) -> void:
	var p := _pos(main)
	var q := _pos(second)
	var caption := tr("G%d  ·  Expected hits") % main.generation
	var own := tr("This build")
	var other := tr(_comparison)
	var left := maxf(_width(own),_width(other))
	var right := maxf(_width(main.events_display),_width(second.events_display))
	var width := maxf(left+right+26,_width(caption))+26
	var x := p.x+20 if p.x<size.x/2 else p.x-width-20
	var rect := Rect2(roundf(clampf(x,4,size.x-width-4)),roundf((size.y-90)/2),width,90)
	draw_line(Vector2(p.x,ABOVE),Vector2(p.x,size.y-BELOW+3),Color(hue,.6))
	draw_arc(p,10,0,TAU,16,GOLD,1)
	draw_rect(Rect2(q-Vector2(8,8),Vector2(16,16)),JADE,false,1)
	draw_rect(rect.grow(3),Color(0,0,0,.4))
	draw_rect(rect,Color("0c1728"))
	draw_rect(rect,hue,false,1)
	_axis_word(caption,rect.position+Vector2(13,21),0,AXIS)
	draw_line(rect.position+Vector2(13,30),rect.position+Vector2(width-13,30),GRID)
	_axis_word(own,rect.position+Vector2(13,52),0,GOLD)
	_axis_word(main.events_display,rect.position+Vector2(width-13,52),1,GOLD)
	_axis_word(other,rect.position+Vector2(13,76),0,JADE)
	_axis_word(second.events_display,rect.position+Vector2(width-13,76),1,JADE)
