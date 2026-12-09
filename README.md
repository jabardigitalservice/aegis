<p align="center"><img src="assets/logo.png" alt="Aegis: composite workflows untuk GitHub Actions CI/CD" width="240"></p>

# Aegis

Kumpulan composite action GitHub Actions untuk CI/CD, dikelompokkan per domain.

## Cara pakai

Panggil action dengan path foldernya dan tag versi major:

```yaml
- uses: jabardigitalservice/aegis/fe/setup-node-cache@v1
```

`@v1` selalu menunjuk rilis `v1.x.y` terbaru. Pin ke tag penuh (mis. `@v1.0.0`) atau SHA commit jika butuh build yang tidak berubah.

## Daftar action

| Action | Fungsi |
| --- | --- |
| [`fe/setup-node-cache`](#fesetup-node-cache) | Menyiapkan Node.js, cache dependency, dan install dari lockfile |

### fe/setup-node-cache

Mendeteksi package manager dari lockfile (`pnpm-lock.yaml` → pnpm, `package-lock.json` → npm), menyiapkan Node.js, memulihkan cache dependency, lalu menjalankan `pnpm install --frozen-lockfile` atau `npm ci`.

Proyek pnpm wajib punya field `packageManager` di `package.json`, mis. `"packageManager": "pnpm@10.30.1"`.

| Input | Default | Keterangan |
| --- | --- | --- |
| `node-version` | `lts/*` | Versi Node.js, mis. `22`, `22.11.0`, atau `lts/*` |
| `working-directory` | `.` | Folder yang berisi `package.json` dan lockfile |

| Output | Keterangan |
| --- | --- |
| `cache-hit` | `true` jika cache dependency ditemukan |

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: jabardigitalservice/aegis/fe/setup-node-cache@v1
    with:
      node-version: 22
  - run: npm test
```

## Menambah action baru

1. Buat folder `<domain>/<nama-action>/` berisi `action.yml` dengan `name`, `description`, serta deskripsi tiap input dan output.
2. Tambah job uji `test-<domain>-<nama-action>` di `.github/workflows/validate-actions.yml` yang menjalankan action itu terhadap proyek contoh di `tests/fixtures/`.
3. Pin action pihak ketiga (di luar `actions/*`) ke SHA commit, dengan komentar versinya, mis. `pnpm/action-setup@<sha>  # v6.1.1`.
4. Tambah bagian di README ini: fungsi, tabel input/output, dan contoh pemakaian.

Setiap PR menjalankan yamllint, actionlint, dan semua job uji.
