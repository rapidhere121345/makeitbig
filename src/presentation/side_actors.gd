class_name SideActors
extends RefCounted
## Source pivots are registered at the bottom center by side_cast_v01/pack.gd.
## Movement uses elapsed seconds. A strike clock is signed relative to impact.
const CAST := preload("res://art/production/p1/side_cast_v01/cast.png")
const GIANTS := preload("res://art/production/p1/side_cast_v01/colossus.png")
const BODY := Vector2(224,160)
const GIANT := Vector2(544,352)
const RANGER_IDLE := 69
const BOSS := "threshold_colossus"
const AWAKENED := "threshold_colossus_awakened"
const ENEMY_BASE := {"melee_pursuer":24, "charging_raider":33, "fan_ranged":42}
const RESIDENTS := {
	"mira":[70,70,70,52,53,53,52,54,54,52,51,51],
	"leia":[55,55,55,56,57,57,58,58,57,56],
	"oren":[59,59,60,61,61,60,62,62,62,60],
	"taren":[63,63,63,64,64,63,65,65],
	"iven":[66,66,67,67,67,68,67,67],
}

static func _ranger(pose: String, t: float) -> int:
	match pose:
		"town":
			return 9 if fposmod(t,5.2) > 4.5 else 8
		"walk":
			return int(t*9) % 4
		"run":
			return 4 + int(t*12) % 4
		"guard":
			return 10
		"quick":
			return 11 if t < 0 else 10
		"shoot":
			if t < 0:
				return 15 + clampi(roundi(t*30)+1,-3,0)
			return 16 if t < 0.08 else 17
		"dodge":
			return 19 if t >= 0.05 else 18
		"hurt":
			return 20
		"dead":
			return 20 + clampi(int(t*8.0),0,3)
	return RANGER_IDLE

static func _enemy(kind: String, pose: String, t: float) -> int:
	var base: int = ENEMY_BASE[kind]
	match pose:
		"walk":
			return base + [0,1,2,1][int(t*10)%4]
		"charge":
			return base + [5,1,2,0][int(t*18)%4]
		"strike":
			if t < 0:
				return base + (3 if t < -0.17 else 4)
			return base + (5 if t < 0.14 else 3)
		"hurt":
			return base + 7
		"dead":
			return base + (7 if t < 0.10 else 8)
	if kind=="melee_pursuer":
		return 71 if fposmod(t,2.8)<2.1 else 30
	return base + 6

static func _boss(awake: bool, pose: String, t: float) -> int:
	var idle := 9 if awake else 18
	match pose:
		"walk":
			if awake:
				return [9,10,9,11][int(t*4)%4]
			return [0,1,2,1][int(t*4)%4]
		"slam":
			if t < 0:
				return 12 if awake else 3
			if t < 0.19:
				return 14 if awake else 4
			return 9 if awake else 5
		"sweep":
			if t < 0:
				return 10 if awake else 6
			if t < 0.19:
				return 13 if awake else 7
			return 9 if awake else 8
		"lane":
			if awake:
				return 10 if t < 0 else 11
			return 5 if t < 0 else 8
		"dead":
			return 15 + clampi(int(t*5.5),0,2)
	return idle

static func frame_index(kind: String, pose: String, seconds: float) -> int:
	if kind == "ranger":
		return _ranger(pose,seconds)
	if ENEMY_BASE.has(kind):
		return _enemy(kind,pose,seconds)
	if kind == BOSS or kind == AWAKENED:
		return _boss(kind == AWAKENED,pose,seconds)
	if RESIDENTS.has(kind):
		var work: Array = RESIDENTS[kind]
		return work[int(seconds*2.6)%work.size()]
	return -1

static func region(frame: int, boss := false) -> Rect2:
	var cell := GIANT if boss else BODY
	var columns := 4 if boss else 8
	return Rect2(Vector2(frame%columns,floori(float(frame)/columns))*cell,cell)

static func draw(canvas: CanvasItem, kind: String, feet: Vector2, height: float, facing: int,
		pose: String, seconds: float, flash := 0.0, opacity := 1.0, tint := Color.WHITE) -> void:
	var frame := frame_index(kind,pose,seconds)
	if frame < 0:
		return
	var boss := kind == BOSS or kind == AWAKENED
	var reference := 285.0 if boss else (114.0 if kind=="ranger" else (96.0 if RESIDENTS.has(kind) else 101.0))
	var factor := height/reference
	var src := region(frame,boss)
	var w := roundf(src.size.x*factor)
	var h := roundf(src.size.y*factor)
	var dest := Rect2((feet-Vector2(w*0.5,h-roundf(8*factor))).round(),Vector2(w,h))
	var faces_right := kind == "ranger" or kind == "taren" or (boss and frame==18)
	if faces_right != (facing >= 0):
		dest.size.x *= -1
	var boost := 1.0+clampf(flash,0.0,1.0)*1.6
	canvas.draw_texture_rect_region(GIANTS if boss else CAST,dest,src,tint*Color(boost,boost,boost,opacity))
