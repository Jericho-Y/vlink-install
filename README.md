# VLink 安装与维护

[下载 1.0.12](https://github.com/Jericho-Y/vlink-install/releases/tag/v1.0.12) · [直接校验](#下载后先校验) · [遇到问题](#遇到问题)

VLink 在你管理的 Linux 服务器上部署管理后台、用户网站和节点。 新建和重建的节点容器通过本机 127.0.0.2 直连 Cloudflare 官方加密 DNS。部署需要本机该回环地址的 TCP 和 UDP 53 端口可用，且可访问官方 DoH。可以在同一台机器上安装，也可以让不同服务器分别承担管理和节点工作。这个仓库提供官方安装入口、发布记录和校验值。

**1.0.12 按需下载。** 网站包约 16.1 MiB，保留启动必需的 Composer 依赖。首次需要验收线路时再自动取回约 22.2 MiB 的 Mihomo，无法取得时待验收节点保持隐藏。节点和自动证书组件按配置下载。

入口启动后按服务器实际网络比较可用来源。大组件先取小样本，过慢或停滞时尝试其他来源，仍核对长度和 SHA-256。部分有可信摘要的 Debian、Ubuntu、Docker 软件包可临时使用国内或境外镜像。单一来源和第三方工具内部下载不保证切换。

运行 `vlink runtime` 或在本版维护菜单选择运行环境检查。原生站点可在确认后自动下载同系列 PHP 和配套扩展，验证通过并备份后短暂停止本站 PHP、队列和调度进行切换。检查或下载失败可保留原环境，切换失败会尝试回滚。共享组件、宝塔软件和节点只检查，未设置定时升级。本版未运行安装、测速、升级或回滚测试。

**从 1.0.11 起支持安装时自动修复网站依赖。** 新装或主动升级网站时，若 Composer 报告安全公告，安装器会在临时目录尝试更新涉及的生产依赖。只接受原仓库的稳定版本，不跨主版本，不增删包。新组合需通过安全复查、PHP 环境检查和网站启动检查。成功时终端列出变更前后的版本。

未发现公告时沿用随包版本。无法查询公告、找不到符合要求的组合、下载或验证失败时，向导会提示风险并用随包版本继续。此时安全风险可能仍然存在。随包文件损坏、PHP 环境不满足要求或回退时发现文件被外部修改仍会停止。没有后台更新任务，已安装的用户自行决定是否升级 VLink。

**1.0.9-r2 或 1.0.10 在建库前的 audit 步骤中断**时，请保留安装记录和项目目录，在原服务器重新下载同类入口，选择「核对建库前的安装记录，重新审计新版依赖并继续安装」。请准备首次设置的管理员密码。其他中断位置请先核对原版记录。

[Windows 客户端说明](windows/README.md)　Windows 上若严格路由拦截 localhost 登录回调，可在客户端单独设置 IPv4 回环优先。保留 TUN、严格路由和 DNS 防护。Linux 安装器不会改动客户端。

常规版和恢复版新装时，个人套餐默认按订阅生效日每月重置。后台新建套餐同样默认使用此方式。自定义套餐还可选每月 1 日 00:00 重置或有效期内不重置。已有套餐的重置方式保持原样。

日期按北京时间计算。1 月 31 日 18:42 开通，平年 2 月取 28 日，闰年取 29 日，3 月恢复为 31 日，时刻始终为 18:42。手动续费和自动续费都从有效期末顺延，提前续费保留原周期。到期后重新开通按新的生效时间计算。到期时没有续费，就不会再发放流量。

已完成安装的受管实例可用同类入口选择升级。若 1.0.5 安装尚未完成，请先用[原版入口](https://github.com/Jericho-Y/vlink-install/tree/v1.0.5-r3/install)继续安装。保留站点、数据库和安装记录。

## 开始安装

**推荐用双源命令安装或升级**

在 Linux 服务器的 root 交互终端运行，需 Bash 4.3+、curl 和 sha256sum。GitHub 与新加坡备用源同时下载同一提交的入口。先通过 SHA-256 校验的脚本只运行一次。每路连接限时 5 秒，每路最多下载 15 秒。两个入口都失败时停止，不运行本地旧文件。退出时清理临时目录。

~~~bash
bash -c 'c=43b4d523507695406ea9d096cbfb72aa42d424d6; h=63124e2e1e91ecee308f684dbdaa1fab94e30a08e46760dd37445c12a5c5a865; d=$(mktemp -d /tmp/vlink.XXXXXXXX) || exit 1; trap "wait; rm -f $d/a $d/b $d/run; rmdir $d" EXIT; get(){ curl -qfs --connect-timeout 5 -m 15 --max-filesize 65536 "$2" -o "$d/$1" && echo "$h  $d/$1" | sha256sum -c --status - && ln "$d/$1" "$d/run" 2>/dev/null; }; get a https://raw.githubusercontent.com/Jericho-Y/vlink-install/$c/install/install_vlink.sh & get b https://vlink.ovbin.net/install/$c.sh & wait -n || wait; [ -f "$d/run" ] || { echo "两个入口均未下载成功或校验失败" >&2; exit 1; }; bash "$d/run" panel'
~~~

**手动选择单个来源**

在 **Linux 服务器的 root 交互终端** 中执行下列任意一条命令。请先进入由 root 管理的空目录，命令会在当前目录写入 `install_vlink.sh`。建议先对有业务的主机做好备份。

**GitHub**

```bash
curl -qfsS https://raw.githubusercontent.com/Jericho-Y/vlink-install/main/install/install_vlink.sh -o install_vlink.sh && bash install_vlink.sh panel
```

**新加坡备用源**

```bash
curl -qfsS https://vlink.ovbin.net/install/install_vlink.sh -o install_vlink.sh && bash install_vlink.sh panel-vlink
```

如果系统只有 GNU wget，可使用以下命令。

```bash
wget -O install_vlink.sh https://vlink.ovbin.net/install/install_vlink.sh && bash install_vlink.sh panel-vlink
```

入口启动后可自动比较来源。若手动指定的来源无法下载入口，请使用上方双源命令。

| 选项 | 安装内容 | 适用情况 |
| --- | --- | --- |
| 1 | 管理后台和用户网站 | 先建站，稍后再添加节点 |
| 2 | 管理后台、用户网站和本机节点 | 只有一台服务器，想同时建站和部署节点 |
| 3 | 节点 | 已经有平台，并有权接入新服务器 |
| M | 环境检查和备份恢复 | 先检查机器，或从已有备份恢复 |

系统支持 x86_64、使用 systemd 的 Debian 12 / 13 及 Ubuntu 22.04 / 24.04 / 26.04 LTS。需有 Bash、OpenSSL、系统 CA 证书和 curl 或 GNU wget。安装组件和检查依赖需要联网。网站和 HY2 需有效的 TLS 证书，独立 VLESS 节点无需申请网站证书。

安装器先读取 CPU、可用内存、Swap、磁盘和现有服务。它会列出建议和变更范围，经确认后再处理 Swap、BBR 等主机设置，核对持久化配置，最后安装所需组件、调整项目参数并部署。**没有最低总内存限制**。小内存主机可按建议增加 Swap，实际容量仍受磁盘、内核支持和业务负载影响。

## 下载后先校验

如果只想验证下载，请先单独执行上方命令中 `&&` 左侧的部分，再运行下面的命令。

```bash
sha256sum install_vlink.sh
bash install_vlink.sh --check
```

也可执行 `bash install_vlink.sh --check panel-vlink` 检查备用入口。检查可使用普通用户，会取回公开参数和加密核心，验证长度和 SHA-256，解密后核对明文摘要并检查 Bash 语法。检查结束后清理临时文件，不启动安装或下载业务组件。

| 1.0.12 入口 | SHA-256 |
| --- | --- |
| [常规安装](install/install_vlink.sh) | `63124e2e1e91ecee308f684dbdaa1fab94e30a08e46760dd37445c12a5c5a865` |
| [历史归档恢复](install/restore/install_vlink.sh) | `099cdd53b3aab6a0e8a2210764f340de2f54fae51a287a134fc79a243f03b46f` |

每个入口仅包含下载、校验、自动解密和启动所需的通用逻辑。**无需安装码**。公开参数随版本提供，安装主机可以取得解密后的程序。请从可信来源取得入口或独立核对摘要。组件包含依赖、上游源码及相应许可证，详见[版本附件](https://github.com/Jericho-Y/vlink-install/releases/tag/v1.0.12)。

## 维护和恢复

安装后在同一台主机以 root 运行 `vlink`。用 `vlink info` 查看实例状态，用 `vlink optimize` 查看优化建议。下载新入口不会自动升级正在运行的实例。升级前请保存备份和独立恢复密钥。

仅持有兼容的历史加密归档和配套恢复密钥时，才需要下面的恢复入口。新装可使用上面的常规入口，升级请使用与原安装相同类型的入口。恢复工具不附带任何业务数据、密钥或节点身份。

<details>
<summary>历史归档恢复命令</summary>

**GitHub**

```bash
curl -qfsS https://raw.githubusercontent.com/Jericho-Y/vlink-install/main/install/restore/install_vlink.sh -o install_vlink.sh && bash install_vlink.sh restore
```

**新加坡备用源**

```bash
curl -qfsS https://vlink.ovbin.net/install/restore/install_vlink.sh -o install_vlink.sh && bash install_vlink.sh restore-vlink
```

在新主机选择 M 后按归档类型继续。可用 `bash install_vlink.sh --check restore` 或 `bash install_vlink.sh --check restore-vlink` 检查对应核心。备份解密仍需原密钥。

</details>

旧的 `panel.sh`、`v3.sh` 兼容常规入口，`restore.sh`、`r3.sh` 兼容恢复入口。新安装请直接使用上方命令。历史提交及旧版本附件仍使用各自原有格式。

## 遇到问题

- 如果看到「预期 HTTP 403，实际 HTTP 504」，请保留站点、数据库和安装记录。使用对应版本的同类入口，选择从中断位置继续。若仍出现 504，请检查本站 PHP-FPM、队列和主机负载。切勿放开后台访问权限。
- 本机 HTTPS 检查超时时，按提示核对站点、PHP-FPM、主机负载和可用内存。保留原安装记录，再从同一入口继续。
- 如果上次停在「未观察到成功执行的调度任务」，保留原站点、数据库和安装记录，使用对应版本的同类入口继续安装。向导会再次核实调度任务和定时器。若服务本身失败，先按错误信息排查。
- 组件下载中断时可重跑相同命令。只要仍有进展，慢速本身不会触发切源。单次下载仍有超时限制。遇到摘要或证书错误，请核对服务器时间、网络和入口版本，保留校验。
- 1.0.4 在首次下载组件或建库前的 Composer 审计步骤中断，或 1.0.2、1.0.3 在依赖安装阶段中断时，保留原安装记录、站点和数据库，重新下载同类入口。向导核对原版文件、记录和断点状态，已有专用库时还会核对空库。核对新版依赖后继续。其他版本的中断请先用原版本检查。请勿删除状态文件、重建原库或关闭审计。
- 节点已安装但仍隐藏时，请按提示从独立环境验收后再发布。端口、云防火墙、解析和证书都可能影响访问。
- 反馈时提供系统版本、入口版本、所选步骤和脱敏后的错误。请勿公开完整日志、个人邮箱、IP、管理路径、订阅、密钥、密码或备份。
