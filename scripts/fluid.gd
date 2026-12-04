extends GameScreen
## Čarobna voda: an endless "magic fluid" wallpaper. Every new touch picks a new
## color; shapes follow the finger and the dye is smeared through water.
## The dye lives on the GPU in two ping-pong SubViewports: each frame one of
## them advects the other's image through a slow curl-noise current plus finger
## "stirrers", and this frame's strokes are stamped on top. Nothing is scored
## and nothing ends; colors only fade slowly so the water never turns to mud.

const WORLD := Vector2(720,1280)
const SIM := Vector2i(360,640)
const MAX_STIRRERS := 24
const MAX_RIPPLES := 6
const MAX_SHAPES := 160
const SHAPES := ["star","heart","flower","circle","diamond","drop","fish","bubble"]
## Pentatonic steps: any order of touches sounds like a little melody.
const PENTATONIC := [1.0,1.125,1.25,1.5,1.6667,2.0]
const IDLE_AMBIENT := 6.0
const IDLE_HINT := 12.0

const SIM_SHADER := """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D prev : filter_linear, repeat_disable;
uniform vec2 world = vec2(720.0, 1280.0);
uniform vec2 origin = vec2(0.0);
uniform float dt = 0.016;
uniform float time = 0.0;
uniform float fade = 0.11;
uniform bool reset = false;
uniform vec4 stir_a[24]; // position.xy, velocity.xy (world px, px/s)
uniform vec4 stir_b[24]; // radius, swirl, radial push, strength

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float potential(vec2 p) {
	return noise(p * 0.0045 + vec2(time * 0.07, -time * 0.05)) + 0.5 * noise(p * 0.011 - vec2(time * 0.11, time * 0.06) + 7.3);
}
vec2 flow(vec2 p) {
	// Curl of a noise potential: a divergence-free, gently swirling current.
	float e = 4.0;
	float a = potential(p + vec2(0.0, e));
	float b = potential(p - vec2(0.0, e));
	float c = potential(p + vec2(e, 0.0));
	float d = potential(p - vec2(e, 0.0));
	vec2 v = vec2(a - b, -(c - d)) / (2.0 * e) * 6500.0;
	for (int i = 0; i < 24; i++) {
		vec4 s = stir_b[i];
		if (s.w <= 0.0) continue;
		vec2 off = p - stir_a[i].xy;
		float w = exp(-dot(off, off) / (s.x * s.x)) * s.w;
		vec2 n = off / max(length(off), 1.0);
		v += (stir_a[i].zw + vec2(-n.y, n.x) * s.y + n * s.z) * w;
	}
	return v;
}
void fragment() {
	if (reset) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec2 p = UV * world + origin;
		vec3 c = texture(prev, (p - flow(p) * dt - origin) / world).rgb;
		c *= 1.0 - fade * dt;
		// Stochastic rounding: 8-bit dye keeps fading instead of getting stuck.
		c += (hash(p + fract(time) * vec2(91.7, 37.3)) - 0.5) / 255.0;
		COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
	}
}
"""

const DISPLAY_SHADER := """
shader_type canvas_item;
uniform vec4 ripples[6]; // center.xy (world px), age, strength
uniform vec2 world = vec2(720.0, 1280.0);
uniform vec2 origin = vec2(0.0);
uniform vec3 deep_top = vec3(0.035, 0.07, 0.16);
uniform vec3 deep_bottom = vec3(0.09, 0.04, 0.17);
void fragment() {
	vec2 p = UV * world + origin;
	vec2 off = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		vec4 r = ripples[i];
		if (r.w <= 0.0) continue;
		vec2 d = p - r.xy;
		float dist = length(d);
		float front = r.z * 420.0;
		float env = exp(-pow((dist - front) / 70.0, 2.0)) * r.w * exp(-r.z * 1.4);
		off += d / max(dist, 1.0) * sin((dist - front) * 0.09) * env * 14.0;
	}
	vec2 uv = (p + off - origin) / world;
	vec2 px = TEXTURE_PIXEL_SIZE * 1.5;
	vec3 k = vec3(0.3, 0.5, 0.2);
	vec3 c = texture(TEXTURE, uv).rgb;
	float l = dot(c, k);
	float lx = dot(texture(TEXTURE, uv + vec2(px.x, 0.0)).rgb - texture(TEXTURE, uv - vec2(px.x, 0.0)).rgb, k);
	float ly = dot(texture(TEXTURE, uv + vec2(0.0, px.y)).rgb - texture(TEXTURE, uv - vec2(0.0, px.y)).rgb, k);
	// The dye's brightness acts as a height field: a glossy liquid surface.
	vec3 n = normalize(vec3(-lx * 4.0, -ly * 4.0, 1.0));
	vec3 light = normalize(vec3(-0.45, -0.6, 0.65));
	float spec = pow(max(dot(reflect(-light, n), vec3(0.0, 0.0, 1.0)), 0.0), 28.0) * smoothstep(0.03, 0.3, l);
	vec3 bg = mix(deep_top, deep_bottom, UV.y);
	bg *= 1.0 - 0.35 * pow(length(UV - 0.5) * 1.25, 2.0);
	vec3 col = 1.0 - (1.0 - bg) * (1.0 - c * 1.08);
	COLOR = vec4(col + spec * 0.4, 1.0);
}
"""

