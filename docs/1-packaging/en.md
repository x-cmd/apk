---
x-title: Package .apk yourself and host an APK repository
x-desc: Turn an upstream musl static build into a signed .apk, generate the index with apk mkndx, and host it — including the v2 vs v3 index difference and which Alpine versions each works with.
x-sidebar: Packaging
x-keywords: apk, apk-tools, abuild, mkndx, adbsign, Alpine package, APK repository, musl, static linking, pkgname-spec
x-json-ld:
  '@context': https://schema.org
  '@graph':
    - '@type': TechArticle
      headline: 'Package .apk yourself and host an APK repository'
      inLanguage: 'en'
      about: 'Packaging Alpine packages and hosting an APK repository'
---

# Package .apk yourself and host an APK repository

> The shortest path: take an upstream musl static build, package it with
> `abuild`, generate the index with `apk mkndx`, and serve it from any
> static CDN. That is exactly what this repository does.

## Prerequisite: musl

Alpine uses musl libc, not glibc. Binaries for Alpine must be
**statically linked** (or depend only on musl). A glibc-linked dynamic
binary simply will not run on Alpine.

| Upstream artifact | Usable on Alpine? |
| --- | --- |
| `*-unknown-linux-musl.tar.xz` | ✅ preferred |
| `*-unknown-linux-gnu.tar.xz` | ❌ needs glibc |
| dynamic `*-linux-gnu` | ❌ same |
| Rust `--target x86_64-unknown-linux-musl` | ✅ |
| Zig `zig build -Dtarget=x86_64-linux-musl` | ✅ |

## Building a .apk

A `.apk` is a gzipped tar with a fixed set of segments:

```
.SIGN.RSA.<keyname>    ← signature segment
.PKGINFO               ← package metadata
usr/…                  ← file tree
```

This repository's `tools/build-apk.sh` does four things:

1. Fetch the upstream tarball and verify its sha256
2. Extract the executable into `usr/bin/`
3. Produce a signed .apk with `abuild`
4. Rename it to `<name>-<version>-r0-<arch>.apk` (architecture in the
   file name)

```sh
# Run inside an alpine container (container arch must match target arch)
sh tools/build-apk.sh zhhz 0.8.4 x86_64 \
   "https://github.com/ljh-sh/zhhz/releases/download/v0.8.4/zhhz-x86_64-unknown-linux-musl.tar.xz" \
   "<sha256>" dist/
```

abuild only builds packages for the **host** architecture — a mismatch
makes it skip silently, so the script checks explicitly.

## Generating the index

apk has two index generations, and the choice decides where packages
may live:

| Format | Command | Where the package lives | Client |
| --- | --- | --- | --- |
| v2 | `apk index` | **must be next to the index** | apk-tools 2.14 / 3.x |
| v3 | `apk mkndx` | **any absolute URL** | apk-tools 3.x (Alpine 3.23+) |

A v2 index has no "where is the package" field — the client derives
the URL from "the index's own directory + `<name>-<version>.apk`". So
if the package is not next to the index, only v3 works.

The v3 index adds a `pkgname-spec` field that may be an absolute URL:

```sh
apk mkndx --pkgname-spec \
  'https://github.com/OWNER/REPO/releases/download/TAG/${name}-${version}-${arch}.apk' \
  -o APKINDEX.tar.gz *.apk
```

`${name}` / `${version}` / `${arch}` expand per package. **This is
the technical basis for "packages do not live in the git repo"**: the
index stays in the repo, the packages live in a release.

## Signing the index

```sh
apk adbsign --allow-untrusted --sign-key <private key> APKINDEX.tar.gz
```

The signature segment becomes `.SIGN.RSA.<keyname>`. The client looks
up the public key **by file name** in `/etc/apk/keys/` (see
[Install](../0-install/en.md)).

## Architecture matrix

One repository serves multiple architectures, one directory each:

```
x86_64/APKINDEX.tar.gz
aarch64/APKINDEX.tar.gz
armhf/APKINDEX.tar.gz
…
```

The client fetches the index for its own architecture. `noarch` packages
live in `noarch/` and are listed in every architecture's index.

## Next

- When the install fails → [Security](../2-security/en.md)
- What the repository holds right now → [Stats](../3-stats/en.md)
