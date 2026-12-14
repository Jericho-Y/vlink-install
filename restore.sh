#!/usr/bin/env bash
# VLink · 自用恢复版 · 2026.12.14 RC2
set +x
set -euo pipefail
umask 077
unset GH_TOKEN GITHUB_TOKEN INSTALL_CODE
export LC_ALL=C.UTF-8
role=restore
file=restore-rc2.enc
size=72576
cipher_sha=a5d8499718697e58de3e7ec6a0e79671a6480755907356979c8d008d7e5d021d
plain_sha=03bddd8c1291a2ec90a6758457111b2772f4e8cbc3e86863355cb8b376f0583a
stop(){ echo "VLink  $*" >&2; exit 1; }
if (( $# > 1 )); then stop "只接受一个可选安装码。"; fi
if (( $# == 1 )); then INSTALL_CODE=$1; shift; fi
for tool in python3 openssl sha256sum timeout mktemp; do
  command -v "$tool" >/dev/null || stop "请先安装 $tool。"
done
if ! command -v curl >/dev/null && ! command -v wget >/dev/null; then
  stop "需要 curl 或 wget。"
fi
if [[ $role == restore ]]; then
  python3 -IB -c 'import sys,cryptography;sys.exit(sys.version_info<(3,11) or int(cryptography.__version__.split(".")[0])<42)' 2>/dev/null ||
    stop "自用恢复需要 Python 3.11+ 及该解释器可用的 cryptography 42+。"
else
  python3 -IB -c 'import sys;sys.exit(sys.version_info<(3,10))' || stop "新装需要 Python 3.10+。"
fi
echo 'VLink  自用恢复版'
echo '仅用于隔离恢复。请准备相应的单机加密备份和独立密钥，不自动上线。'
tmp=$(mktemp -d)
trap 'rm -f -- "$tmp/package.enc" "$tmp/app.pyz"; rmdir -- "$tmp"' EXIT
trap 'exit 130' INT TERM HUP
get(){
  local url="$1/$file"
  if command -v curl >/dev/null; then
    curl -qfsS --proto '=https' --connect-timeout 10 -m 150 -y 20 -Y 65536 --max-filesize "$size" -o "$tmp/package.enc" "$url" || return 1
  else
    timeout 150 wget --no-config -q -T 15 -t 1 --max-redirect=0 -O "$tmp/package.enc" "$url" || return 1
  fi
  printf '%s  %s\n' "$cipher_sha" "$tmp/package.enc" | sha256sum -c --status
}
echo '从 GitHub 下载安装包…'
if ! get 'https://raw.githubusercontent.com/Jericho-Y/vlink-install/main'; then
  echo 'GitHub 下载失败、超时或摘要不符，正在尝试备用服务器…'
  get 'https://vlink.ovbin.net/install' || stop "两处均未取得可信安装包，已停止。"
fi
if [[ -z ${INSTALL_CODE:-} ]]; then
  IFS= read -rsp '请输入自用恢复版固定安装码（输入不显示） ' INSTALL_CODE || stop '未提供安装码。'
  echo
fi
[[ $INSTALL_CODE =~ ^[a-f0-9]{32}$ ]] || stop '安装码格式不符。'
# The code travels over a private pipe. Authenticate before decrypting, then
# pin the decrypted zipapp independently. No network request receives the code.
if ! printf '%s\n' "$INSTALL_CODE" | python3 -IB -c '
import hashlib,hmac,os,subprocess,sys
from pathlib import Path
src,out,role,pin=sys.argv[1:]
code=sys.stdin.buffer.readline().rstrip(b"\n")
blob=Path(src).read_bytes()
body,tag=blob[:-32],blob[-32:]
key=hashlib.pbkdf2_hmac("sha256",code,b"vlink-auth-v1/"+role.encode()+body[8:16],600000)
if not hmac.compare_digest(hmac.digest(key,body,"sha256"),tag):
    sys.exit(1)
r,w=os.pipe()
os.write(w,code+b"\n")
os.close(w)
try:
    p=subprocess.run(["openssl","enc","-d","-aes-256-cbc","-md","sha256","-pbkdf2","-iter","600000","-pass",f"fd:{r}"],input=body,pass_fds=(r,),capture_output=True)
finally:
    os.close(r)
if p.returncode or hashlib.sha256(p.stdout).hexdigest()!=pin:
    sys.exit(2)
with open(out,"xb") as f:
    f.write(p.stdout)
' "$tmp/package.enc" "$tmp/app.pyz" "$role" "$plain_sha"; then
  stop "解密校验失败。请检查安装码是否与版本相符，以及 OpenSSL 是否支持 PBKDF2。"
fi
unset INSTALL_CODE
echo '安装包校验通过，进入自用恢复版向导。'
python3 -IB "$tmp/app.pyz"
