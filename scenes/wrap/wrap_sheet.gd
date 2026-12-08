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

@export var poppable := true                  ## false = nur Deko (z. B. ueber den Kartonrand haengende Reihen)

signal picked_up(sheet: Node3D)

## Besondere Blasen
enum Kind { NORMAL, GOLD, TOUGH, NOTE, SPECIAL }
const KIND_MULT := [1, 10, 4, 5, 20]          ## Plopps-Faktor je Art
const KIND_COLOR := [
	Color(0.80, 0.90, 1.0, 0.16),   # normal: klar
	Color(1.0, 0.80, 0.25, 0.75),   # gold
	Color(0.92, 0.92, 0.95, 0.70),  # zaeh: milchig
	Color(0.55, 0.75, 1.0, 0.60),   # notiz: blaeulich, Zettel darin
	Color(1.0, 0.35, 0.3, 0.80),    # besonderer Zettel am Kapitelende: rot
]
const GOLD_CHANCE := 0.02
const TOUGH_CHANCE := 0.05
const TOUGH_HITS := 3
const NOTE_CHANCE_PER_SHEET := 0.35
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
var _kind: PackedByteArray = []
var _hp: PackedByteArray = []
var _hovered := -1
var _rows := 0
var _cols := 0
var _row_spacing := 0.0
var _origin := Vector3.ZERO
var _anims := {}           ## Index -> {kind, t, delay}
var _refilling := false

var _mm := MultiMesh.new()
var _film: MeshInstance3D
var _reveal := 1.0         ## 0..1: welcher Anteil der Bahn schon aus dem Karton ist
var _sliding := false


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
	_kind.resize(_centers.size())
	_kind.fill(Kind.NORMAL)
	_hp.resize(_centers.size())
	_hp.fill(1)
	if poppable:
		for i in _centers.size():
			var r := randf()
			if r < GOLD_CHANCE:
				_kind[i] = Kind.GOLD
			elif r < GOLD_CHANCE + TOUGH_CHANCE:
				_kind[i] = Kind.TOUGH
				_hp[i] = TOUGH_HITS
		if GameState.has_unfound_note() and randf() < NOTE_CHANCE_PER_SHEET:
			_kind[randi() % _centers.size()] = Kind.NOTE
		if GameState.special_note_pending and not GameState.special_note_placed:
			GameState.special_note_placed = true
			_kind[_centers.size() / 2 + _cols / 2] = Kind.SPECIAL


func _full_color(i: int) -> Color:
	return KIND_COLOR[_kind[i]]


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
	_film = MeshInstance3D.new()
	_film.name = "Film"
	_film.mesh = box
	_film.position.y = 0.001
	add_child(_film)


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
		_set_instance(i, SCALE_FULL, _full_color(i))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Bubbles"
	mmi.multimesh = _mm
	add_child(mmi)


func _build_collision() -> void:
	if collision_layer != 0:
		collision_layer = 2   # Spieler laeuft drueber (seine Maske ist nur Ebene 1), Zielstrahl trifft trotzdem
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, bubble_radius * 0.8, size.y)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = bubble_radius * 0.4
	add_child(col)


func _set_instance(i: int, s: Vector3, color: Color) -> void:
	if not _is_revealed(i):
		s = Vector3.ZERO
	_mm.set_instance_transform(i, Transform3D(Basis.from_scale(s), _centers[i]))
	_mm.set_instance_color(i, color)


# --- Treffer ------------------------------------------------------------------

## Welche Blase liegt an dieser Stelle (Weltkoordinaten)? -1 = keine.
## Mit Blickrichtung wird der Punkt auf die Hoehe der Blasen verschoben,
## damit auch schraeg von oben die richtige Blase getroffen wird.
func bubble_at(world_point: Vector3, dir := Vector3.ZERO) -> int:
	if not poppable or _sliding or _taken:
		return -1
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
		_mm.set_instance_color(_hovered, _full_color(_hovered))
	_hovered = -1


