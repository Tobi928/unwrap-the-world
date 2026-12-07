extends StaticBody3D
## Ein Bogen Luftpolsterfolie.
##
## Alle Blasen eines Bogens werden in einem Rutsch gezeichnet (MultiMesh),
## und es gibt nur eine Kollisionsflaeche. Welche Blase getroffen wurde,
## rechnen wir aus der Trefferposition aus. So bleiben auch Tausende Blasen fluessig.

@export var size := Vector2(0.6, 0.45)        ## Breite und Tiefe in Metern
@export var bubble_radius := 0.018
@export var spacing := 0.042                  ## Abstand der Blasen in einer Reihe
@export var value := 1                        ## Grundwert in Plopps pro Blase
@export var refill_enabled := false           ## Nachfuell-Welle (fuer spaetere Kapitel)
@export var refill_threshold := 0.7
@export var refill_pause := 1.0

signal picked_up(sheet: Node3D)
@export var wave_speed := 1.2                 ## Meter pro Sekunde, mit der die Nachfuell-Welle laeuft

const COLOR_FULL := Color(0.80, 0.90, 1.0, 0.16)
const COLOR_HOVER := Color(1.0, 1.0, 1.0, 0.55)
const COLOR_FLAT := Color(0.97, 0.98, 1.0, 0.70)

const SCALE_FULL := Vector3(1.0, 0.75, 1.0)
const SCALE_FLAT := Vector3(1.08, 0.10, 1.08)

enum Anim { POP, REFILL }

var _centers: PackedVector3Array = []
var _popped: PackedByteArray = []
var _popped_count := 0
var _hovered := -1
var _rows := 0
var _cols := 0
var _row_spacing := 0.0
var _origin := Vector3.ZERO
var _anims := {}           ## Index -> {kind, t, delay}
var _refilling := false

var _mm := MultiMesh.new()


func _ready() -> void:
	_build_layout()
	_build_film()
	_build_bubbles()
	_build_collision()


# --- Aufbau -----------------------------------------------------------------

func _build_layout() -> void:
	_row_spacing = spacing * 0.866  # versetzte Reihen wie bei echter Folie
	_cols = int(floor((size.x - spacing * 0.5) / spacing))
	_rows = int(floor(size.y / _row_spacing))
	var used := Vector2((_cols - 0.5) * spacing, (_rows - 1) * _row_spacing)
	_origin = Vector3(-used.x / 2.0, 0.003, -used.y / 2.0)
	for r in _rows:
		for c in _cols:
			var x := c * spacing + (spacing * 0.5 if r % 2 == 1 else 0.0)
			_centers.append(_origin + Vector3(x, 0, r * _row_spacing))
	_popped.resize(_centers.size())
	_popped.fill(0)


func _build_film() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = 4.0
	tex.noise = noise

	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.90, 0.95, 1.0, 0.12)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.45
	m.metallic_specular = 0.3
	m.normal_enabled = true
	m.normal_texture = tex
	m.normal_scale = 0.12
	m.uv1_scale = Vector3(size.x * 3.0, size.y * 3.0, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED

	var box := BoxMesh.new()
	box.size = Vector3(size.x, 0.002, size.y)
	box.material = m
	var film := MeshInstance3D.new()
	film.name = "Film"
	film.mesh = box
	film.position.y = 0.001
	add_child(film)


func _build_bubbles() -> void:
	var dome := SphereMesh.new()
	dome.radius = bubble_radius
	dome.height = bubble_radius
	dome.is_hemisphere = true
	dome.radial_segments = 14
	dome.rings = 5

	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.25
	m.metallic_specular = 0.45
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.3
	dome.material = m

	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = dome
	_mm.instance_count = _centers.size()
	for i in _centers.size():
		_set_instance(i, SCALE_FULL, COLOR_FULL)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Bubbles"
	mmi.multimesh = _mm
	add_child(mmi)


func _build_collision() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, bubble_radius * 0.8, size.y)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = bubble_radius * 0.4
	add_child(col)


func _set_instance(i: int, s: Vector3, color: Color) -> void:
	_mm.set_instance_transform(i, Transform3D(Basis.from_scale(s), _centers[i]))
	_mm.set_instance_color(i, color)


# --- Treffer ------------------------------------------------------------------

## Welche Blase liegt an dieser Stelle (Weltkoordinaten)? -1 = keine.
## Mit Blickrichtung wird der Punkt auf die Hoehe der Blasen verschoben,
## damit auch schraeg von oben die richtige Blase getroffen wird.
func bubble_at(world_point: Vector3, dir := Vector3.ZERO) -> int:
	var p := to_local(world_point)
	if dir != Vector3.ZERO:
		var d := global_basis.inverse() * dir
		if absf(d.y) > 0.001:
			var target_y := _origin.y + bubble_radius * 0.4
			p += d * ((target_y - p.y) / d.y)
	var r0 := int(round((p.z - _origin.z) / _row_spacing))
	var best := -1
	var best_d := bubble_radius * 1.25
	for r in range(r0 - 1, r0 + 2):
		if r < 0 or r >= _rows:
			continue
		var shift := spacing * 0.5 if r % 2 == 1 else 0.0
		var c0 := int(round((p.x - _origin.x - shift) / spacing))
		for c in range(c0 - 1, c0 + 2):
			if c < 0 or c >= _cols:
				continue
			var i := r * _cols + c
			var d := Vector2(p.x - _centers[i].x, p.z - _centers[i].z).length()
			if d < best_d:
				best_d = d
				best = i
	return best


