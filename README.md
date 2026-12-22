<p align="center"><img src="assets/logo.png" alt="Aegis: composite workflows for GitHub Actions CI/CD" width="240"></p>

# Aegis

Aegis provides reusable steps for GitHub Actions workflows that build and deploy software (CI/CD). These steps are called composite actions. Aegis groups them by purpose.

## Usage

Call an action with its folder path and the major version tag:

```yaml
- uses: jabardigitalservice/aegis/fe/setup-node-cache@v3
```

`@v3` always points to the latest `v3.x.y` release. If you need a fixed version of the action, use a full tag such as `@v3.0.1` or a commit SHA (the ID of a Git commit). The older major tags `v1` and `v2` no longer move.

If you move from `v2`: `deploy/update-image-tag` now writes to the `master` branch of the manifest repository by default. If that repository uses `main`, set `branch: main`.

## Use with an AI agent

The `aegis` skill (`skills/aegis/SKILL.md`) tells an AI agent how to use Aegis actions in workflows for another repository. The skill lets the agent reuse the steps in those actions. Aegis is private, so each installation method below needs Git access to `jabardigitalservice/aegis` through SSH or `gh auth login`.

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

To update in Claude Code, run `claude plugin marketplace update aegis`, then `claude plugin update aegis@aegis`. In other agents, run the install command again.

In Claude Code, the plugin content comes from the major tag of the latest release, not from `main`. The marketplace names that tag, so a new major version reaches you only after Claude Code refreshes the marketplace. If Claude Code says that it couldn't refresh the marketplace and the plugin stays at an old version, add the marketplace again:

```bash
claude plugin marketplace remove aegis
claude plugin marketplace add jabardigitalservice/aegis
claude plugin install aegis@aegis
```

The skill and the actions always have the same version. An index entry for a new action reaches users with the next release. Other agents read the default branch, so their skill can name an action that is not released yet.

## Dependency vulnerability scan

The reusable OSV-Scanner workflow checks the calling repository's supported dependency manifests and lockfiles for known vulnerabilities. On a pull request, it reports findings introduced by the change. A scheduled or manual run reports all findings on the scanned ref. This is software composition analysis (SCA). Use a separate SAST check for vulnerabilities in application source code.

After the Aegis release that includes this workflow, add the following workflow to an application repository that has a committed lockfile. The schedule runs every Monday at 12:30 UTC on the application's default branch. The Aegis skill generates the same template with `$aegis osv-scanner`.

