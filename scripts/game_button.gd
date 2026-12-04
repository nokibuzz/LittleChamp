class_name GameButton
extends Button
## Code-drawn button: soft elevation, press-in scale, optional card layout with
## an icon tile, subtitle and trailing chevron, or a pill switch.
var caption := ""
var subtitle := ""
var symbol := ""
var fill := Color.WHITE
var ink := Art.INK
var active := false
var icon_size := 34.0
var caption_size := 25
var icon_tile := Color.TRANSPARENT
var trailing := ""
var radius := 24.0
var elevation := 1.0
var style := "solid"  # solid | card | switch | ghost
var switch_on := false
var press := 0.0
var _press_tween: Tween

func _ready() -> void:
	flat=true
	focus_mode=Control.FOCUS_NONE
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button_down.connect(func(): _animate(1.0))
	button_up.connect(func(): _animate(0.0))
	mouse_entered.connect(func(): queue_redraw())
	mouse_exited.connect(func(): queue_redraw())
	visibility_changed.connect(func(): press=0.0)

func _animate(target: float) -> void:
	if _press_tween and _press_tween.is_valid(): _press_tween.kill()
	_press_tween=create_tween()
	_press_tween.tween_method(func(v: float):
		press=v
		queue_redraw()
	,press,target,.08 if target>0 else .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	var scale_factor := 1.0-press*.04
	var center := size*.5
	draw_set_transform(center*(1.0-scale_factor),0,Vector2.ONE*scale_factor)
	var rect := Rect2(Vector2.ZERO,size)
	if style=="switch":
		_draw_switch(rect)
		draw_set_transform(Vector2.ZERO)
		return
	if style!="ghost" and elevation>0:
		Art.shadow(self,rect,radius,elevation*(1.0-press*.6),5.0-press*3.0)
	var body := fill
	if is_hovered() and not disabled: body=body.lightened(.04)
	if press>0: body=body.darkened(.06*press)
	if style!="ghost": Art.panel(self,rect,body,radius)
	if style!="ghost" and fill.get_luminance()<.75:
		# Subtle top sheen on colored buttons.
		Art.gradient_box(self,Rect2(rect.position,Vector2(rect.size.x,rect.size.y*.5)),Color(1,1,1,.16),Color(1,1,1,0),radius)
	if active: Art.panel(self,rect.grow(-1),Color.TRANSPARENT,radius,Art.BLUE,4)
	if style=="card": _draw_card(rect)
	else: _draw_solid(rect)
	if disabled: Art.panel(self,rect,Color(1,1,1,.45),radius)
	draw_set_transform(Vector2.ZERO)

func _draw_solid(rect: Rect2) -> void:
	var has_icon := not symbol.is_empty()
	var has_caption := not caption.is_empty()
	var lines := caption.split("\n")
	var widest := 0.0
	for line in lines: widest=maxf(widest,Art.text_width(line,caption_size,true))
	var gap := 12.0 if has_icon and has_caption else 0.0
	var icon_w := icon_size if has_icon else 0.0
	var total := icon_w+gap+(widest if has_caption else 0.0)
	var start := maxf(14.0,(rect.size.x-total)*.5)
	if has_icon:
		var px := start+icon_w*.5 if has_caption else rect.size.x*.5
		Art.icon(self,symbol,Vector2(px,rect.size.y*.5),icon_size,ink)
	if has_caption:
		var left := start+icon_w+gap if has_icon else 0.0
		var width := rect.size.x-left-(10.0 if has_icon else 0.0)
		for i in range(lines.size()):
			var y := rect.size.y*.5+caption_size*.36+(i-(lines.size()-1)*.5)*(caption_size+2)
			Art.title(self,lines[i],Vector2(left,y),caption_size,ink,width if not has_icon else -1,HORIZONTAL_ALIGNMENT_CENTER if not has_icon else HORIZONTAL_ALIGNMENT_LEFT)

func _draw_card(rect: Rect2) -> void:
	var tile := minf(rect.size.y-28,104)
	var tile_rect := Rect2(Vector2(18,(rect.size.y-tile)*.5),Vector2(tile,tile))
	if icon_tile.a>0:
		Art.gradient_box(self,tile_rect,icon_tile.lightened(.25),icon_tile,22)
	if not symbol.is_empty():
		Art.icon(self,symbol,tile_rect.get_center(),icon_size,ink if icon_tile.a==0 else Color.WHITE)
	var left := tile_rect.end.x+20
	var cy := rect.size.y*.5
	if subtitle.is_empty():
		Art.title(self,caption,Vector2(left,cy+caption_size*.36),caption_size,Art.INK)
	else:
		Art.title(self,caption,Vector2(left,cy-4),caption_size,Art.INK)
		Art.text(self,subtitle,Vector2(left,cy+caption_size*.36+12),int(caption_size*.68),Art.MUTED)
	if not trailing.is_empty():
		var c := Vector2(rect.size.x-44,cy)
		draw_circle(c,24,Color(ink,.12) if icon_tile.a==0 else Color(icon_tile,.16))
		if trailing=="chevron":
			Art.line(self,[c+Vector2(-4,-9),c+Vector2(5,0),c+Vector2(-4,9)],icon_tile if icon_tile.a>0 else ink,4)
		else:
			Art.icon(self,trailing,c,22,icon_tile if icon_tile.a>0 else ink)

func _draw_switch(rect: Rect2) -> void:
	var track := Rect2(rect.size.x-96,(rect.size.y-52)*.5,96,52)
	Art.panel(self,track,Art.GREEN if switch_on else Color("d5dce6"),26)
	var knob_x := track.end.x-26 if switch_on else track.position.x+26
	draw_circle(Vector2(knob_x,track.get_center().y+2),21,Color(0,0,0,.12))
	draw_circle(Vector2(knob_x,track.get_center().y),21,Color.WHITE)
	if not caption.is_empty():
		Art.title(self,caption,Vector2(0,rect.size.y*.5+8),22,Art.GREEN if switch_on else Art.MUTED,track.position.x-12,HORIZONTAL_ALIGNMENT_RIGHT)
