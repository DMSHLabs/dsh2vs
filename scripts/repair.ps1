#Requires -Version 5.1
<#
.SYNOPSIS
  dsh2vs 故障修复：只杀掉 dsh2vs 的 dotnet 进程，再重新武装计划任务。
.DESCRIPTION
  由 watchdog-hidden.vbs 在健康检查连续失败时调用（正常路径不会走到这里，所以
  PowerShell 的启动开销无所谓）。
  关键点：只杀命令行里带 Dsh2Vs.Server.dll 的 dotnet，绝不动机器上其他 dotnet 进程。
#>
[CmdletBinding()]
param(
    [string]$TaskName = 'dsh2vs'
)

$ErrorActionPreference = 'Continue'
$log = 'D:\Projects\dsh2vs\artifacts\watchdog.log'
$Utf8 = New-Object System.Text.UTF8Encoding($false)

function Log {
    param([string]$m)
    $line = '{0} [repair] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m
    Write-Host $line
    try { [IO.File]::AppendAllText($log, $line + "`r`n", $Utf8) } catch { }
}

Log '--- repair start ---'

# 1) 精确定位桥进程（只认命令行含 Dsh2Vs.Server.dll 的 dotnet）
$targets = Get-CimInstance Win32_Process -Filter "Name='dotnet.exe'" -ErrorAction SilentlyContinue |
           Where-Object { $_.CommandLine -match 'Dsh2Vs\.Server\.dll' }
if ($targets) {
    foreach ($p in $targets) {
        Log ("kill dotnet PID={0}" -f $p.ProcessId)
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
    }
} else {
    Log 'no dsh2vs dotnet process found'
}
Start-Sleep -Seconds 1

# 2) 结束并重新启动任务（wscript 循环被杀后由任务重新拉起）
$stopped = $false
try {
    $t = Get-ScheduledTask -TaskName $TaskName -ErrorAction Stop
    if ($t.State -eq 'Running') {
        Log 'ending scheduled task instance'
        Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 1
        $stopped = $true
    }
} catch {
    Log ("could not query/stop task: {0}" -f $_.Exception.Message)
}

Log ("starting scheduled task {0}" -f $TaskName)
Start-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

$st = (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue).State
Log ("task state after start: {0}  (stoppedFirst={1})" -f $st, $stopped)

# 3) 等端口就绪
$ok = $false
for ($i = 0; $i -lt 20; $i++) {
    Start-Sleep -Milliseconds 500
    try {
        $r = Invoke-WebRequest -Uri 'http://127.0.0.1:8790/healthz' -UseBasicParsing -TimeoutSec 2
        if ($r.StatusCode -eq 200) { $ok = $true; Log ("healthy after {0:N1}s" -f (($i + 1) * 0.5)); break }
    } catch { }
}

if ($ok) { Log '--- repair ok ---'; exit 0 }
Log '--- repair FAILED (healthz still down) ---'
exit 2
