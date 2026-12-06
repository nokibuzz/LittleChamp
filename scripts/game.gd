extends Node
## Only local preferences. No accounts, analytics, networking or gameplay gates.
signal preferences_changed
var superhero := false
var effects := true
var voice := true
var music := true
var child_name := "Mali šampion"
var child_genitive := "malog šampiona"
var child_dative := "malom šampionu"
var child_possessive := "Šampionov"
var rng := RandomNumberGenerator.new()
const PREFS := "user://preferences.cfg"
const INGREDIENTS := ["ice", "boba", "jelly", "berry", "lemon", "foam"]
const RECIPES := [["ice", "boba"], ["berry", "foam"], ["lemon", "jelly"]]
const LOSS_REACTIONS := ["lose_meme", "lose_corner"]
## Real, public-domain children's songs. Token: NOTE[_][+BASS]
## "_" doubles the tile length (a held note); "+X" adds a left-hand bass note.
const SONGS := [
	{"name": "Blistaj, zvezdo mala", "subtitle": "Uspavanka", "color": Color("1fb5cc"), "speed": 1.7,
		"chart": "C4+C3 C4 G4+E3 G4 A4+F3 A4 G4_+C3 F4+F2 F4 E4+C3 E4 D4+G2 D4 C4_+C3 G4+C3 G4 F4+F2 F4 E4+C3 E4 D4_+G2 G4+C3 G4 F4+F2 F4 E4+C3 E4 D4_+G2 C4+C3 C4 G4+E3 G4 A4+F3 A4 G4_+C3 F4+F2 F4 E4+C3 E4 D4+G2 D4 C4_+C3"},
	{"name": "Srećan rođendan", "subtitle": "Za svaku proslavu", "color": Color("ff6f91"), "speed": 1.6,
		"chart": "G3 G3 A3+C3 G3 C4 B3_+G2 G3 G3 A3+G2 G3 D4 C4_+C3 G3 G3 G4+C3 E4 C4 B3+F2 A3_ F4 F4 E4+C3 C4 D4+G2 C4_+C3"},
	{"name": "Bratec Martin", "subtitle": "Dečja pesmica", "color": Color("2fbf86"), "speed": 1.9,
		"chart": "C4+C3 D4 E4 C4 C4+C3 D4 E4 C4 E4+C3 F4 G4_ E4+C3 F4 G4_ G4+C3 A4 G4 F4 E4 C4 G4+C3 A4 G4 F4 E4 C4 C4+C3 G3+G2 C4_+C3 C4+C3 G3+G2 C4_+C3"},
	{"name": "Oda radosti", "subtitle": "Betoven", "color": Color("7b5cff"), "speed": 1.9,
		"chart": "E4+C3 E4 F4 G4 G4+G2 F4 E4 D4 C4+C3 C4 D4 E4 E4+G2 D4 D4_ E4+C3 E4 F4 G4 G4+G2 F4 E4 D4 C4+C3 C4 D4 E4 D4+G2 C4 C4_+C3 D4+G2 D4 E4+C3 C4 D4+G2 E4 F4 E4+C3 C4 D4+G2 E4 F4 E4+C3 D4 C4+C3 D4 G3_+G2 E4+C3 E4 F4 G4 G4+G2 F4 E4 D4 C4+C3 C4 D4 E4 D4+G2 C4 C4_+C3"},
	{"name": "Zvončići", "subtitle": "Novogodišnja", "color": Color("ff9f1c"), "speed": 2.0,
		"chart": "E4+C3 E4 E4_ E4+C3 E4 E4_ E4+C3 G4 C4 D4 E4_+C3 F4+F2 F4 F4 F4 F4+C3 E4 E4 E4 E4+G2 D4 D4 E4 D4_+G2 G4_ E4+C3 E4 E4_ E4+C3 E4 E4_ E4+C3 G4 C4 D4 E4_+C3 F4+F2 F4 F4 F4 F4+C3 E4 E4 E4 G4+G2 G4 F4 D4 C4_+C3"},
]
var _charts: Dictionary = {}
var piano_relaxed := true
var piano_best: Dictionary = {}
## "Put do Halanda": how many levels are finished (the next one is unlocked).
var path_progress := 0

func _ready() -> void:
	rng.randomize()
	var profile_path := "res://assets/characters/private/profile.json"
	if FileAccess.file_exists(profile_path):
		var profile = JSON.parse_string(FileAccess.get_file_as_string(profile_path))
		if profile is Dictionary:
			child_name=profile.get("name",child_name)
			child_genitive=profile.get("genitive",child_genitive)
			child_dative=profile.get("dative",child_dative)
			child_possessive=profile.get("possessive",child_possessive)
	var cfg := ConfigFile.new()
	if cfg.load(PREFS) == OK:
		superhero = cfg.get_value("preferences", "superhero", false)
		effects = cfg.get_value("preferences", "effects", true)
		voice = cfg.get_value("preferences", "voice", true)
		music = cfg.get_value("preferences", "music", true)
		piano_relaxed = cfg.get_value("preferences", "piano_relaxed", true)
		piano_best = cfg.get_value("piano", "best", {})
		path_progress = cfg.get_value("path", "progress", 0)

func save_preferences() -> void:
	var cfg := ConfigFile.new()
	for key in ["superhero", "effects", "voice", "music", "piano_relaxed"]:
		cfg.set_value("preferences", key, get(key))
	cfg.set_value("piano", "best", piano_best)
	cfg.set_value("path", "progress", path_progress)
	cfg.save(PREFS)
	preferences_changed.emit()

func boy_texture() -> Texture2D:
	return load("res://assets/characters/private/boy-hero.png" if superhero else "res://assets/characters/private/boy-football.png")

static func note_to_midi(token: String) -> int:
	var names := {"C":0,"D":2,"E":4,"F":5,"G":7,"A":9,"B":11}
	var pitch: int=names.get(token.substr(0,1).to_upper(),0)
	var rest := token.substr(1)
	if rest.begins_with("#"):
		pitch+=1
		rest=rest.substr(1)
	elif rest.begins_with("b") and rest.length()>1:
		pitch-=1
		rest=rest.substr(1)
	return 12*(int(rest)+1)+pitch

## Expands a song into tiles: pitch, bass, length in rows, start row and lane.
## Lanes follow the melody's direction (higher = further right), and repeated
## notes zig-zag, so no two consecutive tiles share a lane.
func song_chart(index: int) -> Array:
	index=clampi(index,0,SONGS.size()-1)
	if _charts.has(index): return _charts[index]
	var tiles: Array = []
	var start := 0.0
	var lane := 1
	var previous := -1
	var zig := 1
	for token in String(SONGS[index].chart).split(" ",false):
		var parts := token.split("+")
		var melody := parts[0]
		var rows := 1
		if melody.ends_with("_"):
			rows=2
			melody=melody.trim_suffix("_")
		var midi := note_to_midi(melody)
		var bass := note_to_midi(parts[1]) if parts.size()>1 else -1
		if previous>=0:
			var diff := midi-previous
			var step := 0
			if diff==0:
				step=zig
				zig=-zig
			else:
				step=signi(diff)*(2 if absi(diff)>4 else 1)
			var next := lane+step
			if next<0 or next>3: next=lane-step
			lane=clampi(next,0,3)
		tiles.append({"midi":midi,"bass":bass,"rows":rows,"start":start,"lane":lane})
		start+=rows
		previous=midi
	_charts[index]=tiles
	return tiles
