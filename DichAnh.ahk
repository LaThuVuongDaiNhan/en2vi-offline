; =====================================================================
;  DichAnh.ahk - Dịch chữ trong ảnh / trên màn hình: Anh -> Việt
;  Yêu cầu: AutoHotkey v2, Windows 10/11.
;  Để các file sau trong CÙNG một thư mục:
;     DichAnh.ahk, ocr_translate.ps1, argos_server.py, cai_dat_offline.bat
;
;  Ctrl+Alt+D        : chọn vùng -> dịch (gộp các dòng thành đoạn văn)
;  Ctrl+Alt+Shift+D  : chọn vùng -> dịch giữ nguyên từng dòng (menu, danh sách...)
;  Ctrl+Alt+T        : mở ô nhập chữ -> gõ/dán tiếng Anh -> Enter để dịch
;                      (Ctrl+Enter để xuống dòng trong ô nhập)
;  Khi đang chọn vùng: Esc hoặc chuột phải để hủy.
; =====================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
CoordMode "Mouse", "Screen"
CoordMode "ToolTip", "Screen"
DetectHiddenWindows true

; ===== CÀI ĐẶT =====
ENGINE := "offline"           ; "offline" = Argos trên máy (không cần mạng)
                              ; "google"  = Google Translate (cần mạng, dịch hay hơn)
                              ; "auto"    = có mạng dùng Google, mất mạng tự chuyển offline
HOTKEY_TRANSLATE := "^!d"     ; Ctrl+Alt+D
HOTKEY_KEEPLINES := "^!+d"    ; Ctrl+Alt+Shift+D
HOTKEY_TYPE      := "^!t"     ; Ctrl+Alt+T: ô nhập chữ để dịch
SRC_LANG  := "en"             ; ngôn ngữ nguồn
DST_LANG  := "vi"             ; ngôn ngữ đích
AUTO_COPY := false            ; true = tự chép bản dịch vào clipboard
PYTHONW   := "pyw"            ; lệnh chạy Python không hiện cửa sổ (Python từ python.org có sẵn "pyw")
ARGOS_PORT := 5123            ; cổng của bộ dịch offline (chỉ trong máy)
; ====================

PS_SCRIPT    := A_ScriptDir "\ocr_translate.ps1"
ARGOS_SCRIPT := A_ScriptDir "\argos_server.py"
argosPid := 0

if !FileExist(PS_SCRIPT) {
    MsgBox "Không tìm thấy file:`n" PS_SCRIPT "`n`nHãy đặt ocr_translate.ps1 cùng thư mục với script này.", "Dịch ảnh", "Iconx"
    ExitApp
}

Hotkey HOTKEY_TRANSLATE, (*) => TranslateRegion(false)
Hotkey HOTKEY_KEEPLINES, (*) => TranslateRegion(true)
Hotkey HOTKEY_TYPE, ShowTypeBox

A_IconTip := "Dịch ảnh Anh → Việt (Ctrl+Alt+D) - chế độ: " ENGINE
A_TrayMenu.Insert("1&", "Dịch vùng màn hình`tCtrl+Alt+D", (*) => TranslateRegion(false))
A_TrayMenu.Insert("2&", "Dịch giữ nguyên dòng`tCtrl+Alt+Shift+D", (*) => TranslateRegion(true))
A_TrayMenu.Insert("3&", "Nhập chữ để dịch`tCtrl+Alt+T", ShowTypeBox)
A_TrayMenu.Insert("4&")

OnExit StopArgosServer
if ENGINE != "google"
    StartArgosServer()
else
    TrayTip "Nhấn Ctrl+Alt+D rồi kéo chuột quanh chữ tiếng Anh cần dịch.", "Dịch ảnh Anh → Việt đã chạy"

; ---------------------------------------------------------------------
;  Bộ dịch offline (Argos Translate)
; ---------------------------------------------------------------------
StartArgosServer() {
    global argosPid
    if ArgosAlive() {
        TrayTip "Bộ dịch offline đã sẵn sàng. Nhấn Ctrl+Alt+D để dịch.", "Dịch ảnh Anh → Việt"
        return
    }
    if !FileExist(ARGOS_SCRIPT) {
        MsgBox "Không tìm thấy argos_server.py — chế độ offline sẽ không chạy được.", "Dịch ảnh", "Icon!"
        return
    }
    try {
        Run Format('{1} "{2}" --port {3} --from {4} --to {5}', PYTHONW, ARGOS_SCRIPT, ARGOS_PORT, SRC_LANG, DST_LANG)
            , A_ScriptDir, "Hide", &argosPid
    } catch {
        MsgBox "Không chạy được Python (lệnh: " PYTHONW ").`n`n"
             . "Hãy cài Python 3.12 từ python.org, sau đó chạy file cai_dat_offline.bat.", "Dịch ảnh", "Icon!"
        return
    }
    TrayTip "Đang khởi động bộ dịch offline (lần đầu có thể mất 10–30 giây)...", "Dịch ảnh Anh → Việt"
    SetTimer WaitArgosReady, 1000
}

