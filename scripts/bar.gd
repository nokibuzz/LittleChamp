extends GameScreen
const GLASS := Rect2(132,274,456,822)
## Outer silhouette of a tapered tumbler and its inner cavity: 12 px walls and
## a thick, heavy glass base, like a real bar glass.
const OUTER_TOP := Vector2(132,588)
const OUTER_BOTTOM := Vector2(165,555)
const TOP_Y := 281.0
const BOTTOM_Y := 1096.0
const FLOOR_Y := 1036.0
const RIM := Vector2(228,15)
var INNER_CUP := PackedVector2Array([Vector2(145,288),Vector2(575,288),Vector2(545,FLOOR_Y),Vector2(175,FLOOR_Y)])
## Water is mostly transparent, cola is dark but translucent, milk is opaque.
const BASE_COLORS := [Color(0.56,0.83,0.95,0.42),Color(0.23,0.09,0.05,0.96),Color(0.66,0.44,0.29,1.0)]
const BASE_LABELS := ["Voda", "Coca Cola", "Čokoladno\nmleko"]
const BASE_ICONS := ["water", "cola", "milk"]
const TOPPING_COLORS := [Color("e6f7fc"),Color("efebf6"),Color("ede5fa"),Color("ffe9ec"),Color("fff3cf"),Color("f6efdf")]
var fill := 0.0
var liquid_color := BASE_COLORS[0]
var target_color := BASE_COLORS[0]
var pouring := false
var base := 0
var drinking := false
var mixing := false
var swirl := 0.0
var wave := 0.0
var tilt := 0.0
var motion := DrinkMotion.new()
var ingredients: Array[Dictionary] = []
var recipe := 0
var served := false
var serving_time := 0.0
var active_guest := 0
var drag_kind := ""
var drag_point := Vector2.ZERO
var drag_origin := Vector2.ZERO
var dragging := false
var gesture_id := -2
var last_mix_point := Vector2.ZERO
var base_buttons: Array[GameButton] = []
var topping_buttons: Array[GameButton] = []
var surface_geometry: Dictionary = {}
var consumed := false
var foam := 0.0
var droplets: Array[Vector3] = []

func _ready() -> void:
	super._ready()
	header("Boba bar")
	for i in range(3):
		var index: int=i
		var b := button(Rect2(24+i*228,142,216,94),BASE_LABELS[i],BASE_ICONS[i],Color.WHITE,func(): pass)
		b.caption_size=21
		b.icon_size=50
		b.radius=26
		pin(b,-1)
		b.button_down.connect(func(): start_pouring(index))
		b.button_up.connect(stop_pouring)
		base_buttons.append(b)
	for i in range(Game.INGREDIENTS.size()):
		var kind: String=Game.INGREDIENTS[i]
		var x := 18.0 if i<3 else 608.0
		var y := 430.0+(i%3)*155
		var b := button(Rect2(x,y,94,99),"",kind,TOPPING_COLORS[i],func(): pass)
		b.icon_size=52
		b.radius=26
		b.button_down.connect(func(): begin_ingredient(kind))
		b.button_up.connect(finish_ingredient)
		topping_buttons.append(b)
	pin(button(Rect2(214,1174,226,68),"Posluži","serve",Art.BLUE,serve,Color.WHITE),1)
	pin(button(Rect2(455,1174,146,68),"Gol","ball",Color("fff1c2"),func(): navigate.emit("football")),1)
	pin(button(Rect2(616,1174,68,68),"","reset",Color("eef2f7"),reset_cup),1)
	# Fixed condensation pattern on the outside of the glass (x, y, size).
	var fx := RandomNumberGenerator.new()
	fx.seed=2024
	for i in range(46): droplets.append(Vector3(fx.randf_range(150,570),fx.randf_range(340,1020),fx.randf_range(2.5,6.5)))
	surface_geometry=LiquidGeometry.solve(INNER_CUP,fill,tilt)
	Sound.say("bar")

func start_pouring(index: int) -> void:
	if served: reset_cup()
	base=clampi(index,0,2)
	pouring=true
	consumed=false
	toast_time=0
	Sound.stop_sip()
	if base==1:
		Sound.say("cola")
		notify("Coca Cola nije zdrava",3.5)
	for i in range(base_buttons.size()):
		base_buttons[i].active=i==base
		base_buttons[i].queue_redraw()

