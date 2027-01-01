class_name SideActors
extends RefCounted
## The side_cast_v01 and northstar_v01 packers register bottom-center pivots.
## Movement uses elapsed seconds. A strike clock is signed relative to impact.
const CAST := preload("res://art/production/p1/side_cast_v01/cast.png")
const GIANTS := preload("res://art/production/p1/side_cast_v01/colossus.png")
const GUIDE := preload("res://src/presentation/art/art_sets.gd").NORTHSTAR_V01 + "/actions/"
const QUICK := preload(GUIDE+"snap.png")
const STRIDE := preload(GUIDE+"stride.png")
const TECHNIQUES := preload(GUIDE+"arts.png")
const RECOIL := preload(GUIDE+"recoil.png")
const REST := preload(GUIDE+"lookout.png")
const WANDER := preload(GUIDE+"wander.png")
const COURIER := preload(GUIDE+"courier.png")
const WINDSTEP := preload(GUIDE+"windstep.png")
const COUNTER := preload(GUIDE+"counter.png")
const FISTS := preload(GUIDE+"fists.png")
const FISTS_START := 19
const QUICK_START := 72
const VOLLEY_START := QUICK_START+6
const FROST_START := VOLLEY_START+3
const COUNTER_START := FROST_START+3
const SLIDE_START := COUNTER_START+9
const DASH_START := SLIDE_START+6
const RUN_START := DASH_START+6
const WALK_START := RUN_START+8
const REST_START := WALK_START+8
const RECOIL_START := REST_START+8
const CAST_TICKS := 9
const BODY := Vector2(224,160)
const GIANT := Vector2(544,352)
# Tips and drawn nock in each 224 x 160 cel. At native resolution some
# diagonal cords would otherwise be reduced to disconnected black specks.
const STRINGS := {
	12:[139,42,139,140],13:[136,30,153,112],14:[142,31,111,65,144,111],
	15:[147,30,105,66,146,109],16:[150,30,151,120],17:[155,46,139,130],
	72:[161,93,103,135],73:[141,63,129,96,137,130],74:[135,55,109,83,139,126],
	75:[142,49,145,126],76:[159,74,123,141],77:[161,94,102,135],
	78:[116,16,144,80],79:[113,16,94,62,140,85],80:[123,17,153,85],
	81:[150,60,149,135],82:[153,64,141,140],83:[151,62,143,135],
	10:[147,69,90,108],
	93:[155,80,136,138],94:[157,85,128,141],95:[134,83,137,125],
	96:[115,80,141,123],97:[152,88,131,139],98:[153,74,143,128],
	99:[166,83,127,135],100:[160,67,134,118],101:[168,70,127,126],
	102:[172,82,132,120],103:[157,86,128,128],104:[162,99,131,141],
	105:[157,60,119,128],106:[168,62,135,124],107:[170,57,136,121],108:[165,59,125,122],
	109:[158,62,120,128],110:[168,62,135,123],111:[172,59,136,121],112:[165,59,122,117],
	113:[142,60,119,113],114:[139,61,120,115],115:[138,58,124,112],116:[141,59,123,111],
	117:[142,60,122,113],118:[140,60,120,115],119:[140,58,124,112],120:[141,59,126,110],
	121:[136,71,117,125],122:[136,70,117,125],123:[136,71,117,125],124:[136,71,117,125],
	125:[137,68,115,120],126:[137,68,115,120],127:[137,68,115,120],128:[137,68,115,120],
	129:[137,38,137,125],130:[141,40,149,116],131:[171,70,143,141],
	132:[151,60,146,142],133:[172,105,129,146],
}
const RANGER_IDLE := 69
const BOSS := "threshold_colossus"
const AWAKENED := "threshold_colossus_awakened"
const LEADER := Vector2(320,224)
const LEADERS := {
	"melee_pursuer":preload(GUIDE+"briar.png"),
	"charging_raider":preload(GUIDE+"tusk.png"),
	"fan_ranged":preload(GUIDE+"prelate.png")
}
const COATS := [null,preload(GUIDE+"rime.png"),preload(GUIDE+"rust.png")]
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
			var beat := fposmod(t,6.8)
			if beat>=4.5 and beat<5.7:
				return REST_START+(3 if beat>=4.65 and beat<5.55 else 2)
			return REST_START+(1 if beat>=1.8 and beat<2.45 else 0)
		"watch":
			# Two uneven gusts. The boots stay planted through the gust.
			return REST_START+4+[0,0,1,2,3,2,1,0,0,0,1,2,1,0][posmod(floori(t*7),14)]
		"walk":
			return WALK_START+posmod(floori(t*18),8)
		"run":
			return RUN_START+posmod(floori(t*24),8)
		"guard":
			return 10
		"quick":
			# The final drawn string belongs to tick -1. The bow has
			# snapped back by the damaging tick even at point blank.
			var tick := roundi(t*30.0)
			var i := clampi(tick+5,0,10)
			return QUICK_START+[0,0,1,2,2,3,3,4,4,5,5][i]
		"volley":
			return VOLLEY_START+clampi(roundi(t*30.0)/2,0,2)
		"frost":
			return FROST_START+clampi(roundi(t*30.0)/2,0,2)
		"shoot":
			if t < 0:
				return 15 + clampi(roundi(t*30)+1,-3,0)
			return 16 if t < 0.08 else 17
		"dodge":
			return SLIDE_START+clampi(roundi(t*30.0),0,5)
		"dash":
			return DASH_START+clampi(roundi(t*30.0),0,5)
		"hurt":
			return RECOIL_START+[0,1,1,2,2][clampi(roundi(t*30.0),0,4)]
		"dead":
			# Continue out of the same recoil into a knee, then the fall.
			return RECOIL_START+clampi(floori(t*10.0),0,5)
	return RANGER_IDLE

