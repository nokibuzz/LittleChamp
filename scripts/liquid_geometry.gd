class_name LiquidGeometry
extends RefCounted
## Clip the inner cup against a gravity-oriented plane. Solve for area so the
## same amount of liquid is visible at every tilt and never leaves the glass.
static func area(poly: PackedVector2Array) -> float:
	if poly.size()<3: return 0.0
	var total := 0.0
	for i in range(poly.size()): total+=poly[i].cross(poly[(i+1)%poly.size()])
	return absf(total)*.5

static func clip(poly: PackedVector2Array, normal: Vector2, offset: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	if poly.is_empty(): return result
	var previous := poly[-1]
	var before := normal.dot(previous)-offset
	for current in poly:
		var after := normal.dot(current)-offset
		if (before>=0)!=(after>=0):
			result.append(previous.lerp(current,before/(before-after)))
		if after>=0: result.append(current)
		previous=current
		before=after
	return result

static func solve(cup: PackedVector2Array, amount: float, tilt: float) -> Dictionary:
	var normal := Vector2(sin(tilt),cos(tilt))
	var low := INF
	var high := -INF
	for p in cup:
		low=minf(low,normal.dot(p))
		high=maxf(high,normal.dot(p))
	var desired := area(cup)*clampf(amount,0,1)
	for i in range(18):
		var middle := (low+high)*.5
		if area(clip(cup,normal,middle))>desired: low=middle
		else: high=middle
	var level := (low+high)*.5
	var polygon := clip(cup,normal,level) if amount>.0001 else PackedVector2Array()
	return {"polygon":polygon,"normal":normal,"level":level}