func pop_at(world_point: Vector3, dir := Vector3.ZERO) -> bool:
	var i := bubble_at(world_point, dir)
	if i == -1 or _popped[i] == 1:
		return false
	if _kind[i] == Kind.TOUGH and _hp[i] > 1:
		_hit_tough(i)
		return true
	_pop(i)
	return true


## Zaehe Blase: wird bei jedem Treffer etwas flacher, platzt erst beim letzten.
func _hit_tough(i: int) -> void:
	_hp[i] -= 1
	var squash := 0.75 - 0.15 * (TOUGH_HITS - _hp[i])
	_set_instance(i, Vector3(1.1, squash, 1.1), _full_color(i))
	var p := AudioStreamPlayer3D.new()
	p.stream = PopSound.get_stream()
	p.pitch_scale = 0.45
	p.volume_db = -8.0
	p.position = _centers[i]
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _can_machine_pop() -> bool:
	return poppable and not _sliding and not _taken


## Fuer Maschinen und Gadgets: alles im Umkreis platzt sofort (auch zaehe Blasen).
func pop_in_radius(world_point: Vector3, radius: float) -> int:
	if not _can_machine_pop():
		return 0
	var p := to_local(world_point)
	var n := 0
	for i in _centers.size():
		if _popped[i] == 0 and _is_revealed(i) \
				and Vector2(p.x - _centers[i].x, p.z - _centers[i].z).length() <= radius:
			_pop(i, false)
			n += 1
	return n


## Fuer die Nadelwalze: alles in einem schmalen Streifen quer ueber die Bahn.
func pop_column(world_x: float, half_width: float) -> int:
	if not _can_machine_pop():
		return 0
	var lx := to_local(Vector3(world_x, global_position.y, global_position.z)).x
	var n := 0
	for i in _centers.size():
		if _popped[i] == 0 and _is_revealed(i) and absf(_centers[i].x - lx) <= half_width:
			_pop(i, false)
			n += 1
	return n


## Entwickler-Werkzeug: alle Blasen platzen in einer schnellen Welle (zaehe sofort).
func pop_all_debug() -> void:
	if not _can_machine_pop():
		return
	var n := 0
	for i in _centers.size():
		if _popped[i] == 0 and _is_revealed(i):
			var delay := (size.x / 2.0 - _centers[i].x) / 3.0   # Welle vom Karton weg
			var quiet := n % 6 != 0                             # nicht hunderte Sounds auf einmal
			get_tree().create_timer(delay).timeout.connect(_pop_quiet.bind(i, quiet))
			n += 1


func _pop_quiet(i: int, quiet: bool) -> void:
	if _popped[i] == 1 or _taken:
		return
	if quiet:
		_popped[i] = 1
		_popped_count += 1
		if i == _hovered:
			_hovered = -1
		_anims[i] = {"kind": Anim.POP, "t": 0.0, "delay": 0.0}
		GameState.earn(value * KIND_MULT[_kind[i]])
		if _kind[i] == Kind.NOTE:
			GameState.find_next_note()
		elif _kind[i] == Kind.SPECIAL:
			GameState.find_special_note()
	else:
		_pop(i, false)


## Linke und rechte Kante der Bahn in Weltkoordinaten (x).
func world_x_range() -> Vector2:
	return Vector2(global_position.x - size.x / 2.0, global_position.x + size.x / 2.0)


