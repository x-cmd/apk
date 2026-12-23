#!/bin/sh
# 生成并签名 v3 索引（每个架构一份）。
#
# 用法（在 alpine 容器里跑）：
#   make-index.sh <仓根> <pkgname-spec 模板>
#
# 模板里可用 ${name} ${version} ${arch} 三个变量，例如：
#   https://github.com/OWNER/REPO/releases/download/TAG/${name}-${version}-${arch}.apk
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

ROOT="${1:?用法：make-index.sh <仓根> <pkgname-spec>}"
SPEC="${2:?用法：make-index.sh <仓根> <pkgname-spec>}"
: "${X_CMD_APK_SIGN_KEY:?缺少 X_CMD_APK_SIGN_KEY secret}"

KEY=/tmp/x-cmd-official-signkey.rsa
umask 077
printf '%s' "$X_CMD_APK_SIGN_KEY" > "$KEY"
chmod 600 "$KEY"
# 公钥放进 keyring：abuild 打完包会更新索引，索引器得认得这把 key
mkdir -p /etc/apk/keys
openssl rsa -in "$KEY" -pubout -out /etc/apk/keys/x-cmd-official-signkey.rsa.pub 2>/dev/null

for dir in "$ROOT"/*/; do
  [ -d "$dir" ] || continue
  arch=$(basename "$dir")
  pkgs=$(ls "$dir"*.apk 2>/dev/null || true)
  [ -n "$pkgs" ] || continue

  echo "== $arch：$(echo "$pkgs" | wc -l | tr -d ' ') 个包"
  apk mkndx --pkgname-spec "$SPEC" -o "$dir/APKINDEX.tar.gz" $pkgs
  apk adbsign --allow-untrusted --sign-key "$KEY" "$dir/APKINDEX.tar.gz"
  echo "   → $dir/APKINDEX.tar.gz"
done

rm -f "$KEY"
