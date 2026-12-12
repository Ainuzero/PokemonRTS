# PokemonRTS (Godot Engine 4 — Android 480x270 GBA Pixel Art RTS)

Fan-game Real-Time Strategy (RTS) 2D Pixel Art bergaya GBA untuk Android menggunakan **Godot Engine 4** (`gl_compatibility`, resolusi dasar `480x270`, kontrol sentuh `tap-to-move`, `drag pan`, `pinch zoom`, target **60 FPS**).

## Fitur Utama
1. **King Cowok & Queen Cewek**: Pilih gender & 4 gaya rambut di awal permainan (mendukung layer Sunnyside World di `assets/sunnyside/` dengan fallback prosedural GBA). King bisa berjalan tap-to-move, duduk di singgasana **Aula (+15% kerja)**, mundur cepat saat desa diserang, atau membangun **Kemah Darurat** saat desa hancur. King gugur = **Game Over**.
2. **Deck 10 Kartu & 50 Spesies Pokémon**: Susun deck **1 Worker/Scout utama + 9 Fighter/Tank/Healer/Stealth** dari 50 spesies (`#0001 Bulbasaur` s/d `#0221 Piloswine`), lengkap dengan sprite & potret PMD SpriteCollab (`Walk-Anim.png` & `Normal.png`), `food_upkeep`, efektivitas tipe, EXP, dan **Evolusi**.
3. **Ekonomi, Bangunan Lv 1–5 & Fog of War**: Kayu, Batu (+peluang bonus Emas), Emas, Food; bangunan **Base, Aula, Gym, Health Center, Farm, Mine, Lumberjack**; peta prosedural `FastNoiseLite`; Fog of War `ImageTexture` 3-status (unit **Flying/Dragon** mendapat bonus jarak pandang scout); serta penalti desa hancur (**-50% kapasitas simpan & -30% kecepatan kerja selama 180 detik**).
4. **AI Beehave & Navigasi Ringan**: Behavior Tree **Beehave** (`addons/beehave`) untuk unit & komandan AI lawan, digabung navigasi `AStarGrid2D` + **Flow Field**.
5. **Audio Chiptune Synthesizer**: SFX `.wav`/`.mp3` & BGM dengan fallback **GBA Chiptune Synthesizer** bawaan Godot.

## Build APK Android
### Opsi 1: Cloud Build Otomatis via GitHub Actions
1. Push repositori ini ke GitHub.
2. Buka tab **Actions** -> jalankan workflow **Build Android APK (Godot 4)** (atau otomatis berjalan setiap `push` ke `main`).
3. Unduh hasil `PokemonRTS-Android-APK` (`PokemonRTS-debug.apk`) di bagian Artifacts.

### Opsi 2: Build Lokal di Android via GABE (Godot Android Build Environment)
1. Instal **Godot Editor Android** dan companion app **GABE** (`godotengine/android-editor-buildenv-app`).
2. Buka proyek `PokemonRTS/` di Godot Editor Android.
3. Aktifkan *Use Gradle Build* di `Project > Export > Android` bila ingin custom build via GABE, lalu ekspor APK langsung di perangkat.

## Menambahkan Aset Sunnyside World (Opsional)
Unduh gratis **Sunnyside World** dari `https://danieldiggle.itch.io/sunnyside`, lalu letakkan file spritesheet (`base_idle_strip9.png`, `classic_idle_strip9.png`, dll.) ke `assets/sunnyside/`. Tanpa file tersebut, game tetap berjalan penuh menggunakan sprite prosedural GBA bawaan.
