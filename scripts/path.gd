extends GameScreen
## "Put do Halanda": draw a line from every walker to its home. When all lines
## are drawn everybody walks at once; bumping into each other or into a moving
## obstacle restarts the level. Aleksej always walks to Haland, the ball to
## its goal and the puppy to its doghouse. Rules live in PathSim.
enum Phase { SELECT, DRAW, RUN, CRASH, CHEER, WIN }
const PER_PAGE := 25
const GRID_ORIGIN := Vector2(46,372)
const CELL := 108.0
const CELL_STEP := Vector2(130,126)
const WIN_CARD := Rect2(40,140,640,930)
const CHEER_TIME := 1.3
const CRASH_TIME := 1.5
const HINT_TIME := 4.5
## Spoken by Aleksej after each finished level, in turn.
const WIN_LINES := [
	["path_win_level","Jeee, prešao sam nivo!"],
	["path_win_yupi","Jupiii!"],
	["path_win_to","Tooo!"],
	["path_win_bravo","Bravo, Halande!"],
	["path_win_abela","A bela kos!"],
]
## Opaque area of each character picture (the PNGs have wide transparent margins).
const SPRITE_BOUNDS := {
	"boy-football.png":Rect2(195,14,605,1513),
	"boy-hero.png":Rect2(141,19,746,1487),
	"haaland.png":Rect2(161,12,658,1512),
}
const HUG_BOUNDS := Rect2(42,43,969,1466)
const WOOD := Color("d79b62")
const WOOD_DARK := Color("a56c3f")
const WATER := Color("7fd3f2")

var hug: Texture2D=preload("res://assets/characters/private/haaland-aleksej-hug.png")
var phase := Phase.SELECT
var phase_time := 0.0
var page := 0
var level_index := 0
var level: Dictionary = {}
var lines: Array[PackedVector2Array] = []
var complete: Array[bool] = []
var drawing := -1
var finger := -99
var sim: PathSim
var hint_time := 0.0
var idle_time := 0.0
var blocked_at := Vector2.ZERO
var blocked_time := 0.0
var fading: Array[Dictionary] = []
var decor: Array[Dictionary] = []
var win_line := 0
var run_delay := -1.0
var level_buttons: Array[GameButton] = []
var page_buttons: Array[GameButton] = []
var play_buttons: Array[GameButton] = []
var win_buttons: Array[GameButton] = []

func _ready() -> void:
	super._ready()
	header("Put do Halanda")
	for i in range(PER_PAGE):
		var col := i%5
		var row := int(i/5.0)
		var b := button(Rect2(GRID_ORIGIN+Vector2(col*CELL_STEP.x,row*CELL_STEP.y),Vector2(CELL,CELL)),"","",Color.WHITE,func(): open_level(page*PER_PAGE+i))
		b.radius=30
		b.caption_size=36
		b.icon_size=30
		level_buttons.append(b)
	var pages := ceili(PathSim.level_count()/float(PER_PAGE))
	for i in range(pages):
		var first := i*PER_PAGE+1
		var last := mini((i+1)*PER_PAGE,PathSim.level_count())
		var w := 648.0/pages
		var b := button(Rect2(36+i*w+4,1150,w-8,68),"%d – %d" % [first,last],"",Color.WHITE,func(): show_page(i))
		pin(b,1)
		b.caption_size=24
		b.radius=24
		page_buttons.append(b)
	var clear := button(Rect2(36,1180,312,72),"Obriši","reset",Color.WHITE,func(): clear_lines())
	var help := button(Rect2(372,1180,312,72),"Pomoć","bulb",Color("fff1c2"),func(): show_hint())
	for b in [clear,help]:
		pin(b,1)
		b.caption_size=26
		b.icon_size=30
		play_buttons.append(b)
	var next := button(Rect2(150,884,420,88),"Dalje","play",Art.BLUE,func(): next_level(),Color.WHITE)
	next.caption_size=34
	next.icon_size=34
	next.radius=48
	var list := button(Rect2(110,986,240,66),"Nivoi","list",Color("eef2f7"),func(): show_select())
	var again := button(Rect2(370,986,240,66),"Ponovo","reset",Color("eef2f7"),func(): open_level(level_index))
	for b in [list,again]:
		b.caption_size=22
		b.icon_size=24
		b.elevation=0
	win_buttons.assign([next,list,again])
	page=clampi(Game.path_progress/PER_PAGE,0,maxi(0,pages-1))
	show_select()
	Sound.say("path_intro")

# --- Screens -----------------------------------------------------------------

func show_select() -> void:
	phase=Phase.SELECT
	set_meta("title","Put do Halanda")
	drawing=-1
	sim=null
	_visible(level_buttons,true)
	_visible(page_buttons,page_buttons.size()>1)
	_visible(play_buttons,false)
	_visible(win_buttons,false)
	show_page(page)