static func _enemy(kind: String, pose: String, t: float) -> int:
	var base: int = ENEMY_BASE[kind]
	var next: int = COUNTER_START+(base-24)/3
	var tick := roundi(t*30.0)
	match pose:
		"walk":
			return base + [0,1,2,1][int(t*10)%4]
		"charge":
			return base + [5,1,2,0][int(t*18)%4]
		"brake":
			return next+1 if tick < 4 else next
		"strike":
			match kind:
				"melee_pursuer":
					if tick < -6:
						return base+3
					if tick < -3:
						return next
					if tick < 0:
						return base+4
				"charging_raider":
					if tick < -12:
						return next
					if tick < -6:
						return base+3
					if tick < 0:
						return base+4
				"fan_ranged":
					if tick < -17:
						return base+3
					if tick < -13:
						return base+4
					if tick < -CAST_TICKS:
						return next
			return base+5 if tick < 3 else next+1
		"hurt":
			return base + 7
		"dead":
			if tick < 3:
				return base+7
			return next+2 if tick < 6 else base+8
	if kind=="melee_pursuer":
		return 71 if fposmod(t,2.8)<2.1 else 30
	return base + 6

static func _boss(awake: bool, pose: String, t: float) -> int:
	var idle := 9 if awake else 18
	var brace := FISTS_START + (3 if awake else 0)
	var tick := roundi(t*30.0)
	match pose:
		"rise":
			# The hands on the parapet, then fists to the chest.
			if tick<2:
				return 4
			if tick<5:
				return brace+1
			if tick<9:
				return brace
			return idle
		"walk":
			return [0,1,2,1][int(t*4)%4]
		"slam":
			if tick < -14:
				return brace
			if tick < -2:
				return 12 if awake else 3
			if tick < 0 or tick in [5,6]:
				return brace+1
			if tick < 5:
				return 14 if awake else 4
			return brace
		"sweep":
			if tick < -13 or tick >= 6:
				return brace
			if tick < -1:
				return 10 if awake else 6
			if tick == -1:
				return 13 if awake else 7
			return brace+2
		"lane":
			if tick < -14 or tick >= 6:
				return brace
			if awake:
				return 10 if tick < 0 else 11
			return 5 if tick < 0 else 8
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
	if boss and frame>=FISTS_START:
		frame -= FISTS_START
		columns = 3
	elif not boss and frame>=RECOIL_START:
		frame -= RECOIL_START
		columns = 3
	elif not boss and frame>=RUN_START:
		frame = (frame-RUN_START)%8
		columns = 4
	elif not boss and frame>=SLIDE_START:
		frame -= SLIDE_START
		columns = 3
	elif not boss and frame>=COUNTER_START:
		frame -= COUNTER_START
		columns = 3
	elif not boss and frame>=QUICK_START:
		frame = (frame-QUICK_START)%6
		columns = 3
	return Rect2(Vector2(frame%columns,floori(float(frame)/columns))*cell,cell)

