' dsh2vs bridge - hidden launcher with self-healing restart loop
' Called by scheduled task "dsh2vs".
' wscript.exe is a GUI-subsystem host: it never allocates a console window, and the
' child dotnet is created with SW_HIDE (0), so nothing flashes on screen.
'
' Why a loop: this script stays resident and blocks on the dotnet child. The moment the
' bridge exits (crash / killed / port conflict) it is restarted immediately, instead of
' waiting up to 15 minutes for the watchdog tick. Exponential backoff prevents a hot
' crash loop when the bridge cannot start at all.
Option Explicit

Const DOTNET    = "C:\Program Files\dotnet\dotnet.exe"
Const DLL       = "D:\Projects\dsh2vs\src\Dsh2Vs.Server\bin\Debug\net9.0\Dsh2Vs.Server.dll"
Const WORKSPACE = "D:\Projects\Tianyuan4590"
Const PORT      = 8790
Const LOGFILE   = "D:\Projects\dsh2vs\artifacts\serve.log"

Dim sh, cmd, rc, t0, dt, fails, delaySec

Set sh = CreateObject("WScript.Shell")
cmd = """" & DOTNET & """ """ & DLL & """ " & _
      "--Dsh2Vs:WorkspaceRoot=""" & WORKSPACE & """ --urls http://127.0.0.1:" & PORT

Log "launcher started (pid=" & WScript.ScriptName & ")"

fails = 0
Do
    t0 = Timer
    rc = sh.Run(cmd, 0, True)          ' 0 = hidden window, True = wait for exit
    dt = Timer - t0
    If dt < 0 Then dt = dt + 86400     ' guard against crossing midnight
    dt = Int(dt)

    If dt < 60 Then
        fails = fails + 1              ' died within a minute -> crash loop
    Else
        fails = 0                      ' survived a normal round, reset backoff
    End If

    If fails > 0 Then
        delaySec = 3 * (2 ^ (fails - 1))
        If delaySec > 60 Then delaySec = 60
    Else
        delaySec = 3
    End If

    Log "bridge exited rc=" & rc & " uptime=" & dt & "s fails=" & fails & " -> respawn in " & delaySec & "s"
    WScript.Sleep delaySec * 1000
Loop

Sub Log(msg)
    On Error Resume Next
    Dim fso, f
    Set fso = CreateObject("Scripting.FileSystemObject")
    Set f = fso.OpenTextFile(LOGFILE, 8, True)   ' 8 = append, True = create when missing
    f.WriteLine Now & " [serve] " & msg
    f.Close
End Sub
