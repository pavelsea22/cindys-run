class_name GameSettings
extends RefCounted
## Player-facing settings changed from the in-game menu, remembered on the device in
## user://settings.cfg (the browser's storage on the web). Music's on/off is in the same
## file under its own key; everything goes through `path`, so tests never touch the real file. Feel tuning stays in game/tuning/*.tres; a setting here only overrides it.

const SECTION := "game"
## Carrot power length the menu offers, in whole seconds.
const CARROT_MIN := 3
const CARROT_MAX := 15

## Swapped by tests so they never touch the real settings.
static var path := "user://settings.cfg"
## Seconds of carrot power; 0 means "use the tuning file's default".
static var carrot_seconds: int = 0
## Story bits (Piggy at the end of Level 1). Off by default while it's being tried out.
static var story := false
## The jump trail behind each player (a tuning aid). Off unless switched on.
static var trails := false
## Each player's Assists.Mode (Normal / Easy / Walk).
static var easy_modes: Array[int] = [Assists.Mode.NORMAL, Assists.Mode.NORMAL]

static var _loaded := false


## Reads the saved settings the first time the game asks (later calls do nothing).
static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	carrot_seconds = clampi(int(cfg.get_value(SECTION, "carrot_seconds", 0)), 0, CARROT_MAX)
	story = bool(cfg.get_value(SECTION, "story", false))
	trails = bool(cfg.get_value(SECTION, "trails", false))
	var modes: Array = cfg.get_value(SECTION, "easy_modes", [0, 0])
	for i in mini(modes.size(), 2):
		easy_modes[i] = clampi(int(modes[i]), 0, Assists.Mode.size() - 1)


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)  # keep the music setting and anything else
	cfg.set_value(SECTION, "carrot_seconds", carrot_seconds)
	cfg.set_value(SECTION, "easy_modes", easy_modes)
	cfg.set_value(SECTION, "story", story)
	cfg.set_value(SECTION, "trails", trails)
	cfg.save(path)


## Music on/off as saved (on if never set).
static func music_enabled() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return true
	return bool(cfg.get_value("audio", "music", true))


static func save_music(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)  # keep the game settings
	cfg.set_value("audio", "music", on)
	cfg.save(path)


## How long carrot power lasts: the menu's choice, or the tuning default.
static func carrot_duration(tuning_default: float) -> float:
	return float(carrot_seconds) if carrot_seconds > 0 else tuning_default


## The menu's − / + : one second at a time within CARROT_MIN..CARROT_MAX, starting from the
## duration in effect.
static func step_carrot(current: float, delta: int) -> int:
	return clampi(roundi(current) + delta, CARROT_MIN, CARROT_MAX)


## Back to defaults (tests). Unless `read_file` is set, nothing is read from disk afterwards,
## so a level made by a test never picks up settings another test saved.
static func reset(p_path: String = "user://settings.cfg", read_file: bool = false) -> void:
	path = p_path
	carrot_seconds = 0
	story = false
	trails = false
	easy_modes = [Assists.Mode.NORMAL, Assists.Mode.NORMAL]
	_loaded = not read_file
