class_name PathSim
extends RefCounted
## Rules of "Put do Halanda", shared by the game screen and the tests:
## a drawn line may not cross walls or ponds, every walker then follows its
## own line at the same speed, and two walkers (or a walker and a moving
## obstacle) that meet at the same moment bump into each other.
const FIELD := Rect2(24,136,672,1024)
const SPEED := 230.0
const BODY := 24.0
const WALL_PAD := 14.0
const POND_PAD := 10.0
const GOAL_RADIUS := 76.0
const START_RADIUS := 80.0
const BEE_RADIUS := 24.0
const BAR_HALF_WIDTH := 12.0
const STEP := 1.0/120.0
const KINDS := ["boy","ball","dog"]
const COLORS := {"boy":Color("2f7cf6"),"ball":Color("ff8a1f"),"dog":Color("ff4f9a")}

var level: Dictionary
var paths: Array[PackedVector2Array] = []
var lengths: Array[float] = []
var positions: Array[Vector2] = []
var travelled: Array[float] = []
var arrived: Array[bool] = []
var time := 0.0
var crashed := false
var crash_point := Vector2.ZERO
## Walker indices involved in the bump; -1 marks a moving obstacle.
var crash_pair: Array[int] = []
var _pending := 0.0

const LEVELS_FILE := "res://assets/levels/path.json"
static var _levels: Array = []

## Levels and their proven solutions, written by tools/path_levels.py.
static func levels() -> Array:
	if _levels.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_FILE))
		if data is Array:
			for raw in data: _levels.append(parse(raw))
	return _levels

static func level_count() -> int:
	return levels().size()

## Converts the compact authoring format of tools/path_levels.py into geometry.
static func parse(raw: Dictionary) -> Dictionary:
	var pairs: Array[Dictionary] = []
	for p in raw.get("pairs",[]):
		pairs.append({"kind":p[0],"from":Vector2(p[1],p[2]),"to":Vector2(p[3],p[4])})
	var walls: Array[Rect2] = []
	for w in raw.get("walls",[]): walls.append(Rect2(w[0],w[1],w[2],w[3]))
	var ponds: Array[Dictionary] = []
	for p in raw.get("ponds",[]): ponds.append({"c":Vector2(p[0],p[1]),"r":float(p[2])})
	var bees: Array[Dictionary] = []
	for b in raw.get("bees",[]): bees.append({"a":Vector2(b[0],b[1]),"b":Vector2(b[2],b[3]),"period":float(b[4])})
	var spinners: Array[Dictionary] = []
	for s in raw.get("spin",[]): spinners.append({"c":Vector2(s[0],s[1]),"half":float(s[2]),"speed":deg_to_rad(s[3]),"angle":deg_to_rad(s[4])})
	var cars: Array[Dictionary] = []
	for c in raw.get("cars",[]): cars.append({"rect":Rect2(c[0],c[1],c[2],c[3]),"offset":Vector2(c[4],c[5]),"period":float(c[6])})
	var solution: Array[PackedVector2Array] = []
	for line in raw.get("sol",[]):
		var pts := PackedVector2Array()
		for i in range(0,line.size(),2): pts.append(Vector2(line[i],line[i+1]))
		solution.append(pts)
	return {"pairs":pairs,"walls":walls,"ponds":ponds,"bees":bees,"spinners":spinners,"cars":cars,"solution":solution}

## Smooth back-and-forth between 0 and 1 that starts at 0.
static func swing(t: float, period: float) -> float:
	return .5-.5*cos(TAU*t/maxf(period,.01))

static func bee_position(bee: Dictionary, t: float) -> Vector2:
	return bee.a.lerp(bee.b,swing(t,bee.period))

static func spinner_ends(spinner: Dictionary, t: float) -> Array[Vector2]:
	var dir: Vector2=Vector2.from_angle(spinner.angle+spinner.speed*t)*spinner.half
	return [spinner.c-dir,spinner.c+dir]

static func car_rect(car: Dictionary, t: float) -> Rect2:
	var r: Rect2=car.rect
	r.position+=car.offset*swing(t,car.period)
	return r

static func segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

static func rect_distance(p: Vector2, r: Rect2) -> float:
	var q := Vector2(clampf(p.x,r.position.x,r.end.x),clampf(p.y,r.position.y,r.end.y))
	return p.distance_to(q)

