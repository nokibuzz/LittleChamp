extends GameScreen
var toggles: Dictionary = {}
const SHEET := Rect2(40,196,640,820)
const LABELS := ["Zvuci i note", "Glas na srpskom", "Tiha muzika"]
const DESCRIPTIONS := ["Voda, led, mehurići i klavir", "Kratka pomoć u igri", "Nežna zvučna pozadina"]
const ICONS := ["music", "star", "drop"]

func _ready() -> void:
	super._ready()
	var close := button(Rect2(586,224,66,66),"","back",Color("eef2f7"),func(): navigate.emit("close"))
	close.radius=33
	close.elevation=0
	for i in range(3):
		var key: String=["effects","voice","music"][i]
		# The whole row is the tap target; the switch is drawn at its right edge.
		var b := button(Rect2(72,372+i*128,576,108),"","",Color.WHITE,func(): toggle(key))
		b.style="switch"
		toggles[key]=b
	button(Rect2(110,889,500,80),"Nazad na igru","play",Art.BLUE,func(): navigate.emit("close"),Color.WHITE)
	refresh()

func toggle(key: String) -> void:
	Game.set(key,not Game.get(key))
	Game.save_preferences()
	refresh()
	if key=="voice" and Game.voice: Sound.say("bravo")
	elif Game.effects: Sound.effect("pop")

func refresh() -> void:
	for key in toggles:
		var b: GameButton=toggles[key]
		b.switch_on=Game.get(key)
		b.caption="DA" if b.switch_on else "NE"
		b.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,720,1280),Color(.04,.08,.16,.62))
	Art.shadow(self,SHEET,40,2.2,14)
	Art.panel(self,SHEET,Color.WHITE,40)
	Art.title(self,"Za roditelje",Vector2(80,270),38)
	Art.text(self,"Zvuk po vašoj meri",Vector2(80,312),22,Art.MUTED)
	for i in range(3):
		var row := Rect2(64,368+i*128,592,116)
		Art.panel(self,row,Color("f4f6fb"),26)
		Art.panel(self,Rect2(84,row.position.y+26,64,64),Color(Art.BLUE,.12),20)
		Art.icon(self,ICONS[i],Vector2(116,row.position.y+58),34,Art.BLUE)
		Art.title(self,LABELS[i],Vector2(168,row.position.y+52),25)
		Art.text(self,DESCRIPTIONS[i],Vector2(168,row.position.y+84),19,Art.MUTED)
	Art.text(self,"Sve ostaje na ovom telefonu.",Vector2(80,806),20,Art.MUTED)
	Art.text(self,"Nema reklama, kupovina ni naloga.",Vector2(80,838),20,Art.MUTED)
