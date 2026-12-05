class_name MovementTuning
extends Resource
## Every number that shapes how a character feels. One .tres file per character.
## Distances are in pixels (one block = 32 px), times in seconds.

@export_group("Run")
@export_range(40.0, 400.0, 5.0) var run_speed: float = 160.0
@export_range(200.0, 5000.0, 50.0) var ground_accel: float = 1600.0
@export_range(200.0, 5000.0, 50.0) var ground_decel: float = 2000.0
@export_range(100.0, 5000.0, 50.0) var air_accel: float = 1000.0
@export_range(0.0, 5000.0, 50.0) var air_decel: float = 500.0

@export_group("Jump")
## Apex height when jump is held all the way up.
@export_range(16.0, 256.0, 2.0) var jump_height: float = 80.0
## Apex height for a quick tap.
@export_range(4.0, 128.0, 2.0) var min_jump_height: float = 24.0
## Seconds from takeoff to the apex of a full jump.
@export_range(0.15, 1.0, 0.01) var time_to_apex: float = 0.40

@export_group("Fall")
## Gravity multiplier while falling. Below 1 = floatier descent.
@export_range(0.3, 3.0, 0.05) var fall_gravity_multiplier: float = 1.0
## Near the top of the arc (|vertical speed| below this), gravity is reduced for a brief hang.
@export_range(0.0, 200.0, 5.0) var apex_threshold: float = 60.0
@export_range(0.1, 1.0, 0.05) var apex_gravity_multiplier: float = 0.5
@export_range(100.0, 1200.0, 10.0) var max_fall_speed: float = 420.0

@export_group("Forgiveness")
## Seconds after walking off a ledge during which a jump still works.
@export_range(0.0, 0.3, 0.01) var coyote_time: float = 0.10
## Seconds a jump press is remembered before landing.
@export_range(0.0, 0.3, 0.01) var jump_buffer_time: float = 0.12


## Gravity that makes a full jump peak at jump_height after time_to_apex.
func gravity() -> float:
	return 2.0 * jump_height / (time_to_apex * time_to_apex)


func jump_velocity() -> float:
	return 2.0 * jump_height / time_to_apex


## Upward speed that leaves exactly min_jump_height of rise.
func min_jump_velocity() -> float:
	return sqrt(2.0 * gravity() * min_jump_height)


## Saves with every tunable value written out, including ones equal to the script defaults.
## Godot's ResourceSaver omits defaults, which would tie a character's feel to code defaults
## that anyone could change without touching the .tres file.
func save_explicit(path: String = resource_path) -> Error:
	var err := ResourceSaver.save(self, path)
	if err != OK:
		return err
	var text := FileAccess.get_file_as_string(path)
	var header_end := text.find("[resource]")
	if header_end < 0:
		return ERR_PARSE_ERROR
	var lines := PackedStringArray([text.substr(0, header_end) + "[resource]"])
	for line in text.substr(header_end).split("\n"):
		if line.begins_with("script = "):
			lines.append(line)
	for prop in get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.type == TYPE_FLOAT:
			lines.append("%s = %s" % [prop.name, var_to_str(get(prop.name))])
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines) + "\n")
	return OK
