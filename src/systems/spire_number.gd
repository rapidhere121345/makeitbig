extends RefCounted
## Restricted exact grammar used by the Silent Spire. A decimal term is
## exp10 iterated layers times on a finite tip. A process term is F^depth(k)
## where F(k) = 3 ↑^k 3. Neither type expands its repetitions into events.
const LIMIT := 10000000000
const TRIPLE := 7625597484987 # 3^(3^3) = 3 ↑↑ 3
var layers := 0
var tip := 0
var depth := 0
var order := 0

static func decimal(exponent: int, height := 1):
	assert(exponent >= 0 and exponent < LIMIT and height >= 0)
	var n = new()
	n.layers = height
	n.tip = exponent
	while n.layers > 0 and n.tip < 10:
		var expanded := 1
		for i in n.tip:
			expanded *= 10
		n.tip = expanded
		n.layers -= 1
	return n

static func tower(height: int):
	assert(height >= 1)
	return decimal(10, height - 1)

static func process(arrows: int, applications := 1):
	assert(arrows >= 1 and applications > 0)
	var n = new()
	if arrows <= 2:
		n.tip = 27 if arrows == 1 else TRIPLE
		assert(applications == 1)
	else:
		n.order = arrows
		n.depth = applications
	return n

func exponentiate():
	assert(depth == 0 and tip < LIMIT)
	return decimal(tip, layers + 1)

func fold():
	# The two finite process seeds are 3^3 and 3^^3.
	if depth == 0:
		assert(layers == 0 and tip in [27, TRIPLE])
		return process(2 if tip == 27 else 3)
	assert(depth == 1)
	return process(order + 1)

func as_order():
	assert(depth > 0)
	return process(order, depth + 1)

func compare(other) -> int:
	# Every reachable decimal tower has < 10,000 layers and a tip below
	# 10^10. F(3) = 3 ↑↑ 7,625,597,484,987 exceeds every such term.
	# F is strictly increasing. Strip common outer F operations. The
	# remaining F(3) exceeds every finite starting order in a combat window.
	if depth != other.depth:
		return signi(depth - other.depth)
	if depth > 0:
		return signi(order - other.order)
	if tip == TRIPLE and other.layers > 0:
		return 1 if other.layers == 1 and other.tip <= 12 else -1
	if other.tip == TRIPLE and layers > 0:
		return -other.compare(self)
	if layers != other.layers:
		return signi(layers - other.layers)
	return signi(tip - other.tip)

func label() -> String:
	if depth > 0:
		if order == 4:
			return "g%d" % depth
		if depth > 1:
			return "F^%d(%d)" % [depth, order]
		return "3 ↑↑↑ 3" if order == 3 else "3 ↑^%d 3" % order
	if tip == TRIPLE:
		return "3 ↑↑ 3"
	if layers == 0:
		return str(tip)
	if tip == 10:
		return "10 ↑↑ %d" % (layers + 1)
	if layers == 1:
		return "10^%d" % tip
	return "exp10^%d(%d)" % [layers, tip]

func record() -> Array:
	return [layers, tip, depth, order]

static func valid(data: Variant) -> bool:
	if not data is Array or data.size() != 4:
		return false
	for v in data:
		if typeof(v) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(v) or v < 0 or v > TRIPLE or floorf(v) != v:
			return false
	var h := int(data[0])
	var n := int(data[1])
	var d := int(data[2])
	var k := int(data[3])
	if d:
		return h == 0 and n == 0 and k >= 3 and k <= 10000 and d <= 10000
	return k == 0 and ((h == 0 and n == TRIPLE) or (h <= 10000 and n < LIMIT and (h == 0 or n >= 10)))

static func restore(data: Array):
	assert(valid(data))
	if data[2] > 0:
		return process(int(data[3]), int(data[2]))
	if data[1] == TRIPLE:
		return process(2)
	return decimal(int(data[1]), int(data[0]))

## Direct finite definition for small witnesses. Refuse expansion once
## any intermediate would exceed the requested bound.
static func expand(base: int, arrows: int, repetitions: int, bound: int) -> int:
	if arrows < 1 or base < 2 or repetitions < 0 or bound < 1:
		return -1
	var result := 1
	for i in repetitions:
		if arrows == 1:
			if result > bound / base:
				return -1
			result *= base
		else:
			result = expand(base, arrows - 1, result, bound)
			if result < 0:
				return -1
	return result
