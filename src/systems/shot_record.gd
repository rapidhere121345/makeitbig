extends RefCounted
## One entry per travelling shot with a landed group. A descendant reuses the
## release number even after a turn or target change. Concurrent shots never
## share a subtotal. Keep the start and tail of very long chains.
const LIMIT := 32
const MAX_HITS := 0x7fffffffffffffff
var _flights := {}
var _best := {}


func observe(release: int, landed: int, stop: String, tick: int) -> void:
	if release<=0:
		return
	if landed>0:
		if not _flights.has(release):
			_flights[release] = {"hits":0,"waves":[],"length":0,"stop":"","tick":tick}
		var chain: Dictionary = _flights[release]
		chain.hits += mini(landed,MAX_HITS-chain.hits)
		chain.length += 1
		chain.tick = tick
		if chain.waves.size()==LIMIT:
			chain.waves.remove_at(2)
		chain.waves.append(landed)
		if chain.hits > _best.get("hits",1):
			_best = chain
	if stop!="":
		if _flights.has(release):
			_flights[release].stop = stop
		_flights.erase(release)


func best_hits() -> int:
	return _best.get("hits",0)


# Called at paint time, including on a paused language change.
func reading(tick: int) -> Dictionary:
	if _best.is_empty():
		return {}
	return {"hits":_best.hits,"waves":_best.waves.duplicate(),"length":_best.length,
		"stop":_best.stop,"age":maxi(0,tick-_best.tick)}
