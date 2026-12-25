#!/bin/sh
# 生成 apk 的 **v2 索引**（<arch>/APKINDEX.tar.gz），在 alpine:3.22 容器里跑
# （apk-tools 2.x 生成 v2；3.x 的 `apk index` 出的是 v3/ADB，客户端不通用）。
#
#   tools/make-index-v2.sh <包目录> <输出根目录>
#
# 关键：**noarch 的包要同时进每个架构目录的索引**。
# 实测（alpine 3.25 / apk-tools 3.x）：apk 3 **不读 noarch 目录的 v2 索引**，
# 只读目标架构目录 ⇒ 只放 noarch/ 的话，x-cmd 本体在 Alpine 上装不上
# （报 "x-cmd (no such package)"）。架构目录里带上它就正常。
set -e

src="${1:?用法：make-index-v2.sh <包目录> <输出根目录>}"
out="${2:?用法：make-index-v2.sh <包目录> <输出根目录>}"

[ -d "$src" ] || { echo "包目录不存在：$src" >&2; exit 1; }
mkdir -p "$out"

# noarch 的包（文件名不带架构后缀）
noarch_pkgs=""
for f in "$src"/*.apk; do
    [ -e "$f" ] || continue
    case "$(basename "$f")" in
        *-x86_64.apk|*-aarch64.apk|*-armv7.apk|*-armhf.apk|*-ppc64le.apk|*-riscv64.apk|*-s390x.apk|*-x86.apk) ;;
        *) noarch_pkgs="$noarch_pkgs $f" ;;
    esac
done

# 有包可用的架构 + 空架构（也要有索引，才能装 noarch 的包）
for arch in x86_64 aarch64 armv7 armhf ppc64le riscv64 s390x x86 noarch; do
    d="$out/$arch"
    mkdir -p "$d"
    work="$(mktemp -d)"
    # 该架构自己的包
    for f in "$src"/*-"$arch".apk; do
        [ -e "$f" ] && cp "$f" "$work"/
    done
    # noarch 的包也带上（apk 3 只看架构目录）
    for f in $noarch_pkgs; do
        cp "$f" "$work"/
    done
    (cd "$work" && apk index --allow-untrusted -o "$d/APKINDEX.tar.gz" *.apk >/dev/null 2>&1) || true
    rm -rf "$work"
    [ -f "$d/APKINDEX.tar.gz" ] || continue
    echo "  $arch: $(tar tzf "$d/APKINDEX.tar.gz" | wc -l) 段"
done
