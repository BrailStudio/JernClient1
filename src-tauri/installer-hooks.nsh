!include LogicLib.nsh

!ifdef MAINBINARYNAME
  !define JERN_MAIN_EXE "${MAINBINARYNAME}.exe"
!else
  !define JERN_MAIN_EXE "jern-client.exe"
!endif

!define JERN_ASIDE ".jern-old"

Var JernAttempt
Var JernProbe
Var JernAside
Var JernExitCode
Var JernGameRoot
Var JernIndex
Var JernName
Var JernPrefix
Var JernLen
Var JernWipe
Var JernFind
Var JernEntry
Var JernWv2
Var JernWv2Find
Var JernWv2Entry

; NSIS aborts the install with "Error opening file for writing" whenever the
; target is still held: the app running from the tray, an elevated instance the
; per-user installer may not terminate, a virus scanner reading the previous
; build, or a read-only attribute left by one of them. Retrying opens the same
; handle and fails again, so the file is freed here instead: attributes cleared,
; the app asked to quit, then forced, and as a last resort the locked file is
; renamed aside — Windows allows renaming a running image — and removed on the
; next reboot. The installer writes a fresh binary either way.
!macro JernFreeFile _file
  ${If} ${FileExists} "${_file}"
    SetFileAttributes "${_file}" NORMAL
    StrCpy $JernAttempt 0
    ${Do}
      ClearErrors
      FileOpen $JernProbe "${_file}" a
      ${IfNot} ${Errors}
        FileClose $JernProbe
        ${Break}
      ${EndIf}
      ${If} $JernAttempt == 0
        nsExec::Exec 'taskkill /IM "${JERN_MAIN_EXE}"'
        Pop $JernExitCode
      ${ElseIf} $JernAttempt == 2
        nsExec::Exec 'taskkill /F /IM "${JERN_MAIN_EXE}"'
        Pop $JernExitCode
      ${ElseIf} $JernAttempt == 4
        StrCpy $JernAside "${_file}${JERN_ASIDE}"
        Delete "$JernAside"
        ClearErrors
        Rename "${_file}" "$JernAside"
        ${IfNot} ${Errors}
          Delete /REBOOTOK "$JernAside"
          ${Break}
        ${EndIf}
      ${ElseIf} $JernAttempt == 5
        StrCpy $JernAside "${_file}${JERN_ASIDE}2"
        Delete "$JernAside"
        ClearErrors
        Rename "${_file}" "$JernAside"
        ${IfNot} ${Errors}
          Delete /REBOOTOK "$JernAside"
        ${EndIf}
        ${Break}
      ${EndIf}
      Sleep 600
      IntOp $JernAttempt $JernAttempt + 1
    ${Loop}
  ${EndIf}
!macroend

!macro JernFreeInstallDir
  !insertmacro JernFreeFile "$INSTDIR\${JERN_MAIN_EXE}"
  !insertmacro JernFreeFile "$INSTDIR\WebView2Loader.dll"
  !insertmacro JernFreeFile "$INSTDIR\uninstall.exe"
!macroend

; WebView2 Runtime. Tauri's own section (webviewInstallMode) looked at one registry
; value only and aborted the WHOLE install when it could not download or run
; Microsoft's installer: players with a working runtime whose registration was
; trimmed (Edge removal scripts, «lite» Windows builds, cleaners) got «Failed to
; install WebView2» and no launcher at all. It is off (tauri.conf.json: skip) and
; done here: any registration naming a real version counts, files on disk save a
; failed repair from a false alarm, and a failure never stops the install. A
; launcher that then cannot open its window says so itself (engine/core/crash.rs).
!define JERN_WV2_GUID "{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}"
!define JERN_WV2_CLIENT "Microsoft\EdgeUpdate\Clients\${JERN_WV2_GUID}"
!define JERN_WV2_URL "https://go.microsoft.com/fwlink/p/?LinkId=2124703"
!define JERN_WV2_PAGE "https://developer.microsoft.com/microsoft-edge/webview2/"

