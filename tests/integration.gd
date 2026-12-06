extends Node
## Exercises real scenes and real GUI input, not a copy of the implementation.
var failures: Array[String] = []
var checks := 0
var app: Control
var old_preferences: Array = []
var capture := false

func check(condition: bool, message: String) -> void:
	checks+=1
	if not condition:
		failures.append(message)
		push_error("FAIL: "+message)

func _ready() -> void:
	capture="--capture" in OS.get_cmdline_user_args()
	old_preferences=[Game.superhero,Game.effects,Game.voice,Game.music,Game.piano_relaxed,Game.piano_best.duplicate(),Game.path_progress]
	Game.superhero=false
	Game.effects=false
	Game.voice=false
	Game.music=false
	Sound.sync()
	app=load("res://scenes/main.tscn").instantiate()
	app.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	add_child(app)
	app.size=get_viewport().get_visible_rect().size
	await get_tree().process_frame
	await get_tree().process_frame
	await run()
	Game.superhero=old_preferences[0]
	Game.effects=old_preferences[1]
	Game.voice=old_preferences[2]
	Game.music=old_preferences[3]
	Game.piano_relaxed=old_preferences[4]
	Game.piano_best=old_preferences[5]
	Game.path_progress=old_preferences[6]
	Game.save_preferences()
	Sound.sync()
	Sound.shutdown()
	await get_tree().create_timer(.15).timeout
	print("INTEGRATION: %d checks, %d failures" % [checks,failures.size()])
	get_tree().quit(0 if failures.is_empty() else 1)

func screenshot(name: String) -> void:
	if not capture: return
	await get_tree().create_timer(.25).timeout
	app.current.modulate=Color.WHITE
	app.current.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img: img.save_png("res://dist/preview-%s.png" % name)

func point(p: Vector2) -> Vector2:
	return get_viewport().get_final_transform()*app.stage.get_global_transform()*p

func seed_for_goal(goal: bool) -> int:
	var candidate := RandomNumberGenerator.new()
	for value in range(100):
		candidate.seed=value
		if (candidate.randf()<.75)==goal: return value
	return 0

func wait_phase(view: Control, expected: int) -> bool:
	var deadline := Time.get_ticks_msec()+4000
	while Time.get_ticks_msec()<deadline:
		if view.get("phase")==expected: return true
		await get_tree().create_timer(.025).timeout
	return false

func sensor_frames(bar: Control, gravity: Vector3, frames: int) -> void:
	# Exercise the real Input.get_gravity() -> bar process -> fluid/audio path.
	Input.set_gravity(gravity)
	for i in range(frames): bar._process(1.0/60)
	Input.set_gravity(Vector3.ZERO)

