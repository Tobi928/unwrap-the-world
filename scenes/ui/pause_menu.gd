extends CanvasLayer
## Pausenmenue (Esc): Weiter, Einstellungen, Neues Spiel, Speichern und Beenden.
## Waehrend es offen ist, steht das Spiel still.

var _root: Control
var _confirm: Button
var _info: Label
var _confirm_armed := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false
	GameState.panel_toggled.connect(_on_toggled)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.12, 0.11, 0.97)
	style.border_color = Color(0.85, 0.78, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = "PAUSE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	box.add_child(title)
	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_info)

	box.add_child(_button("Weiter", func(): GameState.close_panel()))

	box.add_child(_slider_row("Lautstärke", 0.0, 1.0, GameState.master_volume, func(v: float):
		GameState.master_volume = v
		GameState.apply_volume()))
	box.add_child(_slider_row("Maus-Empfindlichkeit", 0.0008, 0.006, GameState.mouse_sensitivity, func(v: float):
		GameState.mouse_sensitivity = v))

	_confirm = _button("Neues Spiel", _on_new_game)
	box.add_child(_confirm)
	box.add_child(_button("Speichern und beenden", func():
		GameState.save_game()
		get_tree().quit()))


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	return b


func _slider_row(text: String, lo: float, hi: float, value: float, cb: Callable) -> Control:
	var row := VBoxContainer.new()
	var l := Label.new()
	l.text = text
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 100.0
	s.value = value
	s.value_changed.connect(cb)
	row.add_child(s)
	return row


## Neues Spiel braucht einen zweiten Klick, damit niemand aus Versehen alles loescht.
func _on_new_game() -> void:
	if not _confirm_armed:
		_confirm_armed = true
		_confirm.text = "Wirklich? Alles geht verloren. Nochmal klicken"
		return
	GameState.new_game()


func _on_toggled(panel: String, open: bool) -> void:
	if panel != "pause":
		return
	_root.visible = open
	get_tree().paused = open
	_confirm_armed = false
	_confirm.text = "Neues Spiel"
	var mins := int(GameState.play_time / 60.0)
	_info.text = "Kapitel %d · Spielzeit %d h %02d min" % [GameState.chapter, mins / 60, mins % 60]


func _unhandled_input(event: InputEvent) -> void:
	if _root.visible and event.is_action_pressed("release_mouse"):
		GameState.close_panel()
		get_viewport().set_input_as_handled()
