---
x-title: Repository stats and published inventory
x-desc: A precise, pinned snapshot of what this APK repository publishes right now: files, sizes, architecture matrix and index structure.
x-sidebar: Stats
x-keywords: apk, stats, package version, architecture, APKINDEX, sha256, musl, release
x-json-ld:
  '@context': https://schema.org
  '@graph':
    - '@type': TechArticle
      headline: 'Repository stats and published inventory'
      inLanguage: 'en'
      about: 'APK repository metadata, sizes, architectures'
---

# Repository stats and published inventory

> What is actually in this repository right now — a normalized, pinned
> snapshot. Sizes and checksums are read from the committed files, so
> this page tracks them.

## Architecture matrix

One repository serves multiple architectures; the client fetches the
index for its own architecture:

| Directory | Client architecture | Notes |
| --- | --- | --- |
| `x86_64/` | x86_64 | mainstream servers and desktops |
| `aarch64/` | aarch64 | ARM64 servers |
| `armhf/` | armhf | 32-bit ARM |
| `armv7/` | armv7 | Raspberry Pi 2/3 |
| `x86/` | x86 | 32-bit x86 |
| `ppc64le/` | ppc64le | POWER little-endian |
| `s390x/` | s390x | IBM Z |
| `riscv64/` | riscv64 | RISC-V |
| `noarch/` | — | architecture-independent packages |

## Index files

One `APKINDEX.tar.gz` per architecture directory:

| Property | Value |
| --- | --- |
| Format | v3 (adb) |
| Compression | gzip |
| Signature segment | `.SIGN.RSA.x-cmd-official-signkey.rsa.pub` |
| Index digest | SHA-256 |

## Public key

| File | Purpose |
| --- | --- |
| `keys/x-cmd-official-signkey.rsa.pub` | RSA public key; clients install it into `/etc/apk/keys/` |

## Where the packages come from

Packages do not live in the git repo — only indexes and the public key
do. The actual binaries are built by CI from the upstream release's
musl static artifacts and published as release assets:

| Stage | Location |
| --- | --- |
| Upstream musl artifact | upstream repo's release (e.g. `ljh-sh/zhhz` `v0.8.4`) |
| Signed .apk | this repo's release (tag = `<package>-<version>`) |
| Index | this repo's git (per architecture directory) |

## Version table

| Package | Version | Architectures |
| --- | --- | --- |
| zhhz | 0.8.4-r0 | x86_64 / aarch64 |

## Next

- To install → [Install](../0-install/en.md)
- How it is built → [Packaging](../1-packaging/en.md)
- Trust model → [Security](../2-security/en.md)
