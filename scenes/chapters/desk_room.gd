extends Node3D
## Kapitel 1: Das Buero der Retourenabteilung.
##
## Im Karton steckt eine endlose Rolle Folie. Ueber den Kartonrand haengen ein paar Reihen.
## Ein Klick zieht die Bahn ueber den Tisch. Erst wenn alles geplatzt ist, wird abgerissen,
## das Stueck kommt in den Muelleimer, und der naechste Klick zieht neue Folie nach.
## Der Raum besteht vorerst aus einfachen Kloetzen.

const WrapSheetScript := preload("res://scenes/wrap/wrap_sheet.gd")
const PackageScript := preload("res://scenes/chapters/package.gd")
const WorkbenchScript := preload("res://scenes/chapters/workbench.gd")
const TrashCanScript := preload("res://scenes/chapters/trash_can.gd")
const ShopScript := preload("res://scenes/ui/shop.gd")
const NotesPanelScript := preload("res://scenes/ui/notes_panel.gd")
const NotePopupScript := preload("res://scenes/ui/note_popup.gd")
const NoteFolderScript := preload("res://scenes/chapters/note_folder.gd")
const StomperScript := preload("res://scenes/machines/stomper.gd")
const RollerScript := preload("res://scenes/machines/needle_roller.gd")

const ROOM_SIZE := Vector3(8.0, 3.0, 8.0)
const WALL := 0.2

const DESK_TOP_Y := 0.75
const DESK_Z := -2.0
const DESK_DEPTH := 0.8
const DESK_RIGHT_X := 0.8        ## rechte Tischkante bleibt fest, der Tisch waechst nach links
const DESK_BASE_WIDTH := 1.6
const DESK_EXTRA_PER_SLOT := 0.7

const WRAP_WIDTH := 0.45          ## Breite der Bahn (in Tischtiefe)
const WRAP_BASE_LENGTH := 0.6     ## so viel Folie kommt pro Klick auf den Grundtisch
const WRAP_EXTRA_PER_LEVEL := 0.68
const DRAPE_LENGTH := 0.12        ## etwa 3 Reihen haengen ueber den Kartonrand

const COLOR_FLOOR := Color(0.36, 0.33, 0.30)
const COLOR_WALL := Color(0.78, 0.76, 0.70)
const COLOR_DESK := Color(0.55, 0.40, 0.26)

var package: StaticBody3D
var current_sheet: Node3D = null   ## die Bahn, die gerade auf dem Tisch liegt
var _desk: Node3D
var _drape: Node3D
var _stompers: Array[Node3D] = []
var _roller: Node3D
var _auto_timer := 0.0


func _ready() -> void:
	_build_room()
	_build_window_light()

	_desk = Node3D.new()
	_desk.name = "Desk"
	add_child(_desk)
	_rebuild_desk()

	package = StaticBody3D.new()
	package.set_script(PackageScript)
	package.name = "Package"
	package.position = Vector3(0.5, DESK_TOP_Y, DESK_Z)
	add_child(package)
	package.opened.connect(_on_package_opened)
	package.pull_requested.connect(_pull_wrap)

	_postit(Vector3(0.0, DESK_TOP_Y + 0.35, -2.39), "AUSPACKEN.\nHEUTE NOCH.\n- Der Chef")

	var bench := StaticBody3D.new()
	bench.set_script(WorkbenchScript)
	bench.name = "Workbench"
	bench.position = Vector3(-3.5, 0, 0.3)
	add_child(bench)

	var trash := StaticBody3D.new()
	trash.set_script(TrashCanScript)
	trash.name = "TrashCan"
	trash.position = Vector3(3.3, 0, 2.6)
	add_child(trash)

	var folder := StaticBody3D.new()
	folder.set_script(NoteFolderScript)
	folder.name = "NoteFolder"
	folder.position = bench.position + Vector3(0.05, 0.9, 0.35)
	folder.rotation_degrees.y = 90
	add_child(folder)

	for script in [ShopScript, NotesPanelScript, NotePopupScript]:
		var layer := CanvasLayer.new()
		layer.set_script(script)
		add_child(layer)

	GameState.upgrade_bought.connect(_on_upgrade_bought)


# --- Tisch und Folienstuecke ------------------------------------------------------

func _desk_width() -> float:
	return DESK_BASE_WIDTH + DESK_EXTRA_PER_SLOT * (GameState.table_slots() - 1)


func _rebuild_desk() -> void:
	for c in _desk.get_children():
		c.queue_free()
	var w := _desk_width()
	var center_x := DESK_RIGHT_X - w / 2.0
	_box(_desk, "DeskTop", Vector3(w, 0.05, DESK_DEPTH), Vector3(center_x, DESK_TOP_Y - 0.025, DESK_Z), COLOR_DESK)
	var leg_h := DESK_TOP_Y - 0.05
	for x in [DESK_RIGHT_X - w + 0.05, DESK_RIGHT_X - 0.05]:
		for z in [DESK_Z - 0.35, DESK_Z + 0.35]:
			_box(_desk, "DeskLeg", Vector3(0.05, leg_h, 0.05), Vector3(x, leg_h / 2.0, z), COLOR_DESK)


func _wrap_length() -> float:
	return WRAP_BASE_LENGTH + WRAP_EXTRA_PER_LEVEL * level_table()


func level_table() -> int:
	return GameState.table_slots() - 1


