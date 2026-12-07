extends Node
## Background music. Runs as the "Music" autoload so it keeps playing across level changes.
## On/off is remembered through GameSettings (N on a keyboard, the Music button on touch screens).
## Browsers start audio only after the first tap or key press; Godot handles that.

const THEME := "res://game/audio/cindys_theme.ogg"
## Played once when a player falls; the theme pauses meanwhile and picks up where it left off.
const FUNERAL_MARCH := "res://game/audio/funeral_march.ogg"
const VOLUME_DB := -9.0

var enabled := true
var _player: AudioStreamPlayer
var _march: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	var stream := load(THEME) as AudioStreamOggVorbis
	if stream:
		stream.loop = true
	_player.stream = stream
	_player.volume_db = VOLUME_DB
	add_child(_player)
	_march = AudioStreamPlayer.new()
	_march.stream = load(FUNERAL_MARCH) as AudioStream
	_march.volume_db = VOLUME_DB
	_march.finished.connect(_on_march_finished)
	add_child(_march)
	enabled = GameSettings.music_enabled()
	_apply()


func toggle() -> void:
	enabled = not enabled
	GameSettings.save_music(enabled)
	_apply()


func is_playing() -> bool:
	return _player.playing and not _player.stream_paused


## Plays the funeral march once, pausing the theme. Does nothing with music off, or if the
## march is already playing (two falls in a row don't restart it).
func play_funeral_march() -> void:
	if not enabled or _march.playing:
		return
	_player.stream_paused = true
	_march.play()


func is_march_playing() -> bool:
	return _march.playing


func _on_march_finished() -> void:
	_player.stream_paused = false


func _apply() -> void:
	if enabled and not _player.playing:
		_player.stream_paused = false
		_player.play()
	elif not enabled:
		_march.stop()
		_player.stream_paused = false
		_player.stop()