func _pop(i: int, chain := true) -> void:
	if _popped[i] == 1:
		return
	_popped[i] = 1
	_popped_count += 1
	if i == _hovered:
		_hovered = -1
	_anims[i] = {"kind": Anim.POP, "t": 0.0, "delay": 0.0}
	GameState.earn(value * KIND_MULT[_kind[i]])
	PopFX.play(self, to_global(_centers[i]))
	if _kind[i] == Kind.NOTE:
		GameState.find_next_note()
	elif _kind[i] == Kind.SPECIAL:
		GameState.find_special_note()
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
				_set_instance(i, SCALE_FULL.lerp(Vector3(1.25, 0.45, 1.25), a.t / 0.04), _full_color(i))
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
				_set_instance(i, SCALE_FLAT.lerp(Vector3(1.1, 0.85, 1.1), a.t / 0.12), _full_color(i))
			elif a.t < 0.18:
				_set_instance(i, Vector3(1.1, 0.85, 1.1).lerp(SCALE_FULL, (a.t - 0.12) / 0.06), _full_color(i))
			else:
				_set_instance(i, SCALE_FULL, _full_color(i))
				done.append(i)
	for i in done:
		_anims.erase(i)


# --- Aus dem Karton gleiten -----------------------------------------------------

## Sichtbar ist nur, was schon aus dem Karton heraus ist (lokal: links von dieser Kante).
func _visible_edge() -> float:
	return size.x / 2.0 - (1.0 - _reveal) * size.x


func _is_revealed(i: int) -> bool:
	return _reveal >= 1.0 or _centers[i].x <= _visible_edge() - bubble_radius * 0.5


func _set_reveal(t: float) -> void:
	_reveal = t
	for i in _centers.size():
		if not _anims.has(i):
			if _popped[i] == 1:
				_set_instance(i, SCALE_FLAT, COLOR_FLAT)
			else:
				_set_instance(i, SCALE_FULL, _full_color(i))
	_film.scale.x = maxf(t, 0.001)
	_film.position.x = -size.x / 2.0 + t * size.x / 2.0


## Die Bahn gleitet nach links aus dem Karton, bis sie an final_pos liegt.
func slide_out(final_pos: Vector3, duration := 1.2) -> void:
	_sliding = true
	var dir := global_basis.x.normalized()
	var start := final_pos + dir * size.x
	_set_reveal(0.0)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		global_position = start.lerp(final_pos, t)
		_set_reveal(t), 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_sliding = false


# --- Abreissen und mitnehmen ------------------------------------------------------

var _taken := false


func is_done() -> bool:
	return _popped_count >= _centers.size()


func get_prompt() -> String:
	if not poppable or _taken or _sliding:
		return ""
	var left := _centers.size() - _popped_count
	if left == 1:
		return "Noch 1 Blase, dann abreißen"
	if left > 0:
		return "Noch %d Blasen, dann abreißen" % left
	if not GameState.can_carry():
		return "Hände voll: erst zum Mülleimer bringen"
	return "E: Folie abreißen"


func interact() -> void:
	if not poppable or _taken or _sliding or not is_done() or not GameState.can_carry():
		return
	GameState.pick_up()
	_tear()


## Abreissautomat: reisst ab und schickt das Stueck direkt in die Muellrutsche.
func auto_tear() -> void:
	if not poppable or _taken or _sliding or not is_done():
		return
	_tear()


func _tear() -> void:
	_taken = true
	clear_hover()
	collision_layer = 0
	picked_up.emit(self)
	_play_tear()
	# Aufrollen: die Bahn rollt sich zum linken Ende hin zusammen.
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", Vector3(0.05, 1.0, 1.0), 0.3).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "position", position - global_basis.x.normalized() * size.x * 0.45, 0.3)
	tw.chain().tween_callback(queue_free)


func _play_tear() -> void:
	for k in 4:
		var p := AudioStreamPlayer3D.new()
		p.stream = PopSound.get_stream()
		p.pitch_scale = randf_range(0.5, 0.7)
		p.volume_db = -6.0
		add_child(p)
		get_tree().create_timer(k * 0.04).timeout.connect(p.play)
		p.finished.connect(p.queue_free)


# --- Fuer Tests und spaetere Upgrades ---------------------------------------------

func bubble_count() -> int:
	return _centers.size()


func popped_count() -> int:
	return _popped_count


func bubble_world_position(i: int) -> Vector3:
	return to_global(_centers[i])
