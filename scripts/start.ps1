#Requires -Version 5.1
<#
.SYNOPSIS
  Runs dsh2vs in this console (Ctrl+C to stop). For the always-on service, run
  .\scripts\install-service.ps1 instead — it registers the hidden wscript launchers.

.DESCRIPTION
  Defaults to the Debug build so a console session can be attached to a debugger.
  Pass -Configuration Release to run the optimized build instead.

.EXAMPLE
  .\scripts\start.ps1 -Workspace D:\Projects\MyCppRepo
  .\scripts\start.ps1 -Workspace D:\Projects\MyCppRepo -Port 8790 -Build
  .\scripts\start.ps1 -Workspace D:\Projects\MyCppRepo -Configuration Release
#>
[CmdletBinding()]
param(
    [string]$Workspace = (Get-Location).Path,
    [int]$Port = 8790,
    [switch]$Build,
    [ValidateSet('Debug', 'Release')][string]$Configuration = 'Debug'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'src\Dsh2Vs.Server\Dsh2Vs.Server.csproj'
$dll = Join-Path $root "src\Dsh2Vs.Server\bin\$Configuration\net9.0\Dsh2Vs.Server.dll"

if (-not (Test-Path $Workspace)) { throw "Workspace not found: $Workspace" }
$Workspace = (Resolve-Path $Workspace).Path

if ($Build -or -not (Test-Path $dll)) {
    Write-Host "Building dsh2vs ($Configuration)..." -ForegroundColor Cyan
    dotnet build $project -c $Configuration -v:q --nologo | Out-Null
}

Write-Host ''
Write-Host "dsh2vs  workspace     : $Workspace"
Write-Host "        configuration : $Configuration"
Write-Host "        MCP           : http://127.0.0.1:$Port/mcp"
Write-Host "        health        : http://127.0.0.1:$Port/healthz"
Write-Host "        DSH           : serverName 'vs', transport streamable-http"
Write-Host ''
Write-Host 'Always-on service: run .\scripts\install-service.ps1 (registers the hidden launchers).' -ForegroundColor DarkGray
Write-Host ''

dotnet run --project $project -c $Configuration --no-build -- "--Dsh2Vs:WorkspaceRoot=$Workspace" --urls "http://127.0.0.1:$Port"
