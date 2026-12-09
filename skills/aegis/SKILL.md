---
name: aegis
description: Composite action GitHub Actions dari jabardigitalservice/aegis. Pakai saat menulis atau mengubah workflow CI/CD yang menyiapkan Node.js dan dependency, atau build dan push image Docker ke registry (mis. Harbor).
---

# Aegis

Aegis adalah kumpulan composite action untuk CI/CD repo jabardigitalservice. Setiap langkah workflow yang tercakup indeks di bawah dipanggil lewat action Aegis, sehingga semua repo berbagi satu implementasi yang sudah diuji.

## Langkah

1. **Cocokkan.** Petakan setiap langkah workflow yang dibutuhkan ke indeks action. Langkah yang tidak cocok dengan action mana pun ditulis sebagai step biasa. Selesai ketika setiap langkah sudah punya pasangan action atau dinyatakan step biasa.
2. **Baca kontraknya.** Untuk setiap action yang dipakai, baca `action.yml`-nya: itu sumber kebenaran input, default, dan output.
   - Skill ini terpasang sebagai plugin: file ada di root plugin, `../../<domain>/<action>/action.yml` relatif terhadap folder skill ini.
   - Selain itu: `gh api 'repos/jabardigitalservice/aegis/contents/<domain>/<action>/action.yml?ref=v1' --jq .content | base64 -d`
   Selesai ketika setiap input wajib action itu sudah diketahui.
3. **Tulis step-nya.** `uses: jabardigitalservice/aegis/<domain>/<action>@v1`, isi semua input wajib, dan ambil kredensial dari `secrets.*`. Selesai ketika tidak ada input wajib yang kosong.
4. **Atur level workflow.** Trigger, `concurrency`, `environment`, `permissions`, dan `runs-on` ditulis di workflow pemakai, karena composite action tidak bisa mengaturnya. Selesai ketika workflow punya trigger dan `runs-on`.

## Indeks action

| Action | Pakai saat | Perlu diketahui |
| --- | --- | --- |
| `fe/setup-node-cache` | Proyek Node (npm atau pnpm) perlu Node.js dan install dependency dengan cache | Package manager dideteksi dari lockfile. Proyek pnpm wajib punya field `packageManager` di `package.json`. |
| `common/docker-build-push` | Build image dari Dockerfile lalu push ke registry | Tag dari event: release `vX.Y.Z` → `X.Y.Z` dan `latest`; push branch → `<branch>-<sha7>` dan `<branch>-latest`. Build aplikasi (mis. `flutter build web`) dijalankan sebagai step sebelum action ini. |

## Contoh

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: jabardigitalservice/aegis/common/docker-build-push@v1
    with:
      registry: harbor.digitalservice.id
      image: harbor.digitalservice.id/<proyek>/<image>
      username: ${{ secrets.HARBOR_USERNAME }}
      password: ${{ secrets.HARBOR_PASSWORD }}
```
