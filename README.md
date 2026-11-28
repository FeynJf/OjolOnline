# Ojol Online (Beta Tester) — Godot 4.3

## Cara build di GitHub Actions
1. Buat repo GitHub, upload SEMUA isi folder ini (termasuk folder `.github`).
2. Buka tab **Actions** → workflow **Build Android APK** → jalan otomatis saat push (atau klik *Run workflow*).
3. Setelah hijau, unduh APK di bagian **Artifacts** → `OjolOnline-beta-apk`.
4. Ganti `UPDATE_REPO` di `scripts/Global.gd` dengan `usernamekamu/namarepo` agar tombol Cek Update berfungsi
   (buat *Release* dengan tag mis. `0.2-beta`).

## Struktur
- `scripts/Auth.gd` buat akun/masuk · `Lobby.gd` lobby + hotbar · `World.gd` dunia, kontrol, toko, kapal/pesawat, order ojol
- `scripts/Phone.gd` HP (setup, Store App, Driver Online, IG, WA, Messenger, Gmail, Music)
- `scripts/CharacterBuilder.gd` karakter berwajah + motor · `Global.gd` data akun & pengaturan
- Musik: taruh `audio/Lagu Santai.ogg`, `audio/Semangat Narik.ogg`, `audio/Malam di Jalan.ogg`