func show_page(value: int) -> void:
	page=clampi(value,0,maxi(0,page_buttons.size()-1))
	for i in range(PER_PAGE):
		var index := page*PER_PAGE+i
		var b := level_buttons[i]
		b.visible=phase==Phase.SELECT and index<PathSim.level_count()
		b.disabled=index>Game.path_progress
		b.caption=str(index+1)
		b.symbol=""
		b.elevation=1.0
		if index<Game.path_progress:
			b.fill=Art.GREEN
			b.ink=Color.WHITE
			b.symbol="star"
		elif index==Game.path_progress:
			b.fill=Art.BLUE
			b.ink=Color.WHITE
		else:
			b.fill=Color("e8edf4")
			b.ink=Color("8f9cad")
			b.caption=""
			b.symbol="lock"
			b.elevation=0.0
		b.queue_redraw()
	for i in range(page_buttons.size()):
		var b := page_buttons[i]
		var selected := i==page
		b.fill=Art.BLUE if selected else Color(1,1,1,0)
		b.ink=Color.WHITE if selected else Art.MUTED
		b.style="solid" if selected else "ghost"
		b.elevation=1.0 if selected else 0.0
		b.queue_redraw()

func open_level(index: int) -> void:
	if index>Game.path_progress or index>=PathSim.level_count(): return
	level_index=index
	level=PathSim.levels()[index]
	set_meta("title","Nivo %d" % (index+1))
	_visible(level_buttons,false)
	_visible(page_buttons,false)
	_visible(play_buttons,true)
	_visible(win_buttons,false)
	confetti.clear()
	fading.clear()
	_make_decor()
	reset_lines()
	idle_time=0
	hint_time=0
	if index==0: Sound.say("path_intro")

func reset_lines() -> void:
	phase=Phase.DRAW
	phase_time=0
	sim=null
	drawing=-1
	finger=-99
	run_delay=-1
	lines.clear()
	complete.clear()
	for i in range(level.pairs.size()):
		lines.append(PackedVector2Array())
		complete.append(false)
	for b in play_buttons: b.disabled=false

func clear_lines() -> void:
	if phase!=Phase.DRAW: return
	for i in range(lines.size()):
		if lines[i].size()>1: _fade(lines[i],level.pairs[i].kind)
	reset_lines()
	Sound.effect("pop",.8)

func show_hint() -> void:
	if phase!=Phase.DRAW: return
	hint_time=HINT_TIME
	idle_time=0
	Sound.effect("pop",1.2)

func next_level() -> void:
	if level_index+1<PathSim.level_count():
		page=(level_index+1)/PER_PAGE
		open_level(level_index+1)
	else:
		show_select()
		notify("Svi nivoi su pređeni!",3.0)

func on_back() -> void:
	if phase==Phase.SELECT: navigate.emit("home")
	else: show_select()

func cancel_gestures() -> void:
	if drawing>=0: _drop_line()

func _visible(group: Array[GameButton], value: bool) -> void:
	for b in group: b.visible=value

# --- Drawing lines -------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	if phase!=Phase.DRAW: return
	if event is InputEventScreenTouch:
		if event.pressed: begin_line(event.index,pointer(event))
		else: end_line(event.index)
	elif event is InputEventScreenDrag:
		extend_line(event.index,pointer(event))
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: begin_line(-1,pointer(event))
		else: end_line(-1)
	elif event is InputEventMouseMotion and finger==-1:
		extend_line(-1,pointer(event))

## A line starts on a walker. Starting again on a walker redraws its line.
func begin_line(id: int, p: Vector2) -> void:
	if drawing>=0 or phase!=Phase.DRAW: return
	var best := -1
	var best_distance := PathSim.START_RADIUS
	for i in range(level.pairs.size()):
		var d: float=_body_center(level.pairs[i].kind,level.pairs[i].from).distance_to(p)
		d=minf(d,(level.pairs[i].from as Vector2).distance_to(p))
		if d<best_distance:
			best=i
			best_distance=d
	if best<0: return
	if lines[best].size()>1: _fade(lines[best],level.pairs[best].kind)
	lines[best]=PackedVector2Array([level.pairs[best].from])
	complete[best]=false
	run_delay=-1
	drawing=best
	finger=id
	idle_time=0
	hint_time=0
	Sound.effect("pop",1.1)

