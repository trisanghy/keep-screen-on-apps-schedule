Unicode true
!include "MUI2.nsh"
Name "Keep Screen On - Apps Schedule"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\KeepScreenOn"
RequestExecutionLevel user
Icon "..\assets\icon.ico"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
Section
 SetOutPath "$INSTDIR"
 File /oname=KeepScreenOn.exe "${EXE}"
 File "..\LICENSE"
 WriteUninstaller "$INSTDIR\Uninstall.exe"
 CreateDirectory "$SMPROGRAMS\Keep Screen On"
 CreateShortcut "$SMPROGRAMS\Keep Screen On\Keep Screen On.lnk" "$INSTDIR\KeepScreenOn.exe"
SectionEnd
Section "Uninstall"
 Delete "$INSTDIR\KeepScreenOn.exe"
 Delete "$INSTDIR\LICENSE"
 Delete "$INSTDIR\Uninstall.exe"
 Delete "$SMPROGRAMS\Keep Screen On\Keep Screen On.lnk"
 RMDir "$SMPROGRAMS\Keep Screen On"
 RMDir "$INSTDIR"
SectionEnd
