extends Node
class_name ChaosAudioManager

const SOUND_FILES := {
	"punch": "res://assets/audio/player_punch.wav",
	"impact": "res://assets/audio/enemy_impact.wav",
	"dash": "res://assets/audio/dash_whoosh.wav",
	"special": "res://assets/audio/special_power.wav",
	"projectile": "res://assets/audio/energy_projectile.wav",
	"explosion": "res://assets/audio/boss_explosion.wav",
	"hit": "res://assets/audio/fighter_hit.wav",
	"defeat": "res://assets/audio/enemy_defeat.wav"
}
var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var next_player := 0

func _ready() -> void:
	add_to_group("sound_manager")
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SOUND_FILES:
		var stream = load(SOUND_FILES[key])
		if stream is AudioStream:
			streams[key] = stream
	for i in range(12):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		player.volume_db = -7.0
		add_child(player)
		players.append(player)

func play_sfx(key: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not streams.has(key) or players.is_empty():
		return
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	player.stop()
	player.stream = streams[key]
	player.volume_db = clampf(-7.0 + volume_db, -24.0, 3.0)
	player.pitch_scale = clampf(pitch, 0.82, 1.18)
	player.play()
