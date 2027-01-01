extends SceneTree

const Cast := preload("res://src/presentation/side_actors.gd")
const Gear := preload("res://src/presentation/side_gear.gd")
var failures: Array[String] = []

func _initialize() -> void:
	var body := Cast.CAST.get_image()
	var boss := Cast.GIANTS.get_image()
	for i in 72:
		_check_frame(body, i, false)
	for i in 19:
		_check_frame(boss, i, true)
	var seen := {}
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/early_items.json"))
	for item in items.base_items:
		var icon := Gear.icon(item.id)
		if icon == null or icon != Gear.icon("equipment."+item.id) or seen.has(icon.region):
			failures.append("Missing or reused item "+item.id)
			continue
		seen[icon.region] = true
		if not icon.atlas.get_image().get_region(Rect2i(icon.region)).get_used_rect().has_area():
			failures.append("Blank icon "+item.id)
	if Gear.icon("equipment_slot.main_hand") != null or Gear.icon("unknown") != null:
		failures.append("Non-equipment inherited a gear cell")
	for id in ["mira","leia","oren","iven","taren"]:
		var frames := {}
		for i in 60:
			frames[Cast.frame_index(id,"idle",i/10.0)] = true
		if frames.size()<3 or frames.has(-1):
			failures.append("Missing resident work poses "+id)
	_expect_frame("ranger","town",0,Cast.REST_START)
	var rest := Cast.REST.get_image()
	var poses := {}
	for i in 210:
		for stance in ["town","watch"]:
			poses[Cast.frame_index("ranger",stance,i/30.0)] = true
	for i in 8:
		var index := Cast.REST_START+i
		var cell := rest.get_region(Rect2i(Cast.region(index)))
		if not poses.has(index) or cell.get_used_rect().end.y!=152:
			failures.append("Missing or floating idle pose %d" % i)
	_expect_frame("ranger","guard",0,10)
	for i in 6:
		_check_frame(Cast.QUICK.get_image(),Cast.QUICK_START+i,false)
		_check_frame(Cast.TECHNIQUES.get_image(),Cast.VOLLEY_START+i,false)
	_expect_frame("ranger","quick",-1,Cast.QUICK_START+2)
	_expect_frame("ranger","quick",0,Cast.QUICK_START+3)
	_expect_frame("ranger","quick",4,Cast.QUICK_START+5)
	_expect_frame("ranger","volley",2,Cast.VOLLEY_START+1)
	_expect_frame("ranger","frost",2,Cast.FROST_START+1)
	_expect_frame("ranger","shoot",-1,15)
	_expect_frame("ranger","shoot",0,16)
	for i in 6:
		_check_frame(Cast.RECOIL.get_image(),Cast.RECOIL_START+i,false)
		_expect_frame("ranger","dead",i*3,Cast.RECOIL_START+i)
	for i in 5:
		_expect_frame("ranger","hurt",i,Cast.RECOIL_START+[0,1,1,2,2][i])
	_expect_frame("ranger","dead",18,Cast.RECOIL_START+5)
	var move_sheet := Cast.WINDSTEP.get_image()
	for i in 12:
		var pose := "dodge" if i<6 else "dash"
		var code := Cast.SLIDE_START+i
		_expect_frame("ranger",pose,i%6,code)
		if i in [8,9]:
			var used := move_sheet.get_region(Rect2i(Cast.region(code))).get_used_rect()
			if used.size.x<90 or used.end.y>136:
				failures.append("Dash needs a clear airborne pose")
		else:
			_check_frame(move_sheet,code,false)
	var counter := Cast.COUNTER.get_image()
	for i in 9:
		_check_frame(counter,Cast.COUNTER_START+i,false)
	_expect_frame("melee_pursuer","strike",-5,84)
	_expect_frame("melee_pursuer","strike",4,85)
	_expect_frame("melee_pursuer","dead",4,86)
	_expect_frame("charging_raider","strike",-16,87)
	_expect_frame("charging_raider","charge",0,38)
	_expect_frame("charging_raider","brake",1,88)
	_expect_frame("charging_raider","dead",5,89)
	_expect_frame("fan_ranged","strike",-Cast.CAST_TICKS-1,90)
	_expect_frame("fan_ranged","strike",-Cast.CAST_TICKS,47)
	_expect_frame("fan_ranged","strike",4,91)
	_expect_frame("fan_ranged","dead",3,92)
	_expect_frame("fan_ranged","strike",0,47)
	_expect_frame("melee_pursuer","strike",-1,28)
	_expect_frame("melee_pursuer","strike",0,29)
	var hands := Cast.FISTS.get_image()
	for i in 6:
		_check_frame(hands,Cast.FISTS_START+i,true)
	_expect_frame(Cast.BOSS,"slam",-19,19)
	_expect_frame(Cast.BOSS,"slam",-3,3)
	_expect_frame(Cast.BOSS,"slam",-1,20)
	_expect_frame(Cast.BOSS,"slam",0,4)
	_expect_frame(Cast.BOSS,"sweep",-1,7)
	_expect_frame(Cast.BOSS,"sweep",0,21)
	_expect_frame(Cast.AWAKENED,"slam",-1,23)
	_expect_frame(Cast.AWAKENED,"slam",0,14)
	_expect_frame(Cast.AWAKENED,"sweep",-1,13)
	_expect_frame(Cast.AWAKENED,"sweep",0,24)
	_expect_frame(Cast.AWAKENED,"sweep",6,22)
	_expect_frame(Cast.AWAKENED,"lane",0,11)
	_expect_frame(Cast.AWAKENED,"dead",12,17)
	_check_leaders()
	_check_hunters()
	_check_stride()
	_check_strings()
	for msg in failures:
		printerr("- ",msg)
	print("PASS test_side_cast.gd" if failures.is_empty() else "FAIL test_side_cast.gd")
	quit(0 if failures.is_empty() else 1)

