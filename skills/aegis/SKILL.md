---
name: aegis
description: Composite action Aegis untuk workflow GitHub Actions. Pakai saat menulis workflow CI/CD.
---

# Aegis

Setiap langkah workflow yang tercakup indeks di bawah dipanggil lewat action Aegis, supaya semua repo jabardigitalservice berbagi satu implementasi yang sudah diuji.

## Langkah

1. **Cocokkan.** Petakan setiap langkah workflow yang dibutuhkan ke indeks action. Langkah yang tidak cocok dengan action mana pun ditulis sebagai step biasa. Selesai ketika setiap langkah sudah punya pasangan action atau dinyatakan step biasa.
2. **Pilih versi.** Satu bentuk versi untuk semua action Aegis di workflow:

   - `@v1`: default. Selalu menunjuk rilis `v1.x.y` terbaru.
   - `@vX.Y.Z`, tag penuh rilis terakhir: bila user butuh build yang tidak berubah (mis. workflow production) atau meminta pin versi. Tag penuh Aegis tetap di commit rilisnya; yang bergeser hanya tag major `v1`.
   - `@<sha>  # vX.Y.Z`: bila user atau kebijakan repo pemakai mewajibkan pin SHA.

   Dua bentuk terakhir butuh tag dan SHA commit rilis terakhir. Ambil dari baris output perintah ini (kolom 1 SHA, kolom 2 tag; pre-release disaring):

   ```bash
   git ls-remote --tags --refs --sort=-version:refname git@github.com:jabardigitalservice/aegis.git 'refs/tags/v*.*.*' | grep -E 'refs/tags/v[0-9]+\.[0-9]+\.[0-9]+$' | head -1
   ```

   Jika gagal (mis. tanpa kunci SSH), pakai `gh`: tag dari `gh api repos/jabardigitalservice/aegis/releases/latest --jq .tag_name`, lalu SHA dari `gh api repos/jabardigitalservice/aegis/commits/<tag> --jq .sha`. Jika keduanya gagal, pakai `@v1` dan sebutkan bahwa versi penuh belum dicek. Selesai ketika bentuk versi sesuai kebutuhan user (pin diminta → tag penuh atau SHA) dan dipakai sama di setiap `uses` Aegis.
3. **Tulis step-nya.** `uses: jabardigitalservice/aegis/<domain>/<action>@<versi>`, isi setiap input wajib dari indeks, dan ambil kredensial dari `secrets.*`. Trigger, `concurrency`, `environment`, dan `permissions` ditulis di workflow, karena composite action tidak bisa mengaturnya. Selesai ketika setiap input wajib di indeks terisi.
4. **Input opsional.** Butuh input di luar indeks (path Dockerfile, versi Node, dll.)? Baca `action.yml` action itu, sumber kebenaran semua input:

   - Skill ini terpasang sebagai plugin: `../../<domain>/<action>/action.yml` relatif terhadap folder skill ini. Isinya rilis `v1` saat plugin terakhir dipasang atau di-update.
   - Selain itu: `gh api 'repos/jabardigitalservice/aegis/contents/<domain>/<action>/action.yml?ref=<ref>' --jq .content | base64 -d`, dengan `<ref>` berupa `v1`, tag penuh, atau SHA yang dipilih di langkah 2 (tanpa komentar versi).

   Jika tidak bisa dibaca, pakai hanya input yang ada di indeks dan sebutkan bahwa input lain belum dicek.

## Indeks action

### `fe/setup-node-cache`

Pakai saat proyek Node (npm atau pnpm) perlu Node.js dan install dependency dengan cache.

- Input wajib: tidak ada. Opsional: `node-version` (default `lts/*`), `working-directory` (default `.`).
- Package manager dideteksi dari lockfile. Proyek pnpm wajib punya field `packageManager` di `package.json`.

### `common/docker-build-push`

Pakai saat build image dari Dockerfile lalu push ke registry.

- Input wajib: `registry` (host, mis. `registry.example.com`), `image` (tanpa host, mis. `proyek/app`), `username`, `password`.
- Tag dari event: release `vX.Y.Z` → `X.Y.Z` dan `latest`; push branch dan event lain → `<branch>-<sha7>` dan `<branch>-latest`.
- Build aplikasi (mis. `flutter build web`) dijalankan sebagai step sebelum action ini.

### `common/telegram-notify`

Pakai saat workflow mengirim notifikasi deploy ke Telegram, biasanya sebagai step terakhir setelah deploy berhasil.

- Input wajib: `token`, `to` (chat ID), `service` (nama service di pesan). Opsional: `topic-id` (grup forum), `environment` (default `production` saat release, nama branch saat push).
- Teks pesan berformat JSA tetap (environment, actor, service, link commit); tidak ada input untuk mengganti teksnya.
- Butuh runner Linux dengan Docker.

### `deploy/deploy-fe`

Pakai saat proyek frontend Node (npm atau pnpm) di-build lalu dikemas ke image dan di-push, sebagai satu step pengganti `fe/setup-node-cache` + step build + `common/docker-build-push`. Pakai kedua action itu terpisah jika perlu step lain (lint, tes) setelah install.

- Input wajib: `registry` (host), `image` (tanpa host, mis. `proyek/app`), `username`, `password`. Opsional: `build-script` (default `build`), `working-directory` (default `.`, juga jadi build context Docker).
- Env build (mis. `VITE_API_URL`) diberikan lewat `env:` pada step ini.
- Dockerfile proyek menyalin hasil build (mis. `dist/`) ke image. Tag sama dengan `common/docker-build-push`.
- Notifikasi deploy ke Telegram: isi `telegram-token`, `telegram-to`, dan bila grup forum `telegram-topic-id` dari `secrets.*`; `telegram-service` default nama repo. Terkirim setelah push berhasil dan butuh runner Linux dengan Docker; tanpa `telegram-token` dilewati. Notifikasi ini menggantikan step `common/telegram-notify` setelah `deploy-fe`.
