; Trial for issue 6180: New and New Window while the text at the caret cannot name a path.
; timeout: 240
#Include %A_ScriptDir%\..\lib\Np3Gui.ahk

DlgText(dlg) => WinGetTitle("ahk_id " . dlg) . " | " . StrReplace(StrReplace(WinGetText("ahk_id " . dlg), "`r", ""), "`n", " | ")

; Text of the first box within the time, which is then closed; "" without one.
BoxText(timeoutSec := 3) {
    dlg := WaitDlg("", timeoutSec)
    if !dlg
        return ""
    text := DlgText(dlg)
    if !DlgEnd(dlg, IDOK, 2)
        WinClose("ahk_id " . dlg)
    Sleep(200)
    return text
}
KnownPid(pid) {
    for p in Np3Pids
        if (p = pid)
            return true
    return false
}
WaitNewNp3(timeoutMs := 10000) {
    start := A_TickCount
    while (A_TickCount - start < timeoutMs) {
        for hwnd in WinGetList("ahk_exe Notepad3.exe") {
            pid := WinGetPID("ahk_id " . hwnd)
            if KnownPid(pid)
                continue
            Np3Pids.Push(pid)
            return pid
        }
        Sleep(100)
    }
    return 0
}

mainHwnd := Np3Start('"menu_en_us.rc"', "Notepad3.ini")
mainPid := Np3Pid
Info("start", WinGetTitle("ahk_id " . Np3Hwnd))
Info("caret", Sci(2008) . ", first characters: " . SubStr(GetDocText(), 1, 12))

; --- New Window first: it leaves the document as it is ---------------------------------------------
Np3Cmd(40015) ; IDM_FILE_NEWWINDOW
box := BoxText()
ExpectTrue("New Window on menu_en_us.rc: no error box", box = "", box)
child := WaitNewNp3()
if child {
    Np3Pid := child, Np3Hwnd := Np3WaitMain(child)
    if Np3Hwnd {
        Expect("New Window on menu_en_us.rc: empty document", Sci(2006), 0)
        Np3Close()
    } else {
        Fail("New Window on menu_en_us.rc: empty document", "no main window")
        ProcessClose(child)
    }
} else
    Fail("New Window on menu_en_us.rc: empty document", "no second Notepad3 started")
Np3Pid := mainPid, Np3Hwnd := mainHwnd

; --- New --------------------------------------------------------------------------------------------
Np3Cmd(40000) ; IDM_FILE_NEW
box := BoxText()
ExpectTrue("New on menu_en_us.rc: no error box", box = "", box)
Sleep(300)
Expect("New on menu_en_us.rc: empty document", Sci(2006), 0)
ExpectTrue("New on menu_en_us.rc: untitled", !InStr(WinGetTitle("ahk_id " . Np3Hwnd), "menu_en_us"), WinGetTitle("ahk_id " . Np3Hwnd))

; --- other text at the caret; the box of the old build names the Windows error ----------------------
for token in ["//comment", "std::string", "what?", "a|b", "<html>", "missing.txt", "missing\file.txt"] {
    SetDocText(token . "`n")
    Sci(2025, 1) ; SCI_GOTOPOS, inside the token
    Sci(2014)    ; SCI_SETSAVEPOINT
    Np3Cmd(40000)
    box := BoxText(2)
    ExpectTrue("New on " . StrReplace(token, ": ", " ") . " - no error box", box = "", box)
}

; --- shown for information: a refused folder and a server that cannot be found ----------------------
for token in ["C:\Windows\System32\config\systemprofile\AppData\x.txt", "\\np3-no-such-server\share\x.txt"] {
    SetDocText(token . "`n")
    Sci(2025, 1)
    Sci(2014)
    Np3Cmd(40000)
    box := BoxText(30)
    Info("New on " . token, box = "" ? "no box" : box)
}
Np3Finish()
