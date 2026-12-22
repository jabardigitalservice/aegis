# Changelog

## [3.0.3](https://github.com/jabardigitalservice/aegis/compare/v3.0.2...v3.0.3) (2026-12-22)


### Bug Fixes

* update-image-tag works with a manifest that starts with a comment ([44c952c](https://github.com/jabardigitalservice/aegis/commit/44c952ccdbeca0fb6e371c6f64b76ace4a128f8154cb2ef0feb12b288f4a3d3e))

## [3.0.2](https://github.com/jabardigitalservice/aegis/compare/v3.0.1...v3.0.2) (2026-12-22)


### Bug Fixes

* fail the doc version check when git grep fails ([8c52ac4](https://github.com/jabardigitalservice/aegis/commit/8c52ac44e4fde3daf6d5a13dd8815a24b3886d7597ce3299fd1dbe6291012b24))
* point the README and skill examples at v3 and check the major in CI ([72ca64e](https://github.com/jabardigitalservice/aegis/commit/72ca64e6f6c111a969735e0a6b2e40b07bd48ca6f3064444d8ac76925cadfbd4))
* repair the aegis skill on v3 and move the examples to v3 ([a9f35c9](https://github.com/jabardigitalservice/aegis/commit/a9f35c9699258b314aa8ce5bc25a524577c989a653504994f04c59fb9b0a5065))
* resolve the merge conflict left in the aegis skill and reject it in CI ([fe68769](https://github.com/jabardigitalservice/aegis/commit/fe6876914ba7e6f55b6be906461a670c8f29e8a7ae8a889863a32edf3910c1c6))
* update the docs for the public repository ([5c4d0b3](https://github.com/jabardigitalservice/aegis/commit/5c4d0b397a04c5b67c55708390a52f9fca40e37843b3f99406ee44d10144baec))

## [3.0.1](https://github.com/jabardigitalservice/aegis/compare/v3.0.0...v3.0.1) (2026-12-21)


### Bug Fixes

* install the Claude Code plugin from the v3 tag and keep the ref … ([07ef2e5](https://github.com/jabardigitalservice/aegis/commit/07ef2e500b5f2ecbb8e90de95a03e83a10d38bd6401d3b7af2d8e8f19aefe5b1))
* install the Claude Code plugin from the v3 tag and keep the ref in step ([3afc566](https://github.com/jabardigitalservice/aegis/commit/3afc56664f91859a6c50a5109c4fcb9a317ca41af3a3e794eccd0091302d1759))

## [3.0.0](https://github.com/jabardigitalservice/aegis/compare/v2.3.0...v3.0.0) (2026-12-17)


### ⚠ BREAKING CHANGES

* update-image-tag now defaults to master. Callers using main must set branch: main.

### Features

* default manifest updates to master ([4849796](https://github.com/jabardigitalservice/aegis/commit/4849796bb7e192a92f31343cefe3939a5bbca8a739cc32a1f2823e0e742726d8))

## [2.3.0](https://github.com/jabardigitalservice/aegis/compare/v2.2.0...v2.3.0) (2026-12-17)


### Features

* add OSV-Scanner SBOM action ([e82d25e](https://github.com/jabardigitalservice/aegis/commit/e82d25efaa2e89f1cae423eb0f8e5022fa8c85609bb5dc65af67e73b2ce0aed9))
* add reusable dependency vulnerability scan ([7042e29](https://github.com/jabardigitalservice/aegis/commit/7042e296b9159aa897d2db735df82c307b1f9893d3b3a2e6fae6661aba3081d5))

## [2.2.0](https://github.com/jabardigitalservice/aegis/compare/v2.1.0...v2.2.0) (2026-12-17)


### Features

* update skill aegis ([db316d3](https://github.com/jabardigitalservice/aegis/commit/db316d394747650caccff6896fab3bbddb718552cff3183d183142e4a68d2e7c))
* update skill aegis ([ce11d8a](https://github.com/jabardigitalservice/aegis/commit/ce11d8a361f163e8b09aa7cd1477a0d67f240526b709a4ba04bca0a158de028c))

## [2.1.0](https://github.com/jabardigitalservice/aegis/compare/v2.0.0...v2.1.0) (2026-12-16)


### Features

* accept one entry per line in common/vault-inject-secrets ([a901024](https://github.com/jabardigitalservice/aegis/commit/a90102428f0823cdb9a504e146ec706bf8349bf78fa08944690769422c60da53))
* accept one entry per line in vault-secrets of deploy/deploy-fe ([446a4bb](https://github.com/jabardigitalservice/aegis/commit/446a4bb6434cdf56804fc39be671d6403de3223b2d336524bf9439e2778cb303))
* add common/vault-inject-secrets to read secrets from HashiCorp Vault ([2c9d9d4](https://github.com/jabardigitalservice/aegis/commit/2c9d9d42934d88662e10a4507d6bd3dbbb7f58fbec710ae84adf6ba88fa2d748))
* name the likely cause of a failed read in common/vault-inject-secrets ([5f81395](https://github.com/jabardigitalservice/aegis/commit/5f813957027be75b9bb74583f9b0e46d8935231082ac52c23a6c29f4cc2911e6))
* support optional Vault OIDC login in Deploy FE ([53b111e](https://github.com/jabardigitalservice/aegis/commit/53b111ec015f54a5ba073ebb39b30d0b2a672fda0331b5c0cf18ff588260b15f))


### Bug Fixes

* install the Claude Code plugin from the v2 tag ([414b803](https://github.com/jabardigitalservice/aegis/commit/414b803d6f14f2e60c4a4085d5a71aa00990a23aa531c442bc709a9895ed6ede))
* name both credential sources in the errors and docs of deploy/deploy-fe ([8500426](https://github.com/jabardigitalservice/aegis/commit/85004266fee4cbfd4724f56550f65bf6d666b7cff7b421fb34a8188d36824db9))
* name both ways to set the Telegram chat ID in deploy/deploy-fe ([e7d4b53](https://github.com/jabardigitalservice/aegis/commit/e7d4b53c3bb5948f3984c1937866236eaeeeec6d38695658741ad0d839afb32a))
* preserve multiline deploy credentials and isolate precedence checks ([159ed79](https://github.com/jabardigitalservice/aegis/commit/159ed7951b16830554dbc2082ecb91aff6726ead2168c42ecd8bebe343f91002))

## [2.0.0](https://github.com/jabardigitalservice/aegis/compare/v1.4.0...v2.0.0) (2026-12-10)


### ⚠ BREAKING CHANGES

* update-image-tag clones from gitlab.com when host is empty. A caller of v1.4.0 with a GitHub repository must set

### Features

* clone the manifest repository of update-image-tag over SSH from a git host ([896e62f](https://github.com/jabardigitalservice/aegis/commit/896e62f2d88c7af33cfdf6574ded25d7ed02487ee21ae3b04fd555206cdcfd6c))

## [1.4.0](https://github.com/jabardigitalservice/aegis/compare/v1.3.0...v1.4.0) (2026-12-10)


### Features

* add deploy/update-image-tag ([86f1768](https://github.com/jabardigitalservice/aegis/commit/86f1768fd54b7721d9546efd08398f3603359390b892af792c38c9a4e695ecf3))


### Bug Fixes

* clone the manifest repository of update-image-tag with actions/checkout ([2007cac](https://github.com/jabardigitalservice/aegis/commit/2007cacee05aaa829b5678c4df4d2be35714f359eeb8d7fc0bd577d50f1abe79))
* read the lines above the value without head -n 0 ([9ae4a1b](https://github.com/jabardigitalservice/aegis/commit/9ae4a1b4e6b64ff699a81f8f31f8771792b6e60623a48557001dee253ea2f8d6))
* read the YAML of update-image-tag with the mikefarah/yq action ([0d37e69](https://github.com/jabardigitalservice/aegis/commit/0d37e69caf49bfdf5cfe2368578d5213ff09e787d750f0f851b100a700e24c5d))
* retry a rejected push of update-image-tag with a rebase ([ee283ef](https://github.com/jabardigitalservice/aegis/commit/ee283ef844340aa592337c3ca839c77ae4bd8e6fe1800148d95ec90e2f61d19c))

## [1.3.0](https://github.com/jabardigitalservice/aegis/compare/v1.2.1...v1.3.0) (2026-12-10)


### Features

* notifikasi Telegram opsional di deploy/deploy-fe ([fa48849](https://github.com/jabardigitalservice/aegis/commit/fa4884972b821aa24ab76a89f7259d9a712b084848fadbe65b0b8eb40158f076))
* notifikasi Telegram opsional di deploy/deploy-fe ([3769750](https://github.com/jabardigitalservice/aegis/commit/3769750a6c279baa4746b2f8896a6081c97e4e1df5b8f3d70af3a10efe1bdb9a))


### Bug Fixes

* write all repository content in English ([50fda58](https://github.com/jabardigitalservice/aegis/commit/50fda580a3c356db13d784f6c8384334363ea30ad3bd4b92e20ad453d08b9cde))

## [1.2.1](https://github.com/jabardigitalservice/aegis/compare/v1.2.0...v1.2.1) (2026-12-10)


### Bug Fixes

* ganti contoh host registry internal dengan registry.example.com ([71314c7](https://github.com/jabardigitalservice/aegis/commit/71314c74a0400ce702613db13fd052ff564f62094526e9e4832967aace5fba83))
* ganti contoh host registry internal dengan registry.example.com ([bad6a31](https://github.com/jabardigitalservice/aegis/commit/bad6a315729b7d373cfaa9c7925b0a9b5bb1191638d4f665bed63109132beefe))

## [1.2.0](https://github.com/jabardigitalservice/aegis/compare/v1.1.0...v1.2.0) (2026-12-09)


### Features

* action common/telegram-notify untuk notifikasi deploy format JSA ([f44a643](https://github.com/jabardigitalservice/aegis/commit/f44a643b62ebdc7f4ba8d6542739170a2f64aa55dbc9513c7516401062d045f2))
* action common/telegram-notify untuk notifikasi deploy format JSA ([9a6efed](https://github.com/jabardigitalservice/aegis/commit/9a6efed0b5701deed63e5f1dd4362377f6ab233b6f7dd585fced5c8d25c70d3b))

## [1.1.0](https://github.com/jabardigitalservice/aegis/compare/v1.0.0...v1.1.0) (2026-12-09)


### Features

* action deploy/deploy-fe untuk build frontend lalu push image ([5357077](https://github.com/jabardigitalservice/aegis/commit/5357077738cac5e635e8cd983f760211b2f2fc7aa246aa5331b3d2e57ef6ab7a))
* action deploy/deploy-fe untuk build frontend lalu push image ([92a529f](https://github.com/jabardigitalservice/aegis/commit/92a529ff221d6544f3212df83225d496098bd13ca4f9cc1fb4516e496ad0b62b))
* skill aegis mengikuti rilis dan memandu pilihan versi ([20abeb5](https://github.com/jabardigitalservice/aegis/commit/20abeb5bca98d3a1940938b9d3e9b595539196aec10ee7a5cd192c97dd7400ea))

## 1.0.0 (2026-12-09)


### ⚠ BREAKING CHANGES

* input image common/docker-build-push tanpa host registry

### Features

* action common/docker-build-push ([884f18e](https://github.com/jabardigitalservice/aegis/commit/884f18ea911030182eba03ccc5a7c2137a0c0cd074b0dbc90cce7d1054f967e8))
* action fe/setup-node-cache untuk npm dan pnpm ([2b03ba5](https://github.com/jabardigitalservice/aegis/commit/2b03ba568d3746a86ca744cc08ed2d30f1f19cb45a873230f8a35320786cfda0))
* aturan tag image untuk common/docker-build-push ([922075e](https://github.com/jabardigitalservice/aegis/commit/922075ee3fe5b8627d14348e167ef9d14632b94e1f78a8a9da11a135ce5aa48e))
* input image common/docker-build-push tanpa host registry ([95b25af](https://github.com/jabardigitalservice/aegis/commit/95b25af52fb322b44c69ce21d9a83347d1cb1a238195e67279a2a708b83abe58))
* rilis otomatis dengan release-please dan tag major ([bc0af91](https://github.com/jabardigitalservice/aegis/commit/bc0af916f347698c06117771798f55d734bd5d0f4bef1415d1032d093247bec7))
* rilis otomatis dengan release-please dan tag major ([46a7d5d](https://github.com/jabardigitalservice/aegis/commit/46a7d5dec28fb13e8a9acd8bcd257ef2de256f919ccdea2b1df563ceb0f3ad25))
* skill aegis untuk AI agent di repo lain ([f94b99c](https://github.com/jabardigitalservice/aegis/commit/f94b99c7a2edaa205255679a028b5789edd049e1f9b2e3ae3289e80c7d88ce5b))


### Bug Fixes

* input wajib langsung di indeks skill aegis ([bae4ecc](https://github.com/jabardigitalservice/aegis/commit/bae4ecc61c930254d668f156431f1afadb3f18dc2690eda6b3093e42313c06a5))
* tindak lanjut review common/docker-build-push ([32daa79](https://github.com/jabardigitalservice/aegis/commit/32daa79c8803a259500f5307b72774ebd242c81897fc843fa9de90ae4666d49a))
* tindak lanjut review skill aegis ([28fe217](https://github.com/jabardigitalservice/aegis/commit/28fe217d0577612de63f2c688274006e7d9131507174c20d59f85fce1c67e507))
