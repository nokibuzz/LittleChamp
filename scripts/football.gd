extends GameScreen
## Tap actual people and the goal. A pass/return is one atomic animation chain.
## The next pass after 2–3 returns makes Haland shoot instead of looping forever.
enum Phase { READY, PASSING, RETURNING, SHOOTING, RESULT }
const GOAL_RECT := Rect2(210,280,300,168)
const GOAL_TOUCH := Rect2(184,258,352,215)
const HAALAND_TOUCH := Rect2(420,497,220,300)
const FIELD_TOUCH := Rect2(24,250,672,922)
const BOY_BALL := Vector2(238,1032)
const HAALAND_BALL := Vector2(518,755)
const GOAL_CHANCE := 0.75
var phase := Phase.READY
var animating := false
var ball := BOY_BALL
var ball_scale := 1.0
var celebration := false
var last_result := ""
var last_reaction := ""
var shooter := "boy"
var return_count := 0
var max_returns := 2
var result_elapsed := 0.0
var hint_pulse := 0.0
var goals := 0
var attempts := 0
var flight: Tween
var return_button: GameButton

func _ready() -> void:
	super._ready()
	header("Naša mala utakmica")
	return_button=button(Rect2(170,1192,380,66),"Nazad na igru","back",Color.WHITE,func(): navigate.emit("return"))
	pin(return_button,1)
	reset_match()
	Sound.say("pass")

func reset_match() -> void:
	if flight and flight.is_valid(): flight.kill()
	phase=Phase.READY
	animating=false
	ball=BOY_BALL
	ball_scale=1
	celebration=false
	last_result=""
	last_reaction=""
	shooter="boy"
	return_count=0
	max_returns=Game.rng.randi_range(2,3)
	result_elapsed=0
	hint_pulse=1
	confetti.clear()
	queue_redraw()

func handle_tap(point: Vector2) -> void:
	if phase==Phase.RESULT:
		if result_elapsed>=.8 and field_touch().has_point(point): reset_match()
		return
	if phase!=Phase.READY: return
	if HAALAND_TOUCH.has_point(point):
		pass_to_haaland()
	elif GOAL_TOUCH.has_point(point):
		shoot("boy",point)
	elif field_touch().has_point(point):
		hint_pulse=1

## On tall screens the sky grows upward and the grass reaches the bottom bar.
func field_touch() -> Rect2:
	var top := minf(FIELD_TOUCH.position.y,sky_top())
	return Rect2(FIELD_TOUCH.position.x,top,FIELD_TOUCH.size.x,grass_bottom()-top)

func sky_top() -> float:
	return minf(250.0,252.0+shift(-1))

func grass_bottom() -> float:
	return FIELD_TOUCH.end.y+shift(1)

func pass_to_haaland() -> void:
	if phase!=Phase.READY: return
	phase=Phase.PASSING
	animating=true
	Sound.effect("kick")
	fly_to(HAALAND_BALL,.52,90,1.0,func():
		if return_count>=max_returns:
			shoot("haaland",GOAL_RECT.get_center())
		else:
			return_count+=1
			phase=Phase.RETURNING
			Sound.say_sequence(["request_ball","return_pass"])
			# A short visible stop makes ownership/readiness clear to small children.
			flight=create_tween()
			flight.tween_interval(.14)
			flight.tween_callback(func():
				Sound.effect("kick",.95)
				fly_to(BOY_BALL,.55,110,1.0,func():
					phase=Phase.READY
					animating=false
					hint_pulse=1
				)
			)
	)

func shoot(who: String, aim: Vector2) -> void:
	if who=="boy" and phase!=Phase.READY: return
	if who=="haaland" and phase!=Phase.PASSING: return
	shooter=who
	phase=Phase.SHOOTING
	animating=true
	var success := Game.rng.randf()<GOAL_CHANCE
	var target := Vector2(clampf(aim.x,239,481),clampf(aim.y,307,420))
	if who=="haaland" and success:
		target=Vector2(Game.rng.randf_range(242,478),Game.rng.randf_range(313,412))
	if success and absf(target.x-360)<58 and target.y>335:
		target.x=275 if target.x<360 else 445
	if not success:
		# Misses have a visibly different endpoint: a save or a shot past a post.
		if Game.rng.randf()<.5: target=Vector2(360,400)
		else: target=Vector2(142 if Game.rng.randf()<.5 else 578,344)
	Sound.effect("kick",1.08)
	fly_to(target,.76,150,.6,func(): resolve_shot(success))

func fly_to(target: Vector2, duration: float, arc: float, end_scale: float, done: Callable) -> void:
	var start := ball
	var start_scale := ball_scale
	flight=create_tween()
	flight.tween_method(func(t: float):
		ball=start.lerp(target,t)+Vector2(0,-sin(t*PI)*arc)
		ball_scale=lerpf(start_scale,end_scale,t)
	,0.0,1.0,duration)
	flight.tween_callback(done)

func resolve_shot(success: bool) -> void:
	phase=Phase.RESULT
	animating=false
	result_elapsed=0
	attempts+=1
	celebration=success
	last_result="goal" if success else "miss"
	if success:
		goals+=1
		celebrate()
		Sound.effect("cheer")
		Sound.outcome_line("goal")
	else:
		Sound.effect("bubble",.75)
		last_reaction=Sound.loss_reaction()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	if is_press(event):
		handle_tap(pointer(event))

