class_name NoteCard
extends RefCounted
## Baut einen Zettel im Look seines Absenders: Post-it vom Chef,
## Formular von Frau Kowalski oder Paketaufkleber vom Universum.

const STYLES := {
	"chef": {"bg": Color(1.0, 0.92, 0.35), "border": Color(0.85, 0.75, 0.2), "font": Color(0.1, 0.1, 0.1),
		"header": "", "size": 24},
	"kowalski": {"bg": Color(0.96, 0.95, 0.9), "border": Color(0.45, 0.45, 0.5), "font": Color(0.15, 0.15, 0.2),
		"header": "FORMULAR · BUCHHALTUNG · KOWALSKI", "size": 19},
	"universum": {"bg": Color(0.78, 0.63, 0.43), "border": Color(0.4, 0.3, 0.2), "font": Color(0.12, 0.08, 0.04),
		"header": "PAKETAUFKLEBER", "size": 21},
}


static func make(note: Dictionary, width := 340.0) -> PanelContainer:
	var st: Dictionary = STYLES.get(String(note["speaker"]), STYLES["chef"])
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	var box := StyleBoxFlat.new()
	box.bg_color = st.bg
	box.border_color = st.border
	box.set_border_width_all(2)
	box.set_corner_radius_all(3)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 14
	box.content_margin_bottom = 16
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 6
	panel.add_theme_stylebox_override("panel", box)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)
	if note.has("title"):
		var big := Label.new()
		big.text = String(note["title"])
		big.add_theme_font_size_override("font_size", st.size + 8)
		big.add_theme_color_override("font_color", Color(0.7, 0.1, 0.08))
		vbox.add_child(big)
	if st.header != "":
		var head := Label.new()
		head.text = st.header
		head.add_theme_font_size_override("font_size", 12)
		head.add_theme_color_override("font_color", Color(st.font, 0.6))
		vbox.add_child(head)
	var text := Label.new()
	text.text = String(note["text"])
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", st.size)
	text.add_theme_color_override("font_color", st.font)
	vbox.add_child(text)
	if note["speaker"] == "chef":
		var sign := Label.new()
		sign.text = "– Der Chef"
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sign.add_theme_font_size_override("font_size", 16)
		sign.add_theme_color_override("font_color", st.font)
		vbox.add_child(sign)
	return panel