; A version in the registration; «0.0.0.0» is what Microsoft writes for «not installed».
!macro JernWv2Version _root _key
  ${If} $JernWv2 == ""
  ${OrIf} $JernWv2 == "0.0.0.0"
    ReadRegStr $JernWv2 ${_root} "${_key}" "pv"
  ${EndIf}
!macroend

; $JernWv2Entry = "1" when msedgewebview2.exe is in a version folder under _dir.
!macro JernWv2Files _dir
  ${If} $JernWv2Entry != "1"
    ClearErrors
    FindFirst $JernWv2Find $JernWv2 "${_dir}\*"
    ${DoUntil} ${Errors}
      ${If} $JernWv2 != "."
      ${AndIf} $JernWv2 != ".."
      ${AndIf} ${FileExists} "${_dir}\$JernWv2\msedgewebview2.exe"
        StrCpy $JernWv2Entry "1"
        ${Break}
      ${EndIf}
      ClearErrors
      FindNext $JernWv2Find $JernWv2
    ${Loop}
    FindClose $JernWv2Find
  ${EndIf}
!macroend

!macro JernEnsureWebView2
  ${If} $UpdateMode <> 1
    StrCpy $JernWv2 ""
    !insertmacro JernWv2Version HKLM "SOFTWARE\WOW6432Node\${JERN_WV2_CLIENT}"
    !insertmacro JernWv2Version HKLM "SOFTWARE\${JERN_WV2_CLIENT}"
    !insertmacro JernWv2Version HKCU "SOFTWARE\${JERN_WV2_CLIENT}"
    ${If} $JernWv2 == ""
    ${OrIf} $JernWv2 == "0.0.0.0"
      DetailPrint "WebView2 Runtime is not registered, installing it"
      InitPluginsDir
      Delete "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe"
      ; urlmon speaks HTTPS and follows the system proxy; NSISdl is the fallback.
      System::Call 'urlmon::URLDownloadToFileW(p 0, w "${JERN_WV2_URL}", w "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe", i 0, p 0) i .s'
      Pop $JernExitCode
      ${IfNot} ${FileExists} "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe"
        NSISdl::download "${JERN_WV2_URL}" "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe"
        Pop $JernExitCode
      ${EndIf}
      StrCpy $JernExitCode "1"
      ${If} ${FileExists} "$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe"
        ExecWait '"$PLUGINSDIR\MicrosoftEdgeWebview2Setup.exe" /silent /install' $JernExitCode
      ${EndIf}
      ${If} $JernExitCode = 0
        DetailPrint "WebView2 Runtime installed"
      ${Else}
        DetailPrint "WebView2 Runtime was not installed (code $JernExitCode), the launcher install goes on"
        StrCpy $JernWv2Entry ""
        !insertmacro JernWv2Files "$PROGRAMFILES32\Microsoft\EdgeWebView\Application"
        !insertmacro JernWv2Files "$PROGRAMFILES64\Microsoft\EdgeWebView\Application"
        !insertmacro JernWv2Files "$LOCALAPPDATA\Microsoft\EdgeWebView\Application"
        ; The runtime is on disk: the repair failed, the launcher will most likely open anyway.
        ${If} $JernWv2Entry != "1"
        ${AndIfNot} ${Silent}
        ${AndIf} $PassiveMode <> 1
          ${If} $LANGUAGE = 1049
            MessageBox MB_YESNO|MB_ICONEXCLAMATION "Не удалось установить компонент Microsoft WebView2 — без него окно лаунчера не откроется. Установка лаунчера продолжится.$\n$\nОткрыть страницу WebView2, чтобы поставить его вручную?" IDNO jern_wv2_done
          ${Else}
            MessageBox MB_YESNO|MB_ICONEXCLAMATION "Microsoft WebView2 could not be installed, and the launcher window will not open without it. The launcher install goes on.$\n$\nOpen the WebView2 page to install it by hand?" IDNO jern_wv2_done
          ${EndIf}
          ExecShell "open" "${JERN_WV2_PAGE}"
          jern_wv2_done:
        ${EndIf}
      ${EndIf}
    ${EndIf}
  ${EndIf}
