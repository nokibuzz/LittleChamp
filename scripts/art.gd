class_name Art
extends RefCounted
## Shared visual language: one palette, soft depth, rounded geometry and two
## type weights. Everything is drawn in code so the APK stays small and crisp.
const INK := Color("1d2a3a")
const BLUE := Color("2f7cf6")
const AQUA := Color("1fb5cc")
const CORAL := Color("ff7863")
const CREAM := Color("f4f6fb")
const MUTED := Color("6a7a8c")
const LINE := Color("e2e8f0")
const GOLD := Color("ffc23d")
const PURPLE := Color("7b5cff")
const GREEN := Color("2fbf86")
const SHADOW := Color(0.11,0.18,0.3)
const FONT = preload("res://assets/fonts/Nunito-Semibold.ttf")
const VARIABLE = preload("res://assets/fonts/Nunito.ttf")
static var _heavy: FontVariation

static func heavy() -> Font:
	if _heavy==null:
		_heavy=FontVariation.new()
		_heavy.base_font=VARIABLE
		_heavy.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):850}
	return _heavy

static func panel(c: CanvasItem, rect: Rect2, color: Color, radius: float = 24.0, border: Color = Color.TRANSPARENT, border_width: int = 2) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	if border.a > 0:
		box.border_color = border
		box.set_border_width_all(border_width)
	c.draw_style_box(box, rect)

## Layered, offset shadow that reads as soft elevation on low-end GPUs.
static func shadow(c: CanvasItem, rect: Rect2, radius: float = 24.0, strength: float = 1.0, offset: float = 6.0) -> void:
	for i in range(4):
		var grow := 2.0+i*3.0
		var r := rect.grow(grow)
		r.position.y += offset*(0.6+i*0.25)
		panel(c,r,Color(SHADOW,0.035*strength),radius+grow)

static func card(c: CanvasItem, rect: Rect2, color: Color = Color.WHITE, radius: float = 28.0, elevation: float = 1.0) -> void:
	if elevation>0: shadow(c,rect,radius,elevation)
	panel(c,rect,color,radius)

static func rounded_points(rect: Rect2, radius: float, segments: int = 6) -> PackedVector2Array:
	var r := minf(radius,minf(rect.size.x,rect.size.y)*.5)
	var pts := PackedVector2Array()
	var corners := [Vector2(rect.end.x-r,rect.position.y+r),Vector2(rect.end.x-r,rect.end.y-r),Vector2(rect.position.x+r,rect.end.y-r),Vector2(rect.position.x+r,rect.position.y+r)]
	for k in range(4):
		for i in range(segments+1):
			var a := -PI*.5+k*PI*.5+i*(PI*.5)/segments
			pts.append(corners[k]+Vector2(cos(a),sin(a))*r)
	return pts

## Rounded rectangle with a vertical gradient.
static func gradient_box(c: CanvasItem, rect: Rect2, top: Color, bottom: Color, radius: float = 24.0) -> void:
	var pts := rounded_points(rect,radius)
	var colors := PackedColorArray()
	for p in pts: colors.append(top.lerp(bottom,clampf((p.y-rect.position.y)/maxf(rect.size.y,1),0,1)))
	c.draw_polygon(pts,colors)

static func gradient_rect(c: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	c.draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([top,top,bottom,bottom]))

static func horizontal_gradient(c: CanvasItem, rect: Rect2, left: Color, right: Color) -> void:
	c.draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([left,right,right,left]))

static func ellipse_points(center: Vector2, radius: Vector2, rotation: float = 0.0, from: float = 0.0, to: float = TAU, segments: int = 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments+1):
		var a := from+(to-from)*i/segments
		pts.append(center+Vector2(cos(a)*radius.x,sin(a)*radius.y).rotated(rotation))
	return pts

static func ellipse(c: CanvasItem, center: Vector2, radius: Vector2, color: Color, rotation: float = 0.0) -> void:
	var pts := ellipse_points(center,radius,rotation,0,TAU,48)
	pts.remove_at(pts.size()-1)
	c.draw_colored_polygon(pts,color)

## Soft round glow: concentric translucent discs.
static func glow(c: CanvasItem, center: Vector2, radius: float, color: Color, steps: int = 6) -> void:
	for i in range(steps):
		var t := 1.0-float(i)/steps
		c.draw_circle(center,radius*t,Color(color,color.a/steps))

