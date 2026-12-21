# Windows PowerShell 5.1 / PowerShell 7. No changes without an explicit verb.
[CmdletBinding()]
param([ValidateSet('status','install','verify','restore')][string]$Action='status')
$ErrorActionPreference='Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run on the Windows client.' }
$netsh=Join-Path $env:SystemRoot 'System32\netsh.exe'
function Read-LoopbackPolicy([string]$Store) {
    $rows = @(& $netsh interface ipv6 show prefixpolicies "store=$Store")
    if ($LASTEXITCODE) { throw "Cannot read $Store prefix policies." }
    $table = @{}
    foreach ($row in $rows) {
        if ($row -match '^\s*(\d+)\s+(\d+)\s+(\S+\/\d+)\s*$') {
            $table[$Matches[3]] = "$($Matches[1]) $($Matches[2])"
        }
    }
    return $table
}
function Set-LoopbackRank([int]$Value,[string]$Store) {
    & $netsh interface ipv6 set prefixpolicy 'prefix=::1/128' "precedence=$Value" 'label=0' "store=$Store" | Out-Null
    if ($LASTEXITCODE) { throw "Cannot set ::1/128 in $Store." }
}
function Test-UnrelatedPolicies($Before,$After) {
    foreach ($item in @($Before.Keys)+@($After.Keys)) {
        if ($item -ne '::1/128' -and $Before[$item] -ne $After[$item]) { throw "Unrelated prefix changed: $item" }
    }
}
function Get-LocalhostFirst {
    $ips = @([System.Net.Dns]::GetHostAddresses('localhost'))
    if (!$ips.Count -or @($ips | Where-Object { ![System.Net.IPAddress]::IsLoopback($_) }).Count) {
        throw 'Unexpected localhost resolution.'
    }
    $ips[0].IPAddressToString
}
$active=Read-LoopbackPolicy active
$persistent=Read-LoopbackPolicy persistent
$key='::1/128'
$first=Get-LocalhostFirst
Write-Output "Active rank/label: $($active[$key]); saved: $($persistent[$key]); first: $first"
if ($Action -eq 'status') { return }
if ($Action -eq 'verify') {
    if ($active[$key] -ne '34 0' -or $persistent[$key] -ne '34 0' -or $first -ne '127.0.0.1') {
        throw 'IPv4-first loopback policy is not verified.'
    }
    return
}
$admin=[Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if (!$admin.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Administrator rights required.' }
if ($active['::ffff:0:0/96'] -ne '35 4' -or $active[$key] -notin '50 0','34 0' -or
    ($persistent.Count -and $persistent[$key] -ne $active[$key]) -or
    (!$persistent.Count -and $active[$key] -ne '50 0')) {
    throw 'Custom prefix policy detected. No changes made.'
}
$target=if ($Action -eq 'install') {34} else {50}
if ($active[$key] -eq "$target 0") {
    if ($target -eq 34 -and $first -ne '127.0.0.1') { throw 'Check localhost resolution.' }
    return
}
$old=[int]($active[$key].Split(' ')[0])
try {
    Set-LoopbackRank $target persistent
    $now=Read-LoopbackPolicy active
    $saved=Read-LoopbackPolicy persistent
    Test-UnrelatedPolicies $active $now
    if ($persistent.Count) { Test-UnrelatedPolicies $persistent $saved }
    if ($now[$key] -ne "$target 0" -or $saved[$key] -ne "$target 0") { throw 'Rank verification failed.' }
    $first=Get-LocalhostFirst
    if ($target -eq 34 -and $first -ne '127.0.0.1') { throw 'IPv4 was not selected.' }
    Write-Output "Verified ::1/128 rank $target in both stores. First address: $first"
} catch {
    if ((Read-LoopbackPolicy persistent)[$key] -eq "$target 0") { Set-LoopbackRank $old persistent }
    if ((Read-LoopbackPolicy active)[$key] -eq "$target 0") { Set-LoopbackRank $old active }
    throw
}
