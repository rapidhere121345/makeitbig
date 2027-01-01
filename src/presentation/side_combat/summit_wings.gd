extends RefCounted
## The dial advances with earned operation depth. Three pairs of blades
## open behind it. The joints carry only the light visible in the fight.
const Actors := preload("res://src/presentation/side_actors.gd")
const Art := preload("res://src/presentation/art/art_sets.gd")
const Glow := preload("res://src/presentation/side_combat/gleam.gd")
const ATLAS := preload(Art.NORTHSTAR_V01+"/actions/wings.png")
const UNLOCK := [8,24,44]
const PIVOT := Vector2(16,140)
const SHAPE := Vector2(384,252)
const SOCKET := [Vector2(211,-48),Vector2(278,-6),Vector2(117,40)]
const PIVOTS := [Vector2(28,-27),Vector2(39,-14),Vector2(48,22)]
const ANGLE := [-.217,-.216,.043]
const GOLD := Color("ffdc94")
const LILAC := Color("c09dff")
var _awakened := [-1,-1,-1]
var _picks: Array[Blade] = []


class Blade extends Actors.Silhouette:
	var inverse: Transform2D

	func contains(point: Vector2) -> bool:
		return super.contains(inverse*point)


func _init() -> void:
	for i in 6:
		var feather := Blade.new()
		feather.sheet = ATLAS
		feather.destination = Rect2(-PIVOT,SHAPE)
		feather.source = Rect2(Vector2(0,(i/2)*SHAPE.y),SHAPE)
		_picks.append(feather)


func sample(depth: int, tick: int) -> void:
	for i in 3:
		if depth<UNLOCK[i]:
			_awakened[i] = -1
		elif _awakened[i]<0 or tick<_awakened[i]:
			_awakened[i] = tick


func draw(c: CanvasItem, center: Vector2, tick: int, target: int,
		picks: Array[Actors.Silhouette], fall := 0.) -> void:
	for i in 3:
		if _awakened[i]<0:
			continue
		var age := tick-int(_awakened[i])
		var open := smoothstep(0,22,age)
		var opacity := smoothstep(0,13,age)*(1.-smoothstep(i*.11,.71+i*.11,fall))
		if opacity<=.001:
			continue
		# Each joint lags the one ahead. Paired tips rise together.
		var beat := sin(tick*.087-i*.58)
		var angle: float = ANGLE[i]+(1.-open)*(.46 if i<2 else -.41)+.043*beat-.052*sin(open*PI)-.34*fall
		var flare := pow(sin(open*PI),2)
		var hue := LILAC.lerp(GOLD,open)
		for j in 2:
			var side := -1 if j==0 else 1
			var joint: Vector2 = PIVOTS[i]+Vector2(fall*70.,-fall*fall*50.)
			var origin := (center+joint*Vector2(side,1)).round()
			var span := .5+.5*open
			var place := Transform2D(angle*side,Vector2(side*span,span),0,origin)
			var piece := _picks[i*2+j]
			var color := Color(.77,.74,.88,opacity)
			if i==1:
				color = Color(.56,.54,.79,opacity)
			c.draw_set_transform_matrix(place)
			c.draw_texture_rect_region(ATLAS,piece.destination,piece.source,color)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			if opacity>=.48 and target!=0:
				piece.id = target
				piece.inverse = place.affine_inverse()
				picks.append(piece)
			var at: Vector2 = (place*SOCKET[i]).round()
			Glow.glow(c,at,42+44*flare,Color(hue,opacity*(.32+.5*flare)))
			Glow.star(c,at,10+4*beat+52*flare,Color(GOLD,opacity))
