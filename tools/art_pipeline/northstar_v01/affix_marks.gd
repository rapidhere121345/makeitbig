extends RefCounted
## Small cuts for the inventory. The 12 by 11 motifs match the stat tiles
## in the item sheet. Their silhouettes must survive a 1024-wide window.
const W := 16
const S := 76
const RAMPS := [
	["198368","48daac","89ffcb","effff5"],
	["31548a","648de8","accbff","fff2c2"],
	["8045bf","be83ff","efc9ff","fff6ff"],
	["945a23","dc9521","ffdd67","fffbd1"],
	["17799e","36b8d9","90ecff","fff4c3"],
	["a63424","ef5721","ffb24e","fff9c3"],
	["942c71","e55494","ffa9cf","fff8e9"],
	["378153","64bc63","aff995","f2ffdd"],
]
const CUTS := [
	[ # A returning arrow.
		"....234.2...",
		"..23433.33..",
		".2431...343.",
		".32.....2332",
		"231..23211..",
		"231.24332...",
		"231.31.13...",
		".32.12223...",
		".243..13....",
		"..34322.....",
		"....21......",
	],
	[ # Both ends of the chain share an hourglass.
		".4444444444.",
		".1232222321.",
		"..3.2332.3..",
		"..23.11.32..",
		"...23..32...",
		".....33.....",
		"...23..32...",
		"..23.44.32..",
		"..3.2442.3..",
		".1233333321.",
		".4444444444.",
	],
	[ # Fast shaft.
		".........34.",
		"......23443.",
		"....2344442.",
		"......34432.",
		".....343.3..",
		".12.343..2..",
		"...343......",
		".2342.......",
		"2342..1.....",
		".32.12......",
		"11..........",
	],
	[ # The bow and a level arrow.
		"..23........",
		"..234.......",
		"..2.34......",
		".1...34..2..",
		".1....3..32.",
		"444444444443",
		".1....3..32.",
		".1...34..2..",
		"..2.34......",
		"..234.......",
		"..21........",
	],
	[ # A short turn.
		"....4444....",
		"..1..23..32.",
		"...333332...",
		"..34....33..",
		".33.....243.",
		".32....4323.",
		".32..443.13.",
		".32..33..23.",
		"..33....23..",
		"...233332...",
		".....11.....",
	],
	[ # Fire-edged blade.
		"..........43",
		".....2...442",
		"....23..4431",
		".2..2..443.2",
		".32...443.32",
		"233.2443..2.",
		"1.44443.22..",
		"...344.33...",
		"..34.43.1...",
		".32...3.....",
		"32..........",
	],
	[ # Critical star.
		".....3......",
		"...1.3..1...",
		"..32.43.2...",
		"...23432....",
		"....3443....",
		"123444444321",
		"....3443....",
		"...23432....",
		"..2.34.22...",
		".....3......",
		".....3......",
	],
	[ # Heart.
		"..33....33..",
		".4443..3333.",
		"344433332233",
		"343333322213",
		"233333322212",
		".2333322221.",
		"..23322211..",
		"...232211...",
		"....2211....",
		".....11.....",
		"............",
	],
]


func write(folder: String) -> bool:
	var sheet := Image.create(W*8,W*4,false,Image.FORMAT_RGBA8)
	for i in CUTS.size():
		for level in 4:
			var pos := Vector2i(W*i,W*level)
			_charm(sheet,pos,i,level+1)
	return sheet.save_png(folder+"affix_marks.png")==OK and _mounts(folder)


func _charm(sheet: Image, pos: Vector2i, index: int, tier: int) -> void:
	var ink := Color("060b16")
	var bright := Color(RAMPS[index][2])
	for y in 16:
		for x in 16:
			var edge := mini(mini(x,15-x),mini(y,15-y))
			var corner := mini(x,15-x)+mini(y,15-y)
			if corner<2: continue
			var shade := ink.lerp(bright,0.105 if y<6 else 0.05)
			if edge==0 or corner==2: shade=ink
			elif corner==3 or (edge==1 and x==1): shade=ink.lerp(bright,0.26)
			sheet.set_pixelv(pos+Vector2i(x,y),shade)
	for y in 11:
		for x in 12:
			var mark: String = CUTS[index][y][x]
			if mark==".":
				continue
			sheet.set_pixelv(pos+Vector2i(x+2,y+1),Color(RAMPS[index][int(mark)-1]))
	for i in 4:
		var top := pos+Vector2i(1+i*4,13)
		sheet.fill_rect(Rect2i(top,Vector2i(2,3)),bright if i<tier else Color("252937"))
		if i<tier:
			sheet.fill_rect(Rect2i(top,Vector2i(2,1)),Color(RAMPS[index][3]))

# Each square is a recessed blue iron plate. Idle, warm, chosen and empty
# plates share their bevel and engraved corner cuts.
func _mounts(folder: String) -> bool:
	var atlas := Image.create(S*2,S*2,false,Image.FORMAT_RGBA8)
	for i in 4:
		var start := Vector2i(i%2,i/2)*S
		var lit := i==2
		var vacant := i==3
		var low := Color("331f16") if lit else Color("08131f")
		var face := Color("855026") if lit else Color("345266") if i==1 else Color("233444")
		var rim := Color("ffce75") if lit else Color("dba265") if i==1 else Color("956442")
		if vacant:
			face = Color("111e29")
			rim = Color("304253")
		for y in S:
			for x in S:
				var u := mini(x,S-x-1)
				var v := mini(y,S-y-1)
				var corner := u+v
				if corner < 6: continue
				var edge := mini(mini(u,v),corner-6)
				var length := Vector2(x-37.5,y-36.5).length()
				var light := 1.0-smoothstep(12,50,length)
				var tone := low.lerp(face,light*0.78 + y/380.)
				var roll := (241*y+151*x+x*y*23+x*x*53)%97
				if roll<19: tone=tone.lightened(.029)
				if roll>88: tone=tone.darkened(.075)
				if edge==0: tone=Color("050711")
				if edge==1: tone=rim.darkened(.27 if y>43 and x>13 else .04)
				if edge==2: tone=rim.darkened(.62)
				if edge==3: tone=Color("0a0b13")
				if edge==4: tone=rim.darkened(.70)
				if edge==5 and y>46: tone=face
				if edge==1 and (v==1 or u==1) and corner<14: tone=rim.lightened(.15)
				if edge==1 and absf(x-37.5)<6.0: tone=rim.lightened(.11)
				if edge in [2,3,4] and corner in [14,15,21]: tone=rim.darkened(.23)
				if corner==10 and u>=3 and v>=3: tone=rim
				if corner==9 and u>=3 and v>=3: tone=rim.lightened(.14)
				if corner==12 and u>=5 and v>=5: tone=rim.darkened(.28)
				if not vacant and int(length)==29 and (maxi(u,v)<29 or corner%3==0):
					tone=tone.lerp(rim,.12)
				if vacant:
					var d := 74-corner
					if d==7 or d==1: tone=Color("283844")
					if d==9 and mini(u,v)<30: tone=Color("314350")
					if maxf(u,v)==37 and d>=11 and d<=13: tone=Color("1d2d38")
				atlas.set_pixelv(start+Vector2i(x,y),tone)
	return atlas.save_png(folder+"socket_wells.png")==OK
