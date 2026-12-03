' dsh2vs bridge - hidden launcher with self-healing restart loop
' Called by scheduled task "dsh2vs".
'
' wscript.exe is a GUI-subsystem host: it never allocates a console window, and the
' child dotnet is created with SW_HIDE (0), so nothing flashes on screen.
'
' Why a loop: this script stays resident and blocks on the dotnet child. The moment the
' bridge exits (crash / killed / port conflict) it is restarted immediately, instead of
' waiting up to 15 minutes for the watchdog tick. Exponential backoff prevents a hot
' crash loop when the bridge cannot start at all.
'
' CONFIG (changed 2026-12-03): the old hard-coded constants are now overridable.
' Precedence: environment variable > dsh2vs.env beside this script > built-in default.
' Switching machine or workspace only needs dsh2vs.env; this script stays untouched.
' See dsh2vs.env.example next to this file.
'
' SELF-TEST: set DSH2VS_SELFTEST=1 and run with cscript to print the resolved config
' without starting the bridge:
'   set DSH2VS_SELFTEST=1 && cscript //nologo serve-hidden.vbs
'
' IMPORTANT: keep this file pure ASCII. Windows Script Host reads .vbs as ANSI, so
' UTF-8 (Chinese) comments break the parser with "invalid statement" errors that point
' at comment lines. Chinese documentation belongs in dsh2vs.env.example / SKILL.md.
Option Explicit

' ---- Built-in defaults (Release build; Debug is for manual debugging only) ----
Const DEF_DOTNET    = "C:\Program Files\dotnet\dotnet.exe"
Const DEF_DLL       = "D:\Projects\dsh2vs\src\Dsh2Vs.Server\bin\Release\net9.0\Dsh2Vs.Server.dll"
Const DEF_WORKSPACE = "D:\Projects\Tianyuan4590"
Const DEF_PORT      = 8790
Const DEF_LOGFILE   = "D:\Projects\dsh2vs\artifacts\serve.log"
Const DEF_LOGMAX    = 5242880   ' 5 MB, rotated to serve.log.1 when exceeded

Dim sh, cmd, rc, t0, dt, fails, delaySec
Dim DOTNET, DLL, WORKSPACE, PORT, LOGFILE, LOGMAX
Dim cfg, scriptDir

Set sh = CreateObject("WScript.Shell")

' Config file sits beside this script; when absent every value falls back to defaults.
scriptDir = Left(WScript.ScriptFullName, InStrRev(WScript.ScriptFullName, "\"))
Set cfg = CreateObject("Scripting.Dictionary")
cfg.CompareMode = 1                  ' 1 = TextCompare, keys are case-insensitive
LoadEnvFile scriptDir & "dsh2vs.env", cfg

DOTNET    = Resolve("DSH2VS_DOTNET",    DEF_DOTNET)
DLL       = Resolve("DSH2VS_DLL",       DEF_DLL)
WORKSPACE = Resolve("DSH2VS_WORKSPACE", DEF_WORKSPACE)
PORT      = Resolve("DSH2VS_PORT",      CStr(DEF_PORT))
LOGFILE   = Resolve("DSH2VS_LOGFILE",   DEF_LOGFILE)
LOGMAX    = CLng(Resolve("DSH2VS_LOG_MAX_BYTES", CStr(DEF_LOGMAX)))

' ---- Self-test: print the resolved config and exit without starting the bridge ----
If Resolve("DSH2VS_SELFTEST", "") = "1" Then
    WScript.Echo "dotnet    = " & DOTNET
    WScript.Echo "dll       = " & DLL
    WScript.Echo "workspace = " & WORKSPACE
    WScript.Echo "port      = " & PORT
    WScript.Echo "logfile   = " & LOGFILE
    WScript.Echo "logmax    = " & LOGMAX
    WScript.Echo "selftest  = OK"
    WScript.Quit 0
End If

cmd = """" & DOTNET & """ """ & DLL & """ " & _
      "--Dsh2Vs:WorkspaceRoot=""" & WORKSPACE & """ --urls http://127.0.0.1:" & PORT

Log "launcher started (dll=" & DLL & ", workspace=" & WORKSPACE & ", port=" & PORT & ")"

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

' ---- Read a KEY=VALUE config file: lines starting with # are comments ----
' Takes the dictionary as an argument instead of returning an object, which is the
' portable form under WSH (a Function returning a Dictionary failed here).
Sub LoadEnvFile(path, dict)
    Dim fso, f, line, idx, k, v
    On Error Resume Next
    Set fso = CreateObject("Scripting.FileSystemObject")
    If Not fso.FileExists(path) Then Exit Sub
    Set f = fso.OpenTextFile(path, 1)          ' 1 = ForReading
    Do Until f.AtEndOfStream
        line = Trim(f.ReadLine)
        If Len(line) > 0 And Left(line, 1) <> "#" Then
            idx = InStr(line, "=")
            If idx > 1 Then
                k = Trim(Left(line, idx - 1))
                v = Trim(Mid(line, idx + 1))
                If Len(v) >= 2 Then
                    If Left(v, 1) = """" And Right(v, 1) = """" Then
                        v = Mid(v, 2, Len(v) - 2)
                    End If
                End If
                dict(k) = v
            End If
        End If
    Loop
    f.Close
    On Error GoTo 0
End Sub

' ---- Resolve one setting: environment variable > env file > default ----
Function Resolve(key, fallback)
    Dim v
    v = sh.ExpandEnvironmentStrings("%" & key & "%")
    If v <> "%" & key & "%" Then       ' still a literal %KEY% -> variable not defined
        Resolve = v
    ElseIf cfg.Exists(key) Then
        Resolve = cfg(key)
    Else
        Resolve = fallback
    End If
End Function

' ---- Append one log line; rotate to .1 once the file exceeds LOGMAX ----
Sub Log(msg)
    On Error Resume Next
    Dim fso, f, rotated
    Set fso = CreateObject("Scripting.FileSystemObject")
    rotated = LOGFILE & ".1"
    If fso.FileExists(LOGFILE) Then
        If fso.GetFile(LOGFILE).Size > LOGMAX Then
            If fso.FileExists(rotated) Then fso.DeleteFile rotated, True
            fso.MoveFile LOGFILE, rotated
        End If
    End If
    Set f = fso.OpenTextFile(LOGFILE, 8, True)   ' 8 = append, True = create when missing
    f.WriteLine Now & " [serve] " & msg
    f.Close
End Sub
