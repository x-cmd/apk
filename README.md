# x-cmd apk Repository

> `https://www.x-cmd.com/apk/` — an Alpine (apk) package repository
> serving the official **x-cmd** package and the ecosystem's own
> packages (zhhz, spinip, token-actuary, …).

Add that URL to `/etc/apk/repositories` and `apk` can install x-cmd
natively on Alpine Linux.

**Packages do not live in this repository.** Only the indexes and the
public key do (a few KB). The `.apk` binaries are published as
release assets, and the signed index records each package's SHA-256
and points at the release where the package lives.

---

## Install (Alpine)

```sh
# 1. Install the public key (exact file name matters — apk matches by name)
sudo mkdir -p /etc/apk/keys
curl -fsSL https://www.x-cmd.com/apk/keys/x-cmd-official-signkey.rsa.pub \
  -o /etc/apk/keys/x-cmd-official-signkey.rsa.pub

# 2. Enable the repository
echo "https://www.x-cmd.com/apk/" | sudo tee -a /etc/apk/repositories

# 3. Install x-cmd
sudo apk update
sudo apk add x-cmd
```

Verify:

```sh
x --version
```

---

## Repository layout

```
x86_64/APKINDEX.tar.gz     ← signed v3 index (one per client arch)
aarch64/APKINDEX.tar.gz
armhf/APKINDEX.tar.gz
…
noarch/APKINDEX.tar.gz
keys/x-cmd-official-signkey.rsa.pub
```

The index is signed (`.SIGN.RSA.x-cmd-official-signkey.rsa.pub`
segment), so `apk update` verifies it against the key you installed.

---

## Publishing a package

```sh
# 1. Build a signed .apk from an upstream musl static artifact
sh tools/build-apk.sh <name> <version> <arch> <url> <sha256> dist/

# 2. Generate a signed index pointing at the release
sh tools/make-index.sh <repo-root> \
   'https://github.com/OWNER/REPO/releases/download/TAG/${name}-${version}-${arch}.apk'
```

Or run the `publish-apk` workflow (dispatch only) which does build →
release upload → index generation → commit in one go.

---

## Documentation

- [Install](docs/0-install/) — public key, repository entry, verification
- [Packaging](docs/1-packaging/) — musl requirement, apbuild, v2 vs v3 index
- [Security](docs/2-security/) — signature model, trust chain, rotation
- [Stats](docs/3-stats/) — what this repository publishes right now
