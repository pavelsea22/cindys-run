class_name TuningIO
extends RefCounted


## Saves a tuning resource with every exported float written out, including ones equal to the
## script defaults. Godot's ResourceSaver omits defaults, which would tie the feel to code
## defaults that anyone could change without touching the .tres file.
static func save_explicit(res: Resource, path: String) -> Error:
	var err := ResourceSaver.save(res, path)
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
	for prop in res.get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.type == TYPE_FLOAT:
			lines.append("%s = %s" % [prop.name, var_to_str(res.get(prop.name))])
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines) + "\n")
	return OK