func click(p: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position=point(p)
	Input.parse_input_event(move)
	var press := InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.position=point(p)
	press.pressed=true
	Input.parse_input_event(press)
	await get_tree().process_frame
	press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.position=point(p)
	press.pressed=false
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame

func touch(p: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index=0
	event.position=point(p)
	event.pressed=true
	Input.parse_input_event(event)
	await get_tree().process_frame
	event=InputEventScreenTouch.new()
	event.index=0
	event.position=point(p)
	event.pressed=false
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame

func drag_touch(start: Vector2, finish: Vector2) -> void:
	var press := InputEventScreenTouch.new()
	press.index=0
	press.position=point(start)
	press.pressed=true
	Input.parse_input_event(press)
	await get_tree().process_frame
	var move := InputEventScreenDrag.new()
	move.index=0
	move.position=point(finish)
	move.relative=point(finish)-point(start)
	Input.parse_input_event(move)
	await get_tree().process_frame
	var release := InputEventScreenTouch.new()
	release.index=0
	release.position=point(finish)
	release.pressed=false
	Input.parse_input_event(release)
	await get_tree().process_frame
	await get_tree().process_frame

func press_touch(index: int, p: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index=index
	event.position=point(p)
	event.pressed=true
	Input.parse_input_event(event)
	await get_tree().process_frame

func drag_to(index: int, p: Vector2) -> void:
	var move := InputEventScreenDrag.new()
	move.index=index
	move.position=point(p)
	Input.parse_input_event(move)
	await get_tree().process_frame

func lift_touch(index: int, p: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index=index
	event.position=point(p)
	event.pressed=false
	Input.parse_input_event(event)
	await get_tree().process_frame

func effect_playing(key: String) -> bool:
	return Sound.effects_pool.any(func(p): return p.playing and p.stream and p.stream.resource_path.ends_with(key+".wav"))

func drag_path(points: Array, lift: bool = true) -> void:
	await press_touch(0,points[0])
	for i in range(1,points.size()):
		var a: Vector2=points[i-1]
		var b: Vector2=points[i]
		var steps := maxi(1,ceili(a.distance_to(b)/30.0))
		for k in range(1,steps+1): await drag_to(0,a.lerp(b,float(k)/steps))
	if lift: await lift_touch(0,points[points.size()-1])

func wait_until(view: Control, phase: int, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if view.phase==phase: return true
		await get_tree().create_timer(.03).timeout
	return false

func button_center(b: GameButton) -> Vector2:
	return b.position+b.size*.5

func path_checks() -> void:
	var levels := PathSim.levels()
	check(levels.size()>=30,"Put do Halanda has at least 30 levels (%d)" % levels.size())
	var solved := 0
	var kinds := {}
	var features := {}
	for i in range(levels.size()):
		var lvl: Dictionary=levels[i]
		var ok: bool=lvl.solution.size()==lvl.pairs.size()
		for k in range(lvl.solution.size()): ok=ok and PathSim.path_valid(lvl,k,lvl.solution[k])
		ok=ok and PathSim.run_to_end(lvl,lvl.solution).finished()
		if ok: solved+=1
		else: push_error("Level %d: stored solution does not get everyone home" % (i+1))
		for pair in lvl.pairs: kinds[pair.kind]=true
		for key in ["walls","ponds","bees","spinners","cars"]:
			if not lvl[key].is_empty(): features[key]=true
	check(solved==levels.size(),"Every level is proven solvable by its stored solution (%d/%d)" % [solved,levels.size()])
	check(kinds.size()==3 and features.size()==5,"Levels use three walkers, walls, ponds, bees, spinners and cars")
	check(levels[0].pairs.size()==1 and levels[levels.size()-1].pairs.size()==3,"Levels grow from one walker to three")
	var swap: Dictionary=levels[11]
	var straight: Array = []
	for pair in swap.pairs: straight.append(PackedVector2Array([pair.from,pair.to]))
	var bump := PathSim.run_to_end(swap,straight)
	check(bump.crashed and bump.crash_pair==[0,1],"Two walkers reaching a crossing together bump into each other")
	var bee_level: Dictionary=levels[6]
	var through := PackedVector2Array([bee_level.pairs[0].from,bee_level.pairs[0].to])
	var stung := PathSim.run_to_end(bee_level,[through])
	check(stung.crashed and stung.crash_pair==[0,-1],"A moving bee stops a walker that meets it")

	var view=app.current
	Game.path_progress=0
	view.show_select()
	check(view.phase==view.Phase.SELECT and view.level_buttons[0].visible,"Put do Halanda opens on the level list")
	check(not view.level_buttons[0].disabled and view.level_buttons[1].disabled,"Only the first level is open at the start")
	await touch(button_center(view.level_buttons[1]))
	check(view.phase==view.Phase.SELECT,"A locked level cannot be opened")
	await touch(button_center(view.level_buttons[0]))
	check(view.phase==view.Phase.DRAW and view.level_index==0,"Touching level 1 opens it")
	check(view.play_buttons.all(func(b): return b.visible) and not view.level_buttons[0].visible,"Playing shows Obriši and Pomoć instead of the level list")
	var lvl: Dictionary=view.level
	var from: Vector2=lvl.pairs[0].from
	var to: Vector2=lvl.pairs[0].to
	await drag_path([from,from+Vector2(0,-220)])
	check(view.lines[0].is_empty() and not view.complete[0],"A line that stops before Haland disappears")
	await touch(Vector2(600,700))
	check(view.drawing==-1 and view.lines[0].is_empty(),"Touching empty grass does not start a line")
	view.show_hint()
	check(view.hint_time>0,"Pomoć shows the way")
	await screenshot("path-level1")
	await drag_path([from,to])
	check(view.complete[0] and PathSim.path_valid(lvl,0,view.lines[0]),"Dragging from Aleksej to Haland draws a finished line")
	check(await wait_until(view,view.Phase.RUN,2.0),"Aleksej starts walking when every line is drawn")
	check(await wait_until(view,view.Phase.CHEER,6.0),"Aleksej reaches Haland")
	check(Game.path_progress==1,"Finishing level 1 unlocks level 2")
	var cfg := ConfigFile.new()
	check(cfg.load(Game.PREFS)==OK and cfg.get_value("path","progress",0)==1,"Level progress is saved on the device")
	check(await wait_until(view,view.Phase.WIN,3.0),"The hug screen follows the arrival")
	check(view.win_buttons.all(func(b): return b.visible) and view.win_line==0,"Win screen offers Dalje, Nivoi and Ponovo with Aleksej's line")
	await screenshot("path-win")
	await touch(button_center(view.win_buttons[0]))
	check(view.phase==view.Phase.DRAW and view.level_index==1,"Dalje opens the next level")
	# Walls stop a line where it touches them.
	Game.path_progress=2
	view.open_level(2)
	lvl=view.level
	from=lvl.pairs[0].from
	to=lvl.pairs[0].to
	await drag_path([from,to],false)
	var line: PackedVector2Array=view.lines[0]
	var clear := line.size()>1
	for k in range(1,line.size()): clear=clear and PathSim.segment_clear(lvl,line[k-1],line[k])
	check(clear and not view.complete[0] and line[line.size()-1].y>lvl.walls[0].end.y,"A wall stops the line in front of it")
	await lift_touch(0,to)
	check(view.lines[0].is_empty(),"Lifting the finger removes the stopped line")
	await drag_path(Array(lvl.solution[0]))
	check(view.complete[0],"Going around the wall reaches Haland")
	# Lines that meet at the same time bump and the level restarts.
	Game.path_progress=11
	view.open_level(11)
	lvl=view.level
	await drag_path([lvl.pairs[0].from,lvl.pairs[0].to])
	check(view.complete[0] and view.phase==view.Phase.DRAW,"One finished line waits for the others")
	await drag_path([lvl.pairs[1].from,lvl.pairs[1].to])
	check(view.complete[1],"The ball's line reaches the goal")
	check(await wait_until(view,view.Phase.CRASH,6.0),"Crossing lines at the same moment end in a bump")
	await screenshot("path-crash")
	check(await wait_until(view,view.Phase.DRAW,3.0) and view.lines.all(func(l): return l.is_empty()),"After a bump the level starts again with empty lines")
	view.on_back()
	check(view.phase==view.Phase.SELECT,"Back from a level returns to the level list")
	view.on_back()
	await get_tree().process_frame
	check(app.current_name=="home","Back from the level list returns home")

func fluid_checks() -> void:
	var water=app.current
	var expected_sim := Vector2i((water.full_rect().size*.5).round())
	check(water.sims.size()==2 and water.sims[0].size==expected_sim and water.sims[1].size==expected_sim,"Magic water keeps dye in two half-resolution GPU ping-pong buffers")
	for key in ["fluid_drop","fluid_spread","fluid_swish"]:
		var clip: AudioStream=load("res://assets/audio/sfx/%s.wav" % key)
		check(clip!=null and clip.get_length()>.3,"Magic water sound loads: "+key)
	await screenshot("fluid-empty")
	Game.effects=true
	Sound.suspend(false)
	var before: int=water.stamp_count
	await press_touch(0,Vector2(360,640))
	check(water.fingers.size()==1,"A touch puts a finger into the water")
	check(effect_playing("fluid_drop"),"Every touch plays a water drop")
	var first: Color=water.fingers[0].color
	check(water.shapes.size()>=5 and water.ripples.size()==1 and water.blooms.size()==1,"A touch spawns shapes, a ripple and a color bloom")
	await get_tree().create_timer(.2).timeout
	check(effect_playing("fluid_spread"),"The spreading color plays its own sound")
	for i in range(1,12):
		await drag_to(0,Vector2(360+i*30,640-i*25))
	check(water.stamp_count>before+30,"Dragging smears the color along the finger's path")
	check(water.stirrers.size()>3,"Dragging stirs the water")
	check(effect_playing("fluid_swish"),"A long stroke plays the swish sound")
	var finger_shapes: int=water.shapes.size()
	check(finger_shapes>=8,"Shapes follow the dragging finger")
	await press_touch(1,Vector2(200,1000))
	check(water.fingers.size()==2,"Several fingers paint at once")
	var second: Color=water.fingers[1].color
	check(absf(first.h-second.h)>.05,"Each new touch gets a new color")
	await lift_touch(1,Vector2(200,1000))
	await lift_touch(0,Vector2(690,365))
	check(water.fingers.is_empty(),"Lifting fingers ends their strokes")
	var count_before: int=water.touch_count
	for i in range(8):
		await touch(Vector2(120+i*60,500+i*70))
	check(water.touch_count==count_before+8,"Every tap starts a new color")
	var hues: Array[float] = []
	for i in range(8): hues.append(water.next_color().h)
	var closest := 1.0
	for i in range(8):
		for j in range(i+1,8):
			var d := absf(hues[i]-hues[j])
			closest=minf(closest,minf(d,1.0-d))
	check(closest>.05,"Successive touches never repeat one color")
	await screenshot("fluid")
	if capture:
		# Real frames: the dye must keep drifting and smearing, not freeze or flip.
		await get_tree().create_timer(2.5).timeout
		await screenshot("fluid-flow")
	Game.effects=false
	Sound.sync()
	water.press(5,Vector2(62,76))
	check(not water.fingers.has(5),"Touching a header button does not paint")
	await touch(Vector2(62,76))
	check(app.current_name=="home","The back button leaves the water")
	app.open_screen("fluid")
	water=app.current
	await get_tree().process_frame
	# Two simulated minutes of constant painting stay bounded.
	water.set_process(false)
	for i in range(2400):
		if i%40==0:
			water.press(i%3,Vector2(100+(i*7)%520,200+(i*13)%960))
		elif i%40<30:
			water.move(i%3,Vector2(100+(i*11)%520,200+(i*5)%960))
		elif i%40==35:
			water.release(i%3)
		water._process(.05)
	check(water.shapes.size()<=water.MAX_SHAPES and water.stirrers.size()<=water.MAX_STIRRERS and water.ripples.size()<=water.MAX_RIPPLES,"Long painting keeps effects bounded")
	check(water.pending_stamps.is_empty() and water.blooms.size()<20,"Stamps are flushed every frame")
	water.cancel_gestures()
	var drops: int=water.ambient_drops
	for i in range(720): water._process(1.0/60)
	check(water.idle>6 and water.ambient_drops>drops,"Idle water keeps moving with quiet ambient drops")
	water.set_process(true)
	app.open_settings()
	check(water.process_mode==Node.PROCESS_MODE_DISABLED,"Settings pause the water")
	app.close_settings()
	check(water.fingers.is_empty(),"Closing settings cancels held fingers")

func run() -> void:
	check(app.current_name=="home","Starts on activity selection")
	check(Game.child_name=="Aleksej" and Game.child_genitive=="Alekseja","Private profile personalizes the name and Serbian cases")
	check(app.current.hug!=null,"Home includes the personalized hug illustration")
	for key in ["happy","offer_drink","request_ball","lose_meme","lose_corner","bar","cola","thanks","bravo","piano","pass","return_pass","shoot","goal"]:
		var clip: AudioStream=load("res://assets/audio/voice/%s.mp3" % key)
		check(clip!=null and clip.get_length()>.4,"Local voice clip loads: "+key)
	for key in ["path_intro","path_retry","path_win_level","path_win_yupi","path_win_to","path_win_bravo","path_win_abela"]:
		var clip: AudioStream=load("res://assets/audio/voice/%s.mp3" % key)
		check(clip!=null and clip.get_length()>.3,"Local voice clip loads: "+key)
	await screenshot("home")
	await click(Vector2(500,1176))
	check(Game.superhero,"Superhero outfit selects through real button input")
	check(app.current.boy.resource_path.ends_with("boy-hero.png"),"Outfit changes actual character texture")
	await screenshot("superhero")
	await click(Vector2(180,1176))
	check(not Game.superhero,"Football outfit selects through button input")
	await touch(Vector2(500,1176))
	check(Game.superhero,"Touchscreen selects superhero outfit")
	await touch(Vector2(180,1176))
	check(not Game.superhero,"Touchscreen selects football outfit")
	check(app.current.buttons.filter(func(b): return b.style=="card").size()==5,"Home offers bar, piano, football, magic water and path cards")
	await touch(Vector2(330,1057))
	check(app.current_name=="path","Home card opens Put do Halanda through touch")
	await path_checks()
	app.open_screen("home")
	await get_tree().process_frame
	await touch(Vector2(330,964))
	check(app.current_name=="fluid","Home card opens the magic water through touch")
	await fluid_checks()
	app.open_screen("home")
	await get_tree().process_frame
	await click(Vector2(330,685))
	check(app.current_name=="bar","Home card opens bar through input dispatch")
	if app.current_name!="bar": return
	var bar=app.current
	bar.set_process(false)
	check(not bar.buttons.any(func(b): return b.caption=="Popij"),"Drinking has no required button in the new UI")
	Game.voice=true
	Sound.suspend(false)
	await touch(Vector2(360,187))
	check(Sound.last_voice=="cola" and Sound.voice_player.playing,"Touching cola plays its spoken warning")
	Sound.say("water")
	check(Sound.last_voice=="cola","Low-priority prompts cannot interrupt the cola warning")
	Game.voice=false
	Sound.sync()
	bar.start_pouring(1)
	for i in range(400): bar._process(1.0/60)
	bar.stop_pouring()
	check(is_equal_approx(bar.fill,1.0),"Pouring clamps at full glass")
	check(bar.BASE_LABELS[1]=="Coca Cola" and bar.BASE_LABELS[2].contains("Čokoladno"),"Real drink choices replace color names")
	check(bar.toast=="Coca Cola nije zdrava","Coca Cola selection explains the warning")
	check(absf(bar.target_color.r-bar.BASE_COLORS[1].r)<.01,"Cola pours the cola color")
	check(bar.GLASS.size.y>=800 and bar.GLASS.size.x>=450,"Glass occupies the main activity height")
	check(not Sound.pouring.playing,"Full glass does not leave pouring audio running")
	for i in range(100): bar.add_ingredient(Game.INGREDIENTS[i%6])
	check(bar.ingredients.size()==24,"Repeated toppings remain bounded")
	for i in range(200): bar._process(1.0/60)
	var contained := true
	for item in bar.ingredients:
		contained=contained and Geometry2D.is_point_in_polygon(item.p,bar.INNER_CUP)
	check(contained,"All decorations settle inside the glass")
	bar.reset_cup()
	bar.start_pouring(1)
	for i in range(240): bar._process(1.0/60)
	bar.stop_pouring()
	for kind in ["ice","boba","berry","lemon"]: bar.add_ingredient(kind)
	for i in range(200): bar._process(1.0/60)
	await screenshot("bar-cola")
	bar.reset_cup()
	bar.start_pouring(2)
	for i in range(200): bar._process(1.0/60)
	bar.stop_pouring()
	for kind in ["ice","boba","foam"]: bar.add_ingredient(kind)
	for i in range(200): bar._process(1.0/60)
	bar.fill=.72
	for i in range(90): bar._process(1.0/60)
	bar.surface_geometry=LiquidGeometry.solve(bar.INNER_CUP,bar.fill,bar.tilt)
	await screenshot("bar")
	Game.voice=true
	Sound.suspend(false)
	bar.serve()
	check(bar.served,"A custom drink can be served")
	check(Sound.last_voice=="offer_drink" and Sound.voice_player.playing,"Serving starts the child's offer before the adult reply")
	Sound.say("water")
	check(Sound.last_voice=="offer_drink","Ordinary hints cannot interrupt the child's spoken offer")
	# Bound the wait: backgrounding intentionally stops audio without emitting
	# finished, so a lost window focus must fail the check rather than hang QA.
	await get_tree().create_timer(Sound.voice_player.stream.get_length()+.3).timeout
	check(Sound.last_voice=="thanks","The adult's reply plays after the child's audio finishes")
	Game.voice=false
	Sound.sync()
	check(Sound.voice_queue.is_empty() and not Sound.dialogue_active,"Disabling speech clears pending dialogue")
	bar._process(3.1)
	check(not bar.served and bar.fill==0 and bar.ingredients.is_empty(),"Serving returns to a clean glass")
	check(bar.recipe==1,"Next guest gets next visual recipe")
	bar.serve()
	check(not bar.served,"Empty glass prompts for water instead of locking the game")
	# Actual tap on ingredient button must add exactly once.
	await click(Vector2(65,479))
	check(bar.ingredients.size()==1,"Ingredient tap adds once through actual GUI")
	await touch(Vector2(65,634))
	check(bar.ingredients.size()==2,"Touchscreen ingredient adds exactly once")
	await drag_touch(Vector2(65,479),Vector2(360,650))
	check(bar.ingredients.size()==3,"Dragging a topping into glass adds exactly once")
	await drag_touch(Vector2(65,479),Vector2(10,950))
	check(bar.ingredients.size()==3,"Dragging outside glass cancels the topping")
	bar.start_pouring(0)
	for i in range(100): bar._process(1.0/60)
	bar.stop_pouring()
	bar.motion.reset()
	sensor_frames(bar,Vector3(0,-9.81,0),31)
	check(is_equal_approx(bar.fill,.5),"Upright phone never drains a drink")
	Game.effects=true
	Sound.suspend(false)
	sensor_frames(bar,Vector3(8.496,-4.905,0),60)
	check(bar.drinking and bar.fill<.5,"Sideways phone tilt drinks without pressing a button")
	check(Sound.sipping.playing,"Drinking starts a continuous sipping sound")
	bar.surface_geometry=LiquidGeometry.solve(bar.INNER_CUP,bar.fill,bar.tilt)
	await screenshot("bar-drinking")
	sensor_frames(bar,Vector3(0,-9.81,0),60)
	check(not bar.drinking and not Sound.sipping.playing,"Returning upright stops sipping")
	bar.motion.reset()
	bar.fill=.5
	sensor_frames(bar,Vector3(0,0,-9.81),61)
	check(is_equal_approx(bar.fill,.5),"A flat starting position is calibrated without accidental drinking")
	sensor_frames(bar,Vector3(0,-8.496,-4.905),600)
	check(bar.fill==0 and bar.ingredients.is_empty() and not Sound.sipping.playing,"Tipping from a flat starting position empties the cup and stops sound")
	bar.fill=.5
	bar.motion.reset()
	sensor_frames(bar,Vector3(0,-9.81,0),1)
	sensor_frames(bar,Vector3(0,-4.905,8.496),60)
	check(bar.drinking,"Tipping toward the mouth also drinks")
	sensor_frames(bar,Vector3.ZERO,1)
	check(not bar.drinking and not Sound.sipping.playing,"Missing sensor data never drains or leaves a sound running")
	Game.effects=false
	Sound.sync()
	bar.cancel_gestures()
	bar.start_pouring(2)
	# Ten minutes of simulated gameplay tests bounds without claiming device FPS.
	for frame in range(36000):
		if frame%60==0: bar.add_ingredient(Game.INGREDIENTS[(frame/60)%6])
		bar._process(1.0/60)
	bar.stop_pouring()
	check(bar.ingredients.size()==24 and is_finite(bar.fill) and bar.fill<=1,"Ten simulated minutes keep water and decoration count bounded")
	bar.start_pouring(0)
	bar.drinking=true
	app.open_settings()
	check(bar.process_mode==Node.PROCESS_MODE_DISABLED,"Settings pause gameplay")
	app.close_settings()
	check(not bar.pouring and not bar.drinking,"Closing settings cancels held gestures")
	for amount in [0.0,.05,.5,1.0]:
		for angle in [-1.05,0.0,1.05]:
			var liquid := LiquidGeometry.solve(bar.INNER_CUP,amount,angle)
			var expected: float=LiquidGeometry.area(bar.INNER_CUP)*amount
			check(absf(LiquidGeometry.area(liquid.polygon)-expected)<3,"Liquid volume stays constant while tilting (%s, %s)" % [amount,angle])
	app.open_screen("piano")
	await get_tree().process_frame
	var piano=app.current
	piano.set_process(false)
	Game.piano_relaxed=true
	check(piano.state==piano.State.MENU and piano.song_buttons.size()==Game.SONGS.size(),"Piano opens on a list of real songs")
	check(Game.note_to_midi("C4")==60 and Game.note_to_midi("A4")==69 and Game.note_to_midi("F#3")==54,"Note names map to the right pitches")
	for index in range(Game.SONGS.size()):
		var song_chart: Array=Game.song_chart(index)
		var valid := song_chart.size()>=25
		for i in range(song_chart.size()):
			var tile: Dictionary=song_chart[i]
			valid=valid and tile.lane>=0 and tile.lane<=3 and Sound.piano_notes.has(tile.midi) and (tile.bass<0 or Sound.piano_notes.has(tile.bass))
			if i>0: valid=valid and tile.lane!=song_chart[i-1].lane
		check(valid,"Song %d is a full melody on real piano samples without lane repeats" % index)
	var first_card: GameButton=piano.song_buttons[0]
	await click(first_card.position+first_card.size*.5)
	check(piano.state==piano.State.PLAYING and piano.song==0,"Tapping a song card starts that song")
	var chart: Array=Game.song_chart(0)
	piano._process(20)
	check(piano.index==0 and not piano.started and is_equal_approx(piano.scroll,piano.START_SCROLL),"The first tile waits for the child")
	check(piano.hit_lane(chart[0].lane),"The KRENI tile starts the song")
	piano._process(30)
	check(piano.waiting() and not piano.failed and piano.index==1,"Relaxed mode: the next tile waits at the bottom indefinitely")
	Game.voice=true
	Sound.suspend(false)
	var wrong: int=(int(chart[1].lane)+1)%4
	check(not piano.hit_lane(wrong) and piano.failed,"Wrong lane ends the piano attempt")
	check(piano.last_reaction in Game.LOSS_REACTIONS and Sound.last_voice==piano.last_reaction,"Piano loss plays one of the child reactions")
	var first_reaction: String=piano.last_reaction
	piano.hit_lane(wrong)
	piano._process(.1)
	check(piano.failed and piano.index==1 and piano.last_reaction==first_reaction,"Repeated taps cannot replay loss feedback or advance the failed song")
	piano._process(2)
	check(piano.state==piano.State.RESULT and piano.completion_buttons[0].visible,"Piano loss offers immediate replay")
	await screenshot("piano-loss")
	var replay: GameButton=piano.completion_buttons[0]
	await touch(replay.position+replay.size*.5)
	check(piano.state==piano.State.PLAYING and not piano.failed and piano.index==0,"Touch replay starts a fresh piano attempt")
	Game.voice=false
	Sound.sync()
	await click(Vector2(chart[0].lane*180+90,1100))
	check(piano.index==1 and piano.started,"Board accepts real pointer input")
	piano.select_song(0)
	await touch(Vector2(chart[0].lane*180+90,1100))
	check(piano.index==1,"Board accepts touchscreen input")
	Game.piano_relaxed=false
	piano.select_song(0)
	piano.hit_lane(chart[0].lane)
	for i in range(240): piano._process(1.0/60)
	check(piano.failed and piano.missed==1,"Fast mode: a tile that slips past ends the attempt")
	Game.piano_relaxed=true
	for song in range(Game.SONGS.size()):
		piano.select_song(song)
		var notes: Array=Game.song_chart(song)
		for i in range(notes.size()):
			check(piano.hit_lane(notes[i].lane),"Song %d note %d is playable" % [song,i])
			piano._process(.2)
		check(piano.completed and piano.stars()==3,"Song %d completes with three stars" % song)
		piano._process(1.5)
		check(piano.state==piano.State.RESULT and piano.completion_buttons[0].visible,"Replay appears after completion")
		check(int(Game.piano_best.get(Game.SONGS[song].name,0))==3,"Best result is remembered for song %d" % song)
	await screenshot("piano-complete")
	piano.select_song(3)
	var ode: Array=Game.song_chart(3)
	for i in range(9):
		piano.hit_lane(ode[i].lane)
		piano._process(.25)
	await screenshot("piano")
	piano.show_menu()
	await screenshot("piano-menu")
	app._navigate("football")
	await get_tree().process_frame
	var football=app.current
	check(football.buttons.size()==3,"Football has navigation controls but no pass or shoot button")
	check(football.max_returns in [2,3],"Each round chooses a return limit of two or three")
	await touch(Vector2(360,970))
	check(football.phase==football.Phase.READY and football.return_count==0,"Touching empty grass does not shoot")
	Game.voice=true
	Sound.suspend(false)
	Game.rng.seed=seed_for_goal(true)
	await touch(football.GOAL_RECT.get_center())
	check(football.phase==football.Phase.SHOOTING,"Touching the goal shoots directly")
	await touch(football.HAALAND_TOUCH.get_center())
	check(football.phase==football.Phase.SHOOTING and football.return_count==0,"Touches during a shot cannot start a pass")
	check(await wait_phase(football,football.Phase.RESULT),"Player shot animation reaches a result")
	check(football.last_result=="goal" and football.shooter=="boy","The child's shot can score")
	check(Sound.last_voice=="goal","A goal plays the spoken congratulations")
	await screenshot("football-goal")
	await get_tree().create_timer(.9).timeout
	await touch(Vector2(360,970))
	check(football.phase==football.Phase.READY and football.return_count==0,"A field touch replays after a result without a button")
	Game.rng.seed=seed_for_goal(false)
	await touch(football.GOAL_RECT.get_center())
	check(await wait_phase(football,football.Phase.RESULT),"Miss animation reaches a result")
	check(football.last_result=="miss" and not football.celebration,"The child's shot can miss")
	check(football.last_reaction in Game.LOSS_REACTIONS and Sound.last_voice==football.last_reaction,"A missed goal plays a child reaction")
	var miss_attempts: int=football.attempts
	await touch(football.GOAL_RECT.get_center())
	check(football.attempts==miss_attempts,"Immediate repeated taps cannot retrigger a shot result")
	await screenshot("football-miss")
	Game.voice=false
	Sound.sync()
	for limit in [2,3]:
		football.reset_match()
		football.max_returns=limit
		for count in range(limit):
			await touch(football.HAALAND_TOUCH.get_center())
			check(football.phase in [football.Phase.PASSING,football.Phase.RETURNING],"Touching Haland starts a pass")
			await touch(football.GOAL_RECT.get_center())
			check(await wait_phase(football,football.Phase.READY),"Haland returns the ball before the quota")
			check(football.return_count==count+1 and football.ball.distance_to(football.BOY_BALL)<.1,"A completed return gives the child the ball exactly once")
		var before_shot: int=football.attempts
		Game.rng.seed=seed_for_goal(limit==2)
		await touch(football.HAALAND_TOUCH.get_center())
		check(await wait_phase(football,football.Phase.RESULT),"Haland shoots after reaching the return limit")
		check(football.shooter=="haaland" and football.return_count==limit,"Haland never exceeds the return quota")
		check(football.attempts==before_shot+1,"Haland takes exactly one shot")
		check(football.last_result==("goal" if limit==2 else "miss"),"Haland can both score and miss")
	football.reset_match()
	await screenshot("football")
	app._navigate("return")
	check(app.current_name=="piano","Football returns to originating activity")
	check(Sound.voice_queue.is_empty(),"Navigation cancels the previous scene's pending dialogue")
	app.open_settings()
	await get_tree().process_frame
	await screenshot("settings")
	app.modal.toggle("effects")
	check(Game.effects,"Sound settings update preferences")
	Game.save_preferences()
	var cfg := ConfigFile.new()
	check(cfg.load(Game.PREFS)==OK and cfg.get_value("preferences","effects")==true,"Preferences persist locally")
	Sound.suspend(true)
	Sound.effect("pop")
	Sound.say("bravo")
	Sound.start_pour()
	check(not Sound.voice_player.playing and not Sound.pouring.playing,"Background state prevents sound playback")
	Sound.suspend(false)
	app.close_settings()
	var reactions_seen := {}
	for value in range(30):
		Game.rng.seed=value
		reactions_seen[Sound.loss_reaction()]=true
	check(reactions_seen.size()==2,"Both requested loss reactions can be selected")
	check(reactions_seen.has("lose_meme") and reactions_seen.has("lose_corner"),"Loss reactions use only the two requested child clips")
	# Multiple aspect ratios retain one uniform scale and all controls on screen.
	for dims in [Vector2(360,640),Vector2(412,915),Vector2(800,1280),Vector2(1080,2400)]:
		app.size=dims
		app._layout()
		check(is_equal_approx(app.stage.scale.x,app.stage.scale.y),"Uniform layout at "+str(dims))
		check(app.stage.position.x>=-.01 and app.stage.position.y>=-.01,"No clipping at "+str(dims))
	# Tall phones (e.g. 1080×2412, 20:9) are filled edge to edge: no letterbox.
	for dims in [Vector2(1080,2412),Vector2(800,1280)]:
		app.size=dims
		app._layout()
		for screen_name in ["home","bar","piano","football","fluid","path"]:
			app.open_screen(screen_name)
			await get_tree().process_frame
			var view: GameScreen=app.current
			var shown: Rect2=app.stage.get_transform()*view.full_rect()
			check(shown.position.distance_to(Vector2.ZERO)<1 and shown.size.distance_to(dims)<1,"%s background covers the whole %s screen" % [screen_name,str(dims)])
			var area := Rect2(Vector2.ZERO,dims).grow(1)
			var lowest := 0.0
			var highest: float=dims.y
			for b in view.buttons:
				if not b.visible: continue
				var r: Rect2=app.stage.get_transform()*Rect2(b.position,b.size)
				check(area.encloses(r),"%s control stays on the %s screen" % [screen_name,str(dims)])
				highest=minf(highest,r.position.y)
				lowest=maxf(lowest,r.end.y)
			if dims.y/dims.x>1280.0/720.0+.01:
				check(highest<dims.y*.06,"%s top controls move up to the edge on %s" % [screen_name,str(dims)])
				if screen_name!="fluid": check(lowest>dims.y*.9,"%s bottom controls move down to the edge on %s" % [screen_name,str(dims)])
			if screen_name=="fluid":
				var water: Rect2=app.stage.get_transform()*Rect2(view.display.position,view.display.size)
				check(water.size.distance_to(dims)<1,"Magic water fills the whole %s screen" % str(dims))
				check(view.sims[0].size.y>640 or dims.y/dims.x<=1280.0/720.0,"Magic water simulates the extra screen height")
	app.size=get_viewport().get_visible_rect().size
	app._layout()