# Alternate sheets share the original action clocks. Three transitional
# poses follow the nine main cels on both the small and elite hunters.
static func leader_region(kind: String, frame: int, cell := LEADER) -> Rect2:
	var index: int = frame-ENEMY_BASE[kind]
	if frame==71:
		index = 6
	elif frame>=COUNTER_START:
		index = 9+(frame-COUNTER_START)%3
	var columns := 4 if cell==BODY else 3
	return Rect2(Vector2(index%columns,index/columns)*cell,cell)


# Identity stays stable when an adjacent actor dies. A hunter with
# the first spawn ID always wears the original crimson scarf.
static func coat_index(kind: String, elite: bool, actor_id: int) -> int:
	if kind!="melee_pursuer" or elite or actor_id<=0:
		return 0
	return (actor_id-1)%COATS.size()


# Gem centres measured from the planted foot, including the raised staff
# and release frame. Leave the spent staff dark during recovery.
const CRESCENT := {
	42:Vector2(17,-91),43:Vector2(21,-94),44:Vector2(18,-91),48:Vector2(18,-92),49:Vector2(-1,-93),
	45:Vector2(-1,-89),46:Vector2(-1,-99),90:Vector2(42,-91),47:Vector2(55,-55)}
const SUNSTONE := {
	42:Vector2(27,-126),43:Vector2(35,-129),44:Vector2(35,-128),48:Vector2(21,-125),49:Vector2(17,-128),
	45:Vector2(22,-129),46:Vector2(5,-135),90:Vector2(46,-131),47:Vector2(75,-75)}


static func staff_socket(frame: int, facing: int, elite: bool) -> Vector2:
	var tips := SUNSTONE if elite else CRESCENT
	return tips.get(frame,Vector2.ZERO)*Vector2(facing,1)


static func staff(ticks: int, facing: int, elite: bool) -> Vector2:
	return staff_socket(_enemy("fan_ranged","strike",ticks/30.0),facing,elite)


# Keep the actual tile and destination. A click can land on a foreleg,
# crown or staff outside the forgiving body target, even when mirrored.
class Silhouette:
	# One bit per texel. A texture is read once on the first close click.
	static var _masks := {}
	var id: int
	var sheet: Texture2D
	var source: Rect2
	var destination: Rect2

	func contains(point: Vector2) -> bool:
		var local := point-destination.position
		var size := destination.size.abs()
		if not Rect2(Vector2.ZERO,size).has_point(local):
			return false
		var sample := (local*source.size/size).floor()
		if destination.size.x<0:
			sample.x = source.size.x-1-sample.x
		sample += source.position
		var key := sheet.resource_path
		if not _masks.has(key):
			var mask := BitMap.new()
			mask.create_from_image_alpha(sheet.get_image(),0.4)
			_masks[key] = mask
		var pixels: BitMap = _masks[key]
		return pixels.get_bit(int(sample.x),int(sample.y))


static func draw(canvas: CanvasItem, kind: String, feet: Vector2, height: float, facing: int,
		pose: String, seconds: float, flash := 0.0, opacity := 1.0, tint := Color.WHITE,
		elite := false, pick: Silhouette = null, actor_id := 0) -> void:
	var coat := coat_index(kind,elite,actor_id)
	# Stagger only the strides. Strike and recovery stay on the simulation clock.
	if coat!=0 and pose=="walk":
		seconds += coat*0.1
	var frame := frame_index(kind,pose,seconds)
	if frame < 0:
		return
	var boss := kind == BOSS or kind == AWAKENED
	var reference := 285.0 if boss else (114.0 if kind=="ranger" else (96.0 if RESIDENTS.has(kind) else 101.0))
	var leader := elite and LEADERS.has(kind)
	var factor := height/(139.0 if leader else reference)
	var src := leader_region(kind,frame) if leader else region(frame,boss)
	if coat!=0:
		src = leader_region(kind,frame,BODY)
	var w := roundf(src.size.x*factor)
	var h := roundf(src.size.y*factor)
	var dest := Rect2((feet-Vector2(w*0.5,h-roundf(8*factor))).round(),Vector2(w,h))
	var faces_right := kind == "ranger" or kind == "taren" or (boss and frame==18)
	if faces_right != (facing >= 0):
		dest.size.x *= -1
	var boost := 1.0+clampf(flash,0.0,1.0)*1.6
	if kind=="ranger" and STRINGS.has(frame):
		_cord(canvas,feet,frame,facing,factor,opacity)
	var sheet := GIANTS if boss else CAST
	if leader:
		sheet = LEADERS[kind]
	elif coat!=0:
		sheet = COATS[coat]
	elif boss and frame>=FISTS_START:
		sheet = FISTS
	elif not boss and frame>=RECOIL_START:
		sheet = RECOIL
	elif not boss and frame>=REST_START:
		sheet = REST
	elif not boss and frame>=RUN_START:
		sheet = WANDER if frame>=WALK_START else COURIER
	elif not boss and frame>=SLIDE_START:
		sheet = WINDSTEP
	elif not boss and frame>=COUNTER_START:
		sheet = COUNTER
	elif not boss and frame>=QUICK_START:
		sheet = QUICK if frame<VOLLEY_START else TECHNIQUES
	canvas.draw_texture_rect_region(sheet,dest,src,tint*Color(boost,boost,boost,opacity))
	if pick!=null:
		pick.sheet = sheet
		pick.source = src
		pick.destination = dest


