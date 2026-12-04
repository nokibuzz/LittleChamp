extends Control
var stage := Control.new()
var current: GameScreen
var modal: GameScreen
var current_name := "home"
var returning_to := "home"

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	get_tree().auto_accept_quit=false
	add_child(stage)
	stage.size=Vector2(720,1280)
	resized.connect(_layout)
	_layout()
	open_screen("home")

func _layout() -> void:
	var factor := minf(size.x/720.0,size.y/1280.0)
	stage.scale=Vector2.ONE*factor
	stage.position=(size-Vector2(720,1280)*factor)/2

func open_screen(destination: String) -> void:
	Sound.stop_activity()
	if current:
		stage.remove_child(current)
		current.queue_free()
	current_name=destination
	match destination:
		"bar": current=preload("res://scripts/bar.gd").new()
		"piano": current=preload("res://scripts/piano.gd").new()
		"football": current=preload("res://scripts/football.gd").new()
		"fluid": current=preload("res://scripts/fluid.gd").new()
		_: current=preload("res://scripts/home.gd").new()
	current.size=Vector2(720,1280)
	current.navigate.connect(_navigate)
	current.settings_requested.connect(open_settings)
	stage.add_child(current)
	current.modulate.a=0
	current.create_tween().tween_property(current,"modulate:a",1.0,.2)

func _navigate(destination: String) -> void:
	if destination=="football": returning_to=current_name
	if destination=="return": destination=returning_to
	open_screen(destination)

func open_settings() -> void:
	if modal: return
	Sound.stop_activity()
	current.process_mode=Node.PROCESS_MODE_DISABLED
	modal=preload("res://scripts/settings.gd").new()
	modal.size=Vector2(720,1280)
	modal.navigate.connect(func(_dest): close_settings())
	stage.add_child(modal)

func close_settings() -> void:
	if not modal: return
	stage.remove_child(modal)
	modal.queue_free()
	modal=null
	current.process_mode=Node.PROCESS_MODE_INHERIT
	if current.has_method("cancel_gestures"): current.cancel_gestures()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if modal: close_settings()
		elif current_name!="home": open_screen("home")
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()
	elif what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if current and current.has_method("cancel_gestures"): current.cancel_gestures()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if modal: close_settings()
		elif current_name!="home": open_screen("home")
