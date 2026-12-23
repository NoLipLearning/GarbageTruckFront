class_name GameData
extends RefCounted
## Loads the JSON files that hold every gameplay number (CLAUDE.md rule 1).


static func read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "%s must hold a JSON object" % path)
	return parsed if parsed is Dictionary else {}


static func vec3(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])
