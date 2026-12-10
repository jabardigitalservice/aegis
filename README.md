<p align="center"><img src="assets/logo.png" alt="Aegis: composite workflows for GitHub Actions CI/CD" width="240"></p>

# Aegis

Aegis is a set of GitHub Actions composite actions for CI/CD, grouped by domain.

## Usage

Call an action with its folder path and the major version tag:

```yaml
- uses: jabardigitalservice/aegis/fe/setup-node-cache@v1
```

`@v1` always points to the latest `v1.x.y` release. If you need a build that does not change, pin a full tag (for example `@v1.0.0`) or a commit SHA.

## Use with an AI agent

This repository also contains the `aegis` skill (`skills/aegis/SKILL.md`). With the skill, an AI agent in another repository writes workflows that call the Aegis actions. It does not write the steps again. This repository is private. Each method below needs git access (SSH or `gh auth login`) to `jabardigitalservice/aegis`.

Claude Code, per person (Claude Code 2.1.275 or later):

```
/plugin install aegis --marketplace jabardigitalservice/aegis
```

For older versions, run `claude plugin marketplace add jabardigitalservice/aegis`, then `claude plugin install aegis@aegis`.

Claude Code, for all team members in a repository: add this to `.claude/settings.json` in that repository, then commit it.

```json
{
  "extraKnownMarketplaces": {
    "aegis": { "source": { "source": "github", "repo": "jabardigitalservice/aegis" } }
  },
  "enabledPlugins": { "aegis@aegis": true }
}
```

Codex:

```bash
codex plugin marketplace add jabardigitalservice/aegis
codex plugin add aegis@aegis
```

GitHub Copilot:

```bash
copilot plugin marketplace add jabardigitalservice/aegis
copilot plugin install aegis@aegis
```

Gemini CLI:

```bash
gemini skills install https://github.com/jabardigitalservice/aegis.git --path skills
```

Other agents (Cursor, OpenCode, Windsurf, and so on):

```bash
npx skills@latest add jabardigitalservice/aegis -a <agent>
```

To update in Claude Code, run `claude plugin update aegis@aegis`. In other agents, run the install command again.

In Claude Code, the plugin content comes from the `v1` tag, not from `main`. The skill and the actions always have the same version. An index entry for a new action reaches users with the next release. Other agents read the default branch, so their skill can name an action that is not released yet.

## Actions

