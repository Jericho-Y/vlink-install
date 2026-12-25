#!/usr/bin/env bash
# VLink 1.0.11 | restore | HTTPS + SHA-256 + OpenSSL
# The release parameter is public. No user-supplied installer password is needed.
# Run "bash install_vlink.sh --check" to check the controller without running it.
set +x
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin LC_ALL=C.UTF-8
unset BASH_ENV ENV CDPATH LD_PRELOAD LD_LIBRARY_PATH OPENSSL_CONF OPENSSL_MODULES
die() { printf '%s\n' "$*" >&2; exit 1; }
readonly primary='https://github.com/Jericho-Y/vlink-install/releases/download/v1.0.11/' mirror='https://vlink.ovbin.net/install/'
check=0
if [[ ${1-} == --check ]]; then check=1; shift; fi
sources=("$primary" "$mirror")
case "${1-}" in
  ''|restore) ;;
  restore-vlink) sources=("$mirror" "$primary") ;;
  verify) [[ $check == 0 && $# == 2 && -t 0 && -t 1 && -t 2 ]] || die '请在受信电脑执行 bash install_vlink.sh verify SSH别名。' ;;
  *) die '启动参数与下载入口不匹配，请核对安装命令。' ;;
esac
[[ $# -le 1 || ${1-} == verify ]] || die '启动参数不正确。'
[[ $(uname -s) == Linux ]] || die '请在 Linux 主机上执行。'
[[ $check == 1 || ${1-} == verify || ( $EUID == 0 && -t 0 && -t 1 && -t 2 ) ]] || die '请在 Linux root 交互终端运行。'
for tool in openssl sha256sum mktemp stat bash timeout head; do
  command -v "$tool" >/dev/null || die "缺少 $tool，请安装该工具后重试。"
done
command -v curl >/dev/null || command -v wget >/dev/null || die '需要 curl 或 GNU wget。'
work=$(mktemp -d /var/tmp/vlink-fetch.XXXXXXXXXX) || die '无法建立受限临时目录。'
readonly work
cleanup() {
  rm -f -- "$work/parameter" "$work/controller" "$work/installer.sh"
  rmdir -- "$work"
}
trap cleanup EXIT
trap 'exit 130' HUP TERM INT
matches() {
  local sum
  [[ -f $1 && ! -L $1 && $(stat -c %s -- "$1") == "$2" ]] || return 1
  sum=$(sha256sum -- "$1") || return 1
  [[ ${sum%% *} == "$3" ]]
}
download() (
  # Limit only the payload. A process-wide RLIMIT_FSIZE also caps unrelated
  # files opened by system libraries. One extra byte makes overflow detectable.
  if command -v curl >/dev/null; then
    curl -qfsSL --proto '=https' --proto-redir '=https' --max-redirs 6 \
      --connect-timeout 12 --max-time 90 --max-filesize "$3" --output - "$1"
  else
    timeout 90 wget --no-config --no-netrc --no-hsts --https-only -q --max-redirect=6 \
      --timeout=20 --tries=1 -O - "$1"
  fi | head -c "$(($3+1))" > "$2"
)
fetch() {
  local base
  for base in "${sources[@]}"; do
    printf '正在校验 %s%s\n' "$base" "$1"
    if download "$base$1" "$2" "$3" </dev/null 2>/dev/null && matches "$2" "$3" "$4"; then
      return 0
    fi
    rm -f -- "$2"
    printf '%s\n' '该来源下载失败或摘要不匹配。' >&2
  done
  die '两个来源均未通过校验，已停止。请核对网络、系统时间和安装命令。'
}
fetch 'bootstrap-v1.0.11.txt' "$work/parameter" '65' '86cfdd616b3371422fd03b11fc27c0037bc7a7379e03f934b7cc296349df4296'
fetch 'restore-v1.0.11.enc' "$work/controller" '331472' '531a9fcccee5b39a61fe99ca9da1f906833e94a0196f30d691a8bda4fa1eccd3'
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 \
  -pass file:"$work/parameter" -in "$work/controller" -out "$work/installer.sh" \
  || die '解密失败，请核对 OpenSSL 版本和下载入口。'
matches "$work/installer.sh" '331440' 'a63e49423608f74f5ebbd5a72a6961b13e4304f4365ef3ddc0286a2be7603c3e' || die '安装程序摘要不匹配，已停止。'
bash -n "$work/installer.sh" || die '安装程序语法校验失败，已停止。'
if [[ $check == 1 ]]; then
  printf '%s\n' 'VLink 1.0.11 restore 核心校验通过。未执行安装，未下载业务组件。'
  exit 0
fi
bash "$work/installer.sh" "$@"
