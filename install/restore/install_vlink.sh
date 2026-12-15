#!/usr/bin/env bash
# VLink 3.0.0-rc.2 · 自用版 · 新装、维护及原项目隔离恢复. Run downloaded Bash with an interactive terminal.
# Bash parses this complete function before any installation step can run.
vlink_install() {
set -euo pipefail
set +x
umask 077
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C.UTF-8
unset CDPATH BASH_ENV ENV PYTHONPATH PYTHONHOME LD_PRELOAD LD_LIBRARY_PATH
cd /
die(){ printf '%s\n' "$*" >&2; exit 1; }
[[ $# -le 1 ]] || die '只接受一个公开识别码，安装码请在提示后输入。'
case "${1-}" in
  ''|restore) origin=github ;;
  restore-vlink) origin=vlink ;;
  *) die '识别码不匹配。本入口使用 restore 或 restore-vlink，解密安装码请在提示后输入。' ;;
esac
[[ $EUID == 0 && -t 0 && -t 1 && -t 2 ]] || die '请在 Linux root 的 SSH 终端运行，安装码在提示后输入。'
[[ $(uname -sm) == 'Linux x86_64' && -r /etc/os-release ]] || die '需要 x86_64 Linux。'
os=$(awk -F= '$1=="ID"{gsub(/"/,"",$2);print $2}' /etc/os-release)
ver=$(awk -F= '$1=="VERSION_ID"{gsub(/"/,"",$2);print $2}' /etc/os-release)
printf '\nVLink 3.0.0-rc.2 · 自用版 · 新装、维护及原项目隔离恢复    %s %s\n' "$os" "$ver"
case "$os/$ver" in
 debian/12|debian/13|ubuntu/22.04|ubuntu/24.04|ubuntu/26.04) ;;
 *) die '支持 Debian 12/13 和 Ubuntu 22.04/24.04/26.04 LTS。未更改系统。' ;;
