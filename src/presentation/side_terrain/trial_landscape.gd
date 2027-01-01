extends Node2D
## Trial rooms are bounded. The sky pans 192 pixels across the 600 pixels
## of travel and the bridge shares every world coordinate with the Ranger.
const Sites := preload("res://src/presentation/art/guardian_sites.gd")
const Train := preload("res://src/presentation/art/gauge_train.gd")
const ECLIPSE := preload(preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01+"/halls/eclipse.png")
const SHADER := preload("res://src/presentation/side_terrain/trial_light.gdshader")
const Gleam := preload("res://src/presentation/side_combat/gleam.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
var _id: String
var _ends: Vector2
var _player := 0.0
var _index := 0
var _clock := 0.0
var _camera := 0.0
var _tint: Color


func _init(id: String, limits: Vector2) -> void:
	_id = id
	_ends = limits
	_index = Sites.HALLS.keys().find(id)
	_tint = Sites.light(id)
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("season",_index)
	material.set_shader_parameter("wash",Sites.sky(id))
	if id=="zero":
		material.set_shader_parameter("eclipse",ECLIPSE)


func set_view(scroll: float, clock: float, hero_x: float, sequence = null, victory_age := -1) -> void:
	_player = hero_x
	_clock = clock
	_camera = roundf(scroll)
	material.set_shader_parameter("seconds",clock)
	if sequence!=null:
		var age: int = roundi(clock*30)-sequence.notice_tick
		var paid: bool = sequence.last_notice=="" and sequence.last_term!=""
		var spark := 1.-smoothstep(0,14,age) if paid else 0.
		var phase := 1.0 if sequence.sealed!=null else clampf(float(sequence.charge)/sequence.cost(),0,1)
		material.set_shader_parameter("spell",spark)
		material.set_shader_parameter("energy",phase)
		if _id=="zero":
			var lit := smoothstep(4,64,float(sequence.ledger.peak.depth))
			material.set_shader_parameter("summit",lit)
			material.set_shader_parameter("arrival",smoothstep(6,55,victory_age))
	queue_redraw()


func _draw() -> void:
	var left := -224.0-2*roundf((_camera-300)*.16)
	var art := Sites.plate(_id)
	draw_texture_rect(art,Rect2(left,0,1728,576),false)
	draw_texture_rect_region(art,Rect2(left,576,1728,-144),Rect2(0,216,864,72))
	_drift()
	if _id=="gauge":
		_clockwork()
	draw_texture_rect(Sites.bridge(_id),Rect2(-20-_camera,432,1920,288),false)

	_endpost(_ends.x-38)
	_endpost(_ends.y+38)


func _clockwork() -> void:
	var step := floori(_clock*Train.STEPS)
	for axle in range(Train.FIRST,Train.WIDTH,Train.PITCH):
		var x := -20-_camera+2*axle
		if x>1280 or x+2*Train.PITCH<0:
			continue
		for i in Train.PIVOTS.size():
			var cell := Train.cell(i,step+11*((axle-Train.FIRST)/Train.PITCH))
			var center := Vector2(x,432)+Vector2(Train.PIVOTS[i])*2.
			var frame := Rect2(center-Vector2.ONE*Train.CELL,Vector2(cell.size)*2.)
			if frame.end.x>0 and frame.position.x<1280:
				draw_texture_rect_region(Sites.CLOCKWORK,frame,Rect2(cell))


func _endpost(x: float) -> void:
	var pos := x-_camera
	if pos < -65 or pos > 1345:
		return
	var feet := Vector2(pos,516)
	var crown := feet-Vector2(0,202-Sites.CAPS[_index]*2)
	var color := Color(Sites.LAMPS[_index])
	var pulse := 1.0-smoothstep(38,196,absf(x-_player))
	Ground.draw_contact(self,feet,Vector2(77,13),.78)
	var src := Rect2(36*_index,0,36,104)
	draw_texture_rect_region(Sites.ENDS,Rect2(pos-36,314,72,208),src,_tint.lerp(Color.WHITE,.79))
	var power := .30+.13*sin(_clock*4.0)+pulse*.43
	Gleam.glow(self,crown,56+24*pulse,Color(color,power))
	if pulse>.01:
		Gleam.star(self,crown,10+18*pulse,Color(Gleam.IVORY,pulse))
		Ground.draw_pool(self,feet,57,color,pulse*.38)


func _drift() -> void:
	var sparks := _id in ["iron","kiln"]
	var leaves := _id=="blight"
	for i in 76:
		var depth := posmod(i*71,37)/36.0
		var age := (float(i)*75.21 + _clock * (8.0+depth*18.0))
		var y := fposmod(age,320.0)
		if sparks or _id=="vault":
			y = 320-y
		elif _id=="zero":
			y = fposmod(i*75.21+_clock*.7*depth,320.0)
		var wind := sin(i*17.0+_clock*(1.1+depth))*(16.0 if leaves else 6.0)
		var x := fposmod(i*237.3-_camera*(.15+depth*.22)+wind+_clock*depth*5.0,664.0)
		if _id=="zero":
			x = fposmod(i*237.3-_camera*(.08+depth*.09)+_clock*depth*.85,664.0)
		var point := Vector2(x-12,y-20).round()*2.0
		var fade := sin(y*PI/320.)*(.45+.28*sin(_clock*3.+i*15.1))
		var lit := Color(_tint,fade)
		if _id=="archive" and i%9==0:
			var tip := roundi(2*sin(_clock*3+i))*2
			var corner := point+Vector2(8,tip)
			var page := Color("ffdfa1",fade*.8)
			draw_colored_polygon(PackedVector2Array([point,corner,corner+Vector2(3,6),point+Vector2(1,6)]),page)
			draw_line(point,corner,Color("ffe6bf",fade),2)
		elif _id=="vault" and i%6==0:
			var ramp := Color(_tint,minf(.4,fade))
			draw_rect(Rect2(point,Vector2(4,2)),lit)
			draw_rect(Rect2(point+Vector2(-2,2),Vector2(2,4)),ramp)
			draw_rect(Rect2(point+Vector2(4,2),Vector2(2,4)),ramp)
			draw_rect(Rect2(point+Vector2(0,6),Vector2(4,2)),ramp)
		elif leaves and i%6==0:
			draw_rect(Rect2(point,Vector2(6,2)),Color("ff8244",fade))
			draw_rect(Rect2(point+Vector2(signf(wind)*2,-2),Vector2(4,2)),lit)
		else:
			draw_rect(Rect2(point,Vector2(2,4 if sparks and depth>.6 else 2)),lit)
			if _id in ["prism","gauge","zero"] and fade>.67:
				draw_rect(Rect2(point-Vector2(0,4),Vector2(2,10)),Color(_tint,.29))
				draw_rect(Rect2(point-Vector2(2,0),Vector2(6,2)),Color(_tint,.29))
