extends Control
## A silent, slowed example made from the actual poses and field effects.
## This strip never owns an encounter or advances the player's simulation.
const Landscape := preload("res://src/presentation/side_terrain/landscape.gd")
const Road := preload("res://src/presentation/road_surface.gd")
const Actors := preload("res://src/presentation/side_actors.gd")
const Ground := preload("res://src/presentation/grounding_effects.gd")
const Threats := preload("res://src/presentation/side_combat/threats.gd")
const Motion := preload("res://src/presentation/side_combat/movement_vfx.gd")
const Flight := preload("res://src/presentation/side_combat/flight.gd")
const Splinters := preload("res://src/presentation/side_combat/splinters.gd")
const Fx := preload("res://src/presentation/side_combat_fx.gd")
const Skills := preload("res://src/content/ranger_skill_rules.gd")

const LOOP := 3.6
const WIDTH := 598.0
const FLOOR_Y := 515.0
var action := ""
var _plane := Node2D.new()
var elapsed := 0.33:
	set(value):
		elapsed = value
		_plane.queue_redraw()


func _init() -> void:
	name = "FieldExample"
	custom_minimum_size.y = 174
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	add_child(_plane)
	_plane.draw.connect(_paint)
	resized.connect(_place)
	visibility_changed.connect(_sync)


func _sync() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	elapsed = fposmod(elapsed + delta, LOOP)


func _place() -> void:
	if action == "" or size.x < 1.0:
		return
	var factor := minf(1.0, size.x / WIDTH)
	var shift := Vector2(roundf(0.5 * (size.x - WIDTH * factor)), roundf(size.y - (FLOOR_Y + 26) * factor))
	_plane.position = shift
	_plane.scale = Vector2.ONE * factor
	_plane.queue_redraw()


func _paint() -> void:
	var frost := action == "frost"
	var region := 1 if frost else 0
	_plane.draw_texture_rect(Landscape.SKY[region],Rect2(-536,132,1728,720),false,Color("93a1af"))
	Road.draw(_plane, Landscape.LAYOUTS[region], 670.0)
	_plane.draw_rect(Rect2(-128, 270, 860, 300), Color("0c162946"))
	var t := elapsed - 0.62
	var ranger := Vector2(104, FLOOR_Y)
	var target := Vector2(392, FLOOR_Y)
	if action in ["walk","west"]:
		var direction := -1 if action == "west" else 1
		var start := WIDTH - ranger.x if direction < 0 else ranger.x
		var progress := clampf(t / 1.82,0.0,1.0)
		var pos := Vector2(roundf(start+direction*progress*216.0),FLOOR_Y)
		_shadow(pos)
		var in_motion := progress > 0.0 and progress < 1.0
		Actors.draw(_plane,"ranger",pos,114,direction,"walk" if in_motion else "watch",elapsed)
	elif action == "dash" or action == "basic_dodge":
		_motion(ranger,t)
	else:
		_attack(ranger,target,t)
	# A gentle fade lets the Ranger return to position without a visual snap.
	var fade := 1.0 - smoothstep(0.0, 0.32, minf(elapsed, LOOP - elapsed))
	_plane.draw_rect(Rect2(-_plane.position / _plane.scale, size / _plane.scale),Color(Color("081321"),fade * 0.92))
	_plane.draw_rect(Rect2(-_plane.position / _plane.scale,Vector2(size.x/_plane.scale.x,1)),Color("947349"))
	_plane.draw_rect(Rect2((Vector2(0,size.y-1)-_plane.position) / _plane.scale,Vector2(size.x/_plane.scale.x,1)),Color("745332"))


func _shadow(at: Vector2) -> void:
	Ground.draw_contact(_plane, at, Vector2(102,21), 0.72)