esac
[[ -d /run/systemd/system && $(cat /proc/1/comm) == systemd ]] || die '需要 systemd 运行环境。'
command -v curl >/dev/null || command -v wget >/dev/null || die '需要 curl 或 GNU wget。'
if ! /usr/bin/python3 -IB -c 'import sys,ssl,cryptography; assert sys.version_info >= (3,10)' 2>/dev/null || [[ ! -s /etc/ssl/certs/ca-certificates.crt ]]; then
  printf '%s\n' '引导需要 Python 3、python3-cryptography 和 CA 证书。经同意后只补齐缺少的包。'
  read -r -p '使用系统 APT 安装引导依赖？[y/N] ' yes
  [[ "$yes" == [yY] ]] || die '已取消。'
  missing=()
  for pkg in python3 python3-cryptography ca-certificates; do
    [[ $(dpkg-query -W -f='${db:Status-Status}' "$pkg" 2>/dev/null || :) == installed ]] || missing+=("$pkg")
  done
  ((${#missing[@]})) || die '已安装的解释器或证书异常，请先检查系统包。'
  export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l
  apt-get -q --error-on=any -o Acquire::Retries=2 update
  apt-get -q -y --no-remove --no-install-recommends install "${missing[@]}"
fi
stage=$(mktemp -d /var/tmp/vlink-start.XXXXXXXX) || die '无法建立受限目录。'
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 130' INT TERM HUP
cat >"$stage/open.py" <<'VLINK_LOADER'
"""Embedded in the public launcher. Only pre-authenticated releases may execute."""
import getpass
import hashlib
import hmac
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time
import warnings
import zipfile
from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes

GITHUB='https://github.com/Jericho-Y/vlink-install/releases/download/'
MIRROR='https://vlink.ovbin.net/install/'
CACHE=Path('/var/cache/vlink-start')
BLOCK=1024*1024
MAX_TIME=1800
WINDOW=35
RATE=48*1024
MAGIC=b'VLINK3\x00\x01'


def require(ok,what):
    if not ok:
        raise RuntimeError(what)


def check_file(file,size,pin):
    h=hashlib.sha256()
    if file.stat().st_size!=size:
        return False
    with file.open('rb') as stream:
        for b in iter(lambda:stream.read(BLOCK),b''):
            h.update(b)
    return hmac.compare_digest(h.hexdigest(),pin)


def transfer(url,file,size):
    partial=file.stat().st_size
    if shutil.which('curl'):
        cmd=['curl','-qfsSL','--proto','=https','--proto-redir','=https','--max-redirs','6',
             '--connect-timeout','12','--speed-time',str(WINDOW),'--speed-limit',str(RATE),
             '--max-time',str(MAX_TIME),'--max-filesize',str(size),'--output',str(file)]
        if partial:
            cmd+=['--continue-at','-']
    else:
        cmd=['wget','--no-config','--no-netrc','--https-only','-q','--max-redirect=6','--tries=1',
             '--timeout=15','-O',str(file)]
        if partial:
            cmd.append('--continue')
    with subprocess.Popen(cmd+[url],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,
                          stdin=subprocess.DEVNULL,env={'PATH':'/usr/bin:/bin','HOME':'/nonexistent',
                              'LANG':'C.UTF-8','WGETRC':'/dev/null'}) as job:
        begin=moment=time.monotonic()
        start=partial
        try:
            while job.poll() is None:
                length=file.stat().st_size
                now=time.monotonic()
                if length>size or now-begin>MAX_TIME:
                    return False
                if now-moment>=WINDOW:
                    if length-start<RATE*(now-moment):
                        return False
                    start,moment=length,now
                    print('  已取回 %d%%'%(100*length//size),flush=True)
                time.sleep(.35)
            return job.returncode==0
        finally:
            if job.poll() is None:
                job.kill()
                job.wait()


def fetch(urls,file,size,pin):
    for url in urls:
        print('下载源','新加坡备用源' if url.startswith(MIRROR) else 'GitHub',flush=True)
        if file.stat().st_size>=size:
            if check_file(file,size,pin):
                return
            file.write_bytes(b'')
        resume=file.stat().st_size>0
        if resume:
            print('  继续下载上次未完成的安装包。',flush=True)
        ok=transfer(url,file,size)
        if ok and check_file(file,size,pin):
            return
        # A server can ignore Range. A corrupted prefix also needs one clean request.
        if resume and (file.stat().st_size>=size or not ok):
            file.write_bytes(b'')
            if transfer(url,file,size) and check_file(file,size,pin):
                return
        if file.stat().st_size>=size:
            file.write_bytes(b'')
        print('  下载失败、持续低速或文件校验不符。',flush=True)
    raise RuntimeError('两处均未取得完整可信的安装包。再次运行同一入口可断点续传。')


def ctx(role,version):
    return b'vlink-v3/'+role.encode('ascii')+b'/'+version.encode('ascii')


def decrypt(file,plain,role,version,code,pin):
    identity=ctx(role,version)
    h=hashlib.sha256()
    with file.open('rb') as source, plain.open('xb') as target:
        header=source.read(len(MAGIC)+28)
        require(header.startswith(MAGIC) and len(header)==len(MAGIC)+28,'安装包头错误。')
        key=hashlib.pbkdf2_hmac('sha256',code,identity+header[len(MAGIC):len(MAGIC)+16],600000,32)
        end=source.seek(-16,2)
        dec=Cipher(algorithms.AES(key),modes.GCM(header[-12:],source.read(16))).decryptor()
        dec.authenticate_additional_data(identity+header)
        source.seek(len(header))
        while source.tell()<end:
            chunk=source.read(min(BLOCK,end-source.tell()))
            require(chunk,'密文不完整。')
            data=dec.update(chunk)
            target.write(data)
            h.update(data)
        data=dec.finalize()
        target.write(data)
        h.update(data)
    require(hmac.compare_digest(h.hexdigest(),pin),'解密后版本摘要异常。')


def extract(file,dest,role,version):
    dest.mkdir(mode=0o700)
    size=0
    seen=set()
    with zipfile.ZipFile(file) as z:
        for item in z.infolist():
            name=item.filename
            p=PurePosixPath(name)
            size+=item.file_size
            require(name==p.as_posix() and re.fullmatch(r'[A-Za-z0-9_./-]+',name)
                     and not p.is_absolute() and '..' not in p.parts and p.parts[0] in ('deployment','scripts')
                     and name not in seen and len(seen)<800 and size<=800*BLOCK
                     and stat.S_ISREG(item.external_attr>>16),'安装包目录或文件类型不符合要求。')
            seen.add(name)
            out=dest/name
            out.parent.mkdir(mode=0o700,parents=True,exist_ok=True)
            with z.open(item) as src, out.open('xb') as dst:
                shutil.copyfileobj(src,dst,BLOCK)
            if p.name=='mihomo':
                out.chmod(0o700)
    base=dest/'deployment/installer-v3'
    require((base/'edition').read_text().strip()==role and (base/'version').read_text().strip()==version
            and (base/'src/main.py').is_file() and (dest/'deployment/editions/owner/restore.py').exists()==(role=='restore'),
            '安装包和启动入口的版本不匹配。')


def main(role,version,pin,size,plainpin,origin='github'):
    import fcntl
    os.umask(0o077)
    require(os.geteuid()==0 and sys.stdin.isatty() and sys.stdout.isatty() and sys.stderr.isatty(),'必须在 root 交互终端运行。')
    require(role in ('panel','restore') and re.fullmatch(r'[0-9a-f]{64}',pin) and
            re.fullmatch(r'[\da-z.-]{1,40}',version) and 48<int(size)<600*BLOCK,'入口参数错误。')
    size=int(size)
    stage=Path(__file__).resolve(strict=True).parent
    require(stage.stat().st_uid==0 and not stage.stat().st_mode&0o077,'临时目录不可信。')
    CACHE.mkdir(mode=0o700,exist_ok=True)
    for d in (CACHE,*CACHE.parents):
        require(d.resolve()==d and d.is_dir() and d.stat().st_uid==0 and not d.stat().st_mode&0o022,'下载目录不可信。')
    require(not CACHE.stat().st_mode&0o077,'下载目录权限过宽。')
    require(shutil.disk_usage(stage).free>2*size+650*BLOCK and shutil.disk_usage(CACHE).free>size,'下载和解压空间不足。')
    partial=CACHE/(pin+'.part')
    fd=os.open(partial,os.O_RDWR|os.O_NOFOLLOW|os.O_CREAT,0o600)
    st=os.fstat(fd)
    require(stat.S_ISREG(st.st_mode) and st.st_nlink==1 and st.st_uid==0 and not st.st_mode&0o077,'安装包缓存异常。')
    try:
        fcntl.flock(fd,fcntl.LOCK_EX|fcntl.LOCK_NB)
    except OSError:
        raise RuntimeError('同版安装包正在下载。') from None
    name=role+'-v'+version+'.enc'
    require(origin in ('github','vlink'),'下载源无效。')
    sources=(GITHUB+'v'+version+'/'+name,MIRROR+name)
    fetch(sources if origin=='github' else sources[::-1],partial,size,pin)
    plain=stage/'sealed.zip'
    with warnings.catch_warnings():
        warnings.simplefilter('error',getpass.GetPassWarning)
        for attempt in range(3):
            raw=getpass.getpass('输入本版固定安装码（输入隐藏） ').strip()
            try:
                if not re.fullmatch('[0-9a-f]{32}',raw):
                    raise InvalidTag()
                decrypt(partial,plain,role,version,raw.encode(),plainpin)
                del raw
                break
            except InvalidTag:
                plain.unlink(missing_ok=True)
                print('安装码或认证标签不符。',flush=True)
        else:
            raise RuntimeError('未通过安装码验证，未执行部署。')
    extract(plain,stage/'app',role,version)
    plain.unlink()
    partial.unlink()
    os.close(fd)
    print('已核对安装包版本、完整性和安装码。',flush=True)


if __name__=='__main__':
    try:
        main(*sys.argv[1:])
    except (EOFError,KeyboardInterrupt):
        sys.exit('已取消，可重新运行同一入口。')
    except Exception as exc:
        sys.exit(str(exc) if type(exc)==RuntimeError else '安装包处理未完成。'+type(exc).__name__)

VLINK_LOADER
/usr/bin/python3 -IB "$stage/open.py" 'restore' '3.0.0-rc.2' '46b772f3acb3df59db648862e46aa4db98bb8719d62134a35347e8a3fd894cc7' '175148783' '17ed894c0ddaa6d4b8d29040b0c63e7853dfba3df129ce405d1921cd39a01f81' "$origin"
/usr/bin/python3 -IB "$stage/app/deployment/installer-v3/src/main.py"
}
vlink_install "$@"
