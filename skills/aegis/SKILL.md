---
name: aegis
description: Aegis composite actions for GitHub Actions workflows. Use when you write a CI/CD workflow.
---

# Aegis

Each workflow step that the index below covers calls an Aegis action. All jabardigitalservice repositories then share one tested implementation.

## Steps

1. Match. Map each workflow step that you need to the action index. Write a step that matches no action as a normal step. When each workflow step has an action or is marked as a normal step, this step is done.
2. Select the version. Use one version form for all Aegis actions in the workflow:

   - `@v2`: the default. It always points to the latest `v2.x.y` release.
   - `@vX.Y.Z`, the full tag of the latest release: if the user needs a build that does not change (for example a production workflow) or asks for a pinned version, use this form. A full Aegis tag stays on its release commit. Only the major tag `v2` moves.
   - `@<sha>  # vX.Y.Z`: if the user or the policy of the caller repository requires a SHA pin, use this form.

   The last two forms need the tag and the commit SHA of the latest release. Get them from the output line of this command. Column 1 is the SHA, column 2 is the tag, and pre-releases are filtered out:

   ```bash
   git ls-remote --tags --refs --sort=-version:refname git@github.com:jabardigitalservice/aegis.git 'refs/tags/v*.*.*' | grep -E 'refs/tags/v[0-9]+\.[0-9]+\.[0-9]+$' | head -1
   ```

   If the command fails (for example, without an SSH key), use `gh`. Get the tag from `gh api repos/jabardigitalservice/aegis/releases/latest --jq .tag_name`, then the SHA from `gh api repos/jabardigitalservice/aegis/commits/<tag> --jq .sha`. If both fail, use `@v2` and tell the user that you did not look up the full version. A pin request gets a full tag or a SHA. When the version form matches what the user needs and each Aegis `uses` has the same version, this step is done.
3. Write the step. Use `uses: jabardigitalservice/aegis/<domain>/<action>@<version>`, set each required input from the index, and take credentials from `secrets.*`. If the user keeps them in Vault, use `common/vault-inject-secrets` and `env.*` instead. Write the trigger, `concurrency`, `environment`, and `permissions` in the workflow, because a composite action cannot set them. When each required input in the index has a value, this step is done.
4. Optional inputs. The index does not list all inputs, for example the Dockerfile path or the Node version. If you need such an input, read the `action.yml` of that action. It is the source of truth for all inputs:

   - If this skill is installed as a plugin: `../../<domain>/<action>/action.yml` from the folder of this skill. It contains the `v2` release from the last plugin install or update.
   - In other cases: `gh api 'repos/jabardigitalservice/aegis/contents/<domain>/<action>/action.yml?ref=<ref>' --jq .content | base64 -d`. Here `<ref>` is `v2`, the full tag, or the SHA from step 2 (without the version comment).

   If you cannot read the file, use only the inputs in the index. Tell the user that you did not look up the other inputs.

## Action index

### `fe/setup-node-cache`

If a Node project (npm or pnpm) needs Node.js and a dependency install with a cache, use this action.

- Required inputs: none. Optional: `node-version` (default `lts/*`), `working-directory` (default `.`).
- The action finds the package manager from the lockfile. A pnpm project must have the `packageManager` field in `package.json`.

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

- Only the user knows the Vault address, the role, the paths, and the keys. If the request does not give them, ask for them before you write the workflow. Do not write a placeholder or a guessed value.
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

- Only the user knows the manifest repository, the YAML file, and the yq path. If the request does not give all three, ask for them before you write the workflow. Do not write a placeholder or a guessed value.
- Required inputs: `repository` (project path with subgroups, for example `group/manifests`), `ssh-key` (deploy key from `secrets.*`), `file` (YAML file), `path` (yq path, for example `.image.tag`).
- Optional inputs: `host` (default `gitlab.com`), `known-hosts`, `branch` (default `main`), `tag`.
- If the user gives an SSH URL such as `git@gitlab.com:group/manifests.git`, write `repository: group/manifests`. If the host is not gitlab.com, also set `host`, for example `host: github.com`. For gitlab.com, leave out `host`.
- Leave out `known-hosts` for gitlab.com and github.com, because the action has their host keys. Another host needs it. Then take it from a variable, for example `${{ vars.MANIFESTS_KNOWN_HOSTS }}`, and do not write a host key from memory.
- Leave `tag` empty to use the immutable tag of `common/docker-build-push` (`X.Y.Z` or `<branch>-<sha7>`). Do not pass `latest`.
- If one workflow deploys staging on a branch push and production on a release, select the file from the event. For example, the user gives `apps/web/staging/values.yaml` and `apps/web/production/values.yaml`. Then write `file: apps/web/${{ github.event_name == 'release' && 'production' || 'staging' }}/values.yaml`.
- If the workflow sends a Telegram notification, use a `common/telegram-notify` step after this action, not the `telegram-*` inputs of `deploy/deploy-fe`. Then the message goes out after the manifest update.
- It changes one value in one file per step. For more files, add more steps.
- It needs a Linux runner with Docker, because it runs yq in a container.
