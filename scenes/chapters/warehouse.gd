extends ChapterRoom
## Kapitel 2: Das Lager. Der Karton steht auf dem Boden, die Bahn rollt ueber den Hallenboden.
## Groessere Blasen, mehr Plopps pro Blase, Maschinen in Hallengroesse und ein Container statt Muelleimer.

const ROOM_SIZE := Vector3(24.0, 7.0, 16.0)
const WALL := 0.3

const COLOR_FLOOR := Color(0.42, 0.42, 0.42)
const COLOR_WALL := Color(0.62, 0.64, 0.66)
const COLOR_SHELF := Color(0.2, 0.35, 0.6)
const COLOR_BEAM := Color(0.9, 0.5, 0.1)
const COLOR_CRATE := Color(0.66, 0.5, 0.32)
const COLOR_TAPE := Color(0.95, 0.8, 0.1)

var _floor_mark: Node3D


func _configure() -> void:
	surface_y = 0.0
	strip_z = 0.0
	wrap_width = 1.6
	wrap_base_length = 3.0
	wrap_extra_per_level = 2.0
	bubble_radius = 0.05
	bubble_spacing = 0.115
	bubble_value = 3
	package_size = Vector3(1.6, 0.4, 1.9)
	package_pos = Vector3(8.0, 0.0, 0.0)
	package_start_open = true
	machine_scale = 3.5
	workbench_pos = Vector3(-9.0, 0, 4.5)
	trash_pos = Vector3(9.5, 0, 5.5)
	trash_scale = 2.4
	trash_label = "CONTAINER"


func _build_environment() -> void:
	_build_hall()
	_build_lights()
	_build_shelves()
	_floor_mark = Node3D.new()
	_floor_mark.name = "FloorMark"
	add_child(_floor_mark)
	_on_more_space()
	_sign("LAGER · HALLE 2\nFolie nur innerhalb der gelben Linie auslegen", Vector3(0, 6.1, -ROOM_SIZE.z / 2.0 + WALL / 2.0 + 0.02))
	_sign("NOTAUSGANG\n(gilt nicht für Folie)", Vector3(-ROOM_SIZE.x / 2.0 + WALL / 2.0 + 0.02, 2.6, -3.0), 90.0)


## Die gelbe Bodenmarkierung zeigt, wie viel Platz die Bahn gerade hat.
func _on_more_space() -> void:
	for c in _floor_mark.get_children():
		c.queue_free()
	var right: float = package_pos.x - package_size.x / 2.0
	var left := right - _wrap_length()
	var pad := 0.15
	var hz := wrap_width / 2.0 + pad
	var tape_len := right - left + pad
	var cx := (left + right) / 2.0 - pad / 2.0
	_box(_floor_mark, "TapeN", Vector3(tape_len, 0.004, 0.08), Vector3(cx, 0.002, strip_z - hz), COLOR_TAPE, false)
	_box(_floor_mark, "TapeS", Vector3(tape_len, 0.004, 0.08), Vector3(cx, 0.002, strip_z + hz), COLOR_TAPE, false)
	_box(_floor_mark, "TapeW", Vector3(0.08, 0.004, hz * 2.0), Vector3(left - pad, 0.002, strip_z), COLOR_TAPE, false)


func _build_hall() -> void:
	var w := ROOM_SIZE.x
	var h := ROOM_SIZE.y
	var d := ROOM_SIZE.z
	_box(self, "Floor", Vector3(w, WALL, d), Vector3(0, -WALL / 2, 0), COLOR_FLOOR)
	_box(self, "Ceiling", Vector3(w, WALL, d), Vector3(0, h + WALL / 2, 0), COLOR_WALL)
	_box(self, "WallNorth", Vector3(w, h, WALL), Vector3(0, h / 2, -d / 2), COLOR_WALL)
	_box(self, "WallSouth", Vector3(w, h, WALL), Vector3(0, h / 2, d / 2), COLOR_WALL)
	_box(self, "WallWest", Vector3(WALL, h, d), Vector3(-w / 2, h / 2, 0), COLOR_WALL)
	_box(self, "WallEast", Vector3(WALL, h, d), Vector3(w / 2, h / 2, 0), COLOR_WALL)
	# Rolltor an der Ostwand (geschlossen) und Deckentraeger
	_box(self, "RollDoor", Vector3(0.1, 4.0, 5.0), Vector3(w / 2 - WALL / 2 - 0.05, 2.0, -3.0), Color(0.55, 0.56, 0.5), false)
	for k in 5:
		var x := -w / 2.0 + (k + 0.5) * w / 5.0
		_box(self, "Beam", Vector3(0.3, 0.4, d), Vector3(x, h - 0.2, 0), Color(0.4, 0.4, 0.42), false)


func _build_lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, -30, 0)
	sun.light_energy = 0.45
	sun.light_color = Color(0.95, 0.97, 1.0)
	sun.shadow_enabled = true
	add_child(sun)
	for x in [-8.0, 0.0, 8.0]:
		for z in [-3.5, 3.5]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x, ROOM_SIZE.y - 0.8, z)
			lamp.light_energy = 1.3
			lamp.omni_range = 10.0
			lamp.light_color = Color(1.0, 0.97, 0.9)
			add_child(lamp)
			_box(self, "LampShade", Vector3(1.2, 0.08, 0.3), lamp.position + Vector3(0, 0.15, 0), Color(1, 1, 0.9), false)


## Hochregale an der Nordwand mit Kartons darin.
func _build_shelves() -> void:
	var z := -ROOM_SIZE.z / 2.0 + 1.0
	for k in 4:
		var x := -9.0 + k * 5.0
		var shelf := Node3D.new()
		shelf.position = Vector3(x, 0, z)
		add_child(shelf)
		for px in [-1.9, 1.9]:
			for pz in [-0.55, 0.55]:
				_box(shelf, "Post", Vector3(0.12, 5.0, 0.12), Vector3(px, 2.5, pz), COLOR_SHELF)
		for level in 3:
			var y := 0.4 + level * 1.6
			_box(shelf, "Board", Vector3(4.0, 0.1, 1.3), Vector3(0, y, 0), COLOR_BEAM)
			for c in 3:
				if (k + level + c) % 4 == 0:
					continue
				var s := 0.6 + 0.25 * float((k * 7 + level * 3 + c) % 3)
				_box(shelf, "Crate", Vector3(s, s * 0.8, 0.9), Vector3(-1.2 + c * 1.2, y + 0.05 + s * 0.4, 0), COLOR_CRATE)


func _sign(text: String, pos: Vector3, rot_y := 0.0) -> void:
	var l := _label(text, pos, 0.006, Color(0.95, 0.95, 0.95), rot_y)
	l.outline_size = 10
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
