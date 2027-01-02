#!/usr/bin/env bash
# VLink | bash vlink.sh [--check] [release code]
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set +x
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin LC_ALL=C.UTF-8
unset BASH_ENV ENV CDPATH LD_PRELOAD LD_LIBRARY_PATH
die() { printf '%s\n' "$*" >&2; exit 1; }
options=()
if [[ ${1-} == --check ]]; then options+=(--check); shift; fi
(( $# <= 1 )) || die '用法：bash vlink.sh [--check] [版本代号]'
version=${1-GJLS6G}
version=${version#v}
case "$version" in
  GJLS6G|$'\x31\x2e\x30\x2e\x31\x34\x2d\x72\x38') version=GJLS6G; commit=c1e60b59504bd043747c7adada61890ac58ebd87; pin=fd35d209f565097907e72c0ff40e7f70ca58f9170cda3cdfd36215739175af94 ;;
  CVHUUD|$'\x31\x2e\x30\x2e\x31\x34\x2d\x72\x37') version=CVHUUD; commit=5f683590b0fbcb5aa50b8c160c5f7e321f78639e; pin=6e4eddf65510464e160e86cb230efdb88fb8c9b5cde8f0a4a15beea1a674b7f5 ;;
  H7P9W3|$'\x31\x2e\x30\x2e\x31\x34\x2d\x72\x35') version=H7P9W3; commit=a9e9a5437288a7bc521604653393423f5d0b46fa; pin=b9c7abc34517a1cf8e58649f2d00c0782a1559aa48082bedf12669528f0a3139 ;;
  FM8Q3K|$'\x31\x2e\x30\x2e\x31\x34\x2d\x72\x34') version=FM8Q3K; commit=5ef348554387fc04ab7d20272b401eddac55c07a; pin=19bd67e1076a84e1d5bd6dbd264a28a46c68c6992de7c75589e2c415ef63e5c0 ;;
  VR7D2A|$'\x31\x2e\x30\x2e\x31\x34\x2d\x72\x32') version=VR7D2A; commit=d328b6030c5284c0fed25b0c355b8e40e86715c2; pin=1cc656ba35875e42597573999f9b19576d7268101fdc56c10e78ca88790958fd ;;
  TZ6KSM|$'\x31\x2e\x30\x2e\x31\x33\x2d\x72\x33') version=TZ6KSM; commit=2a127949e53820cd5f8db6841e3e3daa0a124419; pin=af512f46349c157ae87dd035a542ad4363f57278fbe20885e03c6f29ba2550d5 ;;
  G937J7|$'\x31\x2e\x30\x2e\x31\x33\x2d\x72\x32') version=G937J7; commit=f0d9beb4a3de7d0076e9c9b79c0bcd4eb8c4b002; pin=ff0e8ff880c3cff0a99c711703b3c18399f93a310353b5a9b8f86c14234e2e7d ;;
  R7FQ9C|$'\x31\x2e\x30\x2e\x31\x33') version=R7FQ9C; commit=0bf99bf9678eee98cae8870b2dd7f46530e2f20f; pin=a28a08c6c9ca67e5069655a0a6479398bbaf2b63306b8503b54967578f8dcf23 ;;
  NTRAU4|$'\x31\x2e\x30\x2e\x31\x32') version=NTRAU4; commit=43b4d523507695406ea9d096cbfb72aa42d424d6; pin=63124e2e1e91ecee308f684dbdaa1fab94e30a08e46760dd37445c12a5c5a865 ;;
  NH5T3N|$'\x31\x2e\x30\x2e\x31\x31') version=NH5T3N; commit=66952cd862f6a3f7a1a69a0d6f2d901542535f89; pin=ebe306f3aa4907fb24e3525568a51061f6991593fa8a812313491798e926a37d ;;
  QY3U25|$'\x31\x2e\x30\x2e\x31\x30') version=QY3U25; commit=bfae5ef576a4891928c9d9915437ddc824c2ef68; pin=7f8069282dc366eed5c5de83dcca7c4849d34cd0357f8fd3676b19d726ba6346 ;;
  MK9U5R|$'\x31\x2e\x30\x2e\x39\x2d\x72\x32') version=MK9U5R; commit=0633e81f78ea6a25aba7cecf4f54a4633e861126; pin=225f2fae96d4754be3e5ab369c3bcbfa564ffc28dbd14f8fd49821545ecb6263 ;;
  VD6CEE|$'\x31\x2e\x30\x2e\x39') version=VD6CEE; commit=2113295a8a89b6182c1eb42209e60bfdc4d10e4f; pin=83623f51a90dfb75b434298b9a6fdb9724595833cc5cb1d5402a99eca9c26ba6 ;;
  X4A8NT|$'\x31\x2e\x30\x2e\x38') version=X4A8NT; commit=136315417e17fb66b9ad28c913baa12ef2301cdf; pin=1c3654f44bd2b792bdbf099dc73eb7d704b1512876c4d8d443e3d9063837288f ;;
  M8SFTQ|$'\x31\x2e\x30\x2e\x37') version=M8SFTQ; commit=f8e4f174bf8137c898c84b0920a2ee1daf67396e; pin=b5ac341d0ccc88c12ac89e250157891788b3942c5af1e1f95cb23eb9602eeb8d ;;
  K3YERP|$'\x31\x2e\x30\x2e\x36') version=K3YERP; commit=0ba3d9d6ad960855c5a1f17f9c8be30c030834c1; pin=4ee6fe4840f0bd16a36c247ba21dd47591c920f009b15ef71cd164211e4ba1c2 ;;
  RKATUS|$'\x31\x2e\x30\x2e\x35\x2d\x72\x33') version=RKATUS; commit=0014f96ee895be28ba6ccb4512b560f2e2cd846d; pin=b9295339292e82691538961a79852c8fc369f88a82e7a705204c7226f7f056c3 ;;
  *) die '可用版本代号：GJLS6G CVHUUD H7P9W3 FM8Q3K VR7D2A TZ6KSM G937J7 R7FQ9C NTRAU4 NH5T3N QY3U25 MK9U5R VD6CEE X4A8NT M8SFTQ K3YERP RKATUS' ;;
esac
printf 'VLink %s\n' "$version"
if [[ $version != GJLS6G ]]; then
  printf '%s\n' '已选择历史版本，可能存在已知问题或未修复的安全风险。' >&2
fi
f=$(mktemp /var/tmp/vlink-entry.XXXXXXXXXX)
trap 'rm -f -- "$f"' EXIT
trap 'exit 130' HUP INT TERM
url="https://raw.githubusercontent.com/Jericho-Y/vlink-install/$commit/install/install_vlink.sh"
if command -v curl >/dev/null; then
  curl -qfsS --connect-timeout 8 --max-time 35 --retry 1 --max-filesize 65536 "$url" -o "$f"
elif command -v wget >/dev/null; then
  timeout 75 wget --no-config --no-netrc --no-hsts --https-only --max-redirect=0 \
    --timeout=15 --tries=2 -qO- "$url" | head -c 65537 >"$f"
else
  die '需要 curl 或 GNU wget。'
fi || die 'GitHub 入口下载失败，已停止。'
printf '%s  %s\n' "$pin" "$f" | sha256sum --check --status - || die '入口 SHA-256 校验失败，已停止。'
bash "$f" "${options[@]}" panel
