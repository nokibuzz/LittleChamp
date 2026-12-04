class_name GameScreen
extends Control
signal navigate(destination: String)
signal settings_requested
var clock := 0.0
var buttons: Array[GameButton] = []
var haaland: Texture2D = preload("res://assets/characters/private/haaland.png")
var boy: Texture2D
var toast := ""
var toast_time := 0.0
var confetti: Array[Dictionary] = []
## Every screen is designed on a 720×1280 frame. Taller or wider displays show
## extra space around it: `bleed` is that margin on each side, in design units,
## and safe_top/safe_bottom are the parts of it covered by camera cutouts.
## Backgrounds fill full_rect(); headers and bottom bars move to the edges.
var bleed := Vector2.ZERO
var safe_top := 0.0
var safe_bottom := 0.0
var _pinned: Array[Array] = []

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	boy=Game.boy_texture()
	Game.preferences_changed.connect(_preferences)

func _preferences() -> void:
	boy=Game.boy_texture()
	queue_redraw()

func set_frame(new_bleed: Vector2, top_inset: float = 0.0, bottom_inset: float = 0.0) -> void:
	bleed=new_bleed
	safe_top=top_inset
	safe_bottom=bottom_inset
	for entry in _pinned:
		var c: Control=entry[0]
		c.position.y=entry[1]+shift(entry[2])
	frame_changed()
	queue_redraw()

## Override to re-layout anything that depends on the visible area.
func frame_changed() -> void:
	pass

## The whole visible screen in design coordinates.
func full_rect() -> Rect2:
	return Rect2(-bleed,Vector2(720,1280)+bleed*2)

## Vertical offset for content anchored at the centre (0), the top edge (-1)
## or the bottom edge (+1); fractions spread groups evenly in between.
## Edge content stays clear of camera cutouts and never moves inward.
func shift(weight: float) -> float:
	if weight<0: return weight*maxf(0.0,bleed.y-safe_top)
	return weight*maxf(0.0,bleed.y-safe_bottom)

## Keeps a control anchored like shift(weight), also after the screen resizes.
func pin(control: Control, weight: float) -> Control:
	_pinned.append([control,control.position.y,weight])
	control.position.y+=shift(weight)
	return control

## Draw the following content anchored like shift(weight); end with end_band().
func band(weight: float) -> void:
	draw_set_transform(Vector2(0,shift(weight)))

func end_band() -> void:
	draw_set_transform(Vector2.ZERO)

func button(rect: Rect2, caption: String, symbol: String, fill: Color, callback: Callable, ink: Color = Art.INK) -> GameButton:
	var b := GameButton.new()
	b.position=rect.position
	b.size=rect.size
	b.caption=caption
	b.symbol=symbol
	b.fill=fill
	b.ink=ink
	b.pressed.connect(callback)
	add_child(b)
	buttons.append(b)
	return b

func header(title: String, ink: Color = Art.INK) -> void:
	var back := button(Rect2(28,42,68,68),"","back",Color.WHITE,func(): on_back())
	var gear := button(Rect2(624,42,68,68),"","settings",Color.WHITE,func(): settings_requested.emit())
	for b in [back,gear]:
		pin(b,-1)
		b.radius=34
		b.icon_size=30
	set_meta("title",title)
	set_meta("title_ink",ink)

## Screens with inner steps (e.g. a song list) can step back before leaving.
func on_back() -> void:
	navigate.emit("home")

func draw_header() -> void:
	band(-1)
	Art.title(self,str(get_meta("title","")),Vector2(106,88),32,get_meta("title_ink",Art.INK),508,HORIZONTAL_ALIGNMENT_CENTER)
	end_band()

func notify(value: String, duration: float = 2.5) -> void:
	toast=value
	toast_time=duration

func celebrate() -> void:
	# Cosmetic only: a separate RNG keeps gameplay randomness reproducible.
	var fx := RandomNumberGenerator.new()
	fx.seed=int(clock*1000.0)+confetti.size()
	for i in range(60):
		confetti.append({"p":Vector2(fx.randf_range(40,680),fx.randf_range(120,420)),"v":Vector2(fx.randf_range(-160,160),fx.randf_range(-420,-120)),"life":fx.randf_range(1.6,3.0),"spin":fx.randf_range(-8,8),"angle":fx.randf_range(0,TAU),"size":fx.randf_range(8,15),"color":[Art.CORAL,Art.BLUE,Art.GOLD,Art.AQUA,Art.PURPLE,Art.GREEN][i%6]})

func tick(delta: float) -> void:
	clock+=delta
	toast_time=maxf(0,toast_time-delta)
	for bit in confetti:
		bit.p+=bit.v*delta
		bit.v.y+=420*delta
		bit.v.x*=exp(-delta*1.2)
		bit.angle=bit.get("angle",0.0)+bit.get("spin",0.0)*delta
		bit.life-=delta
	confetti=confetti.filter(func(bit): return bit.life>0)
	queue_redraw()

func draw_confetti() -> void:
	for bit in confetti:
		var s: float=bit.get("size",10.0)
		var a: float=bit.get("angle",0.0)
		var flip := absf(cos(a*1.7))
		var col: Color=bit.color
		col.a=clampf(bit.life*1.5,0,1)
		draw_set_transform(bit.p,a,Vector2(1,maxf(.2,flip)))
		draw_rect(Rect2(-s*.5,-s*.3,s,s*.6),col)
		draw_set_transform(Vector2.ZERO)

func draw_toast(y: float = 1120.0) -> void:
	if toast_time<=0: return
	y+=shift(-1) if y<640 else shift(1)
	var appear := clampf(toast_time*4,0,1)
	var w := clampf(Art.text_width(toast,24,true)+72,240,640)
	var rect := Rect2(360-w*.5,y+(1-appear)*14,w,68)
	Art.shadow(self,rect,34,1.4)
	Art.panel(self,rect,Color(Art.INK,.94*appear),34)
	Art.title(self,toast,Vector2(rect.position.x,rect.position.y+43),24,Color(1,1,1,appear),w,HORIZONTAL_ALIGNMENT_CENTER)

func draw_overlay() -> void:
	draw_confetti()
	draw_toast()

func pointer(event: InputEvent) -> Vector2:
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse:
		return get_global_transform().affine_inverse()*event.position
	return get_local_mouse_position()

func is_press(event: InputEvent) -> bool:
	return (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)

func is_release(event: InputEvent) -> bool:
	return (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed) or (event is InputEventScreenTouch and not event.pressed)
