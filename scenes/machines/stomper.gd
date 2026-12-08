extends Node3D
## Stampfer: steht hinten am Tisch und stampft regelmaessig auf die Folie.

@export var interval := 3.0
@export var radius := 0.065

var room: Node   ## der Raum, liefert current_sheet

const DESK_TO_HEAD_UP := 0.25
const DESK_TO_HEAD_DOWN := 0.025

var _head: Node3D
var _timer := 0.0


func _ready() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.35, 0.38, 0.42)
	metal.metallic = 0.6
	metal.roughness = 0.4
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.75, 0.2, 0.15)

	# Saeule hinten am Tisch, Arm nach vorne ueber die Bahn.
	_add_box(Vector3(0.04, 0.4, 0.04), Vector3(0, 0.2, -0.33), metal)
	_add_box(Vector3(0.04, 0.04, 0.37), Vector3(0, 0.38, -0.165), metal)

	_head = Node3D.new()
	_head.position.y = DESK_TO_HEAD_UP
	add_child(_head)
	var rod := MeshInstance3D.new()
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.012
	rod_mesh.bottom_radius = 0.012
	rod_mesh.height = 0.2
	rod_mesh.material = metal
	rod.mesh = rod_mesh
	rod.position.y = 0.1
	_head.add_child(rod)
	var foot := MeshInstance3D.new()
	var foot_mesh := CylinderMesh.new()
	foot_mesh.top_radius = radius
	foot_mesh.bottom_radius = radius
	foot_mesh.height = 0.03
	foot_mesh.material = red
	foot.mesh = foot_mesh
	_head.add_child(foot)
	_timer = randf() * interval


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	mi.mesh = b
	mi.position = pos
	add_child(mi)


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= interval:
		_timer = 0.0
		_stamp()


func _stamp() -> void:
	var tw := create_tween()
	tw.tween_property(_head, "position:y", DESK_TO_HEAD_DOWN, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_hit)
	tw.tween_interval(0.15)
	tw.tween_property(_head, "position:y", DESK_TO_HEAD_UP, 0.5).set_trans(Tween.TRANS_SINE)


func _hit() -> void:
	var sheet = room.current_sheet if room else null
	if sheet != null and is_instance_valid(sheet):
		sheet.pop_in_radius(_head.global_position, radius * global_transform.basis.get_scale().x)
