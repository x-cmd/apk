---
x-title: 通过 APK 安装 x-cmd
x-desc: 在 Alpine Linux 上添加官方 x-cmd APK 仓库，安装 x-cmd 包，并验证安装结果。含公钥安装与签名校验说明。
x-sidebar: 安装
x-keywords: x-cmd, APK, Alpine, apk, 安装, repositories, 公钥, 签名
x-json-ld:
  '@context': https://schema.org
  '@graph':
    - '@type': TechArticle
      headline: '通过 APK 安装 x-cmd'
      inLanguage: 'zh-Hans'
      about: 'APK 安装 x-cmd on Alpine Linux'
---

# 通过 APK 安装 x-cmd

> 官方 x-cmd APK（Alpine）仓库。仓库地址
> <https://www.x-cmd.com/apk/>。

在 Alpine Linux 上装 x-cmd：装公钥 → 加仓库 → 装包，三步。

## 快速安装

```sh
# 1. 装公钥（仓库的签名钥匙）
mkdir -p /etc/apk/keys
wget -O /etc/apk/keys/x-cmd-official-signkey.rsa.pub \
  https://www.x-cmd.com/apk/keys/x-cmd-official-signkey.rsa.pub

# 2. 加仓库
echo "https://www.x-cmd.com/apk/" >> /etc/apk/repositories

# 3. 装 x-cmd
apk update
apk add x-cmd
```

**要求 Alpine 3.23+**（apk-tools 3.x）：本仓库发的是 **v3 索引**，
索引带签名，所以**不需要** `--allow-untrusted`。
（Alpine 3.19–3.22 的 apk-tools 2.x 只认 v2 索引，那种索引要求包必须挨着索引放，
没法既把包放进 release 又兼容旧客户端 —— 所以旧 Alpine 用不了本仓库。）


验证：

```sh
x --version
```

## 公钥从哪来

仓库的签名钥匙是一个 RSA 公钥，文件名必须与仓库内 `keys/` 里的完全一致：

```
/etc/apk/keys/x-cmd-official-signkey.rsa.pub
```

名字错了 apk 就找不到它 —— apk 按**文件名**在 `/etc/apk/keys/` 里找公钥，
不按内容。改名等于没装。

指纹（公开可核对）：

```sh
openssl rsa -pubin -in /etc/apk/keys/x-cmd-official-signkey.rsa.pub \
  -noout -text | head -1
```

## 签名校验

本仓的 `APKINDEX.tar.gz` 是签过名的（`.SIGN.RSA.x-cmd-official-signkey.rsa.pub`
段），apk 客户端会自动验签：

- 验签不过 → apk 报 `UNTRUSTED signature`，拒绝安装
- 没装公钥 → 同样报 `UNTRUSTED signature`

所以**公钥必须先装，再 update**。顺序反了会看到一次报错，装好公钥重跑
`apk update` 即可。

## 手动安装（不加仓库）

不想改 `/etc/apk/repositories` 时：

```sh
wget -O x-cmd-0.9.9-r0.apk https://www.x-cmd.com/apk/x86_64/x-cmd-0.9.9-r0.apk
apk add ./x-cmd-0.9.9-r0.apk
```

包是从 release 下载的，架构对应关系见 [打包](../1-packaging/cn.md)。

## 常见问题

**`apk update` 报 `UNTRUSTED signature`**
公钥没装或名字不对。检查：

```sh
ls -l /etc/apk/keys/
```

**`apk add` 找不到包**
先 `apk update` 拉索引。包列表来自索引，不是仓库目录。

**架构不对**
本仓按客户端架构提供索引：`x86_64` / `aarch64` / `armhf` / `armv7` /
`x86` / `ppc64le` / `s390x` / `riscv64`。

## 下一步

- 想知道包怎么构建的 → [打包](../1-packaging/cn.md)
- 想了解签名与信任模型 → [安全](../2-security/cn.md)
