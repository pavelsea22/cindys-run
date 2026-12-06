extends Node
## Background music. Runs as the "Music" autoload so it keeps playing across level changes.
## On/off is remembered in user:// (N on a keyboard, the Music button on touch screens).
## Browsers start audio only after the first tap or key press; Godot handles that.

const THEME := "res://game/audio/cindys_theme.ogg"
const SETTINGS_PATH := "user://settings.cfg"
const VOLUME_DB := -9.0

var enabled := true
var _player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	var stream := load(THEME) as AudioStreamOggVorbis
	if stream:
		stream.loop = true
	_player.stream = stream
	_player.volume_db = VOLUME_DB
	add_child(_player)
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		enabled = bool(cfg.get_value("audio", "music", true))
	_apply()


func toggle() -> void:
	enabled = not enabled
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)  # keep any other settings
	cfg.set_value("audio", "music", enabled)
	cfg.save(SETTINGS_PATH)
	_apply()


func is_playing() -> bool:
	return _player.playing


func _apply() -> void:
	if enabled and not _player.playing:
		_player.play()
	elif not enabled:
		_player.stop()