func _process(delta: float) -> void:
	tick(delta)
	hint_pulse=maxf(0,hint_pulse-delta*.6)
	if phase==Phase.RESULT: result_elapsed+=delta

func _draw() -> void:
	Art.background(self,Color("eaf6ef"),Color("f3f8ec"),full_rect())
	draw_header()
	band(-1)
	Art.card(self,Rect2(32,137,656,103),Color.WHITE,27)
	var prompt := "Dodirni Halanda ili gol"
	var sub := "Dodaj loptu ili šutni!"
	match phase:
		Phase.PASSING:
			prompt="Lopta ide Halandu!"
			sub="Tvoja ekipa je u akciji."
		Phase.RETURNING:
			prompt="Haland vraća loptu"
			sub="Sada možeš da šutneš!"
		Phase.SHOOTING:
			prompt="Haland šutira!" if shooter=="haaland" else "Šuuut!"
			sub="Prati loptu..."
		Phase.RESULT:
			prompt="Bravo! Gol!" if celebration else "Uh, promašaj!"
			sub="Dodirni teren i probaj ponovo."
	Art.title(self,prompt,Vector2(48,180),29,Art.INK,624,HORIZONTAL_ALIGNMENT_CENTER)
	Art.text(self,sub,Vector2(48,216),21,Art.MUTED,624,HORIZONTAL_ALIGNMENT_CENTER)
	end_band()
	if sky_top()<250: Art.panel(self,Rect2(24,sky_top(),672,300-sky_top()),Color("8fd3f4"),32)
	Art.stadium(self,Rect2(24,250,672,229),clock)
	var grass := grass_bottom()
	Art.gradient_box(self,Rect2(24,424,672,grass-424),Color("7cc48f"),Color("4fa86c"),28)
	for i in range(0,floori((grass-452)/89.0),2):
		draw_rect(Rect2(30,438+i*89,660,89),Color(1,1,1,.06))
	Art.line(self,[Vector2(58,1145),Vector2(111,461),Vector2(609,461),Vector2(662,1145),Vector2(58,1145)],Color(1,1,1,.7),3)
	Art.line(self,[Vector2(82,791),Vector2(638,791)],Color(1,1,1,.55),3)
	draw_arc(Vector2(360,791),89,0,TAU,48,Color(1,1,1,.6),3,true)
	# Goal and keeper; large forgiving touch bounds surround the actual frame.
	Art.panel(self,GOAL_RECT,Color("eaf5f0"),9)
	for i in range(13): draw_line(Vector2(218+i*23,285),Vector2(218+i*23,445),Color("b3d7ca"),1,true)
	for i in range(7): draw_line(Vector2(215,289+i*24),Vector2(505,289+i*24),Color("b3d7ca"),1,true)
	Art.line(self,[Vector2(210,448),Vector2(210,280),Vector2(510,280),Vector2(510,448)],Color.WHITE,9)
	# A small toy-like keeper makes saved shots visually understandable.
	draw_circle(Vector2(360,365),17,Color("e8bd9b"))
	Art.panel(self,Rect2(335,384,50,47),Color("efcb71"),12)
	Art.line(self,[Vector2(337,395),Vector2(316,385)],Color("efcb71"),12)
	Art.line(self,[Vector2(383,395),Vector2(404,385)],Color("efcb71"),12)
	draw_circle(Vector2(314,384),8,Color.WHITE)
	draw_circle(Vector2(406,384),8,Color.WHITE)
	var bounce := absf(sin(clock*6))*19 if celebration else sin(clock*2)*2
	var boy_rect := Rect2(100,789,166,249)
	var haaland_rect := Rect2(444,510,166,249)
	if phase==Phase.READY:
		var pulse := .5+sin(clock*3)*.15+hint_pulse*.2
		draw_arc(Vector2(527,647),100,0,TAU,64,Color(1,1,1,pulse),4,true)
		Art.icon(self,"ball",Vector2(544,502),29)
		Art.icon(self,"star",Vector2(360,267),30+sin(clock*3)*3,Color("f0ca67"))
	if last_result=="miss":
		boy_rect.position.x+=sin(clock*15)*2
	Art.character(self,boy,boy_rect,bounce)
	Art.character(self,haaland,haaland_rect,bounce)
	Art.icon(self,"ball",ball,44*ball_scale,Art.INK)
	if phase==Phase.RESULT:
		Art.card(self,Rect2(82,534,330,96),Color("fff1c2") if celebration else Color("ffe1d9"),30,1.4)
		Art.title(self,"GOOOL!" if celebration else "PROMAŠAJ",Vector2(97,599),43,Art.INK,300,HORIZONTAL_ALIGNMENT_CENTER)
		Art.icon(self,"reset",Vector2(360,1089),43,Art.INK)
	for i in range(3):
		Art.icon(self,"ball",Vector2(318+i*42,1135),20,Art.INK if return_count>i else Color("b6d4bd"))
	draw_confetti()
