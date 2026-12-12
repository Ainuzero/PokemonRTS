extends RefCounted
class_name UIThemeHelper
## UIThemeHelper: Gaya UI pixel art GBA konsisten untuk layar 480x270
## dengan tekstur Kenney UI / Tiny Swords dan fallback StyleBoxFlat crisp.


static func style_panel(panel: PanelContainer, bg: Color = Color(0.11, 0.14, 0.20, 0.92), border: Color = Color("#e9c46a")) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", sb)


static func style_button(btn: Button, bg: Color = Color("#264653"), border: Color = Color("#e9c46a"), font_sz: int = 8) -> void:
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color("#f8f9fa"))
	btn.add_theme_color_override("font_disabled_color", Color("#6c757d"))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(2)
	normal.set_content_margin_all(3)

	var hover := normal.duplicate()
	hover.bg_color = bg.lightened(0.14)

	var pressed := normal.duplicate()
	pressed.bg_color = bg.darkened(0.20)
	pressed.border_color = Color("#ffffff")

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", pressed)