static func text(c: CanvasItem, value: String, pos: Vector2, font_size: int = 26, color: Color = INK, width: float = -1, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string(FONT, pos, value, align, width, font_size, color)

static func title(c: CanvasItem, value: String, pos: Vector2, font_size: int = 40, color: Color = INK, width: float = -1, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	c.draw_string(heavy(), pos, value, align, width, font_size, color)

static func text_width(value: String, font_size: int, bold: bool = false) -> float:
	return (heavy() if bold else FONT).get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x

## Small rounded label, e.g. a score or a hint chip.
static func pill(c: CanvasItem, center: Vector2, value: String, font_size: int, fill: Color, ink: Color, pad: Vector2 = Vector2(18,10)) -> Rect2:
	var w := text_width(value,font_size,true)+pad.x*2
	var h := font_size+pad.y*2
	var rect := Rect2(center-Vector2(w,h)*.5,Vector2(w,h))
	panel(c,rect,fill,h*.5)
	title(c,value,Vector2(rect.position.x,center.y+font_size*.36),font_size,ink,w,HORIZONTAL_ALIGNMENT_CENTER)
	return rect

static func line(c: CanvasItem, points: Array, color: Color, thickness: float = 4.0) -> void:
	c.draw_polyline(PackedVector2Array(points), color, thickness, true)

static func icon(c: CanvasItem, kind: String, p: Vector2, s: float = 32, color: Color = INK) -> void:
	var r := s / 2.0
	match kind:
		"cola":
			# Classic contoured glass bottle with a red label.
			var body := PackedVector2Array([p+Vector2(-r*.13,-r*.98),p+Vector2(r*.13,-r*.98),p+Vector2(r*.15,-r*.62),p+Vector2(r*.34,-r*.3),p+Vector2(r*.3,r*.05),p+Vector2(r*.38,r*.4),p+Vector2(r*.36,r*.92),p+Vector2(-r*.36,r*.92),p+Vector2(-r*.38,r*.4),p+Vector2(-r*.3,r*.05),p+Vector2(-r*.34,-r*.3),p+Vector2(-r*.15,-r*.62)])
			c.draw_colored_polygon(body,Color("3b1f17"))
			panel(c,Rect2(p+Vector2(-r*.15,-r*1.04),Vector2(r*.3,r*.12)),Color("d9282f"),r*.04)
			panel(c,Rect2(p+Vector2(-r*.36,-r*.12),Vector2(r*.72,r*.4)),Color("e0262d"),r*.05)
			c.draw_arc(p+Vector2(0,r*.1),r*.22,PI*.1,PI*.9,10,Color.WHITE,maxf(1.5,r*.05),true)
			c.draw_line(p+Vector2(-r*.22,-r*.42),p+Vector2(-r*.25,-r*.2),Color(1,1,1,.45),maxf(2,r*.07),true)
			c.draw_line(p+Vector2(-r*.24,r*.42),p+Vector2(-r*.22,r*.8),Color(1,1,1,.35),maxf(2,r*.07),true)
		"water":
			# Glass carafe with clear water.
			var jug := PackedVector2Array([p+Vector2(-r*.2,-r*.95),p+Vector2(r*.2,-r*.95),p+Vector2(r*.2,-r*.55),p+Vector2(r*.6,-r*.1),p+Vector2(r*.62,r*.75),p+Vector2(r*.5,r*.92),p+Vector2(-r*.5,r*.92),p+Vector2(-r*.62,r*.75),p+Vector2(-r*.6,-r*.1),p+Vector2(-r*.2,-r*.55)])
			c.draw_colored_polygon(jug,Color(0.83,0.93,0.98,.9))
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-r*.59,r*.05),p+Vector2(r*.59,r*.05),p+Vector2(r*.6,r*.75),p+Vector2(r*.5,r*.88),p+Vector2(-r*.5,r*.88),p+Vector2(-r*.6,r*.75)]),Color("5cc2ea"))
			var outline := jug.duplicate()
			outline.append(jug[0])
			c.draw_polyline(outline,Color("6aa9c4"),maxf(1.5,r*.06),true)
			c.draw_line(p+Vector2(-r*.4,-r*.0),p+Vector2(-r*.42,r*.6),Color(1,1,1,.8),maxf(2,r*.09),true)
		"piano":
			var keys := INK if color.get_luminance()>.85 else color
			panel(c,Rect2(p-Vector2(r*.85,r*.7),Vector2(r*1.7,r*1.4)),Color.WHITE,r*.18,keys,maxi(2,int(r*.08)))
			for i in range(1,4): c.draw_line(p+Vector2(-r*.85+i*r*.425,-r*.65),p+Vector2(-r*.85+i*r*.425,r*.65),Color(keys,.55),maxf(1.5,r*.05),true)
			for i in [1,2,3]: panel(c,Rect2(p+Vector2(-r*.85+i*r*.425-r*.12,-r*.66),Vector2(r*.24,r*.78)),keys,r*.06)
		"trophy":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-r*.55,-r*.8),p+Vector2(r*.55,-r*.8),p+Vector2(r*.45,-r*.1),p+Vector2(0,r*.2),p+Vector2(-r*.45,-r*.1)]),color)
			c.draw_arc(p+Vector2(-r*.55,-r*.45),r*.25,PI*.5,PI*1.5,10,color,maxf(2,r*.1),true)
			c.draw_arc(p+Vector2(r*.55,-r*.45),r*.25,-PI*.5,PI*.5,10,color,maxf(2,r*.1),true)
			panel(c,Rect2(p+Vector2(-r*.1,r*.15),Vector2(r*.2,r*.4)),color,2)
			panel(c,Rect2(p+Vector2(-r*.45,r*.5),Vector2(r*.9,r*.25)),color,r*.08)
		"list":
			for i in range(3):
				c.draw_circle(p+Vector2(-r*.6,-r*.5+i*r*.5),r*.11,color)
				c.draw_line(p+Vector2(-r*.32,-r*.5+i*r*.5),p+Vector2(r*.7,-r*.5+i*r*.5),color,maxf(3,r*.13),true)
		"milk":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-r*.54,-r*.4),p+Vector2(-r*.21,-r*.91),p+Vector2(r*.29,-r*.91),p+Vector2(r*.61,-r*.4)]),Color("d0b9a2"))
			panel(c,Rect2(p+Vector2(-r*.54,-r*.4),Vector2(r*1.15,r*1.32)),Color("f4e5cf"),r*.1)
			panel(c,Rect2(p+Vector2(-r*.54,r*.07),Vector2(r*1.15,r*.85)),Color("a66c4b"),r*.09)
			c.draw_circle(p+Vector2(r*.25,-r*.23),r*.12,Color("faf7ee"))
		"tilt":
			c.draw_set_transform(p,-.45)
			panel(c,Rect2(-r*.45,-r*.85,r*.9,r*1.7),Color.WHITE,5,color)
			c.draw_line(Vector2(-r*.15,r*.58),Vector2(r*.15,r*.58),color,2,true)
			c.draw_set_transform(Vector2.ZERO)
			c.draw_arc(p+Vector2(r*.5,0),r*.95,-PI*.52,PI*.25,20,color,3,true)
		"back":
			line(c, [p+Vector2(r*.25,-r*.6),p+Vector2(-r*.4,0),p+Vector2(r*.25,r*.6)],color,4)
		"home":
			line(c,[p+Vector2(-r*.8,0),p+Vector2(0,-r*.7),p+Vector2(r*.8,0)],color,4)
			panel(c,Rect2(p+Vector2(-r*.5,-r*.05),Vector2(r,r*.8)),color,3)
		"settings":
			c.draw_arc(p,r*.45,0,TAU,24,color,4,true)
			for i in range(8):
				var v := Vector2.from_angle(i*TAU/8)
				c.draw_line(p+v*r*.55,p+v*r*.83,color,5,true)
		"ball":
			var marking := INK if color.r+color.g+color.b>2.4 else color
			c.draw_circle(p,r,Color.WHITE)
			c.draw_arc(p,r,0,TAU,32,marking,2,true)
			var pent := PackedVector2Array()
			for i in range(5): pent.append(p+Vector2.from_angle(-PI/2+i*TAU/5)*r*.39)
			c.draw_colored_polygon(pent,marking)
			for i in range(5):
				var v := Vector2.from_angle(-PI/2+i*TAU/5)
				c.draw_line(p+v*r*.38,p+v*r*.9,marking,2,true)
		"swirl":
			# A spiral current with two drops of color: the "Čarobna voda" icon.
			var spiral := PackedVector2Array()
			for i in range(44):
				var t := i/43.0
				spiral.append(p+Vector2(-r*.08,r*.06)+Vector2.from_angle(-PI*.5+t*TAU*1.65)*r*(.1+.68*t))
			c.draw_polyline(spiral,color,maxf(3,r*.15),true)
			c.draw_circle(p+Vector2(r*.68,-r*.62),r*.17,color)
			c.draw_circle(p+Vector2(r*.86,-r*.22),r*.1,Color(color,.8))
		"drop":
			var pts := PackedVector2Array([p+Vector2(0,-r)])
			for i in range(21):
				var a := PI*i/20
				pts.append(p+Vector2(cos(a)*r*.72,sin(a)*r*.78+r*.05))
			c.draw_colored_polygon(pts,color)
			c.draw_arc(p+Vector2(-r*.17,r*.2),r*.25,.3,1.7,10,Color(1,1,1,.75),3,true)
		"music":
			c.draw_line(p+Vector2(-r*.2,r*.5),p+Vector2(-r*.2,-r*.6),color,5,true)
			c.draw_line(p+Vector2(r*.6,r*.3),p+Vector2(r*.6,-r*.8),color,5,true)
			c.draw_line(p+Vector2(-r*.2,-r*.6),p+Vector2(r*.6,-r*.8),color,6,true)
			c.draw_circle(p+Vector2(-r*.4,r*.5),r*.25,color)
			c.draw_circle(p+Vector2(r*.4,r*.3),r*.25,color)
		"star":
			var pts := PackedVector2Array()
			for i in range(10): pts.append(p+Vector2.from_angle(-PI/2+i*PI/5)*r*(1 if i%2==0 else .46))
			c.draw_colored_polygon(pts,color)
		"path":
			# A dotted, winding line from a start dot to a little house.
			var prev := Vector2.ZERO
			for i in range(15):
				var t := i/14.0
				var q := p+Vector2(lerpf(-r*.72,r*.42,t)+sin(t*PI*2.0)*r*.32,lerpf(r*.72,-r*.2,t))
				if i%2==1: c.draw_line(prev,q,color,maxf(3,r*.13),true)
				prev=q
			c.draw_circle(p+Vector2(-r*.72,r*.72),r*.16,color)
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(r*.18,-r*.42),p+Vector2(r*.6,-r*.86),p+Vector2(r*1.02,-r*.42)]),color)
			panel(c,Rect2(p+Vector2(r*.3,-r*.46),Vector2(r*.6,r*.48)),color,r*.06)
		"lock":
			c.draw_arc(p+Vector2(0,-r*.2),r*.36,PI,TAU,14,color,maxf(3,r*.16),true)
			c.draw_line(p+Vector2(-r*.36,-r*.2),p+Vector2(-r*.36,r*.05),color,maxf(3,r*.16),true)
			c.draw_line(p+Vector2(r*.36,-r*.2),p+Vector2(r*.36,r*.05),color,maxf(3,r*.16),true)
			panel(c,Rect2(p+Vector2(-r*.6,-r*.05),Vector2(r*1.2,r*.85)),color,r*.16)
		"bulb":
			c.draw_circle(p+Vector2(0,-r*.2),r*.55,color)
			panel(c,Rect2(p+Vector2(-r*.3,r*.3),Vector2(r*.6,r*.22)),color,r*.06)
			panel(c,Rect2(p+Vector2(-r*.22,r*.58),Vector2(r*.44,r*.2)),color,r*.08)
			c.draw_arc(p+Vector2(0,-r*.2),r*.3,PI*1.1,PI*1.55,8,Color(1,1,1,.7),maxf(2,r*.1),true)
		"check": line(c,[p+Vector2(-r*.65,0),p+Vector2(-r*.1,r*.5),p+Vector2(r*.7,-r*.5)],color,5)
		"play": c.draw_colored_polygon(PackedVector2Array([p+Vector2(-r*.35,-r*.65),p+Vector2(r*.65,0),p+Vector2(-r*.35,r*.65)]),color)
		"reset":
			c.draw_arc(p,r*.65,-PI*.35,PI*1.3,24,color,4,true)
			line(c,[p+Vector2(-r*.7,-r*.18),p+Vector2(-r*.57,-r*.65),p+Vector2(-r*.13,-r*.45)],color,4)
		"shirt":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-r*.4,-r*.7),p+Vector2(-r*.9,-r*.35),p+Vector2(-r*.65,r*.05),p+Vector2(-r*.4,-r*.1),p+Vector2(-r*.4,r*.8),p+Vector2(r*.4,r*.8),p+Vector2(r*.4,-r*.1),p+Vector2(r*.65,r*.05),p+Vector2(r*.9,-r*.35),p+Vector2(r*.4,-r*.7),p+Vector2(0,-r*.45)]),color)
		"web":
			for i in range(8): c.draw_line(p,p+Vector2.from_angle(i*TAU/8)*r,color,2,true)
			for k in [0.4,0.75]: c.draw_arc(p,r*k,0,TAU,16,color,2,true)
		"cup", "drink":
			panel(c,Rect2(p+Vector2(-r*.6,-r*.6),Vector2(r*1.2,r*1.4)),Color(1,1,1,.95),4)
			panel(c,Rect2(p+Vector2(-r*.47,-r*.05),Vector2(r*.94,r*.72)),color,3)
			c.draw_line(p+Vector2(r*.1,r*.1),p+Vector2(r*.45,-r),CORAL,5,true)
			for v in [Vector2(-.23,.45),Vector2(.15,.55),Vector2(.3,.3)]: c.draw_circle(p+v*r,r*.1,INK)
		"serve":
			c.draw_arc(p,r*.7,PI,TAU,24,color,4,true)
			c.draw_line(p+Vector2(-r,0),p+Vector2(r,0),color,4,true)
			c.draw_circle(p+Vector2(0,-r*.85),r*.1,color)
		"ice":
			panel(c,Rect2(p-Vector2(r*.65,r*.65),Vector2(r*1.3,r*1.3)),Color("b5ecfa"),r*.23,Color("80cadc"))
			line(c,[p+Vector2(-r*.35,r*.25),p+Vector2(-r*.35,-r*.3),p+Vector2(r*.12,-r*.3)],Color.WHITE,3)
		"boba":
			for v in [Vector2(-.4,.3),Vector2(.4,.3),Vector2(0,-.4)]:
				c.draw_circle(p+v*r,r*.4,Color("554a65"))
				c.draw_circle(p+v*r+Vector2(-r*.1,-r*.12),r*.1,Color("a79bb5"))
		"jelly":
			panel(c,Rect2(p-Vector2(r*.75,r*.6),Vector2(r*1.5,r*1.2)),Color("c6a4ef"),r*.3)
			c.draw_line(p+Vector2(-r*.4,-r*.3),p+Vector2(r*.3,-r*.3),Color("eee1ff"),4,true)
		"berry":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-r*.7,-r*.4),p+Vector2(r*.65,-r*.4),p+Vector2(r*.4,r*.4),p+Vector2(0,r*.85),p+Vector2(-r*.45,r*.4)]),Color("f87887"))
			for v in [Vector2(-.25,-.15),Vector2(.3,-.1),Vector2(0,.35)]: c.draw_circle(p+v*r,2,Color("ffe1ad"))
			line(c,[p+Vector2(-r*.5,-r*.5),p+Vector2(0,-r*.7),p+Vector2(r*.5,-r*.5)],Color("6ebc8d"),5)
		"lemon":
			c.draw_circle(p,r*.8,Color("ffda70"))
			c.draw_circle(p,r*.61,Color("fff1b6"))
			for i in range(6): c.draw_line(p,p+Vector2.from_angle(i*TAU/6)*r*.55,Color("ebc45e"),2,true)
		"foam":
			for v in [Vector2(-.5,.2),Vector2(.5,.2),Vector2(0,-.3)]: c.draw_circle(p+v*r,r*.48,Color("fffaf1"))
			c.draw_arc(p,r*.9,.1,PI-.1,20,Color("c7d5d5"),2,true)