WaitArgosReady() {
    static tries := 0
    tries++
    if ArgosAlive() {
        SetTimer , 0
        tries := 0
        TrayTip "Bộ dịch offline đã sẵn sàng. Nhấn Ctrl+Alt+D để dịch.", "Dịch ảnh Anh → Việt"
        return
    }
    if tries > 120 || (argosPid && !ProcessExist(argosPid)) {
        SetTimer , 0
        tries := 0
        TrayTip "Bộ dịch offline không khởi động được.`nĐã chạy cai_dat_offline.bat chưa? Xem chi tiết trong argos_server.log", "Dịch ảnh Anh → Việt", "Icon!"
    }
}

ArgosAlive() {
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(500, 500, 500, 500)
        req.Open("GET", "http://127.0.0.1:" ARGOS_PORT "/health", false)
        req.Send()
        return req.Status = 200
    }
    return false
}

StopArgosServer(*) {
    if !argosPid
        return
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(500, 500, 500, 500)
        req.Open("GET", "http://127.0.0.1:" ARGOS_PORT "/shutdown", false)
        req.Send()
    }
    Sleep 200
    if ProcessExist(argosPid)
        try ProcessClose argosPid
}

; ---------------------------------------------------------------------
TranslateRegion(keepLines) {
    static busy := false
    if busy
        return
    busy := true
    try {
        r := SelectRegion()
        if !r || r.w < 5 || r.h < 5
            return

        ToolTip "⏳ Đang nhận dạng chữ và dịch...", r.x, r.y + r.h + 5
        outFile := A_Temp "\ahk_ocr_result.txt"
        try FileDelete outFile

        cmd := Format('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "{1}" -X {2} -Y {3} -W {4} -H {5} -OutFile "{6}" -KeepLines {7} -From {8} -To {9} -Engine {10} -ArgosPort {11}'
            , PS_SCRIPT, r.x, r.y, r.w, r.h, outFile, keepLines ? 1 : 0, SRC_LANG, DST_LANG, ENGINE, ARGOS_PORT)
        RunWait cmd, , "Hide"
        ToolTip

        res := ReadResult(outFile)
        if res.ok {
            if AUTO_COPY
                A_Clipboard := res.vi
            ShowResult(res.src, res.vi, r, res.used)
        } else
            ShowError(res.code, res.detail)
    } finally {
        ToolTip
        busy := false
    }
}

; Đọc file kết quả của ocr_translate.ps1.
; Trả về {ok:true, used, src, vi} hoặc {ok:false, code, detail}
ReadResult(outFile) {
    if !FileExist(outFile)
        return {ok: false, code: "NORESULT", detail: ""}
    res := FileRead(outFile, "UTF-8")
    if SubStr(res, 1, 3) = "OK`n" {
        parts := StrSplit(SubStr(res, 4), "`n", , 2)   ; [engine, phần còn lại]
        body := parts.Length >= 2 ? parts[2] : ""
        p := InStr(body, "`n<<<VI>>>`n")
        if !p
            return {ok: false, code: "NORESULT", detail: res}
        return {ok: true, used: parts[1], src: SubStr(body, 1, p - 1), vi: SubStr(body, p + 10)}
    }
    parts := StrSplit(res, "`n", , 3)
    return {ok: false, code: parts.Length >= 2 ? parts[2] : "?", detail: parts.Length >= 3 ? parts[3] : ""}
}

