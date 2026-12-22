# Dummy input examples

Use these sample steps independently. Replace the dummy project paths and GitHub secret and variable names before running them. The examples show the optional inputs alongside the required inputs so you can include the options the user asks for. If the user targets a specific release, check its `action.yml` for input changes before adapting the example.

## `fe/setup-node-cache`

Both inputs are optional. Omit `with` to use the default Node.js version and project root.

```yaml
- uses: jabardigitalservice/aegis/fe/setup-node-cache@v3
  with:
    node-version: '22'
    working-directory: apps/demo-web
```

## `common/osv-scan-sbom`

```yaml
- uses: jabardigitalservice/aegis/common/osv-scan-sbom@v3
  with:
    sbom: build/demo-app.cdx.json
```

## `common/docker-build-push`

```yaml
- uses: jabardigitalservice/aegis/common/docker-build-push@v3
  with:
    registry: registry.example
    image: demo-team/demo-web
    username: ${{ secrets.DUMMY_REGISTRY_USERNAME }}
    password: ${{ secrets.DUMMY_REGISTRY_PASSWORD }}
    context: apps/demo-web
    file: apps/demo-web/Dockerfile
    driver-opts: network=host
```

## `common/telegram-notify`

Use `topic-id` for a forum group. Omit it for a normal chat.

```yaml
- uses: jabardigitalservice/aegis/common/telegram-notify@v3
  with:
    token: ${{ secrets.DUMMY_TELEGRAM_TOKEN }}
    to: '-1001234567890'
    topic-id: '42'
    service: Demo Web
    environment: staging
```

## `common/vault-inject-secrets`

Give the job `contents: read` and `id-token: write`. Use the Vault KV v2 `/data/` path and put one key and alias pair on each line.

```yaml
- uses: jabardigitalservice/aegis/common/vault-inject-secrets@v3
  with:
    url: https://vault.example
    role: demo-team
    path: github
    secrets: |
      secret/data/${{ github.repository }}/staging REGISTRY_USERNAME | DOCKER_USER
      secret/data/${{ github.repository }}/staging REGISTRY_PASSWORD | DOCKER_PASS
```

## `deploy/deploy-fe`

Use registry credentials as a pair. To enable Telegram, supply a token and chat ID together. Omit the Telegram inputs to skip the notification.

```yaml
- uses: jabardigitalservice/aegis/deploy/deploy-fe@v3
  with:
    registry: registry.example
    image: demo-team/demo-web
    username: ${{ secrets.DUMMY_REGISTRY_USERNAME }}
    password: ${{ secrets.DUMMY_REGISTRY_PASSWORD }}
    node-version: '22'
    working-directory: apps/demo-web
    build-script: build
    context: apps/demo-web
    file: apps/demo-web/Dockerfile
    driver-opts: network=host
    telegram-token: ${{ secrets.DUMMY_TELEGRAM_TOKEN }}
    telegram-to: '-1001234567890'
    telegram-topic-id: '42'
    telegram-service: Demo Web
```

For Vault-backed credentials, give the job `contents: read` and `id-token: write`. Within `with`, replace `username`, `password`, `telegram-token`, and `telegram-to` with the following values. Omit the two Telegram entries from `vault-secrets` when skipping notifications.

```yaml
vault-url: https://vault.example
vault-role: demo-team
vault-secrets: |
  secret/data/${{ github.repository }}/staging REGISTRY_USERNAME | AEGIS_REGISTRY_USERNAME
  secret/data/${{ github.repository }}/staging REGISTRY_PASSWORD | AEGIS_REGISTRY_PASSWORD
  secret/data/${{ github.repository }}/staging TELEGRAM_TOKEN | AEGIS_TELEGRAM_TOKEN
  secret/data/${{ github.repository }}/staging TELEGRAM_TO | AEGIS_TELEGRAM_TO
```

## `deploy/update-image-tag`

Use the [GitLab staging template](../assets/update-image-tag.yml) as the example step. Keep `CHANGE-ME` when showing the template. The variable must hold a project path such as `demo-team/demo-manifests`.

Add optional inputs under `with` when requested. Set `host` and `known-hosts` together for a custom SSH host. Omit `tag` to derive it from the image push in the same job.

```yaml
host: git.example
known-hosts: ${{ vars.DUMMY_MANIFESTS_KNOWN_HOSTS }}
branch: main
tag: '1.2.3'
```
