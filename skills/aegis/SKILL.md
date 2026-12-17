---
name: aegis
<<<<<<< HEAD
description: Aegis provides reusable GitHub Actions steps and workflows for CI/CD. Use them when writing or updating a jabardigitalservice workflow, setting up OSV-Scanner dependency scans, or responding to a request for Aegis by name.
=======
description: Use Aegis composite actions to write or update GitHub Actions CI/CD workflows for jabardigitalservice repositories. Use when the user asks for Aegis by name or requests dummy values, sample inputs, or example YAML for one or all Aegis actions.
>>>>>>> origin/main
---

# Aegis

Each workflow step that the index below covers calls an Aegis action. All jabardigitalservice repositories then share one tested implementation.

<<<<<<< HEAD
## OSV-Scanner workflow

For `$aegis osv-scanner` or a request for an OSV-Scanner dependency scan, use the [OSV-Scanner template](assets/osv-scanner.yml). Copy it to `.github/workflows/dependency-scan.yml` in the application repository when the user asks for a workflow file. The default trigger runs a full dependency scan every Monday at 12:30 UTC. Change the cron expression, or add pull request or manual triggers, when requested.

Apply the version policy below to the reusable workflow reference. Use `common/osv-scan-sbom` in an existing job when the caller needs to scan an SBOM generated earlier in that job.
=======
## Dummy values

For `$aegis dummy-values` or a request for dummy inputs or example YAML, use [Dummy input examples](references/dummy-values.md). Show one labeled YAML step per requested action. If the user names no action or asks for every action, cover the entire index. Include optional inputs when requested and show dependent input groups together. If an action or input has no example, check its `action.yml` and generate a dummy value in the format it expects.

Use the examples as documentation snippets by default. Use synthetic names, reserved `.example` hosts, and dummy `secrets.*` or `vars.*` references. Keep the GitHub references in the update-image-tag template. Generate these values without requesting real configuration, including for Vault and GitOps. If the user asks for a workflow file with dummy values, disable the example job with `if: ${{ false }}` and identify the values to replace before enabling it.
>>>>>>> origin/main

## Steps

1. Match. Read [Action routing](references/action-routing.md) to resolve an explicit mode such as `$aegis deploy-fe`, select actions from the workflow context, or offer mode choices when the request lacks context. Then read the selected entries in the action index. When each workflow step has an action or is marked as a normal step, this step is done.
2. Select the version. Use one version form for all Aegis actions in the workflow:

   - `@v2`: the default. It always points to the latest `v2.x.y` release.
   - `@vX.Y.Z`, the full tag of the latest release: if the user needs a build that does not change (for example a production workflow) or asks for a pinned version, use this form. A full Aegis tag stays on its release commit. Only the major tag `v2` moves.
   - `@<sha>  # vX.Y.Z`: if the user or the policy of the caller repository requires a SHA pin, use this form.

   For a full tag or SHA pin, find the latest stable release tag. Run the filter only after a successful SSH lookup:

   ```bash
   tags=$(git ls-remote --tags --refs --sort=-version:refname \
     git@github.com:jabardigitalservice/aegis.git 'refs/tags/v*.*.*') &&
     printf '%s\n' "$tags" | awk '$2 ~ /^refs\/tags\/v[0-9]+\.[0-9]+\.[0-9]+$/ { print substr($2, 11); exit }'
   ```

   If the SSH lookup fails or returns no matching tag, try `gh api repos/jabardigitalservice/aegis/releases/latest --jq .tag_name` and check that it returns a stable `vX.Y.Z` tag. For a SHA pin, resolve that tag to a commit with `gh api repos/jabardigitalservice/aegis/commits/<tag> --jq .sha`. If `gh` is unavailable, query the exact tag and its peeled ref with `git ls-remote --tags git@github.com:jabardigitalservice/aegis.git 'refs/tags/<tag>' 'refs/tags/<tag>^{}'`. Use the peeled SHA for an annotated tag or the direct SHA for a lightweight tag.

   If you cannot verify the required tag or commit SHA, leave the pin unresolved and tell the user what could not be verified. Use `@v2` only when a moving ref is acceptable. This step is done when every Aegis `uses` line has the same ref and that ref satisfies the requested version policy.
