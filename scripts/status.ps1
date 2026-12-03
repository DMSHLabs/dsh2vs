#Requires -Version 5.1
<#
.SYNOPSIS
  dsh2vs 桥状态一目了然 —— 双击桌面「dsh2vs 状态」即可。
.DESCRIPTION
  桥现在以后台隐藏方式运行（不再占一个终端窗口），所以用这个脚本确认它到底在不在。
  只读检查，不改任何东西。
#>
[CmdletBinding()]
param([switch]$NoPause)

$ErrorActionPreference = 'SilentlyContinue'
$port = 8790
$url  = "http://127.0.0.1:$port/healthz"

function Line { param($t) Write-Host ('-' * 68) -ForegroundColor DarkGray; if($t){ Write-Host $t -ForegroundColor Cyan } }

Clear-Host
Write-Host "dsh2vs (Visual Studio 桥) 状态检查   $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor White
Write-Host ""

# ---------- 1. HTTP 健康 ----------
Line "1. HTTP 健康检查  $url"
$ok = $false
try {
    $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 4
    if ($r.StatusCode -eq 200) {
        $ok = $true
        $j = $r.Content | ConvertFrom-Json
        Write-Host "   [正常] HTTP 200" -ForegroundColor Green
        Write-Host "   status         : $($j.status)"
        Write-Host "   version        : $($j.version)"
        Write-Host "   startedAt      : $($j.startedAt)"
        $started = [datetime]::Parse($j.startedAt)
        Write-Host ("   已运行         : {0:N1} 小时" -f ((Get-Date) - $started).TotalHours)
        Write-Host "   当前工作区     : $($j.currentWorkspace)"
        Write-Host "   可用工作区     : $(($j.workspaces | ForEach-Object { $_.name }) -join ', ')"
        if ($j.msbuild) { Write-Host "   MSBuild        : $($j.msbuild)" }
    }
} catch {
    Write-Host "   [异常] 无法访问 $url" -ForegroundColor Red
    Write-Host "   $($_.Exception.Message)" -ForegroundColor DarkRed
}

# ---------- 2. 端口归属 ----------
Line "2. 端口 $port 归属"
$conn = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
if ($conn) {
    Write-Host "   [正常] $($conn.LocalAddress):$port 由 PID $($conn.OwningProcess) 监听" -ForegroundColor Green
} else {
    Write-Host "   [异常] 没有进程监听 $port" -ForegroundColor Red
}

# ---------- 3. 进程链 ----------
Line "3. 进程链（wscript 隐藏启动器 -> dotnet）"
$dotnet = Get-CimInstance Win32_Process -Filter "Name='dotnet.exe'" |
          Where-Object { $_.CommandLine -match 'Dsh2Vs\.Server\.dll' }
if ($dotnet) {
    foreach ($p in $dotnet) {
        $parent = Get-CimInstance Win32_Process -Filter "ProcessId=$($p.ParentProcessId)" -ErrorAction SilentlyContinue
        Write-Host "   [正常] dotnet  PID=$($p.ProcessId)  启动于 $($p.CreationDate)" -ForegroundColor Green
        Write-Host "          父进程=$($parent.Name) (PID=$($p.ParentProcessId))"
        Write-Host "          工作目录参数: $(if($p.CommandLine -match '--Dsh2Vs:WorkspaceRoot="?([^"\s]+)'){$matches[1]}else{'-'})"
        Write-Host "          可见窗口: $(if((Get-Process -Id $p.ProcessId).MainWindowHandle -ne 0){'有（应已隐藏）'}else{'无（已隐藏，正常）'})"
    }
} else {
    Write-Host "   [异常] 没有 Dsh2Vs.Server 进程" -ForegroundColor Red
}
$wscript = Get-CimInstance Win32_Process -Filter "Name='wscript.exe'" |
           Where-Object { $_.CommandLine -match 'serve-hidden\.vbs' }
if ($wscript) { Write-Host "   [正常] wscript 守护 PID=$($wscript.ProcessId)" -ForegroundColor Green }

# ---------- 4. 计划任务 ----------
Line "4. 计划任务"
foreach ($n in 'dsh2vs', 'dsh2vs-watchdog') {
    $t = Get-ScheduledTask -TaskName $n -ErrorAction SilentlyContinue
    if (-not $t) { Write-Host "   [缺失] $n" -ForegroundColor Red; continue }
    $i = $t | Get-ScheduledTaskInfo
    $color = if ($t.State -eq 'Running' -or $t.State -eq 'Ready') { 'Green' } else { 'Yellow' }
    Write-Host ("   [{0}] {1,-16} State={2}  LastRun={3}  LastResult={4}" -f $t.State, $n, $t.State, $i.LastRunTime, $i.LastTaskResult) -ForegroundColor $color
    if ($n -eq 'dsh2vs-watchdog') { Write-Host "         下次守护检查: $($i.NextRunTime)" }
}

# ---------- 5. 结论 ----------
Line "5. 结论"
if ($ok -and $conn -and $dotnet) {
    Write-Host "   >>> 桥在正常运行（后台隐藏，不需要窗口）" -ForegroundColor Green
} elseif ($dotnet -and -not $ok) {
    Write-Host "   >>> 进程在但 HTTP 不通，可能正在启动或异常；5 分钟内看门狗会自动重启" -ForegroundColor Yellow
} else {
    Write-Host "   >>> 桥没有运行。修复：schtasks /run /tn dsh2vs" -ForegroundColor Red
}
Write-Host ""

if (-not $NoPause) {
    Write-Host "按任意键关闭..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
}