!macroend

!macro NSIS_HOOK_PREINSTALL
  !insertmacro JernFreeInstallDir
  !insertmacro JernEnsureWebView2
!macroend

!macro NSIS_HOOK_POSTINSTALL
  Delete /REBOOTOK "$INSTDIR\*${JERN_ASIDE}*"
!macroend

; The game folder the player picked lives in game-root.txt inside the app data,
; read before the uninstall removes anything.
!macro JernReadGameRoot
  SetShellVarContext current
  StrCpy $JernGameRoot ""
  ClearErrors
  FileOpen $JernProbe "$APPDATA\dev.jern.client\game-root.txt" r
  ${IfNot} ${Errors}
    FileRead $JernProbe $JernGameRoot
    FileClose $JernProbe
  ${EndIf}
  ; Trim the line break.
  ${Do}
    StrCpy $JernName $JernGameRoot 1 -1
    ${If} $JernName == "$\r"
    ${OrIf} $JernName == "$\n"
      StrCpy $JernGameRoot $JernGameRoot -1
    ${Else}
      ${Break}
    ${EndIf}
  ${Loop}
!macroend

; Graphics card choices the launcher wrote for its own java (engine/game/gpu.rs) are
; values named by the java path under UserGpuPreferences: remove the ones under
; _prefix only. Deleting shifts the index, so it only moves on a kept value.
!macro JernDropGpuPrefs _prefix
  StrCpy $JernPrefix "${_prefix}"
  StrLen $JernLen $JernPrefix
  ${If} $JernLen > 3
    StrCpy $JernIndex 0
    ${Do}
      ClearErrors
      EnumRegValue $JernName HKCU "Software\Microsoft\DirectX\UserGpuPreferences" $JernIndex
      ${If} ${Errors}
      ${OrIf} $JernName == ""
        ${Break}
      ${EndIf}
      StrCpy $JernProbe $JernName $JernLen
      ${If} $JernProbe == $JernPrefix
        DeleteRegValue HKCU "Software\Microsoft\DirectX\UserGpuPreferences" $JernName
      ${Else}
        IntOp $JernIndex $JernIndex + 1
      ${EndIf}
    ${Loop}
  ${EndIf}
!macroend

; Empties _dir except the entries named _keep1/_keep2/_keep3 («-» keeps nothing more).
!macro JernWipeDirExcept _dir _keep1 _keep2 _keep3
  ClearErrors
  FindFirst $JernFind $JernEntry "${_dir}\*"
  ${DoUntil} ${Errors}
    ${If} $JernEntry != "."
    ${AndIf} $JernEntry != ".."
    ${AndIf} $JernEntry != "${_keep1}"
    ${AndIf} $JernEntry != "${_keep2}"
    ${AndIf} $JernEntry != "${_keep3}"
      ${If} ${FileExists} "${_dir}\$JernEntry\*"
        RmDir /r "${_dir}\$JernEntry"
      ${Else}
        Delete "${_dir}\$JernEntry"
      ${EndIf}
    ${EndIf}
    ClearErrors
    FindNext $JernFind $JernEntry
  ${Loop}
  FindClose $JernFind
!macroend

