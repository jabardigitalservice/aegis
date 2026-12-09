---
name: aegis
description: Composite action Aegis untuk workflow GitHub Actions. Pakai saat menulis workflow CI/CD.
---

# Aegis

Setiap langkah workflow yang tercakup indeks di bawah dipanggil lewat action Aegis, supaya semua repo jabardigitalservice berbagi satu implementasi yang sudah diuji.

## Langkah

1. **Cocokkan.** Petakan setiap langkah workflow yang dibutuhkan ke indeks action. Langkah yang tidak cocok dengan action mana pun ditulis sebagai step biasa. Selesai ketika setiap langkah sudah punya pasangan action atau dinyatakan step biasa.
2. **Tulis step-nya.** `uses: jabardigitalservice/aegis/<domain>/<action>@v1`, isi setiap input wajib dari indeks, dan ambil kredensial dari `secrets.*`. Trigger, `concurrency`, `environment`, dan `permissions` ditulis di workflow, karena composite action tidak bisa mengaturnya. Selesai ketika setiap input wajib di indeks terisi.
3. **Input opsional.** Butuh input di luar indeks (path Dockerfile, versi Node, dll.)? Baca `action.yml` action itu, sumber kebenaran semua input:

   - Skill ini terpasang sebagai plugin: `../../<domain>/<action>/action.yml` relatif terhadap folder skill ini.
   - Selain itu: `gh api 'repos/jabardigitalservice/aegis/contents/<domain>/<action>/action.yml?ref=v1' --jq .content | base64 -d`

   Jika tidak bisa dibaca, pakai hanya input yang ada di indeks dan sebutkan bahwa input lain belum dicek.

## Indeks action

### `fe/setup-node-cache`

Pakai saat proyek Node (npm atau pnpm) perlu Node.js dan install dependency dengan cache.

- Input wajib: tidak ada. Opsional: `node-version` (default `lts/*`), `working-directory` (default `.`).
- Package manager dideteksi dari lockfile. Proyek pnpm wajib punya field `packageManager` di `package.json`.

### `common/docker-build-push`

Pakai saat build image dari Dockerfile lalu push ke registry.

- Input wajib: `registry` (host, mis. `harbor.digitalservice.id`), `image` (tanpa host, mis. `proyek/app`), `username`, `password`.
- Tag dari event: release `vX.Y.Z` → `X.Y.Z` dan `latest`; push branch dan event lain → `<branch>-<sha7>` dan `<branch>-latest`.
- Build aplikasi (mis. `flutter build web`) dijalankan sebagai step sebelum action ini.

### `deploy/deploy-fe`

Pakai saat proyek frontend Node (npm atau pnpm) di-build lalu dikemas ke image dan di-push, sebagai satu step pengganti `fe/setup-node-cache` + step build + `common/docker-build-push`. Pakai kedua action itu terpisah jika perlu step lain (lint, tes) setelah install.

- Input wajib: `registry` (host), `image` (tanpa host, mis. `proyek/app`), `username`, `password`. Opsional: `build-script` (default `build`), `working-directory` (default `.`, juga jadi build context Docker).
- Env build (mis. `VITE_API_URL`) diberikan lewat `env:` pada step ini.
- Dockerfile proyek menyalin hasil build (mis. `dist/`) ke image. Tag sama dengan `common/docker-build-push`.