func extend_line(id: int, p: Vector2) -> void:
	if id!=finger or drawing<0: return
	var line := lines[drawing]
	var last := line[line.size()-1]
	var gap := last.distance_to(p)
	if gap<7: return
	# A line never jumps: after a wall stopped it, the finger has to come
	# back near its end (the glowing dot) to continue.
	if gap>120: return
	if not PathSim.segment_clear(level,last,p):
		if blocked_time<=0: Sound.effect("squish",1.3)
		blocked_at=p
		blocked_time=.45
		return
	line.append(p)
	lines[drawing]=line
	var pair: Dictionary=level.pairs[drawing]
	if p.distance_to(pair.to)<PathSim.GOAL_RADIUS or _home_rect(pair).has_point(p):
		if PathSim.segment_clear(level,p,pair.to):
			line.append(pair.to)
			lines[drawing]=line
			_finish_line()

func end_line(id: int) -> void:
	if id!=finger or drawing<0: return
	_drop_line()

func _drop_line() -> void:
	if drawing<0: return
	if lines[drawing].size()>1: _fade(lines[drawing],level.pairs[drawing].kind)
	lines[drawing]=PackedVector2Array()
	drawing=-1
	finger=-99

func _finish_line() -> void:
	complete[drawing]=true
	drawing=-1
	finger=-99
	Sound.effect("fluid_drop",1.0+complete.count(true)*.12)
	if complete.all(func(c): return c): run_delay=.45

func _fade(points: PackedVector2Array, kind: String) -> void:
	fading.append({"points":points,"color":PathSim.COLORS[kind],"life":.4})

# --- Walking -------------------------------------------------------------------

func start_run() -> void:
	sim=PathSim.new(level,lines)
	phase=Phase.RUN
	phase_time=0
	hint_time=0
	for b in play_buttons: b.disabled=true
	Sound.effect("kick",1.1)

func _process(delta: float) -> void:
	tick(delta)
	phase_time+=delta
	hint_time=maxf(0,hint_time-delta)
	blocked_time=maxf(0,blocked_time-delta)
	for f in fading: f.life-=delta
	fading=fading.filter(func(f): return f.life>0)
	match phase:
		Phase.DRAW:
			if drawing<0: idle_time+=delta
			if run_delay>=0:
				run_delay-=delta
				if run_delay<0: start_run()
		Phase.RUN:
			sim.step(delta)
			if sim.crashed: _crash()
			elif sim.finished(): _cheer()
		Phase.CRASH:
			if phase_time>=CRASH_TIME: reset_lines()
		Phase.CHEER:
			if phase_time>=CHEER_TIME: _win()

func _crash() -> void:
	phase=Phase.CRASH
	phase_time=0
	Sound.effect("squish",.8)
	Sound.effect("bubble",.7)
	Sound.say("path_retry")

func _cheer() -> void:
	phase=Phase.CHEER
	phase_time=0
	Game.path_progress=maxi(Game.path_progress,level_index+1)
	Game.save_preferences()
	Sound.effect("cheer")
	celebrate()

func _win() -> void:
	phase=Phase.WIN
	phase_time=0
	_visible(play_buttons,false)
	_visible(win_buttons,true)
	win_buttons[0].caption="Dalje" if level_index+1<PathSim.level_count() else "Kraj"
	win_line=level_index%WIN_LINES.size()
	Sound.outcome_line(WIN_LINES[win_line][0])
	celebrate()

# --- Geometry helpers ----------------------------------------------------------

func _body_center(kind: String, p: Vector2) -> Vector2:
	return p+Vector2(0,-38) if kind=="boy" else p

## Generous touch area over a home, so reaching Haland's body also counts.
func _home_rect(pair: Dictionary) -> Rect2:
	var to: Vector2=pair.to
	match pair.kind:
		"boy": return Rect2(to+Vector2(-50,-140),Vector2(100,180))
		"ball": return Rect2(to+Vector2(-64,-56),Vector2(128,100))
		_: return Rect2(to+Vector2(-56,-70),Vector2(112,110))

func _make_decor() -> void:
	decor.clear()
	var fx := RandomNumberGenerator.new()
	fx.seed=level_index*7919+17
	var tries := 0
	while decor.size()<16 and tries<400:
		tries+=1
		var p := Vector2(fx.randf_range(48,672),fx.randf_range(160,1136))
		var free := PathSim.segment_clear(level,p,p)
		for pair in level.pairs:
			if p.distance_to(pair.from)<90 or p.distance_to(pair.to)<100: free=false
		for car in level.cars:
			if _road(car).grow(16).has_point(p): free=false
		for d in decor:
			if p.distance_to(d.p)<60: free=false
		if free: decor.append({"p":p,"kind":fx.randi_range(0,3),"tone":fx.randf()})

func _road(car: Dictionary) -> Rect2:
	var a: Rect2=car.rect
	var b: Rect2=a
	b.position+=car.offset
	return a.merge(b).grow(8)

# --- Drawing -------------------------------------------------------------------

