extends Node
var voice_player := AudioStreamPlayer.new()
var music_player := AudioStreamPlayer.new()
var pouring := AudioStreamPlayer.new()
var sipping := AudioStreamPlayer.new()
var effects_pool: Array[AudioStreamPlayer] = []
var cursor := 0
var piano_notes: Dictionary = {}
var piano_pool: Array[AudioStreamPlayer] = []
var piano_cursor := 0
const PIANO_LOW := 40
const PIANO_HIGH := 86
var last_voice := ""
var voice_cooldown := 0.0
var suspended := false
var last_priority := 0
var dialogue_active := false
var voice_queue: Array[String] = []

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(voice_player)
	add_child(music_player)
	add_child(pouring)
	add_child(sipping)
	voice_player.finished.connect(_next_line)
	for i in range(10):
		var player := AudioStreamPlayer.new()
		add_child(player)
		effects_pool.append(player)
	# Real songs need a chromatic range for melody and left-hand bass.
	for i in range(8):
		var player := AudioStreamPlayer.new()
		add_child(player)
		piano_pool.append(player)
	for midi in range(PIANO_LOW,PIANO_HIGH+1):
		var path := "res://assets/audio/piano/p%d.wav" % midi
		if ResourceLoader.exists(path): piano_notes[midi]=load(path)
	music_player.stream=load("res://assets/audio/music/ambience.wav")
	(music_player.stream as AudioStreamWAV).loop_mode=AudioStreamWAV.LOOP_FORWARD
	(music_player.stream as AudioStreamWAV).loop_end=(music_player.stream as AudioStreamWAV).data.size()/2
	music_player.volume_db=-24
	music_player.play()
	pouring.stream=load("res://assets/audio/sfx/pour.wav")
	(pouring.stream as AudioStreamWAV).loop_mode=AudioStreamWAV.LOOP_FORWARD
	(pouring.stream as AudioStreamWAV).loop_end=(pouring.stream as AudioStreamWAV).data.size()/2
	pouring.volume_db=-12
	sipping.stream=load("res://assets/audio/sfx/sip_loop.wav")
	(sipping.stream as AudioStreamWAV).loop_mode=AudioStreamWAV.LOOP_FORWARD
	(sipping.stream as AudioStreamWAV).loop_end=(sipping.stream as AudioStreamWAV).data.size()/2
	sipping.volume_db=-10
	Game.preferences_changed.connect(sync)
	sync()

func _process(delta: float) -> void:
	voice_cooldown=maxf(0,voice_cooldown-delta)
	music_player.volume_db=lerpf(music_player.volume_db,-34.0 if voice_player.playing else -24.0,minf(delta*7,1))
	for p in effects_pool:
		p.volume_db=lerpf(p.volume_db,-20.0 if voice_player.playing else -10.0,minf(delta*8,1))
	pouring.volume_db=-22.0 if voice_player.playing else -12.0
	sipping.volume_db=-20.0 if voice_player.playing else -10.0

func sync() -> void:
	if not Game.voice:
		voice_player.stop()
		voice_queue.clear()
		dialogue_active=false
	if not Game.effects:
		stop_pour()
		stop_sip()
		for p in effects_pool: p.stop()
		for p in piano_pool: p.stop()
	music_player.stream_paused=not Game.music or suspended

func say(key: String, priority: int = 0) -> void:
	if not Game.voice or suspended or (key==last_voice and voice_cooldown>0): return
	if key in ["cola","goal"]: priority=2
	if dialogue_active and voice_player.playing:
		# Finish the child's line before a goal or cola warning. Ordinary hints
		# cannot cut the dialogue off; urgent feedback replaces the pending reply.
		if priority>=2:
			voice_queue.assign([key])
		return
	if voice_player.playing and last_priority>priority: return
	_play_line(key,priority)

func loss_reaction() -> String:
	var key: String=Game.LOSS_REACTIONS[Game.rng.randi_range(0,Game.LOSS_REACTIONS.size()-1)]
	outcome_line(key)
	return key

func outcome_line(key: String) -> void:
	if not Game.voice or suspended: return
	# A finished attempt needs immediate feedback, rather than a stale pass
	# conversation. Later ordinary dialogue waits until this reaction finishes.
	voice_player.stop()
	voice_queue.clear()
	dialogue_active=false
	last_priority=0
	voice_cooldown=0
	say(key,2)

func say_sequence(keys: Array[String]) -> void:
	if not Game.voice or suspended or keys.is_empty(): return
	voice_queue.assign(keys)
	dialogue_active=true
	# Let a currently spoken health warning finish before starting the exchange.
	if voice_player.playing and last_priority>=2: return
	voice_player.stop()
	_next_line()

func _next_line() -> void:
	if not Game.voice or suspended:
		voice_queue.clear()
	if voice_queue.is_empty():
		dialogue_active=false
		last_priority=0
		return
	var key := voice_queue.pop_front() as String
	_play_line(key,0)

func _play_line(key: String, priority: int) -> void:
	var path := "res://assets/audio/voice/%s.mp3" % key
	if not ResourceLoader.exists(path):
		if dialogue_active: _next_line()
		return
	voice_player.stream=load(path)
	voice_player.volume_db=-2
	voice_player.play()
	last_voice=key
	last_priority=priority
	voice_cooldown=3.0

func effect(key: String, pitch: float = 1.0) -> void:
	if not Game.effects or suspended: return
	var path := "res://assets/audio/sfx/%s.wav" % key
	if not ResourceLoader.exists(path): return
	var p := effects_pool[cursor%effects_pool.size()]
	cursor+=1
	p.stream=load(path)
	p.pitch_scale=pitch
	p.volume_db=-20 if voice_player.playing else -10
	p.play()

func piano(midi: int, volume_db: float = -6.0) -> void:
	if not Game.effects or suspended: return
	# Out-of-range notes are folded by octaves, so every song stays playable.
	while midi<PIANO_LOW: midi+=12
	while midi>PIANO_HIGH: midi-=12
	if not piano_notes.has(midi): return
	var p := piano_pool[piano_cursor%piano_pool.size()]
	piano_cursor+=1
	p.stream=piano_notes[midi]
	p.volume_db=volume_db
	p.play()

func start_pour() -> void:
	if Game.effects and not suspended and not pouring.playing: pouring.play()

func stop_pour() -> void:
	pouring.stop()

func start_sip() -> void:
	if Game.effects and not suspended and not sipping.playing: sipping.play()

func stop_sip() -> void:
	sipping.stop()

func stop_activity() -> void:
	stop_pour()
	stop_sip()
	voice_player.stop()
	voice_queue.clear()
	dialogue_active=false
	last_priority=0
	for p in effects_pool: p.stop()
	for p in piano_pool: p.stop()

func suspend(value: bool) -> void:
	suspended=value
	if value: stop_activity()
	sync()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		suspend(true)
	elif what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		suspend(false)

func shutdown() -> void:
	voice_queue.clear()
	dialogue_active=false
	voice_player.stop()
	music_player.stop()
	pouring.stop()
	sipping.stop()
	voice_player.stream=null
	music_player.stream=null
	pouring.stream=null
	sipping.stream=null
	for p in effects_pool:
		p.stop()
		p.stream=null
	for p in piano_pool:
		p.stop()
		p.stream=null
	piano_notes.clear()

func _exit_tree() -> void:
	shutdown()
