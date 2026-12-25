---
name: 0-install
description: Install x-cmd via the official APK repository on Alpine Linux. Public key setup, repository entry, install and verification, plus the trust-anchor requirements.
type: how-to
---

# Core Content

core_steps:

  - name: install-public-key
    description: |
      Put the repository's RSA public key into `/etc/apk/keys/` with the
      exact file name `x-cmd-official-signkey.rsa.pub`. apk looks the
      key up by file name, not by content.
    command: |
      mkdir -p /etc/apk/keys
      wget -O /etc/apk/keys/x-cmd-official-signkey.rsa.pub \
        https://www.x-cmd.com/apk/keys/x-cmd-official-signkey.rsa.pub

  - name: add-repository
    description: Add the APK repository to `/etc/apk/repositories`.
    command: |
      echo "https://www.x-cmd.com/apk/" >> /etc/apk/repositories

  - name: refresh-and-install
    description: Run `apk update` then `apk add x-cmd`.
    command: |
      apk update --allow-untrusted && apk add --allow-untrusted x-cmd

  - name: verify
    description: Confirm x-cmd is on PATH and reports the expected version.
    command: x --version
    expected_output: "0.9.9 or newer"

  - name: manual-install-alternative
    description: |
      Skip the repository and install the `.apk` directly. Useful on
      locked-down CI runners or ephemeral containers.
    command: |
      wget -O x-cmd-0.9.9-r0.apk https://www.x-cmd.com/apk/x86_64/x-cmd-0.9.9-r0.apk
      apk add --allow-untrusted ./x-cmd-0.9.9-r0.apk

## Key Information

package_metadata:

  name: x-cmd
  version: 0.9.9
  architecture: noarch
  homepage: https://www.x-cmd.com

repository_metadata:

  origin: x-cmd
  index_format: v3
  index_signature: ".SIGN.RSA.x-cmd-official-signkey.rsa.pub"
  public_key_file: keys/x-cmd-official-signkey.rsa.pub
  architectures: [x86_64, aarch64, armhf, armv7, x86, ppc64le, s390x, riscv64]
  signed: true
  signed_with: x-cmd-official-signkey.rsa
  trust_anchor_required: true

## Use Cases

use_cases:

  - Install on a fresh Alpine Linux machine
  - Install on CI runners or ephemeral containers
  - Fleet provisioning via Ansible / Puppet / Chef
  - Verify package provenance before install (apk checks the index signature)

## Common Gotchas

gotchas:

  - id: key-file-name
    description: |
      The public key file name must be exactly
      `x-cmd-official-signkey.rsa.pub`. apk looks it up by file name in
      `/etc/apk/keys/`, so a renamed key is the same as no key — and
      `apk update` will report `UNTRUSTED signature`.

  - id: key-before-update
    description: |
      Install the key BEFORE the first `apk update`. In the wrong order
      you get one `UNTRUSTED signature` error; install the key and
      re-run `apk update`.

  - id: dont-use-allow-untrusted
    description: |
      `--allow-untrusted` bypasses signature verification entirely —
      whatever the index says is what gets installed. Only use it for
      a manually downloaded `.apk`.

  - id: alpine-version
    description: |
      The index is v3 format, which needs apk-tools 3.x (Alpine 3.23+).
      Alpine 3.19–3.22 ship apk-tools 2.14 and cannot read it.

## Related Resources

related:

  repo: https://github.com/x-cmd/apk
  website: https://www.x-cmd.com/
  cdn: https://www.x-cmd.com/apk/
  public_key: https://www.x-cmd.com/apk/keys/x-cmd-official-signkey.rsa.pub

## Summary

Install x-cmd on Alpine Linux via the official APK repo at
`https://www.x-cmd.com/apk/`. The index is signed (v3 format), so the
RSA public key must be installed into `/etc/apk/keys/` under the exact
file name `x-cmd-official-signkey.rsa.pub` before the first
`apk update` — apk matches it by file name. One index is served per
client architecture. Packages themselves are not in the git repo; the
signed index records their SHA-256 and points at the release where they
live.
