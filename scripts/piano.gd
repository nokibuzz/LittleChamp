extends GameScreen
## Piano Tiles: tiles scroll down four lanes; tapping the lowest tile plays the
## next note of a real song (with a left-hand bass). "Lagano" lets the tile wait
## at the bottom; "Brzo" is the classic rule set where a missed tile ends the run
## and the tempo slowly rises. A wrong lane always ends the attempt.
enum State { MENU, PLAYING, RESULT }
const BOARD := Rect2(0,150,720,1130)
const LANE_W := 180.0
const ROW := 250.0
const HIT_Y := 1258.0
const START_SCROLL := -0.42
const LANE_COLORS := [Color("21c4f3"),Color("8b5cf6"),Color("ff4f9a"),Color("ffb21e")]
const PRAISE := ["Super!","Bravo!","Odlično!","Sjajno!","Ti si zvezda!"]
var state := State.MENU
var song := 0
var chart: Array = []
var index := 0
var scroll := START_SCROLL
var started := false
var completed := false
var failed := false
var hit_times: PackedFloat32Array = []
var fail_rect := Rect2()
var missed := -1
var result_delay := 0.0
var last_reaction := ""
var particles: Array[Dictionary] = []
var floaters: Array[Dictionary] = []
var song_buttons: Array[GameButton] = []
var mode_buttons: Array[GameButton] = []
var menu_buttons: Array[GameButton] = []
var completion_buttons: Array[GameButton] = []
var decoration := Control.new()

func _ready() -> void:
	super._ready()
	header("Piano Tiles",Color.WHITE)
	for i in range(Game.SONGS.size()):
		var choice: int=i
		var data: Dictionary=Game.SONGS[i]
		var b := button(Rect2(28,306+i*116,664,104),data.name,"music",Color.WHITE,func(): select_song(choice))
		b.style="card"
		var count: int=Game.song_chart(i).size()
		b.subtitle="%s · %d %s" % [data.subtitle,count,"pločice" if count%10 in [2,3,4] and not (count%100 in [12,13,14]) else "pločica"]
		b.icon_tile=data.color
		b.icon_size=40
		b.caption_size=27
		b.trailing="play"
		b.radius=28
		song_buttons.append(b)
		menu_buttons.append(b)
	mode_buttons.append(button(Rect2(36,934,320,68),"Lagano","drop",Color.WHITE,func(): set_relaxed(true)))
	mode_buttons.append(button(Rect2(364,934,320,68),"Brzo","star",Color.WHITE,func(): set_relaxed(false)))
	menu_buttons.append_array(mode_buttons)
	var field := button(Rect2(170,1150,380,72),"Na teren","ball",Color("fff1c2"),func(): navigate.emit("football"))
	pin(field,1)
	menu_buttons.append(field)
	completion_buttons.append(button(Rect2(96,742,528,80),"Još jednom!","reset",Art.BLUE,func(): select_song(song),Color.WHITE))
	completion_buttons.append(button(Rect2(96,836,528,70),"Daj gol sa Halandom","ball",Color("fff1c2"),func(): navigate.emit("football")))
	completion_buttons.append(button(Rect2(96,918,528,70),"Druga pesma","list",Color("eef1f8"),func(): show_menu()))
	for b in completion_buttons: b.caption_size=25
	# Best-star badges are drawn above the song cards but never take input.
	decoration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	decoration.mouse_filter=Control.MOUSE_FILTER_IGNORE
	decoration.draw.connect(_draw_decoration)
	add_child(decoration)
	show_menu()
	Sound.say("piano")

func set_relaxed(value: bool) -> void:
	Game.piano_relaxed=value
	Game.save_preferences()
	Sound.effect("pop")
	_refresh_modes()

func _refresh_modes() -> void:
	for i in range(mode_buttons.size()):
		var selected := Game.piano_relaxed==(i==0)
		var b := mode_buttons[i]
		b.style="solid" if selected else "ghost"
		b.fill=Art.PURPLE if selected else Color(1,1,1,0)
		b.ink=Color.WHITE if selected else Color(1,1,1,.7)
		b.elevation=1.0 if selected else 0.0
		b.queue_redraw()

func _set_state(value: State) -> void:
	state=value
	for b in menu_buttons: b.visible=state==State.MENU
	for b in completion_buttons: b.visible=state==State.RESULT
	queue_redraw()

func show_menu() -> void:
	completed=false
	failed=false
	_refresh_modes()
	_set_state(State.MENU)

