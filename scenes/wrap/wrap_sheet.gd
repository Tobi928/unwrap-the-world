extends Node3D
## Ein Bogen Luftpolsterfolie mit einem Raster aus Blasen.
## Sind alle geplatzt, fuellt er sich nach kurzer Pause neu (Vorgeschmack auf Schritt 3).

const BubbleScript := preload("res://scenes/wrap/bubble.gd")

@export var columns: int = 5
@export var rows: int = 4
@export var spacing: float = 0.11
@export var refill_pause: float = 1.2

var _bubbles: Array[Node3D] = []
var _popped_count := 0


func _ready() -> void:
	_build_base()
	var offset := Vector3((columns - 1) * spacing / 2.0, 0, (rows - 1) * spacing / 2.0)
	for r in rows:
		for c in columns:
			var b := StaticBody3D.new()
			b.set_script(BubbleScript)
			b.position = Vector3(c * spacing, 0.012, r * spacing) - offset
			add_child(b)
			b.popped.connect(_on_bubble_popped)
			_bubbles.append(b)


func _build_base() -> void:
	var base := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(columns * spacing + 0.04, 0.004, rows * spacing + 0.04)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.93, 1.0, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	box.material = m
	base.mesh = box
	add_child(base)


func _on_bubble_popped(_b: Node3D) -> void:
	_popped_count += 1
	if _popped_count >= _bubbles.size():
		_popped_count = 0
		await get_tree().create_timer(refill_pause).timeout
		for i in _bubbles.size():
			_bubbles[i].refill(i * 0.02)