# The shooting arm follows the arrow clock and the boots track the distance
# underfoot. Pivot below the belt. All pieces use native pixels in both views.
const BELT := [88,90,94,85,89,90,94,86]


# Screen-pixel offset at release, positive up from the foot pivot.
static func release_offset(quick: bool, running: bool, stride: float) -> Vector2:
	if quick:
		return Vector2(47,68)
	var bob: int = BELT[posmod(floori(stride*8.0),8)]-91 if running else 0
	return Vector2(55,81-bob)


static func running_shot(c: CanvasItem, feet: Vector2, facing: int, seconds: float,
		stride: float, flash: float, pose := "shoot") -> void:
	var phase := posmod(floori(stride*8.0),8)
	var hip: int = BELT[phase]
	var bob := hip-91
	var base := feet.round()
	var frame := _ranger(pose,seconds)
	_cord(c,base+Vector2(0,bob),frame,facing,1.0,1.0)
	var src := region(frame)
	var light := 1.0+flash*1.6
	var color := Color(light,light,light)
	var lower := Rect2(Vector2(phase%4,phase/4)*BODY,BODY)
	# Behind the cloak the near foot can extend forwards during flight. Keep
	# that toe, clearing just the outside tip of the moving sheet's old bow.
	_piece(c,STRIDE,base,facing,0,lower,Rect2(0,hip+2,147,20),color)
	_piece(c,STRIDE,base,facing,0,lower,Rect2(0,hip+22,224,138-hip),color)
	var atlas := TECHNIQUES if pose=="volley" else CAST
	_piece(c,atlas,base,facing,bob,src,Rect2(0,0,224,96),color)
	_piece(c,atlas,base,facing,bob,src,running_tip(frame),color)
	_piece(c,atlas,base,facing,bob,src,Rect2(84,96,42,12),color)


# At the start and end of the draw the bow rests near the shin. These
# cuts include the hooked ends and leave the old standing boot behind.
static func running_tip(frame: int) -> Rect2:
	if frame==12:
		return Rect2(137,96,87,49)
	if frame==17:
		return Rect2(139,96,85,35)
	return Rect2(143,96,81,42)


static func _piece(c: CanvasItem, atlas: Texture2D, base: Vector2, facing: int, bob: int,
		src: Rect2, cut: Rect2, color: Color) -> void:
	var offset := cut.position - Vector2(112,152-bob)
	if facing < 0:
		offset.x = -offset.x - cut.size.x
	c.draw_texture_rect_region(atlas,Rect2(base+offset,cut.size*Vector2(facing,1)),
		Rect2(src.position+cut.position,cut.size),color)


static func _cord(c: CanvasItem, feet: Vector2, frame: int, facing: int, scale: float, opacity: float) -> void:
	var points: Array = STRINGS[frame]
	var last := Vector2.ZERO
	for i in range(0,points.size(),2):
		# Use the centre of the source texel. Mirroring an edge would
		# put every west-facing string a full pixel beyond the bow.
		var offset := Vector2((points[i]-111.5)*facing,points[i+1]-151.5)
		var p := (feet.round()+offset*scale).floor()+Vector2(0.5,0.5)
		if i!=0:
			c.draw_line(last,p,Color(Color("221627"),opacity*0.80),1.0)
		last = p
