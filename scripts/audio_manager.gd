extends Node
class_name ChaosAudioManager

# Kenney CC0 audio is fetched by scripts/setup_audio_assets.sh before export.
const SOUND_FILES := {
	"punch": "res://assets/audio/punch_light.ogg",
	"impact": "res://assets/audio/impact_generic.ogg",
	"dash": "res://assets/audio/dash_whoosh.ogg",
	"special": "res://assets/audio/force_field.ogg",
	"projectile": "res://assets/audio/laser_large.ogg",
	"explosion": "res://assets/audio/explosion_crunch.ogg",
	"hit": "res://assets/audio/impact_generic.ogg",
	"defeat": "res://assets/audio/impact_mining.ogg",
	"metal_heavy": "res://assets/audio/impact_metal_heavy.ogg",
	"plate_heavy": "res://assets/audio/impact_plate_heavy.ogg",
	"mining": "res://assets/audio/impact_mining.ogg",
	"bell_heavy": "res://assets/audio/impact_bell_heavy.ogg",
	"force_field": "res://assets/audio/force_field.ogg",
	"force_field_alt": "res://assets/audio/force_field_alt.ogg",
	"laser_large": "res://assets/audio/laser_large.ogg",
	"laser_large_alt": "res://assets/audio/laser_large_alt.ogg",
	"thruster": "res://assets/audio/thruster_fire.ogg",
	"thruster_alt": "res://assets/audio/thruster_fire_alt.ogg",
	"low_explosion": "res://assets/audio/low_frequency_explosion.ogg",
	"slime": "res://assets/audio/slime.ogg",
	"space_engine": "res://assets/audio/space_engine_large.ogg",
	"space_engine_alt": "res://assets/audio/space_engine.ogg",
	"crunch_explosion": "res://assets/audio/explosion_crunch.ogg"
}

var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var music_player: AudioStreamPlayer
var music_volume := 0.65
var sfx_volume := 0.85

func _ready() -> void:
	add_to_group("sound_manager")
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SOUND_FILES:
		var stream = load(SOUND_FILES[key])
		if stream is AudioStream:
			streams[key] = stream
	for i in range(16):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		player.volume_db = -8.0
		add_child(player)
		players.append(player)

	# Retribution is downloaded from its licensed Pixabay page during Android builds.
	# It is embedded as background music, never exposed as a standalone game download.
	var music_path := "res://assets/music/retribution.mp3"
	if ResourceLoader.exists(music_path):
		var music_stream := load(music_path)
		if music_stream is AudioStreamMP3:
			music_stream.loop = true
			music_player = AudioStreamPlayer.new()
			music_player.name = "BackgroundMusic"
			music_player.bus = "Master"
			music_player.volume_db = linear_to_db(maxf(0.001, music_volume)) - 3.0
			music_player.stream = music_stream
			music_player.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(music_player)
			music_player.play()

func play_sfx(key: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not streams.has(key) or players.is_empty():
		return
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	player.stop()
	player.stream = streams[key]
	player.volume_db = clampf(linear_to_db(maxf(0.001, sfx_volume)) - 2.0 + volume_db, -50.0, 2.0)
	player.pitch_scale = clampf(pitch, 0.88, 1.12)
	player.play()

func play_fighter_special(style: int) -> void:
	var primary := "force_field"
	var secondary := ""
	match style:
		0: # Vanguard: ground-shock impact
			primary = "mining"
			secondary = "low_explosion"
		1: # Striker: aggressive burst
			primary = "crunch_explosion"
			secondary = "metal_heavy"
		2: # Phantom: phase shift
			primary = "force_field_alt"
			secondary = "space_engine"
		3: # Sentinel: barrier deployment
			primary = "force_field"
			secondary = "bell_heavy"
		4: # Volt: electrical discharge
			primary = "laser_large"
			secondary = "laser_large_alt"
		5: # Reaper: dark drain
			primary = "slime"
			secondary = "low_explosion"
		6: # Velocity: propulsion burst
			primary = "thruster"
			secondary = "thruster_alt"
		7: # Titan: earthbreaker
			primary = "mining"
			secondary = "plate_heavy"
		8: # Tempest: cyclone surge
			primary = "space_engine"
			secondary = "force_field_alt"
	play_sfx(primary, 0.0, randf_range(0.96, 1.04))
	if secondary != "":
		play_sfx(secondary, -5.0, randf_range(0.96, 1.04))

func play_boss_attack(boss_title: String) -> void:
	var primary := "plate_heavy"
	var secondary := "low_explosion"
	match boss_title:
		"IRON WARDEN":
			primary = "metal_heavy"
			secondary = "plate_heavy"
		"VOLT TYRANT":
			primary = "laser_large"
			secondary = "low_explosion"
		"VOID REAPER":
			primary = "slime"
			secondary = "force_field"
		"FROST COLOSSUS":
			primary = "bell_heavy"
			secondary = "space_engine"
		"ASHEN OVERLORD":
			primary = "crunch_explosion"
			secondary = "mining"
		"STORM EMPRESS":
			primary = "laser_large_alt"
			secondary = "force_field_alt"
	play_sfx(primary, 1.0, 0.94)
	play_sfx(secondary, -3.0, 0.98)

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	if is_instance_valid(music_player):
		music_player.volume_db = linear_to_db(maxf(0.001, music_volume)) - 3.0

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
