# setup-blood

GitHub Action and companion CLI that install a checksum-verified Blood compiler for CI.

Independent project by Njølstad Digital. Not affiliated with or endorsed by Anomaly. Blood is named only to describe compatibility or subject matter.

## What it does

Blood projects pin a compiler with `toolchain: "X.Y.Z"` in `workspace.blood` or `package.blood`. This repository provides:

- a composite GitHub Action, `jnjolstad/setup-blood@v1`, that installs that compiler
- a Blood CLI with `install`, `detect`, and `matrix` commands

The action downloads the official archive from `anomalyco/blood`, verifies it against `SHA256SUMS.txt`, rejects unsafe archive paths, and puts the compiler on `PATH`. After install it checks that `blood --version` reports the requested version.

## Usage

```yaml
name: CI
on:
  push:
    branches: [main]
  pull_request:
permissions:
  contents: read
jobs:
  test:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4
      - uses: jnjolstad/setup-blood@v1
        with:
          version: pinned
          cache: true
          install-deps: true
      - name: Check, test and build
        run: |
          blood --version
          if [ -f package.lock ]; then blood pkg fetch; fi
          blood check
          blood test
          blood lint
```

Until a `v1` tag exists, pin a commit SHA from this repository instead of `@v1`.

### Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| `version` | `pinned` | `pinned`, `latest`, or an explicit `X.Y.Z` |
| `cache` | `true` | Reuse a complete installed toolchain and GitHub Actions cache |
| `install-deps` | `false` | Install Clang and LLD on apt-based Linux runners |

### Outputs

| Output | Meaning |
| --- | --- |
| `version` | Installed compiler version |
| `compiler-directory` | Directory that contains the compiler |
| `compiler-path` | Path to the `blood` executable |

## CLI

Build the CLI with Blood 0.0.29:

```sh
blood build setup_blood.main -o ./setup-blood
./setup-blood detect
./setup-blood install --version pinned --cache true
./setup-blood matrix
./setup-blood matrix --versions 0.0.28,0.0.29
```

`matrix` prints a JSON list with the latest numbered official release and the previous numbered release. Drafts and unrelated tags are ignored. Pass `--versions` to emit an explicit project list.

## Supported platforms

| Host | Status |
| --- | --- |
| Linux x86-64 | Supported |
| Linux arm64 | Supported |
| macOS arm64 | Supported |
| Windows | Not supported |
| macOS x86-64 | Not supported |

Windows remains experimental upstream, and this action does not install the Windows ZIP.

## Limitations

- The action bootstraps Blood 0.0.29 with a small shell script so the Blood CLI can be built, then uses that CLI for the requested install.
- `latest` and `matrix` query the public GitHub Releases API and may hit unauthenticated rate limits. Set `GITHUB_TOKEN` in the environment to raise the limit.
- `install-deps` uses `apt-get` on Linux. On macOS it only checks that Clang is already present.
- Package-cache restore for `~/.cache/blood` is left to the caller.
- Intel macOS and Windows runners are unsupported.

## Tested compiler

This project is developed and tested with Blood `0.0.29`.

## Configuration

The CLI also reads:

- `SETUP_BLOOD_ROOT` — install root, default `$HOME/.blood`
- `SETUP_BLOOD_ARCHIVE_DIR` — local directory with the archive and `SHA256SUMS.txt`
- `SETUP_BLOOD_RELEASES_JSON` — fixture file used instead of the GitHub Releases API
- `GITHUB_WORKSPACE`, `GITHUB_OUTPUT`, `GITHUB_PATH`, `GITHUB_ENV` — GitHub Actions integration

## License

MIT. See [LICENSE](LICENSE).
