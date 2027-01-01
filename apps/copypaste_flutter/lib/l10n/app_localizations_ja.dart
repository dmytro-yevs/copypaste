// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get commonCancel => 'キャンセル';

  @override
  String get commonClose => '閉じる';

  @override
  String get commonDone => '完了';

  @override
  String get commonRetry => 'もう一度試す';

  @override
  String get commonTryAgain => 'もう一度試す';

  @override
  String get commonCopy => 'コピー';

  @override
  String get commonDelete => '削除';

  @override
  String get commonSave => '保存';

  @override
  String get commonContinue => '続ける';

  @override
  String get commonBack => '戻る';

  @override
  String get commonOpenSettings => '設定を開く';

  @override
  String get commonLoading => '読み込み中';

  @override
  String get commonApply => '適用';

  @override
  String get commonClear => 'クリア';

  @override
  String get commonUndo => '元に戻す';

  @override
  String get commonPin => 'ピン留め';

  @override
  String get commonEnable => '有効にする';

  @override
  String get commonChoose => '選択';

  @override
  String get commonListSeparator => '、';

  @override
  String get commonDetailSeparator => ' · ';

  @override
  String get settingsLanguageTitle => '言語';

  @override
  String get settingsLanguageDescription => 'CopyPaste のインターフェイスの言語を選択します。';

  @override
  String get settingsLanguageSystem => 'システムのデフォルト';

  @override
  String get settingsLanguageKeywords =>
      '言語 ロケール 翻訳 インターフェイス language locale translation interface';

  @override
  String get settingsRuntimeLaunchAtLoginUpdateFailed =>
      'ログイン時の起動を更新できませんでした。もう一度お試しください。';

  @override
  String get settingsRuntimeStartupSettingsOpenFailed => 'システムの起動設定を開けませんでした。';

  @override
  String get settingsRuntimeRefreshFailed => '設定を再読み込みできませんでした。もう一度お試しください。';

  @override
  String get settingsRuntimeAppAlreadyExcluded => 'そのアプリはすでに除外されています。';

  @override
  String get settingsRuntimeChangeFailed => '要求された変更を完了できませんでした。';

  @override
  String get settingsRuntimeCapturePermissionsIncomplete =>
      'クリップボードの記録を再開するには、必要な権限の設定を完了してください。';

  @override
  String get settingsRuntimeCaptureStopUnconfirmed =>
      'クリップボードの記録は一時停止中です。Android の記録サービスから停止の確認がありませんでした。';

  @override
  String get settingsRuntimeNotificationPermissionRequired =>
      '記録の通知を有効にするには、通知の許可が必要です。';

  @override
  String get settingsRuntimeSavedSettingsUnreadable =>
      'CopyPaste は保存された設定を読み取れませんでした。保護用の値が適用されています。設定を確認して保存し、修復してください。';

  @override
  String get settingsRuntimeSettingsRecovered =>
      'CopyPaste は読み取れなかった設定を保護用の値で復旧しました。設定を確認して保存し、修復してください。';

  @override
  String get settingsRuntimeExcludedAppIdInvalid =>
      'アプリ識別子は空にできず、256 バイト以下である必要があります。';

  @override
  String get settingsRuntimeExcludedAppsLimit => '除外できるアプリは 256 個までです。';

  @override
  String get settingsRuntimeAutoPasteUpdateFailed => '自動ペーストを更新できませんでした。';

  @override
  String get settingsRuntimeShortcutRegisterFailed => 'そのショートカットを登録できませんでした。';

  @override
  String get settingsRuntimeShortcutPauseFailed => '現在のショートカットを一時停止できませんでした。';

  @override
  String get settingsRuntimeShortcutRestoreFailed => 'ショートカットを復元できませんでした。';

  @override
  String get settingsRuntimeQuickPasteOpenFailed => 'Quick Paste を開けませんでした。';

  @override
  String get settingsRuntimeAccessibilityRequestFailed =>
      'アクセシビリティの許可を要求できませんでした。';

  @override
  String get settingsRuntimeLinuxIntegrationRefreshFailed =>
      'Linux 統合の状態を更新できませんでした。';

  @override
  String get settingsRuntimeClipboardInputNotGranted =>
      'クリップボード入力の許可が得られませんでした。';

  @override
  String get settingsRuntimeClipboardInputRequestFailed =>
      'クリップボード入力の許可を要求できませんでした。';

  @override
  String get settingsRuntimeDesktopIntegrationSetupOpenFailed =>
      'デスクトップ統合のセットアップを開けませんでした。';

  @override
  String get settingsRuntimeTextHistoryFileType => 'CopyPaste テキスト履歴';

  @override
  String get settingsRuntimeEncryptedBackupFileType => 'CopyPaste 暗号化バックアップ';

  @override
  String get settingsPortableBackupFileType => 'CopyPaste ポータブルバックアップ';

  @override
  String get settingsRuntimeNotificationImage => '画像';

  @override
  String settingsRuntimeNotificationImageSize(int width, int height) {
    return '画像 · $width × $height';
  }

  @override
  String get settingsRuntimeNotificationFile => 'ファイル';

  @override
  String get updateRestoreInstallationFailed =>
      'CopyPaste はアップデートのインストール状態を復元できませんでした。';

  @override
  String get updateLinuxAutomaticUnsupported => 'この Linux 環境では自動アップデートできません。';

  @override
  String get updateMacosPackageMissing =>
      'このリリースには署名済みの macOS アップデートパッケージがありません。';

  @override
  String get updateInstalledVersionInvalid =>
      'インストールされている CopyPaste のバージョンが無効です。';

  @override
  String get updateCheckUnreachable =>
      'CopyPaste は GitHub に接続できず、アップデートを確認できませんでした。';

  @override
  String get updateCheckTimedOut => 'アップデートの確認がタイムアウトしました。';

  @override
  String get updateCheckDeviceFailed => 'CopyPaste はこのデバイスでアップデートを確認できませんでした。';

  @override
  String get updateCheckFailed => 'CopyPaste はアップデートを確認できませんでした。';

  @override
  String get updateDownloadFailed => 'CopyPaste はアップデートをダウンロードできませんでした。';

  @override
  String get updateDownloadTimedOut => 'アップデートのダウンロードがタイムアウトしました。';

  @override
  String get updateInstallFailed => 'CopyPaste はアップデートをインストールできませんでした。';

  @override
  String get updateContinueInAndroidInstaller =>
      'Android のシステムインストーラで続行してください。';

  @override
  String get updateContinueInPackageManager => 'システムのパッケージマネージャで続行してください。';

  @override
  String get updateInstallerStarting => 'インストーラを起動しています。';

  @override
  String get updatePermissionRequiredAndroid =>
      'Android の設定で CopyPaste にアプリのインストールを許可してから、続行してください。';

  @override
  String get updatePermissionRequiredLinux =>
      'このアップデートをインストールするには、システムのパッケージマネージャで認証してください。';

  @override
  String get updatePermissionRequired =>
      'CopyPaste にこのアップデートのインストールを許可してから、続行してください。';

  @override
  String get updateRestartRequired =>
      'アップデートがインストールされました。使用するには CopyPaste を再起動してください。';

  @override
  String get updateRestarting => 'CopyPaste を再起動しています。';

  @override
  String get updateRestartFailed => 'CopyPaste を再起動できませんでした。もう一度お試しください。';

  @override
  String get updateReleasePageOpenFailed => 'CopyPaste はリリースページを開けませんでした。';

  @override
  String get updatePackageInvalid =>
      'ダウンロードしたアップデートは有効な CopyPaste パッケージではありません。';

  @override
  String get updateSignatureInvalid => 'ダウンロードしたアップデートの署名が無効です。';

  @override
  String get updateDowngradeRefused => 'ダウンロードしたパッケージはこのバージョンより新しくありません。';

  @override
  String get updateHomebrewRequired =>
      'ここでアップデートするには、Homebrew で CopyPaste をインストールしてください。';

  @override
  String get updateInstallationCancelled => 'アップデートのインストールがキャンセルされました。';

  @override
  String get updateInstallationBlocked =>
      'デバイス保護機能（Play Protect、Auto Blocker）がこのアップデートをブロックしました。そちらで許可してから、再確認してください。';

  @override
  String get updateAutoBlockerBlocked =>
      'Samsung の Auto Blocker がこのアップデートをブロックしました。';

  @override
  String get updateAutoBlockerTitle => 'Auto Blocker をオフにする';

  @override
  String get updateAutoBlockerDescription => 'アップデート後にオンに戻してください。';

  @override
  String get updateDeveloperUnverified =>
      'Android がこのアップデートをブロックしました：デベロッパーが未確認です。';

  @override
  String get updateVerificationUnavailable =>
      'Android がこのアップデートを確認できませんでした。オンラインで再試行してください。';

  @override
  String get updateUnverifiedAllowTitle => '未確認のデベロッパーのアプリを許可';

  @override
  String get updateUnverifiedAllowDescription =>
      '開発者向けオプションで設定。初回のみ 24 時間待機します。';

  @override
  String get updateInstallGuideAction => 'インストールガイド';

  @override
  String get updateAdbInstallTitle => 'パソコンからインストール';

  @override
  String get updateInstallationConflict => 'アップデートがインストール済みのアプリと競合しています。';

  @override
  String get updateInstallationIncompatible => 'このアップデートはこのデバイスと互換性がありません。';

  @override
  String get updateInstallationStorage =>
      'アップデートをインストールするには、ストレージの空き容量を増やしてください。';

  @override
  String get updateInstallationInterrupted =>
      'アップデートのインストールが中断されました。もう一度お試しください。';

  @override
  String get updateInstallationBusy => 'すでに別のアップデートをインストール中です。';

  @override
  String get updatePackageDetailsInvalid => 'アップデートパッケージの情報が無効です。';

  @override
  String get updateIntegrityCheckFailed => 'ダウンロードしたアップデートの整合性チェックに失敗しました。';

  @override
  String get updateInstallerLaunchFailed =>
      'CopyPaste はシステムのインストーラを起動できませんでした。';

  @override
  String get updateInstallLocationTranslocated =>
      'アップデートするには、CopyPaste を「アプリケーション」フォルダに移動し、そこから開いてください。';

  @override
  String get updateInstallLocationUnwritable =>
      'CopyPaste は現在のフォルダで自身を置き換えられません。リリースページからアップデートしてください。';

  @override
  String get updateReplacementBlocked =>
      'macOS によって CopyPaste の置き換えがブロックされました。「アプリ管理」設定で許可するか、リリースページを使用してください。';

  @override
  String get updatePackageNotDownloadable =>
      'このプラットフォームでは、ダウンロード可能なアップデートパッケージを使用しません。';

  @override
  String get updatePackageSizeInvalid => 'アップデートパッケージのサイズが無効です。';

  @override
  String get updateUpdaterSignatureInvalid => 'ダウンロードしたアップデートのアップデータ署名が無効です。';

  @override
  String get updatePackageUrlUntrusted => 'アップデートパッケージの URL は信頼されていません。';

  @override
  String get updateDownloadLeftGitHub => 'アップデートのダウンロードが GitHub 外にリダイレクトされました。';

  @override
  String get updateDownloadTooManyRedirects => 'アップデートのダウンロードでリダイレクトが多すぎます。';

  @override
  String get updatePackageTooLarge => 'アップデートパッケージが大きすぎます。';

  @override
  String get updateSignatureSizeInvalid => 'アップデータ署名のサイズが無効です。';

  @override
  String get updateMetadataInvalid => 'GitHub から無効なアップデートメタデータが返されました。';

  @override
  String get updateMetadataTooLarge => 'アップデートメタデータが大きすぎます。';

  @override
  String get quickPasteActionFailedTitle => '操作に失敗しました';

  @override
  String get quickPasteOpenAppSemantics => 'CopyPaste を開く';

  @override
  String get quickPasteToggleClipDetails => 'クリップの詳細を表示または非表示';

  @override
  String get quickPasteSearchPlaceholder => '入力して検索…';

  @override
  String get quickPasteHistoryUnavailable => '履歴を利用できません';

  @override
  String get quickPasteNoClipsFound => 'クリップが見つかりません';

  @override
  String get quickPasteLoadMore => 'さらに読み込む';

  @override
  String get quickPasteTransferFailed => '失敗';

  @override
  String get quickPasteClipUnavailable => 'クリップを利用できません';

  @override
  String get quickPasteFileFallbackName => 'ファイル';

  @override
  String get quickPastePathUnavailable => 'パス不明';

  @override
  String get quickPasteSettings => '設定…';

  @override
  String get quickPasteAbout => 'CopyPaste について';

  @override
  String get quickPasteQuit => '終了';

  @override
  String get quickPasteClearHistory => '履歴を消去…';

  @override
  String get quickPasteClearHistoryTitle => '履歴を消去しますか？';

  @override
  String get quickPasteClearHistoryMessage =>
      'ピン留めしたクリップは残ります。ペアリングしたデバイスでも消去されます。';

  @override
  String get quickPasteClearHistoryFailed => '履歴を削除できませんでした。';

  @override
  String get quickPasteAboutDescription =>
      'macOS、Android、Windows、Linux で使えるプライベートなクリップボード履歴。';

  @override
  String get quickPasteMoreActions => 'その他の操作';

  @override
  String get quickPasteHintPaste => '貼り付け';

  @override
  String get quickPasteHintPlainText => 'プレーンテキスト';

  @override
  String get quickPasteHintTransform => '変換';

  @override
  String get transfersTitle => '転送';

  @override
  String transfersActiveTooltip(int count, String written, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '転送中 $count 件',
    );
    return '$_temp0 · $written / $total';
  }

  @override
  String transfersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件が進行中',
    );
    return '$_temp0';
  }

  @override
  String get transfersShowLatest => '最新';

  @override
  String get transfersShowEarlier => '以前';

  @override
  String get transfersClearCompletedHistory => '履歴を消去';

  @override
  String get transfersEmptyTitle => '転送はありません';

  @override
  String get transfersEmptyMessage => 'ファイルのインポート、ダウンロード、送信がここに表示されます。';

  @override
  String transfersSpeed(String size) {
    return '$size/秒';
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
  String get transfersRemoveFromHistory => '履歴から削除';

  @override
  String get transfersCancelDownload => 'ダウンロードをキャンセル';

  @override
  String get transfersShowFile => 'ファイルを表示';

  @override
  String get transfersHiddenFile => '非表示のファイル';

  @override
  String get transfersPhaseSending => '送信中';

  @override
  String get transfersPhaseDownloading => 'ダウンロード中';

  @override
  String get transfersPhaseAdding => '追加中';

  @override
  String get transfersPhaseAdded => '追加済み';

  @override
  String get transfersPhaseSent => '送信済み';

  @override
  String get transfersPhaseCompleted => '完了';

  @override
  String get transfersPhaseCancelled => 'キャンセル済み';

  @override
  String get transfersPhaseInterrupted => '中断';

  @override
  String get transfersPhaseFailed => '失敗';

  @override
  String get transfersUpdatesUnavailable => '転送の更新を受信できません。開き直して更新してください。';

  @override
  String get transfersUpdatesLoadFailed => '転送の最新状態を読み込めませんでした。';

  @override
  String get transfersRetryFailed => 'このファイルを再試行できませんでした。';

  @override
  String get transfersClearHistoryFailed => '転送履歴を消去できませんでした。';

  @override
  String get transfersRemoveRecordFailed => 'この履歴レコードを削除できませんでした。';

  @override
  String get transfersCancelFailed => '転送をキャンセルできませんでした。まだ実行中の可能性があります。';

  @override
  String get transfersSavedFileUnavailable =>
      '保存したファイルが見つかりません。移動または削除された可能性があります。';

  @override
  String notificationsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '未読の通知 $count 件',
      zero: '通知',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => '通知';

  @override
  String get notificationsClearRead => '既読の通知を消去';

  @override
  String get notificationsEmptyTitle => '通知はありません';

  @override
  String get notificationsEmptyMessage => 'ペアリングリクエストとその結果がここに表示されます。';

  @override
  String get notificationsSystemAlertTitle => 'システム通知';

  @override
  String get notificationsReview => '確認';

  @override
  String get notificationsConnectionRequest => 'ペアリングリクエスト';

  @override
  String get notificationsConfirmConnection => 'ペアリングを確認';

  @override
  String get notificationsDeviceConnected => 'デバイスをペアリングしました';

  @override
  String get notificationsConnectionRejected => 'ペアリングが拒否されました';

  @override
  String get notificationsConnectionCancelled => 'ペアリングがキャンセルされました';

  @override
  String get notificationsConnectionRequestExpired => 'ペアリングリクエストの期限が切れました';

  @override
  String get notificationsConnectionFailed => 'ペアリングに失敗しました';

  @override
  String get notificationsNearbyDevice => '近くのデバイス';

  @override
  String get notificationsPermissionDenied =>
      'バックグラウンドでリクエストを受け取るには、OS の設定でシステム通知を許可してください。';

  @override
  String get notificationsAllow => '通知を許可';

  @override
  String get notificationsSystemUnavailable =>
      'システム通知を利用できません。ペアリングリクエストは引き続きここに表示されます。';

  @override
  String get platformCaptureStateUnavailable => '利用不可';

  @override
  String get platformCaptureStatePaused => '一時停止中';

  @override
  String get platformCaptureStateRunning => '記録中';

  @override
  String get platformCaptureStateHeld => 'ブロック中';

  @override
  String get platformCaptureStateStopped => '停止中';

  @override
  String get platformCaptureActionUnavailable => '記録を利用できません';

  @override
  String get platformCaptureActionResume => '記録を再開';

  @override
  String get platformCaptureActionPause => '記録を一時停止';

  @override
  String get platformCaptureActionShowCause => '記録がブロックされている理由を表示';

  @override
  String get platformCaptureActionResumeStopped => '記録を再開（停止中）';

  @override
  String get platformTraySettings => '設定';

  @override
  String get platformTrayQuit => '終了';

  @override
  String get platformWindowControlsUnavailable =>
      'デスクトップのウインドウ操作を利用できません。CopyPaste は表示されたままになります。';

  @override
  String get platformTrayUnavailable =>
      'システムトレイを利用できません。CopyPaste を開いたままにして、もう一度試すか終了してください。';

  @override
  String get platformQuitFailed => 'CopyPaste を終了できませんでした。';

  @override
  String get platformVisibilityChangeFailed =>
      'アプリの表示状態を変更できませんでした。もう一度お試しください。';

  @override
  String get platformCaptureNotificationTitle => 'クリップボードを保存しました';

  @override
  String get platformCaptureNotificationBody => '新しいクリップが CopyPaste に追加されました。';

  @override
  String get captureTooLargeTitle => 'コピーが大きすぎて保存されませんでした';

  @override
  String get platformPairingNotificationTitle => 'ペアリングリクエスト';

  @override
  String platformPairingNotificationBody(String peerName) {
    return '$peerName がペアリングを求めています。CopyPaste を開いてコードを照合し、確認してください。';
  }

  @override
  String get platformPairingNotificationChannelName => 'デバイスのペアリングリクエスト';

  @override
  String get platformPairingNotificationChannelDescription =>
      '近くのデバイスからのペアリングリクエスト';

  @override
  String get platformNotificationDefaultAction => '開く';

  @override
  String get platformFilesSelectionFailed => 'ファイルを選択できませんでした。';

  @override
  String get platformFilesOnlyRegular => 'インポートできるのは通常のファイルのみです。';

  @override
  String get platformFilePickerBusy => 'ファイル選択画面はすでに開いています。';

  @override
  String get platformFilePickerClosed => 'ファイル選択画面が閉じられました。';

  @override
  String get platformFolderSelectionFailed => 'フォルダを選択できませんでした。';

  @override
  String get platformFolderUnavailable => '選択したフォルダを使用できませんでした。';

  @override
  String get platformFileOverSizeLimit => 'ファイルが設定のサイズ上限を超えています。';

  @override
  String get platformFileReadFailed => 'ファイルを読み取れませんでした。アクセス権と空き容量を確認してください。';

  @override
  String get platformSelectedFilesUnreadable => '選択したファイルを読み取れませんでした。';

  @override
  String get platformModulesUnavailable => 'このデバイスではモジュールを利用できません。';

  @override
  String get platformSmsAccessConfigureFailed => 'SMS へのアクセスを設定できませんでした。';

  @override
  String get platformSmsAccessVerifyFailed => 'SMS へのアクセスを確認できませんでした。';

  @override
  String get platformSmsAppMissing => '先に CopyPaste SMS をインストールしてください。';

  @override
  String get platformSmsShizukuUnavailable =>
      'Shizuku を起動するか、ADB の設定コマンドを使用してください。';

  @override
  String get platformSmsAccessDenied =>
      'SMS へのアクセスが許可されませんでした。権限を確認するか、ADB で設定してください。';

  @override
  String get platformSmsAppDownloadFailed => 'CopyPaste SMS のダウンロードを開けませんでした。';

  @override
  String get platformUpdatesUnavailableHere => 'ここではアプリのアップデートを利用できません。';

  @override
  String get platformUpdateVersionUnavailable => 'インストールされているバージョンを取得できません。';

  @override
  String get platformUpdatesUnavailableInstallation =>
      'このインストールではアプリのアップデートを利用できません。';

  @override
  String get platformUpdateLinuxUnsupported => 'この Linux 環境では自動アップデートできません。';

  @override
  String get platformUpdateLinuxArchitectureMismatch =>
      'この Linux アップデートは実行中のアーキテクチャと一致しません。';

  @override
  String get platformUpdateMacosUnsupported => 'この macOS 環境では自動アップデートできません。';

  @override
  String get platformUpdateUnsignedInstallation =>
      'ここでアップデートするには、署名済みの CopyPaste をインストールしてください。';

  @override
  String get platformUpdateAppImageNotWritable =>
      'ここでアップデートするには、書き込み可能な AppImage として CopyPaste をインストールしてください。';

  @override
  String get platformUpdateArchitectureUnsupported =>
      'このアーキテクチャでは自動アップデートを利用できません。';

  @override
  String get platformUpdatePackageSourceMissing =>
      'このインストールには信頼できるパッケージの提供元がありません。';

  @override
  String get platformUpdatePackageSourceInvalid => 'このインストールのパッケージ情報が無効です。';

  @override
  String get platformUpdatePackageKitUnavailable => 'PackageKit サービスを利用できません。';

  @override
  String get platformUpdatePackageKitUnsupported =>
      'このシステムの PackageKit はローカルパッケージをインストールできません。';

  @override
  String get platformUpdateStartFailed => 'CopyPaste はアップデートを開始できませんでした。';

  @override
  String get platformGlobalShortcutDescription => 'Quick Paste を開く';

  @override
  String get settingsSectionGeneral => '一般';

  @override
  String get settingsSectionAppearance => '外観';

  @override
  String get settingsThemeTitle => 'テーマ';

  @override
  String get settingsThemeDescription => 'ライト、ダーク、またはシステムに合わせる。';

  @override
  String get settingsThemeKeywords => 'ダークモード ライトモード 配色';

  @override
  String get settingsThemeSystem => 'システム';

  @override
  String get settingsThemeLight => 'ライト';

  @override
  String get settingsThemeDark => 'ダーク';

  @override
  String get settingsAccentTitle => 'アクセントカラー';

  @override
  String get settingsAccentDescription => '選択項目と現在の場所を強調します。';

  @override
  String get settingsAccentKeywords => '強調色 色合い';

  @override
  String get settingsAccentSystem => 'システム';

  @override
  String get settingsAccentStandard => 'デフォルト';

  @override
  String get settingsAccentPurple => 'パープル';

  @override
  String get settingsAccentPink => 'ピンク';

  @override
  String get settingsAccentRed => 'レッド';

  @override
  String get settingsAccentOrange => 'オレンジ';

  @override
  String get settingsAccentYellow => 'イエロー';

  @override
  String get settingsAccentGreen => 'グリーン';

  @override
  String get settingsAccentTeal => 'ティール';

  @override
  String get settingsAccentGraphite => 'グラファイト';

  @override
  String get settingsSectionClipboard => 'クリップボード';

  @override
  String get settingsSectionPrivacy => 'プライバシー';

  @override
  String get settingsSectionQuickPaste => 'Quick Paste';

  @override
  String get settingsSectionSync => '同期';

  @override
  String get settingsSectionNotifications => '通知';

  @override
  String get settingsSectionData => 'データ';

  @override
  String get settingsSectionModules => 'モジュール';

  @override
  String get settingsSectionRules => 'コンテンツルール';

  @override
  String get settingsSectionRulesSummary => 'クリップを自動でタグ付け、スキップ、保護、期限切れにします。';

  @override
  String get settingsSectionQuickAccess => 'クイックアクセス';

  @override
  String get settingsSectionTransforms => 'テキスト変換';

  @override
  String get settingsGroupApp => 'アプリ';

  @override
  String get settingsGroupCapture => '記録';

  @override
  String get settingsGroupPasting => '貼り付け';

  @override
  String get settingsGroupSyncAndData => '同期とデータ';

  @override
  String get settingsGroupExtensions => '拡張機能';

  @override
  String get settingsGroupSupport => 'サポート';

  @override
  String get pasteQueueSettingsTitle => 'Paste Queue';

  @override
  String get pasteQueueSettingsSummary => '複数のクリップを集めて順番に貼り付けます。';

  @override
  String pasteQueuePasted(int position, int total) {
    return '$total 件中 $position 件目を貼り付けました';
  }

  @override
  String pasteQueueCopied(int position, int total) {
    return '$total 件中 $position 件目をクリップボードに置きました';
  }

  @override
  String pasteQueuePastedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件を貼り付けました',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueCopiedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件をクリップボードに置きました',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueFinished => 'キューが完了しました';

  @override
  String pasteQueueAdded(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '追加しました。キューに $total 件',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueNothingToPaste => 'キューが空のため、何も貼り付けていません';

  @override
  String get pasteQueueMixed => '「すべて貼り付け」はテキストのみ、またはファイルのみのキューで使えます';

  @override
  String get pasteQueueSeveralFiles => 'ファイルは 1 つずつ貼り付けてください。';

  @override
  String pasteQueueUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件は利用できなくなりました',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCopyOnlyTitle => '「次を貼り付け」はコピーのみ行います';

  @override
  String get pasteQueueAccessibilityMessage =>
      'クリップをコピーしました。自動で貼り付けるにはアクセシビリティを許可してください。';

  @override
  String get pasteQueuePasteUnsupported => '自動で貼り付けできませんでした。代わりにクリップをコピーしました。';

  @override
  String get pasteQueueTargetElevated =>
      '管理者として実行中のアプリには貼り付けできません。代わりにクリップをコピーしました。';

  @override
  String get pasteQueueNoTarget => '貼り付け先のアプリがありません。代わりにクリップをコピーしました。';

  @override
  String get pasteQueueCollectingStarted => 'クリップを収集中';

  @override
  String get pasteQueueCollectingStopped => '収集を停止しました';

  @override
  String get pasteQueueFailed => 'Paste Queue の操作を完了できませんでした';

  @override
  String pasteQueueSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '残り $count 件',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueSummaryCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '残り $count 件 · 収集中',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCollectingLabel => '収集中';

  @override
  String get pasteQueueFinishedSummary => '完了';

  @override
  String pasteQueueFull(int max) {
    return 'キューが満杯です（$max）';
  }

  @override
  String get pasteQueueFullMessage => '新しいクリップは追加されなくなりました。';

  @override
  String get pasteQueueEmptyTitle => 'Paste Queue は空です';

  @override
  String get pasteQueueEmptyMessage => 'クリップを収集するか、履歴から追加します。';

  @override
  String get pasteQueueCollectingEmptyTitle => 'コピーすると追加されます';

  @override
  String get pasteQueueStartCollecting => '収集を開始';

  @override
  String get pasteQueueStopCollecting => '収集を停止';

  @override
  String get pasteQueueLoadFailed => 'キューを読み込めませんでした';

  @override
  String get pasteQueuePasteNext => '次を貼り付け';

  @override
  String get pasteQueueCopyNext => '次をコピー';

  @override
  String get pasteQueuePasteAll => 'すべて貼り付け';

  @override
  String get pasteQueueCopyAll => 'すべてコピー';

  @override
  String get pasteQueueReverse => '順序を反転';

  @override
  String get pasteQueueStepBack => '1 つ戻る';

  @override
  String get pasteQueueSkip => 'スキップ';

  @override
  String get pasteQueueRemovePasted => '貼り付け済みを削除';

  @override
  String get pasteQueueCleared => 'キューを消去しました';

  @override
  String get pasteQueueUndo => '元に戻す';

  @override
  String get pasteQueueStartFresh => '新しく始める';

  @override
  String get pasteQueueAppend => '追加する';

  @override
  String get pasteQueueRestartTitle => '新しい収集を開始しますか？';

  @override
  String get pasteQueueRestartMessage =>
      '「新しく始める」は貼り付け済みのクリップを削除します。「追加する」は残します。';

  @override
  String pasteQueueStale(String time) {
    return '$time のキュー';
  }

  @override
  String get pasteQueueStatusPasted => '貼り付け済み';

  @override
  String get pasteQueueStatusSkipped => 'スキップ済み';

  @override
  String get pasteQueueStatusUnavailable => '利用できません';

  @override
  String get pasteQueueEdited => '編集済み';

  @override
  String get pasteQueueSecret => 'シークレット';

  @override
  String get pasteQueueKindImage => '画像';

  @override
  String get pasteQueueKindFiles => 'ファイル';

  @override
  String pasteQueueRenderedAt(String time) {
    return '$time に生成';
  }

  @override
  String pasteQueueRowLabel(String position, String content) {
    return 'クリップ $position: $content';
  }

  @override
  String pasteQueueMoved(int position) {
    return '$position 番目に移動しました';
  }

  @override
  String get pasteQueueMoveUp => '上へ移動';

  @override
  String get pasteQueueMoveDown => '下へ移動';

  @override
  String get pasteQueueMoveToTop => '先頭へ移動';

  @override
  String get pasteQueueMoveToBottom => '末尾へ移動';

  @override
  String get pasteQueueReorder => 'ドラッグして並べ替え';

  @override
  String get pasteQueueMoreActions => 'その他の操作';

  @override
  String get pasteQueuePasteNow => '今すぐ貼り付け';

  @override
  String get pasteQueueEdit => 'テキストを編集';

  @override
  String get pasteQueueUseOriginal => '元のテキストを使用';

  @override
  String get pasteQueueRemove => 'キューから削除';

  @override
  String get pasteQueueEditTitle => 'キューのテキストを編集';

  @override
  String get pasteQueueEditMessage => '変更はこのキューにのみ適用されます。';

  @override
  String get pasteQueueShortcutPromptTitle => 'ショートカットを設定';

  @override
  String get pasteQueueShortcutPromptMessage => 'CopyPaste を開かずに収集・貼り付けできます。';

  @override
  String get pasteQueueShortcutToggleCollecting => '収集の開始・停止';

  @override
  String get pasteQueueShortcutPasteNextPlain => '次をプレーンテキストで貼り付け';

  @override
  String get pasteQueueShortcutDescription => 'どのアプリでも使えるグローバルショートカットです。';

  @override
  String get pasteQueueShortcutHeldByApp =>
      'この組み合わせは別の CopyPaste ショートカットで使われています。以前の設定を維持します。';

  @override
  String get pasteQueueShortcutInUse => '別のアプリがこの組み合わせを使用しています。';

  @override
  String get pasteQueueShortcutRejected => 'システムがこの組み合わせを拒否しました。以前の設定を維持します。';

  @override
  String get pasteQueueShortcutAltGr =>
      'Ctrl+Alt は多くの配列で文字入力に使われます。別の組み合わせを選んでください。';

  @override
  String get pasteQueueShortcutUnavailable => 'このセッションではグローバルショートカットを使用できません。';

  @override
  String get pasteQueueShortcutFailed => 'このショートカットを設定できませんでした。';

  @override
  String get pasteQueueEnableTitle => 'Paste Queue を有効にする';

  @override
  String get pasteQueueEnableDescription => 'オフにするとショートカットと収集が停止します。';

  @override
  String get pasteQueuePasteNextStyleTitle => '「次を貼り付け」の動作';

  @override
  String get pasteQueuePasteIntoApp => '前面のアプリに貼り付け';

  @override
  String get pasteQueueClipboardOnly => 'クリップボードのみ';

  @override
  String get pasteQueueInsertTitle => '新しいクリップの追加先';

  @override
  String get pasteQueueInsertEnd => '末尾（先入れ先出し）';

  @override
  String get pasteQueueInsertStart => '先頭（後入れ先出し）';

  @override
  String get pasteQueueEndBehaviorTitle => '最後のクリップの後';

  @override
  String get pasteQueueEndStop => '停止';

  @override
  String get pasteQueueEndLoop => '最初から繰り返す';

  @override
  String get pasteQueueEndKeepLast => '最後のクリップを貼り付け続ける';

  @override
  String get pasteQueueSeparatorTitle => '「すべて貼り付け」の区切り';

  @override
  String get pasteQueueSeparatorDescription => 'まとめて貼り付けるときにクリップの間に入れます。';

  @override
  String get pasteQueueSeparatorNewLine => '改行';

  @override
  String get pasteQueueSeparatorBlankLine => '空行';

  @override
  String get pasteQueueSeparatorTab => 'タブ';

  @override
  String get pasteQueueSeparatorSpace => 'スペース';

  @override
  String get pasteQueueSeparatorComma => 'カンマ';

  @override
  String get pasteQueueSeparatorCommaSpace => 'カンマとスペース';

  @override
  String get pasteQueueSeparatorNone => 'なし';

  @override
  String get pasteQueueSeparatorCustom => 'カスタム';

  @override
  String get pasteQueueCustomSeparatorPlaceholder => '32 文字まで。\\n と \\t を使用可';

  @override
  String get pasteQueuePlainTextTitle => '常にプレーンテキストで貼り付け';

  @override
  String get pasteQueueIdleStopTitle => '収集を自動停止するまでの時間';

  @override
  String get pasteQueueIdleStopDescription => '新しいクリップがない時間です。';

  @override
  String pasteQueueIdleMinutes(int minutes) {
    return '$minutes 分';
  }

  @override
  String get pasteQueueIdleNever => '停止しない';

  @override
  String get pasteQueueMaxEntriesTitle => 'キューの上限';

  @override
  String get pasteQueueMaxEntriesDescription => 'いっぱいになると新しいクリップは追加されません。';

  @override
  String get pasteQueueRestoreTitle => '完了時に以前のクリップボードを復元';

  @override
  String get pasteQueueSettingsKeywords => 'paste queue キュー 収集 順番 ショートカット 区切り';

  @override
  String get settingsSectionAbout => '情報';

  @override
  String get settingsModulesDescription => 'CopyPaste のオプション機能。';

  @override
  String get settingsQuickPasteDescription => 'どのアプリからでもクリップボード履歴を開けます。';

  @override
  String get settingsUnavailableTitle => '設定を利用できません';

  @override
  String get settingsNoResultsTitle => '設定が見つかりません';

  @override
  String get settingsNoResultsMessage => '別のキーワードで検索してください。';

  @override
  String get settingsAttentionTitle => '設定の確認が必要です';

  @override
  String get settingsSearchPlaceholder => '設定を検索';

  @override
  String get settingsBackToSettings => '設定に戻る';

  @override
  String get settingsStartOnBootTitle => 'デバイスの起動時に開始';

  @override
  String get settingsStartAtLoginTitle => 'ログイン時に起動';

  @override
  String get settingsStartupSearchDescription => 'CopyPaste を自動的に起動します。';

  @override
  String get settingsStartupKeywords =>
      '起動 ログイン ブート 自動起動 スタートアップ startup login boot launch automatically autostart';

  @override
  String get settingsStartupWindowsApproval =>
      'タスク マネージャーで無効になっています。「設定」→「アプリ」→「スタートアップ」で CopyPaste を有効にしてください。';

  @override
  String get settingsStartupMacApproval =>
      '「システム設定」→「一般」→「ログイン項目」で CopyPaste を許可してください。';

  @override
  String get settingsStartupUnavailable => 'このインストールでは自動起動を利用できません。';

  @override
  String get settingsStartupAndroidDescription => '再起動後にバックグラウンドサービスを再開します。';

  @override
  String get settingsShowInDock => 'Dock に表示';

  @override
  String get settingsShowInTaskbar => 'タスクバーに表示';

  @override
  String get settingsTaskbarVisibilityDescription =>
      'ウインドウ切り替え用のアプリアイコンを表示します。';

  @override
  String get settingsTaskbarVisibilityKeywords =>
      'Dock タスクバー アプリ アイコン 表示 dock taskbar application icon visibility';

  @override
  String get settingsShowInMenuBar => 'メニューバーに表示';

  @override
  String get settingsShowInSystemTray => 'システムトレイに表示';

  @override
  String get settingsTrayVisibilityDescription =>
      'CopyPaste と記録の操作にすばやくアクセスできるアイコンを表示します。';

  @override
  String get settingsTrayVisibilityKeywords =>
      'トレイ メニューバー ステータス アイコン 表示 tray menu bar menubar status icon visibility';

  @override
  String get settingsLightweightModeTitle => '軽量モード';

  @override
  String get settingsLightweightModeDescription =>
      'ウィンドウを閉じると、記録と同期以外はすべて停止します。';

  @override
  String get settingsLightweightModeKeywords =>
      '軽量 閉じる 終了 バックグラウンド メモリ lightweight close quit background memory';

  @override
  String get settingsModulesSearchDescription =>
      'オプションのモジュールをインストール、アップデート、削除します。';

  @override
  String get settingsModulesKeywords =>
      '機能 コマンド 拡張機能 features commands extensions';

  @override
  String get settingsAndroidCaptureTitle => 'Android のバックグラウンド記録';

  @override
  String get settingsAndroidCaptureSearchDescription =>
      '「フル」または「制限付き」モード（Shizuku または ADB で設定）。';

  @override
  String get settingsAndroidCaptureKeywords =>
      'バックグラウンド 権限 セットアップ background permissions setup';

  @override
  String get settingsAndroidCaptureDescription =>
      'フル／制限付きモードと、Shizuku または ADB の初回設定。';

  @override
  String get settingsOpenSetup => 'セットアップを開く';

  @override
  String get settingsSaveScreenshotsTitle => 'スクリーンショットを保存';

  @override
  String get settingsSaveScreenshotsSearchDescription =>
      '新しい Android のスクリーンショットを自動的に履歴に保存します。';

  @override
  String get settingsSaveScreenshotsKeywords =>
      '画像 写真 記録 権限 images photos capture permissions';

  @override
  String get settingsSaveScreenshotsDescription => '新しいスクリーンショットを自動的に履歴に追加します。';

  @override
  String get settingsScreenshotAccessTitle => 'スクリーンショットへのアクセス';

  @override
  String get settingsScreenshotAccessDescription =>
      'バックグラウンドでスクリーンショットを保存するために必要です。';

  @override
  String get settingsAllowAccess => 'アクセスを許可';

  @override
  String get settingsScreenshotCaptureStoppedTitle => 'スクリーンショットの記録が停止しています';

  @override
  String get settingsScreenshotCaptureStoppedMessage =>
      '新しいスクリーンショットは保存されていません。記録を再開してサービスを再起動してください。';

  @override
  String get settingsResumeCapture => '記録を再開';

  @override
  String get settingsClipboardCaptureTitle => 'クリップボードの記録';

  @override
  String get settingsClipboardCaptureSearchDescription =>
      'クリップボードの記録を一時停止または再開します。';

  @override
  String get settingsPasteAccessSearchDescription =>
      'ほかのアプリでのコピーを CopyPaste に保存させます。';

  @override
  String get settingsCaptureStateUnavailable => '状態を取得できません';

  @override
  String get settingsCaptureStoppedTitle => '記録が停止しています';

  @override
  String get settingsCaptureStoppedMessage =>
      'CopyPaste は現在、このデバイスでクリップボードの変更を受信していません。';

  @override
  String get settingsLinuxClipboardAccessTitle => 'クリップボードへのアクセス';

  @override
  String get settingsLinuxClipboardAccessReady => '準備ができました。';

  @override
  String get settingsCaptureCheckAgain => '再確認';

  @override
  String get settingsRetentionTitle => '保持期間';

  @override
  String get settingsRetentionDescription => 'ピン留めされていない古いクリップを自動的に削除します。';

  @override
  String get settingsRetentionForever => '無期限に保持';

  @override
  String settingsRetentionForeverQuotaHint(String quota) {
    return 'ピン留めされていないクリップは $quota を超えたときだけ削除されます。';
  }

  @override
  String settingsRetentionForeverLimitsHint(String quota, String items) {
    return 'ピン留めされていないクリップは $quota または $items を超えたときだけ削除されます。';
  }

  @override
  String get settingsHistoryLimitTitle => '件数の上限';

  @override
  String get settingsHistoryLimitDescription => '履歴に保持するクリップの最大数。';

  @override
  String get settingsHistoryLimitKeywords =>
      '件数 上限 クリップ items count clips maximum';

  @override
  String get settingsHistoryLimitNone => '上限なし';

  @override
  String settingsHistoryLimitItems(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 件',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageQuotaTitle => 'ストレージの上限';

  @override
  String get settingsStorageQuotaDescription =>
      'ピン留めされていない履歴が使用するローカルストレージの最大容量。';

  @override
  String get settingsStorageQuotaKeywords => 'ディスク 容量 上限 disk space limit';

  @override
  String get settingsMaxFileSizeTitle => '最大ファイルサイズ';

  @override
  String get settingsMaxFileSizeSearchDescription => 'ファイルの追加とダウンロードの上限。';

  @override
  String get settingsMaxFileSizeKeywords =>
      'インポート ダウンロード 転送 サイズ 上限 import download transfer size limit';

  @override
  String get settingsMaxFileSizeDescription => '追加・ダウンロードできるファイルの最大サイズです。';

  @override
  String get settingsFileStorageTitle => 'ファイルの保存方法';

  @override
  String get settingsFileStorageDescription =>
      'リンクには元のファイルが必要です。コピーは自身のファイルを保持します。';

  @override
  String get settingsFileStorageKeywords =>
      'ファイル コピー リンク 元 保持 保存 オフライン files copy link original keep store offline';

  @override
  String get settingsFileStorageLink => '元ファイルへのリンク';

  @override
  String get settingsFileStorageCopy => 'コピーを保持';

  @override
  String get settingsSaveFolderTitle => 'ファイルの保存先';

  @override
  String get settingsSaveFolderAsk => '毎回確認';

  @override
  String get settingsSaveFolderAskAction => '毎回確認';

  @override
  String get settingsSaveFolderChooseAction => 'フォルダを選択';

  @override
  String get settingsSaveFolderSearchDescription => 'ダウンロードしたファイルの保存先フォルダ。';

  @override
  String get settingsSaveFolderKeywords =>
      'ダウンロード フォルダ 保存先 ディレクトリ 保存 場所 download folder destination directory save location';

  @override
  String get settingsAutoDownloadTitle => '受信したファイルをダウンロード';

  @override
  String get settingsAutoDownloadDescription => '他のデバイスがオンラインの間、そのファイルを保存します。';

  @override
  String get settingsAutoDownloadNeedsFolder => '先にファイルの保存先フォルダを選択してください。';

  @override
  String get settingsAutoDownloadKeywords =>
      '自動 ダウンロード 受信 同期 ファイル automatic download receive sync files';

  @override
  String get settingsHistoryFilesTitle => '履歴ファイル';

  @override
  String get settingsHistoryFilesSearchDescription =>
      '履歴のエクスポート、バックアップの作成、バックアップの復元。';

  @override
  String get settingsHistoryFilesKeywords =>
      'テキスト 暗号化 バックアップ データ text encrypted backup data';

  @override
  String get settingsExportTextTitle => 'テキスト履歴をエクスポート';

  @override
  String get settingsExportTextDescription => 'テキストのクリップを JSON ファイルとして保存します。';

  @override
  String get settingsExportAction => 'エクスポート';

  @override
  String get settingsBackupTitle => '暗号化バックアップ';

  @override
  String get settingsBackupDescription => 'このデバイスのローカル履歴全体を保存します。';

  @override
  String get settingsCreateBackupAction => 'バックアップ';

  @override
  String get settingsRestoreTitle => 'バックアップを復元';

  @override
  String get settingsRestoreDescription => 'ローカル履歴を暗号化バックアップで置き換えます。';

  @override
  String get settingsRestoreAction => '復元';

  @override
  String get settingsRestoreDialogTitle => 'ローカル履歴を置き換えますか？';

  @override
  String get settingsRestoreDialogMessage =>
      'バックアップでこのデバイスの履歴を置き換えます。設定は保持されます。';

  @override
  String get settingsClearHistoryTitle => '履歴を消去';

  @override
  String get settingsClearHistoryDescription => 'ピン留めしていないクリップをすべて削除します。';

  @override
  String get settingsRestoreFailed => 'バックアップを復元できませんでした。';

  @override
  String get settingsImportHistoryTitle => '履歴をインポート';

  @override
  String get settingsImportHistoryDescription =>
      '他のクリップボードアプリやエクスポートからクリップを追加します。';

  @override
  String get settingsImportHistoryAndroidDescription =>
      'CopyPaste のテキストエクスポートからクリップを追加します。';

  @override
  String get settingsImportAction => 'インポート';

  @override
  String get historyImportChooseFile => 'ファイルを選択…';

  @override
  String get historyImportNoSources => '他のクリップボードアプリは見つかりませんでした';

  @override
  String get historyImportReading => 'クリップを読み込んでいます…';

  @override
  String historyImportClipCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 件のクリップ',
    );
    return '$_temp0';
  }

  @override
  String get historyImportNothing => 'インポートするクリップはありません';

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
  String get historyImportFailed => '履歴をインポートできませんでした';

  @override
  String get historyImportNotFound => 'そのクリップボード履歴は見つかりませんでした。';

  @override
  String get historyImportUnsupported => 'CopyPaste はこのファイルをインポートできません。';

  @override
  String get historyImportPermission =>
      'CopyPaste に他のアプリのデータへのアクセスを許可してから、もう一度お試しください。';

  @override
  String get historyImportFileType => 'クリップボード履歴';

  @override
  String get settingsPortableBackupTitle => 'ポータブルバックアップ';

  @override
  String get settingsPortableBackupDescription => 'パスフレーズで保護され、どのデバイスでも復元できます。';

  @override
  String get settingsPortableBackupKeywords =>
      'ポータブル パスフレーズ 移行 転送 新しいデバイス 復元 スケジュール portable passphrase move transfer new device restore schedule';

  @override
  String get settingsPortableRestoreTitle => 'ポータブルバックアップを復元';

  @override
  String get settingsPortableRestoreDescription =>
      'ポータブルバックアップのクリップをこのデバイスに追加します。';

  @override
  String get settingsPortableBackupDialogTitle => 'バックアップのパスフレーズを設定';

  @override
  String get settingsPortableBackupDialogMessage => '復元に必要です。忘れると回復できません。';

  @override
  String get settingsPortableRestoreDialogTitle => 'バックアップのパスフレーズを入力';

  @override
  String get settingsPassphraseField => 'パスフレーズ';

  @override
  String get settingsPassphraseRepeatField => 'パスフレーズを再入力';

  @override
  String get settingsPassphraseMismatch => 'パスフレーズが一致しません。';

  @override
  String get settingsPortableBackupFailed => 'ポータブルバックアップを作成できませんでした。';

  @override
  String get settingsPortableRestoreFailed => 'ポータブルバックアップを復元できませんでした。';

  @override
  String get settingsPortableWrongPassphrase => 'このパスフレーズではバックアップを開けません。';

  @override
  String get settingsPortableDamaged => 'バックアップファイルが破損しています。';

  @override
  String get settingsPortableNotBackup => 'CopyPaste のポータブルバックアップではありません。';

  @override
  String get settingsPortableNewer => '新しい CopyPaste で作成されています。復元するには更新してください。';

  @override
  String settingsPortableRestoreDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 件を追加しました',
      zero: '追加する新しい項目はありません',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupScheduleTitle => '定期バックアップ';

  @override
  String get settingsBackupScheduleDescription => '選んだフォルダーにポータブルバックアップを保存します。';

  @override
  String settingsBackupScheduleLast(String date) {
    return '前回のバックアップ：$date';
  }

  @override
  String get settingsBackupScheduleNoneYet => 'まだバックアップはありません';

  @override
  String get settingsBackupScheduleFailed => '前回のバックアップに失敗しました。フォルダーを確認してください。';

  @override
  String get settingsBackupIntervalOff => 'オフ';

  @override
  String get settingsBackupIntervalDaily => '毎日';

  @override
  String get settingsBackupIntervalWeekly => '毎週';

  @override
  String get settingsBackupFolderTitle => 'バックアップフォルダー';

  @override
  String get settingsBackupKeepTitle => '保持するコピー数';

  @override
  String get settingsBackupKeepDescription => '古い定期コピーは削除されます。';

  @override
  String get settingsBackupScheduleDialogTitle => '定期バックアップをオン';

  @override
  String get settingsBackupScheduleDialogMessage =>
      'コピーにはこのパスフレーズを使います。復元に必要です。';

  @override
  String get settingsBackupScheduleAction => 'オンにする';

  @override
  String get settingsSyncSwitchTitle => '同期';

  @override
  String get settingsSyncSwitchDescription => 'ペアリングしたデバイスと履歴を同期します。';

  @override
  String get settingsSyncSearchDescription => 'ペアリングしたデバイスとの同期。';

  @override
  String get settingsInstantClipboardTitle => 'インスタントクリップボード';

  @override
  String get settingsInstantClipboardSearchDescription =>
      '他のデバイスからの新しいクリップを自動的にコピーします。';

  @override
  String get settingsInstantClipboardKeywords =>
      '自動 コピー ペースト 同期 受信 automatic copy paste sync received';

  @override
  String get settingsInstantClipboardDescription =>
      '他のデバイスの新しいクリップをこのクリップボードにコピーします。';

  @override
  String get settingsLanVisibilityTitle => 'LAN での可視性';

  @override
  String get settingsLanVisibilityDescription => '近くのデバイスがこのデバイスを検出できるようにします。';

  @override
  String get settingsLanVisibilityKeywords =>
      'ローカル ネットワーク 検出 local network discovery';

  @override
  String get settingsAwayTitle => '外出先';

  @override
  String get settingsAwayDescription => '別々のネットワークにあるデバイスを同期する方法。';

  @override
  String get settingsAwayKeywords =>
      '外出先 インターネット リモート ネットワーク リレー クラウド ルーター away internet remote network relay cloud router';

  @override
  String get settingsRelayTitle => '自分のリレー';

  @override
  String get settingsRelayDescription => '自分で動かす小さなサーバー。アドレスかリンクを貼り付けます。';

  @override
  String get settingsRelayKeywords =>
      'リレー サーバー リモート インターネット ネットワーク relay server remote internet network websocket';

  @override
  String get settingsRelayPlaceholder => 'wss://relay.example.com';

  @override
  String get settingsRelayConnecting => 'リレーに接続しています…';

  @override
  String get settingsRelayConnected => 'リレーに接続しました。';

  @override
  String get settingsRelayUnauthorized => 'リレーがアクセストークンを拒否しました。';

  @override
  String get settingsRelayUnreachable => 'リレーに接続できません。';

  @override
  String get settingsRelayTest => 'テスト';

  @override
  String get settingsRelayScan => 'QRコードをスキャン';

  @override
  String get settingsRelayTesting => 'リレーをテスト中…';

  @override
  String get settingsRelayWorks => 'リレーは動作しています。';

  @override
  String get settingsRelayInvalid => 'wss:// アドレスかリレーリンクを入力してください。';

  @override
  String get settingsRelayInsecure => 'ネットワーク外のリレーには wss:// を使ってください。';

  @override
  String get settingsRelayScanInvalid => 'このQRコードはリレーリンクではありません。';

  @override
  String get settingsRelayScanUnavailable => 'スキャナーを開けません。アドレスを貼り付けてください。';

  @override
  String get settingsRelayOfferTitle => '別のデバイスがリレーを使っています';

  @override
  String get settingsRelayLinkTitle => 'リレーが見つかりました';

  @override
  String settingsRelayProposalMessage(String host) {
    return 'このデバイスの同期に $host を使いますか？';
  }

  @override
  String get settingsRelayProposalUse => 'リレーを使う';

  @override
  String get settingsCloudModuleTitle => 'クラウドモジュール';

  @override
  String get settingsCloudModuleDescription =>
      '自分の Supabase 経由で同期します。デバイスがオフラインでも使えます。';

  @override
  String get settingsCloudModuleKeywords =>
      'クラウド supabase モジュール インターネット オフライン cloud supabase module internet offline';

  @override
  String get settingsCloudModuleOpen => 'モジュールを開く';

  @override
  String get settingsPortMappingTitle => 'ルーターのポート転送';

  @override
  String get settingsPortMappingDescription =>
      '直接同期のために、ルーター（UPnP）に短時間ポートを開くよう要求します。';

  @override
  String get settingsPortMappingKeywords =>
      'ルーター ポート 転送 直接 router port mapping upnp nat forwarding direct';

  @override
  String get settingsExcludedAppsTitle => '除外するアプリ';

  @override
  String get settingsExcludedAppsSearchDescription => '除外したアプリからの自動記録をスキップします。';

  @override
  String get settingsExcludedAppsKeywords =>
      'プライバシー アプリ 識別子 privacy app identifiers';

  @override
  String get settingsExcludedAppsDesktopDescription => 'これらのアプリからは自動記録しません。';

  @override
  String get settingsExcludedAppsAndroidDescription =>
      'ユーザー補助での記録はこれらのアプリを除外し、他の方法は一時停止します。';

  @override
  String get settingsExcludedAppsUnsupportedDescription =>
      'macOS、Windows、Android、Linux で利用できます。';

  @override
  String get settingsExcludedAppsAdd => '追加';

  @override
  String get settingsExcludedAppsEmpty => '除外されているアプリはありません。';

  @override
  String settingsExcludedAppsRemove(String app) {
    return '$app を削除';
  }

  @override
  String get applicationPickerSearch => 'アプリを検索';

  @override
  String get applicationPickerEmpty => 'アプリが見つかりません';

  @override
  String get settingsSkipSecretTitle => 'シークレットのクリップボードをスキップ';

  @override
  String get settingsSkipSecretDescription => 'アプリがシークレットと指定したクリップを保存しません。';

  @override
  String get settingsSkipSecretKeywords =>
      'シークレット パスワード 機密 非表示 マスク secret password sensitive concealed spoiler';

  @override
  String get settingsSecretUnlockTitle => 'シークレットの表示に認証';

  @override
  String get settingsSecretUnlockDescription =>
      'シークレットクリップで指紋またはパスワードを求めるタイミング。';

  @override
  String get settingsSecretUnlockKeywords =>
      'シークレット パスワード 指紋 生体認証 ロック解除 認証 ロック secret password fingerprint touch id biometrics unlock verify lock';

  @override
  String get settingsSecretUnlockAlways => '毎回';

  @override
  String get settingsSecretUnlockSession => 'セッションごとに1回';

  @override
  String settingsSecretUnlockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count分間',
    );
    return '$_temp0';
  }

  @override
  String get settingsSecretUnlockOneHour => '1時間';

  @override
  String get settingsSecretUnlockNever => 'しない';

  @override
  String get settingsAppLockTitle => 'アプリのロック';

  @override
  String get settingsAppLockDescription =>
      'CopyPaste を開くときに指紋またはパスワードを求めるタイミング。';

  @override
  String get settingsAppLockKeywords =>
      'アプリ ロック パスワード 指紋 生体認証 開く 保護 app lock password fingerprint touch id windows hello biometrics open protect';

  @override
  String get settingsAppLockOff => 'オフ';

  @override
  String get settingsAppLockImmediately => '毎回';

  @override
  String settingsAppLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count分後',
    );
    return '$_temp0';
  }

  @override
  String get settingsAppLockAfterOneHour => '1時間後';

  @override
  String get settingsSkipTransientTitle => '一時的なクリップボードをスキップ';

  @override
  String get settingsSkipTransientDescription => 'アプリが一時的と指定したクリップを保存しません。';

  @override
  String get settingsSkipTransientKeywords =>
      '一時的 一時 プライバシー transient temporary privacy';

  @override
  String get settingsBlockScreenshotsTitle => 'スクリーンショットをブロック';

  @override
  String get settingsBlockScreenshotsDescription =>
      'CopyPaste のスクリーンショットと画面収録を防止します。';

  @override
  String get settingsBlockScreenshotsUnsupported =>
      'このプラットフォームではスクリーンショットのブロックを利用できません。';

  @override
  String get settingsBlockScreenshotsKeywords =>
      'プライバシー 画面 キャプチャ 保護 ペアリング QR セキュリティ コード privacy screen capture protection pairing qr security code';

  @override
  String get settingsNotifyOnCopyTitle => 'コピー時に通知';

  @override
  String get settingsNotifyOnCopyDescription => 'バックグラウンドで記録したあとに通知を表示します。';

  @override
  String get settingsNotificationPreviewTitle => 'クリップボードの内容を表示';

  @override
  String get settingsNotificationPreviewDescription =>
      'コピーの通知にクリップのプレビューを含めます。';

  @override
  String get settingsNotificationPreviewKeywords =>
      '通知 プレビュー テキスト 画像 プライバシー notification preview text image privacy';

  @override
  String get settingsSoundOnCopyTitle => 'コピー時にサウンド';

  @override
  String get settingsSoundOnCopyDescription =>
      '記録に成功したときにプラットフォームのフィードバックを再生します。';

  @override
  String get settingsVersionTitle => 'バージョン';

  @override
  String get settingsVersionUnavailable => '不明';

  @override
  String get settingsUpdatesTitle => 'アプリのアップデート';

  @override
  String get settingsUpdatesSearchDescription =>
      'CopyPaste のアップデートを確認してインストールします。';

  @override
  String get settingsUpdatesKeywords =>
      'バージョン GitHub リリース version github release';

  @override
  String get settingsUpdateChecking => 'アップデートを確認しています。';

  @override
  String get settingsUpdateUpToDate => 'CopyPaste は最新です。';

  @override
  String settingsUpdateVersionUpToDate(String version) {
    return 'バージョン $version は最新です。';
  }

  @override
  String settingsUpdateVersion(String version) {
    return 'バージョン $version';
  }

  @override
  String settingsUpdateAvailable(String available, String current) {
    return 'バージョン $available を利用できます。このデバイスのバージョンは $current です。';
  }

  @override
  String settingsUpdateDownloading(String version, int percent) {
    return 'バージョン $version をダウンロード中 · $percent%。';
  }

  @override
  String get settingsUpdatePreparingModules => 'インストール済みモジュールのアップデートを準備しています。';

  @override
  String settingsUpdateInstalling(String version) {
    return 'バージョン $version をインストールしています。';
  }

  @override
  String get settingsUpdateNeedsAttention => 'アプリのアップデートに対応が必要です。';

  @override
  String get settingsUpdateNowAction => '今すぐアップデート';

  @override
  String get settingsUpdateOpenReleaseAction => 'リリースを開く';

  @override
  String get settingsUpdateCheckingAction => '確認中';

  @override
  String get settingsUpdateDownloadingAction => 'ダウンロード中';

  @override
  String get settingsUpdateInstallingAction => 'インストール中';

  @override
  String get settingsUpdateRestartAction => 'CopyPaste を再起動';

  @override
  String get settingsUpdateCheckAgainAction => '再確認';

  @override
  String get settingsUpdateCheckAction => '今すぐ確認';

  @override
  String get settingsUpdateNoneTitle => 'アップデートはありません';

  @override
  String get settingsUpdateAvailableTitle => 'アップデートがあります';

  @override
  String get settingsUpdateUnavailableTitle => 'アップデートを利用できません';

  @override
  String get settingsUpdateUnavailableMessage => 'このインストールでは自動アップデートできません。';

  @override
  String get settingsUpdateCheckFailedTitle => 'アップデートの確認に失敗しました';

  @override
  String get settingsQuickPasteSetupTitle => 'Quick Paste をセットアップ';

  @override
  String get settingsQuickPasteSetupMessage =>
      '署名済みの GNOME または KDE コンパニオンを有効にし、前のアプリに戻れるようキーボード操作を許可してください。';

  @override
  String get settingsQuickPasteDesktopIntegration => 'デスクトップ統合';

  @override
  String get settingsQuickPasteAllowKeyboard => 'キーボード操作を許可';

  @override
  String get settingsQuickPasteCheckAgain => '再確認';

  @override
  String get settingsQuickPasteUnavailableTitle => 'Quick Paste を利用できません';

  @override
  String get settingsQuickPasteUnavailableMessage =>
      'このデバイスには Quick Paste ウインドウがありません。';

  @override
  String get settingsQuickPasteShortcutTitle => 'Quick Paste を開く';

  @override
  String get settingsQuickPasteShortcutSearchDescription =>
      'Quick Paste のグローバルショートカットを設定します。';

  @override
  String get settingsQuickPasteShortcutKeywords =>
      'キーボード ホットキー ショートカット keyboard hotkey';

  @override
  String get settingsQuickPasteShortcutDescription =>
      'CopyPaste がバックグラウンドで実行中に使えます。';

  @override
  String settingsQuickPasteRegisteredShortcut(String shortcut) {
    return '登録済みのショートカット：$shortcut';
  }

  @override
  String get settingsAutoPasteTitle => '自動的にペースト';

  @override
  String get settingsAutoPasteSearchDescription => '選択したクリップを前のアプリにペーストします。';

  @override
  String get settingsAutoPasteKeywords => 'アクセシビリティ 自動 accessibility automatic';

  @override
  String get settingsAutoPasteDescription => 'クリップを選択すると、前のアプリに戻ってペーストします。';

  @override
  String get settingsMaskPasswordFieldsTitle => 'パスワード欄ではプレビューを非表示';

  @override
  String get settingsMaskPasswordFieldsDescription =>
      'パスワード欄にフォーカスがある間、クリップは伏せて表示されます。';

  @override
  String get settingsQuickPasteQueueTabTitle => '「キュー」タブ';

  @override
  String get settingsQuickPasteQueueTabDescription =>
      'Quick Paste に Paste Queue を表示します。';

  @override
  String get settingsQuickPastePlacementTitle => '表示位置';

  @override
  String get settingsQuickPastePlacementDescription => 'Quick Paste を表示する場所。';

  @override
  String get settingsQuickPastePlacementCaret => 'テキストカーソル';

  @override
  String get settingsQuickPastePlacementPointer => 'マウスポインタ';

  @override
  String get settingsQuickPastePlacementCenter => '画面中央';

  @override
  String get settingsAccessibilityRequiredTitle => 'アクセシビリティの許可が必要です';

  @override
  String get settingsAccessibilityRequiredMessage =>
      '許可されるまでは、クリップを選択するとペーストせずにコピーのみ行います。';

  @override
  String get settingsQuickPasteAttentionTitle => 'Quick Paste の確認が必要です';

  @override
  String get settingsShortcutRecording => 'ショートカットを押してください…';

  @override
  String get settingsShortcutNotSet => '未設定';

  @override
  String get settingsShortcutReset => 'ショートカットをリセット';

  @override
  String settingsRetentionDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 日',
    );
    return '$_temp0';
  }

  @override
  String get devicesUnavailableTitle => 'デバイスを利用できません';

  @override
  String get devicesNearbyTitle => '近くのデバイス';

  @override
  String get devicesScan => 'スキャン';

  @override
  String get devicesScanInvalidTitle => 'QR コードが違います';

  @override
  String get devicesScanning => 'スキャン中…';

  @override
  String get devicesNoneNearby => '近くにデバイスがありません';

  @override
  String get devicesThisDevice => 'このデバイス';

  @override
  String get devicesTrusted => '信頼済み';

  @override
  String get devicesConnect => 'ペアリング';

  @override
  String devicesCardPing(String ping) {
    return 'Ping: $ping';
  }

  @override
  String devicesCardPingStacked(String ping) {
    return 'Ping:\n$ping';
  }

  @override
  String get devicesRenameDialogTitle => 'このデバイスの名前を変更';

  @override
  String get devicesNamePlaceholder => 'デバイス名';

  @override
  String get devicesRenameFailed => 'デバイス名を保存できませんでした。';

  @override
  String get devicesActionFailedMessage => 'デバイスの操作を完了できませんでした。';

  @override
  String get devicesCloseDetails => 'デバイスの詳細を閉じる';

  @override
  String get devicesDetailType => 'デバイスの種類';

  @override
  String get devicesDetailOperatingSystem => 'オペレーティングシステム';

  @override
  String get devicesDetailModel => 'モデル';

  @override
  String get devicesDetailAppVersion => 'CopyPaste のバージョン';

  @override
  String get devicesDetailProtocolVersion => 'プロトコルのバージョン';

  @override
  String get devicesDetailStatus => '状態';

  @override
  String get devicesDetailPing => 'Ping';

  @override
  String get devicesDetailMeasured => '測定日時';

  @override
  String get devicesDetailLastSeen => '最終確認日時';

  @override
  String get devicesDetailLanEndpoint => 'LAN エンドポイント';

  @override
  String get devicesDetailDeviceId => 'デバイス ID';

  @override
  String get devicesDetailPairingId => 'ペアリング ID';

  @override
  String get devicesDetailProfileProvenance => 'プロファイルの出所';

  @override
  String get devicesDetailProfileTrust => 'プロファイルの信頼度';

  @override
  String get devicesDetailProfileUpdated => 'プロファイルの更新日時';

  @override
  String get devicesDetailAdvanced => '詳細';

  @override
  String get devicesValueUnavailable => '不明';

  @override
  String get devicesRenameDevice => 'デバイス名を変更';

  @override
  String get devicesSyncNow => '今すぐ同期';

  @override
  String get devicesSyncTitle => '同期';

  @override
  String get devicesSyncDescription => 'オフにしても保存済みのクリップは残ります。';

  @override
  String get devicesSyncThisDevice => 'このデバイスを同期';

  @override
  String get devicesSyncPeer => 'このデバイスと同期';

  @override
  String get devicesSyncPause => '自動同期を一時停止';

  @override
  String get devicesSyncText => 'テキスト';

  @override
  String get devicesSyncImages => '画像';

  @override
  String get devicesSyncFiles => 'ファイル';

  @override
  String get devicesSyncAfterFirstSync => 'このデバイスとの初回同期後に設定が表示されます。';

  @override
  String get devicesLocal => 'ローカル';

  @override
  String get devicesTrustAuthenticated => '認証済み';

  @override
  String get devicesTrustUnverified => '未検証';

  @override
  String get devicesProvenanceSelfReported => '自己申告';

  @override
  String get devicesProvenanceObserved => '観測';

  @override
  String get devicesProvenanceMeasured => '測定';

  @override
  String get devicesConnectionOnline => 'オンライン';

  @override
  String get devicesConnectionOffline => 'オフライン';

  @override
  String get devicesConnectionVisible => '検出済み';

  @override
  String get devicesConnectionNotSeen => '未検出';

  @override
  String get devicesConnectionUnknown => '不明';

  @override
  String get devicesPingUnavailable => '— ms';

  @override
  String get devicesPingUnderOneMillisecond => '<1 ms';

  @override
  String devicesPingMilliseconds(int milliseconds) {
    return '$milliseconds ms';
  }

  @override
  String get devicesClassDesktop => 'デスクトップ';

  @override
  String get devicesClassLaptop => 'ノートパソコン';

  @override
  String get devicesClassPhone => 'スマートフォン';

  @override
  String get devicesClassTablet => 'タブレット';

  @override
  String get devicesClassUnknown => 'デバイス';

  @override
  String get devicesUnknownOs => '不明な OS';

  @override
  String get devicesAddDevice => 'デバイスを追加';

  @override
  String get devicesScanQr => 'QR をスキャン';

  @override
  String get devicesEnterCode => 'コードを入力';

  @override
  String get devicesScannerUnavailableTitle => 'スキャナを利用できません';

  @override
  String get devicesActionFailedTitle => '操作に失敗しました';

  @override
  String get devicesRefreshFailedTitle => 'デバイスの更新に失敗しました';

  @override
  String get devicesNearbyPairingUnavailable => '近くのデバイスとのペアリングは利用できません。';

  @override
  String get devicesNearbyPairingUnavailableUseAddDevice =>
      '近くのデバイスとのペアリングは利用できません。「デバイスを追加」でペアリングコードを表示してください。';

  @override
  String get pairingTitle => 'ペアリング';

  @override
  String get pairingPairDevice => 'デバイスをペアリング';

  @override
  String get pairingScanQrCode => 'QR コードをスキャン';

  @override
  String get pairingEnterPairingCode => 'ペアリングコードを入力';

  @override
  String get pairingConnectNearbyDevice => '近くのデバイスをペアリング';

  @override
  String get pairingSendingRequest => 'ペアリングリクエストを送信しています…';

  @override
  String get pairingNearbyOpenAddDevice =>
      'もう一方のデバイスで「デバイスを追加」を開いてから再試行してください。';

  @override
  String get pairingCreatingInvitation => 'ペアリングの招待を作成しています。';

  @override
  String get pairingCode => 'ペアリングコード';

  @override
  String get pairingCodeHint => 'もう一方のデバイスに表示されています。';

  @override
  String get pairingDeviceAddress => 'デバイスのアドレス';

  @override
  String get pairingDeviceAddressHint =>
      'もう一方のデバイスに表示された host:port 形式のアドレスを使用してください。';

  @override
  String get pairingCheckDetailsTitle => 'ペアリング情報を確認してください';

  @override
  String get pairingActionFailed => 'ペアリング操作に失敗しました';

  @override
  String get pairingConnectingDevice => 'デバイスをペアリングしています…';

  @override
  String get pairingCameraPreviewPlaceholder => 'カメラのプレビューがここに表示されます。';

  @override
  String get pairingCodeIncomplete => '8 文字のペアリングコードをすべて入力してください。';

  @override
  String get pairingAddressMissing =>
      'デバイスの host:port アドレスを入力するか、設定でリレーサーバーを設定してください。';

  @override
  String get pairingWaitingForOtherDevice => 'もう一方のデバイスを待っています';

  @override
  String get pairingReplacesExisting => 'すでにペアリング済みです。承認すると以前のペアリングが置き換えられます。';

  @override
  String get pairingInviteInstructions =>
      'もう一方のデバイスで「コードを入力」または「QR をスキャン」を選択してください。';

  @override
  String get pairingAddress => 'アドレス';

  @override
  String get pairingVerificationCode => '確認コード';

  @override
  String get pairingVerificationCodeHint => '両方のデバイスでこのコードが一致する場合のみ確認してください。';

  @override
  String get pairingReject => '拒否';

  @override
  String get pairingConfirm => '確認';

  @override
  String get pairingJoinDevice => 'デバイスをペアリング';

  @override
  String get pairingStartScanner => 'スキャナを起動';

  @override
  String get pairingStateHandshaking => 'デバイスを検証中';

  @override
  String get pairingStateAwaitingConfirmation => '両方のデバイスで確認してください';

  @override
  String get pairingStateConfirmed => 'デバイスをペアリングしました';

  @override
  String get pairingStateRejected => 'ペアリングが拒否されました';

  @override
  String get pairingStateCancelled => 'ペアリングがキャンセルされました';

  @override
  String get pairingStateTimedOut => 'ペアリングがタイムアウトしました';

  @override
  String get pairingStateFailed => 'ペアリングに失敗しました';

  @override
  String get pairingHandshakingDescription => 'デバイス間で安全なチャネルを確立しています。';

  @override
  String get pairingConfirmedDescription => 'スペース内の他のデバイスも自動的に接続されます。';

  @override
  String get pairingNoDeviceAdded => 'デバイスは追加されませんでした。';

  @override
  String get pairingTimedOutDescription => '続けるには、新しくペアリングを開始してください。';

  @override
  String get pairingIdleDescription => 'デバイスを追加するには、ペアリングを開始してください。';

  @override
  String get pairingClose => 'ペアリングを閉じる';

  @override
  String get pairingProtectedWaitingDescription =>
      'この保護されたウインドウで、QR コードを表示するか、QR コードをスキャンするか、ペアリングコードを入力してください。';

  @override
  String pairingExpiresInSeconds(int seconds) {
    return '残り $seconds 秒';
  }

  @override
  String get pairingInvalidQr => 'CopyPaste のペアリング用 QR コードをスキャンしてください。';

  @override
  String get pairingGoogleScannerUnavailable =>
      'Google スキャナを利用できません。代わりにペアリングコードを入力してください。';

  @override
  String get pairingScannerCouldNotOpen =>
      'スキャナを開けませんでした。代わりにペアリングコードを入力してください。';

  @override
  String get pairingSecurePresentationUnavailable => 'ペアリング画面を安全に表示できません。';

  @override
  String get pairingLocalNetworkDenied =>
      'この Wi-Fi でペア設定するには「付近のデバイス」を許可してください。';

  @override
  String get pairingVerificationCodeRequired => '先に確認コードを表示して照合してください。';

  @override
  String get syncStatusUnavailable => '同期の状態を取得できません';

  @override
  String get syncStatusOff => '同期オフ';

  @override
  String get syncStatusWaitingForSync => '同期を待機中';

  @override
  String get syncStatusSyncing => '同期中';

  @override
  String get syncStatusUpToDate => '最新';

  @override
  String get syncStatusInterrupted => '同期が中断されました';

  @override
  String get syncStatusPartiallySynchronized => '一部のみ同期済み';

  @override
  String get syncStatusRetrying => 'もう一度試しています';

  @override
  String get syncStatusWaitingToSync => '同期待ち';

  @override
  String get syncStatusWaitingForDevice => 'デバイスを待機中';

  @override
  String get syncStatusNoPairedDevices => 'ペアリングしたデバイスはありません';

  @override
  String get syncStatusDevicesOffline => 'デバイスがオフライン';

  @override
  String syncStatusWithActivityLogUnavailable(String status) {
    return '$status · アクティビティログを利用できません';
  }

  @override
  String syncStatusOffWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '同期オフ · 問題 $count 件',
    );
    return '$_temp0';
  }

  @override
  String syncStatusWithOfflineDevices(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$status · オフライン $count 台',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のデバイスで対応が必要です',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesOfflineWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'デバイスがオフライン · 問題 $count 件',
    );
    return '$_temp0';
  }

  @override
  String get syncConnectionChecking => '接続を確認中';

  @override
  String get syncConnectionUnknown => '接続状態不明';

  @override
  String get syncLogDeviceOffline => 'デバイスがオフラインになりました。';

  @override
  String get syncLogConnectionRestored => '接続が回復しました。';

  @override
  String get syncLogProblemDetected => '同期の問題が検出されました。';

  @override
  String get syncLogProblemResolved => '同期の問題が解決しました。';

  @override
  String get syncLogFailed => '同期に失敗しました。';

  @override
  String get syncLogRecovered => '同期が回復しました。';

  @override
  String syncLogClipsTransferred(int sent, int received) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent 件のクリップ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      received,
      locale: localeName,
      other: '$received 件のクリップ',
    );
    return '$_temp0を送信 · $_temp1を受信';
  }

  @override
  String get syncIssueVersionMismatchTitle => 'バージョンに互換性がありません';

  @override
  String get syncIssueVersionMismatchMessage =>
      '両方のデバイスで CopyPaste をアップデートしてください。';

  @override
  String get syncIssueConnectionLostTitle => '接続が中断されました';

  @override
  String get syncIssueConnectionLostMessage => '同期の完了前に接続が切れました。';

  @override
  String get syncIssueSecureChannelInterruptedTitle => 'セキュリティ保護された接続が中断されました';

  @override
  String get syncIssueSecureChannelInterruptedMessage => '暗号化された接続を確認できませんでした。';

  @override
  String get syncIssueTimedOutTitle => 'デバイスが応答しません';

  @override
  String get syncIssueTimedOutMessage => 'デバイスが時間内に応答しませんでした。';

  @override
  String get syncIssueHistoryBusyTitle => '履歴が使用中です';

  @override
  String get syncIssueHistoryBusyMessage => '履歴が使用中です。同期は自動的に再試行されます。';

  @override
  String get syncIssueResourcesUnavailableTitle => 'リソースを利用できません';

  @override
  String get syncIssueResourcesUnavailableMessage =>
      'このデバイスで同期に必要なリソースを確保できませんでした。';

  @override
  String get syncIssueHistoryUnavailableTitle => '履歴を利用できません';

  @override
  String get syncIssueHistoryUnavailableMessage =>
      'このデバイスで履歴を読み取りまたは保存できませんでした。';

  @override
  String get syncIssueStorageFullTitle => 'ストレージがいっぱいです';

  @override
  String get syncIssueStorageFullMessage => '同期を続けるには、このデバイスの空き容量を増やしてください。';

  @override
  String get syncIssueStoragePermissionDeniedTitle => 'ストレージへのアクセスが拒否されました';

  @override
  String get syncIssueStoragePermissionDeniedMessage =>
      'このデバイスで CopyPaste のストレージへのアクセスを許可し直してください。';

  @override
  String get syncIssueHistoryLockedTitle => '履歴がロックされています';

  @override
  String get syncIssueHistoryLockedMessage =>
      '同期を続けるには、このデバイスの安全なストレージのロックを解除してください。';

  @override
  String get syncIssueHistoryCorruptTitle => '履歴の整合性に問題があります';

  @override
  String get syncIssueHistoryCorruptMessage => 'このデバイスで履歴が整合性チェックに失敗しました。';

  @override
  String get syncIssueHistoryIncompatibleTitle => '履歴のバージョンに対応していません';

  @override
  String get syncIssueHistoryIncompatibleMessage =>
      'この履歴には互換性のある CopyPaste のバージョンが必要です。';

  @override
  String get syncIssueLocalPayloadInvalidTitle => '履歴データを開けません';

  @override
  String get syncIssueLocalPayloadInvalidMessage =>
      '保存されたクリップボードデータを検証または開くことができませんでした。';

  @override
  String get syncIssueEncryptionUnavailableTitle => '暗号化を利用できません';

  @override
  String get syncIssueEncryptionUnavailableMessage =>
      '安全なストレージでクリップボードデータを暗号化できませんでした。';

  @override
  String get syncIssueMembershipUnavailableTitle => 'デバイスグループを利用できません';

  @override
  String get syncIssueMembershipUnavailableMessage =>
      'ペアリングしたデバイスのグループを読み取りまたは保存できませんでした。';

  @override
  String get syncIssueMembershipRejectedTitle => 'デバイスグループが拒否されました';

  @override
  String get syncIssueMembershipRejectedMessage => 'デバイスグループの更新を確認できませんでした。';

  @override
  String get syncIssueInvalidPeerDataTitle => '無効なデータを受信しました';

  @override
  String get syncIssueInvalidPeerDataMessage => 'このデバイスからのデータを検証できませんでした。';

  @override
  String get syncIssueProtocolLimitTitle => '同期の上限を超えました';

  @override
  String get syncIssueProtocolLimitMessage => 'このデバイスのデータが同期の上限を超えています。';

  @override
  String get syncIssueLocalProtocolErrorTitle => '同期データを準備できません';

  @override
  String get syncIssueLocalProtocolErrorMessage =>
      'このデバイスでクリップを同期用に準備できませんでした。';

  @override
  String get syncIssueItemsTooLargeTitle => 'クリップがサイズ上限を超えています';

  @override
  String get syncIssueItemsTooLargeMessage => 'これらのクリップは同期のサイズ上限を超えています。';

  @override
  String get syncIssueItemsUnavailableTitle => '一部のクリップを利用できません';

  @override
  String get syncIssueItemsUnavailableMessage => '要求した一部のクリップが送信されませんでした。';

  @override
  String get syncIssueItemsRejectedTitle => '一部のクリップの検証に失敗しました';

  @override
  String get syncIssueItemsRejectedMessage => '一部のクリップを検証できませんでした。';

  @override
  String get syncIssueClockSkewTitle => 'デバイスの時刻を確認してください';

  @override
  String get syncIssueClockSkewMessage => '一部のクリップが未来の日時です。両方の時計を確認してください。';

  @override
  String get syncIssueMorePendingTitle => '保留中のクリップがあります';

  @override
  String get syncIssueMorePendingMessage => '次のバッチを待っています。';

  @override
  String get syncIssueUnknownFailureTitle => '同期が中断されました';

  @override
  String get syncIssueUnknownFailureMessage => '同期が完了しませんでした。原因は報告されていません。';

  @override
  String syncHeaderSemanticsLabel(String status) {
    return '同期：$status';
  }

  @override
  String get syncDetailsTitle => '同期';

  @override
  String get syncDetailsClose => '同期の詳細を閉じる';

  @override
  String get syncNoPairedDevicesMessage => 'クリップボード履歴を同期するには、デバイスをペアリングしてください。';

  @override
  String get syncActivityLogUnavailableTitle => 'アクティビティログを利用できません';

  @override
  String get syncActivityLogUnavailableMessage =>
      '同期のアクティビティを読み取りまたは保存できませんでした。';

  @override
  String get syncDetailsDevicesHeading => 'デバイス';

  @override
  String get syncDetailsActivityHeading => 'アクティビティ';

  @override
  String get syncDetailsNoRecentProblems => '最近の同期の問題はありません';

  @override
  String get syncDetailsUnknownPeer => 'ペアリングしたデバイス';

  @override
  String get syncPeerConnection => '接続';

  @override
  String get syncPeerLastCheckStarted => '前回の確認開始日時';

  @override
  String get syncPeerItemsOverSizeLimit => 'サイズ超過のクリップ';

  @override
  String syncPeerLastSeen(String time) {
    return '最終確認：$time';
  }

  @override
  String syncPeerLastSynced(String time) {
    return '最終同期：$time';
  }

  @override
  String get syncPeerLastSuccessfulSync => '前回の同期成功日時';

  @override
  String get syncPeerConnectionDetails => '接続の詳細';

  @override
  String syncPeerConnectionDetailsFor(String device) {
    return '$device の接続の詳細';
  }

  @override
  String get historyKindText => 'テキスト';

  @override
  String get historyKindLink => 'リンク';

  @override
  String get historyKindEmail => 'メール';

  @override
  String get historyKindColor => 'カラー';

  @override
  String get historyKindPhone => '電話番号';

  @override
  String get historyKindCode => 'コード';

  @override
  String get historyKindPath => 'パス';

  @override
  String get historyKindCredentials => '認証情報';

  @override
  String get historyKindImage => '画像';

  @override
  String get historyKindFile => 'ファイル';

  @override
  String get historyKindOther => 'その他';

  @override
  String get historySortNewest => '新しい順';

  @override
  String get historySortOldest => '古い順';

  @override
  String get historySortRelevance => '関連度順';

  @override
  String get historyErrorUpdatesUnavailable => '履歴の更新を一時的に受信できません。';

  @override
  String get historyErrorBulkDelete => '選択したクリップの一部を削除できませんでした。もう一度お試しください。';

  @override
  String get historyErrorBulkPin => '選択したクリップの一部でピン留めを更新できませんでした。もう一度お試しください。';

  @override
  String get historyErrorRefresh => '履歴を更新できませんでした。もう一度お試しください。';

  @override
  String get historyErrorLoadMore => '続きの履歴を読み込めませんでした。';

  @override
  String get historyErrorLoadEarlier => '以前の履歴を読み込めませんでした。';

  @override
  String get historyErrorOpenClip => 'このクリップを開けませんでした。';

  @override
  String get historyErrorCopyPlainText => 'プレーンテキストをコピーできませんでした。';

  @override
  String get historyErrorCopyClip => 'このクリップをコピーできませんでした。';

  @override
  String get historyErrorCopyText => 'このテキストをコピーできませんでした。';

  @override
  String get historyErrorPrepareFile =>
      'このファイルをダウンロードできませんでした。コピー元のデバイスを確認して、もう一度お試しください。';

  @override
  String get historyErrorDownloadFile => 'このファイルをダウンロードできませんでした。';

  @override
  String get historyErrorSelectFiles => 'ファイルを選択できませんでした。もう一度お試しください。';

  @override
  String get historyErrorReadSelectedFile =>
      '選択したファイルを読み取れませんでした。アクセス権と空き容量を確認してください。';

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
      other: '$total 件中 $failed 件のファイルをインポートできませんでした。最初のファイル：$name。$reason',
    );
    return '$_temp0';
  }

  @override
  String get historyErrorSecrecyUpdate => 'シークレットの設定を更新できませんでした。';

  @override
  String get historyErrorPinUpdate => 'ピン留めを更新できませんでした。';

  @override
  String get historyErrorPinnedOrderSave => 'ピン留めの順序を保存できませんでした。もう一度お試しください。';

  @override
  String get historyErrorPinnedOrderRefresh => '順序は保存されましたが、履歴を更新できませんでした。';

  @override
  String get historyErrorDeleteClip => 'このクリップを削除できませんでした。';

  @override
  String get historyErrorDeleteAll => '履歴を削除できませんでした。';

  @override
  String get historyErrorBulkDeleteFallback => '選択したクリップを削除できませんでした。';

  @override
  String get historyOcrErrorUnavailable =>
      'OCR を利用できません。設定でモジュールを確認して、もう一度お試しください。';

  @override
  String get historyOcrErrorStart => 'OCR を開始できませんでした。';

  @override
  String get historyOcrErrorRecognize => '画像内のテキストを認識できませんでした。';

  @override
  String get historyOcrRecognizing => '画像内のテキストを認識しています。';

  @override
  String get historyOcrFailedTitle => 'OCR に失敗しました';

  @override
  String get historyOcrNoText => 'テキストが見つかりません';

  @override
  String get historyOcrTitle => '画像内のテキスト';

  @override
  String get historyOcrCopyError => 'テキストをコピーできませんでした。もう一度お試しください。';

  @override
  String get historyTagsErrorLoad => 'タグを読み込めませんでした。もう一度お試しください。';

  @override
  String get historyTagsErrorSave =>
      'タグの変更を保存できませんでした。64 文字以内の重複しない名前を使用し（タグは最大 500 個）、ピン留めしたクリップを選択してください。';

  @override
  String get historyTags => 'タグ';

  @override
  String get historyTagsUpdateErrorTitle => 'タグを更新できませんでした';

  @override
  String get historyTagsEmpty => 'タグはまだありません';

  @override
  String get historyTagRename => '名前を変更';

  @override
  String get historyTagActions => 'タグの操作';

  @override
  String get historyTagNamePlaceholder => 'タグ名';

  @override
  String get historyCreateTag => 'タグを作成';

  @override
  String get historySaveTag => 'タグを保存';

  @override
  String get historyTagsFilterAll => 'すべてのタグ';

  @override
  String historyTagsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のタグ',
    );
    return '$_temp0';
  }

  @override
  String historyTagsFilterTooltip(String selection) {
    return 'タグで絞り込む：$selection';
  }

  @override
  String get historyManageTags => 'タグを管理';

  @override
  String get historyTagsFilterSemantics => 'ピン留めしたクリップをタグで絞り込む';

  @override
  String get historyDownloadErrorCancelled => 'ファイルのダウンロードがキャンセルされました。';

  @override
  String get historyDownloadErrorServiceUnavailable =>
      'ダウンロードサービスを利用できません。CopyPaste を開き直して、もう一度お試しください。';

  @override
  String get historyDownloadErrorServiceTimeout =>
      'ダウンロードサービスに接続できませんでした。もう一度お試しください。';

  @override
  String get historyFileErrorAccess => '選択したファイルにアクセスできませんでした。';

  @override
  String get historySpoilerRevealSemantics => 'シークレットのコンテンツ。表示';

  @override
  String get historyActionFailedTitle => '操作に失敗しました';

  @override
  String get historyUnavailableTitle => '履歴を利用できません';

  @override
  String get historyEmptyTitle => 'まだクリップはありません';

  @override
  String get historyEmptyMessage => 'コピーした内容がここに表示されます。';

  @override
  String historyEmptyQuickPaste(String shortcut) {
    return '何かをコピーし、$shortcut を押して貼り付けます。';
  }

  @override
  String get historyEmptyAndroid => '何かをコピーするか、CopyPaste に共有します。';

  @override
  String historySearchNoMatchesTitle(String query) {
    return '「$query」に一致するクリップはありません';
  }

  @override
  String get historyFiltersNoMatchesTitle => 'これらのフィルタに一致するクリップはありません';

  @override
  String get historyClearSearch => '検索を消去';

  @override
  String get historyAttentionTitle => '履歴の確認が必要です';

  @override
  String get historyLoadMore => 'さらに読み込む';

  @override
  String get historySectionPinned => 'ピン留め';

  @override
  String get historySectionSimilar => '類似の結果';

  @override
  String get historySearchSimilarBadge => '類似';

  @override
  String get historySearchSimilarHint => '意味または綴りが近い項目で、テキストの完全一致ではありません';

  @override
  String historySearchNoExactMatches(String query) {
    return '「$query」に完全一致する項目はありません。類似の結果を表示しています。';
  }

  @override
  String historySearchActive(String query) {
    return '検索: $query';
  }

  @override
  String get historySectionToday => '今日';

  @override
  String get historySectionYesterday => '昨日';

  @override
  String historySkippedRowsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'クリップ $count 件をスキップしました',
    );
    return '$_temp0';
  }

  @override
  String get historySkippedRowsMessage => '一部のクリップを読み取れなかったため、この一覧には表示されません。';

  @override
  String get historySearch => '履歴を検索';

  @override
  String get historySearchSuggestions => '検索候補';

  @override
  String get historySearchSuggestionRecent => '最近';

  @override
  String get historySearchSuggestionTag => 'タグ';

  @override
  String get historySearchSuggestionApp => 'アプリ';

  @override
  String get historySearchSuggestionKind => '種類';

  @override
  String get historySearchSuggestionDevice => 'デバイス';

  @override
  String get historySearchClearRecent => '最近の検索を消去';

  @override
  String get historyResetFilters => 'フィルタをリセット';

  @override
  String get historyImportFiles => 'ファイルをインポート';

  @override
  String get historySelectClips => 'クリップを選択';

  @override
  String get historyCloseSearch => '検索を閉じる';

  @override
  String get historyFilterAllClips => 'すべてのクリップ';

  @override
  String get historyFilterAllDevices => 'すべてのデバイス';

  @override
  String get historyFilterAllApps => 'すべてのアプリ';

  @override
  String get historyPinClip => 'クリップをピン留め';

  @override
  String get historyUnpinClip => 'クリップのピン留めを解除';

  @override
  String get historyReorderPinnedClip => 'ピン留めしたクリップを並べ替え';

  @override
  String get historyReorderPinnedHint =>
      'ドラッグして移動します。Alt + 上矢印キーまたは下矢印キーで 1 つずつ移動します。';

  @override
  String get historyClipUnavailable => 'クリップを利用できません';

  @override
  String historyClipKindSemantics(String kind) {
    return 'クリップの種類：$kind';
  }

  @override
  String get historyInspectorEmptyTitle => 'クリップを選択';

  @override
  String get historyInspectorEmptyMessage => 'クリップの全内容と操作がここに表示されます。';

  @override
  String get historyNoPreview => 'プレビューはありません。';

  @override
  String get historyCloseClipDetails => 'クリップの詳細を閉じる';

  @override
  String get historyCopyOptions => 'コピーのオプション';

  @override
  String get historyCopyPlainText => 'プレーンテキストとしてコピー';

  @override
  String get historyPinnedButton => 'ピン留め済み';

  @override
  String get historyAddSpoiler => 'シークレットにする';

  @override
  String get historyRemoveSpoiler => 'シークレットを解除';

  @override
  String get historyUpdateFailedTitle => '更新に失敗しました';

  @override
  String get historyRecognizeImageText => '画像内のテキストを認識';

  @override
  String get historyCopiedTitle => 'コピーしました';

  @override
  String get historyCopyFailedTitle => 'コピーに失敗しました';

  @override
  String get historyPlainTextCopied => 'プレーンテキストとして。';

  @override
  String get historyDownloadedTitle => 'ダウンロードしました';

  @override
  String get historyShare => '共有';

  @override
  String get historyErrorShareClip => 'このクリップを共有できませんでした。';

  @override
  String get historyErrorShareClips => '選択したクリップを共有できませんでした。';

  @override
  String get historyBulkShare => '選択項目を共有';

  @override
  String get historyBulkShareFilesOnlyTitle => 'ファイルのみ共有しました';

  @override
  String get historyBulkShareFilesOnly =>
      'このシステムではテキストとファイルを一緒に共有できないため、テキストのクリップは除外されました。別々に共有してください。';

  @override
  String get historyDownload => 'ダウンロード';

  @override
  String get historyDownloading => 'ダウンロード中…';

  @override
  String historyDownloadingPercent(int percent) {
    return 'ダウンロード中 $percent%';
  }

  @override
  String historyDownloadProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get historyDownloadCancelling => 'キャンセル中…';

  @override
  String get historyDownloadCancellingTooltip => 'ダウンロードをキャンセルしています';

  @override
  String historyDownloadingCancelTooltip(int percent) {
    return 'ダウンロード中 $percent% · クリックしてキャンセル';
  }

  @override
  String get historyDownloadFailedRetryTooltip =>
      'ダウンロードに失敗しました。クリックでもう一度試します。';

  @override
  String historyCancelDownloadSemantics(int percent) {
    return 'ダウンロードをキャンセル、$percent% 完了';
  }

  @override
  String get historyRetryDownload => 'ダウンロードをもう一度試す';

  @override
  String get historyShowFile => 'ファイルを表示';

  @override
  String get historyMetadataCaptured => '記録日時';

  @override
  String get historyMetadataObservedApp => 'コピー元アプリ';

  @override
  String get historyMetadataDevice => 'デバイス';

  @override
  String get historyMetadataType => 'タイプ';

  @override
  String get historyMetadataFormats => '形式';

  @override
  String get historyFormatLinks => 'リンク';

  @override
  String get historyMetadataPath => 'パス';

  @override
  String get historyMetadataFile => 'ファイル';

  @override
  String get historyMetadataResolution => '解像度';

  @override
  String get historyMetadataSize => 'サイズ';

  @override
  String get historyMetadataFiles => 'ファイル数';

  @override
  String get historyMetadataSync => '同期';

  @override
  String get historyMetadataTooLargeToSync => '大きすぎます';

  @override
  String historyBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '選択した $count 件のクリップを削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteClipTitle => 'このクリップを削除しますか？';

  @override
  String historyDeletedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップを削除しました',
    );
    return '$_temp0';
  }

  @override
  String get historyDeletePairedDevices => 'ペアリングしたデバイスからも削除されます。';

  @override
  String get historyBulkTagTooltip => '選択したピン留めクリップにタグを付ける';

  @override
  String get historyBulkExit => '選択を終了';

  @override
  String get historyBulkSelectAll => 'すべて選択';

  @override
  String get historyBulkPin => '選択項目をピン留め';

  @override
  String get historyBulkUnpin => '選択項目のピン留めを解除';

  @override
  String get historyBulkDelete => '選択項目を削除';

  @override
  String historyBulkSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件を選択中',
    );
    return '$_temp0';
  }

  @override
  String get historyDateFilter => '日付で絞り込む';

  @override
  String get historyDatePresetToday => '今日';

  @override
  String get historyDatePresetYesterday => '昨日';

  @override
  String historyDatePresetLastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '過去 $days 日間',
    );
    return '$_temp0';
  }

  @override
  String get historyDatePresetAllTime => 'すべての期間';

  @override
  String get appRuntimeStartFailed => 'CopyPaste のバックグラウンドサービスを開始できませんでした。';

  @override
  String get appRuntimeWaiting => 'CopyPaste は保護された履歴へのアクセスを待っています。';

  @override
  String get appHistoryUnavailableTitle => '履歴を利用できません';

  @override
  String get appDevicesUnavailableTitle => 'デバイスを利用できません';

  @override
  String get appSettingsUnavailableTitle => '設定を利用できません';

  @override
  String get appQuit => 'CopyPaste を終了';

  @override
  String get appWindowSetupTitle => 'ウインドウの設定に確認が必要です';

  @override
  String get appOpenHistory => '履歴を開く';

  @override
  String get appDestinationHistory => '履歴';

  @override
  String get appDestinationDevices => 'デバイス';

  @override
  String get appDestinationSettings => '設定';

  @override
  String get appActiveFilter => 'フィルタ適用中';

  @override
  String get appActionFailed => '操作に失敗しました';

  @override
  String get sharedAndroidVersionRequired => 'Android 11 以降が必要です';

  @override
  String get sharedUseAdbTab => 'このデバイスでは「ADB」タブを使用してください。';

  @override
  String get sharedOneTimeAccessApplied => '1 回限りのアクセスを適用しました';

  @override
  String get sharedInstallShizuku => 'Shizuku をインストール';

  @override
  String get sharedPairAndStartShizuku => 'Shizuku をペアリングして起動';

  @override
  String get sharedAllowCopyPaste => 'CopyPaste を許可';

  @override
  String get sharedShizukuNoLongerNeeded => 'Shizuku はもう必要ありません。';

  @override
  String get sharedGetShizukuDescription => 'Shizuku が 1 回限りのアクセスを適用します。';

  @override
  String get sharedShizukuWirelessDebugging =>
      'Shizuku で「ワイヤレス デバッグ」を使用してから、ここに戻ってください。';

  @override
  String get sharedApproveInShizuku => 'Shizuku で CopyPaste を 1 回承認してください。';

  @override
  String get sharedGetShizuku => 'Shizuku を入手';

  @override
  String get sharedOpenShizuku => 'Shizuku を開く';

  @override
  String get sharedRunOnComputer => 'コンピュータで実行';

  @override
  String get sharedCopyAllCommands => 'すべてのコマンドをコピー';

  @override
  String get sharedEnableUsbDebugging => '「USB デバッグ」を有効にして、このスマートフォンを接続してください。';

  @override
  String get sharedAllow => '許可';

  @override
  String get sharedApply => '適用';

  @override
  String get sharedSetupCommandsCopyFailed => 'セットアップコマンドをコピーできませんでした。';

  @override
  String get sharedShizukuOpenFailed => 'Shizuku を開けませんでした。';

  @override
  String sharedSizeBytes(String size) {
    return '$size B';
  }

  @override
  String get onboardingTitle => 'CopyPaste のセットアップ';

  @override
  String get onboardingOptionalSetupTitle => 'オプションのセットアップに確認が必要です';

  @override
  String get onboardingOpenSystemSettings => '設定を開く';

  @override
  String get onboardingSetupErrorTitle => 'セットアップの確認が必要です';

  @override
  String onboardingStateReadFailed(String platform) {
    return 'CopyPaste は $platform のセットアップ状態を読み取れませんでした。';
  }

  @override
  String get onboardingSaveProgressFailed =>
      'CopyPaste はセットアップの進行状況を保存できませんでした。';

  @override
  String get onboardingStartAtLogin => 'ログイン時に起動';

  @override
  String get onboardingStartAtLoginSemantics => 'ログイン時に CopyPaste を起動';

  @override
  String get onboardingQuickPasteShortcutDescription => 'どのアプリからでも';

  @override
  String get onboardingTrustLine => '暗号化して保存。シークレットは非表示。アプリの除外は「プライバシー」で。';

  @override
  String get onboardingStartAtLoginDescription => 'サインイン直後からコピーを記録します。';

  @override
  String get onboardingStartAtLoginEnableFailed =>
      'ログイン時の起動を有効にできませんでした。このまま続行できます。';

  @override
  String get onboardingStartAtLoginUpdateFailed =>
      'ログイン時の起動を更新できませんでした。このまま続行できます。';

  @override
  String get onboardingMacosTitle => 'Mac をセットアップ';

  @override
  String get onboardingAccessibility => 'アクセシビリティ';

  @override
  String get onboardingAutoPasteEnabled => '自動ペーストが有効です';

  @override
  String get onboardingAutoPasteOptional => 'オプション。使っていたアプリに貼り付けます。';

  @override
  String get sharedPasteAccessTitle => 'ほかのアプリからペースト';

  @override
  String get sharedPasteAccessAllowed => '許可済み：CopyPaste はすべてのコピーを保存します';

  @override
  String get sharedPasteAccessNotAsked => 'macOS に確認されたら「許可」を選んでください';

  @override
  String get sharedPasteAccessAsk => 'コピーのたびに確認されます。CopyPaste を「許可」にしてください';

  @override
  String get sharedPasteAccessDenied => 'コピーは保存されません。CopyPaste を「許可」にしてください';

  @override
  String get sharedPasteAccessOpenFailed => '「プライバシーとセキュリティ」設定を開けませんでした。';

  @override
  String get onboardingMacosStartAtLoginUnavailable =>
      'インストールされた CopyPaste アプリで利用できます。';

  @override
  String get onboardingLoginItemApprovalTitle => 'ログイン項目の承認が必要です';

  @override
  String get onboardingLoginItemApprovalMessage =>
      '「システム設定」で CopyPaste を許可してから、ここに戻ってください。';

  @override
  String get onboardingMacosStateReadFailed =>
      'CopyPaste は macOS のセットアップ状態を読み取れませんでした。';

  @override
  String get onboardingMacosAccessibilityRequestFailed =>
      'アクセシビリティの許可を要求できませんでした。';

  @override
  String get onboardingMacosStateRefreshFailed =>
      'CopyPaste は macOS のセットアップ状態を更新できませんでした。';

  @override
  String get onboardingMacosAccessibilityRefreshFailed =>
      'アクセシビリティの状態を更新できませんでした。';

  @override
  String get onboardingMacosLoginItemsOpenFailed => '「ログイン項目」設定を開けませんでした。';

  @override
  String get onboardingMacosStartAtLoginApproval =>
      'ログイン時に起動するには、「システム設定」での承認が必要です。';

  @override
  String get onboardingMacosStartAtLoginDisableFailed =>
      'ログイン時の起動を無効にできませんでした。';

  @override
  String get onboardingWindowsTitle => 'PC をセットアップ';

  @override
  String get onboardingWindowsStartAtLoginUnavailable =>
      'このインストールでは利用できません。このまま続行できます。';

  @override
  String get onboardingTaskManagerDisabledTitle => 'タスク マネージャーで無効になっています';

  @override
  String get onboardingTaskManagerDisabledMessage =>
      'Windows のスタートアップ アプリで CopyPaste を有効にしてから、ここに戻ってください。';

  @override
  String get onboardingWindowsTaskManagerDisabled =>
      'ログイン時の起動はタスク マネージャーで無効になっています。後で Windows の設定から有効にできます。';

  @override
  String get onboardingWindowsStartAtLoginUnavailableNotice =>
      'ログイン時の起動は利用できません。このまま続行できます。';

  @override
  String get onboardingWindowsStateReadFailed =>
      'CopyPaste は Windows のセットアップ状態を読み取れませんでした。';

  @override
  String get onboardingWindowsStartupSettingsFailed =>
      'Windows のスタートアップ設定を開けませんでした。';

  @override
  String get onboardingWindowsStartAtLoginChangeLater =>
      'ログイン時の起動を更新できませんでした。後で「設定」から変更できます。';

  @override
  String get onboardingLinuxChecking => 'Linux のデスクトップセッションを確認しています。';

  @override
  String get onboardingLinuxTitle => 'Linux デスクトップをセットアップ';

  @override
  String get onboardingLinuxSubtitle =>
      'CopyPaste でクリップボードのコピー元を特定し、Quick Paste を使用するには、検証済みのデスクトップ統合が必要です。';

  @override
  String get onboardingLinuxSession => 'デスクトップセッション';

  @override
  String get onboardingLinuxX11Detected => 'X11 セッションを検出しました。';

  @override
  String get onboardingLinuxWaylandDetected => 'Wayland セッションを検出しました。';

  @override
  String get onboardingLinuxSessionUnsupported =>
      '対応している X11 または Wayland のデスクトップセッションが検出されませんでした。';

  @override
  String get onboardingLinuxCapture => 'クリップボードの記録';

  @override
  String get onboardingLinuxCaptureReady => '準備ができました。';

  @override
  String get onboardingLinuxCompanion => 'GNOME または KDE コンパニオン';

  @override
  String get onboardingLinuxCompanionReady => '準備ができました。';

  @override
  String get onboardingLinuxCompanionCapturePaused =>
      'コピー元アプリの除外設定により、クリップボードの記録が一時停止しています。再開するには、署名済みのコンパニオンを有効にしてください。';

  @override
  String get onboardingLinuxCompanionInstall =>
      'CopyPaste に付属しています。セットアップを開いて有効にしてから、ここに戻ってください。';

  @override
  String get onboardingLinuxCompanionNextLogin =>
      '有効になりました。サインアウトして再度サインインし、CopyPaste をもう一度開いてください。';

  @override
  String get onboardingLinuxOpenSetup => 'セットアップを開く';

  @override
  String get onboardingLinuxKeyboardControl => 'キーボード操作';

  @override
  String get onboardingLinuxKeyboardAllowed => 'Quick Paste 用に許可されています。';

  @override
  String get onboardingLinuxKeyboardUnsupported => 'このデスクトップセッションでは利用できません。';

  @override
  String get onboardingLinuxAllowKeyboard => 'キーボード操作を許可';

  @override
  String get onboardingLinuxQuickPasteReady => '準備ができました。';

  @override
  String get onboardingLinuxQuickPastePending =>
      '必要なデスクトップ統合が有効になると使用できるようになります。';

  @override
  String get onboardingLinuxLinks => 'CopyPaste リンク';

  @override
  String get onboardingLinuxLinksRegistered => 'このアプリで開きます。';

  @override
  String get onboardingLinuxLinksUnregistered =>
      'ペアリングの招待用に CopyPaste リンクを登録します。';

  @override
  String get onboardingLinuxRegisterLinks => 'リンクを登録';

  @override
  String get onboardingLinuxScreenshotBlocking => 'スクリーンショットのブロック';

  @override
  String get onboardingLinuxScreenshotBlockingUnavailable =>
      'Linux では利用できません。保存データは暗号化されたままです。';

  @override
  String get onboardingLinuxCheckAgain => '再確認';

  @override
  String get onboardingLinuxStatusReadFailed =>
      'CopyPaste は Linux 統合の状態を読み取れませんでした。';

  @override
  String get onboardingLinuxSetupOpenFailed => 'デスクトップ統合をセットアップできませんでした。';

  @override
  String get onboardingLinuxKeyboardDenied => 'キーボード操作の許可が得られませんでした。';

  @override
  String get onboardingLinuxStartAtLoginFailed => 'ログイン時の起動を更新できませんでした。';

  @override
  String get onboardingLinuxLinksFailed => 'CopyPaste リンクを登録できませんでした。';

  @override
  String get onboardingLinuxStatusRefreshFailed => 'Linux 統合の状態を更新できませんでした。';

  @override
  String get onboardingLinuxX11ClipboardUnavailable =>
      'この X11 セッションではクリップボードにアクセスできません。';

  @override
  String get onboardingLinuxSessionRequired =>
      'CopyPaste には X11 または Wayland のデスクトップセッションが必要です。';

  @override
  String get onboardingAndroidFullCapture => 'フル記録';

  @override
  String get onboardingAndroidBackgroundCapture => 'バックグラウンド記録';

  @override
  String get onboardingAndroidFullCaptureDescription =>
      '一度設定したら、実際のコピーで動作を確認します。';

  @override
  String get onboardingAndroidLimitedCapture => '制限付き記録';

  @override
  String get onboardingAndroidLimitedCaptureDescription =>
      'CopyPaste に共有するか、コピー後にこのアプリに戻ります。';

  @override
  String get onboardingAndroidNotification => '記録の通知';

  @override
  String get onboardingAndroidNotificationDescription => '記録の実行中に必要です';

  @override
  String get onboardingAndroidBackgroundActivity => 'バックグラウンドでの動作';

  @override
  String get onboardingAndroidBackgroundActivityDescription =>
      '記録の取りこぼしを減らすために推奨';

  @override
  String get onboardingAndroidOpen => '開く';

  @override
  String get onboardingAndroidApplyAccess => '記録へのアクセスを適用';

  @override
  String get onboardingAndroidApplyAccessDescription =>
      '1 回限りです。その後 Shizuku は必要ありません。';

  @override
  String get onboardingAndroidFullCaptureLater => 'フル記録は後で設定できます。';

  @override
  String get onboardingAndroidCaptureWorking => 'バックグラウンド記録は動作しています';

  @override
  String get onboardingAndroidVerifyCopy => '実際のコピーで確認';

  @override
  String get onboardingAndroidCopyReached => '新しいクリップがローカルの履歴に届きました。';

  @override
  String get onboardingAndroidCopyInstruction => '別のアプリでコピーしてから、ここに戻ってください。';

  @override
  String get onboardingAndroidStartCapture => '記録を開始';

  @override
  String get onboardingAndroidStateReadFailed =>
      'CopyPaste は Android のセットアップ状態を読み取れませんでした。';

  @override
  String get onboardingAndroidStateRefreshFailed => 'Android の記録状態を更新できませんでした。';

  @override
  String get onboardingAndroidMonitoringUnavailable =>
      'Android のセットアップを監視できません。';

  @override
  String get onboardingAndroidIntakeFailed => 'クリップボードの記録を有効にできませんでした。';

  @override
  String get onboardingAndroidStopCaptureFailed => 'バックグラウンド記録を停止できませんでした。';

  @override
  String get onboardingAndroidBatterySettingsFailed => '電池の設定を開けませんでした。';

  @override
  String get onboardingAndroidGrantsFailed =>
      'CopyPaste は Shizuku で許可されていますが、記録へのアクセスを適用できませんでした。';

  @override
  String get onboardingAndroidAllowInShizuku =>
      '記録へのアクセスを適用するには、Shizuku で CopyPaste を許可してください。';

  @override
  String get onboardingAndroidGrantAccessFirst =>
      '先にバックグラウンドでのクリップボードアクセスを許可してください。';

  @override
  String get onboardingAndroidAllowNotificationsFirst =>
      'バックグラウンド記録を開始する前に、通知を許可してください。';

  @override
  String get onboardingAndroidStartCaptureFailed => 'バックグラウンド記録を開始できませんでした。';

  @override
  String get onboardingAndroidSetupOpenFailed => 'Android の記録セットアップを開けませんでした。';

  @override
  String get onboardingAndroidChoiceSaveFailed =>
      'Android のセットアップの選択を保存できませんでした。';

  @override
  String get modulesMarketplaceTab => 'マーケットプレイス';

  @override
  String get modulesInstalledTab => 'インストール済み';

  @override
  String get modulesRefresh => '更新';

  @override
  String get modulesInstallFromFile => 'ファイルからインストール';

  @override
  String get modulesPackageFileType => 'CopyPaste モジュール';

  @override
  String get modulesSearchPlaceholder => 'モジュールを検索';

  @override
  String get modulesOperationFailed => 'モジュールの操作に失敗しました';

  @override
  String get modulesUnavailableTitle => 'モジュールを利用できません';

  @override
  String get modulesNoneInstalled => 'インストール済みのモジュールはありません';

  @override
  String get modulesNoMatches => '一致するモジュールはありません';

  @override
  String get modulesChooseFromMarketplace => 'マーケットプレイスからモジュールを選択してください。';

  @override
  String get modulesTryDifferentSearch => '別のキーワードで検索してください。';

  @override
  String get modulesMarketplaceUnavailableTitle => 'マーケットプレイスを利用できません';

  @override
  String get modulesNoneAvailable => '利用できるモジュールはありません';

  @override
  String get modulesNoneAvailableMessage => 'モジュールが公開されると、ここに表示されます。';

  @override
  String modulesEnableModule(String module) {
    return '$module を有効にする';
  }

  @override
  String get modulesInstall => 'インストール';

  @override
  String modulesUpdateTo(String version) {
    return '$version にアップデート';
  }

  @override
  String get modulesRemoveModule => 'モジュールを削除';

  @override
  String get modulesModuleSettings => 'モジュールの設定';

  @override
  String modulesSettingsTitle(String module) {
    return '$module の設定';
  }

  @override
  String get modulesDownloadingModel => '言語モデルをダウンロードしています…';

  @override
  String get modulesRun => '実行';

  @override
  String modulesRemoveTitle(String module) {
    return '$module を削除しますか？';
  }

  @override
  String get modulesRemoveMessage => 'モジュールとそのローカル設定が削除されます。';

  @override
  String get modulesRemove => '削除';

  @override
  String get modulesRemoveFailed => 'モジュールを削除できませんでした。';

  @override
  String get modulesCloseSettings => 'モジュールの設定を閉じる';

  @override
  String get modulesRemoved => 'モジュールを削除しました';

  @override
  String get modulesNoSettingsTitle => '追加の設定はありません';

  @override
  String get modulesSetUpSmsAccess => 'SMS へのアクセスを設定';

  @override
  String get modulesRestartApp => 'CopyPaste を再起動';

  @override
  String get modulesSmsAccessTitle => 'SMS へのアクセス';

  @override
  String get modulesCloseSmsAccess => 'SMS へのアクセスを閉じる';

  @override
  String get modulesSmsReady =>
      'アクセスの準備ができました。新しいコードのコピーを開始するには、SMS コードを有効にしてください。';

  @override
  String get modulesSmsAllowAccess =>
      '新しい SMS メッセージからコードをコピーするには、アクセスを許可してください。';

  @override
  String get modulesSmsNotification => 'SMS の通知';

  @override
  String get modulesSmsNotificationDescription => 'SMS コードの実行中に必要です';

  @override
  String get modulesSmsConsent => 'コードごとに 1 回タップ';

  @override
  String get modulesSmsConsentDescription => 'クイック設定の「SMS コード」をタップして許可';

  @override
  String get modulesSmsConsentListening => '次のコードを 5 分間待機中';

  @override
  String get modulesSmsConsentUnavailable =>
      'Google Play 開発者サービスが必要です。CopyPaste SMS を使用してください。';

  @override
  String get modulesSmsWaitForCode => 'コードを待つ';

  @override
  String get modulesSmsConsentFailed => 'コードの待機を開始できませんでした。';

  @override
  String get modulesSmsAutomaticOptional => '任意：タップせずにすべてのコードをコピー';

  @override
  String get modulesSmsApp => 'CopyPaste SMS';

  @override
  String get modulesSmsAppDescription => 'SMSを読み取る唯一の別アプリ';

  @override
  String get modulesSmsApplyAccess => 'SMS へのアクセスを適用';

  @override
  String get modulesSmsApplyAccessDescription => '1 回だけ必要です。';

  @override
  String get modulesSmsSetupFailed => 'SMS のセットアップに失敗しました';

  @override
  String get modulesFileSelectionFailed => 'ファイルの選択に失敗しました';

  @override
  String get modulesChooseFile => 'ファイルを選択';

  @override
  String modulesModelReady(String model) {
    return '$model モデルの準備ができました';
  }

  @override
  String modulesModelDownload(String model, String size) {
    return '$model モデル · $size MiB のダウンロード';
  }

  @override
  String get modulesPlatformsUnknown => 'プラットフォーム：不明';

  @override
  String modulesPlatforms(String platforms) {
    return 'プラットフォーム：$platforms';
  }

  @override
  String get modulesCatalogSignatureInvalid => 'モジュールカタログの署名が無効です。';

  @override
  String get modulesCatalogOutdated => 'モジュールカタログが古くなっています。';

  @override
  String get modulesMarketplaceConnectFailed => 'モジュールマーケットプレイスに接続できませんでした。';

  @override
  String get modulesMarketplaceTimeout => 'モジュールマーケットプレイスから応答がありませんでした。';

  @override
  String get modulesIncompatible => 'このモジュールはこのデバイスと互換性がありません。';

  @override
  String get modulesPackageSizeInvalid => 'モジュールパッケージのサイズが無効です。';

  @override
  String get modulesDownloadInterrupted => 'モジュールのダウンロードが中断されました。';

  @override
  String get modulesDownloadTimeout => 'モジュールのダウンロードから応答がありませんでした。';

  @override
  String get modulesPackageUrlUntrusted => 'モジュールパッケージの URL は信頼されていません。';

  @override
  String get modulesDownloadLeftGithub => 'モジュールのダウンロードが GitHub 外にリダイレクトされました。';

  @override
  String get modulesDownloadTooManyRedirects => 'モジュールのダウンロードでリダイレクトが多すぎます。';

  @override
  String get modulesDownloadTooLarge => 'モジュールのダウンロードが大きすぎます。';

  @override
  String get modulesPackageIntegrityFailed => 'モジュールパッケージの整合性チェックに失敗しました。';

  @override
  String get modulesDownloadUnavailable => 'このモジュールは現在ダウンロードできません。';

  @override
  String get modulesMarketplaceUnavailableRetry =>
      'モジュールマーケットプレイスを利用できません。もう一度お試しください。';

  @override
  String get modulesCatalogInvalid => 'モジュールカタログが無効です。';

  @override
  String get modulesThisSystem => 'このシステム';

  @override
  String modulesSystemRequirement(String system, String version) {
    return '$system $version 以降';
  }

  @override
  String get modulesNotAvailableForDevice => 'このデバイスでは利用できません。';

  @override
  String get modulesAppVersionUnverified =>
      'インストールされている CopyPaste のバージョンを確認できませんでした。';

  @override
  String modulesAppVersionUnsupported(String version) {
    return 'このモジュールは CopyPaste $version に対応していません。';
  }

  @override
  String modulesRequires(String requirement) {
    return '$requirement が必要です。';
  }

  @override
  String get modulesSmsSetupRequired => 'このモジュールを有効にする前に、SMS へのアクセスを設定してください。';

  @override
  String get modulesSmsMonitoringStillEnabled =>
      'SMS の監視を開始できませんでした。モジュールは有効のままです。再試行するには、もう一度無効にしてください。';

  @override
  String get modulesSmsMonitoringDisabled =>
      'SMS の監視を開始できませんでした。モジュールは無効になりました。';

  @override
  String get modulesSmsMonitoringUnconfirmed =>
      'SMS の監視を開始できませんでした。モジュールの有効状態を確認できませんでした。';

  @override
  String get modulesSmsMonitoringFailed => 'SMS の監視を開始できませんでした。';

  @override
  String get modulesSmsAndroidOnly => 'SMS へのアクセスは Android でのみ利用できます。';

  @override
  String get modulesSmsMonitoringNeedsSetup => 'SMS の監視にはセットアップが必要です。';

  @override
  String get modulesSmsMonitoringUnavailable => 'SMS の監視を確認できませんでした。';

  @override
  String get modulesOperationIncomplete => 'モジュールの操作を完了できませんでした。';

  @override
  String get modulesUnsupportedEvent => 'モジュールが対応していないイベントを使用しています。';

  @override
  String get modulesUnsupportedResult => 'モジュールが対応していない結果を返しました。';

  @override
  String get modulesUnsupportedField => 'モジュールが対応していないフィールドを使用しています。';

  @override
  String get modulesResponseInvalid => 'モジュールの応答が無効です。';

  @override
  String get modulesFileSelectionUnavailable => 'ここでは利用できません。';

  @override
  String modulesFileNotAccepted(String field) {
    return '$field は受け付けられないファイルです。';
  }

  @override
  String get modulesSmsVerifyFailed => 'SMS へのアクセスを確認できませんでした。';

  @override
  String get modulesSmsAllowNotifications =>
      'SMS コードをバックグラウンドで動作させ続けるには、通知を許可してください。';

  @override
  String get modulesSmsNotGranted => 'SMS へのアクセスが許可されませんでした。';

  @override
  String get modulesSmsConfigureFailed => 'SMS へのアクセスを設定できませんでした。';

  @override
  String get onboardingLinuxContinueBasic => '基本の記録で続ける';

  @override
  String get onboardingLinuxCompanionOptional =>
      'オプション。Quick Paste とコピー元アプリの除外に必要です。';

  @override
  String get onboardingLinuxKeyboardOptional =>
      'オプション。Quick Paste で前のアプリに戻るために必要です。';

  @override
  String get onboardingLinuxWaylandClipboardUnavailable =>
      'この Wayland セッションではクリップボードにアクセスできません。署名済みの GNOME または KDE コンパニオンを有効にしてから、再確認してください。';

  @override
  String get sharedLinuxCaptureWaylandUnreachable =>
      'Wayland ディスプレイに接続できません。CopyPaste を再起動してください。';

  @override
  String get sharedLinuxCaptureXwaylandOnly =>
      'XWayland にしか接続できません。デスクトップから CopyPaste を起動してください。';

  @override
  String get sharedLinuxCaptureDataControlMissing =>
      'このコンポジターはクリップボードへのアクセスを許可しません。X11 セッションを使用してください。';

  @override
  String get sharedLinuxCaptureCompanionRequired =>
      '記録にはデスクトップコンパニオンが必要です。セットアップを開き、記録が始まらない場合はサインアウトして再度サインインしてください。';

  @override
  String get sharedLinuxCaptureCompanionOutdated =>
      'デスクトップコンパニオンが古くなっています。セットアップを開いて更新し、サインアウトして再度サインインしてください。';

  @override
  String get sharedLinuxCaptureNoSeat =>
      'コンポジターが入力シートを報告していません。サインアウトして再度サインインしてください。';

  @override
  String get sharedLinuxCaptureSandboxed =>
      'サンドボックスがクリップボードを隠しています。deb または AppImage をインストールしてください。';

  @override
  String get sharedLinuxCaptureX11Unreachable =>
      'X11 ディスプレイを開けません。CopyPaste を再起動してください。';

  @override
  String get sharedLinuxCaptureXfixesMissing =>
      'X サーバーに XFixes 2 がありません。更新するか Wayland を使用してください。';

  @override
  String get sharedLinuxCaptureReconnecting => 'クリップボードとの接続が切れました。再接続しています…';

  @override
  String get sharedLinuxCaptureBasic => '基本の記録が有効です。コピーはコピー元アプリの情報なしで保存されます。';

  @override
  String get sharedLinuxCaptureExclusionsUnsupported =>
      'コピー元アプリの除外設定により、クリップボードの記録が一時停止しています。このデスクトップはコピー元アプリを通知しません。再開するには、除外するアプリを削除してください。';

  @override
  String get sharedLinuxCaptureGnomeUnsupported =>
      'CopyPaste はこのバージョンの GNOME にまだ対応していないため、クリップボードの記録と Quick Paste はここでは動作しません。CopyPaste の更新を確認してください。';

  @override
  String get sharedLinuxCaptureUnavailable => 'クリップボードを記録できません。再確認してください。';

  @override
  String get historyMoreActions => 'その他の操作';

  @override
  String get historyTagsAction => 'タグ…';

  @override
  String deviceAuthReasonUnlockSecrets(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'シークレットクリップのロック解除',
      'other': 'シークレットクリップのロックを解除',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonCopySecret(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'シークレットクリップのコピー',
      'other': 'シークレットクリップをコピー',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonUnlockApp(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'CopyPaste のロック解除',
      'other': 'CopyPaste のロックを解除',
    });
    return '$_temp0';
  }

  @override
  String get appLockTitle => 'CopyPaste はロックされています';

  @override
  String get appLockMessage => 'ロックを解除すると履歴が表示されます。';

  @override
  String get appLockUnlock => 'ロックを解除';

  @override
  String get commonOn => 'オン';

  @override
  String get commonOff => 'オフ';

  @override
  String get settingsQuickPasteStartFailed =>
      'Quick Paste を開始できなかったため、ショートカットは機能しません。';

  @override
  String settingsQuickPasteShortcutInUse(String shortcut) {
    return '$shortcut は別のアプリで使用されています。別のショートカットを選択してください。';
  }

  @override
  String get devicesEmptyTitle => 'ほかのデバイスはまだペアリングされていません';

  @override
  String get devicesEmptyMessage => '同じネットワーク上のデバイスとペアリングして履歴を同期します。';

  @override
  String get pairingStateNotCompleted => 'ペアリングは完了しませんでした';

  @override
  String get pairingStepInvite => '招待';

  @override
  String get pairingStepScan => 'スキャン';

  @override
  String get pairingStepCode => 'コード';

  @override
  String get pairingStepRequest => 'リクエスト';

  @override
  String get pairingStepConnect => '接続';

  @override
  String get pairingStepConfirm => '確認';

  @override
  String get pairingStepPaired => 'ペアリング済み';

  @override
  String get pairingOtherDevice => 'もう一方のデバイス';

  @override
  String get pairingDecisionNotConfirmed => '未確認';

  @override
  String get pairingDecisionSending => '決定を送信しています…';

  @override
  String get pairingDecisionConfirmed => '確認済み';

  @override
  String get pairingDecisionRejected => '拒否済み';

  @override
  String get pairingDecisionWaiting => '確認を待っています';

  @override
  String get pairingDecisionUnknown => '回答は不明';

  @override
  String get pairingCodeNotAccepted =>
      'コードが受け入れられませんでした。期限切れの可能性があります。もう一方のデバイスを確認してください。';

  @override
  String get pairingDecisionAfterLocalConfirm => '確認後に表示されます';

  @override
  String syncHeaderDeviceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のデバイス',
    );
    return '$_temp0';
  }

  @override
  String historyClipLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    return '$_temp0';
  }

  @override
  String get appNavigationLabel => 'メインナビゲーション';

  @override
  String sharedStepCounter(int step, int count) {
    return 'ステップ $step/$count';
  }

  @override
  String sharedStepSemantics(int step, int count, String name) {
    return 'ステップ $step/$count: $name';
  }

  @override
  String get modulesPhaseDownload => 'ダウンロード';

  @override
  String get modulesPhaseInstall => 'インストール';

  @override
  String modulesInstallingModule(String module) {
    return '$module をインストール中';
  }

  @override
  String modulesUpdatingModule(String module) {
    return '$module をアップデート中';
  }

  @override
  String get commonDismiss => '閉じる';

  @override
  String get settingsRetentionConfirmTitle => '古い履歴を削除しますか？';

  @override
  String settingsRetentionConfirmMessage(String limit) {
    return '新しい上限：$limit。これより古いピン留めされていないクリップは完全に削除されます。';
  }

  @override
  String get settingsStorageQuotaConfirmTitle => 'ストレージの上限を下げますか？';

  @override
  String settingsStorageQuotaConfirmMessage(String size) {
    return '新しい上限：$size。超えた分は古いピン留めされていないクリップから完全に削除されます。';
  }

  @override
  String get settingsHistoryLimitConfirmTitle => '件数の上限を下げますか？';

  @override
  String settingsHistoryLimitConfirmMessage(String limit) {
    return '新しい上限：$limit。超えた分は古いピン留めされていないクリップから完全に削除されます。';
  }

  @override
  String get settingsLimitConfirmAction => '上限を適用';

  @override
  String get settingsHideEverywhereTitle => 'CopyPaste を完全に非表示にしますか？';

  @override
  String get settingsHideEverywhereMessage =>
      '両方オフにするとアイコンが表示されません。開くには CopyPaste を再度起動します。';

  @override
  String settingsHideEverywhereShortcutMessage(String shortcut) {
    return '両方オフにするとアイコンが表示されません。開くには $shortcut を押すか、CopyPaste を再度起動します。';
  }

  @override
  String get settingsHideEverywhereAction => '非表示にする';

  @override
  String get settingsExportDoneTitle => 'テキスト履歴をエクスポートしました';

  @override
  String get settingsBackupDoneTitle => 'バックアップを作成しました';

  @override
  String get settingsRestoreDoneTitle => '履歴を復元しました';

  @override
  String get historyImportDoneTitle => '履歴をインポートしました';

  @override
  String get historyImportCancelledTitle => 'インポートを中止しました';

  @override
  String get historyImportCancelledMessage => '追加済みのクリップは履歴に残ります。';

  @override
  String settingsExportedTextClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'テキストクリップ $count 件',
    );
    return '$_temp0';
  }

  @override
  String settingsExportUnreadableClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件は読み取れませんでした',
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
      other: '$countString 件のクリップをインポートしました',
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
      other: '重複 $countString 件をスキップ',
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
      other: '$countString 件をスキップ',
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
    return '$quota 中 $used を使用';
  }

  @override
  String storageUsageNoQuota(String used) {
    return '$used を使用';
  }

  @override
  String get storageUsageOverQuota => '上限超過';

  @override
  String storageUsageOldestClip(String date) {
    return '最も古いクリップ：$date';
  }

  @override
  String storageUsageDetail(String usage, String detail) {
    return '$usage · $detail';
  }

  @override
  String settingsStorageQuotaConfirmRemovesMessage(String size, String used) {
    return '新しい上限：$size。現在 $used を使用中のため、古いピン留めされていないクリップから完全に削除されます。';
  }

  @override
  String historySectionClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenApp => 'CopyPaste を開く';

  @override
  String get trayOpenQuickPaste => 'Quick Paste を開く';

  @override
  String trayOpenQuickPasteWithShortcut(String shortcut) {
    return 'Quick Paste を開く ($shortcut)';
  }

  @override
  String get trayRecent => '最近';

  @override
  String get trayRecentLoading => '読み込み中…';

  @override
  String get trayRecentFailed => 'クリップを読み込めませんでした';

  @override
  String get trayRecentEmpty => 'まだクリップがありません';

  @override
  String trayRecentHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '最近のクリップ $count 件を非表示',
    );
    return '$_temp0';
  }

  @override
  String get trayRecentSecret => 'シークレット';

  @override
  String get trayCopyLatestFromOtherDevice => '別のデバイスの最新クリップをコピー';

  @override
  String get trayCaptureNow => '今すぐ記録';

  @override
  String trayPausedUntil(String time) {
    return '$time まで一時停止中';
  }

  @override
  String get trayPauseFor => '一時停止する時間…';

  @override
  String get trayPauseFor15Minutes => '15 分';

  @override
  String get trayPauseForOneHour => '1 時間';

  @override
  String get trayPauseUntilResumed => '再開するまで';

  @override
  String trayPasteQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paste Queue: $count 件',
    );
    return '$_temp0';
  }

  @override
  String trayPasteQueueCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '収集中: $count 件',
    );
    return '$_temp0';
  }

  @override
  String trayRecentlySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '最近スキップ ($count)',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenContentRules => 'コンテンツルールを開く';

  @override
  String get trayRecentSettingsTitle => 'メニューバーとシステムトレイ';

  @override
  String get trayRecentSettingsDescription =>
      'メニューバーまたはシステムトレイのメニューで「最近」に表示する内容です。';

  @override
  String get trayRecentCountTitle => '最近のクリップ';

  @override
  String get trayRecentCountDescription => 'メニューに表示する最新クリップの数です。';

  @override
  String get trayRecentPreviewTitle => '最近のクリップのプレビュー';

  @override
  String get trayRecentPreviewDescription => 'メニューに表示するクリップのテキスト量です。';

  @override
  String get trayRecentPreviewFull => '完全なプレビュー';

  @override
  String get trayRecentPreviewTitles => '種類と取得元のみ';

  @override
  String get trayRecentPreviewHidden => '非表示';

  @override
  String get trayRecentSettingsKeywords => 'トレイ メニューバー 最近 プレビュー プライバシー 件数';

  @override
  String get transformsPaletteTitle => 'テキストを変換';

  @override
  String get transformsFilterPlaceholder => '変換を絞り込む';

  @override
  String get transformsNoMatches => '一致する変換はありません';

  @override
  String get transformsGroupResults => '結果';

  @override
  String get transformsGroupSuggested => 'おすすめ';

  @override
  String get transformsGroupRecent => '最近';

  @override
  String get transformsGroupFavorites => 'お気に入り';

  @override
  String get transformsGroupPipelines => 'パイプライン';

  @override
  String get transformsCategoryStructure => 'JSON・YAML・CSV・XML';

  @override
  String get transformsCategoryEncode => 'エンコードとデコード';

  @override
  String get transformsCategoryCase => '大文字と小文字';

  @override
  String get transformsCategoryHash => 'ハッシュ';

  @override
  String get transformsCategoryLines => '行と空白';

  @override
  String get transformsCategoryClean => 'クリーンアップ';

  @override
  String get transformsCategoryUrl => 'リンク';

  @override
  String get transformsCategoryMarkup => 'リッチテキストと Markdown';

  @override
  String get transformsCategoryDev => '開発者';

  @override
  String get transformsCategoryOther => 'その他';

  @override
  String transformsStepLabel(int step, String name) {
    return '$step · $name';
  }

  @override
  String transformsThenLabel(String name) {
    return '次に: $name';
  }

  @override
  String get transformsStepEnabled => 'このステップを実行';

  @override
  String get transformsMoveEarlier => '上へ移動';

  @override
  String get transformsMoveLater => '下へ移動';

  @override
  String get transformsRemoveStep => 'ステップを削除';

  @override
  String get transformsSavePipeline => 'パイプラインとして保存';

  @override
  String get transformsSavePipelineTitle => 'パイプラインを保存';

  @override
  String get transformsSavePipelineFailed => 'パイプラインを保存できませんでした。';

  @override
  String get transformsPipelineNameLabel => '名前';

  @override
  String get transformsPipelineDescriptionLabel => '説明（任意）';

  @override
  String get transformsPipelineStepsLabel => 'ステップ';

  @override
  String get transformsPipelineNoSteps => 'ステップを1つ以上追加してください。';

  @override
  String get transformsPipelineNameRequired => '名前を入力してください。';

  @override
  String get transformsPipelineNameTooLong => '80文字以内にしてください。';

  @override
  String get transformsPipelineNameTaken => '同じ名前のパイプラインがすでにあります。';

  @override
  String get transformsPipelineSavedTitle => 'パイプラインを保存しました';

  @override
  String transformsPipelineSavedMessage(String name) {
    return '$name は「パイプライン」にあります。';
  }

  @override
  String transformsPipelineSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ステップ',
    );
    return '$_temp0';
  }

  @override
  String transformsPipelineCopyName(String name, int index) {
    return '$name ($index)';
  }

  @override
  String get transformsRemovedPipeline => '削除されたパイプライン';

  @override
  String get transformsNeedsNewerVersion => '新しいバージョンの CopyPaste が必要です';

  @override
  String get transformsLoadFailed => '変換を読み込めませんでした。';

  @override
  String get transformsNotTextTitle => '変換はテキストに対して行います';

  @override
  String get transformsNotTextMessage =>
      'このクリップは画像、ファイル、または色です。テキストのクリップを選ぶか、テキストをコピーしてください。';

  @override
  String get transformsPlainTextHint => '結果は書式なしのプレーンテキストです。';

  @override
  String get transformsNothingTitle => '変換するものがありません';

  @override
  String get transformsNothingMessage => 'テキストをコピーするか、履歴からクリップを選んでください。';

  @override
  String get transformsPickTransform => '変換を選んでください';

  @override
  String get transformsPickTransformHint => 'Tab でステップとして追加、Enter で結果を適用します。';

  @override
  String get transformsPreviewing => 'プレビューを更新中…';

  @override
  String transformsCounts(int lines, int words, int chars) {
    return '行: $lines · 単語: $words · 文字: $chars';
  }

  @override
  String get transformsNoChanges => '変更なし';

  @override
  String transformsTruncated(String size) {
    return '$size のうち最初の 64 KiB を表示しています';
  }

  @override
  String get transformsRandom => 'ランダム';

  @override
  String get transformsNotRun => '未実行';

  @override
  String get transformsSensitiveHidden => '結果は機密のため非表示です。';

  @override
  String get transformsReveal => '表示';

  @override
  String get transformsPaneOutput => '出力';

  @override
  String get transformsPaneInput => '入力';

  @override
  String get transformsPaneChanges => '変更点';

  @override
  String get transformsCannotTransform => 'このテキストは変換できません';

  @override
  String transformsStepFailed(int step, String name, String message) {
    return 'ステップ $step · $name: $message';
  }

  @override
  String get transformsUseHexOutput => '16進数で表示';

  @override
  String get transformsActionPaste => '貼り付け';

  @override
  String get transformsActionSave => '新しいクリップとして保存';

  @override
  String get transformsCopiedMessage => '結果は履歴にもあります。';

  @override
  String get transformsSavedTitle => '保存しました';

  @override
  String get transformsSavedMessage => '結果は履歴に新しいクリップとして追加されました。';

  @override
  String get transformsPasteFailedTitle => '貼り付けできませんでした';

  @override
  String get transformsPasteFailedMessage => '結果はクリップボードにあります。手動で貼り付けてください。';

  @override
  String transformsErrorAt(String message, int line, int column) {
    return '$message（$line 行 $column 列）';
  }

  @override
  String get transformsErrorBinary => 'デコードしたデータはテキストではなくバイナリです';

  @override
  String get transformsErrorTooLarge => '大きすぎて変換できません';

  @override
  String get transformsErrorInvalidParam => 'このステップの設定が無効です';

  @override
  String get transformsErrorCancelled => 'キャンセルしました';

  @override
  String get transformsErrorTooExpensive => 'パターンの処理が重すぎます';

  @override
  String get transformsErrorPattern => 'パターンが無効です';

  @override
  String get transformsErrorTimestampUnit => '数値が秒かミリ秒かを選んでください';

  @override
  String get transformsErrorTimeLimit => '時間がかかりすぎました';

  @override
  String get transformsErrorExternalEntity => '外部エンティティは使用できません';

  @override
  String get transformsErrorJwtEncrypted => '暗号化されたトークンはデコードできません';

  @override
  String get transformsErrorJson => '無効な JSON';

  @override
  String get transformsErrorYaml => '無効な YAML';

  @override
  String get transformsErrorXml => '無効な XML';

  @override
  String get transformsErrorCsv => '無効な CSV';

  @override
  String get transformsErrorBase64 => '無効な Base64';

  @override
  String get transformsErrorHex => '無効な16進数';

  @override
  String get transformsErrorEscape => '無効なエスケープシーケンス';

  @override
  String get transformsErrorUrl => 'パーセントエンコードが不正です';

  @override
  String get transformsErrorJwt => '有効な JWT ではありません';

  @override
  String get transformsErrorDate => '認識できる日付またはタイムスタンプではありません';

  @override
  String get transformsErrorGeneric => 'このステップは入力を変換できません';

  @override
  String get transformsWarningSignedLink => '署名付きリンクは変更していません';

  @override
  String get transformsWarningExpired => '期限切れ';

  @override
  String get transformsWarningNotYetValid => 'まだ有効ではありません';

  @override
  String get transformsWarningSignatureNotVerified => '署名は検証されていません';

  @override
  String get transformsWarningDuplicateKeys => '重複したキー';

  @override
  String get transformsWarningLenientJson => '標準外の JSON を受け入れました';

  @override
  String get transformsWarningDoubleEncoded => 'JSON が二重にエンコードされていました';

  @override
  String get transformsWarningEscapes => '不明なエスケープシーケンスはそのまま残しました';

  @override
  String get transformsWarningLocalZone => 'ローカルのタイムゾーンとみなしました';

  @override
  String get transformsWarningNoMatches => '一致なし';

  @override
  String get transformsWarningGeneric => '結果を確認してください';

  @override
  String get transformsRestoreTitle => '貼り付け後にクリップボードを復元';

  @override
  String get transformsRestoreDescription => '貼り付け後に以前のクリップボードに戻します。';

  @override
  String get transformsDefaultTitle => '貼り付け時の既定の変換';

  @override
  String get transformsDefaultDescription => 'Quick Paste から貼り付けるテキストに適用されます。';

  @override
  String get transformsNoDefault => 'なし';

  @override
  String get transformsAppDefaultsTitle => 'アプリごとの既定';

  @override
  String get transformsAppDefaultsDescription => '特定のアプリで別の既定を使います。';

  @override
  String transformsOtherPlatform(String platform) {
    return '$platform のみ';
  }

  @override
  String get transformsAddApp => 'アプリを追加';

  @override
  String get transformsRemove => '削除';

  @override
  String get transformsFavoritesTitle => 'お気に入り';

  @override
  String get transformsFavoritesDescription => 'テキストの変換時に上のほうに表示されます。';

  @override
  String transformsFavoriteShortcut(String shortcut) {
    return '「テキストを変換」で $shortcut';
  }

  @override
  String get transformsAddFavorite => 'お気に入りを追加';

  @override
  String get transformsPipelinesTitle => 'パイプライン';

  @override
  String get transformsPipelinesDescription => '保存した変換の組み合わせです。';

  @override
  String get transformsNewPipeline => '新しいパイプライン';

  @override
  String get transformsEditPipeline => 'パイプラインを編集';

  @override
  String get transformsDuplicatePipeline => '複製';

  @override
  String get transformsDeletePipeline => '削除';

  @override
  String transformsDeletePipelineTitle(String name) {
    return '$name を削除しますか？';
  }

  @override
  String get transformsDeletePipelineMessage => 'これを使うお気に入りと貼り付けの既定は解除されます。';

  @override
  String get transformsDeletePipelineFailed => 'パイプラインを削除できませんでした。';

  @override
  String get transformsAddStep => 'ステップを追加';

  @override
  String get transformsHiddenTitle => '非表示の変換';

  @override
  String get transformsHiddenDescription => '一覧にもおすすめにも表示されません。';

  @override
  String get transformsHideTransform => '変換を非表示にする';

  @override
  String get transformsShow => '表示';

  @override
  String get transformsSuggestionsTitle => 'おすすめ';

  @override
  String get transformsSuggestionsDescription => 'テキストに合う変換をおすすめします。';

  @override
  String get transformsDetectorJson => 'JSON';

  @override
  String get transformsDetectorJwt => 'JSON Web トークン';

  @override
  String get transformsDetectorBase64 => 'Base64';

  @override
  String get transformsDetectorTrackingUrl => 'トラッキングパラメーター付きリンク';

  @override
  String get transformsDetectorTimestamp => 'タイムスタンプ';

  @override
  String get transformsDetectorHtml => 'HTML';

  @override
  String get transformsDetectorMarkdown => 'Markdown';

  @override
  String get transformsTrackingTitle => 'トラッキングパラメーター';

  @override
  String get transformsTrackingDescription => '追加で削除する、または常に残すリンクのパラメーターです。';

  @override
  String get transformsTrackingRemoveLabel => '追加で削除';

  @override
  String get transformsTrackingAllowLabel => '常に保持';

  @override
  String get transformsTrackingPlaceholder =>
      'name または name@domain を入力して Enter';

  @override
  String get quickAccessUnavailableTitle => 'クイックアクセスの状態を取得できません';

  @override
  String get quickAccessActionFailedTitle => '操作を完了できませんでした';

  @override
  String get quickAccessActionFailedMessage =>
      'Android が要求した画面を開けなかったか、変更を保存できませんでした。もう一度お試しください。';

  @override
  String get quickAccessKeyboardTitle => 'クリップキーボード';

  @override
  String get quickAccessKeyboardDescription =>
      'キーボード設定で「CopyPaste クリップ」をオンにします。';

  @override
  String get quickAccessKeyboardOn => 'オン';

  @override
  String get quickAccessKeyboardOff => 'オフ';

  @override
  String get quickAccessOpenKeyboardSettings => 'キーボード設定を開く';

  @override
  String get quickAccessKeyboardSearchDescription =>
      '「CopyPaste クリップ」キーボードをオンにします。';

  @override
  String get quickAccessKeyboardKeywords => 'キーボード 入力方法 ime パネル 有効';

  @override
  String get quickAccessSwitchKeyboardTitle => 'クリップキーボードに切り替え';

  @override
  String get quickAccessSwitchKeyboardAction => 'キーボードを選択';

  @override
  String get quickAccessKeyboardCurrent => '現在のキーボード';

  @override
  String get quickAccessCaptureTierTitle => '記録モード';

  @override
  String get quickAccessCaptureTierSearchDescription =>
      '他のアプリのクリップがどのように保存されるかを確認します。';

  @override
  String get quickAccessCaptureTierKeywords => '記録 段階 フル パネル 手動 shizuku 収集';

  @override
  String get quickAccessTierFull => 'フル: すべてのクリップをバックグラウンドで保存';

  @override
  String get quickAccessTierAccessibility => 'ユーザー補助: 検知したコピーをアプリと一緒に保存';

  @override
  String get quickAccessTierPanelCollecting => 'クリップキーボード: 選択中はすべてのクリップを保存';

  @override
  String get quickAccessTierPanelCatchUp => 'クリップキーボード: 開いたときにクリップボードを保存';

  @override
  String get quickAccessTierManual => '手動: アプリ、タイル、ウィジェット、共有から保存';

  @override
  String get quickAccessTierPaused => '記録を一時停止中';

  @override
  String get quickAccessAutoReturnTitle => '挿入後に前のキーボードに戻る';

  @override
  String get quickAccessAutoReturnDescription => 'クリップを 1 つ挿入したら元に戻ります。';

  @override
  String get quickAccessAutoReturnKeywords => '戻る 前のキーボード 自動 挿入';

  @override
  String get quickAccessFocusSearchTitle => 'クリップキーボードを開いたときに検索にフォーカス';

  @override
  String get quickAccessTilesTitle => 'クイック設定タイル';

  @override
  String get quickAccessTilesSearchDescription =>
      '「クリップボードを保存」と「クリップボードの記録」タイルを追加します。';

  @override
  String get quickAccessTilesKeywords => 'クイック設定 タイル 通知パネル 保存 一時停止';

  @override
  String get quickAccessTileInstructions =>
      '2 回下にスワイプし、[編集] をタップして CopyPaste のタイルを追加します。';

  @override
  String get quickAccessSaveTileTitle => '「クリップボードを保存」タイル';

  @override
  String get quickAccessSaveTileDescription => 'クイック設定からクリップボードの内容を保存します。';

  @override
  String get quickAccessCaptureTileTitle => '「クリップボードの記録」タイル';

  @override
  String get quickAccessCaptureTileDescription => 'クイック設定から記録を一時停止・再開します。';

  @override
  String get quickAccessAddTile => 'タイルを追加';

  @override
  String get quickAccessTileAdded => 'クイック設定に追加済み';

  @override
  String get quickAccessWidgetTitle => '「最近のクリップ」ウィジェット';

  @override
  String get quickAccessWidgetDescription => 'ホーム画面の最近のクリップ。タップでコピーします。';

  @override
  String get quickAccessWidgetInstructions =>
      'ホーム画面を長押しし、[ウィジェット] から「最近のクリップ」を追加します。';

  @override
  String quickAccessWidgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のウィジェットを追加済み',
      zero: '未追加',
    );
    return '$_temp0';
  }

  @override
  String get quickAccessAddWidget => 'ウィジェットを追加';

  @override
  String get quickAccessWidgetKeywords => 'ホーム画面 ウィジェット ランチャー 最近';

  @override
  String get quickAccessShareTargetTitle => '共有メニューの Paste Queue';

  @override
  String get quickAccessShareTargetDescription =>
      'テキストや画像を共有するときに「貼り付けキューに追加」を表示します。';

  @override
  String get quickAccessShareTargetKeywords =>
      '共有 メニュー 送信 キュー 貼り付け paste queue 追加';

  @override
  String get snippetsClipTooLarge => '256 KB を超えるため、このクリップは読み取り専用で開きます。';

  @override
  String get snippetsConcealedConfirmAction => '続ける';

  @override
  String get snippetsConcealedConfirmMessage =>
      'このデバイスでは本人確認できません。自分のデバイスの場合のみ続行してください。';

  @override
  String get snippetsConcealedConfirmTitle => '本人確認';

  @override
  String get snippetsDiscard => '破棄';

  @override
  String get snippetsEditClip => 'クリップを編集';

  @override
  String get snippetsFormattingNotice => '保存すると書式は削除されます。';

  @override
  String get snippetsNewText => '新規テキスト';

  @override
  String get snippetsReplaceOriginal => '元のクリップを置き換える';

  @override
  String get snippetsReplaceOriginalHint => '保存後に元のクリップを削除します。';

  @override
  String get snippetsSaveFailed => '保存できませんでした';

  @override
  String get snippetsUnsavedMessage => '閉じる前に変更を保存しますか?';

  @override
  String get snippetsUnsavedTitle => '未保存の変更';

  @override
  String get quickPasteTabQueue => 'キュー';

  @override
  String get quickPasteMaskedMode => 'パスワード欄: プレビューは非表示です';

  @override
  String quickPasteMaskedItem(String kind) {
    return '非表示: $kind';
  }

  @override
  String get quickPasteUnlockSecrets => 'シークレットクリップのロックを解除';

  @override
  String quickPasteSelectedClip(
    int position,
    int count,
    String kind,
    String preview,
  ) {
    return '$count 件中 $position 件目、$kind、$preview';
  }

  @override
  String quickPasteSelectedClipFromApp(
    int position,
    int count,
    String kind,
    String app,
    String preview,
  ) {
    return '$count 件中 $position 件目、$app の$kind、$preview';
  }

  @override
  String quickPasteResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の結果',
      zero: '結果はありません',
    );
    return '$_temp0';
  }

  @override
  String quickPasteResultCountMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件以上の結果',
    );
    return '$_temp0';
  }

  @override
  String get quickPasteAutoPasteNeedsAccessibility =>
      'アクセシビリティがオフのため、Enter はコピーのみ';

  @override
  String get quickPasteAutoPasteNeedsKeyboard => 'キーボード操作がオフのため、Enter はコピーのみ';

  @override
  String get quickPasteEnableAutoPaste => '自動ペーストを有効にする';

  @override
  String quickPastePastingWith(String name) {
    return '貼り付けに使用: $name';
  }

  @override
  String quickPastePasteOriginalHint(String shortcut) {
    return '$shortcut で元のまま貼り付け';
  }

  @override
  String get quickPasteDefaultSkipped => '既定の変換をスキップしました';

  @override
  String get quickPasteDefaultSkippedMessage => '代わりに元の内容を使用しました。';

  @override
  String get rulesLoadFailed => 'コンテンツルールを読み込めませんでした。';

  @override
  String get rulesNewRule => '新しいルール';

  @override
  String get rulesEditRule => 'ルールを編集';

  @override
  String get rulesUntitled => '名前のないルール';

  @override
  String get rulesBuiltinCredentials => '検出された認証情報';

  @override
  String get rulesBuiltinPaymentCards => 'カード番号';

  @override
  String get rulesBuiltinCredentialsExpiry => '検出された認証情報を削除';

  @override
  String get rulesPrivacyDefaultsTitle => 'プライバシーの既定値';

  @override
  String get rulesPrivacyDefaultsDescription => 'プライバシー設定はどのルールよりも先に適用されます。';

  @override
  String get rulesPrivacyDefaultsKeywords =>
      'プライバシー 非表示 一時 除外アプリ 組み込み 認証情報 パスワード カード';

  @override
  String get rulesOpenPrivacy => 'プライバシーを開く';

  @override
  String get rulesMyRulesTitle => 'マイルール';

  @override
  String get rulesMyRulesDescription => '新しいクリップに対して順に実行されます。';

  @override
  String get rulesMyRulesKeywords => 'ルール 自動化 タグ スキップ シークレット 期限 削除 パターン 正規表現';

  @override
  String get rulesEmptyTitle => 'ルールはまだありません';

  @override
  String get rulesDeletedTitle => '最近削除したルール';

  @override
  String get rulesDeletedDescription => '30 日以内なら復元できます。';

  @override
  String rulesDeletedAt(String time) {
    return '削除日時: $time';
  }

  @override
  String get rulesRestore => '復元';

  @override
  String get rulesDeletedToast => 'ルールを削除しました';

  @override
  String get rulesDeletedToastMessage => '30 日間復元できます。';

  @override
  String get rulesUndo => '元に戻す';

  @override
  String rulesConflictMessage(String rule, String device) {
    return '$device で同時に行われた「$rule」の編集は、新しい編集に置き換えられました。';
  }

  @override
  String get rulesAnotherDevice => '別のデバイス';

  @override
  String get rulesRestoreConflict => 'その版を使用';

  @override
  String get rulesSkipLogTitle => '最近スキップ';

  @override
  String get rulesSkipLogDescription => 'このデバイスでルールにより保存されなかったクリップです。';

  @override
  String get rulesSkipLogKeywords => 'スキップ 無視 保存されない ログ';

  @override
  String get rulesSkipLogShow => '表示';

  @override
  String get rulesSkipLogEmpty => 'スキップされたクリップはありません。';

  @override
  String get rulesUnknownApp => '不明なアプリ';

  @override
  String get rulesMatchesEverything => '任意のクリップ';

  @override
  String rulesSummary(String conditions, String actions) {
    return '$conditions → $actions';
  }

  @override
  String rulesSummaryStop(String summary) {
    return '$summary、その後停止';
  }

  @override
  String rulesConditionJoin(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': ' または ',
      'other': ' かつ ',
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
    return '実行先: $devices';
  }

  @override
  String rulesNewFromDevice(String device) {
    return '$device から新規';
  }

  @override
  String get rulesNeedsUpdateBadge => '要アップデート';

  @override
  String get rulesUpdateRequired => 'このルールを実行するには CopyPaste をアップデートしてください。';

  @override
  String get rulesErrorBadge => 'エラー';

  @override
  String rulesErrorHint(String problem) {
    return '$problem 修正されるまで、一致したコピーはシークレットとして保存されます。';
  }

  @override
  String get rulesReorder => 'ドラッグして並べ替え';

  @override
  String get rulesMoreActions => 'その他の操作';

  @override
  String get rulesEdit => '編集';

  @override
  String rulesMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '上へ移動',
      'down': '下へ移動',
      'top': '先頭へ移動',
      'other': '末尾へ移動',
    });
    return '$_temp0';
  }

  @override
  String get rulesApplyToItems => '既存のクリップに適用…';

  @override
  String get rulesResetBuiltin => 'デフォルトに戻す';

  @override
  String get rulesNameLabel => '名前';

  @override
  String get rulesNamePlaceholder => '例: 仕事用リンク';

  @override
  String get rulesWhenTitle => '条件';

  @override
  String rulesMatchMode(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': 'いずれかの条件に一致',
      'other': 'すべての条件に一致',
    });
    return '$_temp0';
  }

  @override
  String get rulesNoConditions => '条件なし: このルールはすべてのクリップに適用されます。';

  @override
  String get rulesAddCondition => '条件を追加';

  @override
  String get rulesRemoveCondition => '条件を削除';

  @override
  String rulesConditionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'content_text': 'テキスト',
      'content_type': 'コンテンツの種類',
      'detected_kind': '検出された種類',
      'source_app': 'コピー元アプリ',
      'size': 'サイズ',
      'privacy_marker': 'プライバシーマーカー',
      'capture_origin': '取得元',
      'other': '不明な条件',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'を含む',
      'equals': 'と等しい',
      'starts_with': 'で始まる',
      'ends_with': 'で終わる',
      'matches_regex': 'がパターンに一致',
      'other': 'に一致',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'を含まない',
      'equals': 'と等しくない',
      'starts_with': 'で始まらない',
      'ends_with': 'で終わらない',
      'matches_regex': 'がパターンに一致しない',
      'other': 'に一致しない',
    });
    return '$_temp0';
  }

  @override
  String rulesListOperator(String negate) {
    String _temp0 = intl.Intl.selectLogic(negate, {
      'true': 'が次以外',
      'other': 'が次のいずれか',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'が次より小さい',
      'other': 'が次より大きい',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'が次以上',
      'other': 'が次以下',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'lines': '行',
      'bytes': 'バイト',
      'other': '文字',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeValue(int count, String unit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count バイト',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 文字',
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
      'plain_text': 'プレーンテキスト',
      'rich_text': 'リッチテキスト',
      'image': '画像',
      'files': 'ファイル',
      'color': 'カラー',
      'link': 'リンク',
      'other': 'その他',
    });
    return '$_temp0';
  }

  @override
  String rulesDetectedKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'credential': 'パスワードまたはシークレット',
      'url': 'Web アドレス',
      'email': 'メールアドレス',
      'phone': '電話番号',
      'code': 'コード',
      'color': 'カラー値',
      'json': 'JSON',
      'file_path': 'ファイルパス',
      'number': '数値',
      'one_time_code': 'ワンタイムコード',
      'payment_card': 'カード番号',
      'other': 'その他',
    });
    return '$_temp0';
  }

  @override
  String rulesPrivacyMarker(String marker) {
    String _temp0 = intl.Intl.selectLogic(marker, {
      'concealed': '非表示',
      'transient': '一時的',
      'auto_generated': '自動生成',
      'excluded_from_history': '履歴から除外',
      'other': 'その他',
    });
    return '$_temp0';
  }

  @override
  String rulesCaptureOrigin(String origin) {
    String _temp0 = intl.Intl.selectLogic(origin, {
      'local_copy': 'このデバイスでコピー',
      'received': '別のデバイスから受信',
      'created_in_app': 'CopyPaste で作成',
      'other': 'その他',
    });
    return '$_temp0';
  }

  @override
  String get rulesValuePlaceholder => '検索するテキスト';

  @override
  String get rulesPatternPlaceholder => 'パターン (例: ^ticket-[0-9]+)';

  @override
  String get rulesPatternHint => '先読み・後読みと後方参照には対応していません。';

  @override
  String get rulesCaseSensitive => '大文字と小文字を区別';

  @override
  String get rulesUnknownConditionNotice =>
      'この条件は新しいバージョンの CopyPaste で作成されました。';

  @override
  String get rulesSourceAppNotice =>
      'Android では、キーボードまたはユーザー補助で記録したクリップのみ一致します。';

  @override
  String get rulesPrivacyMarkerNotice => 'すべてのシステムがすべてのマーカーを報告するわけではありません。';

  @override
  String get rulesThenTitle => 'アクション';

  @override
  String get rulesNoActions => 'アクションを 1 つ以上追加してください。';

  @override
  String get rulesAddAction => 'アクションを追加';

  @override
  String get rulesRemoveAction => 'アクションを削除';

  @override
  String rulesActionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'dont_save': '保存しない',
      'mark_secret': 'シークレットにする',
      'hide_from_integrations': '連携から隠す',
      'delete_after': '次の時間後に削除',
      'add_tags': 'タグを追加',
      'transform': '変換',
      'other': '不明なアクション',
    });
    return '$_temp0';
  }

  @override
  String rulesActionBlock(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'dont_save_alone': '「保存しない」は他のアクションと組み合わせられません。',
      'present': 'このルールにはすでにこのアクションがあります。',
      'other': '1 つのルールに設定できるアクションは 8 個までです。',
    });
    return '$_temp0';
  }

  @override
  String get rulesUnknownActionNotice =>
      'このアクションは新しいバージョンの CopyPaste で作成されました。';

  @override
  String get rulesDontSaveWarning => '一致したクリップは保存、インデックス作成、同期されません。';

  @override
  String rulesMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分',
    );
    return '$_temp0';
  }

  @override
  String rulesHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 時間',
    );
    return '$_temp0';
  }

  @override
  String rulesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 日',
    );
    return '$_temp0';
  }

  @override
  String get rulesClearClipboardAtExpiry => 'クリップボードにこのクリップが残っていれば、それも消去します。';

  @override
  String get rulesNoTags => '履歴でタグを作成すると、ここで使用できます。';

  @override
  String get rulesNoTransforms => '利用できる変換はありません。';

  @override
  String get rulesReplaceClipboard => 'クリップボードも結果に置き換える';

  @override
  String get rulesOptionsTitle => 'オプション';

  @override
  String get rulesEnabledSwitch => '有効';

  @override
  String get rulesStopProcessing => 'このルールが一致したら以降のルールを処理しない';

  @override
  String get rulesRunsOnLabel => '実行するデバイス';

  @override
  String get rulesAllDevices => 'すべてのデバイス';

  @override
  String get rulesChosenDevices => '選択したデバイス';

  @override
  String get rulesTestTitle => 'テスト';

  @override
  String get rulesSamplePlaceholder => 'サンプルテキストを貼り付けるか入力';

  @override
  String get rulesTestFullSet => 'すべてのルールと一緒にテスト';

  @override
  String get rulesRunTest => 'テストを実行';

  @override
  String get rulesTestFailed => 'テストを実行できませんでした。';

  @override
  String get rulesPreviewHistory => '履歴でプレビュー';

  @override
  String get rulesSaveFailed => 'ルールを保存できませんでした。';

  @override
  String get rulesReadOnlyNotice =>
      '新しいバージョンの CopyPaste で作成されました。編集・実行するにはアップデートしてください。';

  @override
  String rulesProblem(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'invalid_definition': 'ルールを読み取れませんでした。',
      'unsupported_schema': 'このルールには新しいバージョンの CopyPaste が必要です。',
      'unknown_condition_type': 'この条件には新しいバージョンの CopyPaste が必要です。',
      'unknown_action_type': 'このアクションには新しいバージョンの CopyPaste が必要です。',
      'too_many_conditions': '1 つのルールに設定できる条件は 20 個までです。',
      'too_many_actions': '1 つのルールに設定できるアクションは 8 個までです。',
      'too_many_rules': '実行されるのは最初の 200 個のルールだけです。',
      'no_actions': 'アクションを 1 つ以上追加してください。',
      'conflicting_actions': '「保存しない」は他のアクションと組み合わせられません。',
      'duplicate_action': '各アクションは 1 回だけ使用できます。',
      'empty_value': '値を入力してください。',
      'empty_list': '値を 1 つ以上選択してください。',
      'too_many_values': '選択できる値は 64 個までです。',
      'invalid_value': 'この値は無効です。',
      'pattern_too_long': 'パターンは 2,000 文字以内にしてください。',
      'unsupported_look_around':
          '先読みと後読みには対応していません。代わりに「すべての条件に一致」で 2 つの条件を使用してください。',
      'unsupported_backreference': '後方参照には対応していません。',
      'pattern_too_large': 'このパターンは複雑すぎます。繰り返しを簡単にしてください。',
      'invalid_pattern': 'このパターンは無効です。',
      'invalid_duration': '1 分から 90 日の期間を選択してください。',
      'invalid_tags': 'タグを 1 つ以上選択してください。',
      'invalid_transform': '変換を選択してください。',
      'other': 'このルールには問題があります。',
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
      'matched': '一致',
      'not_matched': '不一致',
      'unknown': '不明',
      'skipped': '未実行',
      'other': 'エラー',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceCondition(int number) {
    return '条件 $number';
  }

  @override
  String get rulesTraceNoRules => '評価されたルールはありません。';

  @override
  String get rulesTraceStopped => '以降のルールは実行されませんでした。';

  @override
  String get rulesTraceUnknownReason => 'このクリップでは不明なため、一致しません。';

  @override
  String get rulesTraceRuleError => 'このルールを実行できなかったため、一致したコピーはシークレットとして保存されます。';

  @override
  String get rulesTraceOutcomeTitle => '結果';

  @override
  String get rulesTraceNoEffect => 'このクリップを変更するルールはありません。';

  @override
  String get rulesTraceSkipped => '保存されない';

  @override
  String get rulesTraceSecret => 'シークレットとして保存';

  @override
  String get rulesTraceHidden => '連携から非表示';

  @override
  String rulesTraceExpires(String duration) {
    return '$duration後に削除';
  }

  @override
  String rulesTraceTags(String tags) {
    return 'タグ: $tags';
  }

  @override
  String rulesTraceTransforms(String names) {
    return '変換: $names';
  }

  @override
  String get rulesTraceOutput => '変換後のテキスト';

  @override
  String get rulesTraceMatches => '一致したテキスト';

  @override
  String get rulesPreviewTitle => '既存のクリップに適用';

  @override
  String rulesPreviewRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '最新の $count 件のクリップを確認しています…',
    );
    return '$_temp0';
  }

  @override
  String get rulesPreviewNone => 'このルールに一致する最近のクリップはありません。';

  @override
  String rulesPreviewMatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップが一致',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件が削除されます',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewSecret(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件がシークレットになります',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件が連携から非表示になります',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件に削除時刻が設定されます',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件にタグが付きます',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTruncated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '確認したのは最新の $count 件のクリップだけです。',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewMore(int count) {
    return 'ほか $count 件';
  }

  @override
  String get rulesPreviewNote => '適用するまで何も変わりません。';

  @override
  String get rulesSecretItem => 'シークレットクリップ';

  @override
  String get rulesPreviewCancelled => 'プレビューを停止しました。何も変更されていません。';

  @override
  String get rulesPreviewFailed => 'プレビューを実行できませんでした。';

  @override
  String rulesApplyDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップを削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyDeleteMessage => '一致するクリップがすべてのデバイスから削除されます。元に戻せません。';

  @override
  String get rulesApplyDeleteConfirm => '削除して適用';

  @override
  String rulesApplyProgress(int done, int total) {
    return '適用中: $done / $total';
  }

  @override
  String rulesApplyChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップを変更しました',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップを削除しました',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップを変更できませんでした',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyCancelled => '停止しました。ここまでの変更は保持されます。';

  @override
  String get historyActionEdit => '編集';

  @override
  String get historyActionAddToQueue => 'Paste Queue に追加';

  @override
  String get historyActionSendTo => '送信先…';

  @override
  String get historySendDialogTitle => 'デバイスに送信';

  @override
  String get historySendDescription => '自動同期が一時停止中でも、すぐに送信します。';

  @override
  String get historySendNoDevices => 'まだ同期したペアリング済みデバイスがありません。';

  @override
  String get historySendAction => '送信';

  @override
  String get historySentTitle => '送信しました';

  @override
  String get historySendFailedTitle => '送信できませんでした';

  @override
  String historySendBlocked(String device) {
    return '$device の同期設定ではこのクリップは許可されていません。';
  }

  @override
  String historySendFailed(String device) {
    return '$device がクリップを受け取れませんでした。オンラインであることを確認して、もう一度お試しください。';
  }

  @override
  String get historySendUnavailable => '現在、送信は利用できません。';

  @override
  String get historyActionTransform => '変換…';

  @override
  String get historyActionExplain => 'これがここにある理由';

  @override
  String get historyActionKeep => '保持';

  @override
  String get historyActionHideFromIntegrations => '連携から隠す';

  @override
  String get historyActionShowToIntegrations => '連携に表示';

  @override
  String get historyNewClip => '新規クリップ';

  @override
  String get historySavedTitle => '保存しました';

  @override
  String get historyEditSaved => '編集したテキストは履歴の先頭に新しいクリップとして追加されました。';

  @override
  String historyQueueAddedInOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップをキューに追加しました。',
    );
    return '$_temp0';
  }

  @override
  String get historyQueueAddFailed =>
      'Paste Queue に追加できませんでした。オンになっているか確認してください。';

  @override
  String get historyKeepFailed => 'このクリップを保持できませんでした。';

  @override
  String get historyIntegrationsFailed => '連携から見える内容を変更できませんでした。';

  @override
  String get historyExplainFailed => '説明を読み込めませんでした。';

  @override
  String get historyDeletesSoon => '1 分以内に削除';

  @override
  String historyDeletesInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分後に削除',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 時間後に削除',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 日後に削除',
    );
    return '$_temp0';
  }

  @override
  String get historyProvenanceManual => '手動';

  @override
  String get historyProvenanceEdited => '編集済み';

  @override
  String get historyProvenanceTransformed => '変換済み';

  @override
  String get historyProvenanceModule => 'モジュール';

  @override
  String historyRuleTag(String name) {
    return '$name（自動）';
  }

  @override
  String get historyMetadataExpiry => '削除';

  @override
  String get historyMetadataRuleTags => '自動タグ';

  @override
  String modulesEnableTitle(String module) {
    return '$module を有効にしますか？';
  }

  @override
  String get modulesEnableAccess => 'このモジュールでできること:';

  @override
  String modulesCapability(String capability) {
    String _temp0 = intl.Intl.selectLogic(capability, {
      'history_read': 'クリップボード履歴を読む',
      'clipboard_write': 'クリップボードにコピーする',
      'library_write': 'スニペットを保存しクリップをピン留めする',
      'snippets': 'スニペットを読む',
      'synced_records': 'デバイス間でデータを同期する',
      'local_state': 'このデバイスにデータを保存する',
      'prompts': '操作の確認を求める',
      'endpoints': 'ローカルアプリからの接続を受け付ける',
      'clipboard_read': 'クリップボードのテキストを読む',
      'other': 'CopyPaste のサービスを使う',
    });
    return '$_temp0';
  }

  @override
  String modulesPromptFrom(String module) {
    return '$module から';
  }

  @override
  String get modulesUnknownModule => '不明なモジュール';

  @override
  String get modulesPromptAnswerFailed => '回答を送信できませんでした。';

  @override
  String get modulesPromptNotificationBody => 'CopyPaste を開いて回答してください。';

  @override
  String get clientApprovalTitle => '別のアプリからのこの要求を許可しますか？';

  @override
  String clientApprovalImportFile(String file) {
    return '$file を履歴に読み込みます。';
  }

  @override
  String get clientApprovalDeleteAll => 'ピン留めされていないクリップをすべて削除します。';

  @override
  String clientApprovalBackup(String file) {
    return '履歴のバックアップを $file として保存します。';
  }

  @override
  String clientApprovalRestore(String file) {
    return '履歴をバックアップ $file で置き換えます。';
  }

  @override
  String clientApprovalSendClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件のクリップをペアリングしたデバイスに送信します。',
    );
    return '$_temp0';
  }

  @override
  String clientApprovalRestoreAdd(String file) {
    return 'バックアップ $file の項目を履歴に追加します。';
  }

  @override
  String clientApprovalImportHistory(String app) {
    return '$app のクリップボード履歴を読み込みます。';
  }

  @override
  String get clientApprovalHint => 'ターミナルなどで自分で開始した場合のみ許可してください。';

  @override
  String get clientApprovalAllow => '許可';

  @override
  String get clientApprovalDeny => '許可しない';

  @override
  String get modulesUnknownDevice => '不明なデバイス';

  @override
  String get modulesChooseDevices => 'デバイスを選択';

  @override
  String get modulesAddApp => 'アプリを追加';

  @override
  String modulesRemoveApp(String app) {
    return '$app を削除';
  }

  @override
  String get modulesNoApps => 'アプリが選択されていません';

  @override
  String get settingsSectionDiagnostics => '診断';

  @override
  String get settingsSectionDiagnosticsSummary =>
      'トラブルシューティング用のログ。クリップボードの内容は記録されません。';

  @override
  String get diagnosticsSearchPlaceholder => 'ログを検索';

  @override
  String get diagnosticsAllLevels => 'すべてのレベル';

  @override
  String get diagnosticsAllProcesses => 'すべてのプロセス';

  @override
  String get diagnosticsLevelError => 'エラー';

  @override
  String get diagnosticsLevelWarning => '警告';

  @override
  String get diagnosticsLevelInfo => '情報';

  @override
  String get diagnosticsLevelDebug => 'デバッグ';

  @override
  String get diagnosticsLevelTrace => 'トレース';

  @override
  String get diagnosticsProcessApp => 'アプリ';

  @override
  String get diagnosticsProcessDaemon => 'バックグラウンドサービス';

  @override
  String get diagnosticsRefresh => '更新';

  @override
  String get diagnosticsExport => 'エクスポート';

  @override
  String get diagnosticsExportFileType => 'テキストファイル';

  @override
  String get diagnosticsExported => '診断をエクスポートしました';

  @override
  String get diagnosticsExportFailed => 'エクスポートに失敗しました';

  @override
  String get diagnosticsExportFailedMessage => 'ログファイルを保存できませんでした。';

  @override
  String get diagnosticsLoadFailed => 'ログを読み込めませんでした';

  @override
  String get diagnosticsEmpty => 'ログエントリがありません';

  @override
  String get diagnosticsLogLevelTitle => 'ログレベル';

  @override
  String get diagnosticsLogLevelDescription => 'このデバイスで記録する詳細の量。';

  @override
  String get diagnosticsRecentProblemsTitle => '最近の問題';

  @override
  String get diagnosticsRecentProblemsDescription => 'CopyPaste 起動後のエラー（新しい順）。';

  @override
  String get diagnosticsRecentProblemsEmpty => 'CopyPaste 起動後の問題はありません';

  @override
  String get diagnosticsTooLargeTitle => '大きすぎて保存されなかったコピー';

  @override
  String get diagnosticsTooLargeDescription => '前回の起動以降、サイズ上限で拒否された数です。';

  @override
  String get onboardingAndroidCaptureMethod => '検出方法';

  @override
  String get onboardingAndroidLogTrigger => 'システムログ（推奨）';

  @override
  String get onboardingAndroidLogTriggerDescription =>
      '即時で、追加のバッテリー消費はありません。Shizuku または ADB での初回アクセスが必要です。';

  @override
  String get onboardingAndroidPolling => 'ポーリング';

  @override
  String get onboardingAndroidPollingDescription =>
      '画面がオンの間、毎秒確認します。オーバーレイ権限のみ必要ですが、バッテリー消費が増えます。';

  @override
  String get onboardingAndroidOverlay => '他のアプリの上に表示';

  @override
  String get onboardingAndroidOverlayDescription =>
      '見えない 1 ピクセルのウィンドウでクリップボードを読み取ります。';

  @override
  String get onboardingAndroidLogAccess => 'ログへのアクセス';

  @override
  String get onboardingAndroidLogAccessAsking =>
      'Android に確認されたら、1 回限りのアクセスを許可';

  @override
  String get onboardingAndroidLogAccessDenied => '拒否されました。代わりにオーバーレイ確認で取得します。';

  @override
  String get onboardingAndroidRestrictedSettings => 'スイッチがグレー表示？';

  @override
  String get onboardingAndroidRestrictedSettingsDescription =>
      'アプリ情報 → ⋮ → 制限付き設定を許可';

  @override
  String get onboardingAndroidAppInfo => 'アプリ情報';

  @override
  String get onboardingAndroidAppInfoFailed => 'アプリ情報を開けませんでした。';

  @override
  String get onboardingAndroidScreenshotAccessFailed =>
      '写真へのアクセスをリクエストできませんでした。';

  @override
  String get onboardingAndroidOverlaySettingsFailed => 'オーバーレイ設定を開けませんでした。';

  @override
  String get onboardingAndroidAccessibility => 'ユーザー補助（CopyPaste Access）';

  @override
  String get onboardingAndroidAccessibilityDescription =>
      'ADB もポーリングも不要。検知したコピーをアプリと一緒に保存します。';

  @override
  String get onboardingAndroidAccessApp => 'CopyPaste Access';

  @override
  String get onboardingAndroidAccessAppDescription => 'ユーザー補助を使う唯一の別アプリ';

  @override
  String get onboardingAndroidAccessRestricted => '制限付き設定を許可';

  @override
  String get onboardingAndroidAccessRestrictedDescription =>
      'ブロックされた場合: アプリ情報 → ⋮ → 制限付き設定を許可';

  @override
  String get onboardingAndroidAccessService => 'CopyPaste Access をオンにする';

  @override
  String get onboardingAndroidAccessServiceDescription => 'ユーザー補助の設定にあります。';

  @override
  String get onboardingAndroidAccessTurnOn => 'オンにする';

  @override
  String get onboardingAndroidAccessLimits =>
      '前面のアプリと「コピー」のタップを検知します。一部のコピーは見逃すことがあります。';

  @override
  String get onboardingAndroidAccessDisclosureTitle =>
      'CopyPaste Access が読み取る情報';

  @override
  String get onboardingAndroidAccessDisclosureApp => '前面にあるアプリ。';

  @override
  String get onboardingAndroidAccessDisclosureLabels =>
      '「コピー」を見分けるため、タップしたボタンのラベル。';

  @override
  String get onboardingAndroidAccessDisclosureNotices =>
      'Android やアプリからの「コピーしました」の通知。';

  @override
  String get onboardingAndroidAccessDisclosureNothingElse =>
      '画面上のそれ以外の内容は読まず、何も保存しません。';

  @override
  String get onboardingAndroidAccessDisclosureDevice =>
      'クリップはご自身の同期を除き、この端末に残ります。';

  @override
  String get onboardingAndroidAccessDownloadFailed =>
      'CopyPaste Access のダウンロードを開けませんでした。';

  @override
  String get onboardingAndroidAccessSettingsFailed => '設定を開けませんでした。';

  @override
  String get settingsBackgroundSyncTitle => 'バックグラウンド同期';

  @override
  String get settingsBackgroundSyncDescription => 'アプリを閉じても同期を続けます。通知が表示されます。';

  @override
  String get settingsBackgroundSyncKeywords =>
      'バックグラウンド 常駐 サービス 通知 バッテリー keep alive persistent service notification battery';

  @override
  String get settingsBackgroundSyncStoppedTitle => 'バックグラウンド同期が実行されていません';

  @override
  String get settingsBackgroundSyncStoppedMessage =>
      'Android が同期を続けられるよう通知を許可してください。';

  @override
  String get settingsBackgroundSyncResume => '同期を再開';

  @override
  String get quickAccessSendShortcutTitle => '「クリップボードを送信」ショートカット';

  @override
  String get quickAccessSendShortcutDescription =>
      '現在のクリップボードを保存して、デバイスに送信します。';

  @override
  String get quickAccessTransformShortcutTitle => '「クリップボードを変換」ショートカット';

  @override
  String get quickAccessTransformShortcutDescription => '現在のクリップボードの変換を開きます。';

  @override
  String get quickAccessAddToHomeScreen => 'ホーム画面に追加';

  @override
  String get quickAccessShortcutKeywords =>
      'ショートカット ホーム画面 ランチャー アイコン shortcut home screen launcher icon';

  @override
  String fileSetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のファイル',
    );
    return '$_temp0';
  }

  @override
  String get fileSetShowFolder => 'フォルダを表示';

  @override
  String get transfersResume => '再開';

  @override
  String get settingsStartInBackgroundTitle => 'バックグラウンドで起動';

  @override
  String get settingsStartInBackgroundDescription => 'ログイン時はウィンドウを開きません。';

  @override
  String get settingsWindowGlassTitle => 'ガラス効果';

  @override
  String get settingsWindowGlassDescription =>
      'システムが許可している場合、ウィンドウの背後のデスクトップをぼかします。';

  @override
  String get settingsRestoreClipboardTitle => '起動時にクリップボードを復元';

  @override
  String get settingsRestoreClipboardDescription =>
      '空のクリップボードに最新のクリップを戻します。シークレットの場合は戻しません。';

  @override
  String get settingsStorageUsageTitle => 'ストレージ使用量';

  @override
  String get settingsStorageUsageDescription =>
      'このデバイスで CopyPaste が使用している容量です。';

  @override
  String get settingsStorageUsageUnavailable => 'ストレージ使用量を読み取れませんでした。';

  @override
  String get settingsStorageHistory => '履歴';

  @override
  String get settingsStorageFiles => 'ファイル';

  @override
  String get settingsStorageCaches => 'キャッシュ';

  @override
  String get settingsStorageUpgradeBackups => 'アップグレード前のバックアップ';

  @override
  String get settingsStorageOther => 'ログ、モジュール、設定';

  @override
  String get settingsStorageTotal => '合計';

  @override
  String get settingsClearCacheTitle => 'キャッシュを消去';

  @override
  String get settingsClearCacheDescription => 'プレビューと一時ファイルを削除します。履歴は残ります。';

  @override
  String get settingsClearCacheAction => '消去';

  @override
  String get settingsClearCacheDoneTitle => 'キャッシュを消去しました';

  @override
  String get settingsClearCacheDoneMessage => 'プレビューは必要なときに再作成されます。';

  @override
  String get settingsClearCacheFailed => 'キャッシュを消去できませんでした。';

  @override
  String get settingsDataFolderTitle => 'データフォルダ';

  @override
  String get settingsDataFolderDescription => '履歴、バックアップ、モジュールの保存場所を表示します。';

  @override
  String get settingsLogsFolderTitle => 'ログフォルダ';

  @override
  String get settingsOpenFolderAction => '開く';

  @override
  String get settingsOpenFolderFailed => 'フォルダを開けませんでした。';

  @override
  String get settingsConfirmDeleteTitle => '削除前に確認';

  @override
  String get settingsConfirmDeleteDescription =>
      'クリップを 1 件削除する前に確認します。複数の削除は常に確認します。';

  @override
  String get settingsUpgradeBackupsTitle => 'アップグレード前のバックアップ';

  @override
  String get settingsUpgradeBackupsDescription =>
      'データのアップグレード前に作成される暗号化バックアップです。最新の 5 件を保持します。';

  @override
  String get settingsUpgradeBackupsEmpty => 'アップグレード前のバックアップはまだありません。';

  @override
  String settingsUpgradeBackupEntry(String date, String size) {
    return '$date · $size';
  }

  @override
  String get settingsUpgradeBackupRestoreAction => '復元';

  @override
  String get settingsUpgradeBackupRestoreTitle => 'このバックアップを復元しますか？';

  @override
  String settingsUpgradeBackupRestoreMessage(String date) {
    return '履歴は $date に作成されたコピーに置き換わります。それ以降に追加されたクリップは削除されます。';
  }

  @override
  String get settingsDownloadUpdatesTitle => 'アップデートをバックグラウンドでダウンロード';

  @override
  String get settingsDownloadUpdatesDescription =>
      'アップデートを事前にダウンロード・検証し、すぐにインストールできるようにします。';

  @override
  String get settingsWhatsNewTitle => '新機能';

  @override
  String get settingsWhatsNewDescription => 'このバージョンのリリースノート';

  @override
  String get settingsDocumentationTitle => 'ドキュメント';

  @override
  String get settingsDocumentationDescription => 'ガイドとよくある質問への回答';

  @override
  String get settingsReportProblemTitle => '問題を報告';

  @override
  String get settingsReportProblemDescription =>
      '入力済みの GitHub Issue を開きます。何を追加するかはあなたが選びます';

  @override
  String get settingsOpenPageAction => '開く';

  @override
  String get settingsReportProblemAction => '報告';

  @override
  String get settingsHelpKeywords =>
      'ヘルプ フィードバック バグ 変更履歴 help feedback bug issue changelog github';

  @override
  String get settingsPageOpenFailed => 'ブラウザーでページを開けませんでした。';

  @override
  String settingsUpdateDownloadedReady(String available) {
    return 'CopyPaste $available はダウンロード済みで、インストールできます。';
  }

  @override
  String get devicesSpaceTitle => 'スペース';

  @override
  String get devicesLocalNetworkTitle => '付近のデバイス';

  @override
  String get devicesLocalNetworkDescription => 'この Wi-Fi でのペア設定と同期に必要';

  @override
  String devicesSpaceSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のデバイス',
    );
    return '$_temp0';
  }

  @override
  String get devicesSpaceKeyPending => 'オフラインのデバイスはオンラインになると新しいキーを受け取ります。';

  @override
  String get devicesSpaceWaitingForKey => '新しいキーが必要';

  @override
  String get devicesNewBadge => '新規';

  @override
  String devicesAddedBy(String name) {
    return '$name が追加';
  }

  @override
  String get devicesJoinedWithAccount => 'クラウドアカウントから参加';

  @override
  String get devicesSpaceRemovedTitle => 'スペース未参加';

  @override
  String get devicesSpaceRemovedMessage =>
      'このデバイスは削除されたか、スペースから退出しました。履歴はこのデバイスに残ります。';

  @override
  String get devicesSpaceJoin => 'スペースに参加';

  @override
  String get devicesRemoveFromSpace => 'スペースから削除';

  @override
  String devicesRemoveDialogTitle(String device) {
    return '$device を削除しますか?';
  }

  @override
  String get devicesRemoveDialogMessage => 'すべてのデバイスから削除され、今後同期される内容は読めなくなります。';

  @override
  String get devicesRemoveKeepPrompt => 'これらのデバイスも削除されます。残すものを選んでください。';

  @override
  String get devicesRemoveNewPassphrase => '新しい同期パスフレーズ (例: ランダムな単語 4 つ)';

  @override
  String get devicesRemoveNewPassphraseHint => '削除したデバイスはパスフレーズとセッションを知っています。';

  @override
  String get devicesRemoveSignOutOthers => '他のデバイスをクラウドアカウントからサインアウト';

  @override
  String get devicesPassphraseTooShort => '12 文字以上にしてください。';

  @override
  String get devicesLeaveSpace => 'スペースから退出';

  @override
  String get devicesLeaveDialogTitle => 'このスペースから退出しますか?';

  @override
  String get devicesLeaveDialogMessage => '他のデバイスがこのデバイスを削除します。履歴はこのデバイスに残ります。';

  @override
  String get devicesLeave => '退出';

  @override
  String get onboardingSpaceTitle => 'デバイス';

  @override
  String get onboardingSpaceSubtitle => '自分のデバイス間でクリップボードを同期します。すべて暗号化されたままです。';

  @override
  String get onboardingDevicesFirstTitle => 'これが最初のデバイスです';

  @override
  String get onboardingDevicesFirstDescription =>
      'ほかのデバイスは後で「デバイス」からペアリングできます。';

  @override
  String get onboardingDevicesPairTitle => '別のデバイスとペアリング';

  @override
  String get onboardingDevicesPairDescription => 'そのデバイスには CopyPaste が入っています。';

  @override
  String get onboardingSpaceLater => '後で';

  @override
  String get onboardingBadgeSetup => 'セットアップ';

  @override
  String get onboardingBadgeDevices => 'デバイス';

  @override
  String get onboardingPairSkip => '後で';

  @override
  String get onboardingPairInterruptedTitle => 'ペアリングが完了しませんでした';

  @override
  String get onboardingPairInterruptedMessage =>
      'もう一度試すか、続行して後で「デバイス」からペアリングしてください。';

  @override
  String get settingsSectionShortcuts => 'ショートカット';

  @override
  String get settingsSectionShortcutsSummary =>
      'グローバルなキーボードショートカット。使わないものはオフにできます。';

  @override
  String get shortcutsTitle => 'キーボードショートカット';

  @override
  String get shortcutsSettingDescription => 'アプリのすべてのショートカットを一覧表示';

  @override
  String get shortcutsShowAction => '表示';

  @override
  String get shortcutsRefresh => '更新';

  @override
  String get shortcutsCloseOverlay => 'パネルまたはページを閉じる';

  @override
  String get shortcutsFullScreen => 'フルスクリーン';

  @override
  String get shortcutsCloseWindow => 'ウインドウを閉じる';

  @override
  String get shortcutsMoveSelection => '前または次のクリップ';

  @override
  String get shortcutsFirstLast => '最初または最後のクリップ';

  @override
  String get shortcutsPage => '前または次のページ';

  @override
  String get shortcutsSelectAll => 'すべて選択';

  @override
  String get shortcutsInvertPaste => '貼り付けの代わりにコピー（またはその逆）';

  @override
  String get shortcutsPickClip => 'クリップ 1〜9 を貼り付け';

  @override
  String get shortcutsNextTab => '次または前のタブ';

  @override
  String get settingsShortcutEnabledLabel => 'このショートカットをオフにする';

  @override
  String get settingsWelcomeTourTitle => 'ようこそツアー';

  @override
  String get settingsWelcomeTourDescription => '初回セットアップをもう一度行います。';

  @override
  String get settingsWelcomeTourAction => 'もう一度表示';

  @override
  String get modulesDetails => '詳細';

  @override
  String get modulesDetailsInstructions => '使い方';

  @override
  String get modulesDetailsFeatures => '追加される機能';

  @override
  String get modulesDetailsSearch => 'ローカルモデルで意味からクリップを探します。';

  @override
  String get modulesDetailsPermissions => '権限';

  @override
  String get modulesDetailsPermissionsPending =>
      'インストール後に表示されます。モジュールを有効にするときに確認します。';

  @override
  String get modulesDetailsNoPermissions => '権限は必要ありません。';

  @override
  String get modulesDetailsInformation => '情報';

  @override
  String get modulesDetailsVersion => 'バージョン';

  @override
  String get modulesDetailsSize => 'サイズ';

  @override
  String get modulesDetailsRequirements => '要件';

  @override
  String get modulesDetailsStatus => '状態';

  @override
  String get errorUnexpected => '問題が発生しました。もう一度お試しください。';

  @override
  String get errorRuntimeUnavailable =>
      'CopyPaste がバックグラウンドで実行されていません。アプリを再起動してください。';

  @override
  String get errorRuntimeStartFailed =>
      'CopyPaste のバックグラウンドサービスを開始できませんでした。アプリを再起動してください。';

  @override
  String get errorRuntimeStarting => 'CopyPaste は起動中です。しばらくしてからもう一度お試しください。';

  @override
  String get errorRuntimeTimeout => 'CopyPaste が時間内に応答しませんでした。もう一度お試しください。';

  @override
  String get errorRuntimeMismatch => 'CopyPaste が更新されました。完了するにはアプリを再起動してください。';

  @override
  String get errorPeerUnreachable => '相手のデバイスに接続できませんでした。オンラインか確認してください。';

  @override
  String get errorPeerVersion =>
      '相手のデバイスの CopyPaste は互換性のないバージョンです。両方のデバイスを更新してください。';

  @override
  String get errorRateLimited => '試行回数が多すぎます。しばらく待ってからもう一度お試しください。';

  @override
  String get errorPairingLimit => 'ペアリングできるデバイスは最大 16 台です。先に 1 台を削除してください。';

  @override
  String devicesSyncFailedWith(String devices) {
    return '$devices と同期できませんでした。';
  }

  @override
  String get transfersUnavailableTitle => '転送を読み込めませんでした';

  @override
  String get historyTagsLoadFailedTitle => 'タグを読み込めませんでした';

  @override
  String get settingsEraseAllDataTitle => 'すべてのデータを削除';

  @override
  String get settingsEraseAllDataDescription =>
      '履歴、設定、暗号化キーを削除してから CopyPaste を終了します。';

  @override
  String get settingsEraseAllDataAction => 'すべて削除';

  @override
  String get settingsEraseAllDataConfirmTitle => 'CopyPaste のすべてのデータを削除しますか？';

  @override
  String get settingsEraseAllDataConfirmMessage =>
      'このデバイスの履歴、ファイル、設定、暗号化キーが削除され、CopyPaste が終了します。ペアリング済みのデバイスとクラウドのコピーは残ります。この操作は元に戻せません。';

  @override
  String get settingsEraseAllDataFailed => 'CopyPaste の一部のデータを削除できませんでした。';
}
