#!/usr/bin/env bash
# VLink | bash vlink.sh [--check] [version]
set +x
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin LC_ALL=C.UTF-8
unset BASH_ENV ENV CDPATH LD_PRELOAD LD_LIBRARY_PATH
die() { printf '%s\n' "$*" >&2; exit 1; }
options=()
if [[ ${1-} == --check ]]; then options+=(--check); shift; fi
(( $# <= 1 )) || die '用法：bash vlink.sh [--check] [版本号]'
version=${1-1.0.12}
version=${version#v}
case "$version" in
  1.0.12) commit=43b4d523507695406ea9d096cbfb72aa42d424d6; pin=63124e2e1e91ecee308f684dbdaa1fab94e30a08e46760dd37445c12a5c5a865 ;;
  1.0.11) commit=66952cd862f6a3f7a1a69a0d6f2d901542535f89; pin=ebe306f3aa4907fb24e3525568a51061f6991593fa8a812313491798e926a37d ;;
  1.0.10) commit=bfae5ef576a4891928c9d9915437ddc824c2ef68; pin=7f8069282dc366eed5c5de83dcca7c4849d34cd0357f8fd3676b19d726ba6346 ;;
  1.0.9-r2) commit=0633e81f78ea6a25aba7cecf4f54a4633e861126; pin=225f2fae96d4754be3e5ab369c3bcbfa564ffc28dbd14f8fd49821545ecb6263 ;;
  1.0.9) commit=2113295a8a89b6182c1eb42209e60bfdc4d10e4f; pin=83623f51a90dfb75b434298b9a6fdb9724595833cc5cb1d5402a99eca9c26ba6 ;;
  1.0.8) commit=136315417e17fb66b9ad28c913baa12ef2301cdf; pin=1c3654f44bd2b792bdbf099dc73eb7d704b1512876c4d8d443e3d9063837288f ;;
  1.0.7) commit=f8e4f174bf8137c898c84b0920a2ee1daf67396e; pin=b5ac341d0ccc88c12ac89e250157891788b3942c5af1e1f95cb23eb9602eeb8d ;;
  1.0.6) commit=0ba3d9d6ad960855c5a1f17f9c8be30c030834c1; pin=4ee6fe4840f0bd16a36c247ba21dd47591c920f009b15ef71cd164211e4ba1c2 ;;
  1.0.5-r3) commit=0014f96ee895be28ba6ccb4512b560f2e2cd846d; pin=b9295339292e82691538961a79852c8fc369f88a82e7a705204c7226f7f056c3 ;;
  *) die '请选择已收录的版本：1.0.12 1.0.11 1.0.10 1.0.9-r2 1.0.9 1.0.8 1.0.7 1.0.6 1.0.5-r3' ;;
esac
printf 'VLink %s\n' "$version"
if [[ $version != 1.0.12 ]]; then
  printf '%s\n' '已选择历史版本，可能存在已知问题或未修复的安全风险。' >&2
fi
f=$(mktemp /var/tmp/vlink-entry.XXXXXXXXXX)
trap 'rm -f -- "$f"' EXIT
trap 'exit 130' HUP INT TERM
curl -qfsS --connect-timeout 8 --max-time 35 --retry 1 --max-filesize 65536 \
  "https://raw.githubusercontent.com/Jericho-Y/vlink-install/$commit/install/install_vlink.sh" -o "$f" \
  || die 'GitHub 入口下载失败，已停止。'
printf '%s  %s\n' "$pin" "$f" | sha256sum --check --status - || die '入口 SHA-256 校验失败，已停止。'
bash "$f" "${options[@]}" panel