func _draw() -> void:
	Art.background(self,Color("eaf6ef"),Color("f1f8ea"),full_rect())
	draw_header()
	if phase==Phase.SELECT:
		_draw_select()
	else:
		_draw_field()
		_draw_obstacles()
		_draw_hint(false)
		_draw_lines()
		_draw_homes()
		_draw_walkers()
		_draw_hint(true)
		if phase==Phase.CRASH: _draw_crash()
		if phase==Phase.WIN: _draw_win()
	draw_overlay()

func _draw_select() -> void:
	var banner := Rect2(28,136,664,196)
	band(-1)
	Art.shadow(self,banner,32,1.3)
	Art.gradient_box(self,banner,Color("bdebc4"),Color("8fd19c"),32)
	# A dashed path from Aleksej to Haland, the whole game in one picture.
	var a := Vector2(120,292)
	var h := Vector2(600,292)
	var prev := a
	for i in range(1,25):
		var t := i/24.0
		var q := a.lerp(h,t)+Vector2(0,-sin(t*PI)*70+sin(t*PI*3)*14)
		if i%2==1: draw_line(prev,q,PathSim.COLORS.boy,8,true)
		prev=q
	_draw_sprite(boy,Rect2(70,160,100,160),sin(clock*3)*3)
	_draw_sprite(haaland,Rect2(540,148,110,178),sin(clock*3+1)*3)
	Art.title(self,"Nacrtaj put!",Vector2(200,214),34,Art.INK,320,HORIZONTAL_ALIGNMENT_CENTER)
	Art.pill(self,Vector2(360,262),"Pređeno %d / %d" % [mini(Game.path_progress,PathSim.level_count()),PathSim.level_count()],20,Color(1,1,1,.85),Art.INK)
	end_band()
	Art.title(self,"Izaberi nivo",Vector2(46,354),26,Art.INK)
	if page_buttons.size()>1:
		band(1)
		Art.panel(self,Rect2(28,1142,664,84),Color(Art.INK,.06),30)
		end_band()

func _draw_field() -> void:
	var f := PathSim.FIELD
	Art.shadow(self,f,34,1.2)
	Art.gradient_box(self,f,Color("c4ecb0"),Color("a9dd98"),34)
	for i in range(0,8,2):
		draw_rect(Rect2(f.position.x+6,f.position.y+i*f.size.y/8.0,f.size.x-12,f.size.y/8.0),Color(1,1,1,.07))
	Art.panel(self,f,Color.TRANSPARENT,34,Color(1,1,1,.6),3)
	for d in decor:
		var p: Vector2=d.p
		match d.kind:
			0,1:
				var petal: Color=[Color("ffffff"),Color("ffd6e6"),Color("fff2a8")][int(d.tone*3)%3]
				for k in range(5): draw_circle(p+Vector2.from_angle(k*TAU/5+d.tone)*6,5,petal)
				draw_circle(p,4,Color("ffc23d"))
			2:
				for k in range(3): draw_line(p,p+Vector2((k-1)*6,-12+absf(k-1)*3),Color("6fbf6a"),3,true)
			_:
				Art.ellipse(self,p,Vector2(14,9),Color("c9d6c3"))
				Art.ellipse(self,p+Vector2(-3,-3),Vector2(9,5),Color("e2ebdd"))

func _draw_obstacles() -> void:
	var t := sim.time if sim else 0.0
	for car in level.cars:
		var road := _road(car)
		Art.panel(self,road,Color("8e99a8"),18)
		var horizontal: bool=absf(car.offset.x)>=absf(car.offset.y)
		var mid := road.get_center()
		var n := int((road.size.x if horizontal else road.size.y)/40)
		for k in range(n):
			var off := -((road.size.x if horizontal else road.size.y)*.5)+20+k*40
			var a := mid+(Vector2(off,0) if horizontal else Vector2(0,off))
			var b := a+(Vector2(18,0) if horizontal else Vector2(0,18))
			draw_line(a,b,Color(1,1,1,.8),4,true)
	for p in level.ponds:
		var c: Vector2=p.c
		var r: float=p.r
		draw_circle(c+Vector2(0,6),r+4,Color(0.1,0.3,0.3,.12))
		draw_circle(c,r+5,Color("9be0b0"))
		draw_circle(c,r,WATER)
		draw_circle(c+Vector2(-r*.15,-r*.15),r*.7,Color("a5e3f8"))
		for k in range(2):
			var rr := fmod(clock*20+k*r*.5,r*.9)
			draw_arc(c+Vector2(r*.2,r*.1),rr,0,TAU,32,Color(1,1,1,.35*(1-rr/(r*.9))),2,true)
		var pad := c+Vector2(-r*.45,r*.35)
		draw_circle(pad,minf(22,r*.25),Color("5fb86a"))
		draw_colored_polygon(PackedVector2Array([pad,pad+Vector2(24,-8),pad+Vector2(24,8)]),WATER)
	for w in level.walls:
		_draw_wall(w)
	for s in level.spinners:
		var c: Vector2=s.c
		if phase==Phase.DRAW:
			draw_arc(c,s.half+12,0,TAU,64,Color(1,1,1,.55),3,true)
		var ends := PathSim.spinner_ends(s,t)
		var dir: Vector2=(ends[1]-ends[0]).normalized()
		var side := dir.orthogonal()*PathSim.BAR_HALF_WIDTH
		var shade := Vector2(0,6)
		draw_colored_polygon(PackedVector2Array([ends[0]-side+shade,ends[1]-side+shade,ends[1]+side+shade,ends[0]+side+shade]),Color(0.1,0.15,0.3,.18))
		draw_colored_polygon(PackedVector2Array([ends[0]-side,ends[1]-side,ends[1]+side,ends[0]+side]),Color("8f6bff"))
		draw_circle(ends[0],PathSim.BAR_HALF_WIDTH,Color("8f6bff"))
		draw_circle(ends[1],PathSim.BAR_HALF_WIDTH,Color("8f6bff"))
		draw_line(ends[0]+dir*6,ends[1]-dir*6,Color(1,1,1,.35),4,true)
		draw_circle(c,18,Color("ffc23d"))
		draw_circle(c,8,Color("b98400"))
	for car in level.cars:
		var r := PathSim.car_rect(car,t)
		_draw_car(r,absf(car.offset.x)>=absf(car.offset.y))
	for bee in level.bees:
		if phase==Phase.DRAW:
			_dashed(bee.a,bee.b,Color(1,1,1,.7),4,14)
		_draw_bee(PathSim.bee_position(bee,t),(bee.b-bee.a).x>=0)

