<p align="center"><img src="assets/logo.png" alt="Aegis: composite workflows untuk GitHub Actions CI/CD" width="240"></p>

# Aegis

Kumpulan composite action GitHub Actions untuk CI/CD, dikelompokkan per domain.

## Cara pakai

Panggil action dengan path foldernya dan tag versi major:

```yaml
- uses: jabardigitalservice/aegis/fe/setup-node-cache@v1
```

`@v1` selalu menunjuk rilis `v1.x.y` terbaru. Pin ke tag penuh (mis. `@v1.0.0`) atau SHA commit jika butuh build yang tidak berubah.

## Pakai dengan AI agent

Repo ini juga berisi skill `aegis` (`skills/aegis/SKILL.md`) supaya AI agent di repo lain memakai action Aegis saat menulis workflow, alih-alih menulis ulang langkahnya. Repo ini private, jadi setiap cara di bawah butuh akses git (SSH atau `gh auth login`) ke `jabardigitalservice/aegis`.

**Claude Code**, per orang (Claude Code 2.1.275 ke atas):

```
/plugin install aegis --marketplace jabardigitalservice/aegis
```

Versi lebih lama: `claude plugin marketplace add jabardigitalservice/aegis`, lalu `claude plugin install aegis@aegis`.

**Claude Code**, untuk semua anggota tim di sebuah repo: tambahkan ke `.claude/settings.json` repo itu, lalu commit.

```json
{
  "extraKnownMarketplaces": {
    "aegis": { "source": { "source": "github", "repo": "jabardigitalservice/aegis" } }
  },
  "enabledPlugins": { "aegis@aegis": true }
}
```

**Codex**:

```bash
codex plugin marketplace add jabardigitalservice/aegis
codex plugin add aegis@aegis
```

**GitHub Copilot**:

```bash
copilot plugin marketplace add jabardigitalservice/aegis
copilot plugin install aegis@aegis
```

**Gemini CLI**:

```bash
gemini skills install https://github.com/jabardigitalservice/aegis.git --path skills
```

**Agent lain** (Cursor, OpenCode, Windsurf, dll.):

```bash
npx skills@latest add jabardigitalservice/aegis -a <agent>
```

Update di Claude Code: `claude plugin update aegis@aegis`. Di agent lain, jalankan ulang perintah pasangnya.

Di Claude Code, isi plugin diambil dari tag `v1`, bukan dari `main`. Skill dan action selalu satu versi, dan entri indeks untuk action baru sampai ke pemakai pada rilis berikutnya. Agent lain membaca branch default, jadi skill-nya bisa menyebut action yang belum dirilis.

## Daftar action