; The «delete app data» box stands for accounts, settings and caches, but Tauri's own
; handling removes the whole app data folder, and with it the default game folder:
; a player reinstalling the launcher lost builds and worlds played for weeks. The
; box is taken over before Tauri acts on it and the same folders are emptied here,
; keeping the builds (minecraft\profiles), their list and the pointer to a game
; folder picked by hand. The launcher adopts kept build folders on the next start.
!macro JernWipeKeepingBuilds _roaming _local
  RmDir /r "${_local}"
  !insertmacro JernWipeDirExcept "${_roaming}" "minecraft" "profiles.json" "game-root.txt"
  !insertmacro JernWipeDirExcept "${_roaming}\minecraft" "profiles" "-" "-"
  RmDir "${_roaming}\minecraft"
  RmDir "${_roaming}"
!macroend

; What the uninstaller always removes, «delete app data» box or not: the WebView2
; caches (never the page's own storage), the autostart entries, the jern:// link
; if it still points here and the GPU choices for our java. Accounts and settings
; stay unless the player ticks the box; builds and worlds stay always. The page keeps the
; account list, the statistics opt-out and its other settings in WebView2's Local
; Storage and IndexedDB, so those folders are left alone here. A game folder picked
; by hand is never removed — it may be shared with another launcher. Updates
; (/UPDATE) keep everything.
!macro JernCleanTraces
  ${If} $UpdateMode <> 1
    SetShellVarContext current
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\Default\Cache"
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\Default\Code Cache"
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\Default\GPUCache"
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\Default\DawnGraphiteCache"
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\Default\DawnWebGPUCache"
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\Default\Service Worker\CacheStorage"
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\GrShaderCache"
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\GraphiteDawnCache"
    RmDir /r "$LOCALAPPDATA\dev.jern.client\EBWebView\ShaderCache"
    RmDir /r "$APPDATA\dev.jern.client\tmp"
    ; The notification id the launcher registers for toasts when there is no Start menu shortcut.
    DeleteRegKey HKCU "Software\Classes\AppUserModelId\dev.jern.client"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "Jern Client"
    DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run" "Jern Client"
    ReadRegStr $JernName HKCU "Software\Classes\jern\shell\open\command" ""
    StrCpy $JernPrefix "$\"$INSTDIR\${JERN_MAIN_EXE}$\""
    StrLen $JernLen $JernPrefix
    StrCpy $JernProbe $JernName $JernLen
    ${If} $JernProbe == $JernPrefix
      DeleteRegKey HKCU "Software\Classes\jern"
    ${EndIf}
    !insertmacro JernDropGpuPrefs "$APPDATA\dev.jern.client\"
    ${If} $JernGameRoot != ""
      ; Only the launcher's own java folder: a shared root such as D:\Games\ holds
      ; other launchers' java too, and their graphics choices are not ours to drop.
      !insertmacro JernDropGpuPrefs "$JernGameRoot\runtime\"
    ${EndIf}
  ${EndIf}
!macroend

; The report runs after the running launcher is closed: a heartbeat sent later
; would mark the install alive again on the server. The timeout keeps a hung
; network from holding the uninstall.
!macro NSIS_HOOK_PREUNINSTALL
  StrCpy $JernWipe 0
  ${If} $DeleteAppDataCheckboxState = 1
  ${AndIf} $UpdateMode <> 1
    StrCpy $DeleteAppDataCheckboxState 0
    StrCpy $JernWipe 1
  ${EndIf}
  !insertmacro JernReadGameRoot
  !insertmacro JernFreeInstallDir
  ${If} ${FileExists} "$INSTDIR\${JERN_MAIN_EXE}"
    nsExec::Exec /TIMEOUT=10000 '"$INSTDIR\${JERN_MAIN_EXE}" --report-uninstall'
    Pop $JernExitCode
  ${EndIf}
!macroend

!macro NSIS_HOOK_POSTUNINSTALL
  Delete /REBOOTOK "$INSTDIR\*${JERN_ASIDE}*"
  !insertmacro JernCleanTraces
  ${If} $JernWipe = 1
    SetShellVarContext current
    !insertmacro JernWipeKeepingBuilds "$APPDATA\dev.jern.client" "$LOCALAPPDATA\dev.jern.client"
  ${EndIf}
!macroend
