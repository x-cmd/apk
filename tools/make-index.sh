#!/bin/sh
# 生成并签名 v3 索引（每个架构一份）。
#
# 用法（在 alpine 3.23+ 容器里跑）：
#   make-index.sh <包目录> <pkgname-spec 模板> <索引输出根>
#
# 模板里可用 ${name} ${version}（mkndx 的原生变量），外加 %ARCH% 占位符
# —— apk mkndx 不认 ${arch}，所以架构由本脚本替换。
#
# ⚠️ mkndx 的限制：**变量必须在最后一个路径段的开头**
#    "https://host/<arch>/${name}-${version}.apk"  ✓
#    "https://host/<arch>-${name}-${version}.apk" ✗（invalid package name specification）
# ⇒ 想让每个架构指向不同文件，就得让**架构占一个目录**，
#    那个目录由 worker 解析（302 到 release 的扁平资产名）。
#
# <包目录> 里的 .apk 放哪儿都行（release 里的临时副本即可）——
# v3 索引自带 URL，**包不进 git 仓**。
#
# **为什么必须是 v3**：v2 索引（apk index）没有"包在哪"的字段 —— 客户端按
# "索引所在目录 + <name>-<version>.apk" 拼 URL，包就必须在索引旁边，只能进 git 仓。
# v3 索引（apk mkndx）有 pkgname-spec，可以是绝对 URL，包就能放在 release 里。
#
# 代价：v3 索引要 apk-tools 3.x（Alpine 3.23+ / edge）。
# Alpine 3.19–3.22 的 apk-tools 2.14 只认 v2 索引 —— 这批用户用不了本方案，
# 要兼容只能让包回到索引旁边的目录（也就是进仓）。
#
# 所以这个脚本必须在 apk-tools 3.x 的容器里跑（alpine:latest 或 3.23+）。
#
# 环境变量：
#   X_CMD_APK_SIGN_KEY   私钥（PEM，GitHub secret）
set -e

ROOT="${1:?用法：make-index.sh <包目录> <pkgname-spec 模板> <索引输出根>}"
SPEC="${2:?用法：make-index.sh <包目录> <pkgname-spec 模板> <索引输出根>}"
OUT="${3:?用法：make-index.sh <包目录> <pkgname-spec 模板> <索引输出根>}"
: "${X_CMD_APK_SIGN_KEY:?缺少 X_CMD_APK_SIGN_KEY secret}"

KEY=/tmp/x-cmd-official-signkey.rsa
umask 077
printf '%s' "$X_CMD_APK_SIGN_KEY" > "$KEY"
chmod 600 "$KEY"
# 公钥放进 keyring：abuild 打完包会更新索引，索引器得认得这把 key
mkdir -p /etc/apk/keys
openssl rsa -in "$KEY" -pubout -out /etc/apk/keys/x-cmd-official-signkey.rsa.pub 2>/dev/null

# 包按架构分目录：<包目录>/<arch>/*.apk
for dir in "$ROOT"/*/; do
  [ -d "$dir" ] || continue
  arch=$(basename "$dir")
  pkgs=$(ls "$dir"*.apk 2>/dev/null || true)
  [ -n "$pkgs" ] || continue

  mkdir -p "$OUT/$arch"
  echo "== $arch：$(echo "$pkgs" | wc -l | tr -d ' ') 个包"
  # %ARCH% → 实际架构（mkndx 不支持 ${arch}）
  spec="$SPEC"
  spec="$(printf '%s' "$spec" | sed "s#%ARCH%#$arch#g")"
  # 包本身可能没签名（我们自己打的包）⇒ 索引生成时容忍；客户端认的是**索引**的签名
  apk mkndx --allow-untrusted --pkgname-spec "$spec" -o "$OUT/$arch/APKINDEX.tar.gz" $pkgs
  # 索引签名 ⇒ 客户端不需要 --allow-untrusted
  apk adbsign --allow-untrusted --sign-key "$KEY" "$OUT/$arch/APKINDEX.tar.gz"
  echo "   → $OUT/$arch/APKINDEX.tar.gz"
done

rm -f "$KEY"
