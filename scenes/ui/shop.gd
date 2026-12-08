extends CanvasLayer
## Menue der Werkbank. Wird komplett im Code gebaut und liest die Upgrades aus GameState.

var _rows := {}   ## id -> {level: Label, button: Button}
var _plopps_label: Label
var _root: Control


func _ready() -> void:
	layer = 10
	_build()
	_root.visible = false
	GameState.panel_toggled.connect(_on_toggled)
	GameState.plopps_changed.connect(func(_a): _refresh())
	GameState.upgrade_bought.connect(func(_id, _l): _refresh())


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.14, 0.12, 0.97)
	style.border_color = Color(0.85, 0.78, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Werkbank"
	title.add_theme_font_size_override("font_size", 36)
	vbox.add_child(title)

	_plopps_label = Label.new()
	_plopps_label.add_theme_font_size_override("font_size", 22)
	vbox.add_child(_plopps_label)
	vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)

	var last_category := ""
	for id in GameState.upgrade_order:
		if not GameState.upgrade_available(id):
			continue
		var u: Dictionary = GameState.upgrades[id]
		var category := String(u.get("category", ""))
		if category != last_category:
			last_category = category
			var head := Label.new()
			head.text = category.to_upper()
			head.add_theme_font_size_override("font_size", 16)
			head.modulate = Color(0.85, 0.78, 0.6)
			list.add_child(head)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label := Label.new()
		name_label.add_theme_font_size_override("font_size", 22)
		info.add_child(name_label)
		var desc := Label.new()
		desc.text = String(u["description"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.modulate = Color(1, 1, 1, 0.7)
		info.add_child(desc)
		row.add_child(info)
		var button := Button.new()
		button.custom_minimum_size = Vector2(200, 48)
		button.pressed.connect(func(): GameState.buy(id))
		row.add_child(button)
		list.add_child(row)
		_rows[id] = {"name": name_label, "button": button}

	vbox.add_child(HSeparator.new())
	var close := Button.new()
	close.text = "Schließen (E)"
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(GameState.close_panel)
	vbox.add_child(close)
	_refresh()


func _refresh() -> void:
	_plopps_label.text = "%d Plopps" % GameState.plopps
	for id in _rows:
		var u: Dictionary = GameState.upgrades[id]
		var r: Dictionary = _rows[id]
		r.name.text = "%s   Stufe %d/%d" % [u["name"], GameState.level(id), GameState.max_level(id)]
		if GameState.is_maxed(id):
			r.button.text = "Fertig"
			r.button.disabled = true
		else:
			r.button.text = "%d Plopps" % GameState.cost(id)
			r.button.disabled = not GameState.can_buy(id)


func _on_toggled(panel: String, open: bool) -> void:
	if panel != "shop":
		return
	_root.visible = open
	_refresh()
