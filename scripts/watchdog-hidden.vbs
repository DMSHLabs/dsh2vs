' dsh2vs watchdog - hidden, PowerShell-free health probe
' Called by scheduled task "dsh2vs-watchdog" every 15 minutes.
'
' Two things are checked, because a healthy HTTP endpoint alone is not enough:
'   1. /healthz answers 200            -> the bridge process is alive and serving
'   2. a wscript running serve-hidden.vbs exists -> the self-healing launcher is alive
' If the launcher died while the bridge kept running, nobody would restart the bridge
' on its next crash - so that case must also trigger a repair.
'
' The probe is curl.exe (37 ms CPU) instead of PowerShell + Invoke-WebRequest (619 ms).
' PowerShell is only spawned on the rare recovery path, so steady-state cost stays tiny.
' wscript.exe is GUI-subsystem, so no console window is ever created.
Option Explicit

Const URL     = "http://127.0.0.1:8790/healthz"
Const LOGFILE = "D:\Projects\dsh2vs\artifacts\watchdog.log"
Const REPAIR  = "D:\Projects\dsh2vs\scripts\repair.ps1"

Dim sh

Set sh = CreateObject("WScript.Shell")

' 1) Fast check
If Healthy() Then WScript.Quit 0

' 2) Might just be a bridge that is still coming up - give it one more chance
WScript.Sleep 5000
If Healthy() Then
    Log "one check failed, recovered on retry - no action"
    WScript.Quit 0
End If

' 3) Real problem: precise repair (kill only the dsh2vs dotnet, re-arm the launcher)
Log "unhealthy (healthz=" & (Probe() = 0) & ", launcher=" & LauncherAlive() & ") -> repair.ps1"
sh.Run "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & REPAIR & """", 0, True

' 4) Verify
WScript.Sleep 6000
If Healthy() Then
    Log "recovered after repair"
    WScript.Quit 0
End If

Log "STILL UNHEALTHY after repair"
WScript.Quit 2

' --- helpers -------------------------------------------------------------

Function Healthy()
    Healthy = (Probe() = 0) And LauncherAlive()
End Function

' curl exit code: 0 = HTTP 2xx/3xx, non-zero = connection refused / timeout / 4xx-5xx
Function Probe()
    Probe = sh.Run("curl.exe -s -f --max-time 3 -o NUL """ & URL & """", 0, True)
End Function

' Is a wscript.exe hosting serve-hidden.vbs still around?
Function LauncherAlive()
    On Error Resume Next
    Dim wmi, col, p, found
    found = False
    Set wmi = GetObject("winmgmts:\\.\root\cimv2")
    Set col = wmi.ExecQuery("SELECT CommandLine FROM Win32_Process WHERE Name='wscript.exe'")
    For Each p In col
        If InStr(1, LCase("" & p.CommandLine), "serve-hidden.vbs", 1) > 0 Then found = True
    Next
    LauncherAlive = found
    On Error GoTo 0
End Function

Sub Log(msg)
    On Error Resume Next
    Dim fso, f
    Set fso = CreateObject("Scripting.FileSystemObject")
    Set f = fso.OpenTextFile(LOGFILE, 8, True)
    f.WriteLine Now & " [watchdog] " & msg
    f.Close
End Sub