| Action | Purpose |
| --- | --- |
| [`fe/setup-node-cache`](#fesetup-node-cache) | Sets up Node.js and the dependency cache, then installs from the lockfile |
| [`common/docker-build-push`](#commondocker-build-push) | Builds a Docker image with a layer cache, then pushes all tags to the registry |
| [`common/telegram-notify`](#commontelegram-notify) | Sends a JSA-format deploy notification to Telegram |
| [`deploy/deploy-fe`](#deploydeploy-fe) | Sets up Node, builds the frontend, builds and pushes the image, and optionally sends a Telegram notification, in one step |

### fe/setup-node-cache

The action finds the package manager from the lockfile (`pnpm-lock.yaml` → pnpm, `package-lock.json` → npm). It sets up Node.js, restores the dependency cache, then runs `pnpm install --frozen-lockfile` or `npm ci`.

A pnpm project must have the `packageManager` field in `package.json`, for example `"packageManager": "pnpm@10.30.1"`.

| Input | Default | Description |
| --- | --- | --- |
| `node-version` | `lts/*` | Node.js version, for example `22`, `22.11.0`, or `lts/*` |
| `working-directory` | `.` | Folder that contains `package.json` and the lockfile |

| Output | Description |
| --- | --- |
| `cache-hit` | `true` for a dependency cache hit |

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: jabardigitalservice/aegis/fe/setup-node-cache@v1
    with:
      node-version: 22
  - run: npm test
```

### common/docker-build-push

The action builds an image from a Dockerfile, keeps the layer cache in the registry (`<registry>/<image>:buildcache`), then pushes all tags. It always pulls the base image again. The image goes into the local Docker first and is pushed after that. If the build fails, no tag is pushed. You can use the action on a self-hosted runner that has Docker.

The event sets the tags:

| Event | Tags |
| --- | --- |
| Release `vX.Y.Z` | `X.Y.Z` and `latest` |
| Release with a tag that is not `vX.Y.Z` | the job fails |
| Branch push (and other events) | `<branch>-<7-character sha>` and `<branch>-latest`. Characters in the branch name other than `A-Za-z0-9_.-` become `-` |

| Input | Default | Description |
| --- | --- | --- |
| `registry` | required | Registry host, for example `registry.example.com` |
| `image` | required | Image name without the registry host, for example `project/app`. A name that starts with the registry host makes the action fail |
| `username` | required | Registry username |
| `password` | required | Registry password or token |
| `context` | `.` | Build context |
| `file` | `''` | Path of the Dockerfile. Empty means the `Dockerfile` in the context |
| `driver-opts` | `''` | Options for the buildx driver, for example `network=host` for a registry on localhost |

| Output | Description |
| --- | --- |
| `tags` | The pushed tags, comma-separated |

Example workflow: a push to the `staging` branch builds staging. A published release builds production.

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
      # Build the application (for example Flutter web) here, before the image build.
      - uses: jabardigitalservice/aegis/common/docker-build-push@v1
        with:
          registry: registry.example.com
          image: <project>/<image>
          username: ${{ secrets.HARBOR_USERNAME }}
          password: ${{ secrets.HARBOR_PASSWORD }}
```

### common/telegram-notify

The action sends a deploy notification to a Telegram chat or topic with [`appleboy/telegram-action`](https://github.com/appleboy/telegram-action). The HTML format is fixed:

```
Update to <environment>!!!
<actor> has updated <service>.

See update: https://github.com/<repo>/commit/<7-character sha>
```

The default environment is `production` for a release and the branch name for a push. The action escapes the environment, the actor, and the service name for HTML. If Telegram rejects the message (for example, for a wrong token or chat ID), the step fails. The action runs as a Docker container, so it needs a Linux runner with Docker.

| Input | Default | Description |
| --- | --- | --- |
| `token` | required | Telegram bot token |
| `to` | required | Target chat ID |
| `service` | required | Service name in the message, for example `REALTIME services` |
| `topic-id` | `''` | Topic ID (`message_thread_id`) in a forum group |
| `environment` | `''` | Environment in the message. Empty means `production` for a release, or the branch name for a push |

```yaml
- uses: jabardigitalservice/aegis/common/telegram-notify@v1
  with:
    token: ${{ secrets.TELEGRAM_TOKEN }}
    to: ${{ secrets.TELEGRAM_TO }}
    topic-id: ${{ secrets.TELEGRAM_TOPIC_ID }}
    service: REALTIME services
```

### deploy/deploy-fe

This action joins `fe/setup-node-cache` and `common/docker-build-push` in one step. It sets up Node and the dependencies, and runs the build script with the package manager of the project (`npm run build` or `pnpm run build`). Then it builds and pushes the image. The Dockerfile of the project copies the build output into the image. The tag rules are the same as for `common/docker-build-push`.

Give the env that the build needs (for example `VITE_API_URL`) with `env:` on this step. The actions inside are called at the same version as `deploy-fe`.

If `telegram-token` has a value, `deploy-fe` sends a deploy notification with [`common/telegram-notify`](#commontelegram-notify) after a successful image push. The format and the environment rule are the same as for that action. If `telegram-token` has a value, `telegram-to` is required, and the action examines it before the build. The notification needs a Linux runner with Docker. Without `telegram-token`, the action skips the notification.

| Input | Default | Description |
| --- | --- | --- |
| `registry` | required | Registry host, for example `registry.example.com` |
| `image` | required | Image name without the registry host, for example `project/app` |
| `username` | required | Registry username |
| `password` | required | Registry password or token |
| `node-version` | `lts/*` | Node.js version |
| `working-directory` | `.` | Folder that contains `package.json` and the lockfile |
| `build-script` | `build` | Name of the build script in `package.json` |
| `context` | `''` | Docker build context. Empty means `working-directory` |
| `file` | `''` | Path of the Dockerfile. Empty means the `Dockerfile` in the context |
| `driver-opts` | `''` | Options for the buildx driver |
| `telegram-token` | `''` | Telegram bot token. Empty means no notification |
| `telegram-to` | `''` | Target Telegram chat ID |
| `telegram-topic-id` | `''` | Topic ID in a forum group. Empty means a normal chat |
| `telegram-service` | `''` | Service name in the message. Empty means the repository name |

| Output | Description |
| --- | --- |
| `tags` | The pushed tags, comma-separated |
| `cache-hit` | `true` for a dependency cache hit |

Example Dockerfile that serves the `dist/` build output with nginx:

```dockerfile
FROM nginx:1.31-alpine
COPY dist/ /usr/share/nginx/html/
```

Example workflow: a push to the `staging` branch deploys staging. A published release deploys production.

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
          image: <project>/<image>
          username: ${{ secrets.HARBOR_USERNAME }}
          password: ${{ secrets.HARBOR_PASSWORD }}
          node-version: 22
          telegram-token: ${{ secrets.TELEGRAM_TOKEN }}
          telegram-to: ${{ secrets.TELEGRAM_TO }}
          telegram-topic-id: ${{ secrets.TELEGRAM_TOPIC_ID }}
```

## Add a new action

1. Make a folder `<domain>/<action-name>/` with an `action.yml`. Give it a `name`, a `description`, and a description for each input and output.
2. Add a test job `test-<domain>-<action-name>` in `.github/workflows/validate-actions.yml`. The job runs the action against an example project in `tests/fixtures/`.
3. Put shell logic with branches in a `.sh` script in the action folder. Put its tests in `tests/<domain>/<action-name>/`, and run them from the test job. CI runs shellcheck on all `.sh` files.
4. Pin third-party actions (other than `actions/*`) to a commit SHA with a version comment, for example `pnpm/action-setup@<sha>  # v6.1.1`.
5. Call other Aegis actions with `jabardigitalservice/aegis/<domain>/<action>@vX.Y.Z  # x-release-please-version`, because a local path in a composite action points to the caller repository. Add the `action.yml` to `extra-files` in `release-please-config.json`, so that its version increases automatically at each release.
6. Add a section to this README: the purpose, the input and output tables, and a usage example.
7. Add the action to the index in `skills/aegis/SKILL.md`: when to use it, the required inputs, and the facts that `action.yml` does not show. The `version` in `.claude-plugin/plugin.json` increases automatically at each release, so plugin users get the new index.

Write all repository content in English: documentation, action descriptions, script messages, comments, test names, and commit messages. The only exception is the older entries in `CHANGELOG.md`, which keep their original language.

Each PR runs yamllint, actionlint, the internal domain check, and all test jobs. Example hosts in the documentation and inputs use `registry.example.com`, not an internal domain.

## Releases

[release-please](https://github.com/googleapis/release-please) controls the releases through the workflow `.github/workflows/release-please.yml`:

1. Write each commit to `main` (or the PR title, for a squash merge) in the [Conventional Commits](https://www.conventionalcommits.org/) format. `fix:` increases the patch version. `feat:` increases the minor version. `feat!:` or a `BREAKING CHANGE:` footer increases the major version.
2. At each push to `main`, release-please opens or updates the release PR. The PR contains the next version, `CHANGELOG.md`, and the `version` in `.claude-plugin/plugin.json`.
3. Merge the release PR. The workflow makes the `vX.Y.Z` tag and the GitHub Release, then moves the major tag `vX` to the same commit. Users of `@vX` get this release immediately.

The first release was `v1.0.0`. A pre-release tag (for example `v1.3.0-rc.1`) or a tag that is not `vX.Y.Z` does not move the major tag. Make releases through the release PR. A release that you make manually on the Releases page does not move the major tag.

One-time setup in the repository: in Settings → Actions → General, turn on "Allow GitHub Actions to create and approve pull requests". release-please needs this setting to open the release PR.