func _draw_wall(w: Rect2) -> void:
	Art.panel(self,Rect2(w.position+Vector2(0,7),w.size),Color(0.25,0.15,0.05,.18),12)
	Art.panel(self,w,WOOD_DARK,12)
	Art.panel(self,Rect2(w.position,w.size-Vector2(0,6)),WOOD,12)
	var horizontal := w.size.x>=w.size.y
	var length := w.size.x if horizontal else w.size.y
	for k in range(1,int(length/36)+1):
		var off := k*36.0
		if off>length-12: break
		if horizontal: draw_line(w.position+Vector2(off,6),w.position+Vector2(off,w.size.y-10),Color(WOOD_DARK,.5),2,true)
		else: draw_line(w.position+Vector2(6,off),w.position+Vector2(w.size.x-6,off),Color(WOOD_DARK,.5),2,true)
	draw_line(w.position+Vector2(10,5),w.position+Vector2((w.size.x-10) if horizontal else 10,5 if horizontal else w.size.y-14),Color(1,1,1,.35),3,true)

func _draw_car(r: Rect2, horizontal: bool) -> void:
	var c := r.get_center()
	draw_set_transform(c,0.0 if horizontal else PI*.5)
	var w := r.size.x if horizontal else r.size.y
	var h := r.size.y if horizontal else r.size.x
	var body := Rect2(-w*.5,-h*.5,w,h)
	for k in [-1,1]:
		for e in [-1,1]:
			Art.panel(self,Rect2(Vector2(k*w*.3-10,e*h*.5-7),Vector2(20,14)),Color("2b3442"),5)
	Art.panel(self,Rect2(body.position+Vector2(0,5),body.size),Color(0,0,0,.15),16)
	Art.panel(self,body,Color("ff6b6b"),16)
	Art.panel(self,Rect2(-w*.18,-h*.36,w*.42,h*.72),Color("cfeefe"),10)
	draw_line(Vector2(w*.03,-h*.36),Vector2(w*.03,h*.36),Color("ff6b6b"),4)
	draw_circle(Vector2(w*.44,-h*.3),5,Color("fff3b0"))
	draw_circle(Vector2(w*.44,h*.3),5,Color("fff3b0"))
	draw_set_transform(Vector2.ZERO)

func _draw_bee(p: Vector2, right: bool) -> void:
	var s := 1.0 if right else -1.0
	var flap := absf(sin(clock*28))
	Art.ellipse(self,p+Vector2(0,26),Vector2(20,6),Color(0,0,0,.12))
	Art.ellipse(self,p+Vector2(-4*s,-16),Vector2(11,6+flap*8),Color(1,1,1,.85),-.4*s)
	Art.ellipse(self,p+Vector2(6*s,-16),Vector2(11,6+flap*8),Color(1,1,1,.85),.4*s)
	Art.ellipse(self,p,Vector2(24,18),Color("ffd23f"))
	for k in [-6,6]:
		draw_rect(Rect2(p+Vector2(k*s-3,-16),Vector2(6,32)),Color("3a2c1a"))
	draw_colored_polygon(PackedVector2Array([p+Vector2(-23*s,-4),p+Vector2(-34*s,0),p+Vector2(-23*s,4)]),Color("3a2c1a"))
	draw_circle(p+Vector2(14*s,-4),5,Color.WHITE)
	draw_circle(p+Vector2(15*s,-4),2.6,Art.INK)
	draw_arc(p+Vector2(14*s,5),5,.2,PI-.2,8,Art.INK,2,true)

