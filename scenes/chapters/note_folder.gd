extends StaticBody3D
## Die Sammelmappe auf der Werkbank.

const SIZE := Vector3(0.32, 0.04, 0.24)


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = SIZE
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.35, 0.7)
	box.material = m
	mi.mesh = box
	mi.position.y = SIZE.y / 2.0
	add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = SIZE + Vector3(0.04, 0.06, 0.04)
	col.shape = shape
	col.position.y = SIZE.y / 2.0
	add_child(col)
	var label := Label3D.new()
	label.text = "ZETTEL"
	label.rotation_degrees = Vector3(-90, 90, 0)
	label.position = Vector3(0, SIZE.y + 0.002, 0)
	label.pixel_size = 0.0008
	label.font_size = 64
	add_child(label)


func get_prompt() -> String:
	var ch := GameState.chapter
	return "E oder Klick: Sammelmappe (%d/%d)" % [GameState.notes_found.get(ch, 0), GameState.notes_in_chapter(ch)]


func interact() -> void:
	GameState.toggle_panel("notes")


func on_click() -> void:
	interact()
