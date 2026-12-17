# Action routing

Use this table when writing or updating a GitHub Actions workflow to match each workflow need to an Aegis action or a sequence of steps. After choosing a route, check the [action index](../SKILL.md#action-index) for required inputs and setup.

In Codex, type `$aegis` in the prompt composer and select the skill when it appears in suggestions. Then describe the workflow need, for example `$aegis Build and publish a Node frontend image`. Suggestions depend on Codex discovering the installed skill.

## Explicit modes

| Prompt | Scope | Output |
| --- | --- | --- |
| `$aegis deploy-fe` | Build a Node frontend and push the Docker image in one step. | A workflow step using `deploy/deploy-fe`. |
| `$aegis docker-build-push` | Build an image from a Dockerfile and push it to a registry. | A workflow step using `common/docker-build-push`. |
<<<<<<< HEAD
| `$aegis update-image-tag` | Update the image tag in a GitOps manifest repository after the image push. | A workflow step using `deploy/update-image-tag` in the same job as the push. |
| `$aegis osv-scanner` | Scan application dependencies for known vulnerabilities. | A caller workflow based on the [weekly OSV-Scanner template](../assets/osv-scanner.yml). |

Treat the first word after `$aegis` as a mode when it matches this table. Use the rest of the prompt and the workflow context for configuration. If the user calls only `$aegis` and the context identifies a workflow need, use the matching route below. If the need is unclear, offer the mode prompts above with their scopes, invite the user to describe any other workflow need, and wait for their choice.
=======
| `$aegis update-image-tag` | Update the image tag in a GitOps manifest repository after the image push. | A workflow step based on the [GitLab staging template](../assets/update-image-tag.yml), in the same job as the push. |
| `$aegis dummy-values` | Generate synthetic inputs for all Aegis actions. Append an action name or path to select one. | Copyable YAML snippets from [Dummy input examples](dummy-values.md). |

Treat the first word after `$aegis` as a mode when it matches this table. Use the rest of the prompt and the workflow context for configuration. If the user calls only `$aegis` and the context identifies a workflow need, use the matching route below. If the need is unclear, offer the modes above with their scopes and invite the user to describe any other workflow need.
>>>>>>> origin/main

## Routing by workflow need

| Workflow need | Action or sequence | Description |
| --- | --- | --- |
| Set up Node.js and install dependencies | `fe/setup-node-cache` | Detects npm or pnpm from the lockfile and installs dependencies with caching. |
| Build and publish a Node frontend image in one step | `deploy/deploy-fe` | Installs dependencies, runs the frontend build, and builds and pushes the Docker image. The project's Dockerfile packages the build output. |
| Run lint, tests, or other project steps before publishing the image | `fe/setup-node-cache` → project steps → `common/docker-build-push` | Runs project checks and any separate build before the image push. |
| Build and push an image from a Dockerfile | `common/docker-build-push` | Builds the image, derives tags from the workflow event, and pushes to the registry. Prepare any artifacts the Dockerfile expects first. |
| Scan application dependencies every week | [OSV-Scanner template](../assets/osv-scanner.yml) | Runs a full scan of the application's dependencies on its default branch. |
| Scan an SBOM generated earlier in a job | `common/osv-scan-sbom` | Checks the SBOM for known dependency vulnerabilities before publishing. |
| Load Vault KV v2 secrets | `common/vault-inject-secrets` | Exposes secrets as environment variables to later steps. For secrets needed only within `deploy/deploy-fe`, use its built-in Vault inputs. |
| Update an image tag in a GitOps manifest repository | `deploy/update-image-tag` | Updates one YAML value. Run it after the image push in the same job. |
| Send a Telegram deployment notification | `common/telegram-notify` | Run after the final deployment step. If the image push is the final step and uses `deploy/deploy-fe`, use its built-in Telegram inputs. |
| Handle a step with no matching Aegis action | Normal GitHub Actions step | Use a shell command or another action suited to the task. |