func on_back() -> void:
	if state!=State.MENU: show_menu()
	else: navigate.emit("home")

func select_song(choice: int) -> void:
	song=clampi(choice,0,Game.SONGS.size()-1)
	chart=Game.song_chart(song)
	index=0
	scroll=START_SCROLL
	started=false
	completed=false
	failed=false
	missed=-1
	fail_rect=Rect2()
	result_delay=0
	last_reaction=""
	hit_times=PackedFloat32Array()
	hit_times.resize(chart.size())
	hit_times.fill(-1.0)
	particles.clear()
	floaters.clear()
	confetti.clear()
	completion_buttons[0].caption="Još jednom!"
	_set_state(State.PLAYING)

## The board stretches from under the pinned HUD to the bottom edge.
func board() -> Rect2:
	var top := BOARD.position.y+shift(-1)
	return Rect2(BOARD.position.x,top,BOARD.size.x,BOARD.end.y+shift(1)-top)

func hit_y() -> float:
	return HIT_Y+shift(1)

func tile_rect(i: int) -> Rect2:
	var tile: Dictionary=chart[i]
	var bottom: float=hit_y()-(float(tile.start)-scroll)*ROW
	var height: float=tile.rows*ROW
	return Rect2(tile.lane*LANE_W+5,bottom-height+5,LANE_W-10,height-10)

func speed() -> float:
	var base: float=Game.SONGS[song].speed
	return base*.8 if Game.piano_relaxed else base*1.12+index*.012

func progress() -> float:
	return float(index)/maxf(1,chart.size())

func stars() -> int:
	return 3 if completed else mini(2,int(progress()*3.0))

func hit_lane(lane: int, tap_y: float = -1.0) -> bool:
	if state!=State.PLAYING or completed or failed or lane<0 or lane>3 or index>=chart.size(): return false
	var tile: Dictionary=chart[index]
	if lane!=int(tile.lane):
		var y := tap_y if tap_y>=0 else hit_y()-ROW*.5
		fail_rect=Rect2(lane*LANE_W+5,y-ROW*.5,LANE_W-10,ROW-10)
		lose_song()
		return false
	Sound.piano(tile.midi)
	if tile.bass>=0: Sound.piano(tile.bass,-14.0)
	hit_times[index]=clock
	_burst(tile_rect(index).get_center(),LANE_COLORS[lane])
	index+=1
	started=true
	if index%10==0 and index<chart.size():
		floaters.append({"text":PRAISE[(index/10-1)%PRAISE.size()],"p":Vector2(360,560),"life":1.2})
	if index>=chart.size(): finish_song()
	return true

func _burst(at: Vector2, color: Color) -> void:
	particles.append({"ring":true,"p":at,"life":.45,"color":color})
	for i in range(12):
		var dir := Vector2.from_angle(i*TAU/12+clock)
		particles.append({"ring":false,"p":at,"v":dir*randf_range(220,420),"life":randf_range(.35,.6),"color":color.lightened(.35)})

func finish_song() -> void:
	completed=true
	result_delay=1.1
	celebrate()
	Sound.effect("cheer")
	Sound.say("bravo")

func lose_song() -> void:
	if completed or failed: return
	failed=true
	result_delay=1.0
	last_reaction=Sound.loss_reaction()
	completion_buttons[0].caption="Pokušaj ponovo"

