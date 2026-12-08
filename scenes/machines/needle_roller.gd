extends Node3D
## Nadelwalze: faehrt ueber die Bahn hin und her und laesst alles darunter platzen.

@export var speed := 0.06        ## Meter pro Sekunde
@export var width := 0.47        ## Laenge der Walze quer zur Bahn

var room: Node

var _dir := -1.0
var _roller: MeshInstance3D


func _ready() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.55, 0.57, 0.6)
	metal.metallic = 0.7
	metal.roughness = 0.35
	_roller = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.028
	cyl.bottom_radius = 0.028
	cyl.height = width
	cyl.material = metal
	_roller.mesh = cyl
	_roller.rotation_degrees = Vector3(90, 0, 0)
	_roller.position.y = 0.03
	add_child(_roller)
	# Griffbuegel
	var handle := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(0.02, 0.08, width + 0.04)
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color(0.95, 0.75, 0.15)
	hb.material = yellow
	handle.mesh = hb
	handle.position.y = 0.08
	add_child(handle)


func _process(delta: float) -> void:
	var sheet = room.current_sheet if room else null
	if sheet == null or not is_instance_valid(sheet):
		return
	var k := global_transform.basis.get_scale().x
	var r: Vector2 = sheet.world_x_range()
	var x := global_position.x + _dir * speed * delta
	if x < r.x + 0.02 * k:
		x = r.x + 0.02 * k
		_dir = 1.0
	elif x > r.y - 0.02 * k:
		x = r.y - 0.02 * k
		_dir = -1.0
	global_position.x = x
	sheet.pop_column(x, 0.022 * k)
