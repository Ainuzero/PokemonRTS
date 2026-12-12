extends RefCounted
class_name UIThemeHelper
## UIThemeHelper: Gaya UI pixel art GBA konsisten untuk layar 480x270
## dengan tekstur Kenney UI / Tiny Swords dan fallback StyleBoxFlat crisp.


static func style_panel(panel: PanelContainer, bg: Color = Color("#f7f1de"), border: Color = Color("#2a75bb")) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(5)
	panel.add_theme_stylebox_override("panel", sb)


static func style_button(btn: Button, bg: Color = Color("#2a75bb"), border: Color = Color("#ffcc00"), font_sz: int = 8) -> void:
	btn.add_theme_font_size_override("font_size", font_sz)
	var text_color := Color("#183b66") if bg.get_luminance() > 0.52 else Color("#fff9e8")
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color("#728096"))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.set_content_margin_all(4)

	var hover := normal.duplicate()
	hover.bg_color = bg.lightened(0.08)

	var pressed := normal.duplicate()
	pressed.bg_color = bg.darkened(0.08)
	pressed.border_color = Color("#ee1515")

	var focus := normal.duplicate()
	focus.border_color = Color("#ee1515")

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", pressed)
	btn.add_theme_stylebox_override("focus", focus)
