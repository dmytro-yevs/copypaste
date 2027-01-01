// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDone => 'Done';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonTryAgain => 'Try again';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonSave => 'Save';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonBack => 'Back';

  @override
  String get commonOpenSettings => 'Open settings';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonPin => 'Pin';

  @override
  String get commonEnable => 'Enable';

  @override
  String get commonChoose => 'Choose';

  @override
  String get commonListSeparator => ', ';

  @override
  String get commonDetailSeparator => ' · ';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsLanguageDescription =>
      'Choose the language of the CopyPaste interface.';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageKeywords =>
      'language locale translation interface';

  @override
  String get settingsRuntimeLaunchAtLoginUpdateFailed =>
      'Couldn\'t update Start at login. Try again.';

  @override
  String get settingsRuntimeStartupSettingsOpenFailed =>
      'Couldn\'t open system startup settings.';

  @override
  String get settingsRuntimeRefreshFailed =>
      'Couldn\'t refresh settings. Try again.';

  @override
  String get settingsRuntimeAppAlreadyExcluded =>
      'That app is already excluded.';

  @override
  String get settingsRuntimeChangeFailed =>
      'Couldn\'t complete the requested change.';

  @override
  String get settingsRuntimeCapturePermissionsIncomplete =>
      'Clipboard capture permissions must be completed before capture can resume.';

  @override
  String get settingsRuntimeCaptureStopUnconfirmed =>
      'Clipboard capture is paused. The Android capture service did not confirm that it stopped.';

  @override
  String get settingsRuntimeNotificationPermissionRequired =>
      'Notification permission is required to enable capture notifications.';

  @override
  String get settingsRuntimeSavedSettingsUnreadable =>
      'Couldn\'t read saved settings. Protective values are active; review and save your preferences to repair them.';

  @override
  String get settingsRuntimeSettingsRecovered =>
      'CopyPaste recovered unreadable settings with protective values. Review and save your preferences to repair them.';

  @override
  String get settingsRuntimeExcludedAppIdInvalid =>
      'App identifiers must be non-empty and 256 bytes or fewer.';

  @override
  String get settingsRuntimeExcludedAppsLimit =>
      'You can exclude up to 256 apps.';

  @override
  String get settingsRuntimeAutoPasteUpdateFailed =>
      'Couldn\'t update auto-paste.';

  @override
  String get settingsRuntimeShortcutRegisterFailed =>
      'Couldn\'t register that shortcut.';

  @override
  String get settingsRuntimeShortcutPauseFailed =>
      'Couldn\'t pause the current shortcut.';

  @override
  String get settingsRuntimeShortcutRestoreFailed =>
      'Couldn\'t restore the shortcut.';

  @override
  String get settingsRuntimeQuickPasteOpenFailed =>
      'Couldn\'t open Quick Paste.';

  @override
  String get settingsRuntimeAccessibilityRequestFailed =>
      'Couldn\'t request Accessibility permission.';

  @override
  String get settingsRuntimeLinuxIntegrationRefreshFailed =>
      'Couldn\'t refresh Linux integration status.';

  @override
  String get settingsRuntimeClipboardInputNotGranted =>
      'Clipboard input permission was not granted.';

  @override
  String get settingsRuntimeClipboardInputRequestFailed =>
      'Couldn\'t request clipboard input permission.';

  @override
  String get settingsRuntimeDesktopIntegrationSetupOpenFailed =>
      'Couldn\'t open desktop integration setup.';

  @override
  String get settingsRuntimeTextHistoryFileType => 'CopyPaste text history';

  @override
  String get settingsRuntimeEncryptedBackupFileType =>
      'CopyPaste encrypted backup';

  @override
  String get settingsPortableBackupFileType => 'CopyPaste portable backup';

  @override
  String get settingsRuntimeNotificationImage => 'Image';

  @override
  String settingsRuntimeNotificationImageSize(int width, int height) {
    return 'Image · $width × $height';
  }

  @override
  String get settingsRuntimeNotificationFile => 'File';

  @override
  String get updateRestoreInstallationFailed =>
      'Couldn\'t restore the update installation.';

  @override
  String get updateLinuxAutomaticUnsupported =>
      'This Linux installation can\'t update automatically.';

  @override
  String get updateMacosPackageMissing =>
      'This release has no signed macOS update package.';

  @override
  String get updateInstalledVersionInvalid =>
      'The installed CopyPaste version is invalid.';

  @override
  String get updateCheckUnreachable =>
      'Couldn\'t reach GitHub to check for updates.';

  @override
  String get updateCheckTimedOut => 'The update check timed out.';

  @override
  String get updateCheckDeviceFailed =>
      'Couldn\'t check for updates on this device.';

  @override
  String get updateCheckFailed => 'Couldn\'t check for updates.';

  @override
  String get updateDownloadFailed => 'Couldn\'t download the update.';

  @override
  String get updateDownloadTimedOut => 'The update download timed out.';

  @override
  String get updateInstallFailed => 'Couldn\'t install the update.';

  @override
  String get updateContinueInAndroidInstaller =>
      'Continue in the Android system installer.';

  @override
  String get updateContinueInPackageManager =>
      'Continue in your system package manager.';

  @override
  String get updateInstallerStarting => 'The installer is starting.';

  @override
  String get updatePermissionRequiredAndroid =>
      'Allow CopyPaste to install apps in Android settings, then continue.';

  @override
  String get updatePermissionRequiredLinux =>
      'Authenticate in your system package manager to install this update.';

  @override
  String get updatePermissionRequired =>
      'Allow CopyPaste to install this update, then continue.';

  @override
  String get updateRestartRequired =>
      'The update is installed. Restart CopyPaste to use it.';

  @override
  String get updateRestarting => 'Restarting CopyPaste.';

  @override
  String get updateRestartFailed => 'Couldn\'t restart CopyPaste. Try again.';

  @override
  String get updateReleasePageOpenFailed => 'Couldn\'t open the release page.';

  @override
  String get updatePackageInvalid =>
      'The downloaded update is not a valid CopyPaste package.';

  @override
  String get updateSignatureInvalid =>
      'The downloaded update has an invalid signature.';

  @override
  String get updateDowngradeRefused =>
      'The downloaded package is not newer than this version.';

  @override
  String get updateHomebrewRequired =>
      'Install CopyPaste with Homebrew to update it here.';

  @override
  String get updateInstallationCancelled =>
      'The update installation was cancelled.';

  @override
  String get updateInstallationBlocked =>
      'Device protection (Play Protect, Auto Blocker) blocked this update. Allow it there, then check again.';

  @override
  String get updateAutoBlockerBlocked =>
      'Samsung Auto Blocker blocked this update.';

  @override
  String get updateAutoBlockerTitle => 'Turn off Auto Blocker';

  @override
  String get updateAutoBlockerDescription =>
      'Turn it back on after the update.';

  @override
  String get updateDeveloperUnverified =>
      'Android blocked this update: developer not verified.';

  @override
  String get updateVerificationUnavailable =>
      'Android couldn\'t verify this update. Try again online.';

  @override
  String get updateUnverifiedAllowTitle =>
      'Allow apps from unverified developers';

  @override
  String get updateUnverifiedAllowDescription =>
      'In Developer options. Android waits 24 hours once.';

  @override
  String get updateInstallGuideAction => 'Install guide';

  @override
  String get updateAdbInstallTitle => 'Install from a computer';

  @override
  String get updateInstallationConflict =>
      'The update conflicts with the installed app.';

  @override
  String get updateInstallationIncompatible =>
      'The update is incompatible with this device.';

  @override
  String get updateInstallationStorage =>
      'Free up storage to install the update.';

  @override
  String get updateInstallationInterrupted =>
      'The update installation was interrupted. Try again.';

  @override
  String get updateInstallationBusy =>
      'An update installation is already in progress.';

  @override
  String get updatePackageDetailsInvalid =>
      'The update package details are invalid.';

  @override
  String get updateIntegrityCheckFailed =>
      'The downloaded update failed its integrity check.';

  @override
  String get updateInstallerLaunchFailed =>
      'Couldn\'t start the system installer.';

  @override
  String get updateInstallLocationTranslocated =>
      'Move CopyPaste to the Applications folder and open it from there to update.';

  @override
  String get updateInstallLocationUnwritable =>
      'CopyPaste can\'t replace itself in its current folder. Use the release page to update.';

  @override
  String get updateReplacementBlocked =>
      'macOS blocked replacing CopyPaste. Allow it in App Management settings or use the release page.';

  @override
  String get updatePackageNotDownloadable =>
      'This platform does not use a downloadable update package.';

  @override
  String get updatePackageSizeInvalid => 'The update package size is invalid.';

  @override
  String get updateUpdaterSignatureInvalid =>
      'The downloaded update has an invalid updater signature.';

  @override
  String get updatePackageUrlUntrusted =>
      'The update package URL is not trusted.';

  @override
  String get updateDownloadLeftGitHub => 'The update download left GitHub.';

  @override
  String get updateDownloadTooManyRedirects =>
      'The update download used too many redirects.';

  @override
  String get updatePackageTooLarge => 'The update package is too large.';

  @override
  String get updateSignatureSizeInvalid =>
      'The updater signature size is invalid.';

  @override
  String get updateMetadataInvalid =>
      'GitHub returned invalid update metadata.';

  @override
  String get updateMetadataTooLarge => 'The update metadata is too large.';

  @override
  String get quickPasteActionFailedTitle => 'Action failed';

  @override
  String get quickPasteOpenAppSemantics => 'Open CopyPaste';

  @override
  String get quickPasteToggleClipDetails => 'Show or hide clip details';

  @override
  String get quickPasteSearchPlaceholder => 'Type to search…';

  @override
  String get quickPasteHistoryUnavailable => 'History is unavailable';

  @override
  String get quickPasteNoClipsFound => 'No clips found';

  @override
  String get quickPasteLoadMore => 'Load more';

  @override
  String get quickPasteTransferFailed => 'Failed';

  @override
  String get quickPasteClipUnavailable => 'Clip unavailable';

  @override
  String get quickPasteFileFallbackName => 'File';

  @override
  String get quickPastePathUnavailable => 'Path unavailable';

  @override
  String get quickPasteSettings => 'Settings…';

  @override
  String get quickPasteAbout => 'About';

  @override
  String get quickPasteQuit => 'Quit';

  @override
  String get quickPasteClearHistory => 'Clear history…';

  @override
  String get quickPasteClearHistoryTitle => 'Clear history?';

  @override
  String get quickPasteClearHistoryMessage =>
      'Pinned clips stay. Also cleared on your paired devices.';

  @override
  String get quickPasteClearHistoryFailed => 'Couldn\'t delete history.';

  @override
  String get quickPasteAboutDescription =>
      'Private clipboard history across macOS, Android, Windows, and Linux.';

  @override
  String get quickPasteMoreActions => 'More actions';

  @override
  String get quickPasteHintPaste => 'Paste';

  @override
  String get quickPasteHintPlainText => 'Plain text';

  @override
  String get quickPasteHintTransform => 'Transform';

  @override
  String get transfersTitle => 'Transfers';

  @override
  String transfersActiveTooltip(int count, String written, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active transfers',
      one: '1 active transfer',
    );
    return '$_temp0 · $written / $total';
  }

  @override
  String transfersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active',
    );
    return '$_temp0';
  }

  @override
  String get transfersShowLatest => 'Latest';

  @override
  String get transfersShowEarlier => 'Earlier';

  @override
  String get transfersClearCompletedHistory => 'Clear history';

  @override
  String get transfersEmptyTitle => 'No transfers';

  @override
  String get transfersEmptyMessage =>
      'File imports, downloads and outgoing transfers appear here.';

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
  String get transfersRemoveFromHistory => 'Remove from history';

  @override
  String get transfersCancelDownload => 'Cancel download';

  @override
  String get transfersShowFile => 'Show file';

  @override
  String get transfersHiddenFile => 'Hidden file';

  @override
  String get transfersPhaseSending => 'Sending';

  @override
  String get transfersPhaseDownloading => 'Downloading';

  @override
  String get transfersPhaseAdding => 'Adding';

  @override
  String get transfersPhaseAdded => 'Added';

  @override
  String get transfersPhaseSent => 'Sent';

  @override
  String get transfersPhaseCompleted => 'Completed';

  @override
  String get transfersPhaseCancelled => 'Cancelled';

  @override
  String get transfersPhaseInterrupted => 'Interrupted';

  @override
  String get transfersPhaseFailed => 'Failed';

  @override
  String get transfersUpdatesUnavailable =>
      'Transfer updates are unavailable. Reopen to refresh.';

  @override
  String get transfersUpdatesLoadFailed => 'Couldn\'t load transfer updates.';

  @override
  String get transfersRetryFailed => 'Couldn\'t try this file again.';

  @override
  String get transfersClearHistoryFailed => 'Couldn\'t clear transfer history.';

  @override
  String get transfersRemoveRecordFailed =>
      'Couldn\'t remove this history record.';

  @override
  String get transfersCancelFailed =>
      'Couldn\'t cancel the transfer. It may still be running.';

  @override
  String get transfersSavedFileUnavailable =>
      'The saved file is unavailable. It may have been moved or deleted.';

  @override
  String notificationsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread notifications',
      one: '$count unread notification',
      zero: 'Notifications',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsClearRead => 'Clear read notifications';

  @override
  String get notificationsEmptyTitle => 'No notifications';

  @override
  String get notificationsEmptyMessage =>
      'Pairing requests and their results appear here.';

  @override
  String get notificationsSystemAlertTitle => 'System notifications';

  @override
  String get notificationsReview => 'Review';

  @override
  String get notificationsConnectionRequest => 'Pairing request';

  @override
  String get notificationsConfirmConnection => 'Confirm pairing';

  @override
  String get notificationsDeviceConnected => 'Device paired';

  @override
  String get notificationsConnectionRejected => 'Pairing rejected';

  @override
  String get notificationsConnectionCancelled => 'Pairing cancelled';

  @override
  String get notificationsConnectionRequestExpired => 'Pairing request expired';

  @override
  String get notificationsConnectionFailed => 'Pairing failed';

  @override
  String get notificationsNearbyDevice => 'Nearby device';

  @override
  String get notificationsPermissionDenied =>
      'Allow system notifications in your OS settings to receive requests in the background.';

  @override
  String get notificationsAllow => 'Allow notifications';

  @override
  String get notificationsSystemUnavailable =>
      'System notifications are unavailable. Pairing requests remain here.';

  @override
  String get platformCaptureStateUnavailable => 'Unavailable';

  @override
  String get platformCaptureStatePaused => 'Paused';

  @override
  String get platformCaptureStateRunning => 'Capturing';

  @override
  String get platformCaptureStateHeld => 'Blocked';

  @override
  String get platformCaptureStateStopped => 'Not running';

  @override
  String get platformCaptureActionUnavailable => 'Capture unavailable';

  @override
  String get platformCaptureActionResume => 'Resume capture';

  @override
  String get platformCaptureActionPause => 'Pause capture';

  @override
  String get platformCaptureActionShowCause => 'Show why capture is blocked';

  @override
  String get platformCaptureActionResumeStopped =>
      'Resume capture (not running)';

  @override
  String get platformTraySettings => 'Settings';

  @override
  String get platformTrayQuit => 'Quit';

  @override
  String get platformWindowControlsUnavailable =>
      'Desktop window controls are unavailable. CopyPaste will stay visible.';

  @override
  String get platformTrayUnavailable =>
      'The system tray is unavailable. Keep CopyPaste open, then try again or quit.';

  @override
  String get platformQuitFailed => 'Couldn\'t quit CopyPaste.';

  @override
  String get platformVisibilityChangeFailed =>
      'Couldn\'t change app visibility. Try again.';

  @override
  String get platformCaptureNotificationTitle => 'Clipboard saved';

  @override
  String get platformCaptureNotificationBody =>
      'A new clip was added to CopyPaste.';

  @override
  String get captureTooLargeTitle => 'Copy not saved: too large';

  @override
  String get platformPairingNotificationTitle => 'Pairing request';

  @override
  String platformPairingNotificationBody(String peerName) {
    return '$peerName wants to pair. Open CopyPaste to compare the code and confirm.';
  }

  @override
  String get platformPairingNotificationChannelName =>
      'Device pairing requests';

  @override
  String get platformPairingNotificationChannelDescription =>
      'Requests to pair nearby devices';

  @override
  String get platformNotificationDefaultAction => 'Open';

  @override
  String get platformFilesSelectionFailed => 'Couldn\'t select files.';

  @override
  String get platformFilesOnlyRegular => 'Only regular files can be imported.';

  @override
  String get platformFilePickerBusy => 'The file picker is already open.';

  @override
  String get platformFilePickerClosed => 'The file picker was closed.';

  @override
  String get platformFolderSelectionFailed => 'Couldn\'t select a folder.';

  @override
  String get platformFolderUnavailable => 'Couldn\'t use the selected folder.';

  @override
  String get platformFileOverSizeLimit =>
      'The file is over the size limit set in Settings.';

  @override
  String get platformFileReadFailed =>
      'Couldn\'t read the file. Check file access and free space.';

  @override
  String get platformSelectedFilesUnreadable =>
      'Couldn\'t read the selected files.';

  @override
  String get platformModulesUnavailable =>
      'Modules are unavailable on this device.';

  @override
  String get platformSmsAccessConfigureFailed =>
      'Couldn\'t configure SMS access.';

  @override
  String get platformSmsAccessVerifyFailed => 'Couldn\'t verify SMS access.';

  @override
  String get platformSmsAppMissing => 'Install CopyPaste SMS first.';

  @override
  String get platformSmsShizukuUnavailable =>
      'Start Shizuku, or use the ADB setup commands.';

  @override
  String get platformSmsAccessDenied =>
      'SMS access wasn\'t granted. Check permissions or use ADB setup.';

  @override
  String get platformSmsAppDownloadFailed =>
      'Couldn\'t open the CopyPaste SMS download.';

  @override
  String get platformUpdatesUnavailableHere =>
      'App updates are unavailable here.';

  @override
  String get platformUpdateVersionUnavailable =>
      'The installed version is unavailable.';

  @override
  String get platformUpdatesUnavailableInstallation =>
      'App updates are unavailable on this installation.';

  @override
  String get platformUpdateLinuxUnsupported =>
      'This Linux installation can\'t update automatically.';

  @override
  String get platformUpdateLinuxArchitectureMismatch =>
      'This Linux update does not match the running architecture.';

  @override
  String get platformUpdateMacosUnsupported =>
      'This macOS installation can\'t update automatically.';

  @override
  String get platformUpdateUnsignedInstallation =>
      'Install a signed CopyPaste release to update it here.';

  @override
  String get platformUpdateAppImageNotWritable =>
      'Install CopyPaste as a writable AppImage to update it here.';

  @override
  String get platformUpdateArchitectureUnsupported =>
      'Automatic updates aren\'t available for this architecture.';

  @override
  String get platformUpdatePackageSourceMissing =>
      'This installation has no trusted package source.';

  @override
  String get platformUpdatePackageSourceInvalid =>
      'This installation\'s package details are invalid.';

  @override
  String get platformUpdatePackageKitUnavailable =>
      'The PackageKit service is unavailable.';

  @override
  String get platformUpdatePackageKitUnsupported =>
      'PackageKit can\'t install local packages on this system.';

  @override
  String get platformUpdateStartFailed => 'Couldn\'t start the update.';

  @override
  String get platformGlobalShortcutDescription => 'Open Quick Paste';

  @override
  String get settingsSectionGeneral => 'General';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsThemeTitle => 'Theme';

  @override
  String get settingsThemeDescription => 'Light, dark, or matching the system.';

  @override
  String get settingsThemeKeywords => 'dark mode light mode color scheme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsAccentTitle => 'Accent color';

  @override
  String get settingsAccentDescription =>
      'Highlights selections and the current place.';

  @override
  String get settingsAccentKeywords => 'highlight color tint';

  @override
  String get settingsAccentSystem => 'System';

  @override
  String get settingsAccentStandard => 'Default';

  @override
  String get settingsAccentPurple => 'Purple';

  @override
  String get settingsAccentPink => 'Pink';

  @override
  String get settingsAccentRed => 'Red';

  @override
  String get settingsAccentOrange => 'Orange';

  @override
  String get settingsAccentYellow => 'Yellow';

  @override
  String get settingsAccentGreen => 'Green';

  @override
  String get settingsAccentTeal => 'Teal';

  @override
  String get settingsAccentGraphite => 'Graphite';

  @override
  String get settingsSectionClipboard => 'Clipboard';

  @override
  String get settingsSectionPrivacy => 'Privacy';

  @override
  String get settingsSectionQuickPaste => 'Quick Paste';

  @override
  String get settingsSectionSync => 'Sync';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsSectionData => 'Data';

  @override
  String get settingsSectionModules => 'Modules';

  @override
  String get settingsSectionRules => 'Content rules';

  @override
  String get settingsSectionRulesSummary =>
      'Tag, skip, protect, or expire clips automatically.';

  @override
  String get settingsSectionQuickAccess => 'Quick access';

  @override
  String get settingsSectionTransforms => 'Text transforms';

  @override
  String get settingsGroupApp => 'App';

  @override
  String get settingsGroupCapture => 'Capture';

  @override
  String get settingsGroupPasting => 'Pasting';

  @override
  String get settingsGroupSyncAndData => 'Sync and data';

  @override
  String get settingsGroupExtensions => 'Extensions';

  @override
  String get settingsGroupSupport => 'Support';

  @override
  String get pasteQueueSettingsTitle => 'Paste Queue';

  @override
  String get pasteQueueSettingsSummary =>
      'Collect several clips and paste them in order.';

  @override
  String pasteQueuePasted(int position, int total) {
    return 'Pasted $position of $total';
  }

  @override
  String pasteQueueCopied(int position, int total) {
    return 'Clip $position of $total is on the clipboard';
  }

  @override
  String pasteQueuePastedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pasted $count clips',
      one: 'Pasted 1 clip',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueCopiedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips are on the clipboard',
      one: '1 clip is on the clipboard',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueFinished => 'Queue finished';

  @override
  String pasteQueueAdded(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Added, $total in queue',
      one: 'Added, 1 in queue',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueNothingToPaste => 'Queue empty, nothing pasted';

  @override
  String get pasteQueueMixed =>
      'Paste all works with text-only or files-only queues';

  @override
  String get pasteQueueSeveralFiles => 'Paste files one at a time.';

  @override
  String pasteQueueUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips no longer available',
      one: '1 clip no longer available',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCopyOnlyTitle => 'Paste next copies only';

  @override
  String get pasteQueueAccessibilityMessage =>
      'Clip copied. Allow Accessibility to paste automatically.';

  @override
  String get pasteQueuePasteUnsupported =>
      'Couldn\'t paste automatically. Clip copied instead.';

  @override
  String get pasteQueueTargetElevated =>
      'Can\'t paste into an admin app. Clip copied instead.';

  @override
  String get pasteQueueNoTarget => 'No app to paste into. Clip copied instead.';

  @override
  String get pasteQueueCollectingStarted => 'Collecting clips';

  @override
  String get pasteQueueCollectingStopped => 'Stopped collecting';

  @override
  String get pasteQueueFailed => 'Couldn\'t complete the Paste Queue action';

  @override
  String pasteQueueSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending',
      one: '1 pending',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueSummaryCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending · Collecting',
      one: '1 pending · Collecting',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCollectingLabel => 'Collecting';

  @override
  String get pasteQueueFinishedSummary => 'Finished';

  @override
  String pasteQueueFull(int max) {
    return 'Queue full ($max)';
  }

  @override
  String get pasteQueueFullMessage => 'New clips are no longer added.';

  @override
  String get pasteQueueEmptyTitle => 'Paste Queue is empty';

  @override
  String get pasteQueueEmptyMessage =>
      'Collect clips or add them from history.';

  @override
  String get pasteQueueCollectingEmptyTitle => 'Copy something to add it';

  @override
  String get pasteQueueStartCollecting => 'Start collecting';

  @override
  String get pasteQueueStopCollecting => 'Stop collecting';

  @override
  String get pasteQueueLoadFailed => 'Couldn\'t load the queue';

  @override
  String get pasteQueuePasteNext => 'Paste next';

  @override
  String get pasteQueueCopyNext => 'Copy next';

  @override
  String get pasteQueuePasteAll => 'Paste all';

  @override
  String get pasteQueueCopyAll => 'Copy all';

  @override
  String get pasteQueueReverse => 'Reverse order';

  @override
  String get pasteQueueStepBack => 'Step back';

  @override
  String get pasteQueueSkip => 'Skip';

  @override
  String get pasteQueueRemovePasted => 'Remove pasted';

  @override
  String get pasteQueueCleared => 'Queue cleared';

  @override
  String get pasteQueueUndo => 'Undo';

  @override
  String get pasteQueueStartFresh => 'Start fresh';

  @override
  String get pasteQueueAppend => 'Append';

  @override
  String get pasteQueueRestartTitle => 'Start a new collection?';

  @override
  String get pasteQueueRestartMessage =>
      'Start fresh removes the pasted clips. Append keeps them.';

  @override
  String pasteQueueStale(String time) {
    return 'Queue from $time';
  }

  @override
  String get pasteQueueStatusPasted => 'Pasted';

  @override
  String get pasteQueueStatusSkipped => 'Skipped';

  @override
  String get pasteQueueStatusUnavailable => 'No longer available';

  @override
  String get pasteQueueEdited => 'Edited';

  @override
  String get pasteQueueSecret => 'Secret';

  @override
  String get pasteQueueKindImage => 'Image';

  @override
  String get pasteQueueKindFiles => 'Files';

  @override
  String pasteQueueRenderedAt(String time) {
    return 'Rendered at $time';
  }

  @override
  String pasteQueueRowLabel(String position, String content) {
    return 'Clip $position: $content';
  }

  @override
  String pasteQueueMoved(int position) {
    return 'Moved to position $position';
  }

  @override
  String get pasteQueueMoveUp => 'Move up';

  @override
  String get pasteQueueMoveDown => 'Move down';

  @override
  String get pasteQueueMoveToTop => 'Move to top';

  @override
  String get pasteQueueMoveToBottom => 'Move to bottom';

  @override
  String get pasteQueueReorder => 'Drag to reorder';

  @override
  String get pasteQueueMoreActions => 'More actions';

  @override
  String get pasteQueuePasteNow => 'Paste now';

  @override
  String get pasteQueueEdit => 'Edit text';

  @override
  String get pasteQueueUseOriginal => 'Use original text';

  @override
  String get pasteQueueRemove => 'Remove from queue';

  @override
  String get pasteQueueEditTitle => 'Edit queued text';

  @override
  String get pasteQueueEditMessage => 'Edits apply only to this queue.';

  @override
  String get pasteQueueShortcutPromptTitle => 'Set shortcuts';

  @override
  String get pasteQueueShortcutPromptMessage =>
      'Collect and paste without opening CopyPaste.';

  @override
  String get pasteQueueShortcutToggleCollecting => 'Start or stop collecting';

  @override
  String get pasteQueueShortcutPasteNextPlain => 'Paste next as plain text';

  @override
  String get pasteQueueShortcutDescription =>
      'A global shortcut that works in any app.';

  @override
  String get pasteQueueShortcutHeldByApp =>
      'Another CopyPaste shortcut uses this combination. The previous one is kept.';

  @override
  String get pasteQueueShortcutInUse => 'Another app uses this combination.';

  @override
  String get pasteQueueShortcutRejected =>
      'The system refused this combination. The previous one is kept.';

  @override
  String get pasteQueueShortcutAltGr =>
      'Ctrl+Alt types characters on many layouts. Choose another.';

  @override
  String get pasteQueueShortcutUnavailable =>
      'Global shortcuts aren\'t available in this session.';

  @override
  String get pasteQueueShortcutFailed => 'Couldn\'t set this shortcut.';

  @override
  String get pasteQueueEnableTitle => 'Enable Paste Queue';

  @override
  String get pasteQueueEnableDescription =>
      'When off, shortcuts and collecting stop.';

  @override
  String get pasteQueuePasteNextStyleTitle => 'Paste next does';

  @override
  String get pasteQueuePasteIntoApp => 'Paste into the front app';

  @override
  String get pasteQueueClipboardOnly => 'Put on the clipboard only';

  @override
  String get pasteQueueInsertTitle => 'New clips go to';

  @override
  String get pasteQueueInsertEnd => 'End (first in, first out)';

  @override
  String get pasteQueueInsertStart => 'Start (last in, first out)';

  @override
  String get pasteQueueEndBehaviorTitle => 'After the last clip';

  @override
  String get pasteQueueEndStop => 'Stop';

  @override
  String get pasteQueueEndLoop => 'Start over';

  @override
  String get pasteQueueEndKeepLast => 'Keep pasting the last clip';

  @override
  String get pasteQueueSeparatorTitle => 'Paste all separator';

  @override
  String get pasteQueueSeparatorDescription =>
      'Placed between clips when pasting all at once.';

  @override
  String get pasteQueueSeparatorNewLine => 'New line';

  @override
  String get pasteQueueSeparatorBlankLine => 'Blank line';

  @override
  String get pasteQueueSeparatorTab => 'Tab';

  @override
  String get pasteQueueSeparatorSpace => 'Space';

  @override
  String get pasteQueueSeparatorComma => 'Comma';

  @override
  String get pasteQueueSeparatorCommaSpace => 'Comma and space';

  @override
  String get pasteQueueSeparatorNone => 'None';

  @override
  String get pasteQueueSeparatorCustom => 'Custom';

  @override
  String get pasteQueueCustomSeparatorPlaceholder =>
      'Up to 32 characters; \\n and \\t allowed';

  @override
  String get pasteQueuePlainTextTitle => 'Always paste as plain text';

  @override
  String get pasteQueueIdleStopTitle => 'Stop collecting after';

  @override
  String get pasteQueueIdleStopDescription => 'Time without a new clip.';

  @override
  String pasteQueueIdleMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get pasteQueueIdleNever => 'Never';

  @override
  String get pasteQueueMaxEntriesTitle => 'Queue size limit';

  @override
  String get pasteQueueMaxEntriesDescription =>
      'When full, new clips aren\'t added.';

  @override
  String get pasteQueueRestoreTitle =>
      'Restore the previous clipboard when finished';

  @override
  String get pasteQueueSettingsKeywords =>
      'paste queue collect sequence order shortcut hotkey separator stack';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsModulesDescription => 'Optional features for CopyPaste.';

  @override
  String get settingsQuickPasteDescription =>
      'Open clipboard history from any app.';

  @override
  String get settingsUnavailableTitle => 'Settings are unavailable';

  @override
  String get settingsNoResultsTitle => 'No settings found';

  @override
  String get settingsNoResultsMessage => 'Try a different search.';

  @override
  String get settingsAttentionTitle => 'Settings need attention';

  @override
  String get settingsSearchPlaceholder => 'Search settings';

  @override
  String get settingsBackToSettings => 'Back to Settings';

  @override
  String get settingsStartOnBootTitle => 'Start on device boot';

  @override
  String get settingsStartAtLoginTitle => 'Start at login';

  @override
  String get settingsStartupSearchDescription =>
      'Start CopyPaste automatically.';

  @override
  String get settingsStartupKeywords =>
      'startup login boot launch automatically autostart';

  @override
  String get settingsStartupWindowsApproval =>
      'Disabled in Task Manager. Enable CopyPaste in Settings → Apps → Startup.';

  @override
  String get settingsStartupMacApproval =>
      'Allow CopyPaste in System Settings → General → Login Items.';

  @override
  String get settingsStartupUnavailable =>
      'Automatic startup is unavailable in this installation.';

  @override
  String get settingsStartupAndroidDescription =>
      'Resume background services after a restart.';

  @override
  String get settingsShowInDock => 'Show in Dock';

  @override
  String get settingsShowInTaskbar => 'Show in taskbar';

  @override
  String get settingsTaskbarVisibilityDescription =>
      'Show the app icon for switching windows.';

  @override
  String get settingsTaskbarVisibilityKeywords =>
      'dock taskbar application icon visibility';

  @override
  String get settingsShowInMenuBar => 'Show in menu bar';

  @override
  String get settingsShowInSystemTray => 'Show in system tray';

  @override
  String get settingsTrayVisibilityDescription =>
      'Show quick access to CopyPaste and capture controls.';

  @override
  String get settingsTrayVisibilityKeywords =>
      'tray menu bar menubar status icon visibility';

  @override
  String get settingsLightweightModeTitle => 'Lightweight mode';

  @override
  String get settingsLightweightModeDescription =>
      'Closing the window stops everything except capture and sync.';

  @override
  String get settingsLightweightModeKeywords =>
      'lightweight close quit background memory';

  @override
  String get settingsModulesSearchDescription =>
      'Install, update, and remove optional modules.';

  @override
  String get settingsModulesKeywords => 'features commands extensions';

  @override
  String get settingsAndroidCaptureTitle => 'Android background capture';

  @override
  String get settingsAndroidCaptureSearchDescription =>
      'Full or Limited mode with Shizuku or ADB setup.';

  @override
  String get settingsAndroidCaptureKeywords => 'background permissions setup';

  @override
  String get settingsAndroidCaptureDescription =>
      'Full or Limited mode and one-time Shizuku or ADB setup.';

  @override
  String get settingsOpenSetup => 'Open setup';

  @override
  String get settingsSaveScreenshotsTitle => 'Save screenshots';

  @override
  String get settingsSaveScreenshotsSearchDescription =>
      'Automatically save new Android screenshots to History.';

  @override
  String get settingsSaveScreenshotsKeywords =>
      'images photos capture permissions';

  @override
  String get settingsSaveScreenshotsDescription =>
      'Automatically add new screenshots to History.';

  @override
  String get settingsScreenshotAccessTitle => 'Screenshot access';

  @override
  String get settingsScreenshotAccessDescription =>
      'Needed to save screenshots in the background.';

  @override
  String get settingsAllowAccess => 'Allow access';

  @override
  String get settingsScreenshotCaptureStoppedTitle =>
      'Screenshot capture is not running';

  @override
  String get settingsScreenshotCaptureStoppedMessage =>
      'New screenshots are not being saved. Resume capture to start the service again.';

  @override
  String get settingsResumeCapture => 'Resume capture';

  @override
  String get settingsClipboardCaptureTitle => 'Clipboard capture';

  @override
  String get settingsClipboardCaptureSearchDescription =>
      'Pause or resume clipboard capture.';

  @override
  String get settingsPasteAccessSearchDescription =>
      'Let CopyPaste save copies from other apps.';

  @override
  String get settingsCaptureStateUnavailable => 'State unavailable';

  @override
  String get settingsCaptureStoppedTitle => 'Capture is not running';

  @override
  String get settingsCaptureStoppedMessage =>
      'CopyPaste is not currently receiving clipboard changes on this device.';

  @override
  String get settingsLinuxClipboardAccessTitle => 'Clipboard access';

  @override
  String get settingsLinuxClipboardAccessReady => 'Ready.';

  @override
  String get settingsCaptureCheckAgain => 'Check again';

  @override
  String get settingsRetentionTitle => 'Retention';

  @override
  String get settingsRetentionDescription =>
      'Automatically remove old unpinned clips.';

  @override
  String get settingsRetentionForever => 'Keep forever';

  @override
  String settingsRetentionForeverQuotaHint(String quota) {
    return 'Unpinned clips are removed only past $quota.';
  }

  @override
  String settingsRetentionForeverLimitsHint(String quota, String items) {
    return 'Unpinned clips are removed only past $quota or $items.';
  }

  @override
  String get settingsHistoryLimitTitle => 'Item limit';

  @override
  String get settingsHistoryLimitDescription =>
      'Maximum number of clips kept in history.';

  @override
  String get settingsHistoryLimitKeywords => 'items count clips maximum';

  @override
  String get settingsHistoryLimitNone => 'No limit';

  @override
  String settingsHistoryLimitItems(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString clips',
      one: '1 clip',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageQuotaTitle => 'Storage quota';

  @override
  String get settingsStorageQuotaDescription =>
      'Maximum local storage used by unpinned history.';

  @override
  String get settingsStorageQuotaKeywords => 'disk space limit';

  @override
  String get settingsMaxFileSizeTitle => 'Maximum file size';

  @override
  String get settingsMaxFileSizeSearchDescription =>
      'Limit for adding and downloading files.';

  @override
  String get settingsMaxFileSizeKeywords =>
      'import download transfer size limit';

  @override
  String get settingsMaxFileSizeDescription =>
      'Largest file you can add or download.';

  @override
  String get settingsFileStorageTitle => 'File storage';

  @override
  String get settingsFileStorageDescription =>
      'A link needs the original file; a copy keeps its own.';

  @override
  String get settingsFileStorageKeywords =>
      'files copy link original keep store offline';

  @override
  String get settingsFileStorageLink => 'Link to original';

  @override
  String get settingsFileStorageCopy => 'Keep a copy';

  @override
  String get settingsSaveFolderTitle => 'Save files to';

  @override
  String get settingsSaveFolderAsk => 'Ask every time';

  @override
  String get settingsSaveFolderAskAction => 'Ask every time';

  @override
  String get settingsSaveFolderChooseAction => 'Choose folder';

  @override
  String get settingsSaveFolderSearchDescription =>
      'Folder for downloaded files.';

  @override
  String get settingsSaveFolderKeywords =>
      'download folder destination directory save location';

  @override
  String get settingsAutoDownloadTitle => 'Download received files';

  @override
  String get settingsAutoDownloadDescription =>
      'Saves files from other devices while they are online.';

  @override
  String get settingsAutoDownloadNeedsFolder =>
      'Choose a folder to save files to first.';

  @override
  String get settingsAutoDownloadKeywords =>
      'automatic download receive sync files';

  @override
  String get settingsHistoryFilesTitle => 'History files';

  @override
  String get settingsHistoryFilesSearchDescription =>
      'Export history, create backups, or restore a backup.';

  @override
  String get settingsHistoryFilesKeywords => 'text encrypted backup data';

  @override
  String get settingsExportTextTitle => 'Export text history';

  @override
  String get settingsExportTextDescription => 'Save text clips as a JSON file.';

  @override
  String get settingsExportAction => 'Export';

  @override
  String get settingsBackupTitle => 'Encrypted backup';

  @override
  String get settingsBackupDescription =>
      'Save the complete local history for this device.';

  @override
  String get settingsCreateBackupAction => 'Back up';

  @override
  String get settingsRestoreTitle => 'Restore backup';

  @override
  String get settingsRestoreDescription =>
      'Replace local history with an encrypted backup.';

  @override
  String get settingsRestoreAction => 'Restore';

  @override
  String get settingsRestoreDialogTitle => 'Replace local history?';

  @override
  String get settingsRestoreDialogMessage =>
      'The backup replaces this device\'s history. Settings are kept.';

  @override
  String get settingsClearHistoryTitle => 'Clear history';

  @override
  String get settingsClearHistoryDescription => 'Delete all unpinned clips.';

  @override
  String get settingsRestoreFailed => 'Couldn\'t restore the backup.';

  @override
  String get settingsImportHistoryTitle => 'Import history';

  @override
  String get settingsImportHistoryDescription =>
      'Add clips from another clipboard app or an export.';

  @override
  String get settingsImportHistoryAndroidDescription =>
      'Add clips from a CopyPaste text export.';

  @override
  String get settingsImportAction => 'Import';

  @override
  String get historyImportChooseFile => 'Choose file…';

  @override
  String get historyImportNoSources => 'No other clipboard apps found';

  @override
  String get historyImportReading => 'Reading clips…';

  @override
  String historyImportClipCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString clips',
      one: '1 clip',
    );
    return '$_temp0';
  }

  @override
  String get historyImportNothing => 'No clips to import';

  @override
  String historyImportProgress(int processed, int total) {
    final intl.NumberFormat processedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String processedString = processedNumberFormat.format(processed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$processedString of $totalString';
  }

  @override
  String get historyImportFailed => 'Couldn\'t import history';

  @override
  String get historyImportNotFound => 'That clipboard history wasn\'t found.';

  @override
  String get historyImportUnsupported => 'CopyPaste can\'t import this file.';

  @override
  String get historyImportPermission =>
      'Allow CopyPaste to read other apps\' data, then retry.';

  @override
  String get historyImportFileType => 'Clipboard history';

  @override
  String get settingsPortableBackupTitle => 'Portable backup';

  @override
  String get settingsPortableBackupDescription =>
      'Protected by a passphrase; restores on any device.';

  @override
  String get settingsPortableBackupKeywords =>
      'portable passphrase move transfer new device restore schedule';

  @override
  String get settingsPortableRestoreTitle => 'Restore portable backup';

  @override
  String get settingsPortableRestoreDescription =>
      'Add a portable backup\'s clips to this device.';

  @override
  String get settingsPortableBackupDialogTitle => 'Set a backup passphrase';

  @override
  String get settingsPortableBackupDialogMessage =>
      'You need it to restore. It can\'t be recovered.';

  @override
  String get settingsPortableRestoreDialogTitle =>
      'Enter the backup passphrase';

  @override
  String get settingsPassphraseField => 'Passphrase';

  @override
  String get settingsPassphraseRepeatField => 'Repeat passphrase';

  @override
  String get settingsPassphraseMismatch => 'The passphrases don\'t match.';

  @override
  String get settingsPortableBackupFailed =>
      'Couldn\'t create the portable backup.';

  @override
  String get settingsPortableRestoreFailed =>
      'Couldn\'t restore the portable backup.';

  @override
  String get settingsPortableWrongPassphrase =>
      'The passphrase doesn\'t open this backup.';

  @override
  String get settingsPortableDamaged => 'The backup file is damaged.';

  @override
  String get settingsPortableNotBackup =>
      'This isn\'t a portable CopyPaste backup.';

  @override
  String get settingsPortableNewer =>
      'Made by a newer CopyPaste. Update to restore it.';

  @override
  String settingsPortableRestoreDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $countString items',
      one: 'Added 1 item',
      zero: 'Nothing new to add',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupScheduleTitle => 'Scheduled backups';

  @override
  String get settingsBackupScheduleDescription =>
      'Portable backups to a folder you choose.';

  @override
  String settingsBackupScheduleLast(String date) {
    return 'Last backup: $date';
  }

  @override
  String get settingsBackupScheduleNoneYet => 'No backup yet';

  @override
  String get settingsBackupScheduleFailed =>
      'Last backup failed. Check the folder.';

  @override
  String get settingsBackupIntervalOff => 'Off';

  @override
  String get settingsBackupIntervalDaily => 'Daily';

  @override
  String get settingsBackupIntervalWeekly => 'Weekly';

  @override
  String get settingsBackupFolderTitle => 'Backup folder';

  @override
  String get settingsBackupKeepTitle => 'Copies to keep';

  @override
  String get settingsBackupKeepDescription =>
      'Older scheduled copies are deleted.';

  @override
  String get settingsBackupScheduleDialogTitle => 'Turn on scheduled backups';

  @override
  String get settingsBackupScheduleDialogMessage =>
      'Copies use this passphrase. You need it to restore.';

  @override
  String get settingsBackupScheduleAction => 'Turn on';

  @override
  String get settingsSyncSwitchTitle => 'Sync';

  @override
  String get settingsSyncSwitchDescription =>
      'Sync history with paired devices.';

  @override
  String get settingsSyncSearchDescription => 'Paired-device synchronization.';

  @override
  String get settingsInstantClipboardTitle => 'Instant clipboard';

  @override
  String get settingsInstantClipboardSearchDescription =>
      'Automatically copy new clips from other devices.';

  @override
  String get settingsInstantClipboardKeywords =>
      'automatic copy paste sync received';

  @override
  String get settingsInstantClipboardDescription =>
      'Copy new clips from other devices to this clipboard.';

  @override
  String get settingsLanVisibilityTitle => 'LAN visibility';

  @override
  String get settingsLanVisibilityDescription =>
      'Allow nearby devices to discover this device.';

  @override
  String get settingsLanVisibilityKeywords => 'local network discovery';

  @override
  String get settingsAwayTitle => 'Away from home';

  @override
  String get settingsAwayDescription =>
      'Ways to sync when devices are on different networks.';

  @override
  String get settingsAwayKeywords =>
      'away internet remote network relay cloud router';

  @override
  String get settingsRelayTitle => 'Your own relay';

  @override
  String get settingsRelayDescription =>
      'A small server you run. Paste its address or link.';

  @override
  String get settingsRelayKeywords =>
      'relay server remote internet network websocket';

  @override
  String get settingsRelayPlaceholder => 'wss://relay.example.com';

  @override
  String get settingsRelayConnecting => 'Connecting to the relay…';

  @override
  String get settingsRelayConnected => 'Connected to the relay.';

  @override
  String get settingsRelayUnauthorized => 'The relay refused the access token.';

  @override
  String get settingsRelayUnreachable => 'Can\'t reach the relay.';

  @override
  String get settingsRelayTest => 'Test';

  @override
  String get settingsRelayScan => 'Scan QR code';

  @override
  String get settingsRelayTesting => 'Testing the relay…';

  @override
  String get settingsRelayWorks => 'The relay works.';

  @override
  String get settingsRelayInvalid => 'Enter a wss:// address or a relay link.';

  @override
  String get settingsRelayInsecure =>
      'Use wss:// for a relay outside your network.';

  @override
  String get settingsRelayScanInvalid => 'That QR code isn\'t a relay link.';

  @override
  String get settingsRelayScanUnavailable =>
      'The scanner can\'t open. Paste the address instead.';

  @override
  String get settingsRelayOfferTitle => 'Your other device uses a relay';

  @override
  String get settingsRelayLinkTitle => 'Relay found';

  @override
  String settingsRelayProposalMessage(String host) {
    return 'Use $host for sync on this device?';
  }

  @override
  String get settingsRelayProposalUse => 'Use relay';

  @override
  String get settingsCloudModuleTitle => 'Cloud module';

  @override
  String get settingsCloudModuleDescription =>
      'Syncs via your Supabase, even when devices are offline.';

  @override
  String get settingsCloudModuleKeywords =>
      'cloud supabase module internet offline';

  @override
  String get settingsCloudModuleOpen => 'Open modules';

  @override
  String get settingsPortMappingTitle => 'Router port mapping';

  @override
  String get settingsPortMappingDescription =>
      'Ask your router (UPnP) to open a port briefly for direct sync.';

  @override
  String get settingsPortMappingKeywords =>
      'router port mapping upnp nat forwarding direct';

  @override
  String get settingsExcludedAppsTitle => 'Excluded apps';

  @override
  String get settingsExcludedAppsSearchDescription =>
      'Skip automatic capture from excluded apps.';

  @override
  String get settingsExcludedAppsKeywords =>
      'privacy app application identifiers';

  @override
  String get settingsExcludedAppsDesktopDescription =>
      'Skip automatic capture from these apps.';

  @override
  String get settingsExcludedAppsAndroidDescription =>
      'Accessibility capture skips these apps; other methods pause.';

  @override
  String get settingsExcludedAppsUnsupportedDescription =>
      'Available on macOS, Windows, Android, and Linux.';

  @override
  String get settingsExcludedAppsAdd => 'Add';

  @override
  String get settingsExcludedAppsEmpty => 'No apps are excluded.';

  @override
  String settingsExcludedAppsRemove(String app) {
    return 'Remove $app';
  }

  @override
  String get applicationPickerSearch => 'Search apps';

  @override
  String get applicationPickerEmpty => 'No apps found';

  @override
  String get settingsSkipSecretTitle => 'Skip secret clipboard';

  @override
  String get settingsSkipSecretDescription =>
      'Don\'t save clips that apps mark as secret.';

  @override
  String get settingsSkipSecretKeywords =>
      'secret password sensitive concealed spoiler';

  @override
  String get settingsSecretUnlockTitle => 'Verify to view secrets';

  @override
  String get settingsSecretUnlockDescription =>
      'When secret clips ask for your fingerprint or password.';

  @override
  String get settingsSecretUnlockKeywords =>
      'secret password fingerprint touch id biometrics unlock verify lock';

  @override
  String get settingsSecretUnlockAlways => 'Every time';

  @override
  String get settingsSecretUnlockSession => 'Once per session';

  @override
  String settingsSecretUnlockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'For $count minutes',
      one: 'For 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get settingsSecretUnlockOneHour => 'For 1 hour';

  @override
  String get settingsSecretUnlockNever => 'Never';

  @override
  String get settingsAppLockTitle => 'App lock';

  @override
  String get settingsAppLockDescription =>
      'When opening CopyPaste asks for your fingerprint or password.';

  @override
  String get settingsAppLockKeywords =>
      'app lock password fingerprint touch id windows hello biometrics open protect';

  @override
  String get settingsAppLockOff => 'Off';

  @override
  String get settingsAppLockImmediately => 'Every time';

  @override
  String settingsAppLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'After $count minutes',
      one: 'After 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get settingsAppLockAfterOneHour => 'After 1 hour';

  @override
  String get settingsSkipTransientTitle => 'Skip temporary clipboard';

  @override
  String get settingsSkipTransientDescription =>
      'Don\'t save clips that apps mark as temporary.';

  @override
  String get settingsSkipTransientKeywords => 'transient temporary privacy';

  @override
  String get settingsBlockScreenshotsTitle => 'Block screenshots';

  @override
  String get settingsBlockScreenshotsDescription =>
      'Prevent screenshots and screen recording of CopyPaste.';

  @override
  String get settingsBlockScreenshotsUnsupported =>
      'Screenshot blocking is unavailable on this platform.';

  @override
  String get settingsBlockScreenshotsKeywords =>
      'privacy screen capture protection pairing qr security code';

  @override
  String get settingsNotifyOnCopyTitle => 'Notification on copy';

  @override
  String get settingsNotifyOnCopyDescription =>
      'Show a notification after a background capture.';

  @override
  String get settingsNotificationPreviewTitle => 'Show clipboard content';

  @override
  String get settingsNotificationPreviewDescription =>
      'Include a clip preview in copy notifications.';

  @override
  String get settingsNotificationPreviewKeywords =>
      'notification preview text image privacy';

  @override
  String get settingsSoundOnCopyTitle => 'Sound on copy';

  @override
  String get settingsSoundOnCopyDescription =>
      'Play platform feedback after a successful capture.';

  @override
  String get settingsVersionTitle => 'Version';

  @override
  String get settingsVersionUnavailable => 'Unavailable';

  @override
  String get settingsUpdatesTitle => 'App updates';

  @override
  String get settingsUpdatesSearchDescription =>
      'Check for and install CopyPaste updates.';

  @override
  String get settingsUpdatesKeywords => 'version github release application';

  @override
  String get settingsUpdateChecking => 'Checking for updates.';

  @override
  String get settingsUpdateUpToDate => 'CopyPaste is up to date.';

  @override
  String settingsUpdateVersionUpToDate(String version) {
    return 'Version $version is up to date.';
  }

  @override
  String settingsUpdateVersion(String version) {
    return 'Version $version';
  }

  @override
  String settingsUpdateAvailable(String available, String current) {
    return 'Version $available is available. This device has version $current.';
  }

  @override
  String settingsUpdateDownloading(String version, int percent) {
    return 'Downloading version $version · $percent%.';
  }

  @override
  String get settingsUpdatePreparingModules =>
      'Preparing installed module updates.';

  @override
  String settingsUpdateInstalling(String version) {
    return 'Installing version $version.';
  }

  @override
  String get settingsUpdateNeedsAttention => 'App updates need attention.';

  @override
  String get settingsUpdateNowAction => 'Update now';

  @override
  String get settingsUpdateOpenReleaseAction => 'Open release';

  @override
  String get settingsUpdateCheckingAction => 'Checking';

  @override
  String get settingsUpdateDownloadingAction => 'Downloading';

  @override
  String get settingsUpdateInstallingAction => 'Installing';

  @override
  String get settingsUpdateRestartAction => 'Restart CopyPaste';

  @override
  String get settingsUpdateCheckAgainAction => 'Check again';

  @override
  String get settingsUpdateCheckAction => 'Check now';

  @override
  String get settingsUpdateNoneTitle => 'No updates available';

  @override
  String get settingsUpdateAvailableTitle => 'Update available';

  @override
  String get settingsUpdateUnavailableTitle => 'Update unavailable';

  @override
  String get settingsUpdateUnavailableMessage =>
      'This installation can\'t update automatically.';

  @override
  String get settingsUpdateCheckFailedTitle => 'Update check failed';

  @override
  String get settingsQuickPasteSetupTitle => 'Set up Quick Paste';

  @override
  String get settingsQuickPasteSetupMessage =>
      'Enable the signed GNOME or KDE companion and allow keyboard control to return to the previous app.';

  @override
  String get settingsQuickPasteDesktopIntegration => 'Desktop integration';

  @override
  String get settingsQuickPasteAllowKeyboard => 'Allow keyboard control';

  @override
  String get settingsQuickPasteCheckAgain => 'Check again';

  @override
  String get settingsQuickPasteUnavailableTitle => 'Quick Paste is unavailable';

  @override
  String get settingsQuickPasteUnavailableMessage =>
      'This device does not provide the Quick Paste window.';

  @override
  String get settingsQuickPasteShortcutTitle => 'Open Quick Paste';

  @override
  String get settingsQuickPasteShortcutSearchDescription =>
      'Configure the global Quick Paste shortcut.';

  @override
  String get settingsQuickPasteShortcutKeywords => 'keyboard hotkey';

  @override
  String get settingsQuickPasteShortcutDescription =>
      'Works while CopyPaste runs in the background.';

  @override
  String settingsQuickPasteRegisteredShortcut(String shortcut) {
    return 'Registered shortcut: $shortcut';
  }

  @override
  String get settingsAutoPasteTitle => 'Paste automatically';

  @override
  String get settingsAutoPasteSearchDescription =>
      'Paste the selected clip into the previous app.';

  @override
  String get settingsAutoPasteKeywords => 'accessibility automatic';

  @override
  String get settingsAutoPasteDescription =>
      'Selecting a clip returns to the previous app and pastes it.';

  @override
  String get settingsMaskPasswordFieldsTitle =>
      'Hide previews in password fields';

  @override
  String get settingsMaskPasswordFieldsDescription =>
      'Clips are masked while a password field has focus.';

  @override
  String get settingsQuickPasteQueueTabTitle => 'Queue tab';

  @override
  String get settingsQuickPasteQueueTabDescription =>
      'Show Paste Queue in Quick Paste.';

  @override
  String get settingsQuickPastePlacementTitle => 'Open at';

  @override
  String get settingsQuickPastePlacementDescription =>
      'Where Quick Paste appears.';

  @override
  String get settingsQuickPastePlacementCaret => 'Text cursor';

  @override
  String get settingsQuickPastePlacementPointer => 'Mouse pointer';

  @override
  String get settingsQuickPastePlacementCenter => 'Screen center';

  @override
  String get settingsAccessibilityRequiredTitle => 'Accessibility is required';

  @override
  String get settingsAccessibilityRequiredMessage =>
      'Until permission is granted, selecting a clip copies it without pasting.';

  @override
  String get settingsQuickPasteAttentionTitle => 'Quick Paste needs attention';

  @override
  String get settingsShortcutRecording => 'Press shortcut…';

  @override
  String get settingsShortcutNotSet => 'Not set';

  @override
  String get settingsShortcutReset => 'Reset shortcut';

  @override
  String settingsRetentionDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get devicesUnavailableTitle => 'Devices are unavailable';

  @override
  String get devicesNearbyTitle => 'Nearby devices';

  @override
  String get devicesScan => 'Scan';

  @override
  String get devicesScanInvalidTitle => 'Wrong QR code';

  @override
  String get devicesScanning => 'Scanning…';

  @override
  String get devicesNoneNearby => 'No devices nearby';

  @override
  String get devicesThisDevice => 'This device';

  @override
  String get devicesTrusted => 'Trusted';

  @override
  String get devicesConnect => 'Pair';

  @override
  String devicesCardPing(String ping) {
    return 'Ping: $ping';
  }

  @override
  String devicesCardPingStacked(String ping) {
    return 'Ping:\n$ping';
  }

  @override
  String get devicesRenameDialogTitle => 'Rename this device';

  @override
  String get devicesNamePlaceholder => 'Device name';

  @override
  String get devicesRenameFailed => 'Couldn\'t save the device name.';

  @override
  String get devicesActionFailedMessage =>
      'Couldn\'t complete the device action.';

  @override
  String get devicesCloseDetails => 'Close device details';

  @override
  String get devicesDetailType => 'Device type';

  @override
  String get devicesDetailOperatingSystem => 'Operating system';

  @override
  String get devicesDetailModel => 'Model';

  @override
  String get devicesDetailAppVersion => 'CopyPaste version';

  @override
  String get devicesDetailProtocolVersion => 'Protocol version';

  @override
  String get devicesDetailStatus => 'Status';

  @override
  String get devicesDetailPing => 'Ping';

  @override
  String get devicesDetailMeasured => 'Measured';

  @override
  String get devicesDetailLastSeen => 'Last seen';

  @override
  String get devicesDetailLanEndpoint => 'LAN endpoint';

  @override
  String get devicesDetailDeviceId => 'Device ID';

  @override
  String get devicesDetailPairingId => 'Pairing ID';

  @override
  String get devicesDetailProfileProvenance => 'Profile provenance';

  @override
  String get devicesDetailProfileTrust => 'Profile trust';

  @override
  String get devicesDetailProfileUpdated => 'Profile updated';

  @override
  String get devicesDetailAdvanced => 'Advanced';

  @override
  String get devicesValueUnavailable => 'Unavailable';

  @override
  String get devicesRenameDevice => 'Rename device';

  @override
  String get devicesSyncNow => 'Sync now';

  @override
  String get devicesSyncTitle => 'Sync';

  @override
  String get devicesSyncDescription =>
      'Turning something off keeps clips already here.';

  @override
  String get devicesSyncThisDevice => 'Sync this device';

  @override
  String get devicesSyncPeer => 'Sync with this device';

  @override
  String get devicesSyncPause => 'Pause automatic sync';

  @override
  String get devicesSyncText => 'Text';

  @override
  String get devicesSyncImages => 'Images';

  @override
  String get devicesSyncFiles => 'Files';

  @override
  String get devicesSyncAfterFirstSync =>
      'Sync settings for this device appear after its first sync.';

  @override
  String get devicesLocal => 'Local';

  @override
  String get devicesTrustAuthenticated => 'Authenticated';

  @override
  String get devicesTrustUnverified => 'Unverified';

  @override
  String get devicesProvenanceSelfReported => 'Self-reported';

  @override
  String get devicesProvenanceObserved => 'Observed';

  @override
  String get devicesProvenanceMeasured => 'Measured';

  @override
  String get devicesConnectionOnline => 'Online';

  @override
  String get devicesConnectionOffline => 'Offline';

  @override
  String get devicesConnectionVisible => 'Visible';

  @override
  String get devicesConnectionNotSeen => 'Not seen';

  @override
  String get devicesConnectionUnknown => 'Unknown';

  @override
  String get devicesPingUnavailable => '— ms';

  @override
  String get devicesPingUnderOneMillisecond => '<1 ms';

  @override
  String devicesPingMilliseconds(int milliseconds) {
    return '$milliseconds ms';
  }

  @override
  String get devicesClassDesktop => 'Desktop';

  @override
  String get devicesClassLaptop => 'Laptop';

  @override
  String get devicesClassPhone => 'Phone';

  @override
  String get devicesClassTablet => 'Tablet';

  @override
  String get devicesClassUnknown => 'Device';

  @override
  String get devicesUnknownOs => 'Unknown OS';

  @override
  String get devicesAddDevice => 'Add device';

  @override
  String get devicesScanQr => 'Scan QR';

  @override
  String get devicesEnterCode => 'Enter code';

  @override
  String get devicesScannerUnavailableTitle => 'Scanner unavailable';

  @override
  String get devicesActionFailedTitle => 'Action failed';

  @override
  String get devicesRefreshFailedTitle => 'Device refresh failed';

  @override
  String get devicesNearbyPairingUnavailable =>
      'Nearby pairing is unavailable.';

  @override
  String get devicesNearbyPairingUnavailableUseAddDevice =>
      'Nearby pairing is unavailable. Use Add device to show a pairing code.';

  @override
  String get pairingTitle => 'Pairing';

  @override
  String get pairingPairDevice => 'Pair a device';

  @override
  String get pairingScanQrCode => 'Scan QR code';

  @override
  String get pairingEnterPairingCode => 'Enter pairing code';

  @override
  String get pairingConnectNearbyDevice => 'Pair nearby device';

  @override
  String get pairingSendingRequest => 'Sending pairing request…';

  @override
  String get pairingNearbyOpenAddDevice =>
      'Open Add device on the other device, then try again.';

  @override
  String get pairingCreatingInvitation => 'Creating a pairing invitation.';

  @override
  String get pairingCode => 'Pairing code';

  @override
  String get pairingCodeHint => 'Shown on the other device.';

  @override
  String get pairingDeviceAddress => 'Device address';

  @override
  String get pairingDeviceAddressHint =>
      'Use the host:port address shown on the other device.';

  @override
  String get pairingCheckDetailsTitle => 'Check pairing details';

  @override
  String get pairingActionFailed => 'Pairing action failed';

  @override
  String get pairingConnectingDevice => 'Pairing device…';

  @override
  String get pairingCameraPreviewPlaceholder =>
      'The camera preview appears here.';

  @override
  String get pairingCodeIncomplete =>
      'Enter the complete 8-character pairing code.';

  @override
  String get pairingAddressMissing =>
      'Enter the device host:port address, or set up a relay server in Settings.';

  @override
  String get pairingWaitingForOtherDevice => 'Waiting for the other device';

  @override
  String get pairingReplacesExisting =>
      'Already paired. Accepting replaces the old pairing.';

  @override
  String get pairingInviteInstructions =>
      'On the other device, choose Enter code or Scan QR.';

  @override
  String get pairingAddress => 'Address';

  @override
  String get pairingVerificationCode => 'Verification code';

  @override
  String get pairingVerificationCodeHint =>
      'Confirm only if this code matches on both devices.';

  @override
  String get pairingReject => 'Reject';

  @override
  String get pairingConfirm => 'Confirm';

  @override
  String get pairingJoinDevice => 'Pair device';

  @override
  String get pairingStartScanner => 'Start scanner';

  @override
  String get pairingStateHandshaking => 'Verifying device';

  @override
  String get pairingStateAwaitingConfirmation => 'Confirm on both devices';

  @override
  String get pairingStateConfirmed => 'Device paired';

  @override
  String get pairingStateRejected => 'Pairing rejected';

  @override
  String get pairingStateCancelled => 'Pairing cancelled';

  @override
  String get pairingStateTimedOut => 'Pairing timed out';

  @override
  String get pairingStateFailed => 'Pairing failed';

  @override
  String get pairingHandshakingDescription =>
      'The devices are establishing a secure channel.';

  @override
  String get pairingConfirmedDescription =>
      'Other devices in your space connect automatically.';

  @override
  String get pairingNoDeviceAdded => 'No device was added.';

  @override
  String get pairingTimedOutDescription =>
      'Start a new pairing attempt to continue.';

  @override
  String get pairingIdleDescription => 'Start pairing to add a device.';

  @override
  String get pairingClose => 'Close pairing';

  @override
  String get pairingProtectedWaitingDescription =>
      'Reveal a QR code, scan one, or enter a pairing code in this protected window.';

  @override
  String pairingExpiresInSeconds(int seconds) {
    return 'Expires in ${seconds}s';
  }

  @override
  String get pairingInvalidQr => 'Scan a CopyPaste pairing QR code.';

  @override
  String get pairingGoogleScannerUnavailable =>
      'Google scanner is unavailable. Enter the pairing code instead.';

  @override
  String get pairingScannerCouldNotOpen =>
      'Couldn\'t open the scanner. Enter the pairing code instead.';

  @override
  String get pairingSecurePresentationUnavailable =>
      'Secure pairing presentation is unavailable.';

  @override
  String get pairingLocalNetworkDenied =>
      'Allow Nearby devices to pair over this Wi-Fi.';

  @override
  String get pairingVerificationCodeRequired =>
      'Reveal and compare the verification code first.';

  @override
  String get syncStatusUnavailable => 'Sync state unavailable';

  @override
  String get syncStatusOff => 'Sync off';

  @override
  String get syncStatusWaitingForSync => 'Waiting for sync';

  @override
  String get syncStatusSyncing => 'Syncing';

  @override
  String get syncStatusUpToDate => 'Up to date';

  @override
  String get syncStatusInterrupted => 'Sync interrupted';

  @override
  String get syncStatusPartiallySynchronized => 'Partially synced';

  @override
  String get syncStatusRetrying => 'Trying again';

  @override
  String get syncStatusWaitingToSync => 'Waiting to sync';

  @override
  String get syncStatusWaitingForDevice => 'Waiting for device';

  @override
  String get syncStatusNoPairedDevices => 'No paired devices';

  @override
  String get syncStatusDevicesOffline => 'Devices offline';

  @override
  String syncStatusWithActivityLogUnavailable(String status) {
    return '$status · activity log unavailable';
  }

  @override
  String syncStatusOffWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sync off · $count issues',
      one: 'Sync off · 1 issue',
    );
    return '$_temp0';
  }

  @override
  String syncStatusWithOfflineDevices(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$status · $count offline',
      one: '$status · 1 offline',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices need attention',
      one: '1 device needs attention',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesOfflineWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Devices offline · $count issues',
      one: 'Devices offline · 1 issue',
    );
    return '$_temp0';
  }

  @override
  String get syncConnectionChecking => 'Checking connection';

  @override
  String get syncConnectionUnknown => 'Connection unknown';

  @override
  String get syncLogDeviceOffline => 'Device went offline.';

  @override
  String get syncLogConnectionRestored => 'Connection restored.';

  @override
  String get syncLogProblemDetected => 'Sync problem detected.';

  @override
  String get syncLogProblemResolved => 'Sync problem resolved.';

  @override
  String get syncLogFailed => 'Sync failed.';

  @override
  String get syncLogRecovered => 'Sync restored.';

  @override
  String syncLogClipsTransferred(int sent, int received) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent clips',
      one: '1 clip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      received,
      locale: localeName,
      other: '$received clips',
      one: '1 clip',
    );
    return 'Sent $_temp0 · Received $_temp1';
  }

  @override
  String get syncIssueVersionMismatchTitle => 'Incompatible versions';

  @override
  String get syncIssueVersionMismatchMessage =>
      'Update CopyPaste on both devices.';

  @override
  String get syncIssueConnectionLostTitle => 'Connection interrupted';

  @override
  String get syncIssueConnectionLostMessage =>
      'The connection ended before sync finished.';

  @override
  String get syncIssueSecureChannelInterruptedTitle =>
      'Secure connection interrupted';

  @override
  String get syncIssueSecureChannelInterruptedMessage =>
      'The encrypted connection couldn\'t be verified.';

  @override
  String get syncIssueTimedOutTitle => 'Device didn\'t respond';

  @override
  String get syncIssueTimedOutMessage => 'The device didn\'t respond in time.';

  @override
  String get syncIssueHistoryBusyTitle => 'History is busy';

  @override
  String get syncIssueHistoryBusyMessage =>
      'History is busy. Sync will retry automatically.';

  @override
  String get syncIssueResourcesUnavailableTitle => 'Resources unavailable';

  @override
  String get syncIssueResourcesUnavailableMessage =>
      'This device couldn\'t allocate resources for sync.';

  @override
  String get syncIssueHistoryUnavailableTitle => 'History unavailable';

  @override
  String get syncIssueHistoryUnavailableMessage =>
      'Couldn\'t read or save history on this device.';

  @override
  String get syncIssueStorageFullTitle => 'Storage full';

  @override
  String get syncIssueStorageFullMessage =>
      'Free up storage on this device to keep syncing.';

  @override
  String get syncIssueStoragePermissionDeniedTitle => 'Storage access denied';

  @override
  String get syncIssueStoragePermissionDeniedMessage =>
      'Restore CopyPaste\'s storage access on this device.';

  @override
  String get syncIssueHistoryLockedTitle => 'History locked';

  @override
  String get syncIssueHistoryLockedMessage =>
      'Unlock secure storage on this device to keep syncing.';

  @override
  String get syncIssueHistoryCorruptTitle => 'History integrity problem';

  @override
  String get syncIssueHistoryCorruptMessage =>
      'History failed an integrity check on this device.';

  @override
  String get syncIssueHistoryIncompatibleTitle => 'History version unsupported';

  @override
  String get syncIssueHistoryIncompatibleMessage =>
      'This history needs a compatible CopyPaste version.';

  @override
  String get syncIssueLocalPayloadInvalidTitle =>
      'History data can\'t be opened';

  @override
  String get syncIssueLocalPayloadInvalidMessage =>
      'Stored clipboard data couldn\'t be verified or opened.';

  @override
  String get syncIssueEncryptionUnavailableTitle => 'Encryption unavailable';

  @override
  String get syncIssueEncryptionUnavailableMessage =>
      'Secure storage couldn\'t encrypt clipboard data.';

  @override
  String get syncIssueMembershipUnavailableTitle => 'Device group unavailable';

  @override
  String get syncIssueMembershipUnavailableMessage =>
      'Couldn\'t read or save the paired device group.';

  @override
  String get syncIssueMembershipRejectedTitle => 'Device group rejected';

  @override
  String get syncIssueMembershipRejectedMessage =>
      'The device group update couldn\'t be verified.';

  @override
  String get syncIssueInvalidPeerDataTitle => 'Invalid data received';

  @override
  String get syncIssueInvalidPeerDataMessage =>
      'Data from this device couldn\'t be validated.';

  @override
  String get syncIssueProtocolLimitTitle => 'Sync limit exceeded';

  @override
  String get syncIssueProtocolLimitMessage =>
      'Data from this device exceeds sync limits.';

  @override
  String get syncIssueLocalProtocolErrorTitle =>
      'Sync data couldn\'t be prepared';

  @override
  String get syncIssueLocalProtocolErrorMessage =>
      'This device couldn\'t prepare clips for sync.';

  @override
  String get syncIssueItemsTooLargeTitle => 'Clips exceed the size limit';

  @override
  String get syncIssueItemsTooLargeMessage =>
      'These clips exceed the sync size limit.';

  @override
  String get syncIssueItemsUnavailableTitle => 'Some clips are unavailable';

  @override
  String get syncIssueItemsUnavailableMessage =>
      'Some requested clips weren\'t sent.';

  @override
  String get syncIssueItemsRejectedTitle => 'Some clips failed validation';

  @override
  String get syncIssueItemsRejectedMessage =>
      'Some clips couldn\'t be validated.';

  @override
  String get syncIssueClockSkewTitle => 'Check device time';

  @override
  String get syncIssueClockSkewMessage =>
      'Some clips are dated in the future. Check both clocks.';

  @override
  String get syncIssueMorePendingTitle => 'More clips pending';

  @override
  String get syncIssueMorePendingMessage => 'Waiting for the next batch.';

  @override
  String get syncIssueUnknownFailureTitle => 'Sync interrupted';

  @override
  String get syncIssueUnknownFailureMessage =>
      'The sync attempt didn\'t finish. No cause was reported.';

  @override
  String syncHeaderSemanticsLabel(String status) {
    return 'Sync: $status';
  }

  @override
  String get syncDetailsTitle => 'Sync';

  @override
  String get syncDetailsClose => 'Close sync details';

  @override
  String get syncNoPairedDevicesMessage =>
      'Pair a device to sync clipboard history.';

  @override
  String get syncActivityLogUnavailableTitle => 'Activity log unavailable';

  @override
  String get syncActivityLogUnavailableMessage =>
      'Couldn\'t read or save sync activity.';

  @override
  String get syncDetailsDevicesHeading => 'Devices';

  @override
  String get syncDetailsActivityHeading => 'Activity';

  @override
  String get syncDetailsNoRecentProblems => 'No recent sync problems';

  @override
  String get syncDetailsUnknownPeer => 'Paired device';

  @override
  String get syncPeerConnection => 'Connection';

  @override
  String get syncPeerLastCheckStarted => 'Last check started';

  @override
  String get syncPeerItemsOverSizeLimit => 'Clips over the size limit';

  @override
  String syncPeerLastSeen(String time) {
    return 'Last seen $time';
  }

  @override
  String syncPeerLastSynced(String time) {
    return 'Last synced $time';
  }

  @override
  String get syncPeerLastSuccessfulSync => 'Last successful sync';

  @override
  String get syncPeerConnectionDetails => 'Connection details';

  @override
  String syncPeerConnectionDetailsFor(String device) {
    return 'Connection details for $device';
  }

  @override
  String get historyKindText => 'Text';

  @override
  String get historyKindLink => 'Link';

  @override
  String get historyKindEmail => 'Email';

  @override
  String get historyKindColor => 'Color';

  @override
  String get historyKindPhone => 'Phone';

  @override
  String get historyKindCode => 'Code';

  @override
  String get historyKindPath => 'Path';

  @override
  String get historyKindCredentials => 'Credentials';

  @override
  String get historyKindImage => 'Image';

  @override
  String get historyKindFile => 'File';

  @override
  String get historyKindOther => 'Other';

  @override
  String get historySortNewest => 'Newest first';

  @override
  String get historySortOldest => 'Oldest first';

  @override
  String get historySortRelevance => 'Best match';

  @override
  String get historyErrorUpdatesUnavailable =>
      'History updates are temporarily unavailable.';

  @override
  String get historyErrorBulkDelete =>
      'Couldn\'t delete some selected clips. Try again.';

  @override
  String get historyErrorBulkPin =>
      'Couldn\'t update some selected pins. Try again.';

  @override
  String get historyErrorRefresh => 'Couldn\'t refresh history. Try again.';

  @override
  String get historyErrorLoadMore => 'Couldn\'t load more history.';

  @override
  String get historyErrorLoadEarlier => 'Couldn\'t load earlier history.';

  @override
  String get historyErrorOpenClip => 'Couldn\'t open this clip.';

  @override
  String get historyErrorCopyPlainText => 'Couldn\'t copy plain text.';

  @override
  String get historyErrorCopyClip => 'Couldn\'t copy this clip.';

  @override
  String get historyErrorCopyText => 'Couldn\'t copy this text.';

  @override
  String get historyErrorPrepareFile =>
      'Couldn\'t download this file. Check the source device and try again.';

  @override
  String get historyErrorDownloadFile => 'Couldn\'t download this file.';

  @override
  String get historyErrorSelectFiles => 'Couldn\'t select files. Try again.';

  @override
  String get historyErrorReadSelectedFile =>
      'Couldn\'t read the selected file. Check access and available storage.';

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
      other: 'Couldn\'t import $failed of $total files. First: $name. $reason',
      one: 'Couldn\'t import $failed of 1 file. First: $name. $reason',
    );
    return '$_temp0';
  }

  @override
  String get historyErrorSecrecyUpdate => 'Couldn\'t update the secret mark.';

  @override
  String get historyErrorPinUpdate => 'Couldn\'t update the pin.';

  @override
  String get historyErrorPinnedOrderSave =>
      'Couldn\'t save the pinned order. Try again.';

  @override
  String get historyErrorPinnedOrderRefresh =>
      'Couldn\'t refresh history. The order was saved.';

  @override
  String get historyErrorDeleteClip => 'Couldn\'t delete this clip.';

  @override
  String get historyErrorDeleteAll => 'Couldn\'t delete history.';

  @override
  String get historyErrorBulkDeleteFallback =>
      'Couldn\'t delete the selected clips.';

  @override
  String get historyOcrErrorUnavailable =>
      'OCR is unavailable. Check the module in Settings and try again.';

  @override
  String get historyOcrErrorStart => 'Couldn\'t start OCR.';

  @override
  String get historyOcrErrorRecognize => 'Couldn\'t recognize image text.';

  @override
  String get historyOcrRecognizing => 'Recognizing image text.';

  @override
  String get historyOcrFailedTitle => 'OCR failed';

  @override
  String get historyOcrNoText => 'No text found';

  @override
  String get historyOcrTitle => 'Image text';

  @override
  String get historyOcrCopyError => 'Couldn\'t copy text. Try again.';

  @override
  String get historyTagsErrorLoad => 'Couldn\'t load tags. Try again.';

  @override
  String get historyTagsErrorSave =>
      'Couldn\'t save the tag change. Use a unique name of up to 64 characters, up to 500 tags, and select pinned clips.';

  @override
  String get historyTags => 'Tags';

  @override
  String get historyTagsUpdateErrorTitle => 'Couldn\'t update tags';

  @override
  String get historyTagsEmpty => 'No tags yet';

  @override
  String get historyTagRename => 'Rename';

  @override
  String get historyTagActions => 'Tag actions';

  @override
  String get historyTagNamePlaceholder => 'Tag name';

  @override
  String get historyCreateTag => 'Create tag';

  @override
  String get historySaveTag => 'Save tag';

  @override
  String get historyTagsFilterAll => 'All tags';

  @override
  String historyTagsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags',
      one: '1 tag',
    );
    return '$_temp0';
  }

  @override
  String historyTagsFilterTooltip(String selection) {
    return 'Filter by tags: $selection';
  }

  @override
  String get historyManageTags => 'Manage tags';

  @override
  String get historyTagsFilterSemantics => 'Filter pinned clips by tags';

  @override
  String get historyDownloadErrorCancelled =>
      'The file download was cancelled.';

  @override
  String get historyDownloadErrorServiceUnavailable =>
      'The download service is unavailable. Reopen CopyPaste and try again.';

  @override
  String get historyDownloadErrorServiceTimeout =>
      'The download service did not connect. Try again.';

  @override
  String get historyFileErrorAccess => 'Couldn\'t access the selected file.';

  @override
  String get historySpoilerRevealSemantics => 'Secret content. Reveal';

  @override
  String get historyActionFailedTitle => 'Action failed';

  @override
  String get historyUnavailableTitle => 'History is unavailable';

  @override
  String get historyEmptyTitle => 'No clips yet';

  @override
  String get historyEmptyMessage => 'Copy anything and it shows up here.';

  @override
  String historyEmptyQuickPaste(String shortcut) {
    return 'Copy anything, then press $shortcut to paste it.';
  }

  @override
  String get historyEmptyAndroid => 'Copy anything, or share it to CopyPaste.';

  @override
  String historySearchNoMatchesTitle(String query) {
    return 'No clips match “$query”';
  }

  @override
  String get historyFiltersNoMatchesTitle => 'No clips match these filters';

  @override
  String get historyClearSearch => 'Clear search';

  @override
  String get historyAttentionTitle => 'History needs attention';

  @override
  String get historyLoadMore => 'Load more';

  @override
  String get historySectionPinned => 'Pinned';

  @override
  String get historySectionSimilar => 'Similar results';

  @override
  String get historySearchSimilarBadge => 'Similar';

  @override
  String get historySearchSimilarHint =>
      'Similar in meaning or spelling, not an exact text match';

  @override
  String historySearchNoExactMatches(String query) {
    return 'No exact matches for “$query”. Showing similar results.';
  }

  @override
  String historySearchActive(String query) {
    return 'Search: $query';
  }

  @override
  String get historySectionToday => 'Today';

  @override
  String get historySectionYesterday => 'Yesterday';

  @override
  String historySkippedRowsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips were skipped',
      one: '1 clip was skipped',
    );
    return '$_temp0';
  }

  @override
  String get historySkippedRowsMessage =>
      'Couldn\'t read some clips. They are not shown in this list.';

  @override
  String get historySearch => 'Search history';

  @override
  String get historySearchSuggestions => 'Search suggestions';

  @override
  String get historySearchSuggestionRecent => 'Recent';

  @override
  String get historySearchSuggestionTag => 'Tag';

  @override
  String get historySearchSuggestionApp => 'App';

  @override
  String get historySearchSuggestionKind => 'Type';

  @override
  String get historySearchSuggestionDevice => 'Device';

  @override
  String get historySearchClearRecent => 'Clear recent searches';

  @override
  String get historyResetFilters => 'Reset filters';

  @override
  String get historyImportFiles => 'Import files';

  @override
  String get historySelectClips => 'Select clips';

  @override
  String get historyCloseSearch => 'Close search';

  @override
  String get historyFilterAllClips => 'All clips';

  @override
  String get historyFilterAllDevices => 'All devices';

  @override
  String get historyFilterAllApps => 'All apps';

  @override
  String get historyPinClip => 'Pin clip';

  @override
  String get historyUnpinClip => 'Unpin clip';

  @override
  String get historyReorderPinnedClip => 'Reorder pinned clip';

  @override
  String get historyReorderPinnedHint =>
      'Drag to move. Alt + Up or Down moves one position.';

  @override
  String get historyClipUnavailable => 'Clip unavailable';

  @override
  String historyClipKindSemantics(String kind) {
    return '$kind clip type';
  }

  @override
  String get historyInspectorEmptyTitle => 'Select a clip';

  @override
  String get historyInspectorEmptyMessage =>
      'Its full content and actions appear here.';

  @override
  String get historyNoPreview => 'No preview is available.';

  @override
  String get historyCloseClipDetails => 'Close clip details';

  @override
  String get historyCopyOptions => 'Copy options';

  @override
  String get historyCopyPlainText => 'Copy plain text';

  @override
  String get historyPinnedButton => 'Pinned';

  @override
  String get historyAddSpoiler => 'Mark as secret';

  @override
  String get historyRemoveSpoiler => 'Unmark as secret';

  @override
  String get historyUpdateFailedTitle => 'Update failed';

  @override
  String get historyRecognizeImageText => 'Recognize image text';

  @override
  String get historyCopiedTitle => 'Copied';

  @override
  String get historyCopyFailedTitle => 'Copy failed';

  @override
  String get historyPlainTextCopied => 'As plain text.';

  @override
  String get historyDownloadedTitle => 'Downloaded';

  @override
  String get historyShare => 'Share';

  @override
  String get historyErrorShareClip => 'Couldn\'t share this clip.';

  @override
  String get historyErrorShareClips => 'Couldn\'t share the selected clips.';

  @override
  String get historyBulkShare => 'Share selected';

  @override
  String get historyBulkShareFilesOnlyTitle => 'Shared files only';

  @override
  String get historyBulkShareFilesOnly =>
      'Couldn\'t share text clips together with files. Share them separately.';

  @override
  String get historyDownload => 'Download';

  @override
  String get historyDownloading => 'Downloading…';

  @override
  String historyDownloadingPercent(int percent) {
    return 'Downloading $percent%';
  }

  @override
  String historyDownloadProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get historyDownloadCancelling => 'Cancelling…';

  @override
  String get historyDownloadCancellingTooltip => 'Cancelling download';

  @override
  String historyDownloadingCancelTooltip(int percent) {
    return 'Downloading $percent% · Click to cancel';
  }

  @override
  String get historyDownloadFailedRetryTooltip =>
      'Download failed. Click to try again.';

  @override
  String historyCancelDownloadSemantics(int percent) {
    return 'Cancel download, $percent% complete';
  }

  @override
  String get historyRetryDownload => 'Download again';

  @override
  String get historyShowFile => 'Show file';

  @override
  String get historyMetadataCaptured => 'Captured';

  @override
  String get historyMetadataObservedApp => 'Source app';

  @override
  String get historyMetadataDevice => 'Device';

  @override
  String get historyMetadataType => 'Type';

  @override
  String get historyMetadataFormats => 'Formats';

  @override
  String get historyFormatLinks => 'Links';

  @override
  String get historyMetadataPath => 'Path';

  @override
  String get historyMetadataFile => 'File';

  @override
  String get historyMetadataResolution => 'Resolution';

  @override
  String get historyMetadataSize => 'Size';

  @override
  String get historyMetadataFiles => 'Files';

  @override
  String get historyMetadataSync => 'Sync';

  @override
  String get historyMetadataTooLargeToSync => 'Too large';

  @override
  String historyBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count selected clips?',
      one: 'Delete 1 selected clip?',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteClipTitle => 'Delete this clip?';

  @override
  String historyDeletedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips deleted',
      one: 'Clip deleted',
    );
    return '$_temp0';
  }

  @override
  String get historyDeletePairedDevices =>
      'Also deleted on your paired devices.';

  @override
  String get historyBulkTagTooltip => 'Tag selected pinned clips';

  @override
  String get historyBulkExit => 'Exit selection';

  @override
  String get historyBulkSelectAll => 'Select all';

  @override
  String get historyBulkPin => 'Pin selected';

  @override
  String get historyBulkUnpin => 'Unpin selected';

  @override
  String get historyBulkDelete => 'Delete selected';

  @override
  String historyBulkSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
    );
    return '$_temp0';
  }

  @override
  String get historyDateFilter => 'Filter by date';

  @override
  String get historyDatePresetToday => 'Today';

  @override
  String get historyDatePresetYesterday => 'Yesterday';

  @override
  String historyDatePresetLastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Last $days days',
    );
    return '$_temp0';
  }

  @override
  String get historyDatePresetAllTime => 'All time';

  @override
  String get appRuntimeStartFailed =>
      'Couldn\'t start the CopyPaste background service.';

  @override
  String get appRuntimeWaiting =>
      'CopyPaste is waiting for protected history access.';

  @override
  String get appHistoryUnavailableTitle => 'History is unavailable';

  @override
  String get appDevicesUnavailableTitle => 'Devices are unavailable';

  @override
  String get appSettingsUnavailableTitle => 'Settings are unavailable';

  @override
  String get appQuit => 'Quit CopyPaste';

  @override
  String get appWindowSetupTitle => 'Window setup needs attention';

  @override
  String get appOpenHistory => 'Open History';

  @override
  String get appDestinationHistory => 'History';

  @override
  String get appDestinationDevices => 'Devices';

  @override
  String get appDestinationSettings => 'Settings';

  @override
  String get appActiveFilter => 'Active filter';

  @override
  String get appActionFailed => 'Action failed';

  @override
  String get sharedAndroidVersionRequired => 'Android 11 or newer is required';

  @override
  String get sharedUseAdbTab => 'Use the ADB tab on this device.';

  @override
  String get sharedOneTimeAccessApplied => 'One-time access applied';

  @override
  String get sharedInstallShizuku => 'Install Shizuku';

  @override
  String get sharedPairAndStartShizuku => 'Pair and start Shizuku';

  @override
  String get sharedAllowCopyPaste => 'Allow CopyPaste';

  @override
  String get sharedShizukuNoLongerNeeded => 'Shizuku is no longer needed.';

  @override
  String get sharedGetShizukuDescription =>
      'Shizuku applies the one-time access.';

  @override
  String get sharedShizukuWirelessDebugging =>
      'Use Wireless debugging in Shizuku, then return.';

  @override
  String get sharedApproveInShizuku => 'Approve CopyPaste once in Shizuku.';

  @override
  String get sharedGetShizuku => 'Get Shizuku';

  @override
  String get sharedOpenShizuku => 'Open Shizuku';

  @override
  String get sharedRunOnComputer => 'Run on your computer';

  @override
  String get sharedCopyAllCommands => 'Copy all commands';

  @override
  String get sharedEnableUsbDebugging =>
      'Enable USB debugging and connect this phone.';

  @override
  String get sharedAllow => 'Allow';

  @override
  String get sharedApply => 'Apply';

  @override
  String get sharedSetupCommandsCopyFailed => 'Couldn\'t copy setup commands.';

  @override
  String get sharedShizukuOpenFailed => 'Couldn\'t open Shizuku.';

  @override
  String sharedSizeBytes(String size) {
    return '$size B';
  }

  @override
  String get onboardingTitle => 'Set up CopyPaste';

  @override
  String get onboardingOptionalSetupTitle => 'Optional setup needs attention';

  @override
  String get onboardingOpenSystemSettings => 'Open Settings';

  @override
  String get onboardingSetupErrorTitle => 'Setup needs attention';

  @override
  String onboardingStateReadFailed(String platform) {
    return 'Couldn\'t read the $platform setup state.';
  }

  @override
  String get onboardingSaveProgressFailed => 'Couldn\'t save setup progress.';

  @override
  String get onboardingStartAtLogin => 'Start at login';

  @override
  String get onboardingStartAtLoginSemantics => 'Start CopyPaste at login';

  @override
  String get onboardingQuickPasteShortcutDescription => 'From any app';

  @override
  String get onboardingTrustLine =>
      'Stored encrypted. Secrets hidden. Exclude apps in Privacy.';

  @override
  String get onboardingStartAtLoginDescription =>
      'Captures copies as soon as you sign in.';

  @override
  String get onboardingStartAtLoginEnableFailed =>
      'Couldn\'t enable Start at login. You can continue without it.';

  @override
  String get onboardingStartAtLoginUpdateFailed =>
      'Couldn\'t update Start at login. You can continue without it.';

  @override
  String get onboardingMacosTitle => 'Set up your Mac';

  @override
  String get onboardingAccessibility => 'Accessibility';

  @override
  String get onboardingAutoPasteEnabled => 'Auto-paste enabled';

  @override
  String get onboardingAutoPasteOptional =>
      'Optional. Pastes into the app you were using.';

  @override
  String get sharedPasteAccessTitle => 'Paste from other apps';

  @override
  String get sharedPasteAccessAllowed => 'Allowed: CopyPaste saves every copy';

  @override
  String get sharedPasteAccessNotAsked => 'If macOS asks, choose Allow';

  @override
  String get sharedPasteAccessAsk =>
      'macOS asks on each copy. Set CopyPaste to Allow';

  @override
  String get sharedPasteAccessDenied =>
      'Copies aren\'t saved. Set CopyPaste to Allow';

  @override
  String get sharedPasteAccessOpenFailed =>
      'Couldn\'t open Privacy & Security settings.';

  @override
  String get onboardingMacosStartAtLoginUnavailable =>
      'Available in the installed CopyPaste app.';

  @override
  String get onboardingLoginItemApprovalTitle =>
      'Login Item approval is required';

  @override
  String get onboardingLoginItemApprovalMessage =>
      'Allow CopyPaste in System Settings, then return.';

  @override
  String get onboardingMacosStateReadFailed =>
      'Couldn\'t read the macOS setup state.';

  @override
  String get onboardingMacosAccessibilityRequestFailed =>
      'Couldn\'t request Accessibility permission.';

  @override
  String get onboardingMacosStateRefreshFailed =>
      'Couldn\'t refresh the macOS setup state.';

  @override
  String get onboardingMacosAccessibilityRefreshFailed =>
      'Couldn\'t refresh Accessibility status.';

  @override
  String get onboardingMacosLoginItemsOpenFailed =>
      'Couldn\'t open Login Items settings.';

  @override
  String get onboardingMacosStartAtLoginApproval =>
      'Start at login requires approval in System Settings.';

  @override
  String get onboardingMacosStartAtLoginDisableFailed =>
      'Couldn\'t disable Start at login.';

  @override
  String get onboardingWindowsTitle => 'Set up your PC';

  @override
  String get onboardingWindowsStartAtLoginUnavailable =>
      'Unavailable in this installation. You can continue without it.';

  @override
  String get onboardingTaskManagerDisabledTitle => 'Disabled in Task Manager';

  @override
  String get onboardingTaskManagerDisabledMessage =>
      'Enable CopyPaste in Windows startup apps, then return.';

  @override
  String get onboardingWindowsTaskManagerDisabled =>
      'Start at login is disabled in Task Manager. You can enable it in Windows Settings later.';

  @override
  String get onboardingWindowsStartAtLoginUnavailableNotice =>
      'Start at login is unavailable. You can continue without it.';

  @override
  String get onboardingWindowsStateReadFailed =>
      'Couldn\'t read the Windows setup state.';

  @override
  String get onboardingWindowsStartupSettingsFailed =>
      'Couldn\'t open Windows startup settings.';

  @override
  String get onboardingWindowsStartAtLoginChangeLater =>
      'Couldn\'t update Start at login. You can change it later in Settings.';

  @override
  String get onboardingLinuxChecking => 'Checking your Linux desktop session.';

  @override
  String get onboardingLinuxTitle => 'Set up your Linux desktop';

  @override
  String get onboardingLinuxSubtitle =>
      'CopyPaste needs verified desktop integration for clipboard attribution and Quick Paste.';

  @override
  String get onboardingLinuxSession => 'Desktop session';

  @override
  String get onboardingLinuxX11Detected => 'X11 session detected.';

  @override
  String get onboardingLinuxWaylandDetected => 'Wayland session detected.';

  @override
  String get onboardingLinuxSessionUnsupported =>
      'No supported X11 or Wayland desktop session was detected.';

  @override
  String get onboardingLinuxCapture => 'Clipboard capture';

  @override
  String get onboardingLinuxCaptureReady => 'Ready.';

  @override
  String get onboardingLinuxCompanion => 'GNOME or KDE companion';

  @override
  String get onboardingLinuxCompanionReady => 'Ready.';

  @override
  String get onboardingLinuxCompanionCapturePaused =>
      'Clipboard capture is paused by source app exclusions. Enable the signed companion to resume it.';

  @override
  String get onboardingLinuxCompanionInstall =>
      'Comes with CopyPaste. Open setup to turn it on, then return here.';

  @override
  String get onboardingLinuxCompanionNextLogin =>
      'Turned on. Sign out and back in, then open CopyPaste again.';

  @override
  String get onboardingLinuxOpenSetup => 'Open setup';

  @override
  String get onboardingLinuxKeyboardControl => 'Keyboard control';

  @override
  String get onboardingLinuxKeyboardAllowed => 'Allowed for Quick Paste.';

  @override
  String get onboardingLinuxKeyboardUnsupported =>
      'Unavailable in this desktop session.';

  @override
  String get onboardingLinuxAllowKeyboard => 'Allow keyboard control';

  @override
  String get onboardingLinuxQuickPasteReady => 'Ready.';

  @override
  String get onboardingLinuxQuickPastePending =>
      'Ready after the required desktop integration is active.';

  @override
  String get onboardingLinuxLinks => 'CopyPaste links';

  @override
  String get onboardingLinuxLinksRegistered => 'Open in this app.';

  @override
  String get onboardingLinuxLinksUnregistered =>
      'Register CopyPaste links for pairing invitations.';

  @override
  String get onboardingLinuxRegisterLinks => 'Register links';

  @override
  String get onboardingLinuxScreenshotBlocking => 'Screenshot blocking';

  @override
  String get onboardingLinuxScreenshotBlockingUnavailable =>
      'Unavailable on Linux. Stored data remains encrypted.';

  @override
  String get onboardingLinuxCheckAgain => 'Check again';

  @override
  String get onboardingLinuxStatusReadFailed =>
      'Couldn\'t read Linux integration status.';

  @override
  String get onboardingLinuxSetupOpenFailed =>
      'Couldn\'t set up desktop integration.';

  @override
  String get onboardingLinuxKeyboardDenied =>
      'Keyboard control permission was not granted.';

  @override
  String get onboardingLinuxStartAtLoginFailed =>
      'Couldn\'t update Start at login.';

  @override
  String get onboardingLinuxLinksFailed =>
      'Couldn\'t register CopyPaste links.';

  @override
  String get onboardingLinuxStatusRefreshFailed =>
      'Couldn\'t refresh Linux integration status.';

  @override
  String get onboardingLinuxX11ClipboardUnavailable =>
      'Clipboard access is unavailable in this X11 session.';

  @override
  String get onboardingLinuxSessionRequired =>
      'CopyPaste requires an X11 or Wayland desktop session.';

  @override
  String get onboardingAndroidFullCapture => 'Full capture';

  @override
  String get onboardingAndroidBackgroundCapture => 'Background capture';

  @override
  String get onboardingAndroidFullCaptureDescription =>
      'Set up once, then verify a real copy.';

  @override
  String get onboardingAndroidLimitedCapture => 'Limited capture';

  @override
  String get onboardingAndroidLimitedCaptureDescription =>
      'Share to CopyPaste or return after copying.';

  @override
  String get onboardingAndroidNotification => 'Capture notification';

  @override
  String get onboardingAndroidNotificationDescription =>
      'Required while capture runs';

  @override
  String get onboardingAndroidBackgroundActivity => 'Background activity';

  @override
  String get onboardingAndroidBackgroundActivityDescription =>
      'Recommended to reduce capture loss';

  @override
  String get onboardingAndroidOpen => 'Open';

  @override
  String get onboardingAndroidApplyAccess => 'Apply capture access';

  @override
  String get onboardingAndroidApplyAccessDescription =>
      'One-time. Shizuku is not needed afterwards.';

  @override
  String get onboardingAndroidFullCaptureLater =>
      'You can set up Full capture later.';

  @override
  String get onboardingAndroidCaptureWorking => 'Background capture is working';

  @override
  String get onboardingAndroidVerifyCopy => 'Verify a real copy';

  @override
  String get onboardingAndroidCopyReached =>
      'A new clip reached your local History.';

  @override
  String get onboardingAndroidCopyInstruction =>
      'Copy in another app, then return here.';

  @override
  String get onboardingAndroidStartCapture => 'Start capture';

  @override
  String get onboardingAndroidStateReadFailed =>
      'Couldn\'t read the Android setup state.';

  @override
  String get onboardingAndroidStateRefreshFailed =>
      'Couldn\'t refresh the Android capture state.';

  @override
  String get onboardingAndroidMonitoringUnavailable =>
      'Android setup monitoring is unavailable.';

  @override
  String get onboardingAndroidIntakeFailed =>
      'Couldn\'t enable clipboard capture.';

  @override
  String get onboardingAndroidStopCaptureFailed =>
      'Couldn\'t stop background capture.';

  @override
  String get onboardingAndroidBatterySettingsFailed =>
      'Couldn\'t open battery settings.';

  @override
  String get onboardingAndroidGrantsFailed =>
      'Couldn\'t apply capture access. CopyPaste is allowed in Shizuku.';

  @override
  String get onboardingAndroidAllowInShizuku =>
      'Allow CopyPaste in Shizuku to apply capture access.';

  @override
  String get onboardingAndroidGrantAccessFirst =>
      'Grant background clipboard access first.';

  @override
  String get onboardingAndroidAllowNotificationsFirst =>
      'Allow notifications before starting background capture.';

  @override
  String get onboardingAndroidStartCaptureFailed =>
      'Couldn\'t start background capture.';

  @override
  String get onboardingAndroidSetupOpenFailed =>
      'Couldn\'t open Android capture setup.';

  @override
  String get onboardingAndroidChoiceSaveFailed =>
      'Couldn\'t save the Android setup choice.';

  @override
  String get modulesMarketplaceTab => 'Marketplace';

  @override
  String get modulesInstalledTab => 'Installed';

  @override
  String get modulesRefresh => 'Refresh';

  @override
  String get modulesInstallFromFile => 'Install from file';

  @override
  String get modulesPackageFileType => 'CopyPaste module';

  @override
  String get modulesSearchPlaceholder => 'Search modules';

  @override
  String get modulesOperationFailed => 'Module operation failed';

  @override
  String get modulesUnavailableTitle => 'Modules are unavailable';

  @override
  String get modulesNoneInstalled => 'No modules installed';

  @override
  String get modulesNoMatches => 'No matching modules';

  @override
  String get modulesChooseFromMarketplace =>
      'Choose a module from the marketplace.';

  @override
  String get modulesTryDifferentSearch => 'Try a different search.';

  @override
  String get modulesMarketplaceUnavailableTitle => 'Marketplace is unavailable';

  @override
  String get modulesNoneAvailable => 'No modules available';

  @override
  String get modulesNoneAvailableMessage =>
      'Modules will appear here when they are published.';

  @override
  String modulesEnableModule(String module) {
    return 'Enable $module';
  }

  @override
  String get modulesInstall => 'Install';

  @override
  String modulesUpdateTo(String version) {
    return 'Update to $version';
  }

  @override
  String get modulesRemoveModule => 'Remove module';

  @override
  String get modulesModuleSettings => 'Module settings';

  @override
  String modulesSettingsTitle(String module) {
    return '$module settings';
  }

  @override
  String get modulesDownloadingModel => 'Downloading language model…';

  @override
  String get modulesRun => 'Run';

  @override
  String modulesRemoveTitle(String module) {
    return 'Remove $module?';
  }

  @override
  String get modulesRemoveMessage =>
      'The module and its local settings will be removed.';

  @override
  String get modulesRemove => 'Remove';

  @override
  String get modulesRemoveFailed => 'Couldn\'t remove the module.';

  @override
  String get modulesCloseSettings => 'Close module settings';

  @override
  String get modulesRemoved => 'Module removed';

  @override
  String get modulesNoSettingsTitle => 'No additional settings';

  @override
  String get modulesSetUpSmsAccess => 'Set up SMS access';

  @override
  String get modulesRestartApp => 'Restart CopyPaste';

  @override
  String get modulesSmsAccessTitle => 'SMS access';

  @override
  String get modulesCloseSmsAccess => 'Close SMS access';

  @override
  String get modulesSmsReady =>
      'Access is ready. Enable SMS Codes to start copying new codes.';

  @override
  String get modulesSmsAllowAccess =>
      'Allow access to copy codes from new SMS messages.';

  @override
  String get modulesSmsNotification => 'SMS notification';

  @override
  String get modulesSmsNotificationDescription =>
      'Required while SMS Codes runs';

  @override
  String get modulesSmsConsent => 'One tap per code';

  @override
  String get modulesSmsConsentDescription =>
      'Tap SMS code in Quick Settings, then Allow';

  @override
  String get modulesSmsConsentListening =>
      'Waiting for the next code for 5 minutes';

  @override
  String get modulesSmsConsentUnavailable =>
      'Needs Google Play services. Use CopyPaste SMS.';

  @override
  String get modulesSmsWaitForCode => 'Wait for a code';

  @override
  String get modulesSmsConsentFailed => 'Couldn\'t start waiting for a code.';

  @override
  String get modulesSmsAutomaticOptional =>
      'Optional: copy every code without a tap';

  @override
  String get modulesSmsApp => 'CopyPaste SMS';

  @override
  String get modulesSmsAppDescription => 'Separate app that alone reads SMS';

  @override
  String get modulesSmsApplyAccess => 'Apply SMS access';

  @override
  String get modulesSmsApplyAccessDescription => 'Needed only once.';

  @override
  String get modulesSmsSetupFailed => 'SMS setup failed';

  @override
  String get modulesFileSelectionFailed => 'File selection failed';

  @override
  String get modulesChooseFile => 'Choose file';

  @override
  String modulesModelReady(String model) {
    return '$model model is ready';
  }

  @override
  String modulesModelDownload(String model, String size) {
    return '$model model · $size MiB download';
  }

  @override
  String get modulesPlatformsUnknown => 'Platforms: Unknown';

  @override
  String modulesPlatforms(String platforms) {
    return 'Platforms: $platforms';
  }

  @override
  String get modulesCatalogSignatureInvalid =>
      'The module catalog signature is invalid.';

  @override
  String get modulesCatalogOutdated => 'The module catalog is out of date.';

  @override
  String get modulesMarketplaceConnectFailed =>
      'Couldn\'t connect to the module marketplace.';

  @override
  String get modulesMarketplaceTimeout =>
      'The module marketplace did not respond.';

  @override
  String get modulesIncompatible =>
      'This module is not compatible with this device.';

  @override
  String get modulesPackageSizeInvalid => 'The module package size is invalid.';

  @override
  String get modulesDownloadInterrupted =>
      'The module download was interrupted.';

  @override
  String get modulesDownloadTimeout => 'The module download did not respond.';

  @override
  String get modulesPackageUrlUntrusted =>
      'The module package URL is not trusted.';

  @override
  String get modulesDownloadLeftGithub => 'The module download left GitHub.';

  @override
  String get modulesDownloadTooManyRedirects =>
      'The module download used too many redirects.';

  @override
  String get modulesDownloadTooLarge => 'The module download is too large.';

  @override
  String get modulesPackageIntegrityFailed =>
      'The module package failed its integrity check.';

  @override
  String get modulesDownloadUnavailable =>
      'This module download is currently unavailable.';

  @override
  String get modulesMarketplaceUnavailableRetry =>
      'The module marketplace is unavailable. Try again.';

  @override
  String get modulesCatalogInvalid => 'The module catalog is invalid.';

  @override
  String get modulesThisSystem => 'this system';

  @override
  String modulesSystemRequirement(String system, String version) {
    return '$system $version or newer';
  }

  @override
  String get modulesNotAvailableForDevice => 'Not available for this device.';

  @override
  String get modulesAppVersionUnverified =>
      'Couldn\'t verify the installed CopyPaste version.';

  @override
  String modulesAppVersionUnsupported(String version) {
    return 'This module does not support CopyPaste $version.';
  }

  @override
  String modulesRequires(String requirement) {
    return 'Requires $requirement.';
  }

  @override
  String get modulesSmsSetupRequired =>
      'Set up SMS access before enabling this module.';

  @override
  String get modulesSmsMonitoringStillEnabled =>
      'Couldn\'t start SMS monitoring. The module is still enabled. Disable it, then try again.';

  @override
  String get modulesSmsMonitoringDisabled =>
      'Couldn\'t start SMS monitoring. The module was disabled.';

  @override
  String get modulesSmsMonitoringUnconfirmed =>
      'Couldn\'t start SMS monitoring or confirm whether the module is enabled.';

  @override
  String get modulesSmsMonitoringFailed => 'Couldn\'t start SMS monitoring.';

  @override
  String get modulesSmsAndroidOnly =>
      'SMS access is available only on Android.';

  @override
  String get modulesSmsMonitoringNeedsSetup => 'SMS monitoring needs setup.';

  @override
  String get modulesSmsMonitoringUnavailable =>
      'Couldn\'t check SMS monitoring.';

  @override
  String get modulesOperationIncomplete =>
      'Couldn\'t complete the module operation.';

  @override
  String get modulesUnsupportedEvent => 'The module uses an unsupported event.';

  @override
  String get modulesUnsupportedResult =>
      'The module returned an unsupported result.';

  @override
  String get modulesUnsupportedField => 'The module uses an unsupported field.';

  @override
  String get modulesResponseInvalid => 'The module response is invalid.';

  @override
  String get modulesFileSelectionUnavailable => 'Unavailable here.';

  @override
  String modulesFileNotAccepted(String field) {
    return '$field is not an accepted file.';
  }

  @override
  String get modulesSmsVerifyFailed => 'Couldn\'t verify SMS access.';

  @override
  String get modulesSmsAllowNotifications =>
      'Allow notifications to keep SMS Codes active in the background.';

  @override
  String get modulesSmsNotGranted => 'SMS access was not granted.';

  @override
  String get modulesSmsConfigureFailed => 'Couldn\'t configure SMS access.';

  @override
  String get onboardingLinuxContinueBasic => 'Continue with basic capture';

  @override
  String get onboardingLinuxCompanionOptional =>
      'Optional. Needed for Quick Paste and source app exclusions.';

  @override
  String get onboardingLinuxKeyboardOptional =>
      'Optional. Needed for Quick Paste to return to the previous app.';

  @override
  String get onboardingLinuxWaylandClipboardUnavailable =>
      'Clipboard access is unavailable in this Wayland session. Enable the signed GNOME or KDE companion, then check again.';

  @override
  String get sharedLinuxCaptureWaylandUnreachable =>
      'Can\'t reach the Wayland display. Restart CopyPaste.';

  @override
  String get sharedLinuxCaptureXwaylandOnly =>
      'Only XWayland is reachable. Start CopyPaste from the desktop.';

  @override
  String get sharedLinuxCaptureDataControlMissing =>
      'This compositor blocks clipboard access. Use an X11 session.';

  @override
  String get sharedLinuxCaptureCompanionRequired =>
      'Capture needs the desktop companion. Open setup, then sign out and back in if capture does not start.';

  @override
  String get sharedLinuxCaptureCompanionOutdated =>
      'The desktop companion is outdated. Open setup to update it, then sign out and back in.';

  @override
  String get sharedLinuxCaptureNoSeat =>
      'The compositor reports no input seat. Sign out and back in.';

  @override
  String get sharedLinuxCaptureSandboxed =>
      'The sandbox hides the clipboard. Install the deb or AppImage.';

  @override
  String get sharedLinuxCaptureX11Unreachable =>
      'Can\'t open the X11 display. Restart CopyPaste.';

  @override
  String get sharedLinuxCaptureXfixesMissing =>
      'The X server lacks XFixes 2. Update it or use Wayland.';

  @override
  String get sharedLinuxCaptureReconnecting =>
      'Clipboard connection lost. Reconnecting…';

  @override
  String get sharedLinuxCaptureBasic =>
      'Basic capture is on. Copies are saved without their source app.';

  @override
  String get sharedLinuxCaptureExclusionsUnsupported =>
      'Clipboard capture is paused by source app exclusions, because this desktop does not report source apps. Remove the excluded apps to resume it.';

  @override
  String get sharedLinuxCaptureGnomeUnsupported =>
      'CopyPaste does not support this version of GNOME yet, so clipboard capture and Quick Paste do not work here. Check for a CopyPaste update.';

  @override
  String get sharedLinuxCaptureUnavailable =>
      'Clipboard capture is unavailable. Check again.';

  @override
  String get historyMoreActions => 'More actions';

  @override
  String get historyTagsAction => 'Tags…';

  @override
  String deviceAuthReasonUnlockSecrets(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'unlock secret clips',
      'other': 'Unlock secret clips',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonCopySecret(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'copy a secret clip',
      'other': 'Copy a secret clip',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonUnlockApp(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'unlock CopyPaste',
      'other': 'Unlock CopyPaste',
    });
    return '$_temp0';
  }

  @override
  String get appLockTitle => 'CopyPaste is locked';

  @override
  String get appLockMessage => 'Unlock to see your clipboard history.';

  @override
  String get appLockUnlock => 'Unlock';

  @override
  String get commonOn => 'On';

  @override
  String get commonOff => 'Off';

  @override
  String get settingsQuickPasteStartFailed =>
      'Couldn\'t start Quick Paste, so its shortcut doesn\'t work.';

  @override
  String settingsQuickPasteShortcutInUse(String shortcut) {
    return '$shortcut is used by another app. Choose another shortcut.';
  }

  @override
  String get devicesEmptyTitle => 'No other devices paired yet';

  @override
  String get devicesEmptyMessage =>
      'Pair a device on the same network to sync history.';

  @override
  String get pairingStateNotCompleted => 'Pairing not completed';

  @override
  String get pairingStepInvite => 'Invite';

  @override
  String get pairingStepScan => 'Scan';

  @override
  String get pairingStepCode => 'Code';

  @override
  String get pairingStepRequest => 'Request';

  @override
  String get pairingStepConnect => 'Connect';

  @override
  String get pairingStepConfirm => 'Confirm';

  @override
  String get pairingStepPaired => 'Paired';

  @override
  String get pairingOtherDevice => 'Other device';

  @override
  String get pairingDecisionNotConfirmed => 'Not confirmed yet';

  @override
  String get pairingDecisionSending => 'Sending your decision…';

  @override
  String get pairingDecisionConfirmed => 'Confirmed';

  @override
  String get pairingDecisionRejected => 'Rejected';

  @override
  String get pairingDecisionWaiting => 'Waiting for confirmation';

  @override
  String get pairingDecisionUnknown => 'Answer not known';

  @override
  String get pairingCodeNotAccepted =>
      'Code not accepted. It may have expired; check the other device.';

  @override
  String get pairingDecisionAfterLocalConfirm => 'Shown after you confirm';

  @override
  String syncHeaderDeviceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices',
      one: '1 device',
    );
    return '$_temp0';
  }

  @override
  String historyClipLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$_temp0';
  }

  @override
  String get appNavigationLabel => 'Main navigation';

  @override
  String sharedStepCounter(int step, int count) {
    return 'Step $step of $count';
  }

  @override
  String sharedStepSemantics(int step, int count, String name) {
    return 'Step $step of $count: $name';
  }

  @override
  String get modulesPhaseDownload => 'Download';

  @override
  String get modulesPhaseInstall => 'Install';

  @override
  String modulesInstallingModule(String module) {
    return 'Installing $module';
  }

  @override
  String modulesUpdatingModule(String module) {
    return 'Updating $module';
  }

  @override
  String get commonDismiss => 'Dismiss';

  @override
  String get settingsRetentionConfirmTitle => 'Remove older history?';

  @override
  String settingsRetentionConfirmMessage(String limit) {
    return 'New limit: $limit. Older unpinned clips are deleted permanently.';
  }

  @override
  String get settingsStorageQuotaConfirmTitle => 'Reduce the storage quota?';

  @override
  String settingsStorageQuotaConfirmMessage(String size) {
    return 'New quota: $size. The oldest unpinned clips over it are deleted permanently.';
  }

  @override
  String get settingsHistoryLimitConfirmTitle => 'Lower the item limit?';

  @override
  String settingsHistoryLimitConfirmMessage(String limit) {
    return 'New limit: $limit. The oldest unpinned clips over it are deleted permanently.';
  }

  @override
  String get settingsLimitConfirmAction => 'Apply limit';

  @override
  String get settingsHideEverywhereTitle => 'Hide CopyPaste completely?';

  @override
  String get settingsHideEverywhereMessage =>
      'With both off, there\'s no icon. To open it, start CopyPaste again.';

  @override
  String settingsHideEverywhereShortcutMessage(String shortcut) {
    return 'With both off, there\'s no icon. To open it, press $shortcut or start CopyPaste again.';
  }

  @override
  String get settingsHideEverywhereAction => 'Hide';

  @override
  String get settingsExportDoneTitle => 'Text history exported';

  @override
  String get settingsBackupDoneTitle => 'Backup created';

  @override
  String get settingsRestoreDoneTitle => 'History restored';

  @override
  String get historyImportDoneTitle => 'History imported';

  @override
  String get historyImportCancelledTitle => 'Import stopped';

  @override
  String get historyImportCancelledMessage =>
      'Clips added so far stay in History.';

  @override
  String settingsExportedTextClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count text clips',
      one: '1 text clip',
    );
    return '$_temp0';
  }

  @override
  String settingsExportUnreadableClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count could not be read',
      one: '1 could not be read',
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
      other: 'Imported $countString clips',
      one: 'Imported 1 clip',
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
      other: '$countString duplicates skipped',
      one: '1 duplicate skipped',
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
      other: '$countString skipped',
      one: '1 skipped',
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
    return '$used used of $quota';
  }

  @override
  String storageUsageNoQuota(String used) {
    return '$used used';
  }

  @override
  String get storageUsageOverQuota => 'Over quota';

  @override
  String storageUsageOldestClip(String date) {
    return 'Oldest clip $date';
  }

  @override
  String storageUsageDetail(String usage, String detail) {
    return '$usage · $detail';
  }

  @override
  String settingsStorageQuotaConfirmRemovesMessage(String size, String used) {
    return 'New quota: $size. $used is in use, so the oldest unpinned clips are deleted permanently.';
  }

  @override
  String historySectionClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenApp => 'Open CopyPaste';

  @override
  String get trayOpenQuickPaste => 'Open Quick Paste';

  @override
  String trayOpenQuickPasteWithShortcut(String shortcut) {
    return 'Open Quick Paste ($shortcut)';
  }

  @override
  String get trayRecent => 'Recent';

  @override
  String get trayRecentLoading => 'Loading…';

  @override
  String get trayRecentFailed => 'Couldn\'t load clips';

  @override
  String get trayRecentEmpty => 'No clips yet';

  @override
  String trayRecentHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recent clips hidden',
      one: '1 recent clip hidden',
    );
    return '$_temp0';
  }

  @override
  String get trayRecentSecret => 'Secret';

  @override
  String get trayCopyLatestFromOtherDevice => 'Copy latest from other device';

  @override
  String get trayCaptureNow => 'Capture now';

  @override
  String trayPausedUntil(String time) {
    return 'Paused until $time';
  }

  @override
  String get trayPauseFor => 'Pause for…';

  @override
  String get trayPauseFor15Minutes => '15 minutes';

  @override
  String get trayPauseForOneHour => '1 hour';

  @override
  String get trayPauseUntilResumed => 'Until I resume';

  @override
  String trayPasteQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paste Queue: $count clips',
      one: 'Paste Queue: 1 clip',
    );
    return '$_temp0';
  }

  @override
  String trayPasteQueueCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Collecting: $count clips',
      one: 'Collecting: 1 clip',
    );
    return '$_temp0';
  }

  @override
  String trayRecentlySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recently skipped ($count)',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenContentRules => 'Open content rules';

  @override
  String get trayRecentSettingsTitle => 'Menu bar and tray';

  @override
  String get trayRecentSettingsDescription =>
      'What the menu bar or tray menu lists under Recent.';

  @override
  String get trayRecentCountTitle => 'Recent clips';

  @override
  String get trayRecentCountDescription =>
      'How many of the newest clips the menu lists.';

  @override
  String get trayRecentPreviewTitle => 'Recent clip previews';

  @override
  String get trayRecentPreviewDescription =>
      'How much clip text the menu shows.';

  @override
  String get trayRecentPreviewFull => 'Full preview';

  @override
  String get trayRecentPreviewTitles => 'Type and source only';

  @override
  String get trayRecentPreviewHidden => 'Hidden';

  @override
  String get trayRecentSettingsKeywords =>
      'tray menu bar recent preview privacy count';

  @override
  String get transformsPaletteTitle => 'Transform text';

  @override
  String get transformsFilterPlaceholder => 'Filter transforms';

  @override
  String get transformsNoMatches => 'No transforms match';

  @override
  String get transformsGroupResults => 'Results';

  @override
  String get transformsGroupSuggested => 'Suggested';

  @override
  String get transformsGroupRecent => 'Recent';

  @override
  String get transformsGroupFavorites => 'Favorites';

  @override
  String get transformsGroupPipelines => 'Pipelines';

  @override
  String get transformsCategoryStructure => 'JSON, YAML, CSV and XML';

  @override
  String get transformsCategoryEncode => 'Encode and decode';

  @override
  String get transformsCategoryCase => 'Case';

  @override
  String get transformsCategoryHash => 'Hashes';

  @override
  String get transformsCategoryLines => 'Lines and whitespace';

  @override
  String get transformsCategoryClean => 'Clean up';

  @override
  String get transformsCategoryUrl => 'Links';

  @override
  String get transformsCategoryMarkup => 'Rich text and Markdown';

  @override
  String get transformsCategoryDev => 'Developer';

  @override
  String get transformsCategoryOther => 'Other';

  @override
  String transformsStepLabel(int step, String name) {
    return '$step · $name';
  }

  @override
  String transformsThenLabel(String name) {
    return 'Then: $name';
  }

  @override
  String get transformsStepEnabled => 'Run this step';

  @override
  String get transformsMoveEarlier => 'Move up';

  @override
  String get transformsMoveLater => 'Move down';

  @override
  String get transformsRemoveStep => 'Remove step';

  @override
  String get transformsSavePipeline => 'Save as pipeline';

  @override
  String get transformsSavePipelineTitle => 'Save pipeline';

  @override
  String get transformsSavePipelineFailed => 'Couldn\'t save the pipeline.';

  @override
  String get transformsPipelineNameLabel => 'Name';

  @override
  String get transformsPipelineDescriptionLabel => 'Description (optional)';

  @override
  String get transformsPipelineStepsLabel => 'Steps';

  @override
  String get transformsPipelineNoSteps => 'Add at least one step.';

  @override
  String get transformsPipelineNameRequired => 'Enter a name.';

  @override
  String get transformsPipelineNameTooLong => 'Use at most 80 characters.';

  @override
  String get transformsPipelineNameTaken =>
      'Another pipeline already has this name.';

  @override
  String get transformsPipelineSavedTitle => 'Pipeline saved';

  @override
  String transformsPipelineSavedMessage(String name) {
    return '$name is now under Pipelines.';
  }

  @override
  String transformsPipelineSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String transformsPipelineCopyName(String name, int index) {
    return '$name ($index)';
  }

  @override
  String get transformsRemovedPipeline => 'Deleted pipeline';

  @override
  String get transformsNeedsNewerVersion => 'Needs a newer CopyPaste version';

  @override
  String get transformsLoadFailed => 'Couldn\'t load transforms.';

  @override
  String get transformsNotTextTitle => 'Transforms work on text';

  @override
  String get transformsNotTextMessage =>
      'This clip is an image, a file or a color. Pick a text clip or copy some text.';

  @override
  String get transformsPlainTextHint =>
      'The result is plain text without formatting.';

  @override
  String get transformsNothingTitle => 'Nothing to transform';

  @override
  String get transformsNothingMessage =>
      'Copy some text or pick a clip from history.';

  @override
  String get transformsPickTransform => 'Pick a transform';

  @override
  String get transformsPickTransformHint =>
      'Tab adds it as a step. Enter applies the result.';

  @override
  String get transformsPreviewing => 'Updating preview…';

  @override
  String transformsCounts(int lines, int words, int chars) {
    return 'Lines: $lines · Words: $words · Characters: $chars';
  }

  @override
  String get transformsNoChanges => 'No changes';

  @override
  String transformsTruncated(String size) {
    return 'Showing the first 64 KiB of $size';
  }

  @override
  String get transformsRandom => 'Random';

  @override
  String get transformsNotRun => 'Not run';

  @override
  String get transformsSensitiveHidden => 'The result is sensitive and hidden.';

  @override
  String get transformsReveal => 'Reveal';

  @override
  String get transformsPaneOutput => 'Output';

  @override
  String get transformsPaneInput => 'Input';

  @override
  String get transformsPaneChanges => 'Changes';

  @override
  String get transformsCannotTransform => 'Can\'t transform this text';

  @override
  String transformsStepFailed(int step, String name, String message) {
    return 'Step $step · $name: $message';
  }

  @override
  String get transformsUseHexOutput => 'Show as hex';

  @override
  String get transformsActionPaste => 'Paste';

  @override
  String get transformsActionSave => 'Save as new clip';

  @override
  String get transformsCopiedMessage => 'The result is also in history.';

  @override
  String get transformsSavedTitle => 'Saved';

  @override
  String get transformsSavedMessage => 'The result is a new clip in history.';

  @override
  String get transformsPasteFailedTitle => 'Couldn\'t paste';

  @override
  String get transformsPasteFailedMessage =>
      'The result is on the clipboard. Paste it manually.';

  @override
  String transformsErrorAt(String message, int line, int column) {
    return '$message at line $line, column $column';
  }

  @override
  String get transformsErrorBinary => 'Decoded data is binary, not text';

  @override
  String get transformsErrorTooLarge => 'Too large to transform';

  @override
  String get transformsErrorInvalidParam =>
      'A setting of this step is not valid';

  @override
  String get transformsErrorCancelled => 'Cancelled';

  @override
  String get transformsErrorTooExpensive => 'Pattern too expensive';

  @override
  String get transformsErrorPattern => 'The pattern is not valid';

  @override
  String get transformsErrorTimestampUnit =>
      'Choose whether the number is in seconds or milliseconds';

  @override
  String get transformsErrorTimeLimit => 'Took too long';

  @override
  String get transformsErrorExternalEntity =>
      'External entities are not allowed';

  @override
  String get transformsErrorJwtEncrypted =>
      'Encrypted tokens can\'t be decoded';

  @override
  String get transformsErrorJson => 'Invalid JSON';

  @override
  String get transformsErrorYaml => 'Invalid YAML';

  @override
  String get transformsErrorXml => 'Invalid XML';

  @override
  String get transformsErrorCsv => 'Invalid CSV';

  @override
  String get transformsErrorBase64 => 'Invalid Base64';

  @override
  String get transformsErrorHex => 'Invalid hex';

  @override
  String get transformsErrorEscape => 'Invalid escape sequence';

  @override
  String get transformsErrorUrl => 'Malformed percent-encoding';

  @override
  String get transformsErrorJwt => 'Not a valid JWT';

  @override
  String get transformsErrorDate => 'Not a recognized date or timestamp';

  @override
  String get transformsErrorGeneric => 'This step can\'t transform its input';

  @override
  String get transformsWarningSignedLink => 'Signed link left unchanged';

  @override
  String get transformsWarningExpired => 'Expired';

  @override
  String get transformsWarningNotYetValid => 'Not yet valid';

  @override
  String get transformsWarningSignatureNotVerified => 'Signature not verified';

  @override
  String get transformsWarningDuplicateKeys => 'Duplicate keys';

  @override
  String get transformsWarningLenientJson => 'Accepted non-standard JSON';

  @override
  String get transformsWarningDoubleEncoded => 'The JSON was encoded twice';

  @override
  String get transformsWarningEscapes =>
      'Unknown escape sequences kept as written';

  @override
  String get transformsWarningLocalZone => 'Local time zone assumed';

  @override
  String get transformsWarningNoMatches => 'No matches';

  @override
  String get transformsWarningGeneric => 'Check the result';

  @override
  String get transformsRestoreTitle => 'Restore clipboard after paste';

  @override
  String get transformsRestoreDescription =>
      'Bring back the previous clipboard after pasting.';

  @override
  String get transformsDefaultTitle => 'Default paste transform';

  @override
  String get transformsDefaultDescription =>
      'Applied to text you paste from Quick Paste.';

  @override
  String get transformsNoDefault => 'None';

  @override
  String get transformsAppDefaultsTitle => 'Defaults per app';

  @override
  String get transformsAppDefaultsDescription =>
      'Use a different default in specific apps.';

  @override
  String transformsOtherPlatform(String platform) {
    return 'only on $platform';
  }

  @override
  String get transformsAddApp => 'Add app';

  @override
  String get transformsRemove => 'Remove';

  @override
  String get transformsFavoritesTitle => 'Favorites';

  @override
  String get transformsFavoritesDescription =>
      'Shown near the top when you transform text.';

  @override
  String transformsFavoriteShortcut(String shortcut) {
    return '$shortcut in Transform text';
  }

  @override
  String get transformsAddFavorite => 'Add a favorite';

  @override
  String get transformsPipelinesTitle => 'Pipelines';

  @override
  String get transformsPipelinesDescription => 'Saved chains of transforms.';

  @override
  String get transformsNewPipeline => 'New pipeline';

  @override
  String get transformsEditPipeline => 'Edit pipeline';

  @override
  String get transformsDuplicatePipeline => 'Duplicate';

  @override
  String get transformsDeletePipeline => 'Delete';

  @override
  String transformsDeletePipelineTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get transformsDeletePipelineMessage =>
      'Favorites and paste defaults using it are cleared.';

  @override
  String get transformsDeletePipelineFailed => 'Couldn\'t delete the pipeline.';

  @override
  String get transformsAddStep => 'Add a step';

  @override
  String get transformsHiddenTitle => 'Hidden transforms';

  @override
  String get transformsHiddenDescription => 'Not listed or suggested.';

  @override
  String get transformsHideTransform => 'Hide a transform';

  @override
  String get transformsShow => 'Show';

  @override
  String get transformsSuggestionsTitle => 'Suggestions';

  @override
  String get transformsSuggestionsDescription =>
      'Suggest transforms that fit the text.';

  @override
  String get transformsDetectorJson => 'JSON';

  @override
  String get transformsDetectorJwt => 'JSON Web Tokens';

  @override
  String get transformsDetectorBase64 => 'Base64';

  @override
  String get transformsDetectorTrackingUrl => 'Links with tracking parameters';

  @override
  String get transformsDetectorTimestamp => 'Timestamps';

  @override
  String get transformsDetectorHtml => 'HTML';

  @override
  String get transformsDetectorMarkdown => 'Markdown';

  @override
  String get transformsTrackingTitle => 'Tracking parameters';

  @override
  String get transformsTrackingDescription =>
      'Link parameters to also remove or always keep.';

  @override
  String get transformsTrackingRemoveLabel => 'Also remove';

  @override
  String get transformsTrackingAllowLabel => 'Always keep';

  @override
  String get transformsTrackingPlaceholder => 'name or name@domain, then Enter';

  @override
  String get quickAccessUnavailableTitle => 'Quick access status unavailable';

  @override
  String get quickAccessActionFailedTitle => 'Couldn\'t complete that';

  @override
  String get quickAccessActionFailedMessage =>
      'Android didn\'t open the requested screen or save the change. Try again.';

  @override
  String get quickAccessKeyboardTitle => 'Clips keyboard';

  @override
  String get quickAccessKeyboardDescription =>
      'Turn on CopyPaste clips in keyboard settings.';

  @override
  String get quickAccessKeyboardOn => 'Turned on';

  @override
  String get quickAccessKeyboardOff => 'Turned off';

  @override
  String get quickAccessOpenKeyboardSettings => 'Open keyboard settings';

  @override
  String get quickAccessKeyboardSearchDescription =>
      'Turn on the CopyPaste clips keyboard.';

  @override
  String get quickAccessKeyboardKeywords =>
      'keyboard input method ime panel enable';

  @override
  String get quickAccessSwitchKeyboardTitle => 'Switch to the clips keyboard';

  @override
  String get quickAccessSwitchKeyboardAction => 'Choose keyboard';

  @override
  String get quickAccessKeyboardCurrent => 'Current keyboard';

  @override
  String get quickAccessCaptureTierTitle => 'Capture mode';

  @override
  String get quickAccessCaptureTierSearchDescription =>
      'See how clips from other apps are saved.';

  @override
  String get quickAccessCaptureTierKeywords =>
      'capture tier full panel manual shizuku collect';

  @override
  String get quickAccessTierFull =>
      'Full: every clip is saved in the background';

  @override
  String get quickAccessTierAccessibility =>
      'Accessibility: saves noticed copies with their app';

  @override
  String get quickAccessTierPanelCollecting =>
      'Clips keyboard: saves every clip while selected';

  @override
  String get quickAccessTierPanelCatchUp =>
      'Clips keyboard: saves the clipboard when opened';

  @override
  String get quickAccessTierManual =>
      'Manual: save from the app, a tile, the widget, or Share';

  @override
  String get quickAccessTierPaused => 'Capture paused';

  @override
  String get quickAccessAutoReturnTitle =>
      'Return to previous keyboard after inserting';

  @override
  String get quickAccessAutoReturnDescription =>
      'Switch back after inserting one clip.';

  @override
  String get quickAccessAutoReturnKeywords =>
      'switch back previous keyboard auto return insert';

  @override
  String get quickAccessFocusSearchTitle =>
      'Focus search when the clips keyboard opens';

  @override
  String get quickAccessTilesTitle => 'Quick Settings tiles';

  @override
  String get quickAccessTilesSearchDescription =>
      'Add the Save clipboard and Clipboard capture tiles.';

  @override
  String get quickAccessTilesKeywords => 'quick settings tile shade save pause';

  @override
  String get quickAccessTileInstructions =>
      'Swipe down twice, tap Edit, and add a CopyPaste tile.';

  @override
  String get quickAccessSaveTileTitle => 'Save clipboard tile';

  @override
  String get quickAccessSaveTileDescription =>
      'Saves what\'s on the clipboard from Quick Settings.';

  @override
  String get quickAccessCaptureTileTitle => 'Clipboard capture tile';

  @override
  String get quickAccessCaptureTileDescription =>
      'Pauses and resumes capture from Quick Settings.';

  @override
  String get quickAccessAddTile => 'Add tile';

  @override
  String get quickAccessTileAdded => 'Added to Quick Settings';

  @override
  String get quickAccessWidgetTitle => 'Recent clips widget';

  @override
  String get quickAccessWidgetDescription =>
      'Recent clips on your home screen, one tap to copy.';

  @override
  String get quickAccessWidgetInstructions =>
      'Hold the home screen, tap Widgets, and add Recent clips.';

  @override
  String quickAccessWidgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count widgets added',
      one: '1 widget added',
      zero: 'Not added',
    );
    return '$_temp0';
  }

  @override
  String get quickAccessAddWidget => 'Add widget';

  @override
  String get quickAccessWidgetKeywords => 'home screen widget launcher recent';

  @override
  String get quickAccessShareTargetTitle => 'Paste Queue in Share menu';

  @override
  String get quickAccessShareTargetDescription =>
      'Shows Add to Paste Queue when you share text or images.';

  @override
  String get quickAccessShareTargetKeywords =>
      'share sheet menu send paste queue add';

  @override
  String get snippetsClipTooLarge =>
      'Over 256 KB, so this clip opens read-only.';

  @override
  String get snippetsConcealedConfirmAction => 'Continue';

  @override
  String get snippetsConcealedConfirmMessage =>
      'This device can\'t verify you. Continue only on your own device.';

  @override
  String get snippetsConcealedConfirmTitle => 'Confirm it\'s you';

  @override
  String get snippetsDiscard => 'Discard';

  @override
  String get snippetsEditClip => 'Edit clip';

  @override
  String get snippetsFormattingNotice =>
      'Formatting will be removed when you save.';

  @override
  String get snippetsNewText => 'New text';

  @override
  String get snippetsReplaceOriginal => 'Replace original';

  @override
  String get snippetsReplaceOriginalHint =>
      'Deletes the original clip after saving.';

  @override
  String get snippetsSaveFailed => 'Couldn\'t save';

  @override
  String get snippetsUnsavedMessage => 'Save your changes before closing?';

  @override
  String get snippetsUnsavedTitle => 'Unsaved changes';

  @override
  String get quickPasteTabQueue => 'Queue';

  @override
  String get quickPasteMaskedMode => 'Password field: previews are hidden';

  @override
  String quickPasteMaskedItem(String kind) {
    return 'Hidden: $kind';
  }

  @override
  String get quickPasteUnlockSecrets => 'Unlock secret clips';

  @override
  String quickPasteSelectedClip(
    int position,
    int count,
    String kind,
    String preview,
  ) {
    return '$position of $count, $kind, $preview';
  }

  @override
  String quickPasteSelectedClipFromApp(
    int position,
    int count,
    String kind,
    String app,
    String preview,
  ) {
    return '$position of $count, $kind from $app, $preview';
  }

  @override
  String quickPasteResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String quickPasteResultCountMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'More than $count results',
      one: 'More than 1 result',
    );
    return '$_temp0';
  }

  @override
  String get quickPasteAutoPasteNeedsAccessibility =>
      'Accessibility permission is off, so Enter only copies';

  @override
  String get quickPasteAutoPasteNeedsKeyboard =>
      'Keyboard control is off, so Enter only copies';

  @override
  String get quickPasteEnableAutoPaste => 'Enable auto-paste';

  @override
  String quickPastePastingWith(String name) {
    return 'Pasting with: $name';
  }

  @override
  String quickPastePasteOriginalHint(String shortcut) {
    return '$shortcut pastes the original';
  }

  @override
  String get quickPasteDefaultSkipped => 'Default transform skipped';

  @override
  String get quickPasteDefaultSkippedMessage =>
      'The original was used instead.';

  @override
  String get rulesLoadFailed => 'Couldn\'t load content rules.';

  @override
  String get rulesNewRule => 'New rule';

  @override
  String get rulesEditRule => 'Edit rule';

  @override
  String get rulesUntitled => 'Untitled rule';

  @override
  String get rulesBuiltinCredentials => 'Detected credentials';

  @override
  String get rulesBuiltinPaymentCards => 'Payment card numbers';

  @override
  String get rulesBuiltinCredentialsExpiry => 'Delete detected credentials';

  @override
  String get rulesPrivacyDefaultsTitle => 'Privacy defaults';

  @override
  String get rulesPrivacyDefaultsDescription =>
      'Privacy settings apply before any rule.';

  @override
  String get rulesPrivacyDefaultsKeywords =>
      'privacy concealed temporary excluded apps built-in credentials passwords payment cards';

  @override
  String get rulesOpenPrivacy => 'Open Privacy';

  @override
  String get rulesMyRulesTitle => 'My rules';

  @override
  String get rulesMyRulesDescription => 'Run in order on new clips.';

  @override
  String get rulesMyRulesKeywords =>
      'content rules automation tag skip secret expire delete pattern regex';

  @override
  String get rulesEmptyTitle => 'No rules yet';

  @override
  String get rulesDeletedTitle => 'Recently deleted';

  @override
  String get rulesDeletedDescription => 'Restore within 30 days.';

  @override
  String rulesDeletedAt(String time) {
    return 'Deleted $time';
  }

  @override
  String get rulesRestore => 'Restore';

  @override
  String get rulesDeletedToast => 'Rule deleted';

  @override
  String get rulesDeletedToastMessage => 'You can restore it for 30 days.';

  @override
  String get rulesUndo => 'Undo';

  @override
  String rulesConflictMessage(String rule, String device) {
    return 'A concurrent edit of “$rule” from $device was replaced by a newer one.';
  }

  @override
  String get rulesAnotherDevice => 'another device';

  @override
  String get rulesRestoreConflict => 'Use that version';

  @override
  String get rulesSkipLogTitle => 'Recently skipped';

  @override
  String get rulesSkipLogDescription =>
      'Clips your rules didn\'t save on this device.';

  @override
  String get rulesSkipLogKeywords => 'skipped ignored not saved log';

  @override
  String get rulesSkipLogShow => 'Show';

  @override
  String get rulesSkipLogEmpty => 'No clips were skipped.';

  @override
  String get rulesUnknownApp => 'Unknown app';

  @override
  String get rulesMatchesEverything => 'Any clip';

  @override
  String rulesSummary(String conditions, String actions) {
    return '$conditions → $actions';
  }

  @override
  String rulesSummaryStop(String summary) {
    return '$summary, then stop';
  }

  @override
  String rulesConditionJoin(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': ' or ',
      'other': ' and ',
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
    return '$action $value';
  }

  @override
  String rulesRunsOn(String devices) {
    return 'Runs on $devices';
  }

  @override
  String rulesNewFromDevice(String device) {
    return 'New from $device';
  }

  @override
  String get rulesNeedsUpdateBadge => 'Needs update';

  @override
  String get rulesUpdateRequired => 'Update CopyPaste to run this rule.';

  @override
  String get rulesErrorBadge => 'Error';

  @override
  String rulesErrorHint(String problem) {
    return '$problem Until fixed, matches are saved as secret.';
  }

  @override
  String get rulesReorder => 'Drag to reorder';

  @override
  String get rulesMoreActions => 'More actions';

  @override
  String get rulesEdit => 'Edit';

  @override
  String rulesMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'Move up',
      'down': 'Move down',
      'top': 'Move to top',
      'other': 'Move to bottom',
    });
    return '$_temp0';
  }

  @override
  String get rulesApplyToItems => 'Apply to existing clips…';

  @override
  String get rulesResetBuiltin => 'Reset to default';

  @override
  String get rulesNameLabel => 'Name';

  @override
  String get rulesNamePlaceholder => 'For example, Work links';

  @override
  String get rulesWhenTitle => 'When';

  @override
  String rulesMatchMode(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': 'Any condition matches',
      'other': 'All conditions match',
    });
    return '$_temp0';
  }

  @override
  String get rulesNoConditions =>
      'No conditions: this rule applies to every clip.';

  @override
  String get rulesAddCondition => 'Add condition';

  @override
  String get rulesRemoveCondition => 'Remove condition';

  @override
  String rulesConditionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'content_text': 'Text',
      'content_type': 'Content type',
      'detected_kind': 'Detected kind',
      'source_app': 'Source app',
      'size': 'Size',
      'privacy_marker': 'Privacy marker',
      'capture_origin': 'Origin',
      'other': 'Unknown condition',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'contains',
      'equals': 'is',
      'starts_with': 'starts with',
      'ends_with': 'ends with',
      'matches_regex': 'matches the pattern',
      'other': 'matches',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'does not contain',
      'equals': 'is not',
      'starts_with': 'does not start with',
      'ends_with': 'does not end with',
      'matches_regex': 'does not match the pattern',
      'other': 'does not match',
    });
    return '$_temp0';
  }

  @override
  String rulesListOperator(String negate) {
    String _temp0 = intl.Intl.selectLogic(negate, {
      'true': 'is not',
      'other': 'is',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'is less than',
      'other': 'is more than',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'is not less than',
      'other': 'is not more than',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'lines': 'lines',
      'bytes': 'bytes',
      'other': 'characters',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeValue(int count, String unit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bytes',
      one: '1 byte',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count characters',
      one: '1 character',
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
      'plain_text': 'Plain text',
      'rich_text': 'Rich text',
      'image': 'Image',
      'files': 'Files',
      'color': 'Color',
      'link': 'Link',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String rulesDetectedKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'credential': 'Password or secret',
      'url': 'Web address',
      'email': 'Email address',
      'phone': 'Phone number',
      'code': 'Code',
      'color': 'Color value',
      'json': 'JSON',
      'file_path': 'File path',
      'number': 'Number',
      'one_time_code': 'One-time code',
      'payment_card': 'Payment card number',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String rulesPrivacyMarker(String marker) {
    String _temp0 = intl.Intl.selectLogic(marker, {
      'concealed': 'Concealed',
      'transient': 'Temporary',
      'auto_generated': 'Auto-generated',
      'excluded_from_history': 'Excluded from history',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String rulesCaptureOrigin(String origin) {
    String _temp0 = intl.Intl.selectLogic(origin, {
      'local_copy': 'Copied on this device',
      'received': 'Received from another device',
      'created_in_app': 'Created in CopyPaste',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String get rulesValuePlaceholder => 'Text to look for';

  @override
  String get rulesPatternPlaceholder => 'Pattern, for example ^ticket-[0-9]+';

  @override
  String get rulesPatternHint =>
      'Look-ahead, look-behind and backreferences aren\'t supported.';

  @override
  String get rulesCaseSensitive => 'Match case';

  @override
  String get rulesUnknownConditionNotice =>
      'This condition comes from a newer version of CopyPaste.';

  @override
  String get rulesSourceAppNotice =>
      'On Android, only keyboard and Accessibility captures match.';

  @override
  String get rulesPrivacyMarkerNotice =>
      'Not every system reports every marker.';

  @override
  String get rulesThenTitle => 'Then';

  @override
  String get rulesNoActions => 'Add at least one action.';

  @override
  String get rulesAddAction => 'Add action';

  @override
  String get rulesRemoveAction => 'Remove action';

  @override
  String rulesActionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'dont_save': 'Don\'t save',
      'mark_secret': 'Mark as secret',
      'hide_from_integrations': 'Hide from integrations',
      'delete_after': 'Delete after',
      'add_tags': 'Add tags',
      'transform': 'Transform',
      'other': 'Unknown action',
    });
    return '$_temp0';
  }

  @override
  String rulesActionBlock(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'dont_save_alone': '“Don\'t save” can\'t be combined with other actions.',
      'present': 'This rule already has this action.',
      'other': 'A rule can have up to 8 actions.',
    });
    return '$_temp0';
  }

  @override
  String get rulesUnknownActionNotice =>
      'This action comes from a newer version of CopyPaste.';

  @override
  String get rulesDontSaveWarning =>
      'Matching clips are never stored, indexed or synced.';

  @override
  String rulesMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String rulesHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String rulesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get rulesClearClipboardAtExpiry =>
      'Also clear the clipboard if it still holds this clip.';

  @override
  String get rulesNoTags => 'Create tags in History to use them here.';

  @override
  String get rulesNoTransforms => 'No transforms are available.';

  @override
  String get rulesReplaceClipboard =>
      'Also replace the clipboard with the result';

  @override
  String get rulesOptionsTitle => 'Options';

  @override
  String get rulesEnabledSwitch => 'Enabled';

  @override
  String get rulesStopProcessing =>
      'Stop processing later rules when this one matches';

  @override
  String get rulesRunsOnLabel => 'Runs on';

  @override
  String get rulesAllDevices => 'All devices';

  @override
  String get rulesChosenDevices => 'Chosen devices';

  @override
  String get rulesTestTitle => 'Test';

  @override
  String get rulesSamplePlaceholder => 'Paste or type sample text';

  @override
  String get rulesTestFullSet => 'Test together with all rules';

  @override
  String get rulesRunTest => 'Run test';

  @override
  String get rulesTestFailed => 'Couldn\'t run the test.';

  @override
  String get rulesPreviewHistory => 'Preview against history';

  @override
  String get rulesSaveFailed => 'Couldn\'t save the rule.';

  @override
  String get rulesReadOnlyNotice =>
      'Made by a newer CopyPaste. Update to edit or run it.';

  @override
  String rulesProblem(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'invalid_definition': 'Couldn\'t read the rule.',
      'unsupported_schema': 'This rule needs a newer version of CopyPaste.',
      'unknown_condition_type':
          'This condition needs a newer version of CopyPaste.',
      'unknown_action_type': 'This action needs a newer version of CopyPaste.',
      'too_many_conditions': 'A rule can have up to 20 conditions.',
      'too_many_actions': 'A rule can have up to 8 actions.',
      'too_many_rules': 'Only the first 200 rules run.',
      'no_actions': 'Add at least one action.',
      'conflicting_actions':
          '“Don\'t save” can\'t be combined with other actions.',
      'duplicate_action': 'Each action can be used only once.',
      'empty_value': 'Enter a value.',
      'empty_list': 'Choose at least one value.',
      'too_many_values': 'Choose up to 64 values.',
      'invalid_value': 'This value is not valid.',
      'pattern_too_long': 'Patterns can be up to 2,000 characters.',
      'unsupported_look_around':
          'Look-ahead and look-behind are not supported. Use two conditions with “All conditions match” instead.',
      'unsupported_backreference': 'Backreferences are not supported.',
      'pattern_too_large':
          'This pattern is too complex. Simplify its repetitions.',
      'invalid_pattern': 'This pattern is not valid.',
      'invalid_duration': 'Choose a duration from 1 minute to 90 days.',
      'invalid_tags': 'Choose at least one tag.',
      'invalid_transform': 'Choose a transform.',
      'other': 'This rule has a problem.',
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
      'matched': 'matched',
      'not_matched': 'not matched',
      'unknown': 'unknown',
      'skipped': 'not run',
      'other': 'error',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceCondition(int number) {
    return 'Condition $number';
  }

  @override
  String get rulesTraceNoRules => 'No rule was evaluated.';

  @override
  String get rulesTraceStopped => 'Later rules did not run.';

  @override
  String get rulesTraceUnknownReason =>
      'Unknown for this clip, so it doesn\'t match.';

  @override
  String get rulesTraceRuleError =>
      'Couldn\'t run this rule, so matches are saved as secret.';

  @override
  String get rulesTraceOutcomeTitle => 'Result';

  @override
  String get rulesTraceNoEffect => 'No rule changes this clip.';

  @override
  String get rulesTraceSkipped => 'Not saved';

  @override
  String get rulesTraceSecret => 'Saved as secret';

  @override
  String get rulesTraceHidden => 'Hidden from integrations';

  @override
  String rulesTraceExpires(String duration) {
    return 'Deleted after $duration';
  }

  @override
  String rulesTraceTags(String tags) {
    return 'Tagged $tags';
  }

  @override
  String rulesTraceTransforms(String names) {
    return 'Transformed with $names';
  }

  @override
  String get rulesTraceOutput => 'Transformed text';

  @override
  String get rulesTraceMatches => 'Matched text';

  @override
  String get rulesPreviewTitle => 'Apply to existing clips';

  @override
  String rulesPreviewRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Checking the latest $count clips…',
      one: 'Checking the latest clip…',
    );
    return '$_temp0';
  }

  @override
  String get rulesPreviewNone => 'No recent clip matches this rule.';

  @override
  String rulesPreviewMatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips match',
      one: '1 clip matches',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count would be deleted',
      one: '1 would be deleted',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewSecret(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count would be marked secret',
      one: '1 would be marked secret',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count would be hidden from integrations',
      one: '1 would be hidden from integrations',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count would get a deletion time',
      one: '1 would get a deletion time',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count would be tagged',
      one: '1 would be tagged',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTruncated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Only the latest $count clips were checked.',
      one: 'Only the latest clip was checked.',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewMore(int count) {
    return 'and $count more';
  }

  @override
  String get rulesPreviewNote => 'Nothing changes until you apply.';

  @override
  String get rulesSecretItem => 'Secret clip';

  @override
  String get rulesPreviewCancelled =>
      'The preview was stopped. Nothing changed.';

  @override
  String get rulesPreviewFailed => 'Couldn\'t run the preview.';

  @override
  String rulesApplyDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count clips?',
      one: 'Delete 1 clip?',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyDeleteMessage =>
      'Matching clips are deleted on all your devices. This can\'t be undone.';

  @override
  String get rulesApplyDeleteConfirm => 'Delete and apply';

  @override
  String rulesApplyProgress(int done, int total) {
    return 'Applying: $done of $total';
  }

  @override
  String rulesApplyChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips changed',
      one: '1 clip changed',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips deleted',
      one: '1 clip deleted',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Couldn\'t change $count clips',
      one: 'Couldn\'t change 1 clip',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyCancelled => 'Stopped. Changes made so far stay.';

  @override
  String get historyActionEdit => 'Edit';

  @override
  String get historyActionAddToQueue => 'Add to Paste Queue';

  @override
  String get historyActionSendTo => 'Send to…';

  @override
  String get historySendDialogTitle => 'Send to device';

  @override
  String get historySendDescription =>
      'Sends now, even while automatic sync is paused.';

  @override
  String get historySendNoDevices => 'No paired device has synced yet.';

  @override
  String get historySendAction => 'Send';

  @override
  String get historySentTitle => 'Sent';

  @override
  String get historySendFailedTitle => 'Not sent';

  @override
  String historySendBlocked(String device) {
    return 'Sync settings for $device don\'t allow this clip.';
  }

  @override
  String historySendFailed(String device) {
    return 'Couldn\'t send the clip to $device. Make sure it\'s online and try again.';
  }

  @override
  String get historySendUnavailable => 'Sending isn\'t available right now.';

  @override
  String get historyActionTransform => 'Transform…';

  @override
  String get historyActionExplain => 'Why is this here?';

  @override
  String get historyActionKeep => 'Keep';

  @override
  String get historyActionHideFromIntegrations => 'Hide from integrations';

  @override
  String get historyActionShowToIntegrations => 'Show to integrations';

  @override
  String get historyNewClip => 'New clip';

  @override
  String get historySavedTitle => 'Saved';

  @override
  String get historyEditSaved =>
      'The edited text is a new clip at the top of History.';

  @override
  String historyQueueAddedInOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips joined the queue.',
      one: '1 clip joined the queue.',
    );
    return '$_temp0';
  }

  @override
  String get historyQueueAddFailed =>
      'Couldn\'t add to Paste Queue. Check that it is turned on.';

  @override
  String get historyKeepFailed => 'Couldn\'t keep this clip.';

  @override
  String get historyIntegrationsFailed =>
      'Couldn\'t change what integrations see.';

  @override
  String get historyExplainFailed => 'Couldn\'t load the explanation.';

  @override
  String get historyDeletesSoon => 'Deletes in less than a minute';

  @override
  String historyDeletesInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deletes in $count min',
      one: 'Deletes in 1 min',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deletes in $count h',
      one: 'Deletes in 1 h',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deletes in $count days',
      one: 'Deletes in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get historyProvenanceManual => 'Manual';

  @override
  String get historyProvenanceEdited => 'Edited';

  @override
  String get historyProvenanceTransformed => 'Transformed';

  @override
  String get historyProvenanceModule => 'Module';

  @override
  String historyRuleTag(String name) {
    return '$name (auto)';
  }

  @override
  String get historyMetadataExpiry => 'Deletion';

  @override
  String get historyMetadataRuleTags => 'Automatic tags';

  @override
  String modulesEnableTitle(String module) {
    return 'Enable $module?';
  }

  @override
  String get modulesEnableAccess => 'It will be able to:';

  @override
  String modulesCapability(String capability) {
    String _temp0 = intl.Intl.selectLogic(capability, {
      'history_read': 'Read your clipboard history',
      'clipboard_write': 'Copy to your clipboard',
      'library_write': 'Save snippets and pin clips',
      'snippets': 'Read your snippets',
      'synced_records': 'Sync its data across your devices',
      'local_state': 'Keep its data on this device',
      'prompts': 'Ask you to confirm actions',
      'endpoints': 'Accept connections from local apps',
      'clipboard_read': 'Read the text on your clipboard',
      'other': 'Use a CopyPaste service',
    });
    return '$_temp0';
  }

  @override
  String modulesPromptFrom(String module) {
    return 'From $module';
  }

  @override
  String get modulesUnknownModule => 'Unknown module';

  @override
  String get modulesPromptAnswerFailed => 'Couldn\'t send your answer.';

  @override
  String get modulesPromptNotificationBody => 'Open CopyPaste to answer.';

  @override
  String get clientApprovalTitle => 'Allow this request from another app?';

  @override
  String clientApprovalImportFile(String file) {
    return 'Import $file into History.';
  }

  @override
  String get clientApprovalDeleteAll => 'Delete every unpinned clip.';

  @override
  String clientApprovalBackup(String file) {
    return 'Save a backup of History as $file.';
  }

  @override
  String clientApprovalRestore(String file) {
    return 'Replace History with the backup $file.';
  }

  @override
  String clientApprovalSendClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Send $count clips to your paired devices.',
      one: 'Send 1 clip to your paired devices.',
    );
    return '$_temp0';
  }

  @override
  String clientApprovalRestoreAdd(String file) {
    return 'Add the clips in the backup $file to History.';
  }

  @override
  String clientApprovalImportHistory(String app) {
    return 'Import the clipboard history of $app.';
  }

  @override
  String get clientApprovalHint =>
      'Allow only if you started this, e.g. in a terminal.';

  @override
  String get clientApprovalAllow => 'Allow';

  @override
  String get clientApprovalDeny => 'Don\'t allow';

  @override
  String get modulesUnknownDevice => 'Unknown device';

  @override
  String get modulesChooseDevices => 'Choose devices';

  @override
  String get modulesAddApp => 'Add app';

  @override
  String modulesRemoveApp(String app) {
    return 'Remove $app';
  }

  @override
  String get modulesNoApps => 'No apps chosen';

  @override
  String get settingsSectionDiagnostics => 'Diagnostics';

  @override
  String get settingsSectionDiagnosticsSummary =>
      'Troubleshooting logs. Clipboard content is never logged.';

  @override
  String get diagnosticsSearchPlaceholder => 'Search logs';

  @override
  String get diagnosticsAllLevels => 'All levels';

  @override
  String get diagnosticsAllProcesses => 'All processes';

  @override
  String get diagnosticsLevelError => 'Error';

  @override
  String get diagnosticsLevelWarning => 'Warning';

  @override
  String get diagnosticsLevelInfo => 'Info';

  @override
  String get diagnosticsLevelDebug => 'Debug';

  @override
  String get diagnosticsLevelTrace => 'Trace';

  @override
  String get diagnosticsProcessApp => 'App';

  @override
  String get diagnosticsProcessDaemon => 'Background service';

  @override
  String get diagnosticsRefresh => 'Refresh';

  @override
  String get diagnosticsExport => 'Export';

  @override
  String get diagnosticsExportFileType => 'Text file';

  @override
  String get diagnosticsExported => 'Diagnostics exported';

  @override
  String get diagnosticsExportFailed => 'Export failed';

  @override
  String get diagnosticsExportFailedMessage => 'Couldn\'t save the log file.';

  @override
  String get diagnosticsLoadFailed => 'Couldn\'t load logs';

  @override
  String get diagnosticsEmpty => 'No log entries';

  @override
  String get diagnosticsLogLevelTitle => 'Log level';

  @override
  String get diagnosticsLogLevelDescription =>
      'How much detail is recorded on this device.';

  @override
  String get diagnosticsRecentProblemsTitle => 'Recent problems';

  @override
  String get diagnosticsRecentProblemsDescription =>
      'Failures since CopyPaste started, newest first.';

  @override
  String get diagnosticsRecentProblemsEmpty =>
      'No problems since CopyPaste started';

  @override
  String get diagnosticsTooLargeTitle => 'Copies too large to save';

  @override
  String get diagnosticsTooLargeDescription =>
      'Refused for the size limit since the last start.';

  @override
  String get onboardingAndroidCaptureMethod => 'Detection method';

  @override
  String get onboardingAndroidLogTrigger => 'System log (recommended)';

  @override
  String get onboardingAndroidLogTriggerDescription =>
      'Instant, no extra battery use. Needs Shizuku or ADB access once.';

  @override
  String get onboardingAndroidPolling => 'Polling';

  @override
  String get onboardingAndroidPollingDescription =>
      'Checks every second while the screen is on. Needs only overlay access; uses more battery.';

  @override
  String get onboardingAndroidOverlay => 'Display over other apps';

  @override
  String get onboardingAndroidOverlayDescription =>
      'Lets an invisible 1-pixel window read the clipboard.';

  @override
  String get onboardingAndroidLogAccess => 'Log access';

  @override
  String get onboardingAndroidLogAccessAsking =>
      'When Android asks, allow one-time log access';

  @override
  String get onboardingAndroidLogAccessDenied =>
      'Declined. The overlay check captures instead.';

  @override
  String get onboardingAndroidRestrictedSettings => 'Greyed-out switch?';

  @override
  String get onboardingAndroidRestrictedSettingsDescription =>
      'App info → ⋮ → Allow restricted settings';

  @override
  String get onboardingAndroidAppInfo => 'App info';

  @override
  String get onboardingAndroidAppInfoFailed => 'Couldn\'t open App info.';

  @override
  String get onboardingAndroidScreenshotAccessFailed =>
      'Couldn\'t request photo access.';

  @override
  String get onboardingAndroidOverlaySettingsFailed =>
      'Couldn\'t open overlay settings.';

  @override
  String get onboardingAndroidAccessibility =>
      'Accessibility (CopyPaste Access)';

  @override
  String get onboardingAndroidAccessibilityDescription =>
      'No ADB, no polling. Saves noticed copies with their app.';

  @override
  String get onboardingAndroidAccessApp => 'CopyPaste Access';

  @override
  String get onboardingAndroidAccessAppDescription =>
      'Separate app that alone uses Accessibility';

  @override
  String get onboardingAndroidAccessRestricted => 'Allow restricted settings';

  @override
  String get onboardingAndroidAccessRestrictedDescription =>
      'If blocked: App info → ⋮ → Allow restricted settings';

  @override
  String get onboardingAndroidAccessService => 'Turn on CopyPaste Access';

  @override
  String get onboardingAndroidAccessServiceDescription =>
      'Find it in Accessibility settings.';

  @override
  String get onboardingAndroidAccessTurnOn => 'Turn on';

  @override
  String get onboardingAndroidAccessLimits =>
      'Sees the app in front and Copy taps; may miss some copies.';

  @override
  String get onboardingAndroidAccessDisclosureTitle =>
      'What CopyPaste Access reads';

  @override
  String get onboardingAndroidAccessDisclosureApp => 'Which app is in front.';

  @override
  String get onboardingAndroidAccessDisclosureLabels =>
      'The label of a button you tap, to spot Copy.';

  @override
  String get onboardingAndroidAccessDisclosureNotices =>
      '“Copied” notices from Android and from apps.';

  @override
  String get onboardingAndroidAccessDisclosureNothingElse =>
      'Nothing else on screen, and it keeps nothing.';

  @override
  String get onboardingAndroidAccessDisclosureDevice =>
      'Clips stay on this device, except through your own sync.';

  @override
  String get onboardingAndroidAccessDownloadFailed =>
      'Couldn\'t open the CopyPaste Access download.';

  @override
  String get onboardingAndroidAccessSettingsFailed =>
      'Couldn\'t open settings.';

  @override
  String get settingsBackgroundSyncTitle => 'Background sync';

  @override
  String get settingsBackgroundSyncDescription =>
      'Keep syncing while the app is closed. Shows a notification.';

  @override
  String get settingsBackgroundSyncKeywords =>
      'keep alive persistent service notification battery';

  @override
  String get settingsBackgroundSyncStoppedTitle =>
      'Background sync is not running';

  @override
  String get settingsBackgroundSyncStoppedMessage =>
      'Allow notifications so Android can keep sync running.';

  @override
  String get settingsBackgroundSyncResume => 'Resume sync';

  @override
  String get quickAccessSendShortcutTitle => 'Send clipboard shortcut';

  @override
  String get quickAccessSendShortcutDescription =>
      'Saves the current clipboard and sends it to your devices.';

  @override
  String get quickAccessTransformShortcutTitle =>
      'Transform clipboard shortcut';

  @override
  String get quickAccessTransformShortcutDescription =>
      'Opens transforms for the current clipboard.';

  @override
  String get quickAccessAddToHomeScreen => 'Add to home screen';

  @override
  String get quickAccessShortcutKeywords =>
      'shortcut home screen launcher icon';

  @override
  String fileSetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String get fileSetShowFolder => 'Show folder';

  @override
  String get transfersResume => 'Resume';

  @override
  String get settingsStartInBackgroundTitle => 'Start in background';

  @override
  String get settingsStartInBackgroundDescription =>
      'Keep the window closed at login.';

  @override
  String get settingsWindowGlassTitle => 'Glass effect';

  @override
  String get settingsWindowGlassDescription =>
      'Blur the desktop behind the window when the system allows.';

  @override
  String get settingsRestoreClipboardTitle => 'Restore clipboard on startup';

  @override
  String get settingsRestoreClipboardDescription =>
      'Put the latest clip back on an empty clipboard, unless secret.';

  @override
  String get settingsStorageUsageTitle => 'Storage usage';

  @override
  String get settingsStorageUsageDescription =>
      'Space CopyPaste uses on this device.';

  @override
  String get settingsStorageUsageUnavailable => 'Couldn\'t read storage usage.';

  @override
  String get settingsStorageHistory => 'History';

  @override
  String get settingsStorageFiles => 'Files';

  @override
  String get settingsStorageCaches => 'Caches';

  @override
  String get settingsStorageUpgradeBackups => 'Upgrade backups';

  @override
  String get settingsStorageOther => 'Logs, modules and settings';

  @override
  String get settingsStorageTotal => 'Total';

  @override
  String get settingsClearCacheTitle => 'Clear cache';

  @override
  String get settingsClearCacheDescription =>
      'Remove previews and temporary files. History stays.';

  @override
  String get settingsClearCacheAction => 'Clear';

  @override
  String get settingsClearCacheDoneTitle => 'Cache cleared';

  @override
  String get settingsClearCacheDoneMessage =>
      'Previews are rebuilt when they are needed.';

  @override
  String get settingsClearCacheFailed => 'Couldn\'t clear the cache.';

  @override
  String get settingsDataFolderTitle => 'Data folder';

  @override
  String get settingsDataFolderDescription =>
      'Show where history, backups and modules are kept.';

  @override
  String get settingsLogsFolderTitle => 'Logs folder';

  @override
  String get settingsOpenFolderAction => 'Open';

  @override
  String get settingsOpenFolderFailed => 'Couldn\'t open the folder.';

  @override
  String get settingsConfirmDeleteTitle => 'Confirm before deleting';

  @override
  String get settingsConfirmDeleteDescription =>
      'Ask before deleting one clip. Deleting several always asks.';

  @override
  String get settingsUpgradeBackupsTitle => 'Upgrade backups';

  @override
  String get settingsUpgradeBackupsDescription =>
      'Encrypted backups made before data upgrades. Latest 5 kept.';

  @override
  String get settingsUpgradeBackupsEmpty => 'No upgrade backups yet.';

  @override
  String settingsUpgradeBackupEntry(String date, String size) {
    return '$date · $size';
  }

  @override
  String get settingsUpgradeBackupRestoreAction => 'Restore';

  @override
  String get settingsUpgradeBackupRestoreTitle => 'Restore this backup?';

  @override
  String settingsUpgradeBackupRestoreMessage(String date) {
    return 'History is replaced with the copy made on $date. Clips added since then are removed.';
  }

  @override
  String get settingsDownloadUpdatesTitle => 'Download updates in background';

  @override
  String get settingsDownloadUpdatesDescription =>
      'Download and verify updates ahead so installing is instant.';

  @override
  String get settingsWhatsNewTitle => 'What\'s new';

  @override
  String get settingsWhatsNewDescription => 'Release notes for this version';

  @override
  String get settingsDocumentationTitle => 'Documentation';

  @override
  String get settingsDocumentationDescription =>
      'Guides and answers to common questions';

  @override
  String get settingsReportProblemTitle => 'Report a problem';

  @override
  String get settingsReportProblemDescription =>
      'Opens a prefilled GitHub issue; you choose what to add';

  @override
  String get settingsOpenPageAction => 'Open';

  @override
  String get settingsReportProblemAction => 'Report';

  @override
  String get settingsHelpKeywords => 'help feedback bug issue changelog github';

  @override
  String get settingsPageOpenFailed =>
      'Couldn\'t open the page in your browser.';

  @override
  String settingsUpdateDownloadedReady(String available) {
    return 'CopyPaste $available is downloaded and ready to install.';
  }

  @override
  String get devicesSpaceTitle => 'Your space';

  @override
  String get devicesLocalNetworkTitle => 'Nearby devices';

  @override
  String get devicesLocalNetworkDescription =>
      'Needed to pair and sync on this Wi-Fi';

  @override
  String devicesSpaceSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices',
      one: 'Only this device',
    );
    return '$_temp0';
  }

  @override
  String get devicesSpaceKeyPending =>
      'Offline devices get the new key when they come online.';

  @override
  String get devicesSpaceWaitingForKey => 'Needs new key';

  @override
  String get devicesNewBadge => 'New';

  @override
  String devicesAddedBy(String name) {
    return 'Added by $name';
  }

  @override
  String get devicesJoinedWithAccount => 'Joined with the cloud account';

  @override
  String get devicesSpaceRemovedTitle => 'Not in a space';

  @override
  String get devicesSpaceRemovedMessage =>
      'This device was removed or left. Its history stays here.';

  @override
  String get devicesSpaceJoin => 'Join a space';

  @override
  String get devicesRemoveFromSpace => 'Remove from space';

  @override
  String devicesRemoveDialogTitle(String device) {
    return 'Remove $device?';
  }

  @override
  String get devicesRemoveDialogMessage =>
      'It is removed on all your devices and can\'t read anything synced from now on.';

  @override
  String get devicesRemoveKeepPrompt =>
      'These devices are removed too. Check any to keep.';

  @override
  String get devicesRemoveNewPassphrase =>
      'New sync passphrase, such as four random words';

  @override
  String get devicesRemoveNewPassphraseHint =>
      'The removed device knows your passphrase and session.';

  @override
  String get devicesRemoveSignOutOthers =>
      'Sign other devices out of the cloud account';

  @override
  String get devicesPassphraseTooShort => 'Use at least 12 characters.';

  @override
  String get devicesLeaveSpace => 'Leave space';

  @override
  String get devicesLeaveDialogTitle => 'Leave this space?';

  @override
  String get devicesLeaveDialogMessage =>
      'Your other devices remove this one. Its history stays here.';

  @override
  String get devicesLeave => 'Leave';

  @override
  String get onboardingSpaceTitle => 'Your devices';

  @override
  String get onboardingSpaceSubtitle =>
      'Sync your clipboard between your own devices. Everything stays encrypted.';

  @override
  String get onboardingDevicesFirstTitle => 'This is my first device';

  @override
  String get onboardingDevicesFirstDescription =>
      'Pair others later from Devices.';

  @override
  String get onboardingDevicesPairTitle => 'Pair with another device';

  @override
  String get onboardingDevicesPairDescription => 'CopyPaste is already on it.';

  @override
  String get onboardingSpaceLater => 'Later';

  @override
  String get onboardingBadgeSetup => 'Setup';

  @override
  String get onboardingBadgeDevices => 'Devices';

  @override
  String get onboardingPairSkip => 'Later';

  @override
  String get onboardingPairInterruptedTitle => 'Pairing didn\'t finish';

  @override
  String get onboardingPairInterruptedMessage =>
      'Try again, or continue and pair later in Devices.';

  @override
  String get settingsSectionShortcuts => 'Shortcuts';

  @override
  String get settingsSectionShortcutsSummary =>
      'Global keyboard shortcuts. Switch off any you do not use.';

  @override
  String get shortcutsTitle => 'Keyboard shortcuts';

  @override
  String get shortcutsSettingDescription => 'Every app shortcut in one list';

  @override
  String get shortcutsShowAction => 'Show';

  @override
  String get shortcutsRefresh => 'Refresh';

  @override
  String get shortcutsCloseOverlay => 'Close panel or page';

  @override
  String get shortcutsFullScreen => 'Full screen';

  @override
  String get shortcutsCloseWindow => 'Close window';

  @override
  String get shortcutsMoveSelection => 'Previous or next clip';

  @override
  String get shortcutsFirstLast => 'First or last clip';

  @override
  String get shortcutsPage => 'Previous or next page';

  @override
  String get shortcutsSelectAll => 'Select all';

  @override
  String get shortcutsInvertPaste => 'Copy instead of paste, or the reverse';

  @override
  String get shortcutsPickClip => 'Paste clip 1 to 9';

  @override
  String get shortcutsNextTab => 'Next or previous tab';

  @override
  String get settingsShortcutEnabledLabel => 'Switch off this shortcut';

  @override
  String get settingsWelcomeTourTitle => 'Welcome tour';

  @override
  String get settingsWelcomeTourDescription =>
      'Walk through the first-run setup again.';

  @override
  String get settingsWelcomeTourAction => 'Show again';

  @override
  String get modulesDetails => 'Details';

  @override
  String get modulesDetailsInstructions => 'How to use';

  @override
  String get modulesDetailsFeatures => 'What it adds';

  @override
  String get modulesDetailsSearch =>
      'Finds clips by meaning with a local model.';

  @override
  String get modulesDetailsPermissions => 'Permissions';

  @override
  String get modulesDetailsPermissionsPending =>
      'Listed after install. You confirm them when you enable the module.';

  @override
  String get modulesDetailsNoPermissions => 'Needs no permissions.';

  @override
  String get modulesDetailsInformation => 'Information';

  @override
  String get modulesDetailsVersion => 'Version';

  @override
  String get modulesDetailsSize => 'Size';

  @override
  String get modulesDetailsRequirements => 'Requirements';

  @override
  String get modulesDetailsStatus => 'Status';

  @override
  String get errorUnexpected => 'Something went wrong. Try again.';

  @override
  String get errorRuntimeUnavailable =>
      'CopyPaste isn\'t running in the background. Restart the app.';

  @override
  String get errorRuntimeStartFailed =>
      'Couldn\'t start the CopyPaste background service. Restart the app.';

  @override
  String get errorRuntimeStarting =>
      'CopyPaste is still starting. Try again in a moment.';

  @override
  String get errorRuntimeTimeout =>
      'CopyPaste didn\'t respond in time. Try again.';

  @override
  String get errorRuntimeMismatch =>
      'CopyPaste was updated. Restart the app to finish.';

  @override
  String get errorPeerUnreachable =>
      'Couldn\'t reach the other device. Check that it\'s online.';

  @override
  String get errorPeerVersion =>
      'The other device runs an incompatible CopyPaste version. Update both devices.';

  @override
  String get errorRateLimited =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get errorPairingLimit =>
      'Up to 16 devices can be paired. Remove one first.';

  @override
  String devicesSyncFailedWith(String devices) {
    return 'Couldn\'t sync with $devices.';
  }

  @override
  String get transfersUnavailableTitle => 'Couldn\'t load transfers';

  @override
  String get historyTagsLoadFailedTitle => 'Couldn\'t load tags';

  @override
  String get settingsEraseAllDataTitle => 'Delete all data';

  @override
  String get settingsEraseAllDataDescription =>
      'Removes history, settings and the encryption key, then quits.';

  @override
  String get settingsEraseAllDataAction => 'Delete all';

  @override
  String get settingsEraseAllDataConfirmTitle => 'Delete all CopyPaste data?';

  @override
  String get settingsEraseAllDataConfirmMessage =>
      'History, files, settings and the encryption key on this device will be deleted and CopyPaste will close. Paired devices and cloud copies stay. This can\'t be undone.';

  @override
  String get settingsEraseAllDataFailed =>
      'Couldn\'t delete some CopyPaste data.';
}