static func background(c: CanvasItem, top: Color = Color("eef4ff"), bottom: Color = Color("f8f4ff"), rect: Rect2 = Rect2(0,0,720,1280)) -> void:
	gradient_rect(c,rect,top,bottom)
	# Two very soft color blobs give depth without visual noise.
	glow(c,Vector2(80,180),320,Color(AQUA,.10),8)
	glow(c,Vector2(690,1060),360,Color(PURPLE,.08),8)

static func stadium(c: CanvasItem, rect: Rect2, time: float = 0.0) -> void:
	gradient_box(c,rect,Color("8fd3f4"),Color("d8f1fa"),32)
	var p := rect.position
	var sz := rect.size
	c.draw_circle(p+Vector2(sz.x*.83,sz.y*.2),sz.y*.15,Color("fff0b1"))
	for i in range(3):
		var cloud := p+Vector2(65+i*190+sin(time*.2+i)*8,sz.y*.2+i%2*22)
		for j in range(3): c.draw_circle(cloud+Vector2(j*22,0),19-j*2,Color(1,1,1,.6))
	panel(c,Rect2(p+Vector2(0,sz.y*.57),Vector2(sz.x,sz.y*.25)),Color("9dcbd5"),10)
	for x in range(18):
		for y in range(3):
			c.draw_circle(p+Vector2(14+x*(sz.x-28)/17,sz.y*.62+y*sz.y*.065),2.5,Color("def0ed"))
	panel(c,Rect2(p+Vector2(0,sz.y*.78),Vector2(sz.x,sz.y*.22)),Color("97c9a0"),18)

static func character(c: CanvasItem, texture: Texture2D, rect: Rect2, bounce: float = 0.0) -> void:
	var target := rect
	target.position.y -= bounce
	c.draw_texture_rect(texture,target,false)