3. Write the step. Use `uses: jabardigitalservice/aegis/<domain>/<action>@<version>`, set each required input from the index, and take credentials from `secrets.*`. If the user keeps them in Vault, use `common/vault-inject-secrets` and `env.*` instead. Write the trigger, `concurrency`, `environment`, and `permissions` in the workflow, because a composite action cannot set them. When each required input in the index has a value, this step is done.
4. Optional inputs. The index does not list all inputs, for example the Dockerfile path or the Node version. If you need such an input, read the action's `action.yml` at the same ref as the workflow's `uses` line. It is the source of truth for all inputs.

   - Fetch it with `gh api 'repos/jabardigitalservice/aegis/contents/<domain>/<action>/action.yml?ref=<ref>' --jq .content | base64 -d`. Here `<ref>` is `v2`, the full tag, or the SHA from step 2 (without the version comment).
   - Use the plugin's bundled `../../<domain>/<action>/action.yml` only if you can verify that it comes from the commit the selected ref resolves to. The bundle reflects the last plugin install or update, and `v2` may have moved since then.

   If you cannot read the file, use only the inputs in the index. Tell the user that you did not look up the other inputs.

## Action index

### `fe/setup-node-cache`

If a Node project (npm or pnpm) needs Node.js and a dependency install with a cache, use this action.

- Required inputs: none. Optional: `node-version` (default `lts/*`), `working-directory` (default `.`).
- The action finds the package manager from the lockfile. A pnpm project must have the `packageManager` field in `package.json`.

### `common/osv-scan-sbom`

Use this step to scan an SBOM generated earlier in the same job for known dependency vulnerabilities. Place it before the publish step to gate publishing on a successful scan.

- Required input: `sbom` (workspace-relative path to CycloneDX JSON or SPDX JSON with Package URLs, for example `build/app.cdx.json`).
- Use a Linux runner with Docker. Findings and scanner errors fail the step and appear in the job log.

### `common/docker-build-push`

Use it to build an image from a Dockerfile and push it to a registry.

- Required inputs: `registry` (host, for example `registry.example.com`), `image` (without the host, for example `project/app`), `username`, `password`.
- Tags from the event: a release `vX.Y.Z` gives `X.Y.Z` and `latest`. A branch push and other events give `<branch>-<sha7>` and `<branch>-latest`.
- Run the application build (for example `flutter build web`) as a step before this action.

### `common/telegram-notify`

If the workflow sends a deploy notification to Telegram, use this action. It is usually the last step after a successful deploy.

- Required inputs: `token`, `to` (chat ID), `service` (service name in the message). Optional: `topic-id` (forum group), `environment` (default `production` for a release, the branch name for a push).
- The message text has the fixed JSA format (environment, actor, service, commit link). No input changes the text.
- It needs a Linux runner with Docker.

### `common/vault-inject-secrets`

If a workflow reads secrets from HashiCorp Vault (KV v2), use this action. Put it immediately before the steps that need the values.

- For a runnable workflow, ask for any missing Vault address, role, paths, or keys before writing it. Use the dummy-values mode for examples.
- Required inputs: `url` (from a variable, for example `${{ vars.VAULT_ADDR }}`), `role`, `secrets` (one entry per line, without `;`: `secret/data/${{ github.repository }}/prod DB_URL | DATABASE_URL`). Optional: `path`, the mount of the GitHub login (default `github`).
- The path has `/data/` after the mount. If the user gives `secret/<organization>/web/prod`, write `secret/data/<organization>/web/prod`.
- One Vault role serves all repositories of the organization. A repository can read only its own path `secret/data/${{ github.repository }}/*` and the shared path `secret/data/<organization>/shared/*`, for example for registry credentials.
- The job needs `permissions` with `contents: read` and `id-token: write`.
- The login uses GitHub OIDC only. There is no input for a Vault token, so do not add a `VAULT_TOKEN` secret.
- The action has no outputs. Later steps read the values as environment variables. For the input of another action, write `${{ env.DOCKER_PASS }}`.
- If Vault has no GitHub login yet, send the user to "Set up Vault" in the Aegis README.

### `deploy/deploy-fe`