static var _sim_shader: Shader
static var _display_shader: Shader

var sims: Array[SubViewport] = []
var sim_materials: Array[ShaderMaterial] = []
var stamp_layers: Array[Node2D] = []
var layer_items: Array = [[],[]]
var display := TextureRect.new()
var display_material := ShaderMaterial.new()
var overlay := Control.new()
var blob: GradientTexture2D
var frame := 0
var fingers: Dictionary = {}
var stirrers: Array[Dictionary] = []
var ripples: Array[Dictionary] = []
var shapes: Array[Dictionary] = []
var blooms: Array[Dictionary] = []
var pending_stamps: Array[Dictionary] = []
var pending_sounds: Array[Dictionary] = []
var touch_count := 0
var hue_seed := 0.0
var note_index := 2
var idle := 0.0
var touched := false
var stamp_count := 0
var swish_cooldown := 0.0
var ambient_timer := 0.0
var ambient_drops := 0
var fx := RandomNumberGenerator.new()

func _ready() -> void:
	super._ready()
	fx.randomize()
	hue_seed=fx.randf()
	if _sim_shader==null:
		_sim_shader=Shader.new()
		_sim_shader.code=SIM_SHADER
		_display_shader=Shader.new()
		_display_shader.code=DISPLAY_SHADER
	blob=GradientTexture2D.new()
	blob.width=128
	blob.height=128
	blob.fill=GradientTexture2D.FILL_RADIAL
	blob.fill_from=Vector2(.5,.5)
	blob.fill_to=Vector2(1,.5)
	var soft := Gradient.new()
	soft.offsets=PackedFloat32Array([0.0,.45,1.0])
	soft.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.55),Color(1,1,1,0)])
	blob.gradient=soft
	for i in range(2):
		var vp := SubViewport.new()
		vp.size=SIM
		vp.disable_3d=true
		vp.transparent_bg=false
		vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		var rect := ColorRect.new()
		rect.size=Vector2(SIM)
		rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader=_sim_shader
		rect.material=mat
		vp.add_child(rect)
		var layer := Node2D.new()
		layer.scale=Vector2(SIM)/WORLD
		layer.draw.connect(_draw_stamps.bind(i))
		vp.add_child(layer)
		add_child(vp)
		sims.append(vp)
		sim_materials.append(mat)
		stamp_layers.append(layer)
	for i in range(2):
		sim_materials[i].set_shader_parameter("prev",sims[1-i].get_texture())
	display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode=TextureRect.STRETCH_SCALE
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	display_material.shader=_display_shader
	display.material=display_material
	display.texture=sims[0].get_texture()
	add_child(display)
	overlay.size=WORLD
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	header("Čarobna voda",Color.WHITE)
	_fit_world()
	ambient_timer=1.2

func frame_changed() -> void:
	_fit_world()