func _draw_lines() -> void:
	for f in fading:
		_thick(f.points,Color(f.color,f.life*1.5),14)
	for i in range(lines.size()):
		var pts := lines[i]
		if pts.size()<2: continue
		var color: Color=PathSim.COLORS[level.pairs[i].kind]
		if sim:
			if sim.arrived[i]: continue
			pts=PathSim.remaining(pts,sim.travelled[i])
		_thick(pts,Color.WHITE,24)
		_thick(pts,color,15)
		if i==drawing:
			var end := pts[pts.size()-1]
			draw_circle(end,16+sin(clock*10)*3,Color(color,.35))
			draw_circle(end,10,color)
	if blocked_time>0:
		var a := blocked_time/.45
		var c := Color(Art.CORAL,a)
		draw_line(blocked_at+Vector2(-14,-14),blocked_at+Vector2(14,14),c,6,true)
		draw_line(blocked_at+Vector2(-14,14),blocked_at+Vector2(14,-14),c,6,true)

func _draw_homes() -> void:
	for i in range(level.pairs.size()):
		var pair: Dictionary=level.pairs[i]
		var to: Vector2=pair.to
		var color: Color=PathSim.COLORS[pair.kind]
		var pulse := .5+.5*sin(clock*4+i)
		Art.ellipse(self,to+Vector2(0,26),Vector2(58+pulse*4,20+pulse*2),Color(color,.22))
		_ring(to+Vector2(0,26),Vector2(58,20),color,4)
		match pair.kind:
			"boy":
				var jump := 0.0
				if sim and sim.arrived[i]: jump=absf(sin(phase_time*9))*16
				_draw_sprite(haaland,Rect2(to.x-56,to.y-142,112,176),jump+sin(clock*2.2)*2)
			"ball":
				_draw_goal(to)
			"dog":
				_draw_doghouse(to)

func _draw_walkers() -> void:
	# Walkers lower on the screen are drawn in front.
	var order: Array = range(level.pairs.size())
	var place := func(i: int) -> Vector2:
		if sim: return sim.positions[i]
		return level.pairs[i].from
	order.sort_custom(func(a,b): return place.call(a).y<place.call(b).y)
	for i in order:
		var pair: Dictionary=level.pairs[i]
		var p: Vector2=place.call(i)
		var walking := sim!=null and not sim.arrived[i] and phase==Phase.RUN
		var arrived := sim!=null and sim.arrived[i]
		var shake := 0.0
		if phase==Phase.CRASH and i in sim.crash_pair: shake=sin(phase_time*60)*5*maxf(0,1-phase_time)
		p.x+=shake
		var color: Color=PathSim.COLORS[pair.kind]
		if phase==Phase.DRAW and not complete[i] and i!=drawing:
			_ring(p+Vector2(0,26),Vector2(44,15)*(1+.08*sin(clock*5)),color,4)
		var hop := absf(sin(phase_time*13))*8 if walking else 0.0
		match pair.kind:
			"boy":
				if arrived:
					var to: Vector2=pair.to
					p=to+Vector2(-62,6)
					hop=absf(sin(phase_time*9+1))*18
				_shadow(p,30)
				_draw_sprite(boy,Rect2(p.x-36,p.y-118,72,150),hop)
			"ball":
				if arrived:
					p=(pair.to as Vector2)+Vector2(0,-6)
				var spin := sim.travelled[i]/24.0 if sim else 0.0
				_shadow(p,24)
				draw_set_transform(p+Vector2(0,-hop*.6),spin)
				Art.icon(self,"ball",Vector2.ZERO,50,Art.INK)
				draw_set_transform(Vector2.ZERO)
			"dog":
				if arrived:
					p=(pair.to as Vector2)+Vector2(0,30)
					hop=absf(sin(phase_time*9+2))*10
				_shadow(p,28)
				_draw_dog(p+Vector2(0,-hop),walking)

