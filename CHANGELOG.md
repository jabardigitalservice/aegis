# Changelog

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