## Nach dem Oeffnen: ein paar Reihen haengen ueber den Kartonrand (noch nicht platzbar).
func _on_package_opened() -> void:
	_drape = StaticBody3D.new()
	_drape.set_script(WrapSheetScript)
	_drape.name = "Drape"
	_drape.poppable = false
	_drape.size = Vector2(DRAPE_LENGTH, WRAP_WIDTH)
	_drape.collision_layer = 0
	_drape.rotation_degrees = Vector3(0, 0, 90)   # senkrecht, Blasen zeigen nach aussen
	var rim: Vector3 = package.rim_position()
	_drape.position = rim + Vector3(-0.004, -DRAPE_LENGTH / 2.0, 0)
	add_child(_drape)
	_drape.slide_out(_drape.position, 0.5)


## Klick auf den Karton: die Bahn gleitet ueber den Tisch.
func _pull_wrap() -> void:
	if current_sheet != null:
		return
	var length := _wrap_length()
	var sheet := StaticBody3D.new()
	sheet.set_script(WrapSheetScript)
	sheet.name = "Wrap"
	sheet.size = Vector2(length, WRAP_WIDTH)
	add_child(sheet)
	var foot: Vector3 = package.foot_position()
	sheet.slide_out(Vector3(foot.x - length / 2.0 - 0.004, DESK_TOP_Y, DESK_Z), 0.6 + length * 0.5)
	sheet.picked_up.connect(_on_wrap_torn)
	current_sheet = sheet
	package.table_full = true


func _on_wrap_torn(_sheet: Node3D) -> void:
	current_sheet = null
	package.table_full = false


func _on_upgrade_bought(id: String, _level: int) -> void:
	match id:
		"bigger_table":
			_rebuild_desk()
			_place_machines()
		"stomper", "needle_roller":
			_place_machines()


# --- Entwickler-Werkzeuge (nur beim Starten aus dem Godot-Editor) ---------------

func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		if current_sheet != null and is_instance_valid(current_sheet):
			current_sheet.pop_all_debug()


# --- Maschinen ------------------------------------------------------------------

## Linkes und rechtes Ende der Bahn auf dem Tisch (Weltkoordinaten x).
func _strip_range() -> Vector2:
	var right: float = package.foot_position().x - 0.004
	return Vector2(right - _wrap_length(), right)


func _place_machines() -> void:
	var r := _strip_range()
	var count := GameState.level("stomper")
	while _stompers.size() < count:
		var st := Node3D.new()
		st.set_script(StomperScript)
		st.room = self
		add_child(st)
		_stompers.append(st)
	for k in _stompers.size():
		var x := r.x + (k + 0.5) * (r.y - r.x) / _stompers.size()
		_stompers[k].position = Vector3(x, DESK_TOP_Y, DESK_Z)

	var roller_level := GameState.level("needle_roller")
	if roller_level > 0:
		if _roller == null:
			_roller = Node3D.new()
			_roller.set_script(RollerScript)
			_roller.room = self
			add_child(_roller)
			_roller.position = Vector3(r.y - 0.05, DESK_TOP_Y, DESK_Z)
		_roller.speed = [0.0, 0.06, 0.1, 0.16][roller_level]


## Kurbelmotor und Abreissautomat halten den Kreislauf ohne Spieler am Laufen.
func _process(delta: float) -> void:
	if not package.is_open:
		return
	var busy := false
	if current_sheet == null:
		busy = GameState.level("crank_motor") > 0
	elif GameState.level("auto_tear") > 0 and current_sheet.is_done():
		busy = true
	if not busy:
		_auto_timer = 0.0
		return
	_auto_timer += delta
	if _auto_timer < 0.8:
		return
	_auto_timer = 0.0
	if current_sheet == null:
		_pull_wrap()
	else:
		current_sheet.auto_tear()


# --- Raum --------------------------------------------------------------------

## Schraeges Licht wie durch ein Fenster: sorgt fuer Glanzpunkte auf den Blasen.
func _build_window_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "WindowLight"
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.7
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	add_child(sun)


func _build_room() -> void:
	var w := ROOM_SIZE.x
	var h := ROOM_SIZE.y
	var d := ROOM_SIZE.z
	_box(self, "Floor", Vector3(w, WALL, d), Vector3(0, -WALL / 2, 0), COLOR_FLOOR)
	_box(self, "Ceiling", Vector3(w, WALL, d), Vector3(0, h + WALL / 2, 0), COLOR_WALL)
	_box(self, "WallNorth", Vector3(w, h, WALL), Vector3(0, h / 2, -d / 2), COLOR_WALL)
	_box(self, "WallSouth", Vector3(w, h, WALL), Vector3(0, h / 2, d / 2), COLOR_WALL)
	_box(self, "WallWest", Vector3(WALL, h, d), Vector3(-w / 2, h / 2, 0), COLOR_WALL)
	_box(self, "WallEast", Vector3(WALL, h, d), Vector3(w / 2, h / 2, 0), COLOR_WALL)


func _postit(pos: Vector3, text: String) -> void:
	_box(self, "PostIt", Vector3(0.25, 0.25, 0.01), pos, Color(1.0, 0.92, 0.35), false)
	var label := Label3D.new()
	label.text = text
	label.position = pos + Vector3(0, 0, 0.01)
	label.pixel_size = 0.0008
	label.font_size = 48
	label.modulate = Color(0.1, 0.1, 0.1)
	add_child(label)


func _box(parent: Node, node_name: String, size: Vector3, pos: Vector3, color: Color, collide: bool = true) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.name = node_name
	box.size = size
	box.position = pos
	box.use_collision = collide
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	parent.add_child(box, true)
	return box