func _check_frame(image: Image, frame: int, giant: bool) -> void:
	var rect := Rect2i(Cast.region(frame,giant))
	if not Rect2i(Vector2i.ZERO,image.get_size()).encloses(rect):
		failures.append("Outside atlas "+str(frame))
		return
	var used := image.get_region(rect).get_used_rect()
	var floor_gap := rect.size.y-used.end.y
	if used.size.x < 20 or used.size.y < 25 or floor_gap < 8 or floor_gap > 13:
		failures.append("Empty or ungrounded frame %d at %s" % [frame,used])

func _expect_frame(kind: String, pose: String, ticks: int, expected: int) -> void:
	if Cast.frame_index(kind,pose,ticks/30.0) != expected:
		failures.append("%s %s at tick %d" % [kind,pose,ticks])


func _check_leaders() -> void:
	for kind in Cast.ENEMY_BASE.keys():
		var leader: Texture2D = Cast.LEADERS[kind]
		var image := leader.get_image()
		var origins := {}
		for i in 12:
			var base: int = Cast.ENEMY_BASE[kind]
			var frame := base+i if i<9 else Cast.COUNTER_START+(base-24)/3+i-9
			var tile := Rect2i(Cast.leader_region(kind,frame))
			var used := image.get_region(tile).get_used_rect()
			var gap := tile.size.y-used.end.y
			if origins.has(tile.position) or gap<8 or gap>22 or used.size.y<55 or used.size.x<55:
				failures.append("Unregistered elite pose %s %d" % [kind,i])
			origins[tile.position] = true
	for elite in [false,true]:
		var pick := Cast.Silhouette.new()
		pick.sheet = Cast.LEADERS.fan_ranged if elite else Cast.CAST
		pick.source = Cast.leader_region("fan_ranged",47) if elite else Cast.region(47)
		var size := pick.source.size
		for d in [-1,1]:
			var base := Vector2(500,515)
			pick.destination = Rect2(base-Vector2(size.x*0.5,size.y-8),size*Vector2(-d,1))
			var gem := base+Cast.staff(-Cast.CAST_TICKS,d,elite)
			if not pick.contains(gem) or pick.contains(pick.destination.position) or pick.contains(base+Vector2(0,18)):
				failures.append("Staff tip and alpha target disagree, elite=%s facing=%d" % [elite,d])
			for frame in [42,43,44,45,46,47,48,49,90]:
				pick.sheet = Cast.LEADERS.fan_ranged if elite else (Cast.COUNTER if frame==90 else Cast.CAST)
				pick.source = Cast.leader_region("fan_ranged",frame) if elite else Cast.region(frame)
				var socket := base+Cast.staff_socket(frame,d,elite)
				if not pick.contains(socket):
					failures.append("Unlit socket %d on %s facing %d" % [frame,elite,d])
			pick.sheet = Cast.LEADERS.fan_ranged if elite else Cast.CAST
			pick.source = Cast.leader_region("fan_ranged",47) if elite else Cast.region(47)


