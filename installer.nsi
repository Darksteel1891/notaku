Unicode true
!include "MUI2.nsh"
Name "Notaku"
OutFile "Notaku-Setup-1.1.0.exe"
InstallDir "$LOCALAPPDATA\Programs\Notaku"
RequestExecutionLevel user
SetCompressor /SOLID lzma
!define MUI_ABORTWARNING
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\Notaku.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Jalankan Notaku"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Indonesian"
Section "Notaku"
  SetOutPath "$INSTDIR"
  File /r "dist\win-unpacked\*.*"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$DESKTOP\Notaku.lnk" "$INSTDIR\Notaku.exe"
  CreateDirectory "$SMPROGRAMS\Notaku"
  CreateShortcut "$SMPROGRAMS\Notaku\Notaku.lnk" "$INSTDIR\Notaku.exe"
  CreateShortcut "$SMPROGRAMS\Notaku\Hapus Notaku.lnk" "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Notaku" "DisplayName" "Notaku"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Notaku" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Notaku" "DisplayIcon" "$INSTDIR\Notaku.exe"
SectionEnd
Section "Uninstall"
  Delete "$DESKTOP\Notaku.lnk"
  RMDir /r "$SMPROGRAMS\Notaku"
  RMDir /r "$INSTDIR"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Notaku"
SectionEnd