func stop_pouring() -> void:
	pouring=false
	Sound.stop_pour()

func begin_ingredient(kind: String) -> void:
	if served: reset_cup()
	drag_kind=kind
	drag_origin=get_local_mouse_position()
	drag_point=drag_origin
	dragging=false

func finish_ingredient() -> void:
	if drag_kind.is_empty(): return
	var kind := drag_kind
	drag_kind=""
	if not dragging or GLASS.has_point(drag_point): add_ingredient(kind)
	dragging=false

func add_ingredient(kind: String) -> void:
	if not Game.INGREDIENTS.has(kind): return
	if ingredients.size()>=24: ingredients.pop_front()
	ingredients.append({"kind":kind,"p":Vector2(Game.rng.randf_range(230,490),330),"v":Vector2(Game.rng.randf_range(-30,30),80),"phase":Game.rng.randf_range(0,TAU),"squash":.45,"spin":Game.rng.randf_range(-.6,.6)})
	wave=14
	Sound.effect("ice" if kind=="ice" else "pop",Game.rng.randf_range(.9,1.15))
	if kind=="berry": target_color=target_color.lerp(Color("ef9cb7"),.1)
	if kind=="lemon": target_color=target_color.lerp(Color("efd889"),.08)
	if ingredients.size()==1 and fill<.08: Sound.say("water")

func reset_cup() -> void:
	cancel_gestures()
	ingredients.clear()
	fill=0
	served=false
	serving_time=0
	consumed=false
	target_color=BASE_COLORS[0]
	liquid_color=target_color
	wave=0
	swirl=0
	foam=0
	motion.reset()
	surface_geometry=LiquidGeometry.solve(INNER_CUP,fill,tilt)
	Sound.effect("bubble")

func serve() -> void:
	if served:
		reset_cup()
		return
	if fill<.04 and ingredients.is_empty():
		notify("Prvo dodaj malo napitka.")
		Sound.say("water")
		return
	cancel_gestures()
	served=true
	serving_time=3
	celebrate()
	Sound.effect("cheer")
	if active_guest==0: Sound.say_sequence(["offer_drink","thanks"])
	else: Sound.say("happy")
	notify("Hvala! Baš je ukusno!",3)

func cancel_gestures() -> void:
	stop_pouring()
	Sound.stop_sip()
	drinking=false
	mixing=false
	drag_kind=""
	dragging=false
	gesture_id=-2
	motion.reset()

func _input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	var p := pointer(event)
	var moving := event is InputEventMouseMotion or event is InputEventScreenDrag
	if moving and not drag_kind.is_empty():
		drag_point=p
		dragging=drag_origin.distance_to(p)>18
	if is_press(event) and GLASS.has_point(p) and not served:
		if gesture_id!=-2: return
		gesture_id=event.index if event is InputEventScreenTouch else -1
		mixing=true
		last_mix_point=p
		wave=13
		for item in ingredients:
			if item.p.distance_to(p)<55: item.squash=.6
		Sound.effect("squish")
	if moving and mixing:
		if event is InputEventScreenDrag and event.index!=gesture_id: return
		var movement := p-last_mix_point
		swirl=clampf(swirl+movement.x*.025,-6,6)
		wave=minf(24,wave+movement.length()*.03)
		last_mix_point=p
	if is_release(event):
		var id: int=event.index if event is InputEventScreenTouch else -1
		if id==gesture_id:
			mixing=false
			gesture_id=-2
		if not drag_kind.is_empty(): call_deferred("finish_ingredient")

func update_motion(gravity: Vector3, delta: float) -> void:
	motion.update(gravity,delta,fill>.001 and not pouring and not served and not mixing and drag_kind.is_empty(),pouring or fill<=.001)
	tilt=lerpf(tilt,motion.slope,minf(delta*6,1))
	drinking=motion.active
	if drinking:
		var was_full := fill>0
		fill=maxf(0,fill-delta*motion.drain_rate())
		wave=16
		Sound.start_sip()
		if was_full and fill<=.001:
			fill=0
			ingredients.clear()
			consumed=true
			drinking=false
			Sound.stop_sip()
			notify("Sve si popio!")
	else:
		Sound.stop_sip()

