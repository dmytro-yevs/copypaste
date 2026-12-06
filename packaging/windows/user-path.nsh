; Puts the install directory on the per-user PATH so `copypaste-cli` runs from
; any terminal, and removes exactly that entry on uninstall.
;
; Only HKCU\Environment is touched: this is a per-user install. An NSIS string
; holds ${NSIS_MAX_STRLEN} characters, so a PATH that cannot be read whole, or
; that would not fit with the new entry, is left untouched rather than cut.

!include "LogicLib.nsh"
!include "WinMessages.nsh"

!define USER_ENVIRONMENT "Environment"

; Out: $R1 the user PATH without entries naming $INSTDIR (any case, with or
; without a trailing backslash; empty entries are kept), $R2 1 when one was
; dropped, $R3 1 when the PATH exists but cannot be read whole.
!macro DEFINE_USER_PATH_FILTER UN
Function ${UN}FilterInstallDirFromUserPath
  StrCpy $R1 ""
  StrCpy $R2 0
  StrCpy $R3 0
  ClearErrors
  ReadRegStr $R0 HKCU "${USER_ENVIRONMENT}" "Path"
  ${If} ${Errors}
    ; Missing, or present but too long or not a string.
    StrCpy $R4 0
    ${Do}
      ClearErrors
      EnumRegValue $R5 HKCU "${USER_ENVIRONMENT}" $R4
      ${If} ${Errors}
        ${ExitDo}
      ${EndIf}
      ${If} $R5 == "Path"
        StrCpy $R3 1
        ${ExitDo}
      ${EndIf}
      IntOp $R4 $R4 + 1
    ${Loop}
    Return
  ${EndIf}
  StrLen $R4 $R0
  IntOp $R5 ${NSIS_MAX_STRLEN} - 1
  ${If} $R4 >= $R5
    StrCpy $R3 1
    Return
  ${EndIf}
  StrCpy $R6 1
  ${Do}
    StrCpy $R4 0
    ${Do}
      StrCpy $R5 $R0 1 $R4
      ${If} $R5 == ""
      ${OrIf} $R5 == ";"
        ${ExitDo}
      ${EndIf}
      IntOp $R4 $R4 + 1
    ${Loop}
    StrCpy $R7 $R0 $R4
    IntOp $R4 $R4 + 1
    StrCpy $R0 $R0 "" $R4
    ${If} $R7 == $INSTDIR
    ${OrIf} $R7 == "$INSTDIR\"
      StrCpy $R2 1
    ${ElseIf} $R6 == 1
      StrCpy $R1 $R7
      StrCpy $R6 0
    ${Else}
      StrCpy $R1 "$R1;$R7"
    ${EndIf}
    ${If} $R5 == ""
      ${ExitDo}
    ${EndIf}
  ${Loop}
FunctionEnd
!macroend

!macro BROADCAST_ENVIRONMENT_CHANGE
  SendMessage ${HWND_BROADCAST} ${WM_SETTINGCHANGE} 0 "STR:${USER_ENVIRONMENT}" /TIMEOUT=5000
!macroend

!ifdef UNINSTALLER_OUTPUT

!insertmacro DEFINE_USER_PATH_FILTER "un."

Function un.RemoveInstallDirFromUserPath
  Call un.FilterInstallDirFromUserPath
  ${If} $R2 != 1
    Return
  ${EndIf}
  ${If} $R1 == ""
    DeleteRegValue HKCU "${USER_ENVIRONMENT}" "Path"
  ${Else}
    WriteRegExpandStr HKCU "${USER_ENVIRONMENT}" "Path" $R1
  ${EndIf}
  !insertmacro BROADCAST_ENVIRONMENT_CHANGE
FunctionEnd

!else

!insertmacro DEFINE_USER_PATH_FILTER ""

Function AddInstallDirToUserPath
  Call FilterInstallDirFromUserPath
  ${If} $R3 == 1
    DetailPrint "The user PATH is too long to change safely; add $INSTDIR to it to run copypaste-cli."
    Return
  ${EndIf}
  ${If} $R2 == 1
    Return
  ${EndIf}
  ${If} $R1 == ""
    StrCpy $R1 $INSTDIR
  ${Else}
    StrLen $R4 $R1
    StrLen $R5 $INSTDIR
    IntOp $R4 $R4 + $R5
    IntOp $R5 ${NSIS_MAX_STRLEN} - 2
    ${If} $R4 > $R5
      DetailPrint "The user PATH is too long to change safely; add $INSTDIR to it to run copypaste-cli."
      Return
    ${EndIf}
    StrCpy $R4 $R1 "" -1
    ${If} $R4 == ";"
      StrCpy $R1 "$R1$INSTDIR"
    ${Else}
      StrCpy $R1 "$R1;$INSTDIR"
    ${EndIf}
  ${EndIf}
  WriteRegExpandStr HKCU "${USER_ENVIRONMENT}" "Path" $R1
  !insertmacro BROADCAST_ENVIRONMENT_CHANGE
FunctionEnd

!endif
