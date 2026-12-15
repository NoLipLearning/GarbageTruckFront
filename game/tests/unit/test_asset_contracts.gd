extends GutTest
## Every model listed in data/asset_contracts.json must contain its required node names
## once it exists. Missing files are reported as pending, not failures, so art can
## arrive one model at a time. See docs/ASSET_SPEC.md.

const CONTRACTS := "res://data/asset_contracts.json"
const MODEL_ROOT := "res://assets/models/"


func _contracts() -> Dictionary:
	var text := FileAccess.get_file_as_string(CONTRACTS)
	var data: Variant = JSON.parse_string(text)
	assert_true(data is Dictionary, "asset_contracts.json must be a JSON object")
	return data if data is Dictionary else {}


func _collect_names(node: Node, out: Dictionary) -> void:
	out[String(node.name)] = true
	for child in node.get_children():
		_collect_names(child, out)


func test_contract_file_parses() -> void:
	assert_gt(_contracts().size(), 1)


func test_existing_models_have_required_nodes() -> void:
	var checked := 0
	for rel: String in _contracts().keys():
		if rel.begins_with("_"):
			continue
		var path := MODEL_ROOT + rel
		if not ResourceLoader.exists(path):
			continue
		var scene: PackedScene = load(path)
		var inst := scene.instantiate()
		var names := {}
		_collect_names(inst, names)
		for required: String in _contracts()[rel]:
			assert_true(names.has(required), "%s is missing node '%s'" % [rel, required])
		inst.free()
		checked += 1
	if checked == 0:
		pending("No contracted models imported yet.")
	else:
		gut.p("Checked %d model(s)." % checked)
