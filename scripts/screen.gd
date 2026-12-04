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

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	boy=Game.boy_texture()
	Game.preferences_changed.connect(_preferences)

func _preferences() -> void:
	boy=Game.boy_texture()
	queue_redraw()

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
		b.radius=34
		b.icon_size=30
	set_meta("title",title)
	set_meta("title_ink",ink)

## Screens with inner steps (e.g. a song list) can step back before leaving.
func on_back() -> void:
	navigate.emit("home")

func draw_header() -> void:
	Art.title(self,str(get_meta("title","")),Vector2(106,88),32,get_meta("title_ink",Art.INK),508,HORIZONTAL_ALIGNMENT_CENTER)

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
