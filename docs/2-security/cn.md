---
x-title: 安全、签名与信任链的真相
x-desc: 这个 APK 仓库的签名模型：索引怎么签、公钥怎么装、v2/v3 索引各自的信任边界，以及包不进 git 仓之后信任链长什么样。
x-sidebar: 安全
x-keywords: apk, 签名, RSA, adbsign, 公钥, 供应链, mkndx, pkgname-spec, 信任链, apk-tools
x-json-ld:
  '@context': https://schema.org
  '@graph':
    - '@type': TechArticle
      headline: '安全、签名与信任链的真相'
      inLanguage: 'zh-Hans'
      about: 'APK 仓库安全、签名与信任链'
---

# 安全、签名与信任链的真相

> 把这个仓库今天承诺什么、不承诺什么，完整、诚实地写出来。
> 你是安全审计员或者谨慎的运维，看这一页。

## 今天的现状

| 属性 | 状态 |
| --- | --- |
| CDN TLS | ✅ |
| 每个包单独有 SHA-256 | ✅（在索引里） |
| 索引有签名 | ✅（`.SIGN.RSA.x-cmd-official-signkey.rsa.pub`） |
| 公钥公开可下载 | ✅（`keys/x-cmd-official-signkey.rsa.pub`） |
| 包带过期时间 / 轮换策略 | ❌（还没有） |

## 信任链长什么样

```
公钥（你手动装进 /etc/apk/keys/）
   ↓ 验证
索引签名（我们用私钥签的 APKINDEX.tar.gz）
   ↓ 索引里记着每个包的 SHA-256
包本身（从 release 下载）
```

关键的一环：**索引签名覆盖了包的哈希**。所以即便包是从 GitHub release
下载的（302 跳到对象存储），只要索引是我们签的、哈希对得上，包就是
我们发布的那一个。

包不进 git 仓 —— 这是有意的：仓里只留索引与公钥（几 KB），
二进制在 release 里（可以按版本独立回滚、也不污染 git 历史）。

## 公钥怎么装

```sh
sudo mkdir -p /etc/apk/keys
curl -fsSL https://www.x-cmd.com/apk/keys/x-cmd-official-signkey.rsa.pub \
  -o /etc/apk/keys/x-cmd-official-signkey.rsa.pub
```

**文件名必须完全一致**。apk 按文件名在 `/etc/apk/keys/` 里找公钥，
不按内容 —— 改名等于没装。

指纹可以自己核对：

```sh
openssl rsa -pubin -in /etc/apk/keys/x-cmd-official-signkey.rsa.pub \
  -noout -text
```

## 没有公钥会怎样

`apk update` 会报：

```
WARNING: fetching .../APKINDEX.tar.gz: UNTRUSTED signature
```

然后装不上任何包。这是**预期行为** —— 没有信任锚，就不该装。

`--allow-untrusted` 能绕过，但那时你就没有签名保护了：索引说什么
就是什么，包括被人换掉的索引。

## v2 与 v3 索引的信任边界不同

| | v2 索引 | v3 索引 |
| --- | --- | --- |
| 签名方式 | `abuild-sign`（tar 段 `.SIGN.RSA.<key>`） | `apk adbsign`（adb 签名块） |
| 公钥匹配 | **按文件名** | 按内容 |
| 包的位置 | 必须在索引旁边 | 任意绝对 URL |
| 客户端 | apk-tools 2.14 / 3.x | apk-tools 3.x（Alpine 3.23+） |

本仓走 **v3**，因为它才能让包待在 release 里。代价是 Alpine
3.19–3.22 读不了我们的索引 —— 这批用户需要 v2 布局（包在仓里）
或等 CDN 侧同时提供两套。

## 我们挡不住什么

- **拿到私钥的人**能签任意索引 → 能发布任意包。这是所有签名体系的
  同一点：私钥就是根信任。
- **公钥被换掉**：如果你从非官方地址下载公钥，你信任的是那个地址，
  不是我们。所以公钥的获取途径本身就是信任的起点。
- **降级 / 重放**：老版本索引仍然能验签通过。apk 对索引没有过期检查
  （v3 索引不带有效期），所以理论上可以喂它一个老索引。这需要
  攻破 TLS 或镜像。

## 轮换

还没有做。真要轮换时，因为 apk 按**文件名**找公钥，新旧公钥可以
同时留在 `/etc/apk/keys/` 里 —— 但旧 key 仍在信任集合内，所以
"轮换"只是新增信任，不是撤销信任。真正的撤销需要换 keyring 目录。

## 下一步

- 想装 → [安装](../0-install/cn.md)
- 想知道包怎么来的 → [打包](../1-packaging/cn.md)
