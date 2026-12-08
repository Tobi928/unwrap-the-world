class_name ChapterRoom
extends Node3D
## Gemeinsame Logik aller Kapitel: Karton mit endloser Folienbahn, Abreissen, Muell,
## Werkbank, Sammelmappe, Maschinen und Entwickler-Tasten.
## Jedes Kapitel setzt in _configure() seine Masse und baut in _build_environment() seinen Raum.

const WrapSheetScript := preload("res://scenes/wrap/wrap_sheet.gd")
const PackageScript := preload("res://scenes/chapters/package.gd")
const WorkbenchScript := preload("res://scenes/chapters/workbench.gd")
const TrashCanScript := preload("res://scenes/chapters/trash_can.gd")
const NoteFolderScript := preload("res://scenes/chapters/note_folder.gd")
const ShopScript := preload("res://scenes/ui/shop.gd")
const NotesPanelScript := preload("res://scenes/ui/notes_panel.gd")
const NotePopupScript := preload("res://scenes/ui/note_popup.gd")
const PauseMenuScript := preload("res://scenes/ui/pause_menu.gd")
const StomperScript := preload("res://scenes/machines/stomper.gd")
const RollerScript := preload("res://scenes/machines/needle_roller.gd")

# --- Einstellungen, die jedes Kapitel in _configure() setzt ---
var surface_y := 0.75            ## Hoehe, auf der die Bahn liegt
var strip_z := -2.0              ## Mitte der Bahn (z)
var wrap_width := 0.45
var wrap_base_length := 0.6      ## so viel Folie kommt pro Klick ohne Upgrade
var wrap_extra_per_level := 0.68 ## zusaetzliche Laenge pro Stufe "Mehr Platz"
var bubble_radius := 0.018
var bubble_spacing := 0.042
var bubble_value := 1
var package_pos := Vector3(0.5, 0.75, -2.0)
var package_size := Vector3(0.45, 0.13, 0.55)
var package_start_open := false
var machine_scale := 1.0
var workbench_pos := Vector3(-3.5, 0, 0.3)
var trash_pos := Vector3(3.3, 0, 2.6)
var trash_scale := 1.0
var trash_label := "MÜLL"

var package: StaticBody3D
var current_sheet: Node3D = null   ## die Bahn, die gerade ausliegt
var _drape: Node3D
var _stompers: Array[Node3D] = []
var _roller: Node3D
var _auto_timer := 0.0


func _ready() -> void:
	_configure()
	_build_environment()
	_build_common()
	_place_machines()


## Wird von den Kapiteln ueberschrieben.
func _configure() -> void:
	pass


func _build_environment() -> void:
	pass


## Wenn "Mehr Platz" gekauft wurde (z. B. Tisch neu bauen).
func _on_more_space() -> void:
	pass


func _build_common() -> void:
	package = StaticBody3D.new()
	package.set_script(PackageScript)
	package.name = "Package"
	package.size = package_size
	package.start_open = package_start_open or GameState.box_opened
	package.position = package_pos
	add_child(package)
	package.opened.connect(_on_package_opened)
	package.pull_requested.connect(_pull_wrap)

	var bench := StaticBody3D.new()
	bench.set_script(WorkbenchScript)
	bench.name = "Workbench"
	bench.position = workbench_pos
	add_child(bench)

	var folder := StaticBody3D.new()
	folder.set_script(NoteFolderScript)
	folder.name = "NoteFolder"
	folder.position = workbench_pos + Vector3(0.05, 0.9, 0.35)
	folder.rotation_degrees.y = 90
	add_child(folder)

	var trash := StaticBody3D.new()
	trash.set_script(TrashCanScript)
	trash.name = "TrashCan"
	trash.position = trash_pos
	trash.scale = Vector3.ONE * trash_scale
	trash.label_text = trash_label
	add_child(trash)

	for script in [ShopScript, NotesPanelScript, NotePopupScript, PauseMenuScript]:
		var layer := CanvasLayer.new()
		layer.set_script(script)
		add_child(layer)

	GameState.upgrade_bought.connect(_on_upgrade_bought)


# --- Folienbahn -----------------------------------------------------------------

