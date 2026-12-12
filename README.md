# PokemonRTS

Game fan-made RTS 2D bertema Pokémon untuk Android, dibuat dengan **Godot 4.3**. Game memakai kontrol sentuh, gaya pixel art, AI lokal, dan renderer `gl_compatibility`.

## Konsep pertandingan
- Pilih King/Queen, kesulitan AI (Mudah/Normal/Sulit), dan ukuran peta sebelum mulai.
- Setiap match berisi pemain melawan **10 rival**. Tiap rival memiliki satu Base, Gym, dan King/Queen; markas ditempatkan acak di peta.
- Ukuran peta: **Kecil 96x72**, **Besar 128x96**, **Masif 160x120**, **Raksasa 192x144**, atau **Kolose 224x168** tile.
- Pekerja pemain otomatis mengumpulkan sumber daya. Rival memulai dengan Base, Gym, Farm, pekerja, dan pasukan penjaga; selama 2,5 menit pertama mereka memperluas ekonomi sebelum melancarkan serangan, kecuali sedang mempertahankan markas.
- AI memakai behavior tree Beehave dan pathfinding AStarGrid2D lokal. Tidak memerlukan koneksi internet atau layanan AI eksternal.
- Bangun ekonomi, latih Pokémon dari deck, kendalikan King/Queen, lalu kalahkan rival dengan menghancurkan markas atau mengalahkan pemimpinnya.

## Aset
Sprite jalan dan potret tersedia untuk 50 spesies Pokémon. Medan, bangunan, efek visual, dan SFX menggunakan aset yang sudah ada di `assets/`. Musik memakai synthesizer chiptune internal. Aset Sunnyside World bersifat opsional karena ketentuan distribusinya; tanpa file tersebut karakter memakai sprite prosedural.

Lihat [CREDITS.md](CREDITS.md) untuk atribusi, lisensi, dan disclaimer fan game.

## Build APK Android
Workflow GitHub Actions di `.github/workflows/build_apk.yml` membangun debug APK pada pull request ke `main`/`master`, push ke `main`/`master`, tag `v*`, atau pemicu manual. Unduh `PokemonRTS-debug.apk` dari artifact `PokemonRTS-Android-APK`. Saat menjalankan workflow manual, pilih branch yang ingin diuji; branch default `main` hanya membangun kode yang sudah ada di `main`.

Untuk build lokal, gunakan Godot **4.3-stable**, export templates Android versi yang sama, JDK 17, dan Android SDK. Preset export bernama `Android`.

## Kontrol
- Tap unit/King untuk memilih, lalu tap tujuan untuk bergerak; tap musuh untuk menyerang.
- Geser area peta dengan satu jari; gunakan pinch atau tombol +/- di bar atas untuk zoom.
- Tap atau geser minimap untuk berpindah area.
- Pilih Deck, Bangun, atau Raja dari tab horizontal di dock bawah; geser deretan kartu untuk melihat opsi lainnya.