func _process(delta: float) -> void:
	tick(delta)
	liquid_color=liquid_color.lerp(target_color,minf(1,delta*3))
	wave=move_toward(wave,2.0,delta*7)
	swirl=move_toward(swirl,0.0,delta*1.5)
	if pouring and fill<1:
		fill=minf(1,fill+delta*.3)
		target_color=target_color.lerp(BASE_COLORS[base],minf(delta*2,1))
		wave=16
		if base==1: foam=minf(1,foam+delta*1.6)
		Sound.start_pour()
	else: Sound.stop_pour()
	foam=move_toward(foam,0.0,delta*(.12 if pouring else .07))
	var gravity := Input.get_gravity()
	if gravity.length()<.25: gravity=Input.get_accelerometer()
	update_motion(gravity,delta)
	if served:
		serving_time=maxf(0,serving_time-delta)
		if serving_time==0:
			recipe=(recipe+1)%Game.RECIPES.size()
			active_guest=1-active_guest
			reset_cup()
	surface_geometry=LiquidGeometry.solve(INNER_CUP,fill,tilt)
	var normal: Vector2=surface_geometry.normal
	var level: float=surface_geometry.level
	for item in ingredients:
		var floating: bool=item.kind in ["ice","lemon","foam"]
		var surface_y: float=(level-normal.x*item.p.x)/normal.y
		var goal_y: float=surface_y+26+sin(clock*1.8+item.phase)*7 if floating and fill>.03 else 1008-fmod(item.phase*23,60)
		goal_y=clampf(goal_y,330,1010)
		item.v.y+=(goal_y-item.p.y)*delta*20
		item.v.x+=tilt*delta*110
		item.v*=exp(-delta*4)
		item.p+=item.v*delta
		item.p.x+=sin(clock*2+item.phase)*swirl*delta*9
		item.p.y=clampf(item.p.y,324,1010)
		var edge: float=(item.p.y-288)/748.0*30
		item.p.x=clampf(item.p.x,171+edge,549-edge)
		item.spin=item.get("spin",0.0)+swirl*delta*.3
		item.squash=move_toward(item.squash,0.0,delta*1.2)

func _draw() -> void:
	_draw_scene()
	draw_header()
	band(-1)
	Art.text(self,"IZABERI NAPITAK",Vector2(26,130),16,Art.MUTED)
	Art.text(self,"Drži da sipaš",Vector2(26,264),18,Art.MUTED)
	end_band()
	# Contact shadow on the counter.
	Art.ellipse(self,Vector2(368,1102),Vector2(236,24),Color(0.28,0.16,0.06,.14))
	Art.ellipse(self,Vector2(362,1099),Vector2(206,15),Color(0.28,0.16,0.06,.16))
	# Back of the glass: the cavity is a touch brighter, and the far rim shows.
	draw_colored_polygon(INNER_CUP,Color(1,1,1,.14))
	draw_polyline(Art.ellipse_points(Vector2(360,TOP_Y),RIM-Vector2(12,4),0,PI,TAU,36),Color(1,1,1,.75),2.5,true)
	_draw_base()
	var polygon := PackedVector2Array()
	if not surface_geometry.is_empty() and fill>.001:
		polygon=surface_geometry.polygon
		if polygon.size()>=3: _draw_liquid(polygon)
	for item in ingredients: _draw_ingredient(item)
	if polygon.size()>=3:
		# Items below the surface are seen through the drink.
		draw_colored_polygon(polygon,Color(liquid_color,liquid_color.a*.3))
		_draw_bubbles(polygon)
		_draw_surface(polygon)
	_draw_walls()
	_draw_condensation()
	_draw_rim()
	if pouring and fill<1: _draw_stream()
	if fill<.01 and ingredients.is_empty():
		Art.icon(self,"drop",Vector2(360,600),76,Color(Art.AQUA,.45))
		Art.title(self,"Napravi svoj napitak",Vector2(183,690),26,Art.INK,354,HORIZONTAL_ALIGNMENT_CENTER)
		Art.text(self,"Dodaj sve što voliš",Vector2(183,726),20,Art.MUTED,354,HORIZONTAL_ALIGNMENT_CENTER)
	var names := ["Led","Boba","Žele","Jagoda","Limun","Pena"]
	for i in range(6):
		var x := 18.0 if i<3 else 608.0
		Art.title(self,names[i],Vector2(x,560+(i%3)*155),18,Art.MUTED,94,HORIZONTAL_ALIGNMENT_CENTER)
	if fill>.05 and not pouring and not served and not drinking:
		var hint := Art.pill(self,Vector2(372,1130),"Nagni telefon i popij",19,Color(1,1,1,.9),Art.INK,Vector2(22,8))
		Art.icon(self,"tilt",Vector2(hint.position.x-2,1130),26,Art.BLUE)
	# Compact guest dock keeps the big glass uninterrupted.
	band(1)
	Art.card(self,Rect2(20,1154,680,108),Color.WHITE,30)
	Art.character(self,boy if active_guest==1 else haaland,Rect2(32,1162,62,92),0)
	Art.text(self,"Za Halanda" if active_guest==0 else "Za tebe",Vector2(100,1192),16,Art.MUTED)
	for i in range(2): Art.icon(self,Game.RECIPES[recipe][i],Vector2(120+i*50,1228),30)
	end_band()
	if dragging and not drag_kind.is_empty():
		Art.shadow(self,Rect2(drag_point-Vector2(30,30),Vector2(60,60)),30,1.2)
		Art.icon(self,drag_kind,drag_point,66)
	draw_confetti()
	draw_toast(300)