If a Node frontend project (npm or pnpm) is built, packed into an image, and pushed, use this action. It is one step that replaces `fe/setup-node-cache`, a build step, and `common/docker-build-push`. If you need other steps (lint, tests) after the install, use those two actions separately.

- Required inputs: `registry` (host), `image` (without the host, for example `project/app`), `username`, `password` (credentials can come from Vault). Optional: `build-script` (default `build`), `working-directory` (default `.`, also the Docker build context).
- For built-in Vault login, grant the job `id-token: write` and `contents: read`. Set `vault-url`, `vault-role`, and `vault-secrets` together. `vault-role` is the Vault role of the organization. `vault-secrets` has the same format as `secrets` of `common/vault-inject-secrets`: one entry per line, without `;`. For the credentials, write one entry for each with the exact names `AEGIS_REGISTRY_USERNAME`, `AEGIS_REGISTRY_PASSWORD`, and optionally `AEGIS_TELEGRAM_TOKEN` and `AEGIS_TELEGRAM_TO`. The key `*` does not set them. If an input has a value, the action uses the input and not the entry. Install and build scripts can read the values of all entries. Keep secrets out of frontend assets.
- Give the build env (for example `VITE_API_URL`) with `env:` on this step.
- The Dockerfile of the project copies the build output (for example `dist/`) into the image. The tags are the same as for `common/docker-build-push`.
- Deploy notification to Telegram: set `telegram-token`, `telegram-to`, and for a forum group `telegram-topic-id`, from `secrets.*`. `telegram-service` defaults to the repository name. The notification goes out after a successful push and needs a Linux runner with Docker. Without a token from either the input or Vault, the action skips it. This notification replaces a `common/telegram-notify` step after `deploy-fe`.

### `deploy/update-image-tag`

If a workflow writes the new image tag into a manifest repository, use this action. A manifest repository is a git repository with deploy YAML that a GitOps tool such as Argo CD reads. Put the action in the same job, after the image push (`deploy/deploy-fe` or `common/docker-build-push`).

- Generate the step from the [update-image-tag template](assets/update-image-tag.yml). For a plain `$aegis update-image-tag` request without project details, return the staging template with `CHANGE-ME` intact. For a runnable workflow, replace `CHANGE-ME` with the supplied manifest directory or use the supplied full file path. Confirm that the manifest uses `.images[0].newTag` or use the project's yq path. Ask for the missing file or path if you cannot determine it from the request or repository.
- Use the template's GitHub variable and secret references unless the caller supplies different values. Configure `GITLAB_REPOSITORY_URL` with the GitLab project path, such as `group/manifests`. Set `GITLAB_DEPLOY_KEY` to the private deploy key with write access to that project.
- Required inputs: `repository` (project path with subgroups, for example `group/manifests`), `ssh-key` (deploy key from `secrets.*`), `file` (YAML file), `path` (yq path, for example `.image.tag`).
- Optional inputs: `host` (default `gitlab.com`), `known-hosts`, `branch` (default `master`), `tag`.
- If the user gives an SSH URL such as `git@gitlab.com:group/manifests.git`, write `repository: group/manifests`. If the host is not gitlab.com, also set `host`, for example `host: github.com`. For gitlab.com, leave out `host`.
- Leave out `known-hosts` for gitlab.com and github.com, because the action has their host keys. Another host needs it. Then take it from a variable, for example `${{ vars.MANIFESTS_KNOWN_HOSTS }}`, and do not write a host key from memory.
- Leave `tag` empty to use the immutable tag of `common/docker-build-push` (`X.Y.Z` or `<branch>-<sha7>`). Do not pass `latest`.
- If one workflow deploys staging on a branch push and production on a release, select the file from the event. For example, the user gives `apps/web/staging/values.yaml` and `apps/web/production/values.yaml`. Then write `file: apps/web/${{ github.event_name == 'release' && 'production' || 'staging' }}/values.yaml`.
- If the workflow sends a Telegram notification, use a `common/telegram-notify` step after this action, not the `telegram-*` inputs of `deploy/deploy-fe`. Then the message goes out after the manifest update.
- It changes one value in one file per step. For more files, add more steps.
- It needs a Linux runner with Docker, because it runs yq in a container.