func _check_strings() -> void:
	# The draw uses authored bow tips. Test the registered cells in the
	# imported sheets, including the smaller cut on a running shot.
	var sheets := {10:[Cast.CAST,1],12:[Cast.CAST,6],Cast.QUICK_START:[Cast.QUICK,6],
		Cast.VOLLEY_START:[Cast.TECHNIQUES,6],Cast.SLIDE_START:[Cast.WINDSTEP,12],
		Cast.RUN_START:[Cast.COURIER,8],Cast.WALK_START:[Cast.WANDER,8],
		Cast.REST_START:[Cast.REST,8],Cast.RECOIL_START:[Cast.RECOIL,5]}
	for base: int in sheets:
		var atlas: Image = sheets[base][0].get_image()
		for index: int in sheets[base][1]:
			var cel := base+index
			var points: Array = Cast.STRINGS.get(cel,[])
			if points.size() not in [4,6]:
				failures.append("Missing bowstring %d" % cel)
				continue
			var tile := Rect2i(Cast.region(cel))
			for i in range(0,points.size(),2):
				var point := Vector2i(points[i],points[i+1])
				if not tile.has_point(tile.position+point) or atlas.get_pixelv(tile.position+point).a<0.4:
					failures.append("Unattached bowstring on frame %d at %s" % [cel,point])
				if base==12 and point.y>=96 and not Cast.running_tip(cel).has_point(point):
					failures.append("Running draw lost the bow tip for frame %d" % cel)


func _check_stride() -> void:
	var run := Cast.COURIER.get_image()
	var walk := Cast.WANDER.get_image()
	var draw := Cast.STRIDE.get_image()
	for i in 8:
		var walking := Cast.frame_index("ranger","walk",(i+0.5)/18.0)
		var running := Cast.frame_index("ranger","run",(i+0.5)/24.0)
		if walking!=Cast.WALK_START+i or running!=Cast.RUN_START+i:
			failures.append("Wrong gait cel %d" % i)
		_check_frame(walk,walking,false)
		var present := Rect2i(Cast.region(running))
		var next := Rect2i(Cast.region(Cast.RUN_START+((i+1)%8)))
		var run_gap := 160-run.get_region(present).get_used_rect().end.y
		var draw_gap := 160-draw.get_region(next).get_used_rect().end.y
		if absi(run_gap-draw_gap)>4 or ((i%4==3)!=(run_gap>18)):
			failures.append("Raising the bow changed the planted foot at %d" % i)

func _check_hunters() -> void:
	var paths := {}
	for id in range(1,7):
		var kind := "melee_pursuer"
		var coat := Cast.coat_index(kind,false,id)
		if coat!=(id-1)%3 or Cast.coat_index(kind,true,id)!=0 or Cast.coat_index("fan_ranged",false,id)!=0:
			failures.append("Hunter coat changed the role or elite at %d" % id)
		if id>3 or coat==0:
			continue
		var sheet: Texture2D = Cast.COATS[coat]
		var atlas := sheet.get_image()
		if paths.has(sheet.resource_path) or atlas.get_size()!=Vector2i(896,480):
			failures.append("Coat shares the dash lighting or another costume")
		paths[sheet.resource_path] = true
		var origins := {}
		for i in 12:
			var index := 24+i if i<9 else Cast.COUNTER_START+i-9
			var rect := Rect2i(Cast.leader_region(kind,index,Cast.BODY))
			var shape := atlas.get_region(rect).get_used_rect()
			var gap := rect.size.y-shape.end.y
			if origins.has(rect.position) or gap<8 or gap>13 or shape.size.x<60 or shape.size.y<40:
				failures.append("Hunter %d missing stance %d" % [id,i])
			origins[rect.position] = true
		if Cast.leader_region(kind,71,Cast.BODY)!=Cast.leader_region(kind,30,Cast.BODY):
			failures.append("Waiting hunter uses a different species")
	if paths.size()!=2:
		failures.append("Both hunter coats expected")