; ---------------------------------------------------------------------
;  Ô nhập chữ để dịch (Ctrl+Alt+T)
; ---------------------------------------------------------------------
ShowTypeBox(*) {
    static g := 0
    if g {                       ; cửa sổ đang mở -> chỉ cần đưa lên trước
        try {
            g.Show()
            g["Src"].Focus()
            return
        }
    }

    g := box := Gui("+AlwaysOnTop -MinimizeBox", "Nhập chữ để dịch Anh → Việt")
    hwnd := box.Hwnd
    g.MarginX := 12, g.MarginY := 10
    g.SetFont("s9 bold c808080", "Segoe UI")
    g.AddText(, "Tiếng Anh   (Enter = dịch, Ctrl+Enter = xuống dòng)")
    g.SetFont("s11 norm cDefault", "Segoe UI")
    edSrc := g.AddEdit("w560 r5 -WantReturn vSrc")
    g.SetFont("s10", "Segoe UI")
    btnGo    := g.AddButton("w100 Default", "Dịch")
    btnPaste := g.AddButton("x+8 w120", "Dán && dịch")
    btnClear := g.AddButton("x+8 w90", "Xóa")
    status   := g.AddText("x+12 yp+6 w220 c808080")
    g.SetFont("s11 bold c1E6FD9", "Segoe UI")
    g.AddText("xm", "Tiếng Việt")
    g.SetFont("s11 norm cDefault", "Segoe UI")
    edVi := g.AddEdit("w560 r7 ReadOnly")
    g.SetFont("s10", "Segoe UI")
    btnCopy  := g.AddButton("w150", "Sao chép bản dịch")
    btnClose := g.AddButton("x+8 w90", "Đóng")

    DoTranslate(*) {
        static busy := false
        text := Trim(edSrc.Value, " `t`r`n")
        if text = "" || busy {
            edSrc.Focus()
            return
        }
        busy := true
        btnGo.Enabled := false, btnPaste.Enabled := false
        status.Value := "⏳ Đang dịch..."
        try {
            res := TranslateText(text)
        } finally {
            busy := false
        }
        if !WinExist("ahk_id " hwnd)   ; người dùng đã đóng cửa sổ trong lúc chờ
            return
        btnGo.Enabled := true, btnPaste.Enabled := true
        status.Value := ""
        if res.ok {
            edVi.Value := res.vi
            status.Value := "✔ Dịch bằng " res.used
            if AUTO_COPY
                A_Clipboard := res.vi
        } else
            ShowError(res.code, res.detail)
        edSrc.Focus()
    }
    PasteTranslate(*) {
        edSrc.Value := A_Clipboard
        DoTranslate()
    }
    ClearAll(*) {
        edSrc.Value := "", edVi.Value := "", status.Value := ""
        edSrc.Focus()
    }
    CloseBox(*) {
        try box.Destroy()
    }

    btnGo.OnEvent("Click", DoTranslate)
    btnPaste.OnEvent("Click", PasteTranslate)
    btnClear.OnEvent("Click", ClearAll)
    btnCopy.OnEvent("Click", (*) => CopyText(edVi.Value))
    btnClose.OnEvent("Click", CloseBox)
    g.OnEvent("Escape", CloseBox)
    g.OnEvent("Close", CloseBox)

    g.Show()
    edSrc.Focus()
}

; Dịch một đoạn chữ (không chụp màn hình). Trả về như ReadResult.
TranslateText(text) {
    inFile  := A_Temp "\ahk_type_input.txt"
    outFile := A_Temp "\ahk_type_result.txt"
    try FileDelete inFile
    try FileDelete outFile
    FileAppend text, inFile, "UTF-8-RAW"
    cmd := Format('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "{1}" -InFile "{2}" -OutFile "{3}" -From {4} -To {5} -Engine {6} -ArgosPort {7}'
        , PS_SCRIPT, inFile, outFile, SRC_LANG, DST_LANG, ENGINE, ARGOS_PORT)
    RunWait cmd, , "Hide"
    return ReadResult(outFile)
}

; ---------------------------------------------------------------------
; Phủ mờ toàn màn hình, cho kéo chuột chọn vùng. Trả về {x,y,w,h} hoặc 0.
SelectRegion() {
    vx := SysGet(76), vy := SysGet(77), vw := SysGet(78), vh := SysGet(79)

    ov := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
    ov.BackColor := "000000"
    WinSetTransparent 60, ov
    box := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +Owner" ov.Hwnd)
    box.BackColor := "1E90FF"
    WinSetTransparent 90, box

    OnMessage 0x20, SetCrossCursor          ; WM_SETCURSOR -> con trỏ chữ thập
    ov.Show(Format("x{} y{} w{} h{}", vx, vy, vw, vh))

    cleanup() {
        OnMessage 0x20, SetCrossCursor, 0
        try box.Destroy()
        try ov.Destroy()
    }

    ; Chờ nhấn chuột trái (hoặc hủy)
    Loop {
        if GetKeyState("Escape", "P") || GetKeyState("RButton", "P") {
            cleanup()
            return 0
        }
        if GetKeyState("LButton", "P")
            break
        Sleep 10
    }

    MouseGetPos &x1, &y1
    while GetKeyState("LButton", "P") {
        if GetKeyState("Escape", "P") {
            cleanup()
            return 0
        }
        MouseGetPos &x2, &y2
        box.Show(Format("x{} y{} w{} h{} NA", Min(x1, x2), Min(y1, y2), Max(Abs(x2 - x1), 1), Max(Abs(y2 - y1), 1)))
        Sleep 10
    }
    MouseGetPos &x2, &y2
    cleanup()
    Sleep 150   ; chờ lớp phủ biến mất hẳn trước khi chụp

    return {x: Min(x1, x2), y: Min(y1, y2), w: Abs(x2 - x1), h: Abs(y2 - y1)}
}

