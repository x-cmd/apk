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


## 能装什么

| 包 | 版本 | 架构 | 干什么 |
| --- | --- | --- | --- |
| `x-cmd` | 0.9.9 | all | x-cmd 本体：一千多个命令行工具的引导器（POSIX shell 库） |
| `spinip` | 0.4.1 | amd64 / arm64 | 把最快的边缘 IP 钉进 `/etc/hosts`（零守护进程的 Zig CLI） |
| `token-actuary` | 0.1.2 | amd64 / arm64 | 审计 LLM API 的 token 与用量 |
| `zhhz` | 0.8.4 | amd64 / arm64 | 简繁转换（纯 Rust 重写的 OpenCC） |

```sh
apk add --allow-untrusted x-cmd          # 本体
apk add --allow-untrusted spinip         # 钉 IP
apk add --allow-untrusted token-actuary  # token 审计
apk add --allow-untrusted zhhz           # 简繁转换
```

装指定版本（索引里留着历史版本）：

```sh
apk add --allow-untrusted spinip=0.3.0-r0
```

（Alpine 默认就是 root，不需要 `sudo`；镜像自带 `wget`，不需要 `curl`。
 `--allow-untrusted` 的原因见下面「为什么需要 --allow-untrusted」。）

## 怎么用

- **x-cmd**（POSIX shell 库）：新 shell 里直接 `x --version`；当前 shell 里先
  `. ~/.x-cmd.root/X`，之后 `x <命令>` 能调用上千个工具（`x gh`、`x jq`、`x curl`）。
- **spinip**：零守护进程，测速后把最快的边缘 IP 写进 `/etc/hosts`（会改 hosts，需 root）。
- **token-actuary**：`token-actuary --help` 看用法。
- **zhhz**：`zhhz --from cn-s --to cn-tw <<< '简体中文'` → `簡體中文`。

---

## Install (Alpine)

```sh
# 1. Install the public key (the file name must match the one in the
#    repository — apk looks up keys by name)
mkdir -p /etc/apk/keys
wget -O /etc/apk/keys/x-cmd-official-signkey.rsa.pub \
  https://www.x-cmd.com/apk/keys/x-cmd-official-signkey.rsa.pub

# 2. Enable the repository
echo "https://www.x-cmd.com/apk/" >> /etc/apk/repositories

# 3. Refresh the index (the repository is not signed with the official
#    key yet, so apk needs --allow-untrusted)
apk update --allow-untrusted

# 4. Install
apk add --allow-untrusted x-cmd
```

No `sudo` needed — Alpine runs as root by default. No `curl` needed either —
the image ships `wget`.

Other packages:

```sh
apk add --allow-untrusted spinip token-actuary zhhz
apk add --allow-untrusted spinip=0.3.0-r0   # a specific version
```

Verify:

```sh
x --version
```


## What you can install

| 包 | 版本 | 架构 | What it does |
| --- | --- | --- | --- |
| `x-cmd` | 0.9.9 | all | x-cmd itself: 一千多个命令行工具的引导器（POSIX shell 库） |
| `spinip` | 0.4.1 | amd64 / arm64 | Speed-pin the fastest edge IPs into `/etc/hosts` (a zero-daemon Zig CLI) |
| `token-actuary` | 0.1.2 | amd64 / arm64 | Audit LLM API tokens and usage |
| `zhhz` | 0.8.4 | amd64 / arm64 | Simplified/Traditional Chinese conversion (a pure-Rust OpenCC reimplementation) |

```sh
apk add --allow-untrusted x-cmd          # the toolkit itself
apk add --allow-untrusted spinip         # pin the fastest IPs
apk add --allow-untrusted token-actuary  # token audit
apk add --allow-untrusted zhhz           # Chinese conversion
```

A specific version (the index keeps history):

```sh
apk add --allow-untrusted spinip=0.3.0-r0
```

## How to use it

- **x-cmd** (a POSIX shell library): `x --version` in a new shell; in the current one
  run `. ~/.x-cmd.root/X` first, then `x <command>` reaches a thousand tools
  (`x gh`, `x jq`, `x curl`).
- **spinip**: zero daemon — benchmarks the edge endpoints and writes the fastest into
  `/etc/hosts` (it modifies hosts, so it needs root).
- **token-actuary**: see `token-actuary --help`.
- **zhhz**: `zhhz --from cn-s --to cn-tw <<< '简体中文'` → `簡體中文`.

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
