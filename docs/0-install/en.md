---
x-title: Install x-cmd via APK
x-desc: Add the official x-cmd APK repository on Alpine Linux, install the x-cmd package, and verify the install. Covers public key setup and signature verification.
x-sidebar: Install
x-keywords: x-cmd, APK, Alpine, apk, install, repositories, public key, signature
x-json-ld:
  '@context': https://schema.org
  '@graph':
    - '@type': TechArticle
      headline: 'Install x-cmd via APK'
      inLanguage: 'en'
      about: 'APK installation of x-cmd on Alpine Linux'
---

# Install x-cmd via APK

> The official x-cmd APK (Alpine) repository, served at
> <https://www.x-cmd.com/apk/>.

Installing x-cmd on Alpine Linux takes three steps: install the public
key, add the repository, install the package.

## Quick install

```sh
# 1. Install the public key (the repository's signing key)
mkdir -p /etc/apk/keys
wget -O /etc/apk/keys/x-cmd-official-signkey.rsa.pub \
  https://www.x-cmd.com/apk/keys/x-cmd-official-signkey.rsa.pub

# 2. Add the repository
echo "https://www.x-cmd.com/apk/" >> /etc/apk/repositories

# 3. Install x-cmd
apk update
apk add x-cmd
```

**Requires Alpine 3.23+** (apk-tools 3.x): this repository publishes a **v3
index**, and the index is signed — so you do **not** need `--allow-untrusted`.
(apk-tools 2.x on Alpine 3.19–3.22 only reads v2 indexes, and a v2 index
requires the packages to sit right next to it, which cannot be combined with
keeping the packages in a release.)


Verify:

```sh
x --version
```

## Where the public key comes from

The repository's signing key is an RSA public key. The file name must
match the one in the repository's `keys/` directory exactly:

```
/etc/apk/keys/x-cmd-official-signkey.rsa.pub
```

A wrong name means apk cannot find it — apk looks the key up **by file
name** in `/etc/apk/keys/`, not by content. Renaming it is the same as
not installing it.

Fingerprint (publicly checkable):

```sh
openssl rsa -pubin -in /etc/apk/keys/x-cmd-official-signkey.rsa.pub \
  -noout -text | head -1
```

## Signature verification

This repository's `APKINDEX.tar.gz` is signed (the
`.SIGN.RSA.x-cmd-official-signkey.rsa.pub` segment), and the apk client
verifies it automatically:

- verification fails → apk reports `UNTRUSTED signature` and refuses
- public key not installed → same `UNTRUSTED signature`

So **install the key first, then update**. If you get the error in the
wrong order, install the key and re-run `apk update`.

## Manual install (without adding the repository)

If you would rather not touch `/etc/apk/repositories`:

```sh
wget -O x-cmd-0.9.9-r0.apk https://www.x-cmd.com/apk/x86_64/x-cmd-0.9.9-r0.apk
apk add ./x-cmd-0.9.9-r0.apk
```

Packages are downloaded from releases; see
[Packaging](../1-packaging/en.md) for the architecture mapping.

## Troubleshooting

**`apk update` reports `UNTRUSTED signature`**
The public key is missing or misnamed. Check:

```sh
ls -l /etc/apk/keys/
```

**`apk add` cannot find the package**
Run `apk update` first — the package list comes from the index, not
from the repository directory.

**Wrong architecture**
This repository serves an index per client architecture: `x86_64` /
`aarch64` / `armhf` / `armv7` / `x86` / `ppc64le` / `s390x` /
`riscv64`.

## Next

- How the packages are built → [Packaging](../1-packaging/en.md)
- The signature and trust model → [Security](../2-security/en.md)