func _draw_hint(finger_only: bool) -> void:
	var guide := level_index<2 and idle_time>1.2 and lines.all(func(l): return l.size()<2) and phase==Phase.DRAW
	if hint_time<=0 and not guide: return
	var solution: Array=level.solution
	for i in range(solution.size()):
		var pts: PackedVector2Array=solution[i]
		var color: Color=PathSim.COLORS[level.pairs[i].kind]
		var alpha := minf(1.0,hint_time*1.5) if hint_time>0 else .8
		if not finger_only:
			for k in range(1,pts.size()): _dashed(pts[k-1],pts[k],Color(color,.75*alpha),8,18)
			continue
		# A "finger" slides along the hint to show the drawing gesture.
		var length := PathSim.polyline_length(pts)
		var travel := fmod(clock*260.0,length+200.0)
		if travel<=length:
			var q := PathSim.point_along(pts,travel)
			draw_circle(q+Vector2(0,4),24,Color(0,0,0,.12*alpha))
			draw_circle(q,22,Color(1,1,1,.92*alpha))
			draw_circle(q,12,Color(color,alpha))

func _draw_crash() -> void:
	var p := sim.crash_point
	var k := minf(1.0,phase_time*5)
	for j in range(8):
		var v := Vector2.from_angle(j*TAU/8+phase_time)
		Art.icon(self,"star",p+v*(30+k*34),22,Color("ffc23d") if j%2==0 else Color.WHITE)
	Art.pill(self,p+Vector2(0,-92),"Bum! Probaj ponovo",24,Color(Art.INK,.92),Color.WHITE)