func _draw_scene() -> void:
	# A warm café back bar with soft bokeh lights and a wooden counter.
	var area := full_rect()
	Art.gradient_rect(self,area,Color("f8f3ec"),Color("efe1cf"))
	for i in range(8):
		var c := Vector2(40+i*92,330+(i*137)%420)
		Art.glow(self,c,60+(i%3)*22,Color(1,.9,.72,.32),5)
	Art.gradient_rect(self,Rect2(area.position.x,640,area.size.x,10),Color(.55,.4,.28,.10),Color(.55,.4,.28,0))
	# The wooden counter runs to the bottom edge on tall screens.
	Art.gradient_rect(self,Rect2(area.position.x,1046,area.size.x,area.end.y-1046),Color("dcb790"),Color("b2835a"))
	Art.gradient_rect(self,Rect2(area.position.x,1046,area.size.x,16),Color("f0d6b5"),Color("dcb790"))
	for i in range(ceili((area.end.y-1080)/30.0)):
		var y := 1080.0+i*30
		draw_line(Vector2(area.position.x,y),Vector2(area.end.x,y+sin(i)*6),Color(.35,.2,.08,.07),2,true)

func _surface_y(x: float) -> float:
	if surface_geometry.is_empty() or fill<=.001: return FLOOR_Y
	var normal: Vector2=surface_geometry.normal
	var level: float=surface_geometry.level
	return (level-normal.x*x)/normal.y

func _outer_x(y: float, right: bool) -> float:
	var t := (y-274.0)/(BOTTOM_Y-274.0)
	return lerpf(OUTER_TOP.y,OUTER_BOTTOM.y,t) if right else lerpf(OUTER_TOP.x,OUTER_BOTTOM.x,t)

func _draw_base() -> void:
	# Thick, heavy glass bottom with refracted drink color and a caustic glint.
	var pts := PackedVector2Array([Vector2(_outer_x(FLOOR_Y,false),FLOOR_Y),Vector2(_outer_x(FLOOR_Y,true),FLOOR_Y)])
	pts.append_array(Art.ellipse_points(Vector2(360,BOTTOM_Y),Vector2(195,14),0,0,PI,32))
	var colors := PackedColorArray()
	for p in pts: colors.append(Color(.86,.94,.98,.55).lerp(Color(.72,.84,.9,.75),clampf((p.y-FLOOR_Y)/70.0,0,1)))
	draw_polygon(pts,colors)
	if fill>.001: draw_colored_polygon(pts,Color(liquid_color,.2*liquid_color.a))
	Art.ellipse(self,Vector2(360,1074),Vector2(120,7),Color(1,1,1,.3))
	draw_polyline(Art.ellipse_points(Vector2(360,BOTTOM_Y),Vector2(195,14),0,0,PI,32),Color(1,1,1,.85),3,true)
	draw_polyline(Art.ellipse_points(Vector2(360,BOTTOM_Y+1),Vector2(196,15),0,0,PI,32),Color(.45,.58,.66,.4),1.5,true)

