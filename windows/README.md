# Windows 本机登录回调

当浏览器跳到 `localhost` 后连接失败，先检查登录期间应用是否只监听 `[::1]`。在 Windows 的部分 Mihomo 版本中，严格路由与关闭 TUN IPv6 同时生效时，系统过滤器可能连 IPv6 回环也一起拦截。即使订阅已将 `::1/128` 设为直连也可能发生。

仅在需要的 Windows 电脑上使用 [localhost.ps1](localhost.ps1)。Linux 安装器只显示说明，不会远程修改客户端。脚本对这台电脑的所有用户生效。它把 `::1/128` 的优先级由 50 调为 34，保留标签 0 和 IPv4 映射前缀的优先级 35。它不调整公网地址优先级、代理、DNS、路由表、防火墙或订阅。只支持识别出的标准配置，遇到自定义策略请先人工核对。

## 应用和检查

从固定发行标签下载脚本，在 PowerShell 7 中检查文件和策略。遵守本机脚本执行策略，若不允许运行，请交由管理员处理。

```powershell
Get-FileHash .\localhost.ps1 -Algorithm SHA256
.\localhost.ps1 status
```

核对本版文件 SHA-256 为 `b097f98cc8bb032f082df14b29a5af82ee71b2a6e7ed6bbcc58de168c873bc79`。用管理员 PowerShell 7 执行一次安装，再验证。

```powershell
.\localhost.ps1 install
.\localhost.ps1 verify
```

预期当前和持久策略均为 `34 0`，首选地址为 `127.0.0.1`。重启后可再次运行 verify。退出旧的登录等待，在应用内重新发起授权，勿转发或复用旧回调地址。只绑定 IPv6 或自行决定地址顺序的应用不适用。另查实际代理出口和物理网卡 DNS 防护，verify 只核对本机策略和解析顺序。

## 恢复

需要恢复原优先级时使用管理员 PowerShell 7 运行 `.\localhost.ps1 restore`，再用 status 检查。原先没有显式持久项时，恢复后会显式保存 Windows 默认值 50。不要清空整张前缀策略表。
