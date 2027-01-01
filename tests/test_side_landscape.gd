extends SceneTree
## All five routes share one level walk surface. The sky can never wrap at a
## seam, whether the player retreats, crosses a province or plays the Spire.
const Panorama := preload("res://src/presentation/side_terrain/landscape.gd")
const Stamps := preload("res://src/presentation/side_terrain/landmarks.gd")
const Surface := preload("res://src/presentation/road_surface.gd")
const Field := preload("res://src/presentation/side_field.gd")
var failures: Array[String] = []


func _initialize() -> void:
	for gap in range(0,321):
		var offset := Field.duel_lead(gap)
		if offset != -Field.duel_lead(-gap) or offset < 0 or offset > 256:
			failures.append("Asymmetric or clipped boss camera at %d" % gap)
		if 640 + gap*2 - offset > 1024 or offset-Field.duel_lead(gap-1)>2.0:
			failures.append("Clipped guardian or jumping camera at %d" % gap)
	for i in Panorama.LAYOUTS.size():
		_region(i)
	_stretches()
	_threshold()
	var sites: Array = Stamps.SHEETS.duplicate()
	var wheelhouse: Texture2D = Panorama.Waystations.MACHINERY
	if wheelhouse.get_size()!=Vector2(768,384):
		failures.append("Wrong machinery atlas size")
	sites.append(Panorama.Waystations.WORKS)
	for atlas in sites:
		var source: Image = atlas.get_image()
		var span := 96 if atlas==Panorama.Waystations.WORKS else 192
		if atlas.get_size()!=Vector2.ONE*span*3:
			failures.append("Wrong prop atlas size for "+atlas.resource_path)
			continue
		for i in 9:
			var tile := Rect2i((i%3)*span,(i/3)*span,span,span)
			var used: Rect2i = source.get_region(tile).get_used_rect()
			if used.end.y<span-7 or mini(used.size.x,used.size.y)<span/5:
				failures.append("Missing or floating prop %s / %d" % [atlas.resource_path,i])
	for message in failures:
		printerr(message)
	print("PASS test_side_landscape.gd" if failures.is_empty() else "FAIL test_side_landscape.gd")
	quit(0 if failures.is_empty() else 1)


func _threshold() -> void:
	if Panorama.eclipse_at(315,-1,-1)!=Vector2.ZERO:
		failures.append("The eclipse should stay dark before phase two")
	var previous := Vector2.ZERO
	for tick in range(91,183):
		var light := Panorama.eclipse_at(tick,94,140)
		if light.y<previous.y or light.x<0 or light.x+light.y>1.00001:
			failures.append("Threshold lighting lost phase order")
		if light.distance_to(previous)>0.1:
			failures.append("Hard cut in the eclipse")
		if tick==133 and light!=Vector2.RIGHT:
			failures.append("Colossus awakening missing")
		previous = light
	if previous!=Vector2.DOWN or Panorama.eclipse_at(33,-1,7)!=Vector2.DOWN:
		failures.append("Gate remains dark after a lethal hit")


func _stretches() -> void:
	var placed := {}
	for route in Stamps.STRETCHES:
		if route.size()!=Panorama.LAYOUTS.size() or not route.back().is_empty():
			failures.append("Cluttered boss vista or missing region")
			continue
		for section in route:
			var previous := -1
			for item in section:
				if item[0]<=previous or item[0]>=Stamps.MILES or absi(item[2])>528:
					failures.append("A roadside landmark lies outside its drawing range")
				previous = item[0]
				placed[item[1]] = true
	for prop in range(Stamps.SPRUCE,Stamps.ASH+1):
		if not placed.has(prop):
			failures.append("Unplaced roadside detail %d" % prop)


func _region(i: int) -> void:
	var key: String = Panorama.LAYOUTS[i]
	var sky: Texture2D = Panorama.SKY[i]
	var prev := -1.0
	for step in range(-2048,32000,35):
		var offset := Panorama.horizon(i,step)
		# A 35 px step at full speed moves the far atlas by at most one texel.
		if offset<0 or offset+1280>sky.get_width()*2 or offset<prev or (prev>=0 and offset-prev>2):
			failures.append("Camera at %d would wrap or jump in %s" % [step,key])
			break
		prev = offset
	var strip: Image = Surface.SURFACES[key].get_image()
	if strip.get_width()!=Surface.WIDTH or strip.get_height()!=Surface.HEIGHT or sky.get_height()!=360:
		failures.append("Wrong stage dimensions in "+key)
		return
	var boots := (Field.FLOOR_Y-720+Surface.HEIGHT*2)/2
	for y in range(boots-6,boots+11):
		for x in strip.get_width():
			if strip.get_pixel(x,y).a<1.0:
				failures.append("Gap at %d,%d in %s" % [x,y,key])
				return