SetCrossCursor(wParam, lParam, msg, hwnd) {
    static hCross := DllCall("LoadCursor", "Ptr", 0, "Ptr", 32515, "Ptr")  ; IDC_CROSS
    DllCall("SetCursor", "Ptr", hCross)
    return true
}

; ---------------------------------------------------------------------
ShowResult(src, vi, r, used) {
    static g := 0
    try g.Destroy()

    g := Gui("+AlwaysOnTop +ToolWindow", "Bản dịch Anh → Việt (" used ")")
    g.MarginX := 12, g.MarginY := 10
    g.SetFont("s11 bold c1E6FD9", "Segoe UI")
    g.AddText(, "Tiếng Việt")
    g.SetFont("s11 norm cDefault", "Segoe UI")
    g.AddEdit("w560 r7 ReadOnly", vi)
    g.SetFont("s9 bold c808080", "Segoe UI")
    g.AddText(, "Bản gốc (tiếng Anh)")
    g.SetFont("s9 norm c505050", "Segoe UI")
    g.AddEdit("w560 r4 ReadOnly", src)
    g.SetFont("s10 cDefault", "Segoe UI")
    btnVi := g.AddButton("w150 Default", "Sao chép bản dịch")
    btnSrc := g.AddButton("x+8 w150", "Sao chép bản gốc")
    btnClose := g.AddButton("x+8 w90", "Đóng")

    btnVi.OnEvent("Click", (*) => CopyText(vi))
    btnSrc.OnEvent("Click", (*) => CopyText(src))
    btnClose.OnEvent("Click", (ctrl, *) => ctrl.Gui.Destroy())
    g.OnEvent("Escape", (gui) => gui.Destroy())
    g.OnEvent("Close", (gui) => gui.Destroy())

    ; Đặt cửa sổ ngay dưới vùng đã chọn (hoặc phía trên nếu không đủ chỗ)
    g.Show("Hide AutoSize")
    WinGetPos , , &gw, &gh, g
    vx := SysGet(76), vy := SysGet(77), vw := SysGet(78), vh := SysGet(79)
    nx := r.x, ny := r.y + r.h + 8
    if ny + gh > vy + vh
        ny := r.y - gh - 8
    nx := Max(vx, Min(nx, vx + vw - gw))
    ny := Max(vy, Min(ny, vy + vh - gh))
    WinMove nx, ny, , , g
    g.Show()
    btnVi.Focus()
}

CopyText(t) {
    A_Clipboard := t
    ToolTip "✔ Đã sao chép"
    SetTimer () => ToolTip(), -1000
}

ShowError(code, detail) {
    switch code {
        case "NOTEXT":
            msg := "Không tìm thấy chữ nào trong vùng đã chọn.`nHãy chọn vùng rộng hơn hoặc chữ rõ hơn."
        case "NOLANG":
            msg := "Windows chưa có gói nhận dạng chữ (OCR) tiếng Anh.`n`n"
                 . "Cách cài: Settings → Time & Language → Language & region → Add a language → English (United States).`n`n"
                 . "Hoặc mở PowerShell (Run as administrator) và chạy:`n"
                 . 'Add-WindowsCapability -Online -Name "Language.OCR~~~en-US~0.0.1.0"'
        case "ARGOS":
            msg := "Bộ dịch offline chưa sẵn sàng.`n`n"
                 . "• Nếu vừa mở script: đợi thêm vài giây cho nó khởi động xong.`n"
                 . "• Nếu chưa cài: chạy file cai_dat_offline.bat (cần mạng lần đầu).`n"
                 . "• Xem lỗi chi tiết trong file argos_server.log.`n`nChi tiết: " detail
        case "NET":
            msg := "Không dịch được — kiểm tra kết nối Internet.`n(Hoặc đổi ENGINE := `"offline`" trong phần CÀI ĐẶT.)`n`nChi tiết: " detail
        case "CAPTURE":
            msg := "Lỗi khi chụp màn hình.`n`nChi tiết: " detail
        case "OCR":
            msg := "Lỗi khi nhận dạng chữ.`n`nChi tiết: " detail
        case "INPUT":
            msg := "Không đọc được chữ vừa nhập.`n`nChi tiết: " detail
        case "NORESULT":
            msg := "Không nhận được kết quả từ PowerShell." (detail != "" ? "`n`n" detail : "")
        default:
            msg := "Lỗi không xác định.`n`n" detail
    }
    MsgBox msg, "Dịch ảnh", "Icon!"
}