func _draw_win() -> void:
	var appear := minf(1.0,phase_time*4)
	draw_rect(full_rect(),Color(Art.INK,.5*appear))
	var card := WIN_CARD
	card.position.y+=(1-appear)*60
	Art.shadow(self,card,40,2)
	Art.panel(self,card,Color.WHITE,40)
	var stage := Rect2(card.position+Vector2(16,16),Vector2(card.size.x-32,560))
	Art.stadium(self,stage,clock)
	var hop := absf(sin(clock*5))*16
	if Game.superhero:
		# No hug picture exists for the superhero outfit: they jump side by side.
		var ground := stage.end.y-24
		_draw_sprite(haaland,Rect2(stage.get_center().x-50,ground-420,220,420),absf(sin(clock*5+1))*16)
		_draw_sprite(boy,Rect2(stage.get_center().x-190,ground-280,200,280),hop)
		for j in range(4):
			var q := stage.position+Vector2([70,150,460,540][j],120+sin(clock*3+j)*14)
			_heart(q,14+sin(clock*6+j)*3,Art.CORAL)
	else:
		var h := 520.0
		var w := h*HUG_BOUNDS.size.x/HUG_BOUNDS.size.y
		var pulse := 1.0+sin(clock*6)*.02
		draw_set_transform(Vector2(stage.get_center().x,stage.end.y-6-hop*.6),0,Vector2.ONE*pulse)
		draw_texture_rect_region(hug,Rect2(-w*.5,-h,w,h),HUG_BOUNDS)
		draw_set_transform(Vector2.ZERO)
		for j in range(4):
			var q := stage.position+Vector2([60,120,500,560][j],110+j%2*60+sin(clock*3+j)*14)
			_heart(q,13+sin(clock*6+j)*3,Art.CORAL)
	# Speech bubble with the line Aleksej is saying.
	var text: String=WIN_LINES[win_line][1]
	var bw := clampf(Art.text_width(text,30,true)+60,220,560)
	var bubble := Rect2(card.get_center().x-bw*.5,stage.end.y-40,bw,70)
	Art.shadow(self,bubble,35,1.2)
	Art.panel(self,bubble,Color("fff1c2"),35)
	Art.title(self,text,Vector2(bubble.position.x,bubble.position.y+46),30,Art.INK,bw,HORIZONTAL_ALIGNMENT_CENTER)
	Art.title(self,"Nivo %d pređen!" % (level_index+1),Vector2(card.position.x,stage.end.y+90),36,Art.INK,card.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	for j in range(3):
		var grow := clampf(phase_time*3-j*.35,0,1)
		Art.icon(self,"star",Vector2(card.get_center().x-70+j*70,stage.end.y+132),42*grow,Art.GOLD)

# --- Small drawing helpers -----------------------------------------------------

func _draw_sprite(texture: Texture2D, rect: Rect2, lift: float = 0.0) -> void:
	var bounds: Rect2=SPRITE_BOUNDS.get(texture.resource_path.get_file(),Rect2(Vector2.ZERO,texture.get_size()))
	# Keep the picture's proportions inside rect, standing on its bottom edge.
	var scale_factor := minf(rect.size.x/bounds.size.x,rect.size.y/bounds.size.y)
	var size := bounds.size*scale_factor
	var target := Rect2(Vector2(rect.get_center().x-size.x*.5,rect.end.y-size.y-lift),size)
	draw_texture_rect_region(texture,target,bounds)

func _shadow(p: Vector2, r: float) -> void:
	Art.ellipse(self,p+Vector2(0,28),Vector2(r,r*.32),Color(0.1,0.2,0.1,.18))

func _ring(c: Vector2, radius: Vector2, color: Color, width: float) -> void:
	var pts := Art.ellipse_points(c,radius,0,0,TAU,40)
	draw_polyline(pts,color,width,true)

func _thick(pts: PackedVector2Array, color: Color, width: float) -> void:
	if pts.size()<2: return
	draw_polyline(pts,color,width,true)
	for p in pts: draw_circle(p,width*.5,color)

func _dashed(a: Vector2, b: Vector2, color: Color, width: float, dash: float) -> void:
	var length := a.distance_to(b)
	var dir := (b-a)/maxf(length,.001)
	var off := fmod(clock*40.0,dash*2)
	var s := -dash*2+off
	while s<length:
		var from := maxf(s,0.0)
		var to := minf(s+dash,length)
		if to>from: draw_line(a+dir*from,a+dir*to,color,width,true)
		s+=dash*2

func _heart(c: Vector2, r: float, color: Color) -> void:
	draw_circle(c+Vector2(-r*.5,-r*.2),r*.6,color)
	draw_circle(c+Vector2(r*.5,-r*.2),r*.6,color)
	draw_colored_polygon(PackedVector2Array([c+Vector2(-r*1.05,0),c+Vector2(r*1.05,0),c+Vector2(0,r*1.1)]),color)

func _draw_goal(to: Vector2) -> void:
	var frame := Rect2(to+Vector2(-60,-62),Vector2(120,76))
	Art.panel(self,frame,Color(1,1,1,.55),8)
	for k in range(1,6): draw_line(frame.position+Vector2(k*20,4),frame.position+Vector2(k*20,frame.size.y),Color(0.5,0.6,0.6,.5),1.5,true)
	for k in range(1,4): draw_line(frame.position+Vector2(4,k*19),frame.position+Vector2(frame.size.x-4,k*19),Color(0.5,0.6,0.6,.5),1.5,true)
	Art.line(self,[frame.position+Vector2(0,frame.size.y),frame.position,frame.position+Vector2(frame.size.x,0),frame.end],Color.WHITE,8)
	Art.line(self,[frame.position+Vector2(0,frame.size.y),frame.position,frame.position+Vector2(frame.size.x,0),frame.end],Color(PathSim.COLORS.ball,.5),3)

func _draw_doghouse(to: Vector2) -> void:
	var body := Rect2(to+Vector2(-46,-46),Vector2(92,72))
	Art.panel(self,Rect2(body.position+Vector2(0,6),body.size),Color(0,0,0,.12),10)
	Art.panel(self,body,Color("fff1dc"),10)
	draw_colored_polygon(PackedVector2Array([to+Vector2(-60,-40),to+Vector2(0,-92),to+Vector2(60,-40)]),PathSim.COLORS.dog)
	draw_line(to+Vector2(-60,-40),to+Vector2(60,-40),Color("d63f82"),6,true)
	var door := Rect2(to+Vector2(-20,-22),Vector2(40,48))
	Art.panel(self,door,Color("6b4636"),20)
	draw_rect(Rect2(door.position+Vector2(0,24),Vector2(40,24)),Color("6b4636"))
	Art.ellipse(self,to+Vector2(0,-64),Vector2(10,8),Color("fff1dc"))

func _draw_dog(p: Vector2, walking: bool) -> void:
	var fur := Color("e7b47c")
	var dark := Color("9a6338")
	var step := sin(clock*16)*4 if walking else 0.0
	Art.ellipse(self,p+Vector2(0,8),Vector2(26,18),fur)
	draw_line(p+Vector2(-12,20),p+Vector2(-12+step,30),dark,7,true)
	draw_line(p+Vector2(12,20),p+Vector2(12-step,30),dark,7,true)
	draw_line(p+Vector2(22,2),p+Vector2(32,-10+sin(clock*12)*4),fur,6,true)
	draw_circle(p+Vector2(0,-20),23,fur)
	Art.ellipse(self,p+Vector2(-20,-16),Vector2(8,15),dark,.35)
	Art.ellipse(self,p+Vector2(20,-16),Vector2(8,15),dark,-.35)
	Art.ellipse(self,p+Vector2(0,-10),Vector2(12,9),Color("fbe2c0"))
	draw_circle(p+Vector2(-8,-24),3.6,Art.INK)
	draw_circle(p+Vector2(8,-24),3.6,Art.INK)
	draw_circle(p+Vector2(-7,-25),1.2,Color.WHITE)
	draw_circle(p+Vector2(9,-25),1.2,Color.WHITE)
	Art.ellipse(self,p+Vector2(0,-14),Vector2(5,3.6),Art.INK)
	Art.ellipse(self,p+Vector2(0,-4),Vector2(4,5),Color("ff7a8a"))
	Art.panel(self,Rect2(p+Vector2(-16,-2),Vector2(32,6)),PathSim.COLORS.dog,3)