## The water covers the whole visible screen, not only the 720×1280 frame:
## simulation coordinates stay design coordinates offset by the bleed.
func _fit_world() -> void:
	if sims.is_empty(): return
	var area := full_rect()
	var sim := Vector2i(roundi(area.size.x*float(SIM.x)/WORLD.x),roundi(area.size.y*float(SIM.y)/WORLD.y))
	for i in range(sims.size()):
		sims[i].size=sim
		(sims[i].get_child(0) as Control).size=Vector2(sim)
		stamp_layers[i].scale=Vector2(sim)/area.size
		stamp_layers[i].position=-area.position*stamp_layers[i].scale
		sim_materials[i].set_shader_parameter("world",area.size)
		sim_materials[i].set_shader_parameter("origin",area.position)
	display.position=area.position
	display.size=area.size
	display_material.set_shader_parameter("world",area.size)
	display_material.set_shader_parameter("origin",area.position)
	# Both buffers are cleared at the new size on the next two frames.
	frame=0

func cancel_gestures() -> void:
	fingers.clear()

# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch:
		if event.pressed: press(event.index,pointer(event))
		else: release(event.index)
	elif event is InputEventScreenDrag:
		move(event.index,pointer(event))
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: press(-1,pointer(event))
		else: release(-1)
	elif event is InputEventMouseMotion and fingers.has(-1):
		move(-1,pointer(event))

func _on_button(p: Vector2) -> bool:
	for b in buttons:
		if b.visible and Rect2(b.position,b.size).grow(6).has_point(p): return true
	return false

## Each new touch gets the next color: golden-ratio hue steps keep neighbours distinct.
func next_color() -> Color:
	touch_count+=1
	return Color.from_hsv(fposmod(hue_seed+touch_count*.618034,1.0),fx.randf_range(.72,.9),1.0)

func press(id: int, p: Vector2) -> void:
	if _on_button(p): return
	if fingers.has(id): release(id)
	touched=true
	idle=0
	var color := next_color()
	fingers[id]={"pos":p,"color":color,"moved":Vector2.ZERO,"velocity":Vector2.ZERO,"travel":0.0,"shape_travel":0.0,"stamp_travel":0.0,"stir_travel":0.0,"sound_travel":0.0}
	splash(p,color,1.0)
	note_index=clampi(note_index+[-2,-1,1,2][fx.randi_range(0,3)],0,PENTATONIC.size()-1)
	Sound.effect("fluid_drop",PENTATONIC[note_index]*fx.randf_range(.98,1.02))
	# The color blooms outward a moment after the drop lands.
	pending_sounds.append({"t":.12,"key":"fluid_spread","pitch":fx.randf_range(.9,1.1)})

func move(id: int, p: Vector2) -> void:
	if not fingers.has(id): return
	var f: Dictionary=fingers[id]
	var from: Vector2=f.pos
	var dist := from.distance_to(p)
	if dist<1.0: return
	idle=0
	f.moved+=p-from
	var speed: float=f.velocity.length()
	# A slow hue drift inside one stroke makes the trail richer.
	var col: Color=f.color
	col.h=fposmod(col.h+.00025*dist,1.0)
	f.color=col
	var steps := ceili(dist/8.0)
	var radius := clampf(30.0+speed*.012,30.0,58.0)
	for k in range(1,steps+1):
		pending_stamps.append({"kind":"blob","p":from.lerp(p,float(k)/steps),"r":radius,"color":Color(col,.85)})
	f.travel+=dist
	f.shape_travel+=dist
	f.stamp_travel+=dist
	f.stir_travel+=dist
	f.sound_travel+=dist
	if f.stir_travel>=22.0:
		f.stir_travel=0.0
		add_stirrer(p,f.velocity.limit_length(1500)*.9,85.0,fx.randf_range(-1,1)*minf(speed*.25,220.0),0.0,1.1)
	if f.shape_travel>=70.0:
		f.shape_travel-=70.0
		spawn_shape(p,col,f.velocity*.25+Vector2.from_angle(fx.randf()*TAU)*fx.randf_range(30,90),fx.randf_range(22,40))
	if f.stamp_travel>=150.0:
		f.stamp_travel=0.0
		pending_stamps.append({"kind":SHAPES[fx.randi_range(0,SHAPES.size()-1)],"p":p,"r":fx.randf_range(26,40),"rot":fx.randf()*TAU,"color":col.lightened(.25)})
	if f.sound_travel>=240.0 and swish_cooldown<=0:
		f.sound_travel=0.0
		swish_cooldown=.14
		Sound.effect("fluid_swish",clampf(.8+speed/3000.0,.8,1.35))
	f.pos=p