func _motion(start: Vector2, t: float) -> void:
	var protected := action == "basic_dodge"
	var distance := Skills.DODGE_SPEED * Skills.DODGE_DURATION_TICKS / Skills.TICKS_PER_SECOND if protected else Skills.DASH_TOTAL_DISTANCE
	var u := clampf(t / (0.70 if protected else 0.84), 0.0, 1.0)
	var pos := start + Vector2(roundf(u * distance * 2.0), 0)
	var active := u > 0 and u < 1
	var pose := "dodge" if protected else "dash"
	_shadow(pos)
	if protected:
		# An oncoming arrow passes the Ranger inside the protected frames.
		var age := (t + 0.32) / 1.3
		if age > 0 and age < 1:
			Flight.fan(_plane, Vector2(WIDTH + 8, FLOOR_Y-51), Vector2(-66, FLOOR_Y-51), age, 8.0)
	if active:
		for step in [2,1]:
			var v: float = u - step * 0.097
			if v < 0:
				continue
			var old := start + Vector2(roundf(v * distance * 2.0), 0)
			Actors.draw(_plane,"ranger",old,114,1,pose,v/6.0,0.0,0.23/step)
		if not protected:
			Motion.dash(_plane,pos,1,u,pos.x-start.x)
	Actors.draw(_plane,"ranger",pos,114,1,pose if active else "watch",u/6.0 if active else elapsed)
	if active and protected:
		Motion.dodge(_plane,pos,1,u)
	if protected:
		# Solve the crossing in the slowed example. One contact, one
		# pair of hands on the warning strip, one active Dodge window.
		var speed := (WIDTH+74.)/1.30
		var due := (WIDTH+8.-speed*.32-start.x)/(speed+2.*distance/.70)
		if t<=due:
			var crossing := start.x+2.*distance*due/.70
			Threats.dodge_example(_plane,Vector2(start.x+66.,FLOOR_Y+7),
				roundf(crossing-start.x-21.),(t+.62)/(due+.62),due-t<=.7)


func _attack(ranger: Vector2, target: Vector2, t: float) -> void:
	var frost := action == "frost"
	var volley := action == "volley"
	var mark := action == "hunter_mark"
	var firing := action == "piercing_arrow"
	var u := t / 1.2
	var contact := 0.84 if firing else (0.53 if volley else 0.28)
	var impact := t - contact
	var hit := not mark and impact >= 0.0 and impact < 0.36
	var animation := "watch"
	var sample := elapsed
	if frost or volley:
		if frost:
			ranger.x = WIDTH * 0.5
			target.x = ranger.x + 163
			if u >= 0 and u <= 1:
				Splinters.frost(_plane,ranger,Skills.TECHNIQUES.frost.radius*2.0,u,10)
		if u >= 0 and u < 0.58:
			animation = action
			sample = u * 0.32
	elif firing and t >= -0.4 and t <= 0.43:
		animation = "shoot"
		sample = t * 0.4
	_shadow(ranger)
	Actors.draw(_plane,"ranger",ranger,114,1,animation,sample)
	var foes := [target]
	if volley:
		foes.append(target+Vector2(112,0))
	if frost:
		foes.append(target-Vector2(334,0))
	for foe: Vector2 in foes:
		_shadow(foe)
		var frozen := frost and impact >= 0 and t < 2.22
		var pose := "hurt" if hit or frozen else "idle"
		var flash := maxf(0.0, 0.5 - impact * 2.1) if hit else 0.0
		Actors.draw(_plane,"melee_pursuer",foe,101,-1 if foe.x > ranger.x else 1,pose,elapsed,flash)
		if frozen:
			Splinters.frozen(_plane,foe,101,(2.22-t)/1.94,5)
	if mark and t >= 0 and t < 2.46:
		Flight.mark(_plane,target,101,1.0-t/2.46,t)
	if volley and u >= 0 and u <= 1:
		Fx.volley(_plane,target,Skills.TECHNIQUES.volley.radius*2.0,u,2,54,1)
	if firing:
		var tip := target - Vector2(0,52)
		if t >= 0 and t < contact:
			Flight.arrow(_plane,ranger+Vector2(49,-65),tip,t/contact,1,false,1,roundi(t*30),true)
		elif impact >= 0 and impact <= 0.64:
			Fx.arrow_hit(_plane,tip,1,1,false,impact/0.64,2)
