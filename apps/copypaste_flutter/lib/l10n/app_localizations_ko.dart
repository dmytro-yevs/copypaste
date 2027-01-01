// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get commonCancel => '취소';

  @override
  String get commonClose => '닫기';

  @override
  String get commonDone => '완료';

  @override
  String get commonRetry => '다시 시도';

  @override
  String get commonTryAgain => '다시 시도';

  @override
  String get commonCopy => '복사';

  @override
  String get commonDelete => '삭제';

  @override
  String get commonSave => '저장';

  @override
  String get commonContinue => '계속';

  @override
  String get commonBack => '뒤로';

  @override
  String get commonOpenSettings => '설정 열기';

  @override
  String get commonLoading => '불러오는 중';

  @override
  String get commonApply => '적용';

  @override
  String get commonClear => '지우기';

  @override
  String get commonUndo => '실행 취소';

  @override
  String get commonPin => '고정';

  @override
  String get commonEnable => '켜기';

  @override
  String get commonChoose => '선택';

  @override
  String get commonListSeparator => ', ';

  @override
  String get commonDetailSeparator => ' · ';

  @override
  String get settingsLanguageTitle => '언어';

  @override
  String get settingsLanguageDescription => 'CopyPaste 인터페이스의 언어를 선택합니다.';

  @override
  String get settingsLanguageSystem => '시스템 기본값';

  @override
  String get settingsLanguageKeywords =>
      '언어 로케일 번역 인터페이스 language locale translation interface';

  @override
  String get settingsRuntimeLaunchAtLoginUpdateFailed =>
      '로그인 시 시작 설정을 업데이트할 수 없습니다. 다시 시도하십시오.';

  @override
  String get settingsRuntimeStartupSettingsOpenFailed => '시스템 시작 설정을 열 수 없습니다.';

  @override
  String get settingsRuntimeRefreshFailed => '설정을 새로 고칠 수 없습니다. 다시 시도하십시오.';

  @override
  String get settingsRuntimeAppAlreadyExcluded => '이미 제외된 앱입니다.';

  @override
  String get settingsRuntimeChangeFailed => '요청한 변경 사항을 완료할 수 없습니다.';

  @override
  String get settingsRuntimeCapturePermissionsIncomplete =>
      '수집을 재개하려면 먼저 클립보드 수집 권한 설정을 완료해야 합니다.';

  @override
  String get settingsRuntimeCaptureStopUnconfirmed =>
      '클립보드 수집이 일시 정지되었습니다. Android 수집 서비스가 중지되었는지 확인되지 않았습니다.';

  @override
  String get settingsRuntimeNotificationPermissionRequired =>
      '수집 알림을 켜려면 알림 권한이 필요합니다.';

  @override
  String get settingsRuntimeSavedSettingsUnreadable =>
      'CopyPaste가 저장된 설정을 읽을 수 없습니다. 보호 값이 적용되어 있습니다. 환경설정을 검토하고 저장하여 복구하십시오.';

  @override
  String get settingsRuntimeSettingsRecovered =>
      'CopyPaste가 읽을 수 없는 설정을 보호 값으로 대체했습니다. 환경설정을 검토하고 저장하여 복구하십시오.';

  @override
  String get settingsRuntimeExcludedAppIdInvalid =>
      '앱 식별자는 비어 있지 않아야 하며 256바이트 이하여야 합니다.';

  @override
  String get settingsRuntimeExcludedAppsLimit => '최대 256개의 앱을 제외할 수 있습니다.';

  @override
  String get settingsRuntimeAutoPasteUpdateFailed =>
      '자동 붙여넣기 설정을 업데이트할 수 없습니다.';

  @override
  String get settingsRuntimeShortcutRegisterFailed => '해당 단축키를 등록할 수 없습니다.';

  @override
  String get settingsRuntimeShortcutPauseFailed => '현재 단축키를 일시 정지할 수 없습니다.';

  @override
  String get settingsRuntimeShortcutRestoreFailed => '단축키를 복원할 수 없습니다.';

  @override
  String get settingsRuntimeQuickPasteOpenFailed => 'Quick Paste를 열 수 없습니다.';

  @override
  String get settingsRuntimeAccessibilityRequestFailed =>
      '손쉬운 사용 권한을 요청할 수 없습니다.';

  @override
  String get settingsRuntimeLinuxIntegrationRefreshFailed =>
      'Linux 통합 상태를 새로 고칠 수 없습니다.';

  @override
  String get settingsRuntimeClipboardInputNotGranted =>
      '클립보드 입력 권한이 허용되지 않았습니다.';

  @override
  String get settingsRuntimeClipboardInputRequestFailed =>
      '클립보드 입력 권한을 요청할 수 없습니다.';

  @override
  String get settingsRuntimeDesktopIntegrationSetupOpenFailed =>
      '데스크톱 통합 설정을 열 수 없습니다.';

  @override
  String get settingsRuntimeTextHistoryFileType => 'CopyPaste 텍스트 기록';

  @override
  String get settingsRuntimeEncryptedBackupFileType => 'CopyPaste 암호화된 백업';

  @override
  String get settingsPortableBackupFileType => 'CopyPaste 휴대용 백업';

  @override
  String get settingsRuntimeNotificationImage => '이미지';

  @override
  String settingsRuntimeNotificationImageSize(int width, int height) {
    return '이미지 · $width × $height';
  }

  @override
  String get settingsRuntimeNotificationFile => '파일';

  @override
  String get updateRestoreInstallationFailed =>
      'CopyPaste가 업데이트 설치 상태를 복원할 수 없습니다.';

  @override
  String get updateLinuxAutomaticUnsupported =>
      '이 Linux 설치본은 자동으로 업데이트할 수 없습니다.';

  @override
  String get updateMacosPackageMissing => '이 릴리스에는 서명된 macOS 업데이트 패키지가 없습니다.';

  @override
  String get updateInstalledVersionInvalid => '설치된 CopyPaste 버전이 유효하지 않습니다.';

  @override
  String get updateCheckUnreachable =>
      'CopyPaste가 업데이트를 확인하기 위해 GitHub에 연결할 수 없습니다.';

  @override
  String get updateCheckTimedOut => '업데이트 확인 시간이 초과되었습니다.';

  @override
  String get updateCheckDeviceFailed => 'CopyPaste가 이 기기에서 업데이트를 확인할 수 없습니다.';

  @override
  String get updateCheckFailed => 'CopyPaste가 업데이트를 확인할 수 없습니다.';

  @override
  String get updateDownloadFailed => 'CopyPaste가 업데이트를 다운로드할 수 없습니다.';

  @override
  String get updateDownloadTimedOut => '업데이트 다운로드 시간이 초과되었습니다.';

  @override
  String get updateInstallFailed => 'CopyPaste가 업데이트를 설치할 수 없습니다.';

  @override
  String get updateContinueInAndroidInstaller =>
      'Android 시스템 설치 프로그램에서 계속하십시오.';

  @override
  String get updateContinueInPackageManager => '시스템 패키지 관리자에서 계속하십시오.';

  @override
  String get updateInstallerStarting => '설치 프로그램을 시작하는 중입니다.';

  @override
  String get updatePermissionRequiredAndroid =>
      'Android 설정에서 CopyPaste의 앱 설치를 허용한 다음 계속하십시오.';

  @override
  String get updatePermissionRequiredLinux =>
      '이 업데이트를 설치하려면 시스템 패키지 관리자에서 인증하십시오.';

  @override
  String get updatePermissionRequired =>
      'CopyPaste가 이 업데이트를 설치하도록 허용한 다음 계속하십시오.';

  @override
  String get updateRestartRequired =>
      '업데이트가 설치되었습니다. 업데이트를 사용하려면 CopyPaste를 다시 시작하십시오.';

  @override
  String get updateRestarting => 'CopyPaste를 다시 시작하는 중입니다.';

  @override
  String get updateRestartFailed => 'CopyPaste를 다시 시작할 수 없습니다. 다시 시도하십시오.';

  @override
  String get updateReleasePageOpenFailed => 'CopyPaste가 릴리스 페이지를 열 수 없습니다.';

  @override
  String get updatePackageInvalid => '다운로드한 업데이트가 유효한 CopyPaste 패키지가 아닙니다.';

  @override
  String get updateSignatureInvalid => '다운로드한 업데이트의 서명이 유효하지 않습니다.';

  @override
  String get updateDowngradeRefused => '다운로드한 패키지가 현재 버전보다 최신이 아닙니다.';

  @override
  String get updateHomebrewRequired =>
      '여기에서 업데이트하려면 Homebrew로 CopyPaste를 설치하십시오.';

  @override
  String get updateInstallationCancelled => '업데이트 설치가 취소되었습니다.';

  @override
  String get updateInstallationBlocked =>
      '기기 보호 기능(Play Protect, Auto Blocker)이 이 업데이트를 차단했습니다. 해당 설정에서 허용한 다음 다시 확인하십시오.';

  @override
  String get updateAutoBlockerBlocked =>
      'Samsung Auto Blocker가 이 업데이트를 차단했습니다.';

  @override
  String get updateAutoBlockerTitle => 'Auto Blocker 끄기';

  @override
  String get updateAutoBlockerDescription => '업데이트 후 다시 켜세요.';

  @override
  String get updateDeveloperUnverified =>
      'Android가 이 업데이트를 차단했습니다: 확인되지 않은 개발자입니다.';

  @override
  String get updateVerificationUnavailable =>
      'Android가 이 업데이트를 확인하지 못했습니다. 온라인에서 다시 시도하세요.';

  @override
  String get updateUnverifiedAllowTitle => '확인되지 않은 개발자의 앱 허용';

  @override
  String get updateUnverifiedAllowDescription =>
      '개발자 옵션에서 설정합니다. 처음 한 번 24시간 기다립니다.';

  @override
  String get updateInstallGuideAction => '설치 가이드';

  @override
  String get updateAdbInstallTitle => '컴퓨터에서 설치';

  @override
  String get updateInstallationConflict => '업데이트가 설치된 앱과 충돌합니다.';

  @override
  String get updateInstallationIncompatible => '업데이트가 이 기기와 호환되지 않습니다.';

  @override
  String get updateInstallationStorage => '업데이트를 설치하려면 저장 공간을 확보하십시오.';

  @override
  String get updateInstallationInterrupted => '업데이트 설치가 중단되었습니다. 다시 시도하십시오.';

  @override
  String get updateInstallationBusy => '업데이트 설치가 이미 진행 중입니다.';

  @override
  String get updatePackageDetailsInvalid => '업데이트 패키지 정보가 유효하지 않습니다.';

  @override
  String get updateIntegrityCheckFailed => '다운로드한 업데이트가 무결성 검사를 통과하지 못했습니다.';

  @override
  String get updateInstallerLaunchFailed =>
      'CopyPaste가 시스템 설치 프로그램을 시작할 수 없습니다.';

  @override
  String get updateInstallLocationTranslocated =>
      '업데이트하려면 CopyPaste를 응용 프로그램 폴더로 이동한 다음 그곳에서 여십시오.';

  @override
  String get updateInstallLocationUnwritable =>
      'CopyPaste가 현재 폴더에서 자신을 교체할 수 없습니다. 릴리스 페이지를 사용하여 업데이트하십시오.';

  @override
  String get updateReplacementBlocked =>
      'macOS가 CopyPaste 교체를 차단했습니다. 앱 관리 설정에서 허용하거나 릴리스 페이지를 사용하십시오.';

  @override
  String get updatePackageNotDownloadable =>
      '이 플랫폼은 다운로드 가능한 업데이트 패키지를 사용하지 않습니다.';

  @override
  String get updatePackageSizeInvalid => '업데이트 패키지 크기가 유효하지 않습니다.';

  @override
  String get updateUpdaterSignatureInvalid => '다운로드한 업데이트의 업데이터 서명이 유효하지 않습니다.';

  @override
  String get updatePackageUrlUntrusted => '업데이트 패키지 URL을 신뢰할 수 없습니다.';

  @override
  String get updateDownloadLeftGitHub => '업데이트 다운로드가 GitHub 외부로 이동했습니다.';

  @override
  String get updateDownloadTooManyRedirects =>
      '업데이트 다운로드에서 리디렉션이 너무 많이 발생했습니다.';

  @override
  String get updatePackageTooLarge => '업데이트 패키지가 너무 큽니다.';

  @override
  String get updateSignatureSizeInvalid => '업데이터 서명 크기가 유효하지 않습니다.';

  @override
  String get updateMetadataInvalid => 'GitHub에서 유효하지 않은 업데이트 메타데이터를 반환했습니다.';

  @override
  String get updateMetadataTooLarge => '업데이트 메타데이터가 너무 큽니다.';

  @override
  String get quickPasteActionFailedTitle => '작업 실패';

  @override
  String get quickPasteOpenAppSemantics => 'CopyPaste 열기';

  @override
  String get quickPasteToggleClipDetails => '클립 세부 정보 표시 또는 숨기기';

  @override
  String get quickPasteSearchPlaceholder => '입력하여 검색…';

  @override
  String get quickPasteHistoryUnavailable => '기록을 사용할 수 없음';

  @override
  String get quickPasteNoClipsFound => '클립을 찾을 수 없음';

  @override
  String get quickPasteLoadMore => '더 불러오기';

  @override
  String get quickPasteTransferFailed => '실패';

  @override
  String get quickPasteClipUnavailable => '클립을 사용할 수 없음';

  @override
  String get quickPasteFileFallbackName => '파일';

  @override
  String get quickPastePathUnavailable => '경로를 알 수 없음';

  @override
  String get quickPasteSettings => '설정…';

  @override
  String get quickPasteAbout => '정보';

  @override
  String get quickPasteQuit => '종료';

  @override
  String get quickPasteClearHistory => '기록 지우기…';

  @override
  String get quickPasteClearHistoryTitle => '기록을 지우시겠습니까?';

  @override
  String get quickPasteClearHistoryMessage =>
      '고정된 클립은 유지됩니다. 페어링된 기기에서도 지워집니다.';

  @override
  String get quickPasteClearHistoryFailed => '기록을 삭제할 수 없습니다.';

  @override
  String get quickPasteAboutDescription =>
      'macOS, Android, Windows, Linux에서 사용하는 비공개 클립보드 기록.';

  @override
  String get quickPasteMoreActions => '추가 작업';

  @override
  String get quickPasteHintPaste => '붙여넣기';

  @override
  String get quickPasteHintPlainText => '일반 텍스트';

  @override
  String get quickPasteHintTransform => '변환';

  @override
  String get transfersTitle => '전송';

  @override
  String transfersActiveTooltip(int count, String written, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '진행 중인 전송 $count개',
    );
    return '$_temp0 · $written / $total';
  }

  @override
  String transfersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 진행 중',
    );
    return '$_temp0';
  }

  @override
  String get transfersShowLatest => '최신';

  @override
  String get transfersShowEarlier => '이전';

  @override
  String get transfersClearCompletedHistory => '기록 지우기';

  @override
  String get transfersEmptyTitle => '전송 없음';

  @override
  String get transfersEmptyMessage => '파일 가져오기, 다운로드 및 보내는 전송이 여기에 표시됩니다.';

  @override
  String transfersSpeed(String size) {
    return '$size/s';
  }

  @override
  String transfersBytesProgress(String written, String total) {
    return '$written / $total';
  }

  @override
  String transfersProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String transfersStatusSize(String status, String size) {
    return '$status · $size';
  }

  @override
  String transfersStatusProgress(String status, String written, String total) {
    return '$status · $written / $total';
  }

  @override
  String get transfersRemoveFromHistory => '기록에서 제거';

  @override
  String get transfersCancelDownload => '다운로드 취소';

  @override
  String get transfersShowFile => '파일 보기';

  @override
  String get transfersHiddenFile => '숨겨진 파일';

  @override
  String get transfersPhaseSending => '보내는 중';

  @override
  String get transfersPhaseDownloading => '다운로드 중';

  @override
  String get transfersPhaseAdding => '추가 중';

  @override
  String get transfersPhaseAdded => '추가됨';

  @override
  String get transfersPhaseSent => '보냄';

  @override
  String get transfersPhaseCompleted => '완료됨';

  @override
  String get transfersPhaseCancelled => '취소됨';

  @override
  String get transfersPhaseInterrupted => '중단됨';

  @override
  String get transfersPhaseFailed => '실패';

  @override
  String get transfersUpdatesUnavailable =>
      '전송 업데이트를 사용할 수 없습니다. 새로 고치려면 다시 여십시오.';

  @override
  String get transfersUpdatesLoadFailed => '전송 업데이트를 불러올 수 없습니다.';

  @override
  String get transfersRetryFailed => '이 파일을 다시 시도할 수 없습니다.';

  @override
  String get transfersClearHistoryFailed => '전송 기록을 지울 수 없습니다.';

  @override
  String get transfersRemoveRecordFailed => '이 기록 항목을 제거할 수 없습니다.';

  @override
  String get transfersCancelFailed => '전송을 취소할 수 없습니다. 아직 진행 중일 수 있습니다.';

  @override
  String get transfersSavedFileUnavailable =>
      '저장된 파일을 사용할 수 없습니다. 이동되었거나 삭제되었을 수 있습니다.';

  @override
  String notificationsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '읽지 않은 알림 $count개',
      zero: '알림',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => '알림';

  @override
  String get notificationsClearRead => '읽은 알림 지우기';

  @override
  String get notificationsEmptyTitle => '알림 없음';

  @override
  String get notificationsEmptyMessage => '페어링 요청과 그 결과가 여기에 표시됩니다.';

  @override
  String get notificationsSystemAlertTitle => '시스템 알림';

  @override
  String get notificationsReview => '검토';

  @override
  String get notificationsConnectionRequest => '페어링 요청';

  @override
  String get notificationsConfirmConnection => '페어링 확인';

  @override
  String get notificationsDeviceConnected => '기기 페어링됨';

  @override
  String get notificationsConnectionRejected => '페어링 거부됨';

  @override
  String get notificationsConnectionCancelled => '페어링 취소됨';

  @override
  String get notificationsConnectionRequestExpired => '페어링 요청 만료됨';

  @override
  String get notificationsConnectionFailed => '페어링 실패';

  @override
  String get notificationsNearbyDevice => '근처 기기';

  @override
  String get notificationsPermissionDenied =>
      '백그라운드에서 요청을 받으려면 OS 설정에서 시스템 알림을 허용하십시오.';

  @override
  String get notificationsAllow => '알림 허용';

  @override
  String get notificationsSystemUnavailable =>
      '시스템 알림을 사용할 수 없습니다. 페어링 요청은 여기에 계속 표시됩니다.';

  @override
  String get platformCaptureStateUnavailable => '사용할 수 없음';

  @override
  String get platformCaptureStatePaused => '일시 정지됨';

  @override
  String get platformCaptureStateRunning => '수집 중';

  @override
  String get platformCaptureStateHeld => '차단됨';

  @override
  String get platformCaptureStateStopped => '실행 중이 아님';

  @override
  String get platformCaptureActionUnavailable => '수집을 사용할 수 없음';

  @override
  String get platformCaptureActionResume => '수집 재개';

  @override
  String get platformCaptureActionPause => '수집 일시 정지';

  @override
  String get platformCaptureActionShowCause => '수집이 차단된 이유 보기';

  @override
  String get platformCaptureActionResumeStopped => '수집 재개(실행 중이 아님)';

  @override
  String get platformTraySettings => '설정';

  @override
  String get platformTrayQuit => '종료';

  @override
  String get platformWindowControlsUnavailable =>
      '데스크톱 창 제어를 사용할 수 없습니다. CopyPaste가 계속 표시됩니다.';

  @override
  String get platformTrayUnavailable =>
      '시스템 트레이를 사용할 수 없습니다. CopyPaste를 열어 둔 채로 다시 시도하거나 종료하십시오.';

  @override
  String get platformQuitFailed => 'CopyPaste를 종료할 수 없습니다.';

  @override
  String get platformVisibilityChangeFailed =>
      '앱 표시 여부를 변경할 수 없습니다. 다시 시도하십시오.';

  @override
  String get platformCaptureNotificationTitle => '클립보드 저장됨';

  @override
  String get platformCaptureNotificationBody => 'CopyPaste에 새 클립이 추가되었습니다.';

  @override
  String get captureTooLargeTitle => '복사본이 너무 커서 저장되지 않았습니다';

  @override
  String get platformPairingNotificationTitle => '페어링 요청';

  @override
  String platformPairingNotificationBody(String peerName) {
    return '$peerName에서 페어링을 요청합니다. CopyPaste를 열어 코드를 비교하고 확인하십시오.';
  }

  @override
  String get platformPairingNotificationChannelName => '기기 페어링 요청';

  @override
  String get platformPairingNotificationChannelDescription => '근처 기기의 페어링 요청';

  @override
  String get platformNotificationDefaultAction => '열기';

  @override
  String get platformFilesSelectionFailed => '파일을 선택할 수 없습니다.';

  @override
  String get platformFilesOnlyRegular => '일반 파일만 가져올 수 있습니다.';

  @override
  String get platformFilePickerBusy => '파일 선택기가 이미 열려 있습니다.';

  @override
  String get platformFilePickerClosed => '파일 선택기가 닫혔습니다.';

  @override
  String get platformFolderSelectionFailed => '폴더를 선택할 수 없습니다.';

  @override
  String get platformFolderUnavailable => '선택한 폴더를 사용할 수 없습니다.';

  @override
  String get platformFileOverSizeLimit => '파일이 설정의 크기 한도를 초과합니다.';

  @override
  String get platformFileReadFailed => '파일을 읽을 수 없습니다. 접근 권한과 여유 공간을 확인하세요.';

  @override
  String get platformSelectedFilesUnreadable => '선택한 파일을 읽을 수 없습니다.';

  @override
  String get platformModulesUnavailable => '이 기기에서는 모듈을 사용할 수 없습니다.';

  @override
  String get platformSmsAccessConfigureFailed => 'SMS 접근 권한을 구성할 수 없습니다.';

  @override
  String get platformSmsAccessVerifyFailed => 'SMS 접근 권한을 확인할 수 없습니다.';

  @override
  String get platformSmsAppMissing => '먼저 CopyPaste SMS를 설치하세요.';

  @override
  String get platformSmsShizukuUnavailable =>
      'Shizuku를 시작하거나 ADB 설정 명령을 사용하세요.';

  @override
  String get platformSmsAccessDenied =>
      'SMS 접근 권한이 부여되지 않았습니다. 권한을 확인하거나 ADB 설정을 사용하세요.';

  @override
  String get platformSmsAppDownloadFailed => 'CopyPaste SMS 다운로드를 열 수 없습니다.';

  @override
  String get platformUpdatesUnavailableHere => '여기에서는 앱 업데이트를 사용할 수 없습니다.';

  @override
  String get platformUpdateVersionUnavailable => '설치된 버전을 확인할 수 없습니다.';

  @override
  String get platformUpdatesUnavailableInstallation =>
      '이 설치본에서는 앱 업데이트를 사용할 수 없습니다.';

  @override
  String get platformUpdateLinuxUnsupported =>
      '이 Linux 설치본은 자동으로 업데이트할 수 없습니다.';

  @override
  String get platformUpdateLinuxArchitectureMismatch =>
      '이 Linux 업데이트가 실행 중인 아키텍처와 일치하지 않습니다.';

  @override
  String get platformUpdateMacosUnsupported =>
      '이 macOS 설치본은 자동으로 업데이트할 수 없습니다.';

  @override
  String get platformUpdateUnsignedInstallation =>
      '여기서 업데이트하려면 서명된 CopyPaste 릴리스를 설치하세요.';

  @override
  String get platformUpdateAppImageNotWritable =>
      '여기서 업데이트하려면 CopyPaste를 쓰기 가능한 AppImage로 설치하세요.';

  @override
  String get platformUpdateArchitectureUnsupported =>
      '이 아키텍처에서는 자동 업데이트를 사용할 수 없습니다.';

  @override
  String get platformUpdatePackageSourceMissing =>
      '이 설치본에는 신뢰할 수 있는 패키지 출처가 없습니다.';

  @override
  String get platformUpdatePackageSourceInvalid => '이 설치본의 패키지 정보가 잘못되었습니다.';

  @override
  String get platformUpdatePackageKitUnavailable =>
      'PackageKit 서비스를 사용할 수 없습니다.';

  @override
  String get platformUpdatePackageKitUnsupported =>
      '이 시스템의 PackageKit은 로컬 패키지를 설치할 수 없습니다.';

  @override
  String get platformUpdateStartFailed => 'CopyPaste가 업데이트를 시작할 수 없습니다.';

  @override
  String get platformGlobalShortcutDescription => 'Quick Paste 열기';

  @override
  String get settingsSectionGeneral => '일반';

  @override
  String get settingsSectionAppearance => '모양';

  @override
  String get settingsThemeTitle => '테마';

  @override
  String get settingsThemeDescription => '라이트, 다크 또는 시스템 설정에 맞춤.';

  @override
  String get settingsThemeKeywords => '다크 모드 라이트 모드 색상 구성';

  @override
  String get settingsThemeSystem => '시스템';

  @override
  String get settingsThemeLight => '라이트';

  @override
  String get settingsThemeDark => '다크';

  @override
  String get settingsAccentTitle => '강조 색상';

  @override
  String get settingsAccentDescription => '선택 항목과 현재 위치를 강조합니다.';

  @override
  String get settingsAccentKeywords => '강조색 색조';

  @override
  String get settingsAccentSystem => '시스템';

  @override
  String get settingsAccentStandard => '기본';

  @override
  String get settingsAccentPurple => '보라';

  @override
  String get settingsAccentPink => '분홍';

  @override
  String get settingsAccentRed => '빨강';

  @override
  String get settingsAccentOrange => '주황';

  @override
  String get settingsAccentYellow => '노랑';

  @override
  String get settingsAccentGreen => '초록';

  @override
  String get settingsAccentTeal => '청록';

  @override
  String get settingsAccentGraphite => '그래파이트';

  @override
  String get settingsSectionClipboard => '클립보드';

  @override
  String get settingsSectionPrivacy => '개인정보 보호';

  @override
  String get settingsSectionQuickPaste => 'Quick Paste';

  @override
  String get settingsSectionSync => '동기화';

  @override
  String get settingsSectionNotifications => '알림';

  @override
  String get settingsSectionData => '데이터';

  @override
  String get settingsSectionModules => '모듈';

  @override
  String get settingsSectionRules => '콘텐츠 규칙';

  @override
  String get settingsSectionRulesSummary =>
      '클립에 자동으로 태그를 지정하거나 건너뛰거나 보호하거나 만료합니다.';

  @override
  String get settingsSectionQuickAccess => '빠른 액세스';

  @override
  String get settingsSectionTransforms => '텍스트 변환';

  @override
  String get settingsGroupApp => '앱';

  @override
  String get settingsGroupCapture => '수집';

  @override
  String get settingsGroupPasting => '붙여넣기';

  @override
  String get settingsGroupSyncAndData => '동기화 및 데이터';

  @override
  String get settingsGroupExtensions => '확장';

  @override
  String get settingsGroupSupport => '지원';

  @override
  String get pasteQueueSettingsTitle => 'Paste Queue';

  @override
  String get pasteQueueSettingsSummary => '여러 클립을 모아 순서대로 붙여넣습니다.';

  @override
  String pasteQueuePasted(int position, int total) {
    return '$total개 중 $position번째를 붙여 넣었습니다';
  }

  @override
  String pasteQueueCopied(int position, int total) {
    return '$total개 중 $position번째 클립이 클립보드에 있습니다';
  }

  @override
  String pasteQueuePastedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 붙여 넣었습니다',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueCopiedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개가 클립보드에 있습니다',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueFinished => '대기열 완료';

  @override
  String pasteQueueAdded(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '추가됨, 대기열에 $total개',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueNothingToPaste => '대기열이 비어 있어 붙여 넣지 않았습니다';

  @override
  String get pasteQueueMixed => '모두 붙여 넣기는 텍스트만 또는 파일만 있는 대기열에서 작동합니다';

  @override
  String get pasteQueueSeveralFiles => '파일은 하나씩 붙여 넣으세요.';

  @override
  String pasteQueueUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 더 이상 사용할 수 없습니다',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCopyOnlyTitle => '다음 붙여 넣기가 복사만 합니다';

  @override
  String get pasteQueueAccessibilityMessage =>
      '클립을 복사했습니다. 자동으로 붙여 넣으려면 손쉬운 사용을 허용하세요.';

  @override
  String get pasteQueuePasteUnsupported => '자동으로 붙여 넣지 못했습니다. 대신 클립을 복사했습니다.';

  @override
  String get pasteQueueTargetElevated => '관리자 앱에는 붙여 넣을 수 없습니다. 대신 클립을 복사했습니다.';

  @override
  String get pasteQueueNoTarget => '붙여 넣을 앱이 없습니다. 대신 클립을 복사했습니다.';

  @override
  String get pasteQueueCollectingStarted => '클립 수집 중';

  @override
  String get pasteQueueCollectingStopped => '수집을 중지했습니다';

  @override
  String get pasteQueueFailed => 'Paste Queue 작업을 완료하지 못했습니다';

  @override
  String pasteQueueSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 대기 중',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueSummaryCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 대기 중 · 수집 중',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCollectingLabel => '수집 중';

  @override
  String get pasteQueueFinishedSummary => '완료';

  @override
  String pasteQueueFull(int max) {
    return '대기열이 가득 찼습니다($max)';
  }

  @override
  String get pasteQueueFullMessage => '새 클립이 더 이상 추가되지 않습니다.';

  @override
  String get pasteQueueEmptyTitle => 'Paste Queue가 비어 있습니다';

  @override
  String get pasteQueueEmptyMessage => '클립을 모으거나 기록에서 추가하세요.';

  @override
  String get pasteQueueCollectingEmptyTitle => '복사하면 추가됩니다';

  @override
  String get pasteQueueStartCollecting => '수집 시작';

  @override
  String get pasteQueueStopCollecting => '수집 중지';

  @override
  String get pasteQueueLoadFailed => '대기열을 불러오지 못했습니다';

  @override
  String get pasteQueuePasteNext => '다음 붙여 넣기';

  @override
  String get pasteQueueCopyNext => '다음 복사';

  @override
  String get pasteQueuePasteAll => '모두 붙여 넣기';

  @override
  String get pasteQueueCopyAll => '모두 복사';

  @override
  String get pasteQueueReverse => '순서 뒤집기';

  @override
  String get pasteQueueStepBack => '한 단계 뒤로';

  @override
  String get pasteQueueSkip => '건너뛰기';

  @override
  String get pasteQueueRemovePasted => '붙여 넣은 클립 제거';

  @override
  String get pasteQueueCleared => '대기열을 비웠습니다';

  @override
  String get pasteQueueUndo => '실행 취소';

  @override
  String get pasteQueueStartFresh => '새로 시작';

  @override
  String get pasteQueueAppend => '이어서 추가';

  @override
  String get pasteQueueRestartTitle => '새로 수집을 시작할까요?';

  @override
  String get pasteQueueRestartMessage =>
      '새로 시작은 붙여 넣은 클립을 제거하고, 이어서 추가는 유지합니다.';

  @override
  String pasteQueueStale(String time) {
    return '$time의 대기열';
  }

  @override
  String get pasteQueueStatusPasted => '붙여 넣음';

  @override
  String get pasteQueueStatusSkipped => '건너뜀';

  @override
  String get pasteQueueStatusUnavailable => '더 이상 사용할 수 없음';

  @override
  String get pasteQueueEdited => '편집됨';

  @override
  String get pasteQueueSecret => '비밀';

  @override
  String get pasteQueueKindImage => '이미지';

  @override
  String get pasteQueueKindFiles => '파일';

  @override
  String pasteQueueRenderedAt(String time) {
    return '$time에 생성됨';
  }

  @override
  String pasteQueueRowLabel(String position, String content) {
    return '클립 $position: $content';
  }

  @override
  String pasteQueueMoved(int position) {
    return '$position번째 위치로 이동했습니다';
  }

  @override
  String get pasteQueueMoveUp => '위로 이동';

  @override
  String get pasteQueueMoveDown => '아래로 이동';

  @override
  String get pasteQueueMoveToTop => '맨 위로 이동';

  @override
  String get pasteQueueMoveToBottom => '맨 아래로 이동';

  @override
  String get pasteQueueReorder => '끌어서 순서 변경';

  @override
  String get pasteQueueMoreActions => '추가 작업';

  @override
  String get pasteQueuePasteNow => '지금 붙여 넣기';

  @override
  String get pasteQueueEdit => '텍스트 편집';

  @override
  String get pasteQueueUseOriginal => '원래 텍스트 사용';

  @override
  String get pasteQueueRemove => '대기열에서 제거';

  @override
  String get pasteQueueEditTitle => '대기열 텍스트 편집';

  @override
  String get pasteQueueEditMessage => '변경 사항은 이 대기열에만 적용됩니다.';

  @override
  String get pasteQueueShortcutPromptTitle => '단축키 설정';

  @override
  String get pasteQueueShortcutPromptMessage => 'CopyPaste를 열지 않고 모으고 붙여넣습니다.';

  @override
  String get pasteQueueShortcutToggleCollecting => '수집 시작 또는 중지';

  @override
  String get pasteQueueShortcutPasteNextPlain => '다음을 일반 텍스트로 붙여 넣기';

  @override
  String get pasteQueueShortcutDescription => '모든 앱에서 작동하는 전역 단축키입니다.';

  @override
  String get pasteQueueShortcutHeldByApp =>
      '다른 CopyPaste 단축키가 이 조합을 사용합니다. 이전 단축키가 유지됩니다.';

  @override
  String get pasteQueueShortcutInUse => '다른 앱이 이 조합을 사용 중입니다.';

  @override
  String get pasteQueueShortcutRejected => '시스템에서 이 조합을 거부했습니다. 이전 단축키가 유지됩니다.';

  @override
  String get pasteQueueShortcutAltGr =>
      'Ctrl+Alt는 많은 자판에서 문자를 입력합니다. 다른 조합을 선택하세요.';

  @override
  String get pasteQueueShortcutUnavailable => '이 세션에서는 전역 단축키를 사용할 수 없습니다.';

  @override
  String get pasteQueueShortcutFailed => '이 단축키를 설정하지 못했습니다.';

  @override
  String get pasteQueueEnableTitle => 'Paste Queue 사용';

  @override
  String get pasteQueueEnableDescription => '끄면 단축키와 수집이 중지됩니다.';

  @override
  String get pasteQueuePasteNextStyleTitle => '다음 붙여 넣기 동작';

  @override
  String get pasteQueuePasteIntoApp => '앞에 있는 앱에 붙여 넣기';

  @override
  String get pasteQueueClipboardOnly => '클립보드에만 넣기';

  @override
  String get pasteQueueInsertTitle => '새 클립 추가 위치';

  @override
  String get pasteQueueInsertEnd => '끝(선입선출)';

  @override
  String get pasteQueueInsertStart => '처음(후입선출)';

  @override
  String get pasteQueueEndBehaviorTitle => '마지막 클립 다음';

  @override
  String get pasteQueueEndStop => '중지';

  @override
  String get pasteQueueEndLoop => '처음부터 다시';

  @override
  String get pasteQueueEndKeepLast => '마지막 클립 계속 붙여 넣기';

  @override
  String get pasteQueueSeparatorTitle => '모두 붙여 넣기 구분자';

  @override
  String get pasteQueueSeparatorDescription => '한 번에 모두 붙여 넣을 때 클립 사이에 들어갑니다.';

  @override
  String get pasteQueueSeparatorNewLine => '줄 바꿈';

  @override
  String get pasteQueueSeparatorBlankLine => '빈 줄';

  @override
  String get pasteQueueSeparatorTab => '탭';

  @override
  String get pasteQueueSeparatorSpace => '공백';

  @override
  String get pasteQueueSeparatorComma => '쉼표';

  @override
  String get pasteQueueSeparatorCommaSpace => '쉼표와 공백';

  @override
  String get pasteQueueSeparatorNone => '없음';

  @override
  String get pasteQueueSeparatorCustom => '사용자 지정';

  @override
  String get pasteQueueCustomSeparatorPlaceholder => '최대 32자, \\n 및 \\t 사용 가능';

  @override
  String get pasteQueuePlainTextTitle => '항상 일반 텍스트로 붙여 넣기';

  @override
  String get pasteQueueIdleStopTitle => '수집 자동 중지 시간';

  @override
  String get pasteQueueIdleStopDescription => '새 클립이 없는 시간입니다.';

  @override
  String pasteQueueIdleMinutes(int minutes) {
    return '$minutes분';
  }

  @override
  String get pasteQueueIdleNever => '안 함';

  @override
  String get pasteQueueMaxEntriesTitle => '대기열 크기 제한';

  @override
  String get pasteQueueMaxEntriesDescription => '가득 차면 새 클립이 추가되지 않습니다.';

  @override
  String get pasteQueueRestoreTitle => '완료되면 이전 클립보드 복원';

  @override
  String get pasteQueueSettingsKeywords => 'paste queue 대기열 수집 순서 단축키 구분자';

  @override
  String get settingsSectionAbout => '정보';

  @override
  String get settingsModulesDescription => 'CopyPaste의 선택적 기능.';

  @override
  String get settingsQuickPasteDescription => '어느 앱에서나 클립보드 기록을 엽니다.';

  @override
  String get settingsUnavailableTitle => '설정을 사용할 수 없음';

  @override
  String get settingsNoResultsTitle => '설정을 찾을 수 없음';

  @override
  String get settingsNoResultsMessage => '다른 검색어로 시도하십시오.';

  @override
  String get settingsAttentionTitle => '설정 확인 필요';

  @override
  String get settingsSearchPlaceholder => '설정 검색';

  @override
  String get settingsBackToSettings => '설정으로 돌아가기';

  @override
  String get settingsStartOnBootTitle => '기기 부팅 시 시작';

  @override
  String get settingsStartAtLoginTitle => '로그인 시 시작';

  @override
  String get settingsStartupSearchDescription => 'CopyPaste를 자동으로 시작합니다.';

  @override
  String get settingsStartupKeywords =>
      '시작 로그인 부팅 실행 자동 자동시작 startup login boot launch automatically autostart';

  @override
  String get settingsStartupWindowsApproval =>
      '작업 관리자에서 비활성화되어 있습니다. 설정 → 앱 → 시작 프로그램에서 CopyPaste를 켜십시오.';

  @override
  String get settingsStartupMacApproval =>
      '시스템 설정 → 일반 → 로그인 항목에서 CopyPaste를 허용하십시오.';

  @override
  String get settingsStartupUnavailable => '이 설치본에서는 자동 시작을 사용할 수 없습니다.';

  @override
  String get settingsStartupAndroidDescription => '재시작 후 백그라운드 서비스를 다시 실행합니다.';

  @override
  String get settingsShowInDock => 'Dock에 표시';

  @override
  String get settingsShowInTaskbar => '작업 표시줄에 표시';

  @override
  String get settingsTaskbarVisibilityDescription => '창 전환을 위한 앱 아이콘을 표시합니다.';

  @override
  String get settingsTaskbarVisibilityKeywords =>
      '독 작업표시줄 앱 아이콘 표시 dock taskbar application icon visibility';

  @override
  String get settingsShowInMenuBar => '메뉴 막대에 표시';

  @override
  String get settingsShowInSystemTray => '시스템 트레이에 표시';

  @override
  String get settingsTrayVisibilityDescription =>
      'CopyPaste와 수집 제어에 빠르게 접근할 수 있도록 표시합니다.';

  @override
  String get settingsTrayVisibilityKeywords =>
      '트레이 메뉴 막대 메뉴막대 상태 아이콘 표시 tray menu bar menubar status icon visibility';

  @override
  String get settingsLightweightModeTitle => '경량 모드';

  @override
  String get settingsLightweightModeDescription =>
      '창을 닫으면 수집과 동기화를 제외한 모든 것이 중지됩니다.';

  @override
  String get settingsLightweightModeKeywords =>
      '경량 닫기 종료 백그라운드 메모리 lightweight close quit background memory';

  @override
  String get settingsModulesSearchDescription => '선택적 모듈을 설치, 업데이트 및 제거합니다.';

  @override
  String get settingsModulesKeywords => '기능 명령 확장 features commands extensions';

  @override
  String get settingsAndroidCaptureTitle => 'Android 백그라운드 수집';

  @override
  String get settingsAndroidCaptureSearchDescription =>
      'Shizuku 또는 ADB로 설정하는 전체 또는 제한 모드.';

  @override
  String get settingsAndroidCaptureKeywords =>
      '백그라운드 권한 설정 background permissions setup';

  @override
  String get settingsAndroidCaptureDescription =>
      '전체 또는 제한 모드와 Shizuku·ADB 1회 설정.';

  @override
  String get settingsOpenSetup => '설정 열기';

  @override
  String get settingsSaveScreenshotsTitle => '스크린샷 저장';

  @override
  String get settingsSaveScreenshotsSearchDescription =>
      '새 Android 스크린샷을 기록에 자동으로 저장합니다.';

  @override
  String get settingsSaveScreenshotsKeywords =>
      '이미지 사진 수집 권한 images photos capture permissions';

  @override
  String get settingsSaveScreenshotsDescription => '새 스크린샷을 기록에 자동으로 추가합니다.';

  @override
  String get settingsScreenshotAccessTitle => '스크린샷 접근 권한';

  @override
  String get settingsScreenshotAccessDescription =>
      '백그라운드에서 스크린샷을 저장하는 데 필요합니다.';

  @override
  String get settingsAllowAccess => '접근 허용';

  @override
  String get settingsScreenshotCaptureStoppedTitle => '스크린샷 수집이 실행 중이 아님';

  @override
  String get settingsScreenshotCaptureStoppedMessage =>
      '새 스크린샷이 저장되지 않고 있습니다. 서비스를 다시 시작하려면 수집을 재개하십시오.';

  @override
  String get settingsResumeCapture => '수집 재개';

  @override
  String get settingsClipboardCaptureTitle => '클립보드 수집';

  @override
  String get settingsClipboardCaptureSearchDescription =>
      '클립보드 수집을 일시 정지하거나 재개합니다.';

  @override
  String get settingsPasteAccessSearchDescription =>
      'CopyPaste가 다른 앱의 복사 내용을 저장하도록 허용합니다.';

  @override
  String get settingsCaptureStateUnavailable => '상태를 알 수 없음';

  @override
  String get settingsCaptureStoppedTitle => '수집이 실행 중이 아님';

  @override
  String get settingsCaptureStoppedMessage =>
      '현재 CopyPaste가 이 기기에서 클립보드 변경 사항을 받고 있지 않습니다.';

  @override
  String get settingsLinuxClipboardAccessTitle => '클립보드 접근';

  @override
  String get settingsLinuxClipboardAccessReady => '준비되었습니다.';

  @override
  String get settingsCaptureCheckAgain => '다시 확인';

  @override
  String get settingsRetentionTitle => '보관 기간';

  @override
  String get settingsRetentionDescription => '고정되지 않은 오래된 클립을 자동으로 제거합니다.';

  @override
  String get settingsRetentionForever => '영구 보관';

  @override
  String settingsRetentionForeverQuotaHint(String quota) {
    return '고정되지 않은 클립은 $quota 초과 시에만 제거됩니다.';
  }

  @override
  String settingsRetentionForeverLimitsHint(String quota, String items) {
    return '고정되지 않은 클립은 $quota 또는 $items 초과 시에만 제거됩니다.';
  }

  @override
  String get settingsHistoryLimitTitle => '항목 수 제한';

  @override
  String get settingsHistoryLimitDescription => '기록에 보관할 최대 클립 수입니다.';

  @override
  String get settingsHistoryLimitKeywords =>
      '항목 개수 최대 클립 items count clips maximum';

  @override
  String get settingsHistoryLimitNone => '제한 없음';

  @override
  String settingsHistoryLimitItems(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString개',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageQuotaTitle => '저장 공간 할당량';

  @override
  String get settingsStorageQuotaDescription => '고정되지 않은 기록이 사용하는 최대 로컬 저장 공간.';

  @override
  String get settingsStorageQuotaKeywords => '디스크 공간 한도 disk space limit';

  @override
  String get settingsMaxFileSizeTitle => '최대 파일 크기';

  @override
  String get settingsMaxFileSizeSearchDescription => '파일 추가 및 다운로드 한도.';

  @override
  String get settingsMaxFileSizeKeywords =>
      '가져오기 다운로드 전송 크기 한도 import download transfer size limit';

  @override
  String get settingsMaxFileSizeDescription => '추가하거나 다운로드할 수 있는 최대 파일 크기입니다.';

  @override
  String get settingsFileStorageTitle => '파일 저장 방식';

  @override
  String get settingsFileStorageDescription =>
      '링크는 원본 파일이 필요하고, 사본은 자체 파일을 보관합니다.';

  @override
  String get settingsFileStorageKeywords =>
      '파일 사본 링크 원본 보관 저장 오프라인 files copy link original keep store offline';

  @override
  String get settingsFileStorageLink => '원본 링크';

  @override
  String get settingsFileStorageCopy => '사본 보관';

  @override
  String get settingsSaveFolderTitle => '파일 저장 위치';

  @override
  String get settingsSaveFolderAsk => '매번 묻기';

  @override
  String get settingsSaveFolderAskAction => '매번 묻기';

  @override
  String get settingsSaveFolderChooseAction => '폴더 선택';

  @override
  String get settingsSaveFolderSearchDescription => '다운로드한 파일을 저장할 폴더입니다.';

  @override
  String get settingsSaveFolderKeywords =>
      '다운로드 폴더 대상 디렉터리 저장 위치 download folder destination directory save location';

  @override
  String get settingsAutoDownloadTitle => '받은 파일 다운로드';

  @override
  String get settingsAutoDownloadDescription => '다른 기기가 온라인일 때 해당 파일을 저장합니다.';

  @override
  String get settingsAutoDownloadNeedsFolder => '먼저 파일을 저장할 폴더를 선택하세요.';

  @override
  String get settingsAutoDownloadKeywords =>
      '자동 다운로드 수신 동기화 파일 automatic download receive sync files';

  @override
  String get settingsHistoryFilesTitle => '기록 파일';

  @override
  String get settingsHistoryFilesSearchDescription =>
      '기록을 내보내거나, 백업을 만들거나, 백업을 복원합니다.';

  @override
  String get settingsHistoryFilesKeywords =>
      '텍스트 암호화 백업 데이터 text encrypted backup data';

  @override
  String get settingsExportTextTitle => '텍스트 기록 내보내기';

  @override
  String get settingsExportTextDescription => '텍스트 클립을 JSON 파일로 저장합니다.';

  @override
  String get settingsExportAction => '내보내기';

  @override
  String get settingsBackupTitle => '암호화된 백업';

  @override
  String get settingsBackupDescription => '이 기기의 전체 로컬 기록을 저장합니다.';

  @override
  String get settingsCreateBackupAction => '백업';

  @override
  String get settingsRestoreTitle => '백업 복원';

  @override
  String get settingsRestoreDescription => '로컬 기록을 암호화된 백업으로 대체합니다.';

  @override
  String get settingsRestoreAction => '복원';

  @override
  String get settingsRestoreDialogTitle => '로컬 기록을 대체하시겠습니까?';

  @override
  String get settingsRestoreDialogMessage => '백업이 이 기기의 기록을 대체합니다. 설정은 유지됩니다.';

  @override
  String get settingsClearHistoryTitle => '기록 지우기';

  @override
  String get settingsClearHistoryDescription => '고정하지 않은 클립을 모두 삭제합니다.';

  @override
  String get settingsRestoreFailed => '백업을 복원할 수 없습니다.';

  @override
  String get settingsImportHistoryTitle => '기록 가져오기';

  @override
  String get settingsImportHistoryDescription =>
      '다른 클립보드 앱이나 내보낸 파일에서 클립을 추가합니다.';

  @override
  String get settingsImportHistoryAndroidDescription =>
      'CopyPaste 텍스트 내보내기 파일에서 클립을 추가합니다.';

  @override
  String get settingsImportAction => '가져오기';

  @override
  String get historyImportChooseFile => '파일 선택…';

  @override
  String get historyImportNoSources => '다른 클립보드 앱을 찾지 못했습니다';

  @override
  String get historyImportReading => '클립을 읽는 중…';

  @override
  String historyImportClipCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $countString개',
    );
    return '$_temp0';
  }

  @override
  String get historyImportNothing => '가져올 클립이 없습니다';

  @override
  String historyImportProgress(int processed, int total) {
    final intl.NumberFormat processedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String processedString = processedNumberFormat.format(processed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$processedString / $totalString';
  }

  @override
  String get historyImportFailed => '기록을 가져올 수 없습니다';

  @override
  String get historyImportNotFound => '해당 클립보드 기록을 찾을 수 없습니다.';

  @override
  String get historyImportUnsupported => 'CopyPaste에서 이 파일을 가져올 수 없습니다.';

  @override
  String get historyImportPermission =>
      'CopyPaste가 다른 앱의 데이터를 읽도록 허용한 다음 다시 시도하세요.';

  @override
  String get historyImportFileType => '클립보드 기록';

  @override
  String get settingsPortableBackupTitle => '휴대용 백업';

  @override
  String get settingsPortableBackupDescription => '암호 문구로 보호되며 어느 기기에서나 복원됩니다.';

  @override
  String get settingsPortableBackupKeywords =>
      '휴대용 암호문구 이동 전송 새기기 복원 예약 portable passphrase move transfer new device restore schedule';

  @override
  String get settingsPortableRestoreTitle => '휴대용 백업 복원';

  @override
  String get settingsPortableRestoreDescription => '휴대용 백업의 클립을 이 기기에 추가합니다.';

  @override
  String get settingsPortableBackupDialogTitle => '백업 암호 문구 설정';

  @override
  String get settingsPortableBackupDialogMessage => '복원할 때 필요합니다. 복구할 수 없습니다.';

  @override
  String get settingsPortableRestoreDialogTitle => '백업 암호 문구 입력';

  @override
  String get settingsPassphraseField => '암호 문구';

  @override
  String get settingsPassphraseRepeatField => '암호 문구 다시 입력';

  @override
  String get settingsPassphraseMismatch => '암호 문구가 일치하지 않습니다.';

  @override
  String get settingsPortableBackupFailed => '휴대용 백업을 만들 수 없습니다.';

  @override
  String get settingsPortableRestoreFailed => '휴대용 백업을 복원할 수 없습니다.';

  @override
  String get settingsPortableWrongPassphrase => '이 암호 문구로 백업을 열 수 없습니다.';

  @override
  String get settingsPortableDamaged => '백업 파일이 손상되었습니다.';

  @override
  String get settingsPortableNotBackup => 'CopyPaste 휴대용 백업이 아닙니다.';

  @override
  String get settingsPortableNewer => '최신 CopyPaste로 만들어졌습니다. 복원하려면 업데이트하세요.';

  @override
  String settingsPortableRestoreDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString개 항목을 추가했습니다',
      zero: '추가할 새 항목이 없습니다',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupScheduleTitle => '예약 백업';

  @override
  String get settingsBackupScheduleDescription => '선택한 폴더에 휴대용 백업을 저장합니다.';

  @override
  String settingsBackupScheduleLast(String date) {
    return '마지막 백업: $date';
  }

  @override
  String get settingsBackupScheduleNoneYet => '아직 백업이 없습니다';

  @override
  String get settingsBackupScheduleFailed => '마지막 백업에 실패했습니다. 폴더를 확인하세요.';

  @override
  String get settingsBackupIntervalOff => '끔';

  @override
  String get settingsBackupIntervalDaily => '매일';

  @override
  String get settingsBackupIntervalWeekly => '매주';

  @override
  String get settingsBackupFolderTitle => '백업 폴더';

  @override
  String get settingsBackupKeepTitle => '보관할 사본 수';

  @override
  String get settingsBackupKeepDescription => '오래된 예약 사본은 삭제됩니다.';

  @override
  String get settingsBackupScheduleDialogTitle => '예약 백업 켜기';

  @override
  String get settingsBackupScheduleDialogMessage =>
      '사본은 이 암호 문구를 사용합니다. 복원할 때 필요합니다.';

  @override
  String get settingsBackupScheduleAction => '켜기';

  @override
  String get settingsSyncSwitchTitle => '동기화';

  @override
  String get settingsSyncSwitchDescription => '페어링된 기기와 기록을 동기화합니다.';

  @override
  String get settingsSyncSearchDescription => '페어링된 기기 동기화.';

  @override
  String get settingsInstantClipboardTitle => '즉시 클립보드';

  @override
  String get settingsInstantClipboardSearchDescription =>
      '다른 기기의 새 클립을 자동으로 복사합니다.';

  @override
  String get settingsInstantClipboardKeywords =>
      '자동 복사 붙여넣기 동기화 수신 automatic copy paste sync received';

  @override
  String get settingsInstantClipboardDescription =>
      '다른 기기의 새 클립을 이 클립보드에 복사합니다.';

  @override
  String get settingsLanVisibilityTitle => 'LAN 표시';

  @override
  String get settingsLanVisibilityDescription =>
      '근처 기기가 이 기기를 검색할 수 있도록 허용합니다.';

  @override
  String get settingsLanVisibilityKeywords =>
      '로컬 네트워크 검색 local network discovery';

  @override
  String get settingsAwayTitle => '외부에서';

  @override
  String get settingsAwayDescription => '서로 다른 네트워크의 기기를 동기화하는 방법입니다.';

  @override
  String get settingsAwayKeywords =>
      '외부 인터넷 원격 네트워크 릴레이 클라우드 라우터 away internet remote network relay cloud router';

  @override
  String get settingsRelayTitle => '내 릴레이';

  @override
  String get settingsRelayDescription => '직접 운영하는 작은 서버입니다. 주소나 링크를 붙여 넣으세요.';

  @override
  String get settingsRelayKeywords =>
      '릴레이 서버 원격 인터넷 네트워크 relay server remote internet network websocket';

  @override
  String get settingsRelayPlaceholder => 'wss://relay.example.com';

  @override
  String get settingsRelayConnecting => '릴레이에 연결하는 중…';

  @override
  String get settingsRelayConnected => '릴레이에 연결되었습니다.';

  @override
  String get settingsRelayUnauthorized => '릴레이가 액세스 토큰을 거부했습니다.';

  @override
  String get settingsRelayUnreachable => '릴레이에 연결할 수 없습니다.';

  @override
  String get settingsRelayTest => '테스트';

  @override
  String get settingsRelayScan => 'QR 코드 스캔';

  @override
  String get settingsRelayTesting => '릴레이 테스트 중…';

  @override
  String get settingsRelayWorks => '릴레이가 작동합니다.';

  @override
  String get settingsRelayInvalid => 'wss:// 주소나 릴레이 링크를 입력하세요.';

  @override
  String get settingsRelayInsecure => '네트워크 밖의 릴레이에는 wss://를 사용하세요.';

  @override
  String get settingsRelayScanInvalid => '이 QR 코드는 릴레이 링크가 아닙니다.';

  @override
  String get settingsRelayScanUnavailable => '스캐너를 열 수 없습니다. 주소를 붙여 넣으세요.';

  @override
  String get settingsRelayOfferTitle => '다른 기기가 릴레이를 사용 중입니다';

  @override
  String get settingsRelayLinkTitle => '릴레이를 찾았습니다';

  @override
  String settingsRelayProposalMessage(String host) {
    return '이 기기의 동기화에 $host을(를) 사용할까요?';
  }

  @override
  String get settingsRelayProposalUse => '릴레이 사용';

  @override
  String get settingsCloudModuleTitle => '클라우드 모듈';

  @override
  String get settingsCloudModuleDescription =>
      '기기가 오프라인이어도 내 Supabase로 동기화합니다.';

  @override
  String get settingsCloudModuleKeywords =>
      '클라우드 supabase 모듈 인터넷 오프라인 cloud supabase module internet offline';

  @override
  String get settingsCloudModuleOpen => '모듈 열기';

  @override
  String get settingsPortMappingTitle => '라우터 포트 매핑';

  @override
  String get settingsPortMappingDescription =>
      '직접 동기화를 위해 라우터(UPnP)에 잠시 포트를 열도록 요청합니다.';

  @override
  String get settingsPortMappingKeywords =>
      '라우터 포트 매핑 직접 router port mapping upnp nat forwarding direct';

  @override
  String get settingsExcludedAppsTitle => '제외된 앱';

  @override
  String get settingsExcludedAppsSearchDescription => '제외된 앱에서는 자동 수집을 건너뜁니다.';

  @override
  String get settingsExcludedAppsKeywords =>
      '개인정보 앱 식별자 privacy app identifiers';

  @override
  String get settingsExcludedAppsDesktopDescription => '이 앱에서는 자동으로 수집하지 않습니다.';

  @override
  String get settingsExcludedAppsAndroidDescription =>
      '접근성 수집은 이 앱만 건너뛰고, 다른 방법은 일시 중지됩니다.';

  @override
  String get settingsExcludedAppsUnsupportedDescription =>
      'macOS, Windows, Android 및 Linux에서 사용할 수 있습니다.';

  @override
  String get settingsExcludedAppsAdd => '추가';

  @override
  String get settingsExcludedAppsEmpty => '제외된 앱이 없습니다.';

  @override
  String settingsExcludedAppsRemove(String app) {
    return '$app 제거';
  }

  @override
  String get applicationPickerSearch => '앱 검색';

  @override
  String get applicationPickerEmpty => '앱을 찾을 수 없습니다';

  @override
  String get settingsSkipSecretTitle => '비밀 클립보드 건너뛰기';

  @override
  String get settingsSkipSecretDescription => '앱이 비밀로 표시한 클립은 저장하지 않습니다.';

  @override
  String get settingsSkipSecretKeywords =>
      '기밀 비밀번호 민감 숨김 스포일러 secret password sensitive concealed spoiler';

  @override
  String get settingsSecretUnlockTitle => '비밀 클립 보기 전 확인';

  @override
  String get settingsSecretUnlockDescription => '비밀 클립에서 지문이나 암호를 요청하는 시점입니다.';

  @override
  String get settingsSecretUnlockKeywords =>
      '비밀 암호 지문 생체 인식 잠금 해제 확인 잠금 secret password fingerprint touch id biometrics unlock verify lock';

  @override
  String get settingsSecretUnlockAlways => '매번';

  @override
  String get settingsSecretUnlockSession => '세션당 한 번';

  @override
  String settingsSecretUnlockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count분 동안',
    );
    return '$_temp0';
  }

  @override
  String get settingsSecretUnlockOneHour => '1시간 동안';

  @override
  String get settingsSecretUnlockNever => '안 함';

  @override
  String get settingsAppLockTitle => '앱 잠금';

  @override
  String get settingsAppLockDescription =>
      'CopyPaste를 열 때 지문이나 암호를 요청하는 시점입니다.';

  @override
  String get settingsAppLockKeywords =>
      '앱 잠금 암호 지문 생체 인증 열기 보호 app lock password fingerprint touch id windows hello biometrics open protect';

  @override
  String get settingsAppLockOff => '끔';

  @override
  String get settingsAppLockImmediately => '매번';

  @override
  String settingsAppLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count분 후',
    );
    return '$_temp0';
  }

  @override
  String get settingsAppLockAfterOneHour => '1시간 후';

  @override
  String get settingsSkipTransientTitle => '임시 클립보드 건너뛰기';

  @override
  String get settingsSkipTransientDescription => '앱이 임시로 표시한 클립은 저장하지 않습니다.';

  @override
  String get settingsSkipTransientKeywords =>
      '일시적 임시 개인정보 transient temporary privacy';

  @override
  String get settingsBlockScreenshotsTitle => '스크린샷 차단';

  @override
  String get settingsBlockScreenshotsDescription =>
      'CopyPaste의 스크린샷 및 화면 녹화를 차단합니다.';

  @override
  String get settingsBlockScreenshotsUnsupported =>
      '이 플랫폼에서는 스크린샷 차단을 사용할 수 없습니다.';

  @override
  String get settingsBlockScreenshotsKeywords =>
      '개인정보 화면 캡처 보호 페어링 QR 보안 코드 privacy screen capture protection pairing qr security code';

  @override
  String get settingsNotifyOnCopyTitle => '복사 시 알림';

  @override
  String get settingsNotifyOnCopyDescription => '백그라운드에서 수집한 후 알림을 표시합니다.';

  @override
  String get settingsNotificationPreviewTitle => '클립보드 내용 표시';

  @override
  String get settingsNotificationPreviewDescription => '복사 알림에 클립 미리보기를 포함합니다.';

  @override
  String get settingsNotificationPreviewKeywords =>
      '알림 미리보기 텍스트 이미지 개인정보 notification preview text image privacy';

  @override
  String get settingsSoundOnCopyTitle => '복사 시 사운드';

  @override
  String get settingsSoundOnCopyDescription => '수집에 성공하면 플랫폼 피드백을 재생합니다.';

  @override
  String get settingsVersionTitle => '버전';

  @override
  String get settingsVersionUnavailable => '알 수 없음';

  @override
  String get settingsUpdatesTitle => '앱 업데이트';

  @override
  String get settingsUpdatesSearchDescription => 'CopyPaste 업데이트를 확인하고 설치합니다.';

  @override
  String get settingsUpdatesKeywords => '버전 깃허브 릴리스 version github release';

  @override
  String get settingsUpdateChecking => '업데이트를 확인하는 중입니다.';

  @override
  String get settingsUpdateUpToDate => 'CopyPaste가 최신 상태입니다.';

  @override
  String settingsUpdateVersionUpToDate(String version) {
    return '$version 버전이 최신 상태입니다.';
  }

  @override
  String settingsUpdateVersion(String version) {
    return '$version 버전';
  }

  @override
  String settingsUpdateAvailable(String available, String current) {
    return '$available 버전을 사용할 수 있습니다. 이 기기의 버전은 $current입니다.';
  }

  @override
  String settingsUpdateDownloading(String version, int percent) {
    return '$version 버전 다운로드 중 · $percent%.';
  }

  @override
  String get settingsUpdatePreparingModules => '설치된 모듈 업데이트를 준비하는 중입니다.';

  @override
  String settingsUpdateInstalling(String version) {
    return '$version 버전을 설치하는 중입니다.';
  }

  @override
  String get settingsUpdateNeedsAttention => '앱 업데이트에 확인이 필요합니다.';

  @override
  String get settingsUpdateNowAction => '지금 업데이트';

  @override
  String get settingsUpdateOpenReleaseAction => '릴리스 열기';

  @override
  String get settingsUpdateCheckingAction => '확인 중';

  @override
  String get settingsUpdateDownloadingAction => '다운로드 중';

  @override
  String get settingsUpdateInstallingAction => '설치 중';

  @override
  String get settingsUpdateRestartAction => 'CopyPaste 다시 시작';

  @override
  String get settingsUpdateCheckAgainAction => '다시 확인';

  @override
  String get settingsUpdateCheckAction => '지금 확인';

  @override
  String get settingsUpdateNoneTitle => '사용 가능한 업데이트 없음';

  @override
  String get settingsUpdateAvailableTitle => '업데이트 사용 가능';

  @override
  String get settingsUpdateUnavailableTitle => '업데이트를 사용할 수 없음';

  @override
  String get settingsUpdateUnavailableMessage => '이 설치본은 자동으로 업데이트할 수 없습니다.';

  @override
  String get settingsUpdateCheckFailedTitle => '업데이트 확인 실패';

  @override
  String get settingsQuickPasteSetupTitle => 'Quick Paste 설정';

  @override
  String get settingsQuickPasteSetupMessage =>
      '서명된 GNOME 또는 KDE 컴패니언을 켜고, 이전 앱으로 돌아갈 수 있도록 키보드 제어를 허용하십시오.';

  @override
  String get settingsQuickPasteDesktopIntegration => '데스크톱 통합';

  @override
  String get settingsQuickPasteAllowKeyboard => '키보드 제어 허용';

  @override
  String get settingsQuickPasteCheckAgain => '다시 확인';

  @override
  String get settingsQuickPasteUnavailableTitle => 'Quick Paste를 사용할 수 없음';

  @override
  String get settingsQuickPasteUnavailableMessage =>
      '이 기기는 Quick Paste 창을 제공하지 않습니다.';

  @override
  String get settingsQuickPasteShortcutTitle => 'Quick Paste 열기';

  @override
  String get settingsQuickPasteShortcutSearchDescription =>
      '전역 Quick Paste 단축키를 구성합니다.';

  @override
  String get settingsQuickPasteShortcutKeywords => '키보드 단축키 핫키 keyboard hotkey';

  @override
  String get settingsQuickPasteShortcutDescription =>
      'CopyPaste가 백그라운드에서 실행 중일 때 작동합니다.';

  @override
  String settingsQuickPasteRegisteredShortcut(String shortcut) {
    return '등록된 단축키: $shortcut';
  }

  @override
  String get settingsAutoPasteTitle => '자동으로 붙여넣기';

  @override
  String get settingsAutoPasteSearchDescription => '선택한 클립을 이전 앱에 붙여넣습니다.';

  @override
  String get settingsAutoPasteKeywords => '손쉬운 사용 자동 accessibility automatic';

  @override
  String get settingsAutoPasteDescription => '클립을 선택하면 이전 앱으로 돌아가서 붙여넣습니다.';

  @override
  String get settingsMaskPasswordFieldsTitle => '암호 필드에서 미리 보기 숨기기';

  @override
  String get settingsMaskPasswordFieldsDescription =>
      '암호 필드에 포커스가 있는 동안 클립이 가려집니다.';

  @override
  String get settingsQuickPasteQueueTabTitle => '대기열 탭';

  @override
  String get settingsQuickPasteQueueTabDescription =>
      'Quick Paste에 Paste Queue를 표시합니다.';

  @override
  String get settingsQuickPastePlacementTitle => '여는 위치';

  @override
  String get settingsQuickPastePlacementDescription =>
      'Quick Paste가 나타나는 위치입니다.';

  @override
  String get settingsQuickPastePlacementCaret => '텍스트 커서';

  @override
  String get settingsQuickPastePlacementPointer => '마우스 포인터';

  @override
  String get settingsQuickPastePlacementCenter => '화면 가운데';

  @override
  String get settingsAccessibilityRequiredTitle => '손쉬운 사용 권한 필요';

  @override
  String get settingsAccessibilityRequiredMessage =>
      '권한이 허용될 때까지는 클립을 선택하면 붙여넣지 않고 복사만 합니다.';

  @override
  String get settingsQuickPasteAttentionTitle => 'Quick Paste 확인 필요';

  @override
  String get settingsShortcutRecording => '단축키 입력…';

  @override
  String get settingsShortcutNotSet => '설정 안 됨';

  @override
  String get settingsShortcutReset => '단축키 재설정';

  @override
  String settingsRetentionDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일',
    );
    return '$_temp0';
  }

  @override
  String get devicesUnavailableTitle => '기기 목록을 사용할 수 없음';

  @override
  String get devicesNearbyTitle => '근처 기기';

  @override
  String get devicesScan => '검색';

  @override
  String get devicesScanInvalidTitle => '잘못된 QR 코드';

  @override
  String get devicesScanning => '검색 중…';

  @override
  String get devicesNoneNearby => '근처에 기기 없음';

  @override
  String get devicesThisDevice => '이 기기';

  @override
  String get devicesTrusted => '신뢰함';

  @override
  String get devicesConnect => '페어링';

  @override
  String devicesCardPing(String ping) {
    return '핑: $ping';
  }

  @override
  String devicesCardPingStacked(String ping) {
    return '핑:\n$ping';
  }

  @override
  String get devicesRenameDialogTitle => '이 기기 이름 변경';

  @override
  String get devicesNamePlaceholder => '기기 이름';

  @override
  String get devicesRenameFailed => '기기 이름을 저장할 수 없습니다.';

  @override
  String get devicesActionFailedMessage => '기기 작업을 완료할 수 없습니다.';

  @override
  String get devicesCloseDetails => '기기 세부 정보 닫기';

  @override
  String get devicesDetailType => '기기 유형';

  @override
  String get devicesDetailOperatingSystem => '운영 체제';

  @override
  String get devicesDetailModel => '모델';

  @override
  String get devicesDetailAppVersion => 'CopyPaste 버전';

  @override
  String get devicesDetailProtocolVersion => '프로토콜 버전';

  @override
  String get devicesDetailStatus => '상태';

  @override
  String get devicesDetailPing => '핑';

  @override
  String get devicesDetailMeasured => '측정 시각';

  @override
  String get devicesDetailLastSeen => '마지막 확인';

  @override
  String get devicesDetailLanEndpoint => 'LAN 엔드포인트';

  @override
  String get devicesDetailDeviceId => '기기 ID';

  @override
  String get devicesDetailPairingId => '페어링 ID';

  @override
  String get devicesDetailProfileProvenance => '프로필 출처';

  @override
  String get devicesDetailProfileTrust => '프로필 신뢰도';

  @override
  String get devicesDetailProfileUpdated => '프로필 업데이트 시각';

  @override
  String get devicesDetailAdvanced => '고급';

  @override
  String get devicesValueUnavailable => '사용할 수 없음';

  @override
  String get devicesRenameDevice => '기기 이름 변경';

  @override
  String get devicesSyncNow => '지금 동기화';

  @override
  String get devicesSyncTitle => '동기화';

  @override
  String get devicesSyncDescription => '꺼도 이미 저장된 클립은 유지됩니다.';

  @override
  String get devicesSyncThisDevice => '이 기기 동기화';

  @override
  String get devicesSyncPeer => '이 기기와 동기화';

  @override
  String get devicesSyncPause => '자동 동기화 일시 중지';

  @override
  String get devicesSyncText => '텍스트';

  @override
  String get devicesSyncImages => '이미지';

  @override
  String get devicesSyncFiles => '파일';

  @override
  String get devicesSyncAfterFirstSync => '이 기기와 처음 동기화한 후에 설정이 표시됩니다.';

  @override
  String get devicesLocal => '로컬';

  @override
  String get devicesTrustAuthenticated => '인증됨';

  @override
  String get devicesTrustUnverified => '확인되지 않음';

  @override
  String get devicesProvenanceSelfReported => '자체 보고';

  @override
  String get devicesProvenanceObserved => '관찰됨';

  @override
  String get devicesProvenanceMeasured => '측정됨';

  @override
  String get devicesConnectionOnline => '온라인';

  @override
  String get devicesConnectionOffline => '오프라인';

  @override
  String get devicesConnectionVisible => '감지됨';

  @override
  String get devicesConnectionNotSeen => '감지되지 않음';

  @override
  String get devicesConnectionUnknown => '알 수 없음';

  @override
  String get devicesPingUnavailable => '— ms';

  @override
  String get devicesPingUnderOneMillisecond => '<1 ms';

  @override
  String devicesPingMilliseconds(int milliseconds) {
    return '$milliseconds ms';
  }

  @override
  String get devicesClassDesktop => '데스크톱';

  @override
  String get devicesClassLaptop => '노트북';

  @override
  String get devicesClassPhone => '휴대폰';

  @override
  String get devicesClassTablet => '태블릿';

  @override
  String get devicesClassUnknown => '기기';

  @override
  String get devicesUnknownOs => '알 수 없는 OS';

  @override
  String get devicesAddDevice => '기기 추가';

  @override
  String get devicesScanQr => 'QR 스캔';

  @override
  String get devicesEnterCode => '코드 입력';

  @override
  String get devicesScannerUnavailableTitle => '스캐너를 사용할 수 없음';

  @override
  String get devicesActionFailedTitle => '작업 실패';

  @override
  String get devicesRefreshFailedTitle => '기기 새로 고침 실패';

  @override
  String get devicesNearbyPairingUnavailable => '근처 기기 페어링을 사용할 수 없습니다.';

  @override
  String get devicesNearbyPairingUnavailableUseAddDevice =>
      '근처 기기 페어링을 사용할 수 없습니다. ‘기기 추가’를 사용하여 페어링 코드를 표시하십시오.';

  @override
  String get pairingTitle => '페어링';

  @override
  String get pairingPairDevice => '기기 페어링';

  @override
  String get pairingScanQrCode => 'QR 코드 스캔';

  @override
  String get pairingEnterPairingCode => '페어링 코드 입력';

  @override
  String get pairingConnectNearbyDevice => '근처 기기 페어링';

  @override
  String get pairingSendingRequest => '페어링 요청을 보내는 중…';

  @override
  String get pairingNearbyOpenAddDevice => '다른 기기에서 ‘기기 추가’를 연 뒤 다시 시도하세요.';

  @override
  String get pairingCreatingInvitation => '페어링 초대를 만드는 중입니다.';

  @override
  String get pairingCode => '페어링 코드';

  @override
  String get pairingCodeHint => '다른 기기에 표시됩니다.';

  @override
  String get pairingDeviceAddress => '기기 주소';

  @override
  String get pairingDeviceAddressHint => '다른 기기에 표시된 host:port 주소를 사용하십시오.';

  @override
  String get pairingCheckDetailsTitle => '페어링 정보 확인';

  @override
  String get pairingActionFailed => '페어링 작업 실패';

  @override
  String get pairingConnectingDevice => '기기 페어링 중…';

  @override
  String get pairingCameraPreviewPlaceholder => '카메라 미리보기가 여기에 표시됩니다.';

  @override
  String get pairingCodeIncomplete => '8자리 페어링 코드를 모두 입력하십시오.';

  @override
  String get pairingAddressMissing =>
      '기기의 host:port 주소를 입력하거나 설정에서 릴레이 서버를 구성하십시오.';

  @override
  String get pairingWaitingForOtherDevice => '다른 기기를 기다리는 중';

  @override
  String get pairingReplacesExisting => '이미 페어링되어 있습니다. 수락하면 이전 페어링을 대체합니다.';

  @override
  String get pairingInviteInstructions => '다른 기기에서 ‘코드 입력’ 또는 ‘QR 스캔’을 선택하십시오.';

  @override
  String get pairingAddress => '주소';

  @override
  String get pairingVerificationCode => '확인 코드';

  @override
  String get pairingVerificationCodeHint => '두 기기의 코드가 일치하는 경우에만 확인하십시오.';

  @override
  String get pairingReject => '거부';

  @override
  String get pairingConfirm => '확인';

  @override
  String get pairingJoinDevice => '기기 페어링';

  @override
  String get pairingStartScanner => '스캐너 시작';

  @override
  String get pairingStateHandshaking => '기기 확인 중';

  @override
  String get pairingStateAwaitingConfirmation => '두 기기에서 확인';

  @override
  String get pairingStateConfirmed => '기기 페어링됨';

  @override
  String get pairingStateRejected => '페어링 거부됨';

  @override
  String get pairingStateCancelled => '페어링 취소됨';

  @override
  String get pairingStateTimedOut => '페어링 시간 초과';

  @override
  String get pairingStateFailed => '페어링 실패';

  @override
  String get pairingHandshakingDescription => '기기 간에 보안 채널을 설정하는 중입니다.';

  @override
  String get pairingConfirmedDescription => '내 스페이스의 다른 기기도 자동으로 연결됩니다.';

  @override
  String get pairingNoDeviceAdded => '추가된 기기가 없습니다.';

  @override
  String get pairingTimedOutDescription => '계속하려면 새 페어링을 시작하십시오.';

  @override
  String get pairingIdleDescription => '기기를 추가하려면 페어링을 시작하십시오.';

  @override
  String get pairingClose => '페어링 닫기';

  @override
  String get pairingProtectedWaitingDescription =>
      '이 보호된 창에서 QR 코드를 표시하거나, 스캔하거나, 페어링 코드를 입력하십시오.';

  @override
  String pairingExpiresInSeconds(int seconds) {
    return '$seconds초 후 만료';
  }

  @override
  String get pairingInvalidQr => 'CopyPaste 페어링 QR 코드를 스캔하십시오.';

  @override
  String get pairingGoogleScannerUnavailable =>
      'Google 스캐너를 사용할 수 없습니다. 대신 페어링 코드를 입력하십시오.';

  @override
  String get pairingScannerCouldNotOpen => '스캐너를 열 수 없습니다. 대신 페어링 코드를 입력하십시오.';

  @override
  String get pairingSecurePresentationUnavailable => '보안 페어링 화면을 사용할 수 없습니다.';

  @override
  String get pairingLocalNetworkDenied => '이 Wi-Fi로 페어링하려면 \'근처 기기\'를 허용하세요.';

  @override
  String get pairingVerificationCodeRequired => '먼저 확인 코드를 표시하고 비교하십시오.';

  @override
  String get syncStatusUnavailable => '동기화 상태를 알 수 없음';

  @override
  String get syncStatusOff => '동기화 꺼짐';

  @override
  String get syncStatusWaitingForSync => '다음 동기화 대기 중';

  @override
  String get syncStatusSyncing => '동기화 중';

  @override
  String get syncStatusUpToDate => '최신 상태';

  @override
  String get syncStatusInterrupted => '동기화 중단됨';

  @override
  String get syncStatusPartiallySynchronized => '일부 동기화됨';

  @override
  String get syncStatusRetrying => '다시 시도 중';

  @override
  String get syncStatusWaitingToSync => '동기화 대기 중';

  @override
  String get syncStatusWaitingForDevice => '기기 대기 중';

  @override
  String get syncStatusNoPairedDevices => '페어링된 기기 없음';

  @override
  String get syncStatusDevicesOffline => '기기 오프라인';

  @override
  String syncStatusWithActivityLogUnavailable(String status) {
    return '$status · 활동 로그를 사용할 수 없음';
  }

  @override
  String syncStatusOffWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '동기화 꺼짐 · 문제 $count개',
    );
    return '$_temp0';
  }

  @override
  String syncStatusWithOfflineDevices(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$status · $count대 오프라인',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '기기 $count대 확인 필요',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesOfflineWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '기기 오프라인 · 문제 $count개',
    );
    return '$_temp0';
  }

  @override
  String get syncConnectionChecking => '연결 확인 중';

  @override
  String get syncConnectionUnknown => '연결 상태 알 수 없음';

  @override
  String get syncLogDeviceOffline => '기기가 오프라인 상태가 되었습니다.';

  @override
  String get syncLogConnectionRestored => '연결이 복원되었습니다.';

  @override
  String get syncLogProblemDetected => '동기화 문제가 감지되었습니다.';

  @override
  String get syncLogProblemResolved => '동기화 문제가 해결되었습니다.';

  @override
  String get syncLogFailed => '동기화에 실패했습니다.';

  @override
  String get syncLogRecovered => '동기화가 복원되었습니다.';

  @override
  String syncLogClipsTransferred(int sent, int received) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent개',
    );
    String _temp1 = intl.Intl.pluralLogic(
      received,
      locale: localeName,
      other: '$received개',
    );
    return '클립 $_temp0 보냄 · 클립 $_temp1 받음';
  }

  @override
  String get syncIssueVersionMismatchTitle => '호환되지 않는 버전';

  @override
  String get syncIssueVersionMismatchMessage => '두 기기 모두에서 CopyPaste를 업데이트하세요.';

  @override
  String get syncIssueConnectionLostTitle => '연결 중단됨';

  @override
  String get syncIssueConnectionLostMessage => '동기화가 끝나기 전에 연결이 끊어졌습니다.';

  @override
  String get syncIssueSecureChannelInterruptedTitle => '보안 연결 중단됨';

  @override
  String get syncIssueSecureChannelInterruptedMessage => '암호화된 연결을 확인할 수 없습니다.';

  @override
  String get syncIssueTimedOutTitle => '기기가 응답하지 않음';

  @override
  String get syncIssueTimedOutMessage => '기기가 제시간에 응답하지 않았습니다.';

  @override
  String get syncIssueHistoryBusyTitle => '기록 사용 중';

  @override
  String get syncIssueHistoryBusyMessage => '기록이 사용 중입니다. 동기화가 자동으로 다시 시도됩니다.';

  @override
  String get syncIssueResourcesUnavailableTitle => '리소스를 사용할 수 없음';

  @override
  String get syncIssueResourcesUnavailableMessage =>
      '이 기기에서 동기화에 필요한 리소스를 할당할 수 없습니다.';

  @override
  String get syncIssueHistoryUnavailableTitle => '기록을 사용할 수 없음';

  @override
  String get syncIssueHistoryUnavailableMessage => '이 기기에서 기록을 읽거나 저장할 수 없습니다.';

  @override
  String get syncIssueStorageFullTitle => '저장 공간 부족';

  @override
  String get syncIssueStorageFullMessage => '동기화를 계속하려면 이 기기의 저장 공간을 확보하세요.';

  @override
  String get syncIssueStoragePermissionDeniedTitle => '저장 공간 접근 거부됨';

  @override
  String get syncIssueStoragePermissionDeniedMessage =>
      '이 기기에서 CopyPaste의 저장 공간 접근을 다시 허용하세요.';

  @override
  String get syncIssueHistoryLockedTitle => '기록 잠김';

  @override
  String get syncIssueHistoryLockedMessage =>
      '동기화를 계속하려면 이 기기의 보안 저장소 잠금을 해제하세요.';

  @override
  String get syncIssueHistoryCorruptTitle => '기록 무결성 문제';

  @override
  String get syncIssueHistoryCorruptMessage => '이 기기에서 기록이 무결성 검사를 통과하지 못했습니다.';

  @override
  String get syncIssueHistoryIncompatibleTitle => '지원되지 않는 기록 버전';

  @override
  String get syncIssueHistoryIncompatibleMessage =>
      '이 기록에는 호환되는 CopyPaste 버전이 필요합니다.';

  @override
  String get syncIssueLocalPayloadInvalidTitle => '기록 데이터를 열 수 없음';

  @override
  String get syncIssueLocalPayloadInvalidMessage =>
      '저장된 클립보드 데이터를 확인하거나 열 수 없습니다.';

  @override
  String get syncIssueEncryptionUnavailableTitle => '암호화를 사용할 수 없음';

  @override
  String get syncIssueEncryptionUnavailableMessage =>
      '보안 저장소에서 클립보드 데이터를 암호화할 수 없습니다.';

  @override
  String get syncIssueMembershipUnavailableTitle => '기기 그룹을 사용할 수 없음';

  @override
  String get syncIssueMembershipUnavailableMessage =>
      '페어링된 기기 그룹을 읽거나 저장할 수 없습니다.';

  @override
  String get syncIssueMembershipRejectedTitle => '기기 그룹 거부됨';

  @override
  String get syncIssueMembershipRejectedMessage => '기기 그룹 업데이트를 확인할 수 없습니다.';

  @override
  String get syncIssueInvalidPeerDataTitle => '잘못된 데이터 수신';

  @override
  String get syncIssueInvalidPeerDataMessage => '이 기기에서 받은 데이터를 확인할 수 없습니다.';

  @override
  String get syncIssueProtocolLimitTitle => '동기화 한도 초과';

  @override
  String get syncIssueProtocolLimitMessage => '이 기기의 데이터가 동기화 한도를 초과합니다.';

  @override
  String get syncIssueLocalProtocolErrorTitle => '동기화 데이터를 준비할 수 없음';

  @override
  String get syncIssueLocalProtocolErrorMessage =>
      '이 기기에서 동기화할 클립을 준비할 수 없습니다.';

  @override
  String get syncIssueItemsTooLargeTitle => '클립이 크기 한도를 초과함';

  @override
  String get syncIssueItemsTooLargeMessage => '이 클립은 동기화 크기 한도를 초과합니다.';

  @override
  String get syncIssueItemsUnavailableTitle => '일부 클립을 사용할 수 없음';

  @override
  String get syncIssueItemsUnavailableMessage => '요청한 일부 클립이 전송되지 않았습니다.';

  @override
  String get syncIssueItemsRejectedTitle => '일부 클립 검증 실패';

  @override
  String get syncIssueItemsRejectedMessage => '일부 클립을 확인할 수 없습니다.';

  @override
  String get syncIssueClockSkewTitle => '기기 시간 확인 필요';

  @override
  String get syncIssueClockSkewMessage =>
      '일부 클립의 시간이 미래로 되어 있습니다. 두 기기의 시계를 확인하세요.';

  @override
  String get syncIssueMorePendingTitle => '대기 중인 클립 있음';

  @override
  String get syncIssueMorePendingMessage => '다음 묶음을 기다리는 중입니다.';

  @override
  String get syncIssueUnknownFailureTitle => '동기화 중단됨';

  @override
  String get syncIssueUnknownFailureMessage =>
      '동기화가 완료되지 않았습니다. 원인이 보고되지 않았습니다.';

  @override
  String syncHeaderSemanticsLabel(String status) {
    return '동기화: $status';
  }

  @override
  String get syncDetailsTitle => '동기화';

  @override
  String get syncDetailsClose => '동기화 세부 정보 닫기';

  @override
  String get syncNoPairedDevicesMessage => '클립보드 기록을 동기화하려면 기기를 페어링하십시오.';

  @override
  String get syncActivityLogUnavailableTitle => '활동 로그를 사용할 수 없음';

  @override
  String get syncActivityLogUnavailableMessage => '동기화 활동을 읽거나 저장할 수 없습니다.';

  @override
  String get syncDetailsDevicesHeading => '기기';

  @override
  String get syncDetailsActivityHeading => '활동';

  @override
  String get syncDetailsNoRecentProblems => '최근 동기화 문제 없음';

  @override
  String get syncDetailsUnknownPeer => '페어링된 기기';

  @override
  String get syncPeerConnection => '연결';

  @override
  String get syncPeerLastCheckStarted => '마지막 확인 시작';

  @override
  String get syncPeerItemsOverSizeLimit => '크기 한도 초과 클립';

  @override
  String syncPeerLastSeen(String time) {
    return '마지막 확인 $time';
  }

  @override
  String syncPeerLastSynced(String time) {
    return '마지막 동기화 $time';
  }

  @override
  String get syncPeerLastSuccessfulSync => '마지막 동기화 성공';

  @override
  String get syncPeerConnectionDetails => '연결 세부 정보';

  @override
  String syncPeerConnectionDetailsFor(String device) {
    return '$device 연결 세부 정보';
  }

  @override
  String get historyKindText => '텍스트';

  @override
  String get historyKindLink => '링크';

  @override
  String get historyKindEmail => '이메일';

  @override
  String get historyKindColor => '색상';

  @override
  String get historyKindPhone => '전화번호';

  @override
  String get historyKindCode => '코드';

  @override
  String get historyKindPath => '경로';

  @override
  String get historyKindCredentials => '자격 증명';

  @override
  String get historyKindImage => '이미지';

  @override
  String get historyKindFile => '파일';

  @override
  String get historyKindOther => '기타';

  @override
  String get historySortNewest => '최신순';

  @override
  String get historySortOldest => '오래된순';

  @override
  String get historySortRelevance => '관련도순';

  @override
  String get historyErrorUpdatesUnavailable => '기록 업데이트를 일시적으로 사용할 수 없습니다.';

  @override
  String get historyErrorBulkDelete => '선택한 클립 중 일부를 삭제할 수 없습니다. 다시 시도하십시오.';

  @override
  String get historyErrorBulkPin =>
      '선택한 클립 중 일부의 고정 상태를 업데이트할 수 없습니다. 다시 시도하십시오.';

  @override
  String get historyErrorRefresh => '기록을 새로 고칠 수 없습니다. 다시 시도하십시오.';

  @override
  String get historyErrorLoadMore => '추가 기록을 불러올 수 없습니다.';

  @override
  String get historyErrorLoadEarlier => '이전 기록을 불러올 수 없습니다.';

  @override
  String get historyErrorOpenClip => '이 클립을 열 수 없습니다.';

  @override
  String get historyErrorCopyPlainText => '일반 텍스트를 복사할 수 없습니다.';

  @override
  String get historyErrorCopyClip => '이 클립을 복사할 수 없습니다.';

  @override
  String get historyErrorCopyText => '이 텍스트를 복사할 수 없습니다.';

  @override
  String get historyErrorPrepareFile =>
      '이 파일을 다운로드할 수 없습니다. 원본 기기를 확인하고 다시 시도하십시오.';

  @override
  String get historyErrorDownloadFile => '이 파일을 다운로드할 수 없습니다.';

  @override
  String get historyErrorSelectFiles => '파일을 선택할 수 없습니다. 다시 시도하십시오.';

  @override
  String get historyErrorReadSelectedFile =>
      '선택한 파일을 읽을 수 없습니다. 접근 권한과 사용 가능한 저장 공간을 확인하십시오.';

  @override
  String historyErrorImportFiles(
    int total,
    int failed,
    String name,
    String reason,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '파일 $total개 중 $failed개를 가져올 수 없습니다. 첫 번째 파일: $name. $reason',
    );
    return '$_temp0';
  }

  @override
  String get historyErrorSecrecyUpdate => '비밀 표시를 업데이트할 수 없습니다.';

  @override
  String get historyErrorPinUpdate => '고정 상태를 업데이트할 수 없습니다.';

  @override
  String get historyErrorPinnedOrderSave => '고정된 클립 순서를 저장할 수 없습니다. 다시 시도하십시오.';

  @override
  String get historyErrorPinnedOrderRefresh => '순서는 저장되었지만 기록을 새로 고칠 수 없습니다.';

  @override
  String get historyErrorDeleteClip => '이 클립을 삭제할 수 없습니다.';

  @override
  String get historyErrorDeleteAll => '기록을 삭제할 수 없습니다.';

  @override
  String get historyErrorBulkDeleteFallback => '선택한 클립을 삭제할 수 없습니다.';

  @override
  String get historyOcrErrorUnavailable =>
      'OCR을 사용할 수 없습니다. 설정에서 모듈을 확인하고 다시 시도하십시오.';

  @override
  String get historyOcrErrorStart => 'OCR을 시작할 수 없습니다.';

  @override
  String get historyOcrErrorRecognize => '이미지 텍스트를 인식할 수 없습니다.';

  @override
  String get historyOcrRecognizing => '이미지 텍스트를 인식하는 중입니다.';

  @override
  String get historyOcrFailedTitle => 'OCR 실패';

  @override
  String get historyOcrNoText => '텍스트를 찾을 수 없음';

  @override
  String get historyOcrTitle => '이미지 텍스트';

  @override
  String get historyOcrCopyError => '텍스트를 복사할 수 없습니다. 다시 시도하십시오.';

  @override
  String get historyTagsErrorLoad => '태그를 불러올 수 없습니다. 다시 시도하십시오.';

  @override
  String get historyTagsErrorSave =>
      '태그 변경 사항을 저장할 수 없습니다. 64자 이하의 고유한 이름을 사용하고(태그는 최대 500개) 고정된 클립을 선택하십시오.';

  @override
  String get historyTags => '태그';

  @override
  String get historyTagsUpdateErrorTitle => '태그를 업데이트할 수 없음';

  @override
  String get historyTagsEmpty => '아직 태그 없음';

  @override
  String get historyTagRename => '이름 변경';

  @override
  String get historyTagActions => '태그 작업';

  @override
  String get historyTagNamePlaceholder => '태그 이름';

  @override
  String get historyCreateTag => '태그 만들기';

  @override
  String get historySaveTag => '태그 저장';

  @override
  String get historyTagsFilterAll => '모든 태그';

  @override
  String historyTagsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '태그 $count개',
    );
    return '$_temp0';
  }

  @override
  String historyTagsFilterTooltip(String selection) {
    return '태그로 필터링: $selection';
  }

  @override
  String get historyManageTags => '태그 관리';

  @override
  String get historyTagsFilterSemantics => '태그로 고정된 클립 필터링';

  @override
  String get historyDownloadErrorCancelled => '파일 다운로드가 취소되었습니다.';

  @override
  String get historyDownloadErrorServiceUnavailable =>
      '다운로드 서비스를 사용할 수 없습니다. CopyPaste를 다시 열고 다시 시도하십시오.';

  @override
  String get historyDownloadErrorServiceTimeout =>
      '다운로드 서비스가 연결되지 않았습니다. 다시 시도하십시오.';

  @override
  String get historyFileErrorAccess => '선택한 파일에 접근할 수 없습니다.';

  @override
  String get historySpoilerRevealSemantics => '비밀 내용. 표시';

  @override
  String get historyActionFailedTitle => '작업 실패';

  @override
  String get historyUnavailableTitle => '기록을 사용할 수 없음';

  @override
  String get historyEmptyTitle => '아직 클립이 없습니다';

  @override
  String get historyEmptyMessage => '복사한 내용이 여기에 표시됩니다.';

  @override
  String historyEmptyQuickPaste(String shortcut) {
    return '무언가를 복사한 다음 $shortcut을(를) 눌러 붙여넣으세요.';
  }

  @override
  String get historyEmptyAndroid => '무언가를 복사하거나 CopyPaste로 공유하세요.';

  @override
  String historySearchNoMatchesTitle(String query) {
    return '“$query”와(과) 일치하는 클립 없음';
  }

  @override
  String get historyFiltersNoMatchesTitle => '이 필터와 일치하는 클립 없음';

  @override
  String get historyClearSearch => '검색 지우기';

  @override
  String get historyAttentionTitle => '기록 확인 필요';

  @override
  String get historyLoadMore => '더 불러오기';

  @override
  String get historySectionPinned => '고정됨';

  @override
  String get historySectionSimilar => '유사한 결과';

  @override
  String get historySearchSimilarBadge => '유사';

  @override
  String get historySearchSimilarHint => '의미나 철자가 비슷한 항목이며 텍스트가 정확히 일치하지는 않습니다';

  @override
  String historySearchNoExactMatches(String query) {
    return '“$query”와(과) 정확히 일치하는 항목이 없습니다. 유사한 결과를 표시합니다.';
  }

  @override
  String historySearchActive(String query) {
    return '검색: $query';
  }

  @override
  String get historySectionToday => '오늘';

  @override
  String get historySectionYesterday => '어제';

  @override
  String historySkippedRowsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 건너뛰었습니다',
    );
    return '$_temp0';
  }

  @override
  String get historySkippedRowsMessage => '일부 클립을 읽을 수 없어 이 목록에 표시되지 않습니다.';

  @override
  String get historySearch => '기록 검색';

  @override
  String get historySearchSuggestions => '검색 제안';

  @override
  String get historySearchSuggestionRecent => '최근';

  @override
  String get historySearchSuggestionTag => '태그';

  @override
  String get historySearchSuggestionApp => '앱';

  @override
  String get historySearchSuggestionKind => '유형';

  @override
  String get historySearchSuggestionDevice => '기기';

  @override
  String get historySearchClearRecent => '최근 검색 지우기';

  @override
  String get historyResetFilters => '필터 재설정';

  @override
  String get historyImportFiles => '파일 가져오기';

  @override
  String get historySelectClips => '클립 선택';

  @override
  String get historyCloseSearch => '검색 닫기';

  @override
  String get historyFilterAllClips => '모든 클립';

  @override
  String get historyFilterAllDevices => '모든 기기';

  @override
  String get historyFilterAllApps => '모든 앱';

  @override
  String get historyPinClip => '클립 고정';

  @override
  String get historyUnpinClip => '클립 고정 해제';

  @override
  String get historyReorderPinnedClip => '고정된 클립 순서 변경';

  @override
  String get historyReorderPinnedHint =>
      '드래그하여 이동합니다. Alt + 위쪽 또는 아래쪽 화살표를 누르면 한 칸씩 이동합니다.';

  @override
  String get historyClipUnavailable => '클립을 사용할 수 없음';

  @override
  String historyClipKindSemantics(String kind) {
    return '$kind 클립 유형';
  }

  @override
  String get historyInspectorEmptyTitle => '클립 선택';

  @override
  String get historyInspectorEmptyMessage => '클립의 전체 내용과 작업이 여기에 표시됩니다.';

  @override
  String get historyNoPreview => '미리보기를 사용할 수 없습니다.';

  @override
  String get historyCloseClipDetails => '클립 세부 정보 닫기';

  @override
  String get historyCopyOptions => '복사 옵션';

  @override
  String get historyCopyPlainText => '일반 텍스트로 복사';

  @override
  String get historyPinnedButton => '고정됨';

  @override
  String get historyAddSpoiler => '비밀로 표시';

  @override
  String get historyRemoveSpoiler => '비밀 표시 해제';

  @override
  String get historyUpdateFailedTitle => '업데이트 실패';

  @override
  String get historyRecognizeImageText => '이미지 텍스트 인식';

  @override
  String get historyCopiedTitle => '복사됨';

  @override
  String get historyCopyFailedTitle => '복사 실패';

  @override
  String get historyPlainTextCopied => '일반 텍스트로.';

  @override
  String get historyDownloadedTitle => '다운로드됨';

  @override
  String get historyShare => '공유';

  @override
  String get historyErrorShareClip => '이 클립을 공유할 수 없습니다.';

  @override
  String get historyErrorShareClips => '선택한 클립을 공유할 수 없습니다.';

  @override
  String get historyBulkShare => '선택 항목 공유';

  @override
  String get historyBulkShareFilesOnlyTitle => '파일만 공유됨';

  @override
  String get historyBulkShareFilesOnly =>
      '이 시스템은 텍스트와 파일을 함께 공유할 수 없어 텍스트 클립이 제외되었습니다. 따로 공유하세요.';

  @override
  String get historyDownload => '다운로드';

  @override
  String get historyDownloading => '다운로드 중…';

  @override
  String historyDownloadingPercent(int percent) {
    return '다운로드 중 $percent%';
  }

  @override
  String historyDownloadProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get historyDownloadCancelling => '취소 중…';

  @override
  String get historyDownloadCancellingTooltip => '다운로드 취소 중';

  @override
  String historyDownloadingCancelTooltip(int percent) {
    return '다운로드 중 $percent% · 클릭하여 취소';
  }

  @override
  String get historyDownloadFailedRetryTooltip => '다운로드 실패. 클릭하여 다시 시도';

  @override
  String historyCancelDownloadSemantics(int percent) {
    return '다운로드 취소, $percent% 완료';
  }

  @override
  String get historyRetryDownload => '다운로드 다시 시도';

  @override
  String get historyShowFile => '파일 보기';

  @override
  String get historyMetadataCaptured => '수집 시각';

  @override
  String get historyMetadataObservedApp => '원본 앱';

  @override
  String get historyMetadataDevice => '기기';

  @override
  String get historyMetadataType => '유형';

  @override
  String get historyMetadataFormats => '형식';

  @override
  String get historyFormatLinks => '링크';

  @override
  String get historyMetadataPath => '경로';

  @override
  String get historyMetadataFile => '파일';

  @override
  String get historyMetadataResolution => '해상도';

  @override
  String get historyMetadataSize => '크기';

  @override
  String get historyMetadataFiles => '파일 수';

  @override
  String get historyMetadataSync => '동기화';

  @override
  String get historyMetadataTooLargeToSync => '너무 큼';

  @override
  String historyBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '선택한 클립 $count개를 삭제하시겠습니까?',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteClipTitle => '이 클립을 삭제하시겠습니까?';

  @override
  String historyDeletedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 삭제함',
    );
    return '$_temp0';
  }

  @override
  String get historyDeletePairedDevices => '페어링된 기기에서도 삭제됩니다.';

  @override
  String get historyBulkTagTooltip => '선택한 고정 클립에 태그 지정';

  @override
  String get historyBulkExit => '선택 종료';

  @override
  String get historyBulkSelectAll => '모두 선택';

  @override
  String get historyBulkPin => '선택 항목 고정';

  @override
  String get historyBulkUnpin => '선택 항목 고정 해제';

  @override
  String get historyBulkDelete => '선택 항목 삭제';

  @override
  String historyBulkSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 선택됨',
    );
    return '$_temp0';
  }

  @override
  String get historyDateFilter => '날짜로 필터링';

  @override
  String get historyDatePresetToday => '오늘';

  @override
  String get historyDatePresetYesterday => '어제';

  @override
  String historyDatePresetLastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '최근 $days일',
    );
    return '$_temp0';
  }

  @override
  String get historyDatePresetAllTime => '전체 기간';

  @override
  String get appRuntimeStartFailed => 'CopyPaste 백그라운드 서비스를 시작할 수 없습니다.';

  @override
  String get appRuntimeWaiting => 'CopyPaste가 보호된 기록에 대한 접근을 기다리는 중입니다.';

  @override
  String get appHistoryUnavailableTitle => '기록을 사용할 수 없음';

  @override
  String get appDevicesUnavailableTitle => '기기를 사용할 수 없음';

  @override
  String get appSettingsUnavailableTitle => '설정을 사용할 수 없음';

  @override
  String get appQuit => 'CopyPaste 종료';

  @override
  String get appWindowSetupTitle => '창 설정 확인 필요';

  @override
  String get appOpenHistory => '기록 열기';

  @override
  String get appDestinationHistory => '기록';

  @override
  String get appDestinationDevices => '기기';

  @override
  String get appDestinationSettings => '설정';

  @override
  String get appActiveFilter => '활성 필터';

  @override
  String get appActionFailed => '작업 실패';

  @override
  String get sharedAndroidVersionRequired => 'Android 11 이상 필요';

  @override
  String get sharedUseAdbTab => '이 기기에서는 ADB 탭을 사용하십시오.';

  @override
  String get sharedOneTimeAccessApplied => '일회성 접근 권한 적용됨';

  @override
  String get sharedInstallShizuku => 'Shizuku 설치';

  @override
  String get sharedPairAndStartShizuku => 'Shizuku 페어링 및 시작';

  @override
  String get sharedAllowCopyPaste => 'CopyPaste 허용';

  @override
  String get sharedShizukuNoLongerNeeded => '이제 Shizuku가 필요하지 않습니다.';

  @override
  String get sharedGetShizukuDescription => 'Shizuku가 일회성 접근 권한을 적용합니다.';

  @override
  String get sharedShizukuWirelessDebugging =>
      'Shizuku에서 무선 디버깅을 사용한 다음 돌아오십시오.';

  @override
  String get sharedApproveInShizuku => 'Shizuku에서 CopyPaste를 한 번 승인하십시오.';

  @override
  String get sharedGetShizuku => 'Shizuku 받기';

  @override
  String get sharedOpenShizuku => 'Shizuku 열기';

  @override
  String get sharedRunOnComputer => '컴퓨터에서 실행';

  @override
  String get sharedCopyAllCommands => '모든 명령어 복사';

  @override
  String get sharedEnableUsbDebugging => 'USB 디버깅을 켜고 이 휴대폰을 연결하십시오.';

  @override
  String get sharedAllow => '허용';

  @override
  String get sharedApply => '적용';

  @override
  String get sharedSetupCommandsCopyFailed => '설정 명령어를 복사할 수 없습니다.';

  @override
  String get sharedShizukuOpenFailed => 'Shizuku를 열 수 없습니다.';

  @override
  String sharedSizeBytes(String size) {
    return '$size B';
  }

  @override
  String get onboardingTitle => 'CopyPaste 설정';

  @override
  String get onboardingOptionalSetupTitle => '선택 설정 확인 필요';

  @override
  String get onboardingOpenSystemSettings => '설정 열기';

  @override
  String get onboardingSetupErrorTitle => '설정 확인 필요';

  @override
  String onboardingStateReadFailed(String platform) {
    return 'CopyPaste가 $platform 설정 상태를 읽을 수 없습니다.';
  }

  @override
  String get onboardingSaveProgressFailed => 'CopyPaste가 설정 진행 상황을 저장할 수 없습니다.';

  @override
  String get onboardingStartAtLogin => '로그인 시 시작';

  @override
  String get onboardingStartAtLoginSemantics => '로그인 시 CopyPaste 시작';

  @override
  String get onboardingQuickPasteShortcutDescription => '모든 앱에서';

  @override
  String get onboardingTrustLine =>
      '암호화하여 저장합니다. 비밀은 숨겨집니다. 개인정보 보호에서 앱을 제외하세요.';

  @override
  String get onboardingStartAtLoginDescription => '로그인하자마자 복사한 내용을 수집합니다.';

  @override
  String get onboardingStartAtLoginEnableFailed =>
      '로그인 시 시작을 켤 수 없습니다. 이 기능 없이 계속할 수 있습니다.';

  @override
  String get onboardingStartAtLoginUpdateFailed =>
      '로그인 시 시작 설정을 업데이트할 수 없습니다. 이 기능 없이 계속할 수 있습니다.';

  @override
  String get onboardingMacosTitle => 'Mac 설정';

  @override
  String get onboardingAccessibility => '손쉬운 사용';

  @override
  String get onboardingAutoPasteEnabled => '자동 붙여넣기 켜짐';

  @override
  String get onboardingAutoPasteOptional => '선택 사항. 사용하던 앱에 붙여 넣습니다.';

  @override
  String get sharedPasteAccessTitle => '다른 앱에서 붙여넣기';

  @override
  String get sharedPasteAccessAllowed => '허용됨: CopyPaste가 모든 복사를 저장합니다';

  @override
  String get sharedPasteAccessNotAsked => 'macOS가 물으면 허용을 선택하십시오';

  @override
  String get sharedPasteAccessAsk =>
      '복사할 때마다 macOS가 묻습니다. CopyPaste를 허용으로 설정하십시오';

  @override
  String get sharedPasteAccessDenied =>
      '복사 내용이 저장되지 않습니다. CopyPaste를 허용으로 설정하십시오';

  @override
  String get sharedPasteAccessOpenFailed => '개인정보 보호 및 보안 설정을 열 수 없습니다.';

  @override
  String get onboardingMacosStartAtLoginUnavailable =>
      '설치된 CopyPaste 앱에서 사용할 수 있습니다.';

  @override
  String get onboardingLoginItemApprovalTitle => '로그인 항목 승인 필요';

  @override
  String get onboardingLoginItemApprovalMessage =>
      '시스템 설정에서 CopyPaste를 허용한 다음 돌아오십시오.';

  @override
  String get onboardingMacosStateReadFailed =>
      'CopyPaste가 macOS 설정 상태를 읽을 수 없습니다.';

  @override
  String get onboardingMacosAccessibilityRequestFailed =>
      '손쉬운 사용 권한을 요청할 수 없습니다.';

  @override
  String get onboardingMacosStateRefreshFailed =>
      'CopyPaste가 macOS 설정 상태를 새로 고칠 수 없습니다.';

  @override
  String get onboardingMacosAccessibilityRefreshFailed =>
      '손쉬운 사용 상태를 새로 고칠 수 없습니다.';

  @override
  String get onboardingMacosLoginItemsOpenFailed => '로그인 항목 설정을 열 수 없습니다.';

  @override
  String get onboardingMacosStartAtLoginApproval =>
      '로그인 시 시작하려면 시스템 설정에서 승인해야 합니다.';

  @override
  String get onboardingMacosStartAtLoginDisableFailed => '로그인 시 시작을 끌 수 없습니다.';

  @override
  String get onboardingWindowsTitle => 'PC 설정';

  @override
  String get onboardingWindowsStartAtLoginUnavailable =>
      '이 설치본에서는 사용할 수 없습니다. 이 기능 없이 계속할 수 있습니다.';

  @override
  String get onboardingTaskManagerDisabledTitle => '작업 관리자에서 비활성화됨';

  @override
  String get onboardingTaskManagerDisabledMessage =>
      'Windows 시작 프로그램에서 CopyPaste를 켠 다음 돌아오십시오.';

  @override
  String get onboardingWindowsTaskManagerDisabled =>
      '작업 관리자에서 로그인 시 시작이 비활성화되어 있습니다. 나중에 Windows 설정에서 켤 수 있습니다.';

  @override
  String get onboardingWindowsStartAtLoginUnavailableNotice =>
      '로그인 시 시작을 사용할 수 없습니다. 이 기능 없이 계속할 수 있습니다.';

  @override
  String get onboardingWindowsStateReadFailed =>
      'CopyPaste가 Windows 설정 상태를 읽을 수 없습니다.';

  @override
  String get onboardingWindowsStartupSettingsFailed =>
      'Windows 시작 프로그램 설정을 열 수 없습니다.';

  @override
  String get onboardingWindowsStartAtLoginChangeLater =>
      '로그인 시 시작 설정을 업데이트할 수 없습니다. 나중에 설정에서 변경할 수 있습니다.';

  @override
  String get onboardingLinuxChecking => 'Linux 데스크톱 세션을 확인하는 중입니다.';

  @override
  String get onboardingLinuxTitle => 'Linux 데스크톱 설정';

  @override
  String get onboardingLinuxSubtitle =>
      'CopyPaste에서 클립보드 출처 확인과 Quick Paste를 사용하려면 검증된 데스크톱 통합이 필요합니다.';

  @override
  String get onboardingLinuxSession => '데스크톱 세션';

  @override
  String get onboardingLinuxX11Detected => 'X11 세션이 감지되었습니다.';

  @override
  String get onboardingLinuxWaylandDetected => 'Wayland 세션이 감지되었습니다.';

  @override
  String get onboardingLinuxSessionUnsupported =>
      '지원되는 X11 또는 Wayland 데스크톱 세션이 감지되지 않았습니다.';

  @override
  String get onboardingLinuxCapture => '클립보드 수집';

  @override
  String get onboardingLinuxCaptureReady => '준비되었습니다.';

  @override
  String get onboardingLinuxCompanion => 'GNOME 또는 KDE 컴패니언';

  @override
  String get onboardingLinuxCompanionReady => '준비되었습니다.';

  @override
  String get onboardingLinuxCompanionCapturePaused =>
      '출처 앱 제외 설정으로 인해 클립보드 수집이 일시 정지되었습니다. 수집을 재개하려면 서명된 컴패니언을 켜십시오.';

  @override
  String get onboardingLinuxCompanionInstall =>
      'CopyPaste에 포함되어 있습니다. 설정을 열어 켠 다음 여기로 돌아오십시오.';

  @override
  String get onboardingLinuxCompanionNextLogin =>
      '켜졌습니다. 로그아웃한 후 다시 로그인하고 CopyPaste를 다시 여십시오.';

  @override
  String get onboardingLinuxOpenSetup => '설정 안내 열기';

  @override
  String get onboardingLinuxKeyboardControl => '키보드 제어';

  @override
  String get onboardingLinuxKeyboardAllowed => 'Quick Paste에 허용되었습니다.';

  @override
  String get onboardingLinuxKeyboardUnsupported => '이 데스크톱 세션에서는 사용할 수 없습니다.';

  @override
  String get onboardingLinuxAllowKeyboard => '키보드 제어 허용';

  @override
  String get onboardingLinuxQuickPasteReady => '준비되었습니다.';

  @override
  String get onboardingLinuxQuickPastePending => '필요한 데스크톱 통합이 활성화되면 준비됩니다.';

  @override
  String get onboardingLinuxLinks => 'CopyPaste 링크';

  @override
  String get onboardingLinuxLinksRegistered => '이 앱에서 열립니다.';

  @override
  String get onboardingLinuxLinksUnregistered =>
      '페어링 초대를 위해 CopyPaste 링크를 등록하십시오.';

  @override
  String get onboardingLinuxRegisterLinks => '링크 등록';

  @override
  String get onboardingLinuxScreenshotBlocking => '스크린샷 차단';

  @override
  String get onboardingLinuxScreenshotBlockingUnavailable =>
      'Linux에서는 사용할 수 없습니다. 저장된 데이터는 계속 암호화됩니다.';

  @override
  String get onboardingLinuxCheckAgain => '다시 확인';

  @override
  String get onboardingLinuxStatusReadFailed =>
      'CopyPaste가 Linux 통합 상태를 읽을 수 없습니다.';

  @override
  String get onboardingLinuxSetupOpenFailed => '데스크톱 통합을 설정할 수 없습니다.';

  @override
  String get onboardingLinuxKeyboardDenied => '키보드 제어 권한이 허용되지 않았습니다.';

  @override
  String get onboardingLinuxStartAtLoginFailed => '로그인 시 시작 설정을 업데이트할 수 없습니다.';

  @override
  String get onboardingLinuxLinksFailed => 'CopyPaste 링크를 등록할 수 없습니다.';

  @override
  String get onboardingLinuxStatusRefreshFailed => 'Linux 통합 상태를 새로 고칠 수 없습니다.';

  @override
  String get onboardingLinuxX11ClipboardUnavailable =>
      '이 X11 세션에서는 클립보드 접근을 사용할 수 없습니다.';

  @override
  String get onboardingLinuxSessionRequired =>
      'CopyPaste를 사용하려면 X11 또는 Wayland 데스크톱 세션이 필요합니다.';

  @override
  String get onboardingAndroidFullCapture => '전체 수집';

  @override
  String get onboardingAndroidBackgroundCapture => '백그라운드 수집';

  @override
  String get onboardingAndroidFullCaptureDescription =>
      '한 번 설정한 다음 실제 복사로 확인합니다.';

  @override
  String get onboardingAndroidLimitedCapture => '제한 수집';

  @override
  String get onboardingAndroidLimitedCaptureDescription =>
      'CopyPaste로 공유하거나 복사한 후 앱으로 돌아옵니다.';

  @override
  String get onboardingAndroidNotification => '수집 알림';

  @override
  String get onboardingAndroidNotificationDescription => '수집이 실행되는 동안 필요';

  @override
  String get onboardingAndroidBackgroundActivity => '백그라운드 활동';

  @override
  String get onboardingAndroidBackgroundActivityDescription => '수집 누락을 줄이려면 권장';

  @override
  String get onboardingAndroidOpen => '열기';

  @override
  String get onboardingAndroidApplyAccess => '수집 접근 권한 적용';

  @override
  String get onboardingAndroidApplyAccessDescription =>
      '한 번만 하면 됩니다. 이후에는 Shizuku가 필요하지 않습니다.';

  @override
  String get onboardingAndroidFullCaptureLater => '전체 수집은 나중에 설정할 수 있습니다.';

  @override
  String get onboardingAndroidCaptureWorking => '백그라운드 수집 작동 중';

  @override
  String get onboardingAndroidVerifyCopy => '실제 복사로 확인';

  @override
  String get onboardingAndroidCopyReached => '새 클립이 로컬 기록에 도착했습니다.';

  @override
  String get onboardingAndroidCopyInstruction => '다른 앱에서 복사한 다음 여기로 돌아오십시오.';

  @override
  String get onboardingAndroidStartCapture => '수집 시작';

  @override
  String get onboardingAndroidStateReadFailed =>
      'CopyPaste가 Android 설정 상태를 읽을 수 없습니다.';

  @override
  String get onboardingAndroidStateRefreshFailed =>
      'Android 수집 상태를 새로 고칠 수 없습니다.';

  @override
  String get onboardingAndroidMonitoringUnavailable =>
      'Android 설정 모니터링을 사용할 수 없습니다.';

  @override
  String get onboardingAndroidIntakeFailed => '클립보드 수집을 켤 수 없습니다.';

  @override
  String get onboardingAndroidStopCaptureFailed => '백그라운드 수집을 중지할 수 없습니다.';

  @override
  String get onboardingAndroidBatterySettingsFailed => '배터리 설정을 열 수 없습니다.';

  @override
  String get onboardingAndroidGrantsFailed =>
      'Shizuku에서 CopyPaste가 허용되었지만 수집 접근 권한을 적용할 수 없습니다.';

  @override
  String get onboardingAndroidAllowInShizuku =>
      '수집 접근 권한을 적용하려면 Shizuku에서 CopyPaste를 허용하십시오.';

  @override
  String get onboardingAndroidGrantAccessFirst =>
      '먼저 백그라운드 클립보드 접근 권한을 부여하십시오.';

  @override
  String get onboardingAndroidAllowNotificationsFirst =>
      '백그라운드 수집을 시작하기 전에 알림을 허용하십시오.';

  @override
  String get onboardingAndroidStartCaptureFailed => '백그라운드 수집을 시작할 수 없습니다.';

  @override
  String get onboardingAndroidSetupOpenFailed => 'Android 수집 설정을 열 수 없습니다.';

  @override
  String get onboardingAndroidChoiceSaveFailed =>
      'Android 설정 선택 사항을 저장할 수 없습니다.';

  @override
  String get modulesMarketplaceTab => '마켓플레이스';

  @override
  String get modulesInstalledTab => '설치됨';

  @override
  String get modulesRefresh => '새로 고침';

  @override
  String get modulesInstallFromFile => '파일에서 설치';

  @override
  String get modulesPackageFileType => 'CopyPaste 모듈';

  @override
  String get modulesSearchPlaceholder => '모듈 검색';

  @override
  String get modulesOperationFailed => '모듈 작업 실패';

  @override
  String get modulesUnavailableTitle => '모듈을 사용할 수 없음';

  @override
  String get modulesNoneInstalled => '설치된 모듈 없음';

  @override
  String get modulesNoMatches => '일치하는 모듈 없음';

  @override
  String get modulesChooseFromMarketplace => '마켓플레이스에서 모듈을 선택하십시오.';

  @override
  String get modulesTryDifferentSearch => '다른 검색어로 시도하십시오.';

  @override
  String get modulesMarketplaceUnavailableTitle => '마켓플레이스를 사용할 수 없음';

  @override
  String get modulesNoneAvailable => '사용 가능한 모듈 없음';

  @override
  String get modulesNoneAvailableMessage => '모듈이 게시되면 여기에 표시됩니다.';

  @override
  String modulesEnableModule(String module) {
    return '$module 켜기';
  }

  @override
  String get modulesInstall => '설치';

  @override
  String modulesUpdateTo(String version) {
    return '$version 버전으로 업데이트';
  }

  @override
  String get modulesRemoveModule => '모듈 제거';

  @override
  String get modulesModuleSettings => '모듈 설정';

  @override
  String modulesSettingsTitle(String module) {
    return '$module 설정';
  }

  @override
  String get modulesDownloadingModel => '언어 모델 다운로드 중…';

  @override
  String get modulesRun => '실행';

  @override
  String modulesRemoveTitle(String module) {
    return '$module 모듈을 제거하시겠습니까?';
  }

  @override
  String get modulesRemoveMessage => '모듈과 해당 로컬 설정이 제거됩니다.';

  @override
  String get modulesRemove => '제거';

  @override
  String get modulesRemoveFailed => '모듈을 제거할 수 없습니다.';

  @override
  String get modulesCloseSettings => '모듈 설정 닫기';

  @override
  String get modulesRemoved => '모듈 제거됨';

  @override
  String get modulesNoSettingsTitle => '추가 설정 없음';

  @override
  String get modulesSetUpSmsAccess => 'SMS 접근 권한 설정';

  @override
  String get modulesRestartApp => 'CopyPaste 다시 시작';

  @override
  String get modulesSmsAccessTitle => 'SMS 접근 권한';

  @override
  String get modulesCloseSmsAccess => 'SMS 접근 권한 닫기';

  @override
  String get modulesSmsReady => '접근 권한이 준비되었습니다. 새 코드 복사를 시작하려면 SMS 코드를 켜십시오.';

  @override
  String get modulesSmsAllowAccess => '새 SMS 메시지의 코드를 복사하려면 접근을 허용하십시오.';

  @override
  String get modulesSmsNotification => 'SMS 알림';

  @override
  String get modulesSmsNotificationDescription => 'SMS 코드 실행 중 필요';

  @override
  String get modulesSmsConsent => '코드마다 한 번 탭';

  @override
  String get modulesSmsConsentDescription => '빠른 설정에서 SMS 코드를 탭한 뒤 허용';

  @override
  String get modulesSmsConsentListening => '다음 코드를 5분 동안 기다리는 중';

  @override
  String get modulesSmsConsentUnavailable =>
      'Google Play 서비스가 필요합니다. CopyPaste SMS를 사용하세요.';

  @override
  String get modulesSmsWaitForCode => '코드 기다리기';

  @override
  String get modulesSmsConsentFailed => '코드 대기를 시작할 수 없습니다.';

  @override
  String get modulesSmsAutomaticOptional => '선택 사항: 탭 없이 모든 코드 복사';

  @override
  String get modulesSmsApp => 'CopyPaste SMS';

  @override
  String get modulesSmsAppDescription => 'SMS를 읽는 유일한 별도 앱';

  @override
  String get modulesSmsApplyAccess => 'SMS 접근 권한 적용';

  @override
  String get modulesSmsApplyAccessDescription => '한 번만 필요합니다.';

  @override
  String get modulesSmsSetupFailed => 'SMS 설정 실패';

  @override
  String get modulesFileSelectionFailed => '파일 선택 실패';

  @override
  String get modulesChooseFile => '파일 선택';

  @override
  String modulesModelReady(String model) {
    return '$model 모델 준비됨';
  }

  @override
  String modulesModelDownload(String model, String size) {
    return '$model 모델 · $size MiB 다운로드';
  }

  @override
  String get modulesPlatformsUnknown => '플랫폼: 알 수 없음';

  @override
  String modulesPlatforms(String platforms) {
    return '플랫폼: $platforms';
  }

  @override
  String get modulesCatalogSignatureInvalid => '모듈 카탈로그 서명이 유효하지 않습니다.';

  @override
  String get modulesCatalogOutdated => '모듈 카탈로그가 오래되었습니다.';

  @override
  String get modulesMarketplaceConnectFailed => '모듈 마켓플레이스에 연결할 수 없습니다.';

  @override
  String get modulesMarketplaceTimeout => '모듈 마켓플레이스가 응답하지 않았습니다.';

  @override
  String get modulesIncompatible => '이 모듈은 이 기기와 호환되지 않습니다.';

  @override
  String get modulesPackageSizeInvalid => '모듈 패키지 크기가 유효하지 않습니다.';

  @override
  String get modulesDownloadInterrupted => '모듈 다운로드가 중단되었습니다.';

  @override
  String get modulesDownloadTimeout => '모듈 다운로드가 응답하지 않았습니다.';

  @override
  String get modulesPackageUrlUntrusted => '모듈 패키지 URL을 신뢰할 수 없습니다.';

  @override
  String get modulesDownloadLeftGithub => '모듈 다운로드가 GitHub 외부로 이동했습니다.';

  @override
  String get modulesDownloadTooManyRedirects => '모듈 다운로드에서 리디렉션이 너무 많이 발생했습니다.';

  @override
  String get modulesDownloadTooLarge => '모듈 다운로드가 너무 큽니다.';

  @override
  String get modulesPackageIntegrityFailed => '모듈 패키지가 무결성 검사를 통과하지 못했습니다.';

  @override
  String get modulesDownloadUnavailable => '현재 이 모듈을 다운로드할 수 없습니다.';

  @override
  String get modulesMarketplaceUnavailableRetry =>
      '모듈 마켓플레이스를 사용할 수 없습니다. 다시 시도하십시오.';

  @override
  String get modulesCatalogInvalid => '모듈 카탈로그가 유효하지 않습니다.';

  @override
  String get modulesThisSystem => '이 시스템';

  @override
  String modulesSystemRequirement(String system, String version) {
    return '$system $version 이상';
  }

  @override
  String get modulesNotAvailableForDevice => '이 기기에서는 사용할 수 없습니다.';

  @override
  String get modulesAppVersionUnverified => '설치된 CopyPaste 버전을 확인할 수 없습니다.';

  @override
  String modulesAppVersionUnsupported(String version) {
    return '이 모듈은 CopyPaste $version 버전을 지원하지 않습니다.';
  }

  @override
  String modulesRequires(String requirement) {
    return '필요 조건: $requirement.';
  }

  @override
  String get modulesSmsSetupRequired => '이 모듈을 켜기 전에 SMS 접근 권한을 설정하십시오.';

  @override
  String get modulesSmsMonitoringStillEnabled =>
      'SMS 모니터링을 시작할 수 없습니다. 모듈이 아직 켜져 있습니다. 다시 시도하려면 모듈을 다시 끄십시오.';

  @override
  String get modulesSmsMonitoringDisabled => 'SMS 모니터링을 시작할 수 없습니다. 모듈이 꺼졌습니다.';

  @override
  String get modulesSmsMonitoringUnconfirmed =>
      'SMS 모니터링을 시작할 수 없습니다. 모듈의 켜짐 상태를 확인할 수 없습니다.';

  @override
  String get modulesSmsMonitoringFailed => 'SMS 모니터링을 시작할 수 없습니다.';

  @override
  String get modulesSmsAndroidOnly => 'SMS 접근 권한은 Android에서만 사용할 수 있습니다.';

  @override
  String get modulesSmsMonitoringNeedsSetup => 'SMS 모니터링을 설정해야 합니다.';

  @override
  String get modulesSmsMonitoringUnavailable => 'SMS 모니터링을 확인할 수 없습니다.';

  @override
  String get modulesOperationIncomplete => '모듈 작업을 완료할 수 없습니다.';

  @override
  String get modulesUnsupportedEvent => '모듈이 지원되지 않는 이벤트를 사용합니다.';

  @override
  String get modulesUnsupportedResult => '모듈이 지원되지 않는 결과를 반환했습니다.';

  @override
  String get modulesUnsupportedField => '모듈이 지원되지 않는 필드를 사용합니다.';

  @override
  String get modulesResponseInvalid => '모듈 응답이 유효하지 않습니다.';

  @override
  String get modulesFileSelectionUnavailable => '여기에서는 사용할 수 없습니다.';

  @override
  String modulesFileNotAccepted(String field) {
    return '$field: 허용되지 않는 파일입니다.';
  }

  @override
  String get modulesSmsVerifyFailed => 'SMS 접근 권한을 확인할 수 없습니다.';

  @override
  String get modulesSmsAllowNotifications =>
      'SMS 코드가 백그라운드에서 계속 작동하도록 알림을 허용하십시오.';

  @override
  String get modulesSmsNotGranted => 'SMS 접근 권한이 부여되지 않았습니다.';

  @override
  String get modulesSmsConfigureFailed => 'SMS 접근 권한을 구성할 수 없습니다.';

  @override
  String get onboardingLinuxContinueBasic => '기본 수집으로 계속';

  @override
  String get onboardingLinuxCompanionOptional =>
      '선택 사항입니다. Quick Paste와 출처 앱 제외에 필요합니다.';

  @override
  String get onboardingLinuxKeyboardOptional =>
      '선택 사항입니다. Quick Paste가 이전 앱으로 돌아가는 데 필요합니다.';

  @override
  String get onboardingLinuxWaylandClipboardUnavailable =>
      '이 Wayland 세션에서는 클립보드 접근을 사용할 수 없습니다. 서명된 GNOME 또는 KDE 컴패니언을 켠 다음 다시 확인하십시오.';

  @override
  String get sharedLinuxCaptureWaylandUnreachable =>
      'Wayland 디스플레이에 연결할 수 없습니다. CopyPaste를 다시 시작하십시오.';

  @override
  String get sharedLinuxCaptureXwaylandOnly =>
      'XWayland에만 연결할 수 있습니다. 데스크톱에서 CopyPaste를 시작하십시오.';

  @override
  String get sharedLinuxCaptureDataControlMissing =>
      '이 컴포지터는 클립보드 접근을 차단합니다. X11 세션을 사용하십시오.';

  @override
  String get sharedLinuxCaptureCompanionRequired =>
      '수집하려면 데스크톱 컴패니언이 필요합니다. 설정을 열고, 수집이 시작되지 않으면 로그아웃한 후 다시 로그인하십시오.';

  @override
  String get sharedLinuxCaptureCompanionOutdated =>
      '데스크톱 컴패니언이 오래되었습니다. 설정을 열어 업데이트한 다음 로그아웃한 후 다시 로그인하십시오.';

  @override
  String get sharedLinuxCaptureNoSeat =>
      '컴포지터가 입력 시트를 보고하지 않습니다. 로그아웃한 후 다시 로그인하십시오.';

  @override
  String get sharedLinuxCaptureSandboxed =>
      '샌드박스가 클립보드를 숨깁니다. deb 패키지나 AppImage를 설치하십시오.';

  @override
  String get sharedLinuxCaptureX11Unreachable =>
      'X11 디스플레이를 열 수 없습니다. CopyPaste를 다시 시작하십시오.';

  @override
  String get sharedLinuxCaptureXfixesMissing =>
      'X 서버에 XFixes 2가 없습니다. 업데이트하거나 Wayland를 사용하십시오.';

  @override
  String get sharedLinuxCaptureReconnecting => '클립보드 연결이 끊겼습니다. 다시 연결하는 중…';

  @override
  String get sharedLinuxCaptureBasic =>
      '기본 수집이 켜져 있습니다. 복사본은 출처 앱 정보 없이 저장됩니다.';

  @override
  String get sharedLinuxCaptureExclusionsUnsupported =>
      '이 데스크톱은 출처 앱을 알려 주지 않으므로 출처 앱 제외 설정으로 인해 클립보드 수집이 일시 정지되었습니다. 수집을 재개하려면 제외된 앱을 삭제하십시오.';

  @override
  String get sharedLinuxCaptureGnomeUnsupported =>
      'CopyPaste가 아직 이 GNOME 버전을 지원하지 않아 여기서는 클립보드 수집과 Quick Paste가 작동하지 않습니다. CopyPaste 업데이트를 확인하세요.';

  @override
  String get sharedLinuxCaptureUnavailable => '클립보드 수집을 사용할 수 없습니다. 다시 확인하십시오.';

  @override
  String get historyMoreActions => '추가 작업';

  @override
  String get historyTagsAction => '태그…';

  @override
  String deviceAuthReasonUnlockSecrets(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': '비밀 클립 잠금 해제',
      'other': '비밀 클립 잠금 해제',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonCopySecret(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': '비밀 클립 복사',
      'other': '비밀 클립 복사',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonUnlockApp(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'CopyPaste 잠금 해제',
      'other': 'CopyPaste 잠금 해제',
    });
    return '$_temp0';
  }

  @override
  String get appLockTitle => 'CopyPaste가 잠겨 있습니다';

  @override
  String get appLockMessage => '잠금을 해제하면 기록을 볼 수 있습니다.';

  @override
  String get appLockUnlock => '잠금 해제';

  @override
  String get commonOn => '켜짐';

  @override
  String get commonOff => '꺼짐';

  @override
  String get settingsQuickPasteStartFailed =>
      'Quick Paste를 시작할 수 없어 단축키가 작동하지 않습니다.';

  @override
  String settingsQuickPasteShortcutInUse(String shortcut) {
    return '$shortcut은(는) 다른 앱에서 사용 중입니다. 다른 단축키를 선택하세요.';
  }

  @override
  String get devicesEmptyTitle => '아직 페어링된 다른 기기가 없습니다';

  @override
  String get devicesEmptyMessage => '같은 네트워크의 기기와 페어링해 기록을 동기화하세요.';

  @override
  String get pairingStateNotCompleted => '페어링이 완료되지 않음';

  @override
  String get pairingStepInvite => '초대';

  @override
  String get pairingStepScan => '스캔';

  @override
  String get pairingStepCode => '코드';

  @override
  String get pairingStepRequest => '요청';

  @override
  String get pairingStepConnect => '연결';

  @override
  String get pairingStepConfirm => '확인';

  @override
  String get pairingStepPaired => '페어링됨';

  @override
  String get pairingOtherDevice => '다른 기기';

  @override
  String get pairingDecisionNotConfirmed => '아직 확인되지 않음';

  @override
  String get pairingDecisionSending => '결정을 보내는 중…';

  @override
  String get pairingDecisionConfirmed => '확인됨';

  @override
  String get pairingDecisionRejected => '거부됨';

  @override
  String get pairingDecisionWaiting => '확인을 기다리는 중';

  @override
  String get pairingDecisionUnknown => '응답을 알 수 없음';

  @override
  String get pairingCodeNotAccepted =>
      '코드가 수락되지 않았습니다. 만료되었을 수 있으니 다른 기기를 확인하세요.';

  @override
  String get pairingDecisionAfterLocalConfirm => '확인 후 표시됩니다';

  @override
  String syncHeaderDeviceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '기기 $count대',
    );
    return '$_temp0';
  }

  @override
  String historyClipLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count줄',
    );
    return '$_temp0';
  }

  @override
  String get appNavigationLabel => '기본 탐색';

  @override
  String sharedStepCounter(int step, int count) {
    return '$count단계 중 $step단계';
  }

  @override
  String sharedStepSemantics(int step, int count, String name) {
    return '$count단계 중 $step단계: $name';
  }

  @override
  String get modulesPhaseDownload => '다운로드';

  @override
  String get modulesPhaseInstall => '설치';

  @override
  String modulesInstallingModule(String module) {
    return '$module 설치 중';
  }

  @override
  String modulesUpdatingModule(String module) {
    return '$module 업데이트 중';
  }

  @override
  String get commonDismiss => '닫기';

  @override
  String get settingsRetentionConfirmTitle => '오래된 기록을 제거하시겠습니까?';

  @override
  String settingsRetentionConfirmMessage(String limit) {
    return '새 한도: $limit. 고정되지 않은 이전 클립은 영구적으로 삭제됩니다.';
  }

  @override
  String get settingsStorageQuotaConfirmTitle => '저장 공간 할당량을 줄이시겠습니까?';

  @override
  String settingsStorageQuotaConfirmMessage(String size) {
    return '새 할당량: $size. 초과하면 고정되지 않은 오래된 클립부터 영구 삭제됩니다.';
  }

  @override
  String get settingsHistoryLimitConfirmTitle => '항목 수 제한을 줄이시겠습니까?';

  @override
  String settingsHistoryLimitConfirmMessage(String limit) {
    return '새 제한: $limit. 초과하면 고정되지 않은 오래된 클립부터 영구 삭제됩니다.';
  }

  @override
  String get settingsLimitConfirmAction => '한도 적용';

  @override
  String get settingsHideEverywhereTitle => 'CopyPaste를 완전히 숨기시겠습니까?';

  @override
  String get settingsHideEverywhereMessage =>
      '둘 다 끄면 아이콘이 없습니다. 열려면 CopyPaste를 다시 실행하세요.';

  @override
  String settingsHideEverywhereShortcutMessage(String shortcut) {
    return '둘 다 끄면 아이콘이 없습니다. 열려면 $shortcut을(를) 누르거나 CopyPaste를 다시 실행하세요.';
  }

  @override
  String get settingsHideEverywhereAction => '숨기기';

  @override
  String get settingsExportDoneTitle => '텍스트 기록을 내보냈습니다';

  @override
  String get settingsBackupDoneTitle => '백업을 생성했습니다';

  @override
  String get settingsRestoreDoneTitle => '기록을 복원했습니다';

  @override
  String get historyImportDoneTitle => '기록을 가져왔습니다';

  @override
  String get historyImportCancelledTitle => '가져오기를 중지했습니다';

  @override
  String get historyImportCancelledMessage => '이미 추가된 클립은 기록에 남습니다.';

  @override
  String settingsExportedTextClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '텍스트 클립 $count개',
    );
    return '$_temp0';
  }

  @override
  String settingsExportUnreadableClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개는 읽을 수 없었습니다',
    );
    return '$_temp0';
  }

  @override
  String historyImportImportedClips(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $countString개를 가져왔습니다',
    );
    return '$_temp0';
  }

  @override
  String historyImportSkippedDuplicates(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '중복 $countString개 건너뜀',
    );
    return '$_temp0';
  }

  @override
  String historyImportSkippedClips(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString개 건너뜀',
    );
    return '$_temp0';
  }

  @override
  String settingsOutcomeDetail(String outcome, String detail) {
    return '$outcome · $detail';
  }

  @override
  String sharedSizeKibibytes(String size) {
    return '$size KiB';
  }

  @override
  String sharedSizeMebibytes(String size) {
    return '$size MiB';
  }

  @override
  String sharedSizeGibibytes(String size) {
    return '$size GiB';
  }

  @override
  String storageUsageOfQuota(String used, String quota) {
    return '$quota 중 $used 사용';
  }

  @override
  String storageUsageNoQuota(String used) {
    return '$used 사용';
  }

  @override
  String get storageUsageOverQuota => '할당량 초과';

  @override
  String storageUsageOldestClip(String date) {
    return '가장 오래된 클립: $date';
  }

  @override
  String storageUsageDetail(String usage, String detail) {
    return '$usage · $detail';
  }

  @override
  String settingsStorageQuotaConfirmRemovesMessage(String size, String used) {
    return '새 할당량: $size. 현재 $used를 사용 중이므로 고정되지 않은 오래된 클립부터 영구 삭제됩니다.';
  }

  @override
  String historySectionClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenApp => 'CopyPaste 열기';

  @override
  String get trayOpenQuickPaste => 'Quick Paste 열기';

  @override
  String trayOpenQuickPasteWithShortcut(String shortcut) {
    return 'Quick Paste 열기 ($shortcut)';
  }

  @override
  String get trayRecent => '최근';

  @override
  String get trayRecentLoading => '불러오는 중…';

  @override
  String get trayRecentFailed => '클립을 불러올 수 없음';

  @override
  String get trayRecentEmpty => '아직 클립 없음';

  @override
  String trayRecentHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '최근 클립 $count개 숨김',
    );
    return '$_temp0';
  }

  @override
  String get trayRecentSecret => '비밀';

  @override
  String get trayCopyLatestFromOtherDevice => '다른 기기의 최신 클립 복사';

  @override
  String get trayCaptureNow => '지금 수집';

  @override
  String trayPausedUntil(String time) {
    return '$time까지 일시 정지됨';
  }

  @override
  String get trayPauseFor => '일시 정지 시간…';

  @override
  String get trayPauseFor15Minutes => '15분';

  @override
  String get trayPauseForOneHour => '1시간';

  @override
  String get trayPauseUntilResumed => '재개할 때까지';

  @override
  String trayPasteQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paste Queue: 클립 $count개',
    );
    return '$_temp0';
  }

  @override
  String trayPasteQueueCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '수집 중: 클립 $count개',
    );
    return '$_temp0';
  }

  @override
  String trayRecentlySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '최근 건너뜀 ($count)',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenContentRules => '콘텐츠 규칙 열기';

  @override
  String get trayRecentSettingsTitle => '메뉴 막대 및 트레이';

  @override
  String get trayRecentSettingsDescription =>
      '메뉴 막대 또는 트레이 메뉴의 최근 항목에 표시할 내용입니다.';

  @override
  String get trayRecentCountTitle => '최근 클립';

  @override
  String get trayRecentCountDescription => '메뉴에 표시할 최신 클립 수입니다.';

  @override
  String get trayRecentPreviewTitle => '최근 클립 미리보기';

  @override
  String get trayRecentPreviewDescription => '메뉴에 표시할 클립 텍스트의 양입니다.';

  @override
  String get trayRecentPreviewFull => '전체 미리보기';

  @override
  String get trayRecentPreviewTitles => '유형 및 출처만';

  @override
  String get trayRecentPreviewHidden => '숨김';

  @override
  String get trayRecentSettingsKeywords => '트레이 메뉴 막대 최근 미리보기 개인정보 개수';

  @override
  String get transformsPaletteTitle => '텍스트 변환';

  @override
  String get transformsFilterPlaceholder => '변환 필터';

  @override
  String get transformsNoMatches => '일치하는 변환 없음';

  @override
  String get transformsGroupResults => '결과';

  @override
  String get transformsGroupSuggested => '추천';

  @override
  String get transformsGroupRecent => '최근';

  @override
  String get transformsGroupFavorites => '즐겨찾기';

  @override
  String get transformsGroupPipelines => '파이프라인';

  @override
  String get transformsCategoryStructure => 'JSON, YAML, CSV 및 XML';

  @override
  String get transformsCategoryEncode => '인코딩 및 디코딩';

  @override
  String get transformsCategoryCase => '대소문자';

  @override
  String get transformsCategoryHash => '해시';

  @override
  String get transformsCategoryLines => '줄 및 공백';

  @override
  String get transformsCategoryClean => '정리';

  @override
  String get transformsCategoryUrl => '링크';

  @override
  String get transformsCategoryMarkup => '서식 있는 텍스트 및 Markdown';

  @override
  String get transformsCategoryDev => '개발자';

  @override
  String get transformsCategoryOther => '기타';

  @override
  String transformsStepLabel(int step, String name) {
    return '$step · $name';
  }

  @override
  String transformsThenLabel(String name) {
    return '다음: $name';
  }

  @override
  String get transformsStepEnabled => '이 단계 실행';

  @override
  String get transformsMoveEarlier => '위로 이동';

  @override
  String get transformsMoveLater => '아래로 이동';

  @override
  String get transformsRemoveStep => '단계 제거';

  @override
  String get transformsSavePipeline => '파이프라인으로 저장';

  @override
  String get transformsSavePipelineTitle => '파이프라인 저장';

  @override
  String get transformsSavePipelineFailed => '파이프라인을 저장할 수 없습니다.';

  @override
  String get transformsPipelineNameLabel => '이름';

  @override
  String get transformsPipelineDescriptionLabel => '설명(선택 사항)';

  @override
  String get transformsPipelineStepsLabel => '단계';

  @override
  String get transformsPipelineNoSteps => '단계를 하나 이상 추가하세요.';

  @override
  String get transformsPipelineNameRequired => '이름을 입력하세요.';

  @override
  String get transformsPipelineNameTooLong => '80자 이하로 입력하세요.';

  @override
  String get transformsPipelineNameTaken => '같은 이름의 파이프라인이 이미 있습니다.';

  @override
  String get transformsPipelineSavedTitle => '파이프라인 저장됨';

  @override
  String transformsPipelineSavedMessage(String name) {
    return '$name이(가) 이제 ‘파이프라인’에 있습니다.';
  }

  @override
  String transformsPipelineSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count단계',
    );
    return '$_temp0';
  }

  @override
  String transformsPipelineCopyName(String name, int index) {
    return '$name ($index)';
  }

  @override
  String get transformsRemovedPipeline => '삭제된 파이프라인';

  @override
  String get transformsNeedsNewerVersion => '최신 버전의 CopyPaste가 필요합니다';

  @override
  String get transformsLoadFailed => '변환을 불러올 수 없습니다.';

  @override
  String get transformsNotTextTitle => '변환은 텍스트에서 작동합니다';

  @override
  String get transformsNotTextMessage =>
      '이 클립은 이미지, 파일 또는 색상입니다. 텍스트 클립을 선택하거나 텍스트를 복사하세요.';

  @override
  String get transformsPlainTextHint => '결과는 서식 없는 일반 텍스트입니다.';

  @override
  String get transformsNothingTitle => '변환할 내용 없음';

  @override
  String get transformsNothingMessage => '텍스트를 복사하거나 기록에서 클립을 선택하세요.';

  @override
  String get transformsPickTransform => '변환을 선택하세요';

  @override
  String get transformsPickTransformHint => 'Tab으로 단계를 추가하고 Enter로 결과를 적용합니다.';

  @override
  String get transformsPreviewing => '미리보기 업데이트 중…';

  @override
  String transformsCounts(int lines, int words, int chars) {
    return '줄: $lines · 단어: $words · 문자: $chars';
  }

  @override
  String get transformsNoChanges => '변경 사항 없음';

  @override
  String transformsTruncated(String size) {
    return '$size 중 처음 64KiB 표시 중';
  }

  @override
  String get transformsRandom => '무작위';

  @override
  String get transformsNotRun => '실행 안 됨';

  @override
  String get transformsSensitiveHidden => '결과가 민감하여 숨겨져 있습니다.';

  @override
  String get transformsReveal => '표시';

  @override
  String get transformsPaneOutput => '출력';

  @override
  String get transformsPaneInput => '입력';

  @override
  String get transformsPaneChanges => '변경 사항';

  @override
  String get transformsCannotTransform => '이 텍스트를 변환할 수 없습니다';

  @override
  String transformsStepFailed(int step, String name, String message) {
    return '$step단계 · $name: $message';
  }

  @override
  String get transformsUseHexOutput => '16진수로 표시';

  @override
  String get transformsActionPaste => '붙여넣기';

  @override
  String get transformsActionSave => '새 클립으로 저장';

  @override
  String get transformsCopiedMessage => '결과가 기록에도 있습니다.';

  @override
  String get transformsSavedTitle => '저장됨';

  @override
  String get transformsSavedMessage => '결과가 기록에 새 클립으로 추가되었습니다.';

  @override
  String get transformsPasteFailedTitle => '붙여넣을 수 없음';

  @override
  String get transformsPasteFailedMessage => '결과가 클립보드에 있습니다. 직접 붙여넣으세요.';

  @override
  String transformsErrorAt(String message, int line, int column) {
    return '$message($line행 $column열)';
  }

  @override
  String get transformsErrorBinary => '디코딩된 데이터가 텍스트가 아닌 바이너리입니다';

  @override
  String get transformsErrorTooLarge => '너무 커서 변환할 수 없습니다';

  @override
  String get transformsErrorInvalidParam => '이 단계의 설정이 올바르지 않습니다';

  @override
  String get transformsErrorCancelled => '취소됨';

  @override
  String get transformsErrorTooExpensive => '패턴 처리 비용이 너무 큽니다';

  @override
  String get transformsErrorPattern => '패턴이 올바르지 않습니다';

  @override
  String get transformsErrorTimestampUnit => '숫자가 초인지 밀리초인지 선택하세요';

  @override
  String get transformsErrorTimeLimit => '너무 오래 걸렸습니다';

  @override
  String get transformsErrorExternalEntity => '외부 엔터티는 허용되지 않습니다';

  @override
  String get transformsErrorJwtEncrypted => '암호화된 토큰은 디코딩할 수 없습니다';

  @override
  String get transformsErrorJson => '잘못된 JSON';

  @override
  String get transformsErrorYaml => '잘못된 YAML';

  @override
  String get transformsErrorXml => '잘못된 XML';

  @override
  String get transformsErrorCsv => '잘못된 CSV';

  @override
  String get transformsErrorBase64 => '잘못된 Base64';

  @override
  String get transformsErrorHex => '잘못된 16진수';

  @override
  String get transformsErrorEscape => '잘못된 이스케이프 시퀀스';

  @override
  String get transformsErrorUrl => '잘못된 퍼센트 인코딩';

  @override
  String get transformsErrorJwt => '유효한 JWT가 아닙니다';

  @override
  String get transformsErrorDate => '인식할 수 있는 날짜나 타임스탬프가 아닙니다';

  @override
  String get transformsErrorGeneric => '이 단계는 입력을 변환할 수 없습니다';

  @override
  String get transformsWarningSignedLink => '서명된 링크는 변경하지 않았습니다';

  @override
  String get transformsWarningExpired => '만료됨';

  @override
  String get transformsWarningNotYetValid => '아직 유효하지 않음';

  @override
  String get transformsWarningSignatureNotVerified => '서명이 확인되지 않음';

  @override
  String get transformsWarningDuplicateKeys => '중복된 키';

  @override
  String get transformsWarningLenientJson => '비표준 JSON을 허용했습니다';

  @override
  String get transformsWarningDoubleEncoded => 'JSON이 두 번 인코딩되어 있었습니다';

  @override
  String get transformsWarningEscapes => '알 수 없는 이스케이프 시퀀스를 그대로 유지했습니다';

  @override
  String get transformsWarningLocalZone => '현지 시간대로 가정했습니다';

  @override
  String get transformsWarningNoMatches => '일치 항목 없음';

  @override
  String get transformsWarningGeneric => '결과를 확인하세요';

  @override
  String get transformsRestoreTitle => '붙여넣은 후 클립보드 복원';

  @override
  String get transformsRestoreDescription => '붙여 넣은 후 이전 클립보드를 되돌립니다.';

  @override
  String get transformsDefaultTitle => '붙여넣기 기본 변환';

  @override
  String get transformsDefaultDescription => 'Quick Paste에서 붙여 넣는 텍스트에 적용됩니다.';

  @override
  String get transformsNoDefault => '없음';

  @override
  String get transformsAppDefaultsTitle => '앱별 기본값';

  @override
  String get transformsAppDefaultsDescription => '특정 앱에서 다른 기본값을 사용합니다.';

  @override
  String transformsOtherPlatform(String platform) {
    return '$platform에서만';
  }

  @override
  String get transformsAddApp => '앱 추가';

  @override
  String get transformsRemove => '제거';

  @override
  String get transformsFavoritesTitle => '즐겨찾기';

  @override
  String get transformsFavoritesDescription => '텍스트를 변환할 때 위쪽에 표시됩니다.';

  @override
  String transformsFavoriteShortcut(String shortcut) {
    return '‘텍스트 변환’에서 $shortcut';
  }

  @override
  String get transformsAddFavorite => '즐겨찾기 추가';

  @override
  String get transformsPipelinesTitle => '파이프라인';

  @override
  String get transformsPipelinesDescription => '저장된 변환 묶음입니다.';

  @override
  String get transformsNewPipeline => '새 파이프라인';

  @override
  String get transformsEditPipeline => '파이프라인 편집';

  @override
  String get transformsDuplicatePipeline => '복제';

  @override
  String get transformsDeletePipeline => '삭제';

  @override
  String transformsDeletePipelineTitle(String name) {
    return '$name을(를) 삭제할까요?';
  }

  @override
  String get transformsDeletePipelineMessage =>
      '이를 사용하는 즐겨찾기와 붙여넣기 기본값이 지워집니다.';

  @override
  String get transformsDeletePipelineFailed => '파이프라인을 삭제할 수 없습니다.';

  @override
  String get transformsAddStep => '단계 추가';

  @override
  String get transformsHiddenTitle => '숨긴 변환';

  @override
  String get transformsHiddenDescription => '목록과 추천에 표시되지 않습니다.';

  @override
  String get transformsHideTransform => '변환 숨기기';

  @override
  String get transformsShow => '표시';

  @override
  String get transformsSuggestionsTitle => '추천';

  @override
  String get transformsSuggestionsDescription => '텍스트에 맞는 변환을 제안합니다.';

  @override
  String get transformsDetectorJson => 'JSON';

  @override
  String get transformsDetectorJwt => 'JSON 웹 토큰';

  @override
  String get transformsDetectorBase64 => 'Base64';

  @override
  String get transformsDetectorTrackingUrl => '추적 매개변수가 있는 링크';

  @override
  String get transformsDetectorTimestamp => '타임스탬프';

  @override
  String get transformsDetectorHtml => 'HTML';

  @override
  String get transformsDetectorMarkdown => 'Markdown';

  @override
  String get transformsTrackingTitle => '추적 매개변수';

  @override
  String get transformsTrackingDescription => '추가로 제거하거나 항상 유지할 링크 매개변수입니다.';

  @override
  String get transformsTrackingRemoveLabel => '추가로 제거';

  @override
  String get transformsTrackingAllowLabel => '항상 유지';

  @override
  String get transformsTrackingPlaceholder => 'name 또는 name@domain 입력 후 Enter';

  @override
  String get quickAccessUnavailableTitle => '빠른 액세스 상태를 사용할 수 없음';

  @override
  String get quickAccessActionFailedTitle => '작업을 완료할 수 없음';

  @override
  String get quickAccessActionFailedMessage =>
      'Android가 요청한 화면을 열지 못했거나 변경 사항을 저장하지 못했습니다. 다시 시도하세요.';

  @override
  String get quickAccessKeyboardTitle => '클립 키보드';

  @override
  String get quickAccessKeyboardDescription => '키보드 설정에서 CopyPaste 클립을 켜세요.';

  @override
  String get quickAccessKeyboardOn => '켜짐';

  @override
  String get quickAccessKeyboardOff => '꺼짐';

  @override
  String get quickAccessOpenKeyboardSettings => '키보드 설정 열기';

  @override
  String get quickAccessKeyboardSearchDescription => 'CopyPaste 클립 키보드를 켭니다.';

  @override
  String get quickAccessKeyboardKeywords => '키보드 입력 방법 ime 패널 사용';

  @override
  String get quickAccessSwitchKeyboardTitle => '클립 키보드로 전환';

  @override
  String get quickAccessSwitchKeyboardAction => '키보드 선택';

  @override
  String get quickAccessKeyboardCurrent => '현재 키보드';

  @override
  String get quickAccessCaptureTierTitle => '수집 모드';

  @override
  String get quickAccessCaptureTierSearchDescription =>
      '다른 앱의 클립이 저장되는 방식을 확인합니다.';

  @override
  String get quickAccessCaptureTierKeywords => '수집 단계 전체 패널 수동 shizuku 모으기';

  @override
  String get quickAccessTierFull => '전체: 모든 클립을 백그라운드에서 저장';

  @override
  String get quickAccessTierAccessibility => '접근성: 감지한 복사를 앱과 함께 저장';

  @override
  String get quickAccessTierPanelCollecting => '클립 키보드: 선택된 동안 모든 클립을 저장';

  @override
  String get quickAccessTierPanelCatchUp => '클립 키보드: 열 때 클립보드를 저장';

  @override
  String get quickAccessTierManual => '수동: 앱, 타일, 위젯 또는 공유에서 저장';

  @override
  String get quickAccessTierPaused => '수집 일시중지됨';

  @override
  String get quickAccessAutoReturnTitle => '삽입 후 이전 키보드로 돌아가기';

  @override
  String get quickAccessAutoReturnDescription => '클립 하나를 삽입하면 이전 키보드로 돌아갑니다.';

  @override
  String get quickAccessAutoReturnKeywords => '돌아가기 이전 키보드 자동 삽입';

  @override
  String get quickAccessFocusSearchTitle => '클립 키보드를 열 때 검색에 포커스';

  @override
  String get quickAccessTilesTitle => '빠른 설정 타일';

  @override
  String get quickAccessTilesSearchDescription =>
      '클립보드 저장 및 클립보드 수집 타일을 추가합니다.';

  @override
  String get quickAccessTilesKeywords => '빠른 설정 타일 알림창 저장 일시중지';

  @override
  String get quickAccessTileInstructions =>
      '아래로 두 번 스와이프하고 수정을 탭한 뒤 CopyPaste 타일을 추가하세요.';

  @override
  String get quickAccessSaveTileTitle => '클립보드 저장 타일';

  @override
  String get quickAccessSaveTileDescription => '빠른 설정에서 클립보드 내용을 저장합니다.';

  @override
  String get quickAccessCaptureTileTitle => '클립보드 수집 타일';

  @override
  String get quickAccessCaptureTileDescription =>
      '빠른 설정에서 수집을 일시중지하고 다시 시작합니다.';

  @override
  String get quickAccessAddTile => '타일 추가';

  @override
  String get quickAccessTileAdded => '빠른 설정에 추가됨';

  @override
  String get quickAccessWidgetTitle => '최근 클립 위젯';

  @override
  String get quickAccessWidgetDescription => '홈 화면의 최근 클립을 탭 한 번으로 복사합니다.';

  @override
  String get quickAccessWidgetInstructions =>
      '홈 화면을 길게 누르고 위젯을 탭한 뒤 최근 클립을 추가하세요.';

  @override
  String quickAccessWidgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '위젯 $count개 추가됨',
      zero: '추가되지 않음',
    );
    return '$_temp0';
  }

  @override
  String get quickAccessAddWidget => '위젯 추가';

  @override
  String get quickAccessWidgetKeywords => '홈 화면 위젯 런처 최근';

  @override
  String get quickAccessShareTargetTitle => '공유 메뉴의 Paste Queue';

  @override
  String get quickAccessShareTargetDescription =>
      '텍스트나 이미지를 공유할 때 ‘붙여넣기 대기열에 추가’를 표시합니다.';

  @override
  String get quickAccessShareTargetKeywords =>
      '공유 메뉴 보내기 대기열 붙여넣기 paste queue 추가';

  @override
  String get snippetsClipTooLarge => '256KB를 넘어 이 클립은 읽기 전용으로 열립니다.';

  @override
  String get snippetsConcealedConfirmAction => '계속';

  @override
  String get snippetsConcealedConfirmMessage =>
      '이 기기에서는 본인 확인을 할 수 없습니다. 본인 기기에서만 계속하세요.';

  @override
  String get snippetsConcealedConfirmTitle => '본인 확인';

  @override
  String get snippetsDiscard => '버리기';

  @override
  String get snippetsEditClip => '클립 편집';

  @override
  String get snippetsFormattingNotice => '저장하면 서식이 제거됩니다.';

  @override
  String get snippetsNewText => '새 텍스트';

  @override
  String get snippetsReplaceOriginal => '원본 바꾸기';

  @override
  String get snippetsReplaceOriginalHint => '저장 후 원본 클립을 삭제합니다.';

  @override
  String get snippetsSaveFailed => '저장할 수 없습니다';

  @override
  String get snippetsUnsavedMessage => '닫기 전에 변경 사항을 저장할까요?';

  @override
  String get snippetsUnsavedTitle => '저장되지 않은 변경 사항';

  @override
  String get quickPasteTabQueue => '대기열';

  @override
  String get quickPasteMaskedMode => '암호 필드: 미리 보기가 숨겨집니다';

  @override
  String quickPasteMaskedItem(String kind) {
    return '숨김: $kind';
  }

  @override
  String get quickPasteUnlockSecrets => '비밀 클립 잠금 해제';

  @override
  String quickPasteSelectedClip(
    int position,
    int count,
    String kind,
    String preview,
  ) {
    return '$count개 중 $position번째, $kind, $preview';
  }

  @override
  String quickPasteSelectedClipFromApp(
    int position,
    int count,
    String kind,
    String app,
    String preview,
  ) {
    return '$count개 중 $position번째, $app의 $kind, $preview';
  }

  @override
  String quickPasteResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '결과 $count개',
      zero: '결과 없음',
    );
    return '$_temp0';
  }

  @override
  String quickPasteResultCountMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '결과 $count개 이상',
    );
    return '$_temp0';
  }

  @override
  String get quickPasteAutoPasteNeedsAccessibility =>
      '손쉬운 사용 권한이 꺼져 있어 Enter는 복사만 합니다';

  @override
  String get quickPasteAutoPasteNeedsKeyboard => '키보드 제어가 꺼져 있어 Enter는 복사만 합니다';

  @override
  String get quickPasteEnableAutoPaste => '자동 붙여넣기 켜기';

  @override
  String quickPastePastingWith(String name) {
    return '붙여넣기 변환: $name';
  }

  @override
  String quickPastePasteOriginalHint(String shortcut) {
    return '$shortcut: 원본 붙여넣기';
  }

  @override
  String get quickPasteDefaultSkipped => '기본 변환을 건너뜀';

  @override
  String get quickPasteDefaultSkippedMessage => '대신 원본을 사용했습니다.';

  @override
  String get rulesLoadFailed => '콘텐츠 규칙을 불러올 수 없습니다.';

  @override
  String get rulesNewRule => '새 규칙';

  @override
  String get rulesEditRule => '규칙 편집';

  @override
  String get rulesUntitled => '이름 없는 규칙';

  @override
  String get rulesBuiltinCredentials => '감지된 자격 증명';

  @override
  String get rulesBuiltinPaymentCards => '카드 번호';

  @override
  String get rulesBuiltinCredentialsExpiry => '감지된 자격 증명 삭제';

  @override
  String get rulesPrivacyDefaultsTitle => '개인정보 보호 기본값';

  @override
  String get rulesPrivacyDefaultsDescription => '개인정보 보호 설정은 모든 규칙보다 먼저 적용됩니다.';

  @override
  String get rulesPrivacyDefaultsKeywords =>
      '개인정보 숨김 임시 제외 앱 기본 제공 자격 증명 비밀번호 카드';

  @override
  String get rulesOpenPrivacy => '개인정보 보호 열기';

  @override
  String get rulesMyRulesTitle => '내 규칙';

  @override
  String get rulesMyRulesDescription => '새 클립에 순서대로 실행됩니다.';

  @override
  String get rulesMyRulesKeywords => '규칙 자동화 태그 건너뛰기 비밀 만료 삭제 패턴 정규식';

  @override
  String get rulesEmptyTitle => '아직 규칙이 없습니다';

  @override
  String get rulesDeletedTitle => '최근 삭제됨';

  @override
  String get rulesDeletedDescription => '30일 이내에 복원할 수 있습니다.';

  @override
  String rulesDeletedAt(String time) {
    return '삭제됨: $time';
  }

  @override
  String get rulesRestore => '복원';

  @override
  String get rulesDeletedToast => '규칙이 삭제됨';

  @override
  String get rulesDeletedToastMessage => '30일 동안 복원할 수 있습니다.';

  @override
  String get rulesUndo => '실행 취소';

  @override
  String rulesConflictMessage(String rule, String device) {
    return '$device에서 동시에 수정한 “$rule”이(가) 최신 수정으로 대체되었습니다.';
  }

  @override
  String get rulesAnotherDevice => '다른 기기';

  @override
  String get rulesRestoreConflict => '해당 버전 사용';

  @override
  String get rulesSkipLogTitle => '최근 건너뜀';

  @override
  String get rulesSkipLogDescription => '이 기기에서 규칙 때문에 저장되지 않은 클립입니다.';

  @override
  String get rulesSkipLogKeywords => '건너뜀 무시 저장 안 됨 기록';

  @override
  String get rulesSkipLogShow => '보기';

  @override
  String get rulesSkipLogEmpty => '건너뛴 클립이 없습니다.';

  @override
  String get rulesUnknownApp => '알 수 없는 앱';

  @override
  String get rulesMatchesEverything => '모든 클립';

  @override
  String rulesSummary(String conditions, String actions) {
    return '$conditions → $actions';
  }

  @override
  String rulesSummaryStop(String summary) {
    return '$summary, 그 후 중지';
  }

  @override
  String rulesConditionJoin(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': ' 또는 ',
      'other': ' 그리고 ',
    });
    return '$_temp0';
  }

  @override
  String rulesConditionSummary(
    String attribute,
    String operator,
    String value,
  ) {
    return '$attribute $operator $value';
  }

  @override
  String rulesActionSummary(String action, String value) {
    return '$action: $value';
  }

  @override
  String rulesRunsOn(String devices) {
    return '실행 기기: $devices';
  }

  @override
  String rulesNewFromDevice(String device) {
    return '$device에서 새로 추가';
  }

  @override
  String get rulesNeedsUpdateBadge => '업데이트 필요';

  @override
  String get rulesUpdateRequired => '이 규칙을 실행하려면 CopyPaste를 업데이트하세요.';

  @override
  String get rulesErrorBadge => '오류';

  @override
  String rulesErrorHint(String problem) {
    return '$problem 수정될 때까지 일치 항목은 비밀로 저장됩니다.';
  }

  @override
  String get rulesReorder => '끌어서 순서 변경';

  @override
  String get rulesMoreActions => '추가 작업';

  @override
  String get rulesEdit => '편집';

  @override
  String rulesMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '위로 이동',
      'down': '아래로 이동',
      'top': '맨 위로 이동',
      'other': '맨 아래로 이동',
    });
    return '$_temp0';
  }

  @override
  String get rulesApplyToItems => '기존 클립에 적용…';

  @override
  String get rulesResetBuiltin => '기본값으로 재설정';

  @override
  String get rulesNameLabel => '이름';

  @override
  String get rulesNamePlaceholder => '예: 업무 링크';

  @override
  String get rulesWhenTitle => '조건';

  @override
  String rulesMatchMode(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': '하나 이상의 조건 일치',
      'other': '모든 조건 일치',
    });
    return '$_temp0';
  }

  @override
  String get rulesNoConditions => '조건 없음: 이 규칙은 모든 클립에 적용됩니다.';

  @override
  String get rulesAddCondition => '조건 추가';

  @override
  String get rulesRemoveCondition => '조건 삭제';

  @override
  String rulesConditionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'content_text': '텍스트',
      'content_type': '콘텐츠 유형',
      'detected_kind': '감지된 종류',
      'source_app': '원본 앱',
      'size': '크기',
      'privacy_marker': '개인정보 표시',
      'capture_origin': '출처',
      'other': '알 수 없는 조건',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': '포함',
      'equals': '일치',
      'starts_with': '시작',
      'ends_with': '끝남',
      'matches_regex': '패턴 일치',
      'other': '일치',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': '포함 안 함',
      'equals': '일치 안 함',
      'starts_with': '시작 안 함',
      'ends_with': '끝나지 않음',
      'matches_regex': '패턴 불일치',
      'other': '불일치',
    });
    return '$_temp0';
  }

  @override
  String rulesListOperator(String negate) {
    String _temp0 = intl.Intl.selectLogic(negate, {
      'true': '제외',
      'other': '포함',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': '미만',
      'other': '초과',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': '이상',
      'other': '이하',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'lines': '줄',
      'bytes': '바이트',
      'other': '자',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeValue(int count, String unit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count줄',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count바이트',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count자',
    );
    String _temp3 = intl.Intl.selectLogic(unit, {
      'lines': '$_temp0',
      'bytes': '$_temp1',
      'other': '$_temp2',
    });
    return '$_temp3';
  }

  @override
  String rulesContentKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'plain_text': '일반 텍스트',
      'rich_text': '서식 있는 텍스트',
      'image': '이미지',
      'files': '파일',
      'color': '색상',
      'link': '링크',
      'other': '기타',
    });
    return '$_temp0';
  }

  @override
  String rulesDetectedKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'credential': '비밀번호 또는 비밀 정보',
      'url': '웹 주소',
      'email': '이메일 주소',
      'phone': '전화번호',
      'code': '코드',
      'color': '색상 값',
      'json': 'JSON',
      'file_path': '파일 경로',
      'number': '숫자',
      'one_time_code': '일회용 코드',
      'payment_card': '카드 번호',
      'other': '기타',
    });
    return '$_temp0';
  }

  @override
  String rulesPrivacyMarker(String marker) {
    String _temp0 = intl.Intl.selectLogic(marker, {
      'concealed': '숨김',
      'transient': '임시',
      'auto_generated': '자동 생성',
      'excluded_from_history': '기록에서 제외',
      'other': '기타',
    });
    return '$_temp0';
  }

  @override
  String rulesCaptureOrigin(String origin) {
    String _temp0 = intl.Intl.selectLogic(origin, {
      'local_copy': '이 기기에서 복사',
      'received': '다른 기기에서 받음',
      'created_in_app': 'CopyPaste에서 생성',
      'other': '기타',
    });
    return '$_temp0';
  }

  @override
  String get rulesValuePlaceholder => '찾을 텍스트';

  @override
  String get rulesPatternPlaceholder => '패턴(예: ^ticket-[0-9]+)';

  @override
  String get rulesPatternHint => '전방 탐색, 후방 탐색, 역참조는 지원되지 않습니다.';

  @override
  String get rulesCaseSensitive => '대/소문자 구분';

  @override
  String get rulesUnknownConditionNotice => '이 조건은 최신 버전의 CopyPaste에서 만들어졌습니다.';

  @override
  String get rulesSourceAppNotice => 'Android에서는 키보드나 접근성으로 수집한 클립만 일치합니다.';

  @override
  String get rulesPrivacyMarkerNotice => '모든 시스템이 모든 표시를 제공하지는 않습니다.';

  @override
  String get rulesThenTitle => '동작';

  @override
  String get rulesNoActions => '동작을 하나 이상 추가하세요.';

  @override
  String get rulesAddAction => '동작 추가';

  @override
  String get rulesRemoveAction => '동작 삭제';

  @override
  String rulesActionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'dont_save': '저장 안 함',
      'mark_secret': '비밀로 표시',
      'hide_from_integrations': '연동에서 숨기기',
      'delete_after': '다음 시간 후 삭제',
      'add_tags': '태그 추가',
      'transform': '변환',
      'other': '알 수 없는 동작',
    });
    return '$_temp0';
  }

  @override
  String rulesActionBlock(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'dont_save_alone': '“저장 안 함”은 다른 동작과 함께 사용할 수 없습니다.',
      'present': '이 규칙에 이미 이 동작이 있습니다.',
      'other': '규칙에는 동작을 최대 8개까지 추가할 수 있습니다.',
    });
    return '$_temp0';
  }

  @override
  String get rulesUnknownActionNotice => '이 동작은 최신 버전의 CopyPaste에서 만들어졌습니다.';

  @override
  String get rulesDontSaveWarning => '일치하는 클립은 저장, 색인, 동기화되지 않습니다.';

  @override
  String rulesMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count분',
    );
    return '$_temp0';
  }

  @override
  String rulesHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count시간',
    );
    return '$_temp0';
  }

  @override
  String rulesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일',
    );
    return '$_temp0';
  }

  @override
  String get rulesClearClipboardAtExpiry => '클립보드에 이 클립이 남아 있으면 함께 지웁니다.';

  @override
  String get rulesNoTags => '기록에서 태그를 만들면 여기에서 사용할 수 있습니다.';

  @override
  String get rulesNoTransforms => '사용할 수 있는 변환이 없습니다.';

  @override
  String get rulesReplaceClipboard => '클립보드도 결과로 바꾸기';

  @override
  String get rulesOptionsTitle => '옵션';

  @override
  String get rulesEnabledSwitch => '사용';

  @override
  String get rulesStopProcessing => '이 규칙이 일치하면 이후 규칙 처리 중지';

  @override
  String get rulesRunsOnLabel => '실행 기기';

  @override
  String get rulesAllDevices => '모든 기기';

  @override
  String get rulesChosenDevices => '선택한 기기';

  @override
  String get rulesTestTitle => '테스트';

  @override
  String get rulesSamplePlaceholder => '샘플 텍스트를 붙여넣거나 입력';

  @override
  String get rulesTestFullSet => '모든 규칙과 함께 테스트';

  @override
  String get rulesRunTest => '테스트 실행';

  @override
  String get rulesTestFailed => '테스트를 실행할 수 없습니다.';

  @override
  String get rulesPreviewHistory => '기록으로 미리 보기';

  @override
  String get rulesSaveFailed => '규칙을 저장할 수 없습니다.';

  @override
  String get rulesReadOnlyNotice =>
      '최신 버전의 CopyPaste로 만든 규칙입니다. 편집하거나 실행하려면 업데이트하세요.';

  @override
  String rulesProblem(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'invalid_definition': '규칙을 읽을 수 없습니다.',
      'unsupported_schema': '이 규칙에는 최신 버전의 CopyPaste가 필요합니다.',
      'unknown_condition_type': '이 조건에는 최신 버전의 CopyPaste가 필요합니다.',
      'unknown_action_type': '이 동작에는 최신 버전의 CopyPaste가 필요합니다.',
      'too_many_conditions': '규칙에는 조건을 최대 20개까지 추가할 수 있습니다.',
      'too_many_actions': '규칙에는 동작을 최대 8개까지 추가할 수 있습니다.',
      'too_many_rules': '처음 200개의 규칙만 실행됩니다.',
      'no_actions': '동작을 하나 이상 추가하세요.',
      'conflicting_actions': '“저장 안 함”은 다른 동작과 함께 사용할 수 없습니다.',
      'duplicate_action': '각 동작은 한 번만 사용할 수 있습니다.',
      'empty_value': '값을 입력하세요.',
      'empty_list': '값을 하나 이상 선택하세요.',
      'too_many_values': '값은 최대 64개까지 선택할 수 있습니다.',
      'invalid_value': '유효하지 않은 값입니다.',
      'pattern_too_long': '패턴은 최대 2,000자까지 입력할 수 있습니다.',
      'unsupported_look_around':
          '전방 탐색과 후방 탐색은 지원되지 않습니다. 대신 “모든 조건 일치”로 두 조건을 사용하세요.',
      'unsupported_backreference': '역참조는 지원되지 않습니다.',
      'pattern_too_large': '패턴이 너무 복잡합니다. 반복을 단순하게 바꾸세요.',
      'invalid_pattern': '유효하지 않은 패턴입니다.',
      'invalid_duration': '1분에서 90일 사이의 기간을 선택하세요.',
      'invalid_tags': '태그를 하나 이상 선택하세요.',
      'invalid_transform': '변환을 선택하세요.',
      'other': '이 규칙에 문제가 있습니다.',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceLine(String label, String result) {
    return '$label: $result';
  }

  @override
  String rulesTraceResult(String result) {
    String _temp0 = intl.Intl.selectLogic(result, {
      'matched': '일치',
      'not_matched': '불일치',
      'unknown': '알 수 없음',
      'skipped': '실행 안 됨',
      'other': '오류',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceCondition(int number) {
    return '조건 $number';
  }

  @override
  String get rulesTraceNoRules => '평가된 규칙이 없습니다.';

  @override
  String get rulesTraceStopped => '이후 규칙은 실행되지 않았습니다.';

  @override
  String get rulesTraceUnknownReason => '이 클립에서는 알 수 없으므로 일치하지 않습니다.';

  @override
  String get rulesTraceRuleError => '이 규칙을 실행하지 못해 일치 항목이 비밀로 저장됩니다.';

  @override
  String get rulesTraceOutcomeTitle => '결과';

  @override
  String get rulesTraceNoEffect => '이 클립을 변경하는 규칙이 없습니다.';

  @override
  String get rulesTraceSkipped => '저장 안 됨';

  @override
  String get rulesTraceSecret => '비밀로 저장';

  @override
  String get rulesTraceHidden => '연동에서 숨김';

  @override
  String rulesTraceExpires(String duration) {
    return '$duration 후 삭제';
  }

  @override
  String rulesTraceTags(String tags) {
    return '태그: $tags';
  }

  @override
  String rulesTraceTransforms(String names) {
    return '변환: $names';
  }

  @override
  String get rulesTraceOutput => '변환된 텍스트';

  @override
  String get rulesTraceMatches => '일치한 텍스트';

  @override
  String get rulesPreviewTitle => '기존 클립에 적용';

  @override
  String rulesPreviewRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '최근 클립 $count개를 확인하는 중…',
    );
    return '$_temp0';
  }

  @override
  String get rulesPreviewNone => '이 규칙과 일치하는 최근 클립이 없습니다.';

  @override
  String rulesPreviewMatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개 일치',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개가 삭제됨',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewSecret(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개가 비밀로 표시됨',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개가 연동에서 숨겨짐',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개에 삭제 시간이 설정됨',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개에 태그가 지정됨',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTruncated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '최근 클립 $count개만 확인했습니다.',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewMore(int count) {
    return '외 $count개';
  }

  @override
  String get rulesPreviewNote => '적용하기 전에는 아무것도 바뀌지 않습니다.';

  @override
  String get rulesSecretItem => '비밀 클립';

  @override
  String get rulesPreviewCancelled => '미리 보기를 중지했습니다. 변경된 내용은 없습니다.';

  @override
  String get rulesPreviewFailed => '미리 보기를 실행할 수 없습니다.';

  @override
  String rulesApplyDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 삭제할까요?',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyDeleteMessage =>
      '일치하는 클립이 모든 기기에서 삭제됩니다. 실행 취소할 수 없습니다.';

  @override
  String get rulesApplyDeleteConfirm => '삭제 후 적용';

  @override
  String rulesApplyProgress(int done, int total) {
    return '적용 중: $done/$total';
  }

  @override
  String rulesApplyChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개 변경됨',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개 삭제됨',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 변경하지 못했습니다',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyCancelled => '중지했습니다. 지금까지의 변경 사항은 유지됩니다.';

  @override
  String get historyActionEdit => '편집';

  @override
  String get historyActionAddToQueue => 'Paste Queue에 추가';

  @override
  String get historyActionSendTo => '보내기…';

  @override
  String get historySendDialogTitle => '기기로 보내기';

  @override
  String get historySendDescription => '자동 동기화가 일시 중지되어 있어도 지금 보냅니다.';

  @override
  String get historySendNoDevices => '아직 동기화된 페어링 기기가 없습니다.';

  @override
  String get historySendAction => '보내기';

  @override
  String get historySentTitle => '보냄';

  @override
  String get historySendFailedTitle => '보내지 못함';

  @override
  String historySendBlocked(String device) {
    return '$device의 동기화 설정에서 이 클립을 허용하지 않습니다.';
  }

  @override
  String historySendFailed(String device) {
    return '$device이(가) 클립을 받지 못했습니다. 온라인인지 확인한 후 다시 시도하세요.';
  }

  @override
  String get historySendUnavailable => '지금은 보낼 수 없습니다.';

  @override
  String get historyActionTransform => '변환…';

  @override
  String get historyActionExplain => '이 클립이 여기 있는 이유';

  @override
  String get historyActionKeep => '유지';

  @override
  String get historyActionHideFromIntegrations => '연동에서 숨기기';

  @override
  String get historyActionShowToIntegrations => '연동에 표시';

  @override
  String get historyNewClip => '새 클립';

  @override
  String get historySavedTitle => '저장됨';

  @override
  String get historyEditSaved => '편집한 텍스트가 기록 맨 위에 새 클립으로 추가되었습니다.';

  @override
  String historyQueueAddedInOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 대기열에 추가했습니다.',
    );
    return '$_temp0';
  }

  @override
  String get historyQueueAddFailed => 'Paste Queue에 추가할 수 없습니다. 켜져 있는지 확인하세요.';

  @override
  String get historyKeepFailed => '이 클립을 유지할 수 없습니다.';

  @override
  String get historyIntegrationsFailed => '연동에 보이는 항목을 변경할 수 없습니다.';

  @override
  String get historyExplainFailed => '설명을 불러올 수 없습니다.';

  @override
  String get historyDeletesSoon => '1분 이내에 삭제';

  @override
  String historyDeletesInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count분 후 삭제',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count시간 후 삭제',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일 후 삭제',
    );
    return '$_temp0';
  }

  @override
  String get historyProvenanceManual => '직접 입력';

  @override
  String get historyProvenanceEdited => '편집됨';

  @override
  String get historyProvenanceTransformed => '변환됨';

  @override
  String get historyProvenanceModule => '모듈';

  @override
  String historyRuleTag(String name) {
    return '$name(자동)';
  }

  @override
  String get historyMetadataExpiry => '삭제';

  @override
  String get historyMetadataRuleTags => '자동 태그';

  @override
  String modulesEnableTitle(String module) {
    return '$module을(를) 켜시겠습니까?';
  }

  @override
  String get modulesEnableAccess => '이 모듈이 할 수 있는 작업:';

  @override
  String modulesCapability(String capability) {
    String _temp0 = intl.Intl.selectLogic(capability, {
      'history_read': '클립보드 기록 읽기',
      'clipboard_write': '클립보드에 복사',
      'library_write': '스니펫 저장 및 클립 고정',
      'snippets': '스니펫 읽기',
      'synced_records': '기기 간 데이터 동기화',
      'local_state': '이 기기에 데이터 보관',
      'prompts': '작업 확인 요청',
      'endpoints': '로컬 앱의 연결 수락',
      'clipboard_read': '클립보드의 텍스트 읽기',
      'other': 'CopyPaste 서비스 사용',
    });
    return '$_temp0';
  }

  @override
  String modulesPromptFrom(String module) {
    return '$module에서';
  }

  @override
  String get modulesUnknownModule => '알 수 없는 모듈';

  @override
  String get modulesPromptAnswerFailed => '응답을 보내지 못했습니다.';

  @override
  String get modulesPromptNotificationBody => 'CopyPaste를 열어 응답하세요.';

  @override
  String get clientApprovalTitle => '다른 앱의 이 요청을 허용할까요?';

  @override
  String clientApprovalImportFile(String file) {
    return '$file을(를) 기록으로 가져옵니다.';
  }

  @override
  String get clientApprovalDeleteAll => '고정되지 않은 클립을 모두 삭제합니다.';

  @override
  String clientApprovalBackup(String file) {
    return '기록 백업을 $file(으)로 저장합니다.';
  }

  @override
  String clientApprovalRestore(String file) {
    return '기록을 백업 $file(으)로 바꿉니다.';
  }

  @override
  String clientApprovalSendClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '클립 $count개를 페어링된 기기로 보냅니다.',
    );
    return '$_temp0';
  }

  @override
  String clientApprovalRestoreAdd(String file) {
    return '백업 $file의 항목을 기록에 추가합니다.';
  }

  @override
  String clientApprovalImportHistory(String app) {
    return '$app의 클립보드 기록을 가져옵니다.';
  }

  @override
  String get clientApprovalHint => '터미널 등에서 직접 시작한 경우에만 허용하세요.';

  @override
  String get clientApprovalAllow => '허용';

  @override
  String get clientApprovalDeny => '허용 안 함';

  @override
  String get modulesUnknownDevice => '알 수 없는 기기';

  @override
  String get modulesChooseDevices => '기기 선택';

  @override
  String get modulesAddApp => '앱 추가';

  @override
  String modulesRemoveApp(String app) {
    return '$app 제거';
  }

  @override
  String get modulesNoApps => '선택한 앱 없음';

  @override
  String get settingsSectionDiagnostics => '진단';

  @override
  String get settingsSectionDiagnosticsSummary =>
      '문제 해결용 로그입니다. 클립보드 내용은 기록되지 않습니다.';

  @override
  String get diagnosticsSearchPlaceholder => '로그 검색';

  @override
  String get diagnosticsAllLevels => '모든 수준';

  @override
  String get diagnosticsAllProcesses => '모든 프로세스';

  @override
  String get diagnosticsLevelError => '오류';

  @override
  String get diagnosticsLevelWarning => '경고';

  @override
  String get diagnosticsLevelInfo => '정보';

  @override
  String get diagnosticsLevelDebug => '디버그';

  @override
  String get diagnosticsLevelTrace => '추적';

  @override
  String get diagnosticsProcessApp => '앱';

  @override
  String get diagnosticsProcessDaemon => '백그라운드 서비스';

  @override
  String get diagnosticsRefresh => '새로 고침';

  @override
  String get diagnosticsExport => '내보내기';

  @override
  String get diagnosticsExportFileType => '텍스트 파일';

  @override
  String get diagnosticsExported => '진단을 내보냈습니다';

  @override
  String get diagnosticsExportFailed => '내보내기 실패';

  @override
  String get diagnosticsExportFailedMessage => '로그 파일을 저장할 수 없습니다.';

  @override
  String get diagnosticsLoadFailed => '로그를 불러올 수 없습니다';

  @override
  String get diagnosticsEmpty => '로그 항목 없음';

  @override
  String get diagnosticsLogLevelTitle => '로그 수준';

  @override
  String get diagnosticsLogLevelDescription => '이 기기에서 기록하는 세부 정보의 양입니다.';

  @override
  String get diagnosticsRecentProblemsTitle => '최근 문제';

  @override
  String get diagnosticsRecentProblemsDescription =>
      'CopyPaste 시작 이후의 오류(최신순).';

  @override
  String get diagnosticsRecentProblemsEmpty => 'CopyPaste 시작 이후 문제 없음';

  @override
  String get diagnosticsTooLargeTitle => '너무 커서 저장되지 않은 복사';

  @override
  String get diagnosticsTooLargeDescription => '마지막 시작 이후 크기 제한으로 거부된 수입니다.';

  @override
  String get onboardingAndroidCaptureMethod => '감지 방법';

  @override
  String get onboardingAndroidLogTrigger => '시스템 로그(권장)';

  @override
  String get onboardingAndroidLogTriggerDescription =>
      '즉시 동작하며 추가 배터리 소모가 없습니다. Shizuku 또는 ADB 접근 권한이 한 번 필요합니다.';

  @override
  String get onboardingAndroidPolling => '폴링';

  @override
  String get onboardingAndroidPollingDescription =>
      '화면이 켜져 있는 동안 매초 확인합니다. 오버레이 권한만 필요하지만 배터리를 더 사용합니다.';

  @override
  String get onboardingAndroidOverlay => '다른 앱 위에 표시';

  @override
  String get onboardingAndroidOverlayDescription =>
      '보이지 않는 1픽셀 창이 클립보드를 읽도록 합니다.';

  @override
  String get onboardingAndroidLogAccess => '로그 액세스';

  @override
  String get onboardingAndroidLogAccessAsking => 'Android가 물으면 일회성 액세스를 허용하세요';

  @override
  String get onboardingAndroidLogAccessDenied => '거부됨. 대신 오버레이 확인으로 캡처합니다.';

  @override
  String get onboardingAndroidRestrictedSettings => '스위치가 회색인가요?';

  @override
  String get onboardingAndroidRestrictedSettingsDescription =>
      '앱 정보 → ⋮ → 제한된 설정 허용';

  @override
  String get onboardingAndroidAppInfo => '앱 정보';

  @override
  String get onboardingAndroidAppInfoFailed => '앱 정보를 열 수 없습니다.';

  @override
  String get onboardingAndroidScreenshotAccessFailed => '사진 액세스를 요청할 수 없습니다.';

  @override
  String get onboardingAndroidOverlaySettingsFailed => '오버레이 설정을 열 수 없습니다.';

  @override
  String get onboardingAndroidAccessibility => '접근성(CopyPaste Access)';

  @override
  String get onboardingAndroidAccessibilityDescription =>
      'ADB나 폴링 없이 감지한 복사를 해당 앱과 함께 저장합니다.';

  @override
  String get onboardingAndroidAccessApp => 'CopyPaste Access';

  @override
  String get onboardingAndroidAccessAppDescription => '접근성을 사용하는 유일한 별도 앱';

  @override
  String get onboardingAndroidAccessRestricted => '제한된 설정 허용';

  @override
  String get onboardingAndroidAccessRestrictedDescription =>
      '차단된 경우: 앱 정보 → ⋮ → 제한된 설정 허용';

  @override
  String get onboardingAndroidAccessService => 'CopyPaste Access 켜기';

  @override
  String get onboardingAndroidAccessServiceDescription => '접근성 설정에서 찾을 수 있습니다.';

  @override
  String get onboardingAndroidAccessTurnOn => '켜기';

  @override
  String get onboardingAndroidAccessLimits =>
      '앞에 있는 앱과 복사 탭을 감지하며 일부 복사는 놓칠 수 있습니다.';

  @override
  String get onboardingAndroidAccessDisclosureTitle =>
      'CopyPaste Access가 읽는 정보';

  @override
  String get onboardingAndroidAccessDisclosureApp => '앞에 있는 앱.';

  @override
  String get onboardingAndroidAccessDisclosureLabels =>
      '복사를 알아보기 위해 탭한 버튼의 레이블.';

  @override
  String get onboardingAndroidAccessDisclosureNotices =>
      'Android와 앱의 ‘복사됨’ 알림.';

  @override
  String get onboardingAndroidAccessDisclosureNothingElse =>
      '화면의 다른 내용은 읽지 않으며 아무것도 저장하지 않습니다.';

  @override
  String get onboardingAndroidAccessDisclosureDevice =>
      '클립은 사용자가 설정한 동기화를 제외하고 이 기기에만 남습니다.';

  @override
  String get onboardingAndroidAccessDownloadFailed =>
      'CopyPaste Access 다운로드를 열 수 없습니다.';

  @override
  String get onboardingAndroidAccessSettingsFailed => '설정을 열 수 없습니다.';

  @override
  String get settingsBackgroundSyncTitle => '백그라운드 동기화';

  @override
  String get settingsBackgroundSyncDescription =>
      '앱을 닫아도 계속 동기화합니다. 알림이 표시됩니다.';

  @override
  String get settingsBackgroundSyncKeywords =>
      '백그라운드 상시 서비스 알림 배터리 keep alive persistent service notification battery';

  @override
  String get settingsBackgroundSyncStoppedTitle => '백그라운드 동기화가 실행되고 있지 않습니다';

  @override
  String get settingsBackgroundSyncStoppedMessage =>
      'Android가 동기화를 유지하도록 알림을 허용하세요.';

  @override
  String get settingsBackgroundSyncResume => '동기화 다시 시작';

  @override
  String get quickAccessSendShortcutTitle => '\'클립보드 보내기\' 바로가기';

  @override
  String get quickAccessSendShortcutDescription => '현재 클립보드를 저장하고 내 기기로 보냅니다.';

  @override
  String get quickAccessTransformShortcutTitle => '\'클립보드 변환\' 바로가기';

  @override
  String get quickAccessTransformShortcutDescription => '현재 클립보드의 변환을 엽니다.';

  @override
  String get quickAccessAddToHomeScreen => '홈 화면에 추가';

  @override
  String get quickAccessShortcutKeywords =>
      '바로가기 홈 화면 런처 아이콘 shortcut home screen launcher icon';

  @override
  String fileSetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '파일 $count개',
    );
    return '$_temp0';
  }

  @override
  String get fileSetShowFolder => '폴더 보기';

  @override
  String get transfersResume => '이어받기';

  @override
  String get settingsStartInBackgroundTitle => '백그라운드에서 시작';

  @override
  String get settingsStartInBackgroundDescription => '로그인 시 창을 열지 않습니다.';

  @override
  String get settingsWindowGlassTitle => '유리 효과';

  @override
  String get settingsWindowGlassDescription =>
      '시스템이 허용하면 창 뒤의 데스크톱을 흐리게 표시합니다.';

  @override
  String get settingsRestoreClipboardTitle => '시작 시 클립보드 복원';

  @override
  String get settingsRestoreClipboardDescription =>
      '최신 클립이 비밀이 아니면 비어 있는 클립보드에 다시 넣습니다.';

  @override
  String get settingsStorageUsageTitle => '저장 공간 사용량';

  @override
  String get settingsStorageUsageDescription => '이 기기에서 CopyPaste가 사용하는 공간입니다.';

  @override
  String get settingsStorageUsageUnavailable => '저장 공간 사용량을 읽을 수 없습니다.';

  @override
  String get settingsStorageHistory => '기록';

  @override
  String get settingsStorageFiles => '파일';

  @override
  String get settingsStorageCaches => '캐시';

  @override
  String get settingsStorageUpgradeBackups => '업그레이드 백업';

  @override
  String get settingsStorageOther => '로그, 모듈 및 설정';

  @override
  String get settingsStorageTotal => '합계';

  @override
  String get settingsClearCacheTitle => '캐시 지우기';

  @override
  String get settingsClearCacheDescription => '미리보기와 임시 파일을 삭제합니다. 기록은 유지됩니다.';

  @override
  String get settingsClearCacheAction => '지우기';

  @override
  String get settingsClearCacheDoneTitle => '캐시를 지웠습니다';

  @override
  String get settingsClearCacheDoneMessage => '미리보기는 필요할 때 다시 만들어집니다.';

  @override
  String get settingsClearCacheFailed => '캐시를 지울 수 없습니다.';

  @override
  String get settingsDataFolderTitle => '데이터 폴더';

  @override
  String get settingsDataFolderDescription => '기록, 백업, 모듈이 저장된 위치를 엽니다.';

  @override
  String get settingsLogsFolderTitle => '로그 폴더';

  @override
  String get settingsOpenFolderAction => '열기';

  @override
  String get settingsOpenFolderFailed => '폴더를 열 수 없습니다.';

  @override
  String get settingsConfirmDeleteTitle => '삭제 전에 확인';

  @override
  String get settingsConfirmDeleteDescription =>
      '클립 하나를 삭제하기 전에 묻습니다. 여러 개 삭제는 항상 묻습니다.';

  @override
  String get settingsUpgradeBackupsTitle => '업그레이드 백업';

  @override
  String get settingsUpgradeBackupsDescription =>
      '데이터 업그레이드 전에 만든 암호화 백업입니다. 최근 5개를 보관합니다.';

  @override
  String get settingsUpgradeBackupsEmpty => '아직 업그레이드 백업이 없습니다.';

  @override
  String settingsUpgradeBackupEntry(String date, String size) {
    return '$date · $size';
  }

  @override
  String get settingsUpgradeBackupRestoreAction => '복원';

  @override
  String get settingsUpgradeBackupRestoreTitle => '이 백업을 복원할까요?';

  @override
  String settingsUpgradeBackupRestoreMessage(String date) {
    return '기록이 $date에 만든 사본으로 바뀝니다. 그 이후 추가된 클립은 삭제됩니다.';
  }

  @override
  String get settingsDownloadUpdatesTitle => '백그라운드에서 업데이트 다운로드';

  @override
  String get settingsDownloadUpdatesDescription =>
      '업데이트를 미리 받아 검증해 바로 설치할 수 있게 합니다.';

  @override
  String get settingsWhatsNewTitle => '새로운 기능';

  @override
  String get settingsWhatsNewDescription => '이 버전의 릴리스 노트';

  @override
  String get settingsDocumentationTitle => '문서';

  @override
  String get settingsDocumentationDescription => '가이드와 자주 묻는 질문에 대한 답변';

  @override
  String get settingsReportProblemTitle => '문제 신고';

  @override
  String get settingsReportProblemDescription =>
      '미리 채워진 GitHub 이슈를 엽니다. 추가할 내용은 직접 선택합니다';

  @override
  String get settingsOpenPageAction => '열기';

  @override
  String get settingsReportProblemAction => '신고';

  @override
  String get settingsHelpKeywords =>
      '도움말 피드백 버그 변경사항 help feedback bug issue changelog github';

  @override
  String get settingsPageOpenFailed => '브라우저에서 페이지를 열 수 없습니다.';

  @override
  String settingsUpdateDownloadedReady(String available) {
    return 'CopyPaste $available을(를) 다운로드했으며 설치할 수 있습니다.';
  }

  @override
  String get devicesSpaceTitle => '내 스페이스';

  @override
  String get devicesLocalNetworkTitle => '근처 기기';

  @override
  String get devicesLocalNetworkDescription => '이 Wi-Fi에서 페어링하고 동기화하는 데 필요';

  @override
  String devicesSpaceSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '기기 $count대',
    );
    return '$_temp0';
  }

  @override
  String get devicesSpaceKeyPending => '오프라인 기기는 온라인이 되면 새 키를 받습니다.';

  @override
  String get devicesSpaceWaitingForKey => '새 키 필요';

  @override
  String get devicesNewBadge => '새 기기';

  @override
  String devicesAddedBy(String name) {
    return '$name에서 추가함';
  }

  @override
  String get devicesJoinedWithAccount => '클라우드 계정으로 참여함';

  @override
  String get devicesSpaceRemovedTitle => '스페이스 없음';

  @override
  String get devicesSpaceRemovedMessage =>
      '이 기기는 제거되었거나 스페이스에서 나갔습니다. 기록은 이 기기에 남아 있습니다.';

  @override
  String get devicesSpaceJoin => '스페이스 참여';

  @override
  String get devicesRemoveFromSpace => '스페이스에서 제거';

  @override
  String devicesRemoveDialogTitle(String device) {
    return '$device을(를) 제거할까요?';
  }

  @override
  String get devicesRemoveDialogMessage =>
      '모든 기기에서 제거되며 지금부터 동기화되는 내용은 읽을 수 없습니다.';

  @override
  String get devicesRemoveKeepPrompt => '이 기기들도 제거됩니다. 유지할 기기를 선택하세요.';

  @override
  String get devicesRemoveNewPassphrase => '새 동기화 암호 문구(예: 무작위 단어 4개)';

  @override
  String get devicesRemoveNewPassphraseHint => '제거된 기기는 암호 문구와 세션을 알고 있습니다.';

  @override
  String get devicesRemoveSignOutOthers => '다른 기기를 클라우드 계정에서 로그아웃';

  @override
  String get devicesPassphraseTooShort => '12자 이상 입력하세요.';

  @override
  String get devicesLeaveSpace => '스페이스 나가기';

  @override
  String get devicesLeaveDialogTitle => '이 스페이스에서 나갈까요?';

  @override
  String get devicesLeaveDialogMessage =>
      '다른 기기들이 이 기기를 제거합니다. 기록은 이 기기에 남아 있습니다.';

  @override
  String get devicesLeave => '나가기';

  @override
  String get onboardingSpaceTitle => '내 기기';

  @override
  String get onboardingSpaceSubtitle =>
      '내 기기 간에 클립보드를 동기화합니다. 모든 내용은 암호화된 상태로 유지됩니다.';

  @override
  String get onboardingDevicesFirstTitle => '첫 번째 기기입니다';

  @override
  String get onboardingDevicesFirstDescription => '다른 기기는 나중에 기기 화면에서 페어링하세요.';

  @override
  String get onboardingDevicesPairTitle => '다른 기기와 페어링';

  @override
  String get onboardingDevicesPairDescription => '그 기기에 이미 CopyPaste가 있습니다.';

  @override
  String get onboardingSpaceLater => '나중에';

  @override
  String get onboardingBadgeSetup => '설정';

  @override
  String get onboardingBadgeDevices => '기기';

  @override
  String get onboardingPairSkip => '나중에';

  @override
  String get onboardingPairInterruptedTitle => '페어링이 완료되지 않았습니다';

  @override
  String get onboardingPairInterruptedMessage =>
      '다시 시도하거나, 계속한 뒤 나중에 기기 화면에서 페어링하세요.';

  @override
  String get settingsSectionShortcuts => '단축키';

  @override
  String get settingsSectionShortcutsSummary =>
      '전역 키보드 단축키입니다. 사용하지 않는 단축키는 끌 수 있습니다.';

  @override
  String get shortcutsTitle => '키보드 단축키';

  @override
  String get shortcutsSettingDescription => '앱의 모든 단축키를 한 목록에서';

  @override
  String get shortcutsShowAction => '보기';

  @override
  String get shortcutsRefresh => '새로고침';

  @override
  String get shortcutsCloseOverlay => '패널 또는 페이지 닫기';

  @override
  String get shortcutsFullScreen => '전체 화면';

  @override
  String get shortcutsCloseWindow => '창 닫기';

  @override
  String get shortcutsMoveSelection => '이전 또는 다음 클립';

  @override
  String get shortcutsFirstLast => '첫 번째 또는 마지막 클립';

  @override
  String get shortcutsPage => '이전 또는 다음 페이지';

  @override
  String get shortcutsSelectAll => '모두 선택';

  @override
  String get shortcutsInvertPaste => '붙여넣기 대신 복사, 또는 그 반대';

  @override
  String get shortcutsPickClip => '클립 1~9 붙여넣기';

  @override
  String get shortcutsNextTab => '다음 또는 이전 탭';

  @override
  String get settingsShortcutEnabledLabel => '이 단축키 끄기';

  @override
  String get settingsWelcomeTourTitle => '환영 투어';

  @override
  String get settingsWelcomeTourDescription => '처음 설정을 다시 진행합니다.';

  @override
  String get settingsWelcomeTourAction => '다시 보기';

  @override
  String get modulesDetails => '세부 정보';

  @override
  String get modulesDetailsInstructions => '사용 방법';

  @override
  String get modulesDetailsFeatures => '추가 기능';

  @override
  String get modulesDetailsSearch => '로컬 모델로 의미에 맞는 클립을 찾습니다.';

  @override
  String get modulesDetailsPermissions => '권한';

  @override
  String get modulesDetailsPermissionsPending => '설치 후 표시됩니다. 모듈을 켤 때 확인합니다.';

  @override
  String get modulesDetailsNoPermissions => '권한이 필요하지 않습니다.';

  @override
  String get modulesDetailsInformation => '정보';

  @override
  String get modulesDetailsVersion => '버전';

  @override
  String get modulesDetailsSize => '크기';

  @override
  String get modulesDetailsRequirements => '요구 사항';

  @override
  String get modulesDetailsStatus => '상태';

  @override
  String get errorUnexpected => '문제가 발생했습니다. 다시 시도하세요.';

  @override
  String get errorRuntimeUnavailable =>
      'CopyPaste가 백그라운드에서 실행되고 있지 않습니다. 앱을 다시 시작하세요.';

  @override
  String get errorRuntimeStartFailed =>
      'CopyPaste 백그라운드 서비스를 시작할 수 없습니다. 앱을 다시 시작하세요.';

  @override
  String get errorRuntimeStarting => 'CopyPaste가 아직 시작 중입니다. 잠시 후 다시 시도하세요.';

  @override
  String get errorRuntimeTimeout => 'CopyPaste가 제때 응답하지 않았습니다. 다시 시도하세요.';

  @override
  String get errorRuntimeMismatch => 'CopyPaste가 업데이트되었습니다. 완료하려면 앱을 다시 시작하세요.';

  @override
  String get errorPeerUnreachable => '다른 기기에 연결할 수 없습니다. 온라인 상태인지 확인하세요.';

  @override
  String get errorPeerVersion =>
      '다른 기기의 CopyPaste 버전이 호환되지 않습니다. 두 기기를 모두 업데이트하세요.';

  @override
  String get errorRateLimited => '시도 횟수가 너무 많습니다. 잠시 후 다시 시도하세요.';

  @override
  String get errorPairingLimit => '최대 16대의 기기를 페어링할 수 있습니다. 먼저 하나를 제거하세요.';

  @override
  String devicesSyncFailedWith(String devices) {
    return '$devices와(과) 동기화하지 못했습니다.';
  }

  @override
  String get transfersUnavailableTitle => '전송 목록을 불러올 수 없습니다';

  @override
  String get historyTagsLoadFailedTitle => '태그를 불러올 수 없습니다';

  @override
  String get settingsEraseAllDataTitle => '모든 데이터 삭제';

  @override
  String get settingsEraseAllDataDescription =>
      '기록, 설정, 암호화 키를 삭제한 뒤 CopyPaste를 종료합니다.';

  @override
  String get settingsEraseAllDataAction => '모두 삭제';

  @override
  String get settingsEraseAllDataConfirmTitle => 'CopyPaste의 모든 데이터를 삭제할까요?';

  @override
  String get settingsEraseAllDataConfirmMessage =>
      '이 기기의 기록, 파일, 설정, 암호화 키가 삭제되고 CopyPaste가 종료됩니다. 페어링된 기기와 클라우드 사본은 유지됩니다. 이 작업은 되돌릴 수 없습니다.';

  @override
  String get settingsEraseAllDataFailed => 'CopyPaste 데이터 일부를 삭제하지 못했습니다.';
}