func release(id: int) -> void:
	if not fingers.has(id): return
	var f: Dictionary=fingers[id]
	fingers.erase(id)
	# After a real stroke the color spreads once more where the finger lifts.
	if f.travel>120.0:
		splash(f.pos,f.color,.55)
		Sound.effect("fluid_spread",fx.randf_range(1.05,1.25))

# --- Effects -----------------------------------------------------------------

func splash(p: Vector2, color: Color, power: float) -> void:
	pending_stamps.append({"kind":"blob","p":p,"r":90.0*power,"color":Color(color,.95)})
	pending_stamps.append({"kind":SHAPES[fx.randi_range(0,SHAPES.size()-1)],"p":p,"r":46.0*power,"rot":fx.randf()*TAU,"color":color.lightened(.25)})
	blooms.append({"p":p,"color":color,"age":0.0,"dur":.7*power,"power":power})
	add_stirrer(p,Vector2.ZERO,110.0*power,fx.randf_range(-120,120),260.0*power,.9)
	ripples.append({"p":p,"age":0.0,"strength":power})
	while ripples.size()>MAX_RIPPLES: ripples.pop_front()
	for i in range(int(7*power)):
		var dir := Vector2.from_angle(TAU*i/(7*power)+fx.randf_range(-.3,.3))
		spawn_shape(p+dir*20,color,dir*fx.randf_range(140,260)*power,fx.randf_range(18,34)*maxf(power,.7))

func add_stirrer(p: Vector2, v: Vector2, r: float, swirl: float, radial: float, life: float) -> void:
	stirrers.append({"p":p,"v":v,"r":r,"swirl":swirl,"radial":radial,"life":life,"max":life})
	while stirrers.size()>MAX_STIRRERS: stirrers.pop_front()

func spawn_shape(p: Vector2, color: Color, v: Vector2, size: float) -> void:
	var kind: String=SHAPES[fx.randi_range(0,SHAPES.size()-1)]
	var life := fx.randf_range(1.4,2.4)
	shapes.append({"kind":kind,"p":p,"v":v,"size":size,"rot":fx.randf()*TAU,"spin":fx.randf_range(-2.5,2.5),"age":0.0,"life":life,"color":color.lightened(fx.randf_range(.05,.3)),"seed":fx.randf()*TAU})
	while shapes.size()>MAX_SHAPES: shapes.pop_front()

## Velocity of the finger-driven part of the current, for floating shapes.
func stir_velocity(p: Vector2) -> Vector2:
	var v := Vector2.ZERO
	for s in stirrers:
		var off: Vector2=p-s.p
		var w: float=exp(-off.length_squared()/(s.r*s.r))*(s.life/s.max)
		var n := off/maxf(off.length(),1.0)
		v+=(s.v+Vector2(-n.y,n.x)*s.swirl+n*s.radial)*w
	return v

func ambient_drop() -> void:
	# The wallpaper stays alive when nobody touches it: quiet, smaller drops.
	var area := full_rect()
	var p := Vector2(fx.randf_range(90,630),fx.randf_range(area.position.y+240,area.end.y-120))
	var color := Color.from_hsv(fx.randf(),fx.randf_range(.65,.85),1.0)
	splash(p,color,.6)
	ambient_drops+=1

# --- Frame -------------------------------------------------------------------

