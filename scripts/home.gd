extends GameScreen
var outfit_buttons: Array[GameButton] = []
var hug: Texture2D=preload("res://assets/characters/private/haaland-aleksej-hug.png")
const HERO := Rect2(28,182,664,420)
## Four groups spread evenly on tall screens: title, hero, activities, outfits.
const HERO_BAND := -1.0/3.0
const CARDS_BAND := 1.0/3.0

func _ready() -> void:
	super._ready()
	var gear := button(Rect2(624,42,68,68),"","settings",Color.WHITE,func(): settings_requested.emit())
	gear.radius=34
	pin(gear,-1)
	gear.icon_size=30
	# Four activity cards share the space between the hero and the outfit row.
	_activity(Rect2(28,680,664,94),"Boba bar","Sipaj, mešaj i popij!","cup",Color("27b4d6"),"bar")
	_activity(Rect2(28,782,664,94),"Piano Tiles","Prave pesme na klaviru","piano",Art.PURPLE,"piano")
	_activity(Rect2(28,884,664,94),"Na teren","Dodaj Halandu i daj gol","ball",Color("2fae6b"),"football")
	_activity(Rect2(28,986,664,94),"Čarobna voda","Dodirni i oboji vodu","swirl",Color("ff5fa2"),"fluid")
	outfit_buttons.append(_outfit_button(Rect2(36,1132,320,68),"Moj dres","shirt",false))
	outfit_buttons.append(_outfit_button(Rect2(364,1132,320,68),"Superheroj","web",true))
	_outfit_visual()
	Sound.say("happy")

func _activity(rect: Rect2, title: String, sub: String, symbol: String, accent: Color, destination: String) -> GameButton:
	var b := button(rect,title,symbol,Color.WHITE,func(): navigate.emit(destination))
	pin(b,CARDS_BAND)
	b.style="card"
	b.subtitle=sub
	b.icon_tile=accent
	b.icon_size=46
	b.caption_size=30
	b.trailing="chevron"
	b.radius=30
	return b

func _outfit_button(rect: Rect2, caption: String, symbol: String, hero: bool) -> GameButton:
	var b := button(rect,caption,symbol,Color.WHITE,func(): _outfit(hero))
	pin(b,1)
	b.caption_size=23
	b.icon_size=30
	b.radius=24
	return b

func _outfit(value: bool) -> void:
	Game.superhero=value
	Game.save_preferences()
	_outfit_visual()
	Sound.effect("pop")

func _outfit_visual() -> void:
	for i in range(outfit_buttons.size()):
		var selected := Game.superhero==(i==1)
		var b := outfit_buttons[i]
		b.active=false
		b.fill=Art.BLUE if selected else Color(1,1,1,0)
		b.ink=Color.WHITE if selected else Art.MUTED
		b.elevation=1.0 if selected else 0.0
		b.style="solid" if selected else "ghost"
		b.queue_redraw()

func _process(delta: float) -> void:
	tick(delta)

func _draw() -> void:
	Art.background(self,Color("eef4ff"),Color("f8f4ff"),full_rect())
	band(-1)
	Art.text(self,"ZA MALE ŠAMPIONE",Vector2(32,74),18,Art.MUTED)
	Art.title(self,"Little",Vector2(30,146),62,Art.INK)
	Art.title(self,"Champ",Vector2(30+Art.text_width("Little ",62,true),146),62,Art.BLUE)
	# Hero card: stadium backdrop with the hug illustration.
	band(HERO_BAND)
	Art.shadow(self,HERO,36,1.6,10)
	Art.stadium(self,HERO,clock)
	var bob := sin(clock*1.5)*3
	draw_texture_rect_region(hug,Rect2(HERO.position.x+12,HERO.end.y-404+bob,640,404),Rect2(0,0,1024,650))
	Art.panel(self,HERO,Color.TRANSPARENT,36,Color(1,1,1,.7),3)
	# Speech bubble with a tail pointing at the boy.
	var bubble := Rect2(170,560,380,64)
	Art.shadow(self,bubble,32,1.2)
	draw_colored_polygon(PackedVector2Array([Vector2(452,566),Vector2(492,566),Vector2(486,540)]),Color.WHITE)
	Art.panel(self,bubble,Color.WHITE,32)
	Art.title(self,"Jeee! Ja sam srećan.",Vector2(bubble.position.x,bubble.position.y+42),26,Art.INK,bubble.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	band(CARDS_BAND)
	Art.title(self,"Šta igramo danas?",Vector2(32,662),27,Art.INK)
	band(1)
	Art.text(self,"IZABERI SVOJ IZGLED",Vector2(36,1114),17,Art.MUTED)
	Art.panel(self,Rect2(28,1124,664,84),Color(Art.INK,.06),30)
	Art.text(self,"Bez reklama. Samo igra.",Vector2(60,1252),18,Art.MUTED,600,HORIZONTAL_ALIGNMENT_CENTER)
	end_band()
	draw_confetti()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	if is_press(event) and HERO.has_point(pointer(event)-Vector2(0,shift(HERO_BAND))):
		Sound.say("happy")