## Does the segment a→b touch the rectangle? (Liang–Barsky clipping)
static func segment_hits_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var d := b-a
	var t0 := 0.0
	var t1 := 1.0
	for side in [[-d.x,a.x-r.position.x],[d.x,r.end.x-a.x],[-d.y,a.y-r.position.y],[d.y,r.end.y-a.y]]:
		var p: float=side[0]
		var q: float=side[1]
		if is_zero_approx(p):
			if q<0: return false
		else:
			var t := q/p
			if p<0: t0=maxf(t0,t)
			else: t1=minf(t1,t)
			if t0>t1: return false
	return true

## A drawn segment is allowed when it stays on the field and keeps clear of
## walls and ponds (with a little padding so bodies do not overlap them).
static func segment_clear(level: Dictionary, a: Vector2, b: Vector2) -> bool:
	var field := FIELD.grow(-12)
	if not field.has_point(a) or not field.has_point(b): return false
	for w in level.walls:
		if segment_hits_rect(a,b,(w as Rect2).grow(WALL_PAD)): return false
	for p in level.ponds:
		if segment_distance(p.c,a,b)<p.r+POND_PAD: return false
	return true

static func polyline_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1,points.size()): total+=points[i-1].distance_to(points[i])
	return total

static func point_along(points: PackedVector2Array, distance: float) -> Vector2:
	if points.is_empty(): return Vector2.ZERO
	var left := distance
	for i in range(1,points.size()):
		var seg := points[i-1].distance_to(points[i])
		if left<=seg and seg>0: return points[i-1].lerp(points[i],left/seg)
		left-=seg
	return points[points.size()-1]

## The part of a line still ahead of a walker, for drawing during the run.
static func remaining(points: PackedVector2Array, distance: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var left := distance
	for i in range(1,points.size()):
		var seg := points[i-1].distance_to(points[i])
		if out.is_empty():
			if left<=seg:
				out.append(points[i-1].lerp(points[i],left/seg) if seg>0 else points[i])
				out.append(points[i])
			left-=seg
		else:
			out.append(points[i])
	return out

## Checks a finished line: it starts at the walker, ends at its home and never
## crosses a wall or pond.
static func path_valid(level: Dictionary, pair: int, points: PackedVector2Array) -> bool:
	if points.size()<2: return false
	var p: Dictionary=level.pairs[pair]
	if points[0].distance_to(p.from)>1.0: return false
	if points[points.size()-1].distance_to(p.to)>GOAL_RADIUS: return false
	for i in range(1,points.size()):
		if not segment_clear(level,points[i-1],points[i]): return false
	return true

func _init(level_data: Dictionary, drawn: Array) -> void:
	level=level_data
	for line in drawn:
		var pts: PackedVector2Array=line
		paths.append(pts)
		lengths.append(polyline_length(pts))
		positions.append(pts[0])
		travelled.append(0.0)
		arrived.append(false)

func finished() -> bool:
	return not crashed and arrived.all(func(a): return a)

func step(delta: float) -> void:
	_pending+=delta
	while _pending>=STEP and not crashed and not finished():
		_pending-=STEP
		_tick(STEP)

func _tick(dt: float) -> void:
	time+=dt
	for i in range(paths.size()):
		if arrived[i]: continue
		travelled[i]=minf(time*SPEED,lengths[i])
		positions[i]=point_along(paths[i],travelled[i])
		if travelled[i]>=lengths[i]: arrived[i]=true
	_collide()

func _collide() -> void:
	for i in range(paths.size()):
		if arrived[i]: continue
		var p := positions[i]
		for j in range(i+1,paths.size()):
			if not arrived[j] and p.distance_to(positions[j])<BODY*2:
				_crash((p+positions[j])*.5,[i,j])
				return
		for bee in level.bees:
			var b := bee_position(bee,time)
			if p.distance_to(b)<BODY+BEE_RADIUS:
				_crash((p+b)*.5,[i,-1])
				return
		for s in level.spinners:
			var ends := spinner_ends(s,time)
			if segment_distance(p,ends[0],ends[1])<BODY+BAR_HALF_WIDTH:
				_crash(p,[i,-1])
				return
		for car in level.cars:
			if rect_distance(p,car_rect(car,time))<BODY-4:
				_crash(p,[i,-1])
				return

func _crash(point: Vector2, who: Array[int]) -> void:
	crashed=true
	crash_point=point
	crash_pair=who

## Runs a complete set of lines to the end. Used by tests and level checks.
static func run_to_end(level_data: Dictionary, drawn: Array, limit: float = 30.0) -> PathSim:
	var sim := PathSim.new(level_data,drawn)
	while not sim.crashed and not sim.finished() and sim.time<limit:
		sim.step(STEP)
	return sim