func _process(delta: float) -> void:
	tick(delta)
	delta=minf(delta,.05)
	idle+=delta
	swish_cooldown-=delta
	for id in fingers:
		var f: Dictionary=fingers[id]
		f.velocity=f.velocity.lerp(f.moved/maxf(delta,.001),.5)
		f.moved=Vector2.ZERO
	for s in stirrers:
		s.p+=s.v*delta*.5
		s.v*=exp(-delta*1.8)
		s.life-=delta
	stirrers=stirrers.filter(func(s): return s.life>0)
	for r in ripples: r.age+=delta
	ripples=ripples.filter(func(r): return r.age<2.2)
	for s in shapes:
		s.age+=delta
		s.v*=exp(-delta*1.4)
		s.v.y-=30.0*delta
		s.p+=(s.v+stir_velocity(s.p)*.35+Vector2(sin(s.age*3.0+s.seed)*20.0,0))*delta
		s.rot+=s.spin*delta
	shapes=shapes.filter(func(s): return s.age<s.life)
	for b in blooms:
		b.age+=delta
		var t: float=clampf(b.age/b.dur,0,1)
		var grow := 1.0-pow(1.0-t,3.0)
		pending_stamps.append({"kind":"blob","p":b.p,"r":lerpf(60.0,170.0,grow)*b.power,"color":Color(b.color,.2*(1.0-t))})
	blooms=blooms.filter(func(b): return b.age<b.dur)
	for s in pending_sounds: s.t-=delta
	for s in pending_sounds.filter(func(s): return s.t<=0): Sound.effect(s.key,s.pitch)
	pending_sounds=pending_sounds.filter(func(s): return s.t>0)
	if idle>IDLE_AMBIENT and fingers.is_empty():
		ambient_timer-=delta
		if ambient_timer<=0:
			ambient_timer=fx.randf_range(2.5,4.5)
			ambient_drop()
	_step_simulation(delta)
	overlay.queue_redraw()

func _step_simulation(delta: float) -> void:
	var target := frame%2
	var mat := sim_materials[target]
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(MAX_STIRRERS)
	b.resize(MAX_STIRRERS)
	for i in range(stirrers.size()):
		var s: Dictionary=stirrers[i]
		a[i]=Vector4(s.p.x,s.p.y,s.v.x,s.v.y)
		b[i]=Vector4(s.r,s.swirl,s.radial,s.life/s.max)
	mat.set_shader_parameter("stir_a",a)
	mat.set_shader_parameter("stir_b",b)
	mat.set_shader_parameter("dt",delta)
	mat.set_shader_parameter("time",clock)
	mat.set_shader_parameter("reset",frame<2)
	layer_items[target]=pending_stamps.duplicate()
	stamp_count+=pending_stamps.size()
	pending_stamps.clear()
	stamp_layers[target].queue_redraw()
	sims[target].render_target_update_mode=SubViewport.UPDATE_ONCE
	display.texture=sims[target].get_texture()
	var rip := PackedVector4Array()
	rip.resize(MAX_RIPPLES)
	for i in range(ripples.size()):
		var r: Dictionary=ripples[i]
		rip[i]=Vector4(r.p.x,r.p.y,r.age,r.strength)
	display_material.set_shader_parameter("ripples",rip)
	frame+=1

# --- Drawing -----------------------------------------------------------------

func _draw() -> void:
	# Seen only for the first frame, before the water texture exists.
	Art.gradient_rect(self,full_rect(),Color(.035,.07,.16),Color(.09,.04,.17))

func _draw_stamps(index: int) -> void:
	var layer := stamp_layers[index]
	for s in layer_items[index]:
		if s.kind=="blob":
			var r: float=s.r
			layer.draw_texture_rect(blob,Rect2(s.p-Vector2(r,r),Vector2(r,r)*2),false,s.color)
		else:
			for poly in shape_polygons(s.kind,s.p,s.r,s.rot):
				layer.draw_colored_polygon(poly,s.color)

func _draw_overlay() -> void:
	var c := overlay
	var area := full_rect()
	var top := shift(-1)
	Art.gradient_rect(c,Rect2(area.position.x,area.position.y,area.size.x,170+top-area.position.y),Color(0,0,0,.32),Color(0,0,0,0))
	Art.title(c,"Čarobna voda",Vector2(106,88+top),32,Color.WHITE,508,HORIZONTAL_ALIGNMENT_CENTER)
	for r in ripples:
		var age: float=r.age
		var a: float=clampf(1.0-age/1.3,0,1)*.45*r.strength
		if a<=0: continue
		c.draw_arc(r.p,age*420.0,0,TAU,64,Color(1,1,1,a),3.0,true)
		if age>.15: c.draw_arc(r.p,(age-.15)*420.0,0,TAU,64,Color(1,1,1,a*.5),2.0,true)
	for s in shapes: _draw_shape(c,s)
	for id in fingers:
		var f: Dictionary=fingers[id]
		Art.glow(c,f.pos,78,Color(f.color,.55),7)
		c.draw_circle(f.pos,22,Color(1,1,1,.88))
		c.draw_arc(f.pos,32,0,TAU,40,Color(f.color.lightened(.3),.9),4,true)
	var hint := 1.0 if not touched else clampf((idle-IDLE_HINT)/1.5,0,1)
	if hint>0: _draw_hint(c,hint)

