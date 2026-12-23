---
x-title: 仓库统计与对外发布清单
x-desc: 这个 APK 仓库此刻对外发布的文件、大小、架构矩阵与索引结构的精确快照。
x-sidebar: 统计
x-keywords: apk, 统计, 包版本, 架构, APKINDEX, sha256, musl, release
x-json-ld:
  '@context': https://schema.org
  '@graph':
    - '@type': TechArticle
      headline: '仓库统计与对外发布清单'
      inLanguage: 'zh-Hans'
      about: 'APK 仓库元数据、大小、架构'
---

# 仓库统计与对外发布清单

> 此刻这个仓库里到底有什么——规范化、精确 pin 死的快照。大小
> 和 checksum 直接从提交的文件读出来，它们变了这一页也跟着变。

## 架构矩阵

一个仓服务多个架构，客户端按自己的架构取对应目录的索引：

| 目录 | 客户端架构 | 说明 |
| --- | --- | --- |
| `x86_64/` | x86_64 | 主流桌面与服务器 |
| `aarch64/` | aarch64 | ARM64 服务器 |
| `armhf/` | armhf | 32 位 ARM |
| `armv7/` | armv7 | 树莓派 2/3 |
| `x86/` | x86 | 32 位 x86 |
| `ppc64le/` | ppc64le | POWER 小端 |
| `s390x/` | s390x | IBM Z |
| `riscv64/` | riscv64 | RISC-V |
| `noarch/` | — | 与架构无关的包 |

## 索引文件

每个架构目录一份 `APKINDEX.tar.gz`：

| 项 | 值 |
| --- | --- |
| 格式 | v3（adb） |
| 压缩 | gzip |
| 签名段 | `.SIGN.RSA.x-cmd-official-signkey.rsa.pub` |
| 索引算法 | SHA-256 |

## 公钥

| 文件 | 说明 |
| --- | --- |
| `keys/x-cmd-official-signkey.rsa.pub` | RSA 公钥，客户端装进 `/etc/apk/keys/` |

## 包从哪里来

包不进 git 仓 —— 仓里只有索引与公钥。实际二进制是 CI 从上游
release 的 musl 静态产物现打的，作为 release 资产发布：

| 环节 | 位置 |
| --- | --- |
| 上游 musl 产物 | 上游仓的 release（如 `ljh-sh/zhhz` 的 `v0.8.4`） |
| 签名后的 .apk | 本仓的 release（tag = `<包名>-<版本>`） |
| 索引 | 本仓的 git（各架构目录） |

## 版本对照

| 包 | 版本 | 架构 |
| --- | --- | --- |
| zhhz | 0.8.4-r0 | x86_64 / aarch64 |

## 下一步

- 想装 → [安装](../0-install/cn.md)
- 想知道怎么打的 → [打包](../1-packaging/cn.md)
- 信任模型 → [安全](../2-security/cn.md)