| Action | Fungsi |
| --- | --- |
| [`fe/setup-node-cache`](#fesetup-node-cache) | Menyiapkan Node.js, cache dependency, dan install dari lockfile |
| [`common/docker-build-push`](#commondocker-build-push) | Build image Docker dengan cache layer, lalu push semua tag ke registry |
| [`common/telegram-notify`](#commontelegram-notify) | Mengirim notifikasi deploy format JSA ke Telegram |
| [`deploy/deploy-fe`](#deploydeploy-fe) | Setup Node, build frontend, build dan push image, lalu notifikasi Telegram (opsional) dalam satu step |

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

### common/docker-build-push

Membangun image dari Dockerfile, menyimpan cache layer di registry (`<registry>/<image>:buildcache`), lalu mem-push semua tag. Base image selalu di-pull ulang. Image di-load ke Docker lokal dulu baru di-push, jadi jika build gagal tidak ada tag yang ter-push. Bisa dipakai di runner self-hosted yang punya Docker.

Tag ditentukan dari event:

| Event | Tag |
| --- | --- |
| Release `vX.Y.Z` | `X.Y.Z` dan `latest` |
| Release dengan tag di luar format `vX.Y.Z` | job gagal |
| Push branch (dan event lain) | `<branch>-<sha 7 karakter>` dan `<branch>-latest`; karakter di luar `A-Za-z0-9_.-` di nama branch diganti `-` |

| Input | Default | Keterangan |
| --- | --- | --- |
| `registry` | wajib | Host registry, mis. `registry.example.com` |
| `image` | wajib | Nama image tanpa host registry, mis. `proyek/app`; action gagal jika diawali host registry |
| `username` | wajib | Username registry |
| `password` | wajib | Password atau token registry |
| `context` | `.` | Build context |
| `file` | `''` | Path Dockerfile; kosong berarti `Dockerfile` di dalam context |
| `driver-opts` | `''` | Opsi driver buildx, mis. `network=host` untuk registry di localhost |

| Output | Keterangan |
| --- | --- |
| `tags` | Daftar tag yang di-push, dipisah koma |

Contoh workflow: staging di-build saat push ke branch `staging`, production saat release dipublikasikan.

```yaml
name: Build & push image

on:
  push:
    branches: [staging]
  release:
    types: [published]

concurrency:
  group: build-push-${{ github.ref }}
  cancel-in-progress: true

permissions:
  contents: read

jobs:
  build-push:
    runs-on: self-hosted
    environment: ${{ github.event_name == 'release' && 'production' || 'staging' }}
    steps:
      - uses: actions/checkout@v7
      # Build aplikasi (mis. Flutter web) di sini, sebelum image dibangun.
      - uses: jabardigitalservice/aegis/common/docker-build-push@v1
        with:
          registry: registry.example.com
          image: <proyek>/<image>
          username: ${{ secrets.HARBOR_USERNAME }}
          password: ${{ secrets.HARBOR_PASSWORD }}
```

### common/telegram-notify

Mengirim notifikasi deploy ke chat atau topik Telegram lewat [`appleboy/telegram-action`](https://github.com/appleboy/telegram-action), dengan format HTML tetap:

```
Update to <environment>!!!
<actor> has updated <service>.

See update: https://github.com/<repo>/commit/<sha 7 karakter>
```

Environment default-nya `production` saat release dan nama branch saat push. Environment, actor, dan nama service di-escape untuk HTML. Step gagal jika Telegram menolak pesan (mis. token atau chat ID salah). Action ini berjalan sebagai container Docker, jadi butuh runner Linux yang punya Docker.

| Input | Default | Keterangan |
| --- | --- | --- |
| `token` | wajib | Token bot Telegram |
| `to` | wajib | Chat ID tujuan |
| `service` | wajib | Nama service di pesan, mis. `REALTIME services` |
| `topic-id` | `''` | ID topik (`message_thread_id`) di grup forum |
| `environment` | `''` | Environment di pesan; kosong berarti `production` saat release atau nama branch saat push |

```yaml
- uses: jabardigitalservice/aegis/common/telegram-notify@v1
  with:
    token: ${{ secrets.TELEGRAM_TOKEN }}
    to: ${{ secrets.TELEGRAM_TO }}
    topic-id: ${{ secrets.TELEGRAM_TOPIC_ID }}
    service: REALTIME services
```

### deploy/deploy-fe

Gabungan `fe/setup-node-cache` dan `common/docker-build-push` dalam satu step: menyiapkan Node dan dependency, menjalankan script build dengan package manager proyek (`npm run build` atau `pnpm run build`), lalu membangun dan mem-push image. Dockerfile proyek bertugas menyalin hasil build ke image. Aturan tag sama dengan `common/docker-build-push`.

Env yang dibutuhkan saat build (mis. `VITE_API_URL`) diberikan lewat `env:` di step ini. Action di dalamnya dipanggil pada versi yang sama dengan `deploy-fe` itu sendiri.

Bila `telegram-token` diisi, `deploy-fe` mengirim notifikasi deploy lewat [`common/telegram-notify`](#commontelegram-notify) setelah image berhasil di-push, dengan format dan aturan environment action itu. `telegram-to` wajib bila `telegram-token` diisi (dicek sebelum build), dan notifikasi butuh runner Linux dengan Docker. Tanpa `telegram-token`, notifikasi dilewati.

| Input | Default | Keterangan |
| --- | --- | --- |
| `registry` | wajib | Host registry, mis. `registry.example.com` |
| `image` | wajib | Nama image tanpa host registry, mis. `proyek/app` |
| `username` | wajib | Username registry |
| `password` | wajib | Password atau token registry |
| `node-version` | `lts/*` | Versi Node.js |
| `working-directory` | `.` | Folder yang berisi `package.json` dan lockfile |
| `build-script` | `build` | Nama script build di `package.json` |
| `context` | `''` | Build context Docker; kosong berarti `working-directory` |
| `file` | `''` | Path Dockerfile; kosong berarti `Dockerfile` di dalam context |
| `driver-opts` | `''` | Opsi driver buildx |
| `telegram-token` | `''` | Token bot Telegram; kosong berarti tanpa notifikasi |
| `telegram-to` | `''` | Chat ID Telegram tujuan |
| `telegram-topic-id` | `''` | ID topik di grup forum; kosong untuk chat biasa |
| `telegram-service` | `''` | Nama service di pesan; kosong berarti nama repo |

| Output | Keterangan |
| --- | --- |
| `tags` | Daftar tag yang di-push, dipisah koma |
| `cache-hit` | `true` jika cache dependency ditemukan |

Contoh Dockerfile yang menyajikan hasil build `dist/` dengan nginx:

```dockerfile
FROM nginx:1.31-alpine
COPY dist/ /usr/share/nginx/html/
```

Contoh workflow: staging saat push ke branch `staging`, production saat release dipublikasikan.

```yaml
name: Deploy FE

on:
  push:
    branches: [staging]
  release:
    types: [published]

concurrency:
  group: deploy-fe-${{ github.ref }}
  cancel-in-progress: true

permissions:
  contents: read

jobs:
  deploy:
    runs-on: self-hosted
    environment: ${{ github.event_name == 'release' && 'production' || 'staging' }}
    steps:
      - uses: actions/checkout@v7
      - uses: jabardigitalservice/aegis/deploy/deploy-fe@v1
        env:
          VITE_API_URL: ${{ vars.API_URL }}
        with:
          registry: registry.example.com
          image: <proyek>/<image>
          username: ${{ secrets.HARBOR_USERNAME }}
          password: ${{ secrets.HARBOR_PASSWORD }}
          node-version: 22
          telegram-token: ${{ secrets.TELEGRAM_TOKEN }}
          telegram-to: ${{ secrets.TELEGRAM_TO }}
          telegram-topic-id: ${{ secrets.TELEGRAM_TOPIC_ID }}
```

## Menambah action baru

1. Buat folder `<domain>/<nama-action>/` berisi `action.yml` dengan `name`, `description`, serta deskripsi tiap input dan output.
2. Tambah job uji `test-<domain>-<nama-action>` di `.github/workflows/validate-actions.yml` yang menjalankan action itu terhadap proyek contoh di `tests/fixtures/`.
3. Logika shell yang bercabang taruh di script `.sh` di folder action, dengan tes di `tests/<domain>/<nama-action>/` yang dijalankan job uji. Semua file `.sh` dicek shellcheck di CI.
4. Pin action pihak ketiga (di luar `actions/*`) ke SHA commit, dengan komentar versinya, mis. `pnpm/action-setup@<sha>  # v6.1.1`. Action Aegis lain dipanggil lewat `jabardigitalservice/aegis/<domain>/<action>@vX.Y.Z  # x-release-please-version` (path lokal di composite action menunjuk ke repo pemakai), dan file `action.yml`-nya didaftarkan di `extra-files` pada `release-please-config.json` agar versinya ikut naik saat rilis.
5. Tambah bagian di README ini: fungsi, tabel input/output, dan contoh pemakaian.
6. Tambah action ke indeks di `skills/aegis/SKILL.md` (kapan dipakai, input wajib, hal yang tidak terlihat di `action.yml`), `version` di `.claude-plugin/plugin.json` naik otomatis saat rilis, sehingga pemakai plugin mendapat indeks baru.

Setiap PR menjalankan yamllint, actionlint, cek domain internal, dan semua job uji. Contoh host di dokumentasi dan input memakai `registry.example.com`, bukan domain internal.

## Rilis

Rilis diatur [release-please](https://github.com/googleapis/release-please) lewat workflow `.github/workflows/release-please.yml`:

1. Tulis commit (atau judul PR, jika squash merge) ke `main` dengan format [Conventional Commits](https://www.conventionalcommits.org/): `fix:` menaikkan patch, `feat:` menaikkan minor, `feat!:` atau footer `BREAKING CHANGE:` menaikkan major.
2. Setiap push ke `main`, release-please membuka atau memperbarui PR rilis berisi versi berikutnya, `CHANGELOG.md`, dan `version` di `.claude-plugin/plugin.json`.
3. Merge PR rilis: tag `vX.Y.Z` dan GitHub Release dibuat, lalu tag major `vX` dipindah ke commit yang sama. Pemakai `@vX` langsung mendapat rilis ini.

Rilis pertama adalah `v1.0.0`. Tag pre-release (mis. `v1.3.0-rc.1`) dan tag di luar format `vX.Y.Z` tidak memindahkan tag major. Buat rilis lewat PR rilis; release yang dibuat manual dari halaman Releases tidak memindahkan tag major.

Persiapan sekali di repo: aktifkan **Allow GitHub Actions to create and approve pull requests** di Settings → Actions → General, agar release-please bisa membuka PR rilis.
