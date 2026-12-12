extends Control
## CreditsScreen: Menampilkan kredit lengkap aset (PMD SpriteCollab CC BY-NC 4.0,
## Sunnyside World, Tiny Swords, PVFX Foundry CC0, Kenney CC0, Beehave MIT)
## dan disclaimer non-afiliasi dengan Nintendo / Creatures Inc. / GAME FREAK inc.


func _ready() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#101720")
	add_child(bg)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 12; vb.offset_top = 8; vb.offset_right = -12; vb.offset_bottom = -8
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)

	var title := Label.new()
	title.text = "KREDIT ASET, LISENSI & DISCLAIMER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("#ffd166"))
	vb.add_child(title)

	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_panel(panel, Color(0.08, 0.11, 0.16, 0.95), Color("#4cc9f0"))
	vb.add_child(panel)

	var scroll := ScrollContainer.new()
	panel.add_child(scroll)

	var body := Label.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 7)
	body.text = """POKEMON RTS — Fan Game Non-Komersial (Godot Engine 4)

DISCLAIMER NON-AFILIASI:
Proyek ini adalah fan-game non-komersial yang dibuat untuk tujuan hobi dan edukasi. Proyek ini TIDAK berafiliasi dengan, tidak disponsori oleh, dan tidak disahkan oleh Nintendo, Creatures Inc., atau GAME FREAK inc. Seluruh merek dagang Pokémon adalah milik pemegang hak masing-masing.

KREDIT & LISENSI ASET:
1. PMD SpriteCollab (Sprite Walk-Anim.png & Potret Normal.png)
   Lisensi: CC BY-NC 4.0 (Atribusi - Non-Komersial). Kredit kepada para kontributor komunitas PMD SpriteCollab.

2. Sunnyside World (Karakter King/Queen - Dukungan Layer & Referensi)
   Karya Daniel Diggle (danieldiggle.itch.io/sunnyside), dengan fallback generator sprite pixel art prosedural bawaan.

3. Tiny Swords (Bangunan, Dekorasi Medan, & SFX Pertempuran)
   Karya Pixel Frog (pixelfrog-assets.itch.io/tiny-swords).

4. PVFX Foundry (Efek Visual Pixel Art / VFX)
   Lisensi: CC0 (Public Domain) — Impacts, Fire, Holy Heal, Explosions.

5. Kenney UI & Pixel Controls
   Lisensi: CC0 1.0 Universal (Public Domain) — kenney.nl.

6. Beehave (Addon Behavior Tree Godot 4)
   Karya bitbrain, Lisensi MIT.

7. Audio Synthesizer Chiptune GBA
   Dibuat prosedural di dalam Godot Engine (AudioStreamWAV & AudioStreamGenerator)."""
	scroll.add_child(body)

	var btn_back := Button.new()
	btn_back.text = "< Kembali ke Menu Utama"
	btn_back.custom_minimum_size = Vector2(140, 22)
	btn_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UIThemeHelper.style_button(btn_back, Color("#264653"), Color("#ffd166"), 8)
	btn_back.pressed.connect(func():
		AudioManager.play_sfx("tap")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	vb.add_child(btn_back)