func hover_at(world_point: Vector3, dir := Vector3.ZERO) -> void:
	var i := bubble_at(world_point, dir)
	if i != -1 and _popped[i] == 1:
		i = -1
	if i == _hovered:
		return
	clear_hover()
	_hovered = i
	if i != -1 and not _anims.has(i):
		_mm.set_instance_color(i, COLOR_HOVER)


func clear_hover() -> void:
	if _hovered != -1 and _popped[_hovered] == 0 and not _anims.has(_hovered):
		_mm.set_instance_color(_hovered, COLOR_FULL)
	_hovered = -1


func pop_at(world_point: Vector3, dir := Vector3.ZERO) -> bool:
	var i := bubble_at(world_point, dir)
	if i == -1 or _popped[i] == 1:
		return false
	_pop(i)
	return true


func _pop(i: int, chain := true) -> void:
	if _popped[i] == 1:
		return
	_popped[i] = 1
	_popped_count += 1
	if i == _hovered:
		_hovered = -1
	_anims[i] = {"kind": Anim.POP, "t": 0.0, "delay": 0.0}
	GameState.earn(value)
	PopFX.play(self, to_global(_centers[i]))
	if chain:
		_drag_neighbors(i)
	if refill_enabled and not _refilling and _popped_count >= int(_centers.size() * refill_threshold):
		_start_refill_wave()


## Upgrade "Mitreissen": Nachbarn platzen mit etwas Glueck gleich mit.
func _drag_neighbors(i: int) -> void:
	var chance := GameState.neighbor_chance()
	if chance <= 0.0:
		return
	for j in _neighbors(i):
		if _popped[j] == 0 and randf() < chance:
			get_tree().create_timer(randf_range(0.03, 0.08)).timeout.connect(_pop.bind(j, false))


func _neighbors(i: int) -> Array[int]:
	var r := i / _cols
	var c := i % _cols
	var result: Array[int] = []
	var cand := [Vector2i(r, c - 1), Vector2i(r, c + 1)]
	var shift := 0 if r % 2 == 1 else -1   # versetzte Reihen
	for dr in [-1, 1]:
		cand.append(Vector2i(r + dr, c + shift))
		cand.append(Vector2i(r + dr, c + shift + 1))
	for v in cand:
		if v.x >= 0 and v.x < _rows and v.y >= 0 and v.y < _cols:
			result.append(v.x * _cols + v.y)
	return result


# --- Nachschub in Wellen --------------------------------------------------------

func _start_refill_wave() -> void:
	_refilling = true
	await get_tree().create_timer(refill_pause).timeout
	for i in _centers.size():
		if _popped[i] == 1:
			var delay := (_centers[i].x - _origin.x) / wave_speed
			_anims[i] = {"kind": Anim.REFILL, "t": 0.0, "delay": delay}
	_refilling = false


# --- Animationen ----------------------------------------------------------------

func _process(delta: float) -> void:
	if _anims.is_empty():
		return
	var done: Array = []
	for i in _anims:
		var a: Dictionary = _anims[i]
		if a.delay > 0.0:
			a.delay -= delta
			continue
		a.t += delta
		if a.kind == Anim.POP:
			# Erst kurz breit quetschen, dann flach zusammenfallen.
			if a.t < 0.04:
				_set_instance(i, SCALE_FULL.lerp(Vector3(1.25, 0.45, 1.25), a.t / 0.04), COLOR_FULL)
			elif a.t < 0.12:
				_set_instance(i, Vector3(1.25, 0.45, 1.25).lerp(SCALE_FLAT, (a.t - 0.04) / 0.08), COLOR_FLAT)
			else:
				_set_instance(i, SCALE_FLAT, COLOR_FLAT)
				done.append(i)
		else:
			# Wieder aufblasen, mit kleinem Ueberschwingen.
			if _popped[i] == 1:
				_popped[i] = 0
				_popped_count -= 1
			if a.t < 0.12:
				_set_instance(i, SCALE_FLAT.lerp(Vector3(1.1, 0.85, 1.1), a.t / 0.12), COLOR_FULL)
			elif a.t < 0.18:
				_set_instance(i, Vector3(1.1, 0.85, 1.1).lerp(SCALE_FULL, (a.t - 0.12) / 0.06), COLOR_FULL)
			else:
				_set_instance(i, SCALE_FULL, COLOR_FULL)
				done.append(i)
	for i in done:
		_anims.erase(i)


# --- Auftauchen aus dem Karton --------------------------------------------------

## Der Bogen kommt aus from_world (z. B. der Kartonoeffnung) und entfaltet sich an seinem Platz.
func emerge_from(from_world: Vector3, duration := 0.7) -> void:
	var target := position
	var start_scale := Vector3(0.05, 0.05, 0.05)
	global_position = from_world
	scale = start_scale
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position", target, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Aufrollen und mitnehmen -----------------------------------------------------

var _taken := false


func get_prompt() -> String:
	if _taken:
		return ""
	if not GameState.can_carry():
		return "Hände voll: erst zum Mülleimer bringen"
	var left := _centers.size() - _popped_count
	if left > 0:
		return "E: Folie aufrollen (noch %d Blasen)" % left
	return "E: Folie aufrollen"


func interact() -> void:
	if _taken or not GameState.can_carry():
		return
	_taken = true
	GameState.pick_up()
	clear_hover()
	collision_layer = 0
	picked_up.emit(self)
	# Zusammenrollen: schmal werden und verschwinden.
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(0.05, 1.0, 1.0), 0.25).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(queue_free)


# --- Fuer Tests und spaetere Upgrades ---------------------------------------------

func bubble_count() -> int:
	return _centers.size()


func popped_count() -> int:
	return _popped_count


func bubble_world_position(i: int) -> Vector3:
	return to_global(_centers[i])
