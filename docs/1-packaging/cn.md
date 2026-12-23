---
x-title: 自己打包 .apk 并托管为 APK 仓库
x-desc: 如何把上游 musl 静态产物组装成 .apk、用 apk mkndx 生成索引并按规范托管，含 v2/v3 索引的关键差异与适用版本。
x-sidebar: 打包
x-keywords: apk, apk-tools, abuild, mkndx, adbsign, Alpine 包, APK 仓库, musl, 静态链接, pkgname-spec
x-json-ld:
  '@context': https://schema.org
  '@graph':
    - '@type': TechArticle
      headline: '自己打包 .apk 并托管为 APK 仓库'
      inLanguage: 'zh-Hans'
      about: '打包 Alpine 包并托管 APK 仓库'
---

# 自己打包 .apk 并托管为 APK 仓库

> 一条最短路径：拿上游的 musl 静态产物，用 `abuild` 打成 .apk，
> 用 `apk mkndx` 生成索引，然后放到任意静态 CDN 上对外服务。
> 本仓库用的就是这一套。

## 先决条件：musl

Alpine 用 musl libc，不是 glibc。所以给 Alpine 的二进制必须**静态链接**
（或者只依赖 musl）。glibc 动态链接的二进制在 Alpine 上跑不起来。

| 上游产物 | 能不能给 Alpine 用 |
| --- | --- |
| `*-unknown-linux-musl.tar.xz` | ✅ 首选 |
| `*-unknown-linux-gnu.tar.xz` | ❌ 依赖 glibc |
| `*-linux-gnu`（动态） | ❌ 同上 |
| Rust `--target x86_64-unknown-linux-musl` | ✅ |
| Zig `zig build -Dtarget=x86_64-linux-musl` | ✅ |

## 打一个 .apk

`.apk` 是 gzipped tar，段结构固定：

```
.SIGN.RSA.<keyname>    ← 签名段
.PKGINFO               ← 包元信息
usr/…                  ← 文件树
```

本仓库的打包脚本 `tools/build-apk.sh` 做四件事：

1. 取上游 tarball 并校验 sha256
2. 取出可执行文件放进 `usr/bin/`
3. 用 `abuild` 打成带签名的 .apk
4. 改名成 `<name>-<version>-r0-<arch>.apk`（架构进文件名）

```sh
# 在 alpine 容器里跑（容器架构要跟目标架构一致）
sh tools/build-apk.sh zhhz 0.8.4 x86_64 \
   "https://github.com/ljh-sh/zhhz/releases/download/v0.8.4/zhhz-x86_64-unknown-linux-musl.tar.xz" \
   "<sha256>" dist/
```

abuild 只构建**宿主架构**的包 —— 架构不匹配它会静默跳过，所以脚本里
有一道显式检查。

## 生成索引

apk 有两代索引格式，决定了包能放在哪：

| 格式 | 生成命令 | 包的位置 | 客户端 |
| --- | --- | --- | --- |
| v2 | `apk index` | **必须在索引旁边的目录** | apk-tools 2.14 / 3.x |
| v3 | `apk mkndx` | **可以是任意绝对 URL** | apk-tools 3.x（Alpine 3.23+） |

v2 索引里没有"包在哪"这个字段 —— 客户端按"索引所在目录 +
`<name>-<version>.apk`"自己拼 URL。所以包一旦不在索引旁边，就
只能靠 v3。

v3 索引多一个 `pkgname-spec` 字段，可以是绝对 URL：

```sh
apk mkndx --pkgname-spec \
  'https://github.com/OWNER/REPO/releases/download/TAG/${name}-${version}-${arch}.apk' \
  -o APKINDEX.tar.gz *.apk
```

`${name}` / `${version}` / `${arch}` 三个变量按包逐个展开。**这一条
就是"包不进 git 仓"的技术基础**：索引在仓里，包在 release 里。

## 签名索引

```sh
apk adbsign --allow-untrusted --sign-key <私钥> APKINDEX.tar.gz
```

签名段会变成 `.SIGN.RSA.<keyname>`。客户端在 `/etc/apk/keys/` 里
按**文件名**找公钥（见 [安装](../0-install/cn.md)）。

## 架构矩阵

一个仓服务多个架构，布局是每个架构一个目录：

```
x86_64/APKINDEX.tar.gz
aarch64/APKINDEX.tar.gz
armhf/APKINDEX.tar.gz
…
```

客户端按自己的架构去取对应目录的索引。`noarch` 的包放 `noarch/`，
各架构的索引里都列它。

## 下一步

- 装不上时看 [安全](../2-security/cn.md)
- 仓库此刻有什么看 [统计](../3-stats/cn.md)