func _miss() -> void:
	missed=index
	fail_rect=Rect2()
	lose_song()
	# Like the original game: roll the board back so the missed tile is visible.
	var target: float=float(chart[index].start)-.55
	create_tween().tween_property(self,"scroll",target,.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func show_result() -> void:
	var name: String=Game.SONGS[song].name
	if stars()>int(Game.piano_best.get(name,0)):
		Game.piano_best[name]=stars()
		Game.save_preferences()
	for b in completion_buttons: b.queue_redraw()
	_set_state(State.RESULT)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	if state!=State.PLAYING: return
	if is_press(event):
		var p := pointer(event)
		if board().has_point(p):
			hit_lane(clampi(int(p.x/LANE_W),0,3),p.y)
			get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		var keys := [KEY_D,KEY_F,KEY_J,KEY_K]
		if keys.has(event.keycode): hit_lane(keys.find(event.keycode))

func _process(delta: float) -> void:
	tick(delta)
	for bit in particles:
		bit.life-=delta
		if not bit.ring:
			bit.p+=bit.v*delta
			bit.v*=exp(-delta*5)
	particles=particles.filter(func(bit): return bit.life>0)
	for f in floaters:
		f.life-=delta
		f.p.y-=delta*90
	floaters=floaters.filter(func(f): return f.life>0)
	decoration.queue_redraw()
	if state!=State.PLAYING: return
	if failed or completed:
		if completed: scroll+=speed()*delta
		result_delay-=delta
		if result_delay<=0: show_result()
		return
	if not started: return
	var next: Dictionary=chart[index]
	var rate := speed()
	# A quick player never runs ahead of the board: it catches up smoothly.
	if Game.piano_relaxed: rate=maxf(rate,(float(next.start)-scroll)*4.0)
	scroll+=rate*delta
	if Game.piano_relaxed:
		# The next tile waits at the bottom edge as long as needed.
		scroll=minf(scroll,float(next.start))
	elif scroll>float(next.start)+.12:
		_miss()

func waiting() -> bool:
	return state==State.PLAYING and started and not failed and not completed and index<chart.size() and is_equal_approx(scroll,float(chart[index].start))

func _draw() -> void:
	var area := full_rect()
	Art.gradient_rect(self,area,Color("0e1531"),Color("2b1452"))
	Art.glow(self,Vector2(120,420),380,Color(Art.PURPLE,.16),8)
	Art.glow(self,Vector2(620,1100),420,Color(Color("21c4f3"),.12),8)
	for lane in range(1,4):
		draw_line(Vector2(lane*LANE_W,board().position.y),Vector2(lane*LANE_W,area.end.y),Color(1,1,1,.08),2)
	if state==State.MENU:
		_draw_menu()
		return
	_draw_tiles()
	for bit in particles:
		var col: Color=bit.color
		if bit.ring:
			var t: float=1.0-bit.life/.45
			draw_arc(bit.p,40+t*90,0,TAU,40,Color(col,1.0-t),6*(1.0-t)+1,true)
		else:
			draw_circle(bit.p,5*bit.life/.6+1,Color(col,clampf(bit.life*2,0,1)))
	_draw_hud()
	if state==State.RESULT: _draw_result()
	draw_confetti()

func _draw_tiles() -> void:
	if chart.is_empty(): return
	if fail_rect.size.x>0 and failed:
		var blink := .55+.45*sin(clock*18)
		Art.panel(self,fail_rect,Color(Color("ff3b4f"),blink),20)
	for i in range(maxi(0,index-8),chart.size()):
		var r := tile_rect(i)
		if r.end.y<board().position.y-10: break
		if r.position.y>hit_y()+32: continue
		var tile: Dictionary=chart[i]
		var color: Color=LANE_COLORS[tile.lane]
		if hit_times[i]>=0:
			var t: float=clock-hit_times[i]
			var pop: float=maxf(0,1.0-t*6)*10
			var alpha: float=lerpf(.75,.13,clampf(t*3,0,1))
			Art.panel(self,r.grow(pop),Color(color.lightened(.55),alpha),20)
			continue
		if i==missed:
			var blink := .55+.45*sin(clock*18)
			Art.panel(self,r,Color(Color("ff3b4f"),blink),20)
			continue
		if i==index and not failed:
			var pulse := .35+.25*sin(clock*6)
			Art.panel(self,r.grow(6),Color(color.lightened(.3),pulse*.5),24)
		Art.gradient_box(self,r,color.lightened(.18),color.darkened(.28),20)
		Art.panel(self,Rect2(r.position.x+12,r.position.y+10,r.size.x-24,9),Color(1,1,1,.32),5)
		if tile.rows>1:
			# Long note: a lane of beads shows it lasts longer.
			for k in range(4):
				draw_circle(Vector2(r.get_center().x,r.position.y+60+k*(r.size.y-150)/3.0),6,Color(1,1,1,.45))
		Art.icon(self,"music",Vector2(r.get_center().x,r.end.y-70),46,Color(1,1,1,.92))
		if i==0 and not started:
			Art.title(self,"KRENI",Vector2(r.position.x,r.position.y+70),30,Color.WHITE,r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_hud() -> void:
	var area := full_rect()
	Art.gradient_rect(self,Rect2(area.position.x,area.position.y,area.size.x,board().position.y-area.position.y),Color("0e1531"),Color("141a3d"))
	band(-1)
	Art.title(self,str(index),Vector2(106,96),58,Color("ffd35c"),508,HORIZONTAL_ALIGNMENT_CENTER)
	Art.text(self,Game.SONGS[song].name,Vector2(106,130),19,Color(1,1,1,.72),508,HORIZONTAL_ALIGNMENT_CENTER)
	Art.panel(self,Rect2(0,BOARD.position.y-6,720,8),Color(1,1,1,.1),0)
	var p := progress()
	if p>0: Art.horizontal_gradient(self,Rect2(0,BOARD.position.y-6,720*p,8),Color("ffb21e"),Color("ff4f9a"))
	for k in range(3):
		var x := 720.0*(k+1)/3.0-(22 if k==2 else 0)
		Art.icon(self,"star",Vector2(x,BOARD.position.y+16),30,Art.GOLD if p>=(k+1)/3.0 else Color(1,1,1,.25))
	if state==State.PLAYING and not started:
		Art.pill(self,Vector2(360,330),"Dodirni pločicu KRENI",24,Color(1,1,1,.14),Color.WHITE)
	elif waiting() and fmod(clock,1.6)<1.2:
		Art.pill(self,Vector2(360,330),"Pločica te čeka",22,Color(1,1,1,.12),Color(1,1,1,.9))
	end_band()
	for f in floaters:
		var a: float=clampf(f.life*2,0,1)
		Art.title(self,f.text,Vector2(0,f.p.y),52,Color(Art.GOLD,a),720,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_result() -> void:
	draw_rect(full_rect(),Color(0.03,0.04,0.12,.55))
	var card := Rect2(56,330,608,690)
	Art.shadow(self,card,40,2.0,12)
	Art.panel(self,card,Color.WHITE,40)
	var bounce := absf(sin(clock*5))*14 if completed else sin(clock*2)*3
	Art.character(self,boy,Rect2(100,186,140,210),bounce)
	Art.character(self,haaland,Rect2(480,186,140,210),bounce)
	Art.title(self,"Bravo, mali muzičaru!" if completed else "Ups! Probaj ponovo.",Vector2(card.position.x,card.position.y+150),36,Art.INK,card.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	Art.text(self,Game.SONGS[song].name,Vector2(card.position.x,card.position.y+190),22,Art.MUTED,card.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	var won := stars()
	for k in range(3):
		var c := Vector2(260+k*100,card.position.y+262-(14 if k==1 else 0))
		if k<won: Art.glow(self,c,60,Color(Art.GOLD,.5),5)
		Art.icon(self,"star",c,76 if k==1 else 64,Art.GOLD if k<won else Color("dfe4ee"))
	Art.text(self,"Odsvirano: %d / %d" % [index,chart.size()],Vector2(card.position.x,card.position.y+360),22,Art.MUTED,card.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_menu() -> void:
	# Ghost tiles drift behind the song list.
	var area := full_rect()
	for k in range(10):
		var lane := (k*3)%4
		var y := area.position.y-300.0+fmod(clock*110.0+k*173.0,area.size.y+420.0)
		Art.panel(self,Rect2(lane*LANE_W+8,y,LANE_W-16,ROW-20),Color(LANE_COLORS[lane],.08),20)
	draw_header()
	band(-1)
	var hero := Rect2(28,136,664,150)
	Art.gradient_box(self,hero,Color(1,1,1,.14),Color(1,1,1,.05),30)
	var bob := sin(clock*2)*3
	Art.character(self,boy,Rect2(44,134,96,148),bob)
	Art.character(self,haaland,Rect2(580,132,96,150),bob)
	Art.title(self,"Izaberi pesmu",Vector2(140,202),32,Color.WHITE,440,HORIZONTAL_ALIGNMENT_CENTER)
	Art.text(self,"Dodiruj pločice i sviraj pravu melodiju",Vector2(140,240),19,Color(1,1,1,.75),440,HORIZONTAL_ALIGNMENT_CENTER)
	end_band()
	Art.text(self,"BRZINA",Vector2(36,916),17,Color(1,1,1,.6))
	Art.panel(self,Rect2(28,926,664,84),Color(1,1,1,.1),30)
	var hint := "Pločica te čeka dok je ne dodirneš." if Game.piano_relaxed else "Pravi Piano Tiles: ne propusti nijednu!"
	Art.text(self,hint,Vector2(28,1052),21,Color(1,1,1,.78),664,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_decoration() -> void:
	if state!=State.MENU: return
	for i in range(song_buttons.size()):
		var best: int=int(Game.piano_best.get(Game.SONGS[i].name,0))
		var b := song_buttons[i]
		for k in range(3):
			var c := b.position+Vector2(512+k*30,b.size.y*.5)
			Art.icon(decoration,"star",c,24,Art.GOLD if k<best else Color("dfe4ee"))
