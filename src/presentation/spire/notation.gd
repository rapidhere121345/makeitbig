extends Control
## Put the indices of a ledger term on their own baselines. Use real
## numerals in the data face, even when a fallback lacks superscripts.
## The ledger text is preserved for accessibility, copies and saved games.
const ThemeSet := preload("res://src/presentation/shell_theme.gd")
const INK := Color("070d21")
var term := ""
var text := ""
var align := HORIZONTAL_ALIGNMENT_LEFT
var points := 24
var outline := 0
var tone := Color.WHITE
var _mask := ""
var _head := ""
var _tail := ""
var _built: Line
var _width := -1.0


class Line:
	var spans: Array = []
	var width := 0.0
	var face := ThemeSet.data_font()
	var points := 24
	var index := 17

	func fragment(value: String, height: int, rise := 0) -> void:
		if value.is_empty():
			return
		spans.append([value, Vector2(width,-rise), height])
		width += face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x

	func scripts(top: String, bottom: String) -> void:
		var start := width
		fragment(top,index,roundi(points*.39))
		var limit := width
		width = start
		fragment(bottom,index,-roundi(points*.19))
		width = maxf(limit,width)+1

	func write(value: String) -> void:
		var part := value.trim_suffix(" / 2")
		var above := part.find("^")
		if part.begins_with("g") and part.substr(1).is_valid_int():
			fragment("g",points)
			width+=1
			scripts("",part.substr(1))
		elif above>0:
			var base := part.left(above)
			var power := part.substr(above+1)
			var end := 0
			while end<power.length() and power.unicode_at(end)>=48 and power.unicode_at(end)<=57:
				end+=1
			if end==0:
				fragment(part,points)
			elif base=="exp10":
				fragment("exp",points)
				scripts(power.left(end),"10")
				fragment(power.substr(end),points)
			else:
				fragment(base,points)
				scripts(power.left(end),"")
				fragment(power.substr(end),points)
		else:
			fragment(part,points)
		if part!=value:
			fragment(" / 2",points)

	func paint(canvas: CanvasItem, at: Vector2, color: Color, stroke := 0) -> void:
		var mid := at+Vector2(0,roundf((face.get_ascent(points)-face.get_descent(points))*.5)-1)
		if stroke>0:
			for span in spans:
				canvas.draw_string_outline(face,(mid+span[1]).round(),span[0],HORIZONTAL_ALIGNMENT_LEFT,
					-1,span[2],stroke,Color(INK,color.a))
		for span in spans:
			canvas.draw_string(face,(mid+span[1]).round(),span[0],HORIZONTAL_ALIGNMENT_LEFT,-1,span[2],color)


static func compose(value: String, size_px: int, head := "", tail := "") -> Line:
	var result := Line.new()
	result.points = size_px
	result.index = maxi(14,roundi(size_px*.72))
	result.fragment(head,size_px)
	result.write(value)
	result.fragment(tail,size_px)
	return result


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func display(value: String, tint: Color, font_size: int, mask := "%s") -> void:
	if term==value and tone==tint and points==font_size and mask==_mask:
		return
	term = value
	tone = tint
	points = font_size
	_mask = mask
	var slot := mask.find("%s")
	_head = mask.left(slot) if slot>=0 else ""
	_tail = mask.substr(slot+2) if slot>=0 else ""
	text = _head+term+_tail
	accessibility_name = text
	_built = null
	queue_redraw()


func width_needed() -> float:
	_fit()
	return _built.width


func _fit() -> void:
	if _built==null or size.x!=_width:
		_width = size.x
		var pts := points
		_built = compose(term,pts,_head,_tail)
		while _built.width>size.x and pts>17:
			pts-=1
			_built = compose(term,pts,_head,_tail)


func _draw() -> void:
	_fit()
	var free_width := size.x-_built.width
	var x := 0.
	if align==HORIZONTAL_ALIGNMENT_CENTER:
		x = free_width*.5
	elif align==HORIZONTAL_ALIGNMENT_RIGHT:
		x = free_width
	_built.paint(self,Vector2(x,size.y*.5),tone,outline)