func _draw_liquid(polygon: PackedVector2Array) -> void:
	var col := liquid_color
	var top_y := INF
	for p in polygon: top_y=minf(top_y,p.y)
	var colors := PackedColorArray()
	for p in polygon:
		var t := clampf((p.y-top_y)/maxf(1,FLOOR_Y-top_y),0,1)
		var shade := col.lightened(.14*(1-t)).darkened(.2*t)
		shade.a=col.a
		colors.append(shade)
	draw_polygon(polygon,colors)
	# Rounded liquid bottom: the cavity floor is a circle seen in perspective.
	var bottom := Color(col.darkened(.2),col.a)
	draw_colored_polygon(Art.ellipse_points(Vector2(360,FLOOR_Y),Vector2(185,12),0,0,PI,24),bottom)
	# Cylinder shading: darker toward both walls, a soft light band inside.
	var bands := [
		[PackedVector2Array([Vector2(140,280),Vector2(198,280),Vector2(226,1050),Vector2(168,1050)]),Color(0,0,0,.16*col.a)],
		[PackedVector2Array([Vector2(522,280),Vector2(580,280),Vector2(552,1050),Vector2(494,1050)]),Color(0,0,0,.12*col.a)],
		[PackedVector2Array([Vector2(244,280),Vector2(286,280),Vector2(298,1050),Vector2(258,1050)]),Color(1,1,1,.08)],
	]
	for band in bands:
		for piece in Geometry2D.intersect_polygons(polygon,band[0]):
			draw_colored_polygon(piece,band[1])

func _surface_ends(polygon: PackedVector2Array) -> Array[Vector2]:
	var normal: Vector2=surface_geometry.normal
	var level: float=surface_geometry.level
	var ends: Array[Vector2]=[]
	for point in polygon:
		if absf(normal.dot(point)-level)<.1: ends.append(point)
	if ends.size()==2 and ends[0].x>ends[1].x: ends.reverse()
	return ends

func _draw_surface(polygon: PackedVector2Array) -> void:
	var ends := _surface_ends(polygon)
	if ends.size()!=2: return
	var center := (ends[0]+ends[1])*.5
	var rx := ends[0].distance_to(ends[1])*.5
	var angle := (ends[1]-ends[0]).angle()
	var ry := maxf(4.0,rx*.065)
	var top := liquid_color.lightened(.22)
	top.a=maxf(.5,liquid_color.a)
	if base==2: top=liquid_color.lightened(.12)
	Art.ellipse(self,center,Vector2(rx,ry),top,angle)
	if foam>.02 and base==1:
		Art.ellipse(self,center-Vector2(0,ry*.4+5*foam),Vector2(rx,ry+9*foam),Color(Color("cfa47a"),.95*foam),angle)
		Art.ellipse(self,center-Vector2(0,ry*.6+8*foam),Vector2(rx*.96,ry*.8+6*foam),Color(Color("ead2b4"),.9*foam),angle)
	# Gently moving meniscus highlight along the front edge.
	var front := PackedVector2Array()
	for i in range(33):
		var a := PI*i/32.0
		var p := center+Vector2(cos(a)*rx,sin(a)*ry).rotated(angle)
		p.y+=sin(clock*4+a*3)*wave*.12*sin(a)
		front.append(p)
	draw_polyline(front,Color(1,1,1,.55 if base!=2 else .35),2.5,true)
	draw_polyline(Art.ellipse_points(center,Vector2(rx,ry),angle,PI,TAU,32),Color(col_dark(),.35),1.5,true)

func col_dark() -> Color:
	return liquid_color.darkened(.35)

