#!/bin/sh
# 打一个签名的 .apk 包（Alpine 包）。
#
# 用法（在 alpine 3.23+ 容器里跑，容器架构必须与目标架构一致）：
#   build-apk.sh <包名> <版本> <架构> <上游 tarball URL> <sha256> <输出目录>
#
#   包名      zhhz
#   版本      0.8.4          （native 版本 = <版本>-r0 由本脚本补）
#   架构      x86_64 | aarch64
#   上游      release 里的 tarball URL（内含单个可执行文件）
#   sha256    上游 tarball 的校验和（防止上游被换包）
#   输出目录  dist/
#
# 环境变量：
#   X_CMD_APK_SIGN_KEY   私钥（PEM，GitHub secret）
#
# 产物名：<包名>-<版本>-r0-<架构>.apk
# —— 索引的 pkgname-spec 用 ${name}-${version}-${arch}.apk 展开，
#    所以文件名必须带架构，同一 release 里才能并存两种架构。
set -e

name="$1"; version="$2"; arch="$3"; url="$4"; sha="$5"; out="$6"

for v in "$name" "$version" "$arch" "$url" "$sha" "$out"; do
  [ -n "$v" ] || { echo "用法：build-apk.sh <包名> <版本> <架构> <URL> <sha256> <输出目录>" >&2; exit 1; }
done
: "${X_CMD_APK_SIGN_KEY:?缺少 X_CMD_APK_SIGN_KEY secret}"

# 输出目录转绝对路径 —— 脚本内部会切目录，相对路径会失效
case "$out" in
  /*) ;;
  *) out="$PWD/$out" ;;
esac

# abuild 只构建宿主架构的包 —— 架构不匹配它会直接跳过（不报错），所以要拦
host_arch=$(apk --print-arch)
[ "$host_arch" = "$arch" ] || {
  echo "架构不匹配：容器是 $host_arch，要打 $arch 的包" >&2
  exit 1
}

PKG_VERSION="${version}-r0"
# abuild 的 pkgver 已经是 "版本-r0"，别再补一次
PKGVER="$version"
WORK=/work
rm -rf "$WORK"
mkdir -p "$WORK/usr/bin" "$WORK/out"

# 取上游 tarball 并校验
case "$url" in
  file://*)
    cp "${url#file://}" "$WORK/src.tar.xz"
    ;;
  *)
    wget -q -O "$WORK/src.tar.xz" "$url"
    ;;
esac
echo "$sha  $WORK/src.tar.xz" | sha256sum -c - >/dev/null || {
  echo "上游 tarball 校验和不符" >&2
  exit 1
}

tar xf "$WORK/src.tar.xz" -C "$WORK"
BIN=$(find "$WORK" -type f -name "$name" ! -name 'src.tar.xz' | head -1)
[ -n "$BIN" ] || { echo "tarball 里没有 $name" >&2; exit 1; }
cp "$BIN" "$WORK/usr/bin/$name"

# 私钥：abuild 认 ~/.abuild/*.rsa
adduser -D builder 2>/dev/null || true
addgroup builder abuild 2>/dev/null || true
mkdir -p /home/builder/.abuild /etc/apk/keys
umask 077
printf '%s' "$X_CMD_APK_SIGN_KEY" > /home/builder/.abuild/x-cmd-official-signkey.rsa
openssl rsa -in /home/builder/.abuild/x-cmd-official-signkey.rsa -pubout \
  -out /home/builder/.abuild/x-cmd-official-signkey.rsa.pub 2>/dev/null
chmod 600 /home/builder/.abuild/x-cmd-official-signkey.rsa
chown -R builder:builder /home/builder/.abuild
# 公钥放进 keyring —— abuild 打完包要更新索引，索引器得认得这把 key
cp /home/builder/.abuild/x-cmd-official-signkey.rsa.pub /etc/apk/keys/

cat > "$WORK/APKBUILD" <<PKG
pkgname=$name
pkgver=$PKGVER
pkgrel=0
arch="$arch"
pkgdesc="$name"
url="https://github.com/x-cmd"
license="Apache-2.0"
makedepends=""
depends=""
options="!check !strip"
# abuild 打完包会顺手更新 / 仓库索引 —— 那是 v2 索引，跟本方案（v3）冲突，
# 所以这里把它的自动索引步骤顶掉，索引由 make-index.sh 单独生成。
builddir() {
  return 0
}
package() {
  mkdir -p "\$pkgdir"
  cp -a /work/usr "\$pkgdir/usr"
}
PKG
chown -R builder:builder "$WORK"

cd "$WORK"
# abuild 打完包会顺手更新一次索引（v2 格式，与本方案的 v3 索引无关，
# 失败也无妨）—— 包本身在那之前就产出了。
su builder -c "PACKAGER_PRIVKEY=/home/builder/.abuild/x-cmd-official-signkey.rsa abuild -r" \
  >"$WORK/abuild.log" 2>&1 || true

produced=$(find /home/builder/.local/share/abuild /home/builder/packages "$WORK" \
  -name "${name}-${PKG_VERSION}*.apk" 2>/dev/null | head -1)
[ -n "$produced" ] || { echo "没产出 apk" >&2; tail -20 "$WORK/abuild.log" >&2; exit 1; }

# abuild 产出的名字是 <name>-<version>-r0.apk，改成带架构的
final="${name}-${PKG_VERSION}-${arch}.apk"
mkdir -p "$out"
cp "$produced" "$out/$final"
echo "$out/$final"