func _draw_shape(c: CanvasItem, s: Dictionary) -> void:
	var age: float=s.age
	var life: float=s.life
	var pop := clampf(age/.18,0,1)
	pop=1.0+2.7*pow(pop-1.0,3.0)+1.7*pow(pop-1.0,2.0)  # ease-out-back
	var a := clampf((life-age)/(life*.4),0,1)
	var size: float=s.size*pop
	var col: Color=s.color
	if s.kind=="bubble":
		c.draw_circle(s.p,size,Color(col,.18*a))
		c.draw_arc(s.p,size,0,TAU,32,Color(1,1,1,.8*a),3,true)
		c.draw_circle(s.p+Vector2(-size*.35,-size*.35),size*.18,Color(1,1,1,.85*a))
		return
	Art.glow(c,s.p,size*1.5,Color(col,.35*a),4)
	for poly in shape_polygons(s.kind,s.p,size,s.rot):
		c.draw_colored_polygon(poly,Color(col,a))
		var outline: PackedVector2Array=poly.duplicate()
		outline.append(poly[0])
		c.draw_polyline(outline,Color(1,1,1,.85*a),3,true)
	if s.kind=="fish":
		c.draw_circle(s.p+Vector2(size*.62,-size*.1).rotated(s.rot),maxf(2.5,size*.1),Color(1,1,1,a))

func _draw_hint(c: CanvasItem, alpha: float) -> void:
	var pulse := .5+.5*sin(clock*3.0)
	var center := Vector2(360,700)
	for i in range(3):
		var k := fposmod(clock*.6+i/3.0,1.0)
		c.draw_arc(center,40+k*120,0,TAU,64,Color(1,1,1,(1.0-k)*.4*alpha),3,true)
	Art.glow(c,center,70+pulse*10,Color(Art.AQUA,.5*alpha),6)
	Art.icon(c,"drop",center,56,Color(1,1,1,alpha))
	Art.pill(c,Vector2(360,880),"Dodirni i prevuci prstom",26,Color(1,1,1,.16*alpha),Color(1,1,1,alpha),Vector2(28,16))

## Polygons of a stamp/particle shape, centred on p with radius s.
static func shape_polygons(kind: String, p: Vector2, s: float, rot: float) -> Array[PackedVector2Array]:
	var local: Array[PackedVector2Array] = []
	var pts := PackedVector2Array()
	match kind:
		"star":
			for i in range(10): pts.append(Vector2.from_angle(-PI/2+i*PI/5)*s*(1.0 if i%2==0 else .46))
		"heart":
			for i in range(28):
				var t := TAU*i/28
				pts.append(Vector2(16*pow(sin(t),3),-(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t)))*s/17.0)
		"flower":
			for i in range(40):
				var t := TAU*i/40
				pts.append(Vector2.from_angle(t)*s*(.62+.38*cos(5*t)))
		"diamond":
			pts=PackedVector2Array([Vector2(0,-s),Vector2(s*.7,0),Vector2(0,s),Vector2(-s*.7,0)])
		"drop":
			pts.append(Vector2(0,-s))
			for i in range(21):
				var t := PI*i/20
				pts.append(Vector2(cos(t)*s*.7,sin(t)*s*.72+s*.1))
		"fish":
			for i in range(24):
				var t := TAU*i/24
				pts.append(Vector2(cos(t)*s*.85+s*.2,sin(t)*s*.5))
			local.append(PackedVector2Array([Vector2(-s*.5,0),Vector2(-s*1.1,-s*.5),Vector2(-s*1.0,0),Vector2(-s*1.1,s*.5)]))
		_:
			for i in range(24): pts.append(Vector2.from_angle(TAU*i/24)*s)
	local.push_front(pts)
	var out: Array[PackedVector2Array] = []
	for poly in local:
		var moved := PackedVector2Array()
		for q in poly: moved.append(p+q.rotated(rot))
		out.append(moved)
	return out
