extends RefCounted
## Four identical quadrants per wheel. All wheels advance at the same
## number of teeth per second. Their angles follow their own diameters.
const CELL := 72
const COLUMNS := 12
const STEPS := 12
const TEETH := [20,12,8]
const PIVOTS := [Vector2i(45,95),Vector2i(92,85),Vector2i(80,118)]
const PITCH := 124
const FIRST := -2
const WIDTH := 960


static func frames(wheel: int) -> int:
	return TEETH[wheel]*STEPS/4


static func cell(wheel: int, step: int) -> Rect2i:
	var first := 0
	for i in wheel:
		first += frames(i)
	var index := first+posmod(step if wheel==0 else -step,frames(wheel))
	return Rect2i(index%COLUMNS*CELL,index/COLUMNS*CELL,CELL,CELL)


static func angle(wheel: int, step: int) -> float:
	var phase := PI*0.25
	if wheel>0:
		# Aim the second wheel's gap along the line joining the pivots
		# whenever a tooth of the first wheel points along that line.
		var ray := Vector2(PIVOTS[wheel]-PIVOTS[0]).angle()
		phase = ray+PI+(PI-(phase-ray)*TEETH[0])/TEETH[wheel]
	return phase+TAU*step/(STEPS*TEETH[wheel])