func _draw_bubbles(polygon: PackedVector2Array) -> void:
	var count := 30 if base==1 else (8 if base==0 else 0)
	for i in range(count):
		var x := 188+fmod(i*53.7,344)
		var y := FLOOR_Y-12-fmod(clock*(46+i*4)+i*61,760)
		var p := Vector2(x+sin(clock*3+i)*2,y)
		if y<_surface_y(x)+8 or not Geometry2D.is_point_in_polygon(p,polygon): continue
		var r := 1.6+(i%3)*.9
		draw_arc(p,r,0,TAU,10,Color(1,1,1,.5),1.2,true)
		draw_circle(p-Vector2(r*.3,r*.3),r*.35,Color(1,1,1,.7))
	if base==1:
		# Tiny bubbles clinging to the inside of the walls.
		for i in range(14):
			var y := 420+i*42.0
			var p := Vector2(_outer_x(y,i%2==1)+(-16 if i%2==1 else 16),y)
			if y>_surface_y(p.x)+10: draw_circle(p,1.8,Color(1,1,1,.45))

func _highlight(x_top: float, x_bottom: float, width: float, y0: float, y1: float, alpha: float) -> void:
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	var steps := 14
	for i in range(steps+1):
		var t := float(i)/steps
		var y := lerpf(y0,y1,t)
		var x := lerpf(x_top,x_bottom,(y-274.0)/(BOTTOM_Y-274.0))
		pts.append(Vector2(x,y))
		colors.append(Color(1,1,1,alpha*sin(PI*t)*sin(PI*t)))
	for i in range(steps,-1,-1):
		var t := float(i)/steps
		var y := lerpf(y0,y1,t)
		var x := lerpf(x_top,x_bottom,(y-274.0)/(BOTTOM_Y-274.0))+width
		pts.append(Vector2(x,y))
		colors.append(Color(1,1,1,alpha*sin(PI*t)*sin(PI*t)*.6))
	draw_polygon(pts,colors)

func _draw_walls() -> void:
	var left := PackedVector2Array([Vector2(OUTER_TOP.x,TOP_Y),Vector2(INNER_CUP[0].x,TOP_Y),INNER_CUP[3],Vector2(_outer_x(FLOOR_Y,false),FLOOR_Y)])
	var right := PackedVector2Array([Vector2(INNER_CUP[1].x,TOP_Y),Vector2(OUTER_TOP.y,TOP_Y),Vector2(_outer_x(FLOOR_Y,true),FLOOR_Y),INNER_CUP[2]])
	draw_colored_polygon(left,Color(.92,.97,1,.42))
	draw_colored_polygon(right,Color(.92,.97,1,.32))
	# Fresnel edges: glass looks brightest and darkest at its silhouette.
	var edge := Color(.42,.56,.65,.55)
	draw_line(Vector2(OUTER_TOP.x,TOP_Y),Vector2(OUTER_BOTTOM.x,BOTTOM_Y),edge,2.5,true)
	draw_line(Vector2(OUTER_TOP.y,TOP_Y),Vector2(OUTER_BOTTOM.y,BOTTOM_Y),edge,2.5,true)
	draw_line(Vector2(INNER_CUP[0].x,TOP_Y),INNER_CUP[3],Color(1,1,1,.7),1.5,true)
	draw_line(Vector2(INNER_CUP[1].x,TOP_Y),INNER_CUP[2],Color(1,1,1,.55),1.5,true)
	draw_polyline(Art.ellipse_points(Vector2(360,FLOOR_Y),Vector2(185,12),0,0,PI,24),Color(1,1,1,.4),2,true)
	# Specular highlights from a window on the left.
	_highlight(152,182,18,316,980,.75)
	_highlight(182,206,6,350,720,.4)
	_highlight(548,520,10,380,1010,.4)
	_highlight(170,196,10,1000,1090,.5)

func _draw_condensation() -> void:
	if fill<.05: return
	for d in droplets:
		var p := Vector2(d.x,d.y)
		if p.y<_surface_y(p.x)+10: continue
		if p.x<_outer_x(p.y,false)+8 or p.x>_outer_x(p.y,true)-8: continue
		Art.ellipse(self,p+Vector2(0,1.2),Vector2(d.z*.8,d.z*1.05),Color(0,0,0,.07))
		Art.ellipse(self,p,Vector2(d.z*.78,d.z),Color(1,1,1,.3))
		draw_circle(p+Vector2(-d.z*.25,-d.z*.35),d.z*.28,Color(1,1,1,.85))