Aegis is private. In Aegis **Settings → Actions → General → Access**, allow the private application repository to use Aegis workflows. If the application repository restricts which actions and workflows can run, its policy must allow Aegis and Google's OSV-Scanner workflows. [GitHub's reusable workflow access rules](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations#access-to-reusable-workflows)

```yaml
name: Dependency vulnerability scan

on:
  schedule:
    - cron: '30 12 * * 1'

jobs:
  dependency-scan:
    permissions:
      actions: read
      contents: read
      security-events: write
    uses: jabardigitalservice/aegis/.github/workflows/dependency-scan.yml@v3
```

Add `workflow_dispatch:` under `on` to enable on-demand full scans, or add `pull_request:` to report new findings on pull requests. The scan fails its check on findings. Open the run under **Actions** and inspect the scanner job for details. GitHub only blocks merging if you make the pull request scan a required status check. Leave it optional during the pilot.

The workflow leaves GitHub Code Scanning uploads disabled. Download the SARIF report from the run's artifacts, including on private repositories without GitHub Code Security. Google's reusable workflows declare `security-events: write`, so callers must grant it even with Code Scanning upload disabled. Start with human-authored pull requests from branches in the same repository. Runs triggered by forks or Dependabot can receive a read-only token and may fail to start the scan. [GitHub's Dependabot permissions](https://docs.github.com/en/code-security/reference/supply-chain-security/troubleshoot-dependabot/dependabot-on-actions)

## Actions

| Action | Purpose |
| --- | --- |
| [`fe/setup-node-cache`](#fesetup-node-cache) | Sets up Node.js and the dependency cache, then installs from the lockfile |
| [`common/docker-build-push`](#commondocker-build-push) | Builds a Docker image with a layer cache, then pushes all tags to the registry |
| [`common/osv-scan-sbom`](#commonosv-scan-sbom) | Scans an SBOM for known dependency vulnerabilities before publishing |
| [`common/telegram-notify`](#commontelegram-notify) | Sends a JSA-format deployment notification to Telegram |
| [`common/vault-inject-secrets`](#commonvault-inject-secrets) | Reads secrets from HashiCorp Vault with a GitHub OIDC login and exports them as environment variables |
| [`deploy/deploy-fe`](#deploydeploy-fe) | Sets up Node, builds the frontend, builds and pushes the image, and optionally sends a Telegram notification, in one step |
| [`deploy/update-image-tag`](#deployupdate-image-tag) | Sets the image tag in a YAML file of a manifest repository, then commits and pushes with a deploy key |

### common/osv-scan-sbom

Run this step after an earlier step generates a software bill of materials (SBOM) in the same job. OSV-Scanner checks the packages in that file against the OSV database and writes findings to the job log. Findings, an unreadable SBOM, or a scanner error fail the step. A later image push runs only if the scan succeeds under GitHub's default step conditions.

| Input | Required | Description |
| --- | --- | --- |
| `sbom` | Yes | Path relative to the job workspace. Use CycloneDX JSON (`*.cdx.json` or `bom.json`) or SPDX JSON (`*.spdx.json`) with Package URLs. |

Use a Linux runner with Docker and network access to GitHub Container Registry and the OSV API. The step has no outputs and needs no GitHub security permissions.

```yaml
- uses: jabardigitalservice/aegis/common/osv-scan-sbom@v3
  with:
    sbom: build/app.cdx.json
```

Use a release that includes this action. To compare pull requests or run a scheduled scan, use the [dependency vulnerability scan workflow](#dependency-vulnerability-scan).

### fe/setup-node-cache

The action uses the lockfile, which records dependency versions, to choose the package manager. It uses pnpm for `pnpm-lock.yaml` and npm for `package-lock.json`. It sets up Node.js, restores the saved dependencies from the cache, and then runs `pnpm install --frozen-lockfile` or `npm ci`.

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
  - uses: jabardigitalservice/aegis/fe/setup-node-cache@v3
    with:
      node-version: 22
  - run: npm test
```

### common/docker-build-push

The action builds an image from a Dockerfile, keeps the layer cache in the registry (`<registry>/<image>:buildcache`), then pushes all tags. It always pulls the base image again. The action loads the image into Docker on the runner before it pushes the image. If the build fails, the action does not push any tags. You can use the action on a self-hosted runner that has Docker.

The workflow event determines which tags the action uses.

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

In this example, a push to the `staging` branch builds the staging image. A published release builds the production image.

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
      - uses: jabardigitalservice/aegis/common/docker-build-push@v3
        with:
          registry: registry.example.com
          image: <project>/<image>
          username: ${{ secrets.HARBOR_USERNAME }}
          password: ${{ secrets.HARBOR_PASSWORD }}
```

### common/telegram-notify

The action sends a deployment notification to a Telegram chat or topic with [`appleboy/telegram-action`](https://github.com/appleboy/telegram-action). The HTML format is fixed:

```
Update to <environment>!!!
<actor> has updated <service>.

See update: https://github.com/<repo>/commit/<7-character sha>
```

The default environment is `production` for a release and the branch name for a push. The action escapes the environment, the actor, and the service name for HTML. If Telegram rejects the message, the step fails. An incorrect token or chat ID can cause this error. The action runs as a Docker container, so it needs a Linux runner with Docker.

| Input | Default | Description |
| --- | --- | --- |
| `token` | required | Telegram bot token |
| `to` | required | Target chat ID |
| `service` | required | Service name in the message, for example `REALTIME services` |
| `topic-id` | `''` | Topic ID (`message_thread_id`) in a forum group |
| `environment` | `''` | Environment in the message. Empty means `production` for a release, or the branch name for a push |

```yaml
- uses: jabardigitalservice/aegis/common/telegram-notify@v3
  with:
    token: ${{ secrets.TELEGRAM_TOKEN }}
    to: ${{ secrets.TELEGRAM_TO }}
    topic-id: ${{ secrets.TELEGRAM_TOPIC_ID }}
    service: REALTIME services
```

### common/vault-inject-secrets

The action reads secrets from the KV v2 engine of HashiCorp Vault and exports them as environment variables for the later steps of the job. It calls [`hashicorp/vault-action`](https://github.com/hashicorp/vault-action), which masks each value in the log.

The login uses GitHub OIDC. GitHub signs a short-lived ID token for the job, and Vault uses that token to check the job's identity. The repository stores no Vault credential, so the action has no input for a Vault token. The job needs the `id-token: write` permission. A pull request from a fork does not get an ID token.

| Input | Default | Description |
| --- | --- | --- |
| `url` | required | Address of the Vault server, for example `https://vault.example.com`. Its certificate must come from a public certificate authority |
| `role` | required | Vault role that the workflow logs in with. One role serves all repositories of the organization |
| `path` | `github` | Mount of the GitHub login in Vault |
| `secrets` | required | The keys to read, one entry per line: `<path> <key> \| <ENV_NAME>` |

The path in `secrets` is the API path, with `/data/` after the mount. For the Vault secret `<organization>/web/prod` in the mount `secret`, write `secret/data/<organization>/web/prod`. The key `*` exports all keys of the path.

An entry cannot span two lines. A `;` at the end of an entry is optional. To write two entries on one line, put a `;` between them.

Each repository can read its own path, `secret/data/<organization>/<repository>/*`, and the shared path, `secret/data/<organization>/shared/*`.

Example: the database URL comes from the path of the repository. The registry credentials come from the shared path. Replace `<organization>` with the name of your GitHub organization, and `<organization-role>` with the name of its Vault role.

```yaml
jobs:
  deploy:
    runs-on: self-hosted
    permissions:
      contents: read
      id-token: write
    steps:
      - uses: actions/checkout@v7
      - uses: jabardigitalservice/aegis/common/vault-inject-secrets@v3
        with:
          url: ${{ vars.VAULT_ADDR }}
          role: <organization-role>
          secrets: |
            secret/data/${{ github.repository }}/prod DB_URL | DATABASE_URL
            secret/data/<organization>/shared/registry DOCKER_USER | DOCKER_USER
            secret/data/<organization>/shared/registry DOCKER_PASS | DOCKER_PASS
      - uses: jabardigitalservice/aegis/common/docker-build-push@v3
        with:
          registry: registry.example.com
          image: <project>/<image>
          username: ${{ env.DOCKER_USER }}
          password: ${{ env.DOCKER_PASS }}
      - run: ./migrate.sh  # A script of your project that reads DATABASE_URL.
```

Secrets are available to every later step in the job, including the install scripts of npm packages.

- Call the action immediately before the steps that need the values.
- Do not give a secret value to a frontend build. The build writes its variables, such as `VITE_API_URL`, into public files.
- With the key `*`, each person who can write to the path can also set other variables in the job, for example `LD_PRELOAD`. Name the keys one by one if other people can write to the path.
- If a path has no `/data/`, the action stops before the login and names the path.
- If Vault rejects the login, or if a path or a key does not exist, the action stops with an error and exports nothing.
- If the error is only `Response code 403 (Forbidden)`, the policy of the Vault role does not allow a path in `secrets`. Make sure that the path has no typing error, or ask a Vault administrator to add the path to the policy.
- If the error is `failed to retrieve vault token`, Vault rejected the login. With code 403, Vault has no login at the mount in `path`. With code 400, the role does not exist or its claims do not match the job.

#### Set up Vault

A Vault administrator does these steps. The Vault server must have HTTPS access to `token.actions.githubusercontent.com`, because it gets the public keys of GitHub there. In the commands, replace `<organization>` and `<organization-role>` with the same names as in the workflow.

1. Turn on the GitHub login. Do this one time for each Vault server:

   ```bash
   vault auth enable -path=github jwt
   vault write auth/github/config \
     oidc_discovery_url=https://token.actions.githubusercontent.com \
     bound_issuer=https://token.actions.githubusercontent.com
   ```

2. Make one policy for all repositories of the organization. Vault puts the name of the repository that logs in (for example `<organization>/web`) into the first path. The accessor is the ID that Vault gave to the mount `github`:

   ```bash
   accessor=$(vault read -field=accessor sys/auth/github)
   vault policy write <organization-role> - <<EOF
   path "secret/data/{{identity.entity.aliases.$accessor.metadata.repository}}/*" {
     capabilities = ["read"]
   }
   path "secret/data/<organization>/shared/*" {
     capabilities = ["read"]
   }
   EOF
   ```

3. Make one role for all repositories of the organization. `claim_mappings` gives the repository name to the policy:

   ```bash
   vault write auth/github/role/<organization-role> - <<'EOF'
   {
     "role_type": "jwt",
     "user_claim": "repository",
     "bound_audiences": ["https://github.com/<organization>"],
     "bound_claims": { "repository_owner": "<organization>" },
     "claim_mappings": { "repository": "repository" },
     "token_policies": ["<organization-role>"],
     "token_ttl": "5m",
     "token_max_ttl": "5m"
   }
   EOF
   ```

Always set `repository_owner` in `bound_claims`. GitHub signs the ID tokens of all organizations, and a workflow of any organization can request a token for any audience. Thus `bound_audiences` alone does not protect the role. Without `repository_owner`, a repository of another organization can log in and read the shared path.

Keep the token lifetime short because the action does not revoke the Vault token after the job.

> [!WARNING]
> - A job on any branch of a repository can read all paths of that repository, also `/prod`. The role does not examine the branch or the environment.
> - If the organization has a repository with the name `shared`, its own path is the shared path. All repositories can then read the secrets of that repository.

### deploy/deploy-fe

This action joins `fe/setup-node-cache` and `common/docker-build-push` in one step. It sets up Node and the dependencies, and runs the build script with the package manager of the project (`npm run build` or `pnpm run build`). Then it builds and pushes the image. The Dockerfile of the project copies the build output into the image. The tag rules are the same as for `common/docker-build-push`.

Set the environment variables that the build needs, such as `VITE_API_URL`, with `env:` on this step. The actions that `deploy-fe` calls use the same version as `deploy-fe`.

If the input or Vault supplies a Telegram token, `deploy-fe` sends a deployment notification with [`common/telegram-notify`](#commontelegram-notify) after a successful image push. The format and the environment rule are the same as for that action. If you supply a token, supply a target chat ID. The action makes sure that it has a chat ID before the build. The notification needs a Linux runner with Docker. Without a token from the input or from Vault, the action skips the notification.

| Input | Default | Description |
| --- | --- | --- |
| `registry` | required | Registry host, for example `registry.example.com` |
| `image` | required | Image name without the registry host, for example `project/app` |
| `username` | `''` | Registry username, required unless it comes from Vault |
| `password` | `''` | Registry password or token, required unless it comes from Vault |
| `vault-url` | `''` | Vault server address |
| `vault-role` | `''` | Vault role of the organization |
| `vault-secrets` | `''` | The keys to read, one entry per line, in the [format of `common/vault-inject-secrets`](#commonvault-inject-secrets) |
| `node-version` | `lts/*` | Node.js version |
| `working-directory` | `.` | Folder that contains `package.json` and the lockfile |
| `build-script` | `build` | Name of the build script in `package.json` |
| `context` | `''` | Docker build context. Empty means `working-directory` |
| `file` | `''` | Path of the Dockerfile. Empty means the `Dockerfile` in the context |
| `driver-opts` | `''` | Options for the buildx driver |
| `telegram-token` | `''` | Telegram bot token. Without a token from this input or from Vault, the action sends no notification |
| `telegram-to` | `''` | Target Telegram chat ID. Required with a Telegram token, unless it comes from Vault |
| `telegram-topic-id` | `''` | Topic ID in a forum group. Empty means a normal chat |
| `telegram-service` | `''` | Service name in the message. Empty means the repository name |

| Output | Description |
| --- | --- |
| `tags` | The pushed tags, comma-separated |
| `cache-hit` | `true` for a dependency cache hit |

#### Optional Vault login

Set all three Vault inputs together and grant the job `contents: read` and `id-token: write`. Follow [Set up Vault](#set-up-vault) for the GitHub login. The login uses the mount `github`. Without these inputs the action skips Vault. In the example, replace `<organization>` with the name of your GitHub organization, and `<organization-role>` with the name of its Vault role.

```yaml
- uses: jabardigitalservice/aegis/deploy/deploy-fe@v3
  with:
    registry: registry.example.com
    image: project/web
    vault-url: ${{ vars.VAULT_ADDR }}
    vault-role: <organization-role>
    vault-secrets: |
      secret/data/<organization>/shared/registry DOCKER_USER | AEGIS_REGISTRY_USERNAME
      secret/data/<organization>/shared/registry DOCKER_PASS | AEGIS_REGISTRY_PASSWORD
      secret/data/${{ github.repository }}/prod TELEGRAM_TOKEN | AEGIS_TELEGRAM_TOKEN
      secret/data/${{ github.repository }}/prod TELEGRAM_TO | AEGIS_TELEGRAM_TO
```

For the credentials, use the exact names in the example. The key `*` does not set these credentials, so write one entry for each. If an input has a value, the action uses the input and not the entry. To skip the notification, leave `telegram-token` empty and write no entry with the name `AEGIS_TELEGRAM_TOKEN`. The build can read the values of all entries under their names.

Vault exports values to all later job steps, including dependency installation and build scripts. Only run trusted code. Never include credentials in public frontend variables or build artifacts.

Example Dockerfile that serves the `dist/` build output with nginx:

```dockerfile
FROM nginx:1.31-alpine
COPY dist/ /usr/share/nginx/html/
```

In this example, a push to the `staging` branch deploys to staging. A published release deploys to production.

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
      - uses: jabardigitalservice/aegis/deploy/deploy-fe@v3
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

### deploy/update-image-tag

This action writes the image tag into a manifest repository. A manifest repository is a git repository that holds the deploy YAML, for example Helm values that Argo CD reads. The action clones it over SSH with a deploy key, which is an SSH key with access to one repository only. It sets one value in one YAML file, then commits and pushes directly to the branch.

The default host is gitlab.com. The clone goes into a temporary folder in the workspace, and the key goes into `RUNNER_TEMP`. The action removes the folder, the key, and its known_hosts file when it finishes or stops with an error.

The action changes only the text of that value. Comments, blank lines, indentation, and quotes in the file stay the same. If YAML reads the tag as a number (for example `1.10`), the action puts quotes around it.

If `tag` is empty, the action uses the fixed tag from [`common/docker-build-push`](#commondocker-build-push): `X.Y.Z` for a release, and `<branch>-<sha7>` for other events. It never uses `latest`. If the tag stays the same, a GitOps tool does not see a change.

Behavior:

- If the file, the path, or a single value at the path does not exist, the action stops with an error. An empty value also stops it. The file must contain one YAML document.
- The value must be a plain, single-quoted, or double-quoted value on one line. A block scalar (`|` or `>`) or an alias stops the action with an error. An anchor, a type tag, or an escape in the value also stops it. Characters that are not ASCII before the value on the same line can also stop it.
- If the value is already the tag, the action makes no commit and succeeds.
- If another pipeline pushes to the branch first, the push is rejected. The action then puts its commit on top of the latest branch and pushes again. After 3 rejected pushes, it stops with an error.
- Changes of the other pipeline on other lines stay. If the other pipeline changed the line of the value, the action stops with an error and pushes nothing. If the other pipeline removed the file, the action also stops. Git also stops on a change on a line next to the value. If the lines above the value did not change, the action then writes the tag again. If they changed, it stops. After a stop, run the workflow again to write the tag.
- If the other pipeline already wrote the same tag, the action succeeds without a commit.
- The commit author is `github-actions[bot]`. The message is `chore: update image tag to <tag> in <file>`, with the source repository and the commit SHA in the body.
- The action reads the YAML with the [`mikefarah/yq`](https://github.com/mikefarah/yq) action, which runs as a Docker container. So it needs a Linux runner with Docker. The runner does not need yq.

Add the public key as a deploy key in the manifest repository. On GitLab, select "Grant write permissions to this key". On GitHub, select "Allow write access". Put the private key in a secret of the caller repository. If `ssh-key` is empty, the action stops with an error before the clone.

The action has the published host keys of gitlab.com and github.com, and it does not use `ssh-keyscan`. If `known-hosts` has a value, the action uses only those lines, also for gitlab.com and github.com. Another host needs `known-hosts`. The action ignores the `~/.ssh/config` file of the runner and a `GIT_SSH_COMMAND` of the caller.

| Input | Default | Description |
| --- | --- | --- |
| `host` | `''` | SSH host of the git server. Empty means `gitlab.com` |
| `repository` | required | Project path on the host, with subgroups, for example `group/manifests` |
| `ssh-key` | required | Private deploy key with write access |
| `known-hosts` | `''` | Host key lines of the host. Empty means the built-in keys of gitlab.com or github.com |
| `branch` | `master` | Branch of the manifest repository. Set `branch: main` for repositories using main |
| `file` | required | Path of the YAML file, for example `apps/web/values.yaml` |
| `path` | required | yq path of the tag value, for example `.image.tag` |
| `tag` | `''` | The image tag. Empty means the immutable tag of `common/docker-build-push` |

In this example, the workflow writes the new tag to the staging values file after it pushes the image.

```yaml
      - uses: jabardigitalservice/aegis/deploy/deploy-fe@v3
        with:
          registry: registry.example.com
          image: <project>/<image>
          username: ${{ secrets.HARBOR_USERNAME }}
          password: ${{ secrets.HARBOR_PASSWORD }}
      - uses: jabardigitalservice/aegis/deploy/update-image-tag@v3
        with:
          repository: <group>/<manifests>
          ssh-key: ${{ secrets.MANIFESTS_DEPLOY_KEY }}
          file: apps/<service>/staging/values.yaml
          path: .image.tag
          # The default branch is master. If the manifest repository uses main, add: branch: main
```

## Add a new action

1. Make a folder `<domain>/<action-name>/` with an `action.yml`. Give it a `name`, a `description`, and a description for each input and output.
2. Add a test job `test-<domain>-<action-name>` in `.github/workflows/validate-actions.yml`. The job runs the action against an example project in `tests/fixtures/`.
3. Put shell logic with branches in a `.sh` script in the action folder. Put its tests in `tests/<domain>/<action-name>/`, and run them from the test job. CI runs shellcheck on all `.sh` files.
4. Pin third-party actions (other than `actions/*`) to a commit SHA with a version comment, for example `pnpm/action-setup@<sha>  # v6.1.1`.
5. Call other Aegis actions with `jabardigitalservice/aegis/<domain>/<action>@vX.Y.Z  # x-release-please-version`, because a local path in a composite action points to the caller repository. Add the `action.yml` to `extra-files` in `release-please-config.json`, so that its version increases automatically at each release.
6. Add a section to this README: the purpose, the input and output tables, and a usage example.
7. Add the action to the index in `skills/aegis/SKILL.md`: when to use it, the required inputs, and the facts that `action.yml` does not show. The `version` in `.claude-plugin/plugin.json` increases automatically at each release, so plugin users get the new index.

Write all repository content in English. This includes documentation, action descriptions, script messages, comments, test names, and commit messages. The only exception is the older entries in `CHANGELOG.md`, which keep their original language.

Each PR runs yamllint, actionlint, the internal domain check, the marketplace ref check, the skill check, the doc version check, and all test jobs. Example hosts in the documentation and inputs use `registry.example.com`, not an internal domain.

## Releases

[release-please](https://github.com/googleapis/release-please) controls the releases through the workflow `.github/workflows/release-please.yml`:

1. Write each commit to `main` (or the PR title, for a squash merge) in the [Conventional Commits](https://www.conventionalcommits.org/) format. `fix:` increases the patch version. `feat:` increases the minor version. `feat!:` or a `BREAKING CHANGE:` footer increases the major version.
2. At each push to `main`, release-please opens or updates the release PR. The PR contains the next version, `CHANGELOG.md`, and the `version` in `.claude-plugin/plugin.json`.
3. Merge the release PR. The workflow makes the `vX.Y.Z` tag and the GitHub Release, then moves the major tag `vX` to the same commit. Users of `@vX` get this release immediately.

Claude Code installs the plugin from the major tag that `.claude-plugin/marketplace.json` names. release-please does not change that `ref`, so the workflow sets it to the major tag of the next version on the release PR branch after every update of the release PR. The marketplace ref check in CI fails on `main` if the ref and the version in `.claude-plugin/plugin.json` disagree. For a new major version, also change the examples in the README and the skill on the release PR branch. The doc version check fails until you do.

The first release was `v1.0.0`. A pre-release tag (for example `v1.3.0-rc.1`) or a tag that is not `vX.Y.Z` does not move the major tag. Make releases through the release PR. A release that you make manually on the Releases page does not move the major tag.

To set up the repository, go to Settings → Actions → General and turn on "Allow GitHub Actions to create and approve pull requests". release-please needs this setting to open the release PR.