func _wrap_length() -> float:
	return wrap_base_length + wrap_extra_per_level * GameState.level("bigger_table")


func _new_sheet(node_name: String, sheet_size: Vector2) -> StaticBody3D:
	var sheet := StaticBody3D.new()
	sheet.set_script(WrapSheetScript)
	sheet.name = node_name
	sheet.size = sheet_size
	sheet.bubble_radius = bubble_radius
	sheet.spacing = bubble_spacing
	sheet.value = bubble_value
	return sheet


## Nach dem Oeffnen: ein paar Reihen haengen ueber den Kartonrand (noch nicht platzbar).
func _on_package_opened() -> void:
	var drape_length := package_size.y
	_drape = _new_sheet("Drape", Vector2(drape_length, wrap_width))
	_drape.poppable = false
	_drape.collision_layer = 0
	_drape.rotation_degrees = Vector3(0, 0, 90)   # senkrecht, Blasen zeigen nach aussen
	var rim: Vector3 = package.rim_position()
	_drape.position = rim + Vector3(-0.004 * machine_scale, -drape_length / 2.0, 0)
	add_child(_drape)
	_drape.slide_out(_drape.position, 0.5)


## Klick auf den Karton: die Bahn gleitet heraus.
func _pull_wrap() -> void:
	if current_sheet != null:
		return
	var length := _wrap_length()
	var sheet := _new_sheet("Wrap", Vector2(length, wrap_width))
	add_child(sheet)
	var foot: Vector3 = package.foot_position()
	sheet.slide_out(Vector3(foot.x - length / 2.0 - 0.004, surface_y, strip_z), 0.6 + length * 0.5 / machine_scale)
	sheet.picked_up.connect(_on_wrap_torn)
	current_sheet = sheet
	package.table_full = true


func _on_wrap_torn(_sheet: Node3D) -> void:
	current_sheet = null
	package.table_full = false


func _on_upgrade_bought(id: String, _level: int) -> void:
	match id:
		"bigger_table":
			_on_more_space()
			_place_machines()
		"stomper", "needle_roller":
			_place_machines()


# --- Maschinen ------------------------------------------------------------------

## Linkes und rechtes Ende der Bahn (Weltkoordinaten x).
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
		st.scale = Vector3.ONE * machine_scale
		add_child(st)
		_stompers.append(st)
	for k in _stompers.size():
		var x := r.x + (k + 0.5) * (r.y - r.x) / _stompers.size()
		_stompers[k].position = Vector3(x, surface_y, strip_z)

	var roller_level := GameState.level("needle_roller")
	if roller_level > 0:
		if _roller == null:
			_roller = Node3D.new()
			_roller.set_script(RollerScript)
			_roller.room = self
			_roller.scale = Vector3.ONE * machine_scale
			add_child(_roller)
			_roller.position = Vector3(r.y - 0.05 * machine_scale, surface_y, strip_z)
		_roller.speed = [0.0, 0.06, 0.1, 0.16][roller_level] * machine_scale


## Kurbelmotor und Abreissautomat halten den Kreislauf ohne Spieler am Laufen.
func _process(delta: float) -> void:
	if not package.is_open or GameState.carrying_box:
		return
	var busy := false
	if current_sheet == null:
		busy = GameState.level("crank_motor") > 0 and not GameState.door_unlocked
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


# --- Entwickler-Tasten (nur beim Starten aus dem Godot-Editor) ---------------------

func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_T:
			if current_sheet != null and is_instance_valid(current_sheet):
				current_sheet.pop_all_debug()
		KEY_G:
			# Kapitelziel sofort erreichen: die naechste Bahn bringt den besonderen Zettel.
			GameState.chapter_earned = int(GameState.chapter_goal.get(GameState.chapter, 0))
			GameState.special_note_pending = true


# --- Bau-Helfer --------------------------------------------------------------------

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


func _label(text: String, pos: Vector3, size_px: float, color := Color(0.1, 0.1, 0.1), rot_y := 0.0) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.rotation_degrees.y = rot_y
	label.pixel_size = size_px
	label.font_size = 48
	label.modulate = color
	add_child(label)
	return label
