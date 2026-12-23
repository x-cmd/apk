---
x-title: Security, signatures and the trust chain
x-desc: The signing model of this APK repository: how the index is signed, how the public key is installed, the trust boundaries of v2 vs v3 indexes, and what the trust chain looks like once packages live outside the repo.
x-sidebar: Security
x-keywords: apk, signature, RSA, adbsign, public key, supply chain, mkndx, pkgname-spec, trust chain, apk-tools
x-json-ld:
  '@context': https://schema.org
  '@graph':
    - '@type': TechArticle
      headline: 'Security, signatures and the trust chain'
      inLanguage: 'en'
      about: 'APK repository security, signing and trust chain'
---

# Security, signatures and the trust chain

> What this repository promises and what it does not, written out
> honestly. You are a security auditor or a cautious sysop — this page
> is for you.

## Status today

| Property | State |
| --- | --- |
| CDN TLS | ✅ |
| SHA-256 per package | ✅ (recorded in the index) |
| Signed index | ✅ (`.SIGN.RSA.x-cmd-official-signkey.rsa.pub`) |
| Public key downloadable | ✅ (`keys/x-cmd-official-signkey.rsa.pub`) |
| Expiry / rotation policy | ❌ (not yet) |

## What the trust chain looks like

```
public key (you install it into /etc/apk/keys/)
   ↓ verifies
index signature (we sign APKINDEX.tar.gz with our private key)
   ↓ the index records each package's SHA-256
the package itself (downloaded from a release)
```

The load-bearing link: **the index signature covers the package
hashes**. So even though packages come from a GitHub release (a 302
redirect to object storage), as long as the index is ours and the hash
matches, the package is the one we published.

Packages deliberately do not live in the git repo — only the index and
the public key (a few KB) do. Binaries live in releases, where they can
be rolled back per version and never pollute git history.

## Installing the public key

```sh
sudo mkdir -p /etc/apk/keys
curl -fsSL https://www.x-cmd.com/apk/keys/x-cmd-official-signkey.rsa.pub \
  -o /etc/apk/keys/x-cmd-official-signkey.rsa.pub
```

**The file name must match exactly.** apk looks the key up **by file
name** in `/etc/apk/keys/`, not by content — renaming it is the same as
not installing it.

Check the fingerprint yourself:

```sh
openssl rsa -pubin -in /etc/apk/keys/x-cmd-official-signkey.rsa.pub \
  -noout -text
```

## What happens without the public key

`apk update` reports:

```
WARNING: fetching .../APKINDEX.tar.gz: UNTRUSTED signature
```

and then no package can be installed. This is **expected** — without a
trust anchor, nothing should install.

`--allow-untrusted` bypasses it, but then you have no signature
protection: whatever the index says is what you get, including an
index someone replaced.

## v2 and v3 indexes have different trust boundaries

| | v2 index | v3 index |
| --- | --- | --- |
| Signing | `abuild-sign` (tar segment `.SIGN.RSA.<key>`) | `apk adbsign` (adb signature block) |
| Public key lookup | **by file name** | by content |
| Where the package lives | must be next to the index | any absolute URL |
| Clients | apk-tools 2.14 / 3.x | apk-tools 3.x (Alpine 3.23+) |

This repository uses **v3**, because that is what lets packages stay in
a release. The cost: Alpine 3.19–3.22 cannot read our index — those
users need the v2 layout (packages in the repo) or a CDN serving both.

## What we cannot stop

- **Anyone holding the private key** can sign any index → publish any
  package. This is true of every signature scheme: the private key is
  the root of trust.
- **A swapped public key**: if you fetch the key from a non-official
  address, you trust that address, not us. How you obtain the key is
  the start of the trust chain.
- **Downgrade / replay**: an older index still verifies. apk does not
  check index expiry (v3 indexes carry no validity period), so in
  principle an old index could be fed to a client. That requires
  breaking TLS or the mirror.

## Rotation

Not implemented yet. When it happens: because apk looks the key up by
file name, old and new public keys can coexist in `/etc/apk/keys/` —
but the old key stays trusted, so "rotation" adds trust rather than
revoking it. Real revocation means replacing the keyring directory.

## Next

- To install → [Install](../0-install/en.md)
- Where the packages come from → [Packaging](../1-packaging/en.md)