func _draw_rim() -> void:
	var center := Vector2(360,TOP_Y)
	draw_polyline(Art.ellipse_points(center,RIM,0,PI,TAU,40),Color(.5,.64,.72,.55),2,true)
	draw_polyline(Art.ellipse_points(center,RIM,0,0,PI,40),Color(1,1,1,.95),4,true)
	draw_polyline(Art.ellipse_points(center+Vector2(0,1.5),RIM,0,0,PI,40),Color(.45,.58,.66,.45),1.5,true)
	draw_polyline(Art.ellipse_points(center,RIM-Vector2(12,4),0,0,PI,36),Color(1,1,1,.55),2,true)

func _draw_stream() -> void:
	var top := shift(-1)
	var start := Vector2(132+base*228,238+top)
	var surface := Vector2(360,maxf(_surface_y(360)-4,300))
	var color: Color=BASE_COLORS[base]
	color.a=maxf(.75,color.a)
	var pts := PackedVector2Array()
	for i in range(16):
		var t := i/15.0
		var a := start.lerp(Vector2(360,232+top),t)
		var b := Vector2(360,232+top).lerp(Vector2(360,320),t)
		pts.append(a.lerp(b,t))
	for i in range(1,9):
		var t := i/8.0
		pts.append(Vector2(360+sin(clock*14+t*8)*1.5,lerpf(320,surface.y,t)))
	draw_polyline(pts,color,12,true)
	draw_polyline(pts,Color(1,1,1,.3),3,true)
	Art.ellipse(self,surface+Vector2(0,2),Vector2(30+sin(clock*22)*4,7),Color(color.lightened(.35),.7))
	for i in range(6):
		var a := clock*7+i*TAU/6
		var r := 18+fmod(clock*60+i*13,26)
		draw_circle(surface+Vector2(cos(a)*r,-absf(sin(a))*r*.6),2.5,Color(color.lightened(.3),.7))

func _draw_ingredient(item: Dictionary) -> void:
	var squash: float=item.squash
	var spin: float=item.get("spin",0.0)
	draw_set_transform(item.p,spin if item.kind in ["ice","jelly"] else 0.0,Vector2(1+squash*.3,1-squash*.3))
	match item.kind:
		"ice":
			# Translucent cube with a top face, side face and bright edges.
			draw_colored_polygon(PackedVector2Array([Vector2(-21,-15),Vector2(17,-15),Vector2(27,-25),Vector2(-11,-25)]),Color(1,1,1,.55))
			draw_colored_polygon(PackedVector2Array([Vector2(17,-15),Vector2(27,-25),Vector2(27,13),Vector2(17,23)]),Color(.74,.88,.96,.55))
			Art.panel(self,Rect2(-21,-15,38,38),Color(.86,.95,1,.5),6)
			draw_polyline(PackedVector2Array([Vector2(-21,23),Vector2(-21,-15),Vector2(17,-15),Vector2(27,-25)]),Color(1,1,1,.9),2,true)
			draw_line(Vector2(-12,-6),Vector2(-12,12),Color(1,1,1,.7),3,true)
			draw_line(Vector2(-4,6),Vector2(8,-4),Color(1,1,1,.35),2,true)
		"boba":
			for v in [Vector2(-13,5),Vector2(12,7),Vector2(0,-11),Vector2(-1,17)]:
				draw_circle(v,12.5,Color("2a150c"))
				draw_circle(v+Vector2(-1.5,-1.5),9.5,Color("4b2c1a"))
				draw_circle(v+Vector2(-4,-5),3.4,Color(1,1,1,.75))
		"jelly":
			for v in [Vector2(-12,4),Vector2(12,-2),Vector2(0,-16)]:
				Art.panel(self,Rect2(v-Vector2(12,12),Vector2(24,24)),Color(.6,.38,.88,.78),7)
				Art.panel(self,Rect2(v-Vector2(9,10),Vector2(18,7)),Color(1,1,1,.35),3)
		_:
			Art.icon(self,item.kind,Vector2.ZERO,49)
	draw_set_transform(Vector2.ZERO)
