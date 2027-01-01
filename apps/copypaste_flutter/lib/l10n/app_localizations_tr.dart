// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get commonCancel => 'Vazgeç';

  @override
  String get commonClose => 'Kapat';

  @override
  String get commonDone => 'Bitti';

  @override
  String get commonRetry => 'Tekrar dene';

  @override
  String get commonTryAgain => 'Tekrar dene';

  @override
  String get commonCopy => 'Kopyala';

  @override
  String get commonDelete => 'Sil';

  @override
  String get commonSave => 'Kaydet';

  @override
  String get commonContinue => 'Devam';

  @override
  String get commonBack => 'Geri';

  @override
  String get commonOpenSettings => 'Ayarları aç';

  @override
  String get commonLoading => 'Yükleniyor';

  @override
  String get commonApply => 'Uygula';

  @override
  String get commonClear => 'Temizle';

  @override
  String get commonUndo => 'Geri al';

  @override
  String get commonPin => 'Sabitle';

  @override
  String get commonEnable => 'Etkinleştir';

  @override
  String get commonChoose => 'Seç';

  @override
  String get commonListSeparator => ', ';

  @override
  String get commonDetailSeparator => ' · ';

  @override
  String get settingsLanguageTitle => 'Dil';

  @override
  String get settingsLanguageDescription =>
      'CopyPaste arayüzünün dilini seçin.';

  @override
  String get settingsLanguageSystem => 'Sistem varsayılanı';

  @override
  String get settingsLanguageKeywords =>
      'dil yerel ayar çeviri arayüz language locale translation interface';

  @override
  String get settingsRuntimeLaunchAtLoginUpdateFailed =>
      'Girişte başlatma ayarı güncellenemedi. Tekrar deneyin.';

  @override
  String get settingsRuntimeStartupSettingsOpenFailed =>
      'Sistem başlangıç ayarları açılamadı.';

  @override
  String get settingsRuntimeRefreshFailed =>
      'Ayarlar yenilenemedi. Tekrar deneyin.';

  @override
  String get settingsRuntimeAppAlreadyExcluded =>
      'Bu uygulama zaten hariç tutuluyor.';

  @override
  String get settingsRuntimeChangeFailed => 'İstenen değişiklik tamamlanamadı.';

  @override
  String get settingsRuntimeCapturePermissionsIncomplete =>
      'Yakalamanın sürdürülebilmesi için pano yakalama izinlerinin tamamlanması gerekir.';

  @override
  String get settingsRuntimeCaptureStopUnconfirmed =>
      'Pano yakalama duraklatıldı. Android yakalama hizmeti durduğunu onaylamadı.';

  @override
  String get settingsRuntimeNotificationPermissionRequired =>
      'Yakalama bildirimlerini etkinleştirmek için bildirim izni gerekir.';

  @override
  String get settingsRuntimeSavedSettingsUnreadable =>
      'CopyPaste kaydedilmiş ayarları okuyamadı. Koruyucu değerler etkin; onarmak için tercihlerinizi gözden geçirip kaydedin.';

  @override
  String get settingsRuntimeSettingsRecovered =>
      'CopyPaste okunamayan ayarları koruyucu değerlerle kurtardı. Onarmak için tercihlerinizi gözden geçirip kaydedin.';

  @override
  String get settingsRuntimeExcludedAppIdInvalid =>
      'Uygulama tanımlayıcıları boş olmamalı ve en fazla 256 bayt olmalıdır.';

  @override
  String get settingsRuntimeExcludedAppsLimit =>
      'En fazla 256 uygulamayı hariç tutabilirsiniz.';

  @override
  String get settingsRuntimeAutoPasteUpdateFailed =>
      'Otomatik yapıştırma güncellenemedi.';

  @override
  String get settingsRuntimeShortcutRegisterFailed =>
      'Bu kısayol kaydedilemedi.';

  @override
  String get settingsRuntimeShortcutPauseFailed =>
      'Geçerli kısayol duraklatılamadı.';

  @override
  String get settingsRuntimeShortcutRestoreFailed =>
      'Kısayol geri yüklenemedi.';

  @override
  String get settingsRuntimeQuickPasteOpenFailed => 'Quick Paste açılamadı.';

  @override
  String get settingsRuntimeAccessibilityRequestFailed =>
      'Erişilebilirlik izni istenemedi.';

  @override
  String get settingsRuntimeLinuxIntegrationRefreshFailed =>
      'Linux entegrasyon durumu yenilenemedi.';

  @override
  String get settingsRuntimeClipboardInputNotGranted =>
      'Pano girişi izni verilmedi.';

  @override
  String get settingsRuntimeClipboardInputRequestFailed =>
      'Pano girişi izni istenemedi.';

  @override
  String get settingsRuntimeDesktopIntegrationSetupOpenFailed =>
      'Masaüstü entegrasyonu kurulumu açılamadı.';

  @override
  String get settingsRuntimeTextHistoryFileType => 'CopyPaste metin geçmişi';

  @override
  String get settingsRuntimeEncryptedBackupFileType =>
      'CopyPaste şifreli yedeği';

  @override
  String get settingsPortableBackupFileType => 'CopyPaste taşınabilir yedeği';

  @override
  String get settingsRuntimeNotificationImage => 'Görüntü';

  @override
  String settingsRuntimeNotificationImageSize(int width, int height) {
    return 'Görüntü · $width × $height';
  }

  @override
  String get settingsRuntimeNotificationFile => 'Dosya';

  @override
  String get updateRestoreInstallationFailed =>
      'CopyPaste güncelleme kurulumunu geri yükleyemedi.';

  @override
  String get updateLinuxAutomaticUnsupported =>
      'Bu Linux kurulumu otomatik olarak güncellenemez.';

  @override
  String get updateMacosPackageMissing =>
      'Bu sürümde imzalı bir macOS güncelleme paketi yok.';

  @override
  String get updateInstalledVersionInvalid =>
      'Yüklü CopyPaste sürümü geçersiz.';

  @override
  String get updateCheckUnreachable =>
      'CopyPaste, güncellemeleri denetlemek için GitHub\'a ulaşamadı.';

  @override
  String get updateCheckTimedOut => 'Güncelleme denetimi zaman aşımına uğradı.';

  @override
  String get updateCheckDeviceFailed =>
      'CopyPaste bu cihazda güncellemeleri denetleyemedi.';

  @override
  String get updateCheckFailed => 'CopyPaste güncellemeleri denetleyemedi.';

  @override
  String get updateDownloadFailed => 'CopyPaste güncellemeyi indiremedi.';

  @override
  String get updateDownloadTimedOut =>
      'Güncelleme indirmesi zaman aşımına uğradı.';

  @override
  String get updateInstallFailed => 'CopyPaste güncellemeyi yükleyemedi.';

  @override
  String get updateContinueInAndroidInstaller =>
      'Android sistem yükleyicisinde devam edin.';

  @override
  String get updateContinueInPackageManager =>
      'Sistem paket yöneticinizde devam edin.';

  @override
  String get updateInstallerStarting => 'Yükleyici başlatılıyor.';

  @override
  String get updatePermissionRequiredAndroid =>
      'Android ayarlarında CopyPaste\'in uygulama yüklemesine izin verin, ardından devam edin.';

  @override
  String get updatePermissionRequiredLinux =>
      'Bu güncellemeyi yüklemek için sistem paket yöneticinizde kimliğinizi doğrulayın.';

  @override
  String get updatePermissionRequired =>
      'CopyPaste\'in bu güncellemeyi yüklemesine izin verin, ardından devam edin.';

  @override
  String get updateRestartRequired =>
      'Güncelleme yüklendi. Kullanmak için CopyPaste\'i yeniden başlatın.';

  @override
  String get updateRestarting => 'CopyPaste yeniden başlatılıyor.';

  @override
  String get updateRestartFailed =>
      'CopyPaste yeniden başlatılamadı. Tekrar deneyin.';

  @override
  String get updateReleasePageOpenFailed =>
      'CopyPaste sürüm sayfasını açamadı.';

  @override
  String get updatePackageInvalid =>
      'İndirilen güncelleme geçerli bir CopyPaste paketi değil.';

  @override
  String get updateSignatureInvalid =>
      'İndirilen güncellemenin imzası geçersiz.';

  @override
  String get updateDowngradeRefused =>
      'İndirilen paket bu sürümden daha yeni değil.';

  @override
  String get updateHomebrewRequired =>
      'Burada güncellemek için CopyPaste\'i Homebrew ile yükleyin.';

  @override
  String get updateInstallationCancelled => 'Güncelleme kurulumu iptal edildi.';

  @override
  String get updateInstallationBlocked =>
      'Cihaz koruması (Play Protect, Auto Blocker) bu güncellemeyi engelledi. Oradan izin verin, ardından yeniden denetleyin.';

  @override
  String get updateAutoBlockerBlocked =>
      'Samsung Auto Blocker bu güncellemeyi engelledi.';

  @override
  String get updateAutoBlockerTitle => 'Auto Blocker’ı kapatın';

  @override
  String get updateAutoBlockerDescription =>
      'Güncellemeden sonra yeniden açın.';

  @override
  String get updateDeveloperUnverified =>
      'Android bu güncellemeyi engelledi: geliştirici doğrulanmamış.';

  @override
  String get updateVerificationUnavailable =>
      'Android bu güncellemeyi doğrulayamadı. Çevrimiçi yeniden deneyin.';

  @override
  String get updateUnverifiedAllowTitle =>
      'Doğrulanmamış geliştiricilerin uygulamalarına izin ver';

  @override
  String get updateUnverifiedAllowDescription =>
      'Geliştirici seçeneklerinde. Android bir kez 24 saat bekler.';

  @override
  String get updateInstallGuideAction => 'Kurulum kılavuzu';

  @override
  String get updateAdbInstallTitle => 'Bilgisayardan yükle';

  @override
  String get updateInstallationConflict =>
      'Güncelleme, yüklü uygulamayla çakışıyor.';

  @override
  String get updateInstallationIncompatible =>
      'Güncelleme bu cihazla uyumlu değil.';

  @override
  String get updateInstallationStorage =>
      'Güncellemeyi yüklemek için depolama alanı boşaltın.';

  @override
  String get updateInstallationInterrupted =>
      'Güncelleme kurulumu yarıda kesildi. Tekrar deneyin.';

  @override
  String get updateInstallationBusy =>
      'Zaten devam eden bir güncelleme kurulumu var.';

  @override
  String get updatePackageDetailsInvalid =>
      'Güncelleme paketi ayrıntıları geçersiz.';

  @override
  String get updateIntegrityCheckFailed =>
      'İndirilen güncelleme bütünlük denetiminden geçemedi.';

  @override
  String get updateInstallerLaunchFailed =>
      'CopyPaste sistem yükleyicisini başlatamadı.';

  @override
  String get updateInstallLocationTranslocated =>
      'Güncellemek için CopyPaste\'i Uygulamalar klasörüne taşıyın ve oradan açın.';

  @override
  String get updateInstallLocationUnwritable =>
      'CopyPaste bulunduğu klasörde kendini değiştiremiyor. Güncellemek için sürüm sayfasını kullanın.';

  @override
  String get updateReplacementBlocked =>
      'macOS, CopyPaste\'in değiştirilmesini engelledi. Uygulama Yönetimi ayarlarında izin verin veya sürüm sayfasını kullanın.';

  @override
  String get updatePackageNotDownloadable =>
      'Bu platform indirilebilir bir güncelleme paketi kullanmıyor.';

  @override
  String get updatePackageSizeInvalid =>
      'Güncelleme paketinin boyutu geçersiz.';

  @override
  String get updateUpdaterSignatureInvalid =>
      'İndirilen güncellemenin güncelleyici imzası geçersiz.';

  @override
  String get updatePackageUrlUntrusted =>
      'Güncelleme paketinin URL\'si güvenilir değil.';

  @override
  String get updateDownloadLeftGitHub =>
      'Güncelleme indirmesi GitHub dışına yönlendirildi.';

  @override
  String get updateDownloadTooManyRedirects =>
      'Güncelleme indirmesi çok fazla yönlendirme kullandı.';

  @override
  String get updatePackageTooLarge => 'Güncelleme paketi çok büyük.';

  @override
  String get updateSignatureSizeInvalid =>
      'Güncelleyici imzasının boyutu geçersiz.';

  @override
  String get updateMetadataInvalid =>
      'GitHub geçersiz güncelleme meta verileri döndürdü.';

  @override
  String get updateMetadataTooLarge => 'Güncelleme meta verileri çok büyük.';

  @override
  String get quickPasteActionFailedTitle => 'İşlem başarısız oldu';

  @override
  String get quickPasteOpenAppSemantics => 'CopyPaste\'i aç';

  @override
  String get quickPasteToggleClipDetails =>
      'Öğe ayrıntılarını göster veya gizle';

  @override
  String get quickPasteSearchPlaceholder => 'Aramak için yazın…';

  @override
  String get quickPasteHistoryUnavailable => 'Geçmiş kullanılamıyor';

  @override
  String get quickPasteNoClipsFound => 'Öğe bulunamadı';

  @override
  String get quickPasteLoadMore => 'Daha fazla yükle';

  @override
  String get quickPasteTransferFailed => 'Başarısız';

  @override
  String get quickPasteClipUnavailable => 'Öğe kullanılamıyor';

  @override
  String get quickPasteFileFallbackName => 'Dosya';

  @override
  String get quickPastePathUnavailable => 'Yol kullanılamıyor';

  @override
  String get quickPasteSettings => 'Ayarlar…';

  @override
  String get quickPasteAbout => 'Hakkında';

  @override
  String get quickPasteQuit => 'Çık';

  @override
  String get quickPasteClearHistory => 'Geçmişi temizle…';

  @override
  String get quickPasteClearHistoryTitle => 'Geçmiş temizlensin mi?';

  @override
  String get quickPasteClearHistoryMessage =>
      'Sabitlenmiş öğeler kalır. Eşlenmiş cihazlarda da temizlenir.';

  @override
  String get quickPasteClearHistoryFailed => 'Geçmiş silinemedi.';

  @override
  String get quickPasteAboutDescription =>
      'macOS, Android, Windows ve Linux\'ta özel pano geçmişi.';

  @override
  String get quickPasteMoreActions => 'Diğer işlemler';

  @override
  String get quickPasteHintPaste => 'Yapıştır';

  @override
  String get quickPasteHintPlainText => 'Düz metin';

  @override
  String get quickPasteHintTransform => 'Dönüştür';

  @override
  String get transfersTitle => 'Aktarımlar';

  @override
  String transfersActiveTooltip(int count, String written, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etkin aktarım',
      one: '$count etkin aktarım',
    );
    return '$_temp0 · $written / $total';
  }

  @override
  String transfersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etkin',
      one: '$count etkin',
    );
    return '$_temp0';
  }

  @override
  String get transfersShowLatest => 'En son';

  @override
  String get transfersShowEarlier => 'Daha eski';

  @override
  String get transfersClearCompletedHistory => 'Geçmişi temizle';

  @override
  String get transfersEmptyTitle => 'Aktarım yok';

  @override
  String get transfersEmptyMessage =>
      'Dosya içe aktarmaları, indirmeler ve giden aktarımlar burada görünür.';

  @override
  String transfersSpeed(String size) {
    return '$size/sn';
  }

  @override
  String transfersBytesProgress(String written, String total) {
    return '$written / $total';
  }

  @override
  String transfersProgressPercent(int percent) {
    return '%$percent';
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
  String get transfersRemoveFromHistory => 'Geçmişten kaldır';

  @override
  String get transfersCancelDownload => 'İndirmeyi iptal et';

  @override
  String get transfersShowFile => 'Dosyayı göster';

  @override
  String get transfersHiddenFile => 'Gizli dosya';

  @override
  String get transfersPhaseSending => 'Gönderiliyor';

  @override
  String get transfersPhaseDownloading => 'İndiriliyor';

  @override
  String get transfersPhaseAdding => 'Ekleniyor';

  @override
  String get transfersPhaseAdded => 'Eklendi';

  @override
  String get transfersPhaseSent => 'Gönderildi';

  @override
  String get transfersPhaseCompleted => 'Tamamlandı';

  @override
  String get transfersPhaseCancelled => 'İptal edildi';

  @override
  String get transfersPhaseInterrupted => 'Yarıda kesildi';

  @override
  String get transfersPhaseFailed => 'Başarısız';

  @override
  String get transfersUpdatesUnavailable =>
      'Aktarım güncellemeleri kullanılamıyor. Yenilemek için yeniden açın.';

  @override
  String get transfersUpdatesLoadFailed =>
      'Aktarım güncellemeleri yüklenemedi.';

  @override
  String get transfersRetryFailed => 'Bu dosya tekrar denenemedi.';

  @override
  String get transfersClearHistoryFailed => 'Aktarım geçmişi temizlenemedi.';

  @override
  String get transfersRemoveRecordFailed => 'Bu geçmiş kaydı kaldırılamadı.';

  @override
  String get transfersCancelFailed =>
      'Aktarım iptal edilemedi. Hâlâ devam ediyor olabilir.';

  @override
  String get transfersSavedFileUnavailable =>
      'Kaydedilen dosya kullanılamıyor. Taşınmış veya silinmiş olabilir.';

  @override
  String notificationsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count okunmamış bildirim',
      one: '$count okunmamış bildirim',
      zero: 'Bildirimler',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => 'Bildirimler';

  @override
  String get notificationsClearRead => 'Okunan bildirimleri temizle';

  @override
  String get notificationsEmptyTitle => 'Bildirim yok';

  @override
  String get notificationsEmptyMessage =>
      'Eşleme istekleri ve sonuçları burada görünür.';

  @override
  String get notificationsSystemAlertTitle => 'Sistem bildirimleri';

  @override
  String get notificationsReview => 'İncele';

  @override
  String get notificationsConnectionRequest => 'Eşleme isteği';

  @override
  String get notificationsConfirmConnection => 'Eşlemeyi onayla';

  @override
  String get notificationsDeviceConnected => 'Cihaz eşlendi';

  @override
  String get notificationsConnectionRejected => 'Eşleme reddedildi';

  @override
  String get notificationsConnectionCancelled => 'Eşleme iptal edildi';

  @override
  String get notificationsConnectionRequestExpired =>
      'Eşleme isteğinin süresi doldu';

  @override
  String get notificationsConnectionFailed => 'Eşleme başarısız oldu';

  @override
  String get notificationsNearbyDevice => 'Yakındaki cihaz';

  @override
  String get notificationsPermissionDenied =>
      'Arka planda istek almak için işletim sistemi ayarlarınızda sistem bildirimlerine izin verin.';

  @override
  String get notificationsAllow => 'Bildirimlere izin ver';

  @override
  String get notificationsSystemUnavailable =>
      'Sistem bildirimleri kullanılamıyor. Eşleme istekleri burada kalır.';

  @override
  String get platformCaptureStateUnavailable => 'Kullanılamıyor';

  @override
  String get platformCaptureStatePaused => 'Duraklatıldı';

  @override
  String get platformCaptureStateRunning => 'Yakalanıyor';

  @override
  String get platformCaptureStateHeld => 'Engellendi';

  @override
  String get platformCaptureStateStopped => 'Çalışmıyor';

  @override
  String get platformCaptureActionUnavailable => 'Yakalama kullanılamıyor';

  @override
  String get platformCaptureActionResume => 'Yakalamayı sürdür';

  @override
  String get platformCaptureActionPause => 'Yakalamayı duraklat';

  @override
  String get platformCaptureActionShowCause =>
      'Yakalamanın neden engellendiğini göster';

  @override
  String get platformCaptureActionResumeStopped =>
      'Yakalamayı sürdür (çalışmıyor)';

  @override
  String get platformTraySettings => 'Ayarlar';

  @override
  String get platformTrayQuit => 'Çık';

  @override
  String get platformWindowControlsUnavailable =>
      'Masaüstü pencere denetimleri kullanılamıyor. CopyPaste görünür kalacak.';

  @override
  String get platformTrayUnavailable =>
      'Sistem tepsisi kullanılamıyor. CopyPaste\'i açık tutun, ardından tekrar deneyin veya çıkın.';

  @override
  String get platformQuitFailed => 'CopyPaste\'ten çıkılamadı.';

  @override
  String get platformVisibilityChangeFailed =>
      'Uygulamanın görünürlüğü değiştirilemedi. Lütfen tekrar deneyin.';

  @override
  String get platformCaptureNotificationTitle => 'Pano kaydedildi';

  @override
  String get platformCaptureNotificationBody =>
      'CopyPaste\'e yeni bir öğe eklendi.';

  @override
  String get captureTooLargeTitle => 'Kopya kaydedilmedi: çok büyük';

  @override
  String get platformPairingNotificationTitle => 'Eşleme isteği';

  @override
  String platformPairingNotificationBody(String peerName) {
    return '$peerName eşleşmek istiyor. Kodu karşılaştırıp onaylamak için CopyPaste\'i açın.';
  }

  @override
  String get platformPairingNotificationChannelName => 'Cihaz eşleme istekleri';

  @override
  String get platformPairingNotificationChannelDescription =>
      'Yakındaki cihazları eşleme istekleri';

  @override
  String get platformNotificationDefaultAction => 'Aç';

  @override
  String get platformFilesSelectionFailed => 'Dosyalar seçilemedi.';

  @override
  String get platformFilesOnlyRegular =>
      'Yalnızca normal dosyalar içe aktarılabilir.';

  @override
  String get platformFilePickerBusy => 'Dosya seçici zaten açık.';

  @override
  String get platformFilePickerClosed => 'Dosya seçici kapatıldı.';

  @override
  String get platformFolderSelectionFailed => 'Klasör seçilemedi.';

  @override
  String get platformFolderUnavailable => 'Seçilen klasör kullanılamadı.';

  @override
  String get platformFileOverSizeLimit =>
      'Dosya, Ayarlar\'daki boyut sınırını aşıyor.';

  @override
  String get platformFileReadFailed =>
      'Dosya okunamadı. Erişimi ve boş alanı kontrol edin.';

  @override
  String get platformSelectedFilesUnreadable => 'Seçilen dosyalar okunamadı.';

  @override
  String get platformModulesUnavailable =>
      'Modüller bu cihazda kullanılamıyor.';

  @override
  String get platformSmsAccessConfigureFailed =>
      'SMS erişimi yapılandırılamadı.';

  @override
  String get platformSmsAccessVerifyFailed => 'SMS erişimi doğrulanamadı.';

  @override
  String get platformSmsAppMissing => 'Önce CopyPaste SMS\'i yükleyin.';

  @override
  String get platformSmsShizukuUnavailable =>
      'Shizuku\'yu başlatın veya ADB kurulum komutlarını kullanın.';

  @override
  String get platformSmsAccessDenied =>
      'SMS erişimi verilmedi. İzinleri kontrol edin veya ADB kurulumunu kullanın.';

  @override
  String get platformSmsAppDownloadFailed =>
      'CopyPaste SMS indirmesi açılamadı.';

  @override
  String get platformUpdatesUnavailableHere =>
      'Uygulama güncellemeleri burada kullanılamıyor.';

  @override
  String get platformUpdateVersionUnavailable =>
      'Yüklü sürüm bilgisi kullanılamıyor.';

  @override
  String get platformUpdatesUnavailableInstallation =>
      'Uygulama güncellemeleri bu kurulumda kullanılamıyor.';

  @override
  String get platformUpdateLinuxUnsupported =>
      'Bu Linux kurulumu otomatik olarak güncellenemez.';

  @override
  String get platformUpdateLinuxArchitectureMismatch =>
      'Bu Linux güncellemesi çalışan mimariyle eşleşmiyor.';

  @override
  String get platformUpdateMacosUnsupported =>
      'Bu macOS kurulumu otomatik olarak güncellenemez.';

  @override
  String get platformUpdateUnsignedInstallation =>
      'Buradan güncellemek için imzalı bir CopyPaste sürümü yükleyin.';

  @override
  String get platformUpdateAppImageNotWritable =>
      'Buradan güncellemek için CopyPaste\'i yazılabilir AppImage olarak yükleyin.';

  @override
  String get platformUpdateArchitectureUnsupported =>
      'Bu mimari için otomatik güncellemeler kullanılamıyor.';

  @override
  String get platformUpdatePackageSourceMissing =>
      'Bu kurulumun güvenilir bir paket kaynağı yok.';

  @override
  String get platformUpdatePackageSourceInvalid =>
      'Bu kurulumun paket bilgileri geçersiz.';

  @override
  String get platformUpdatePackageKitUnavailable =>
      'PackageKit hizmeti kullanılamıyor.';

  @override
  String get platformUpdatePackageKitUnsupported =>
      'PackageKit bu sistemde yerel paket yükleyemiyor.';

  @override
  String get platformUpdateStartFailed => 'CopyPaste güncellemeyi başlatamadı.';

  @override
  String get platformGlobalShortcutDescription => 'Quick Paste\'i aç';

  @override
  String get settingsSectionGeneral => 'Genel';

  @override
  String get settingsSectionAppearance => 'Görünüm';

  @override
  String get settingsThemeTitle => 'Tema';

  @override
  String get settingsThemeDescription => 'Açık, koyu veya sistemle aynı.';

  @override
  String get settingsThemeKeywords => 'karanlık mod aydınlık mod renk şeması';

  @override
  String get settingsThemeSystem => 'Sistem';

  @override
  String get settingsThemeLight => 'Açık';

  @override
  String get settingsThemeDark => 'Koyu';

  @override
  String get settingsAccentTitle => 'Vurgu rengi';

  @override
  String get settingsAccentDescription => 'Seçimi ve geçerli konumu vurgular.';

  @override
  String get settingsAccentKeywords => 'vurgu rengi ton';

  @override
  String get settingsAccentSystem => 'Sistem';

  @override
  String get settingsAccentStandard => 'Varsayılan';

  @override
  String get settingsAccentPurple => 'Mor';

  @override
  String get settingsAccentPink => 'Pembe';

  @override
  String get settingsAccentRed => 'Kırmızı';

  @override
  String get settingsAccentOrange => 'Turuncu';

  @override
  String get settingsAccentYellow => 'Sarı';

  @override
  String get settingsAccentGreen => 'Yeşil';

  @override
  String get settingsAccentTeal => 'Turkuaz';

  @override
  String get settingsAccentGraphite => 'Grafit';

  @override
  String get settingsSectionClipboard => 'Pano';

  @override
  String get settingsSectionPrivacy => 'Gizlilik';

  @override
  String get settingsSectionQuickPaste => 'Quick Paste';

  @override
  String get settingsSectionSync => 'Senkronizasyon';

  @override
  String get settingsSectionNotifications => 'Bildirimler';

  @override
  String get settingsSectionData => 'Veriler';

  @override
  String get settingsSectionModules => 'Modüller';

  @override
  String get settingsSectionRules => 'İçerik kuralları';

  @override
  String get settingsSectionRulesSummary =>
      'Öğeleri otomatik olarak etiketleyin, atlayın, koruyun veya süresini doldurun.';

  @override
  String get settingsSectionQuickAccess => 'Hızlı erişim';

  @override
  String get settingsSectionTransforms => 'Metin dönüşümleri';

  @override
  String get settingsGroupApp => 'Uygulama';

  @override
  String get settingsGroupCapture => 'Yakalama';

  @override
  String get settingsGroupPasting => 'Yapıştırma';

  @override
  String get settingsGroupSyncAndData => 'Senkronizasyon ve veriler';

  @override
  String get settingsGroupExtensions => 'Uzantılar';

  @override
  String get settingsGroupSupport => 'Destek';

  @override
  String get pasteQueueSettingsTitle => 'Paste Queue';

  @override
  String get pasteQueueSettingsSummary =>
      'Birden çok öğeyi toplayın ve sırayla yapıştırın.';

  @override
  String pasteQueuePasted(int position, int total) {
    return '$total öğeden $position. yapıştırıldı';
  }

  @override
  String pasteQueueCopied(int position, int total) {
    return '$total öğeden $position. öğe panoda';
  }

  @override
  String pasteQueuePastedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe yapıştırıldı',
      one: '1 öğe yapıştırıldı',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueCopiedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe panoda',
      one: '1 öğe panoda',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueFinished => 'Kuyruk tamamlandı';

  @override
  String pasteQueueAdded(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Eklendi, kuyrukta $total',
      one: 'Eklendi, kuyrukta 1',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueNothingToPaste =>
      'Kuyruk boş, hiçbir şey yapıştırılmadı';

  @override
  String get pasteQueueMixed =>
      'Tümünü yapıştır yalnızca metin ya da yalnızca dosya içeren kuyruklarda çalışır';

  @override
  String get pasteQueueSeveralFiles => 'Dosyaları tek tek yapıştırın.';

  @override
  String pasteQueueUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe artık kullanılamıyor',
      one: '1 öğe artık kullanılamıyor',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCopyOnlyTitle =>
      'Sonrakini yapıştır yalnızca kopyalıyor';

  @override
  String get pasteQueueAccessibilityMessage =>
      'Öğe kopyalandı. Otomatik yapıştırmak için Erişilebilirlik izni verin.';

  @override
  String get pasteQueuePasteUnsupported =>
      'Otomatik yapıştırılamadı. Bunun yerine öğe kopyalandı.';

  @override
  String get pasteQueueTargetElevated =>
      'Yönetici uygulamasına yapıştırılamaz. Bunun yerine öğe kopyalandı.';

  @override
  String get pasteQueueNoTarget =>
      'Yapıştırılacak uygulama yok. Bunun yerine öğe kopyalandı.';

  @override
  String get pasteQueueCollectingStarted => 'Öğeler toplanıyor';

  @override
  String get pasteQueueCollectingStopped => 'Toplama durduruldu';

  @override
  String get pasteQueueFailed => 'Paste Queue işlemi tamamlanamadı';

  @override
  String pasteQueueSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bekliyor',
      one: '1 bekliyor',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueSummaryCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bekliyor · Toplanıyor',
      one: '1 bekliyor · Toplanıyor',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCollectingLabel => 'Toplanıyor';

  @override
  String get pasteQueueFinishedSummary => 'Tamamlandı';

  @override
  String pasteQueueFull(int max) {
    return 'Kuyruk dolu ($max)';
  }

  @override
  String get pasteQueueFullMessage => 'Yeni öğeler artık eklenmiyor.';

  @override
  String get pasteQueueEmptyTitle => 'Paste Queue boş';

  @override
  String get pasteQueueEmptyMessage =>
      'Öğeleri toplayın veya geçmişten ekleyin.';

  @override
  String get pasteQueueCollectingEmptyTitle =>
      'Eklemek için bir şey kopyalayın';

  @override
  String get pasteQueueStartCollecting => 'Toplamaya başla';

  @override
  String get pasteQueueStopCollecting => 'Toplamayı durdur';

  @override
  String get pasteQueueLoadFailed => 'Kuyruk yüklenemedi';

  @override
  String get pasteQueuePasteNext => 'Sonrakini yapıştır';

  @override
  String get pasteQueueCopyNext => 'Sonrakini kopyala';

  @override
  String get pasteQueuePasteAll => 'Tümünü yapıştır';

  @override
  String get pasteQueueCopyAll => 'Tümünü kopyala';

  @override
  String get pasteQueueReverse => 'Sırayı ters çevir';

  @override
  String get pasteQueueStepBack => 'Bir adım geri';

  @override
  String get pasteQueueSkip => 'Atla';

  @override
  String get pasteQueueRemovePasted => 'Yapıştırılanları kaldır';

  @override
  String get pasteQueueCleared => 'Kuyruk temizlendi';

  @override
  String get pasteQueueUndo => 'Geri al';

  @override
  String get pasteQueueStartFresh => 'Baştan başla';

  @override
  String get pasteQueueAppend => 'Sona ekle';

  @override
  String get pasteQueueRestartTitle => 'Yeni bir toplama başlatılsın mı?';

  @override
  String get pasteQueueRestartMessage =>
      'Baştan başla yapıştırılan öğeleri kaldırır. Sona ekle onları korur.';

  @override
  String pasteQueueStale(String time) {
    return '$time tarihli kuyruk';
  }

  @override
  String get pasteQueueStatusPasted => 'Yapıştırıldı';

  @override
  String get pasteQueueStatusSkipped => 'Atlandı';

  @override
  String get pasteQueueStatusUnavailable => 'Artık kullanılamıyor';

  @override
  String get pasteQueueEdited => 'Düzenlendi';

  @override
  String get pasteQueueSecret => 'Gizli';

  @override
  String get pasteQueueKindImage => 'Görsel';

  @override
  String get pasteQueueKindFiles => 'Dosyalar';

  @override
  String pasteQueueRenderedAt(String time) {
    return '$time itibarıyla oluşturuldu';
  }

  @override
  String pasteQueueRowLabel(String position, String content) {
    return 'Öğe $position: $content';
  }

  @override
  String pasteQueueMoved(int position) {
    return '$position. sıraya taşındı';
  }

  @override
  String get pasteQueueMoveUp => 'Yukarı taşı';

  @override
  String get pasteQueueMoveDown => 'Aşağı taşı';

  @override
  String get pasteQueueMoveToTop => 'En başa taşı';

  @override
  String get pasteQueueMoveToBottom => 'En sona taşı';

  @override
  String get pasteQueueReorder => 'Sıralamak için sürükleyin';

  @override
  String get pasteQueueMoreActions => 'Diğer işlemler';

  @override
  String get pasteQueuePasteNow => 'Şimdi yapıştır';

  @override
  String get pasteQueueEdit => 'Metni düzenle';

  @override
  String get pasteQueueUseOriginal => 'Özgün metni kullan';

  @override
  String get pasteQueueRemove => 'Kuyruktan kaldır';

  @override
  String get pasteQueueEditTitle => 'Kuyruktaki metni düzenle';

  @override
  String get pasteQueueEditMessage =>
      'Değişiklikler yalnızca bu kuyruğa uygulanır.';

  @override
  String get pasteQueueShortcutPromptTitle => 'Kısayolları ayarla';

  @override
  String get pasteQueueShortcutPromptMessage =>
      'CopyPaste’i açmadan toplayın ve yapıştırın.';

  @override
  String get pasteQueueShortcutToggleCollecting =>
      'Toplamayı başlat veya durdur';

  @override
  String get pasteQueueShortcutPasteNextPlain =>
      'Sonrakini düz metin olarak yapıştır';

  @override
  String get pasteQueueShortcutDescription =>
      'Her uygulamada çalışan genel bir kısayol.';

  @override
  String get pasteQueueShortcutHeldByApp =>
      'Başka bir CopyPaste kısayolu bu bileşimi kullanıyor. Önceki korunur.';

  @override
  String get pasteQueueShortcutInUse =>
      'Bu kombinasyonu başka bir uygulama kullanıyor.';

  @override
  String get pasteQueueShortcutRejected =>
      'Sistem bu bileşimi reddetti. Önceki korunur.';

  @override
  String get pasteQueueShortcutAltGr =>
      'Ctrl+Alt birçok düzende karakter yazar. Başka birini seçin.';

  @override
  String get pasteQueueShortcutUnavailable =>
      'Bu oturumda genel kısayollar kullanılamaz.';

  @override
  String get pasteQueueShortcutFailed => 'Bu kısayol ayarlanamadı.';

  @override
  String get pasteQueueEnableTitle => 'Paste Queue\'yu etkinleştir';

  @override
  String get pasteQueueEnableDescription =>
      'Kapalıyken kısayollar ve toplama durur.';

  @override
  String get pasteQueuePasteNextStyleTitle => 'Sonrakini yapıştır şunu yapar';

  @override
  String get pasteQueuePasteIntoApp => 'Öndeki uygulamaya yapıştır';

  @override
  String get pasteQueueClipboardOnly => 'Yalnızca panoya koy';

  @override
  String get pasteQueueInsertTitle => 'Yeni öğeler şuraya eklenir';

  @override
  String get pasteQueueInsertEnd => 'Sona (ilk giren ilk çıkar)';

  @override
  String get pasteQueueInsertStart => 'Başa (son giren ilk çıkar)';

  @override
  String get pasteQueueEndBehaviorTitle => 'Son öğeden sonra';

  @override
  String get pasteQueueEndStop => 'Dur';

  @override
  String get pasteQueueEndLoop => 'Baştan başla';

  @override
  String get pasteQueueEndKeepLast => 'Son öğeyi yapıştırmaya devam et';

  @override
  String get pasteQueueSeparatorTitle => 'Tümünü yapıştır ayırıcısı';

  @override
  String get pasteQueueSeparatorDescription =>
      'Tümü bir kerede yapıştırılırken öğelerin arasına konur.';

  @override
  String get pasteQueueSeparatorNewLine => 'Yeni satır';

  @override
  String get pasteQueueSeparatorBlankLine => 'Boş satır';

  @override
  String get pasteQueueSeparatorTab => 'Sekme';

  @override
  String get pasteQueueSeparatorSpace => 'Boşluk';

  @override
  String get pasteQueueSeparatorComma => 'Virgül';

  @override
  String get pasteQueueSeparatorCommaSpace => 'Virgül ve boşluk';

  @override
  String get pasteQueueSeparatorNone => 'Yok';

  @override
  String get pasteQueueSeparatorCustom => 'Özel';

  @override
  String get pasteQueueCustomSeparatorPlaceholder =>
      'En fazla 32 karakter; \\n ve \\t kullanılabilir';

  @override
  String get pasteQueuePlainTextTitle => 'Her zaman düz metin olarak yapıştır';

  @override
  String get pasteQueueIdleStopTitle => 'Toplamayı şu süreden sonra durdur';

  @override
  String get pasteQueueIdleStopDescription => 'Yeni öğe olmadan geçen süre.';

  @override
  String pasteQueueIdleMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String get pasteQueueIdleNever => 'Asla';

  @override
  String get pasteQueueMaxEntriesTitle => 'Kuyruk boyutu sınırı';

  @override
  String get pasteQueueMaxEntriesDescription =>
      'Dolduğunda yeni öğeler eklenmez.';

  @override
  String get pasteQueueRestoreTitle => 'Bitince önceki panoyu geri yükle';

  @override
  String get pasteQueueSettingsKeywords =>
      'paste queue kuyruk toplama sıra kısayol ayırıcı';

  @override
  String get settingsSectionAbout => 'Hakkında';

  @override
  String get settingsModulesDescription =>
      'CopyPaste için isteğe bağlı özellikler.';

  @override
  String get settingsQuickPasteDescription =>
      'Pano geçmişini herhangi bir uygulamadan açın.';

  @override
  String get settingsUnavailableTitle => 'Ayarlar kullanılamıyor';

  @override
  String get settingsNoResultsTitle => 'Ayar bulunamadı';

  @override
  String get settingsNoResultsMessage => 'Farklı bir arama deneyin.';

  @override
  String get settingsAttentionTitle => 'Ayarlar dikkat gerektiriyor';

  @override
  String get settingsSearchPlaceholder => 'Ayarlarda ara';

  @override
  String get settingsBackToSettings => 'Ayarlar\'a dön';

  @override
  String get settingsStartOnBootTitle => 'Cihaz açılışında başlat';

  @override
  String get settingsStartAtLoginTitle => 'Girişte başlat';

  @override
  String get settingsStartupSearchDescription =>
      'CopyPaste\'i otomatik olarak başlatın.';

  @override
  String get settingsStartupKeywords =>
      'başlangıç giriş açılış başlatma otomatik otobaşlatma startup login boot launch automatically autostart';

  @override
  String get settingsStartupWindowsApproval =>
      'Görev Yöneticisi\'nde devre dışı bırakıldı. CopyPaste\'i Ayarlar → Uygulamalar → Başlangıç bölümünde etkinleştirin.';

  @override
  String get settingsStartupMacApproval =>
      'Sistem Ayarları → Genel → Giriş Öğeleri bölümünde CopyPaste\'e izin verin.';

  @override
  String get settingsStartupUnavailable =>
      'Otomatik başlatma bu kurulumda kullanılamıyor.';

  @override
  String get settingsStartupAndroidDescription =>
      'Yeniden başlatmadan sonra arka plan hizmetlerini sürdür.';

  @override
  String get settingsShowInDock => 'Dock\'ta göster';

  @override
  String get settingsShowInTaskbar => 'Görev çubuğunda göster';

  @override
  String get settingsTaskbarVisibilityDescription =>
      'Pencere değiştirmek için uygulama simgesini gösterir.';

  @override
  String get settingsTaskbarVisibilityKeywords =>
      'dock görev çubuğu uygulama simgesi görünürlük dock taskbar application icon visibility';

  @override
  String get settingsShowInMenuBar => 'Menü çubuğunda göster';

  @override
  String get settingsShowInSystemTray => 'Sistem tepsisinde göster';

  @override
  String get settingsTrayVisibilityDescription =>
      'CopyPaste\'e ve yakalama denetimlerine hızlı erişim sağlar.';

  @override
  String get settingsTrayVisibilityKeywords =>
      'tepsi menü çubuğu durum simge görünürlük tray menu bar menubar status icon visibility';

  @override
  String get settingsLightweightModeTitle => 'Hafif mod';

  @override
  String get settingsLightweightModeDescription =>
      'Pencereyi kapatmak yakalama ve eşitleme dışındaki her şeyi durdurur.';

  @override
  String get settingsLightweightModeKeywords =>
      'hafif kapat çık arka plan bellek lightweight close quit background memory';

  @override
  String get settingsModulesSearchDescription =>
      'İsteğe bağlı modülleri yükleyin, güncelleyin ve kaldırın.';

  @override
  String get settingsModulesKeywords =>
      'özellikler komutlar uzantılar features commands extensions';

  @override
  String get settingsAndroidCaptureTitle => 'Android arka plan yakalaması';

  @override
  String get settingsAndroidCaptureSearchDescription =>
      'Shizuku veya ADB kurulumuyla Tam ya da Sınırlı mod.';

  @override
  String get settingsAndroidCaptureKeywords =>
      'arka plan izinler kurulum background permissions setup';

  @override
  String get settingsAndroidCaptureDescription =>
      'Tam veya Sınırlı mod ve tek seferlik Shizuku ya da ADB kurulumu.';

  @override
  String get settingsOpenSetup => 'Kurulumu aç';

  @override
  String get settingsSaveScreenshotsTitle => 'Ekran görüntülerini kaydet';

  @override
  String get settingsSaveScreenshotsSearchDescription =>
      'Yeni Android ekran görüntülerini otomatik olarak Geçmiş\'e kaydedin.';

  @override
  String get settingsSaveScreenshotsKeywords =>
      'görüntüler fotoğraflar yakalama izinler images photos capture permissions';

  @override
  String get settingsSaveScreenshotsDescription =>
      'Yeni ekran görüntülerini otomatik olarak Geçmiş\'e ekler.';

  @override
  String get settingsScreenshotAccessTitle => 'Ekran görüntüsü erişimi';

  @override
  String get settingsScreenshotAccessDescription =>
      'Ekran görüntülerini arka planda kaydetmek için gerekir.';

  @override
  String get settingsAllowAccess => 'Erişime izin ver';

  @override
  String get settingsScreenshotCaptureStoppedTitle =>
      'Ekran görüntüsü yakalama çalışmıyor';

  @override
  String get settingsScreenshotCaptureStoppedMessage =>
      'Yeni ekran görüntüleri kaydedilmiyor. Hizmeti yeniden başlatmak için yakalamayı sürdürün.';

  @override
  String get settingsResumeCapture => 'Yakalamayı sürdür';

  @override
  String get settingsClipboardCaptureTitle => 'Pano yakalama';

  @override
  String get settingsClipboardCaptureSearchDescription =>
      'Pano yakalamayı duraklatın veya sürdürün.';

  @override
  String get settingsPasteAccessSearchDescription =>
      'CopyPaste\'in diğer uygulamalardaki kopyaları kaydetmesine izin verin.';

  @override
  String get settingsCaptureStateUnavailable => 'Durum kullanılamıyor';

  @override
  String get settingsCaptureStoppedTitle => 'Yakalama çalışmıyor';

  @override
  String get settingsCaptureStoppedMessage =>
      'CopyPaste şu anda bu cihazda pano değişikliklerini almıyor.';

  @override
  String get settingsLinuxClipboardAccessTitle => 'Pano erişimi';

  @override
  String get settingsLinuxClipboardAccessReady => 'Hazır.';

  @override
  String get settingsCaptureCheckAgain => 'Yeniden denetle';

  @override
  String get settingsRetentionTitle => 'Saklama süresi';

  @override
  String get settingsRetentionDescription =>
      'Sabitlenmemiş eski öğeleri otomatik olarak kaldırır.';

  @override
  String get settingsRetentionForever => 'Süresiz sakla';

  @override
  String settingsRetentionForeverQuotaHint(String quota) {
    return 'Sabitlenmemiş öğeler yalnızca $quota aşılınca kaldırılır.';
  }

  @override
  String settingsRetentionForeverLimitsHint(String quota, String items) {
    return 'Sabitlenmemiş öğeler yalnızca $quota veya $items aşılınca kaldırılır.';
  }

  @override
  String get settingsHistoryLimitTitle => 'Öğe sınırı';

  @override
  String get settingsHistoryLimitDescription =>
      'Geçmişte tutulacak en fazla öğe sayısı.';

  @override
  String get settingsHistoryLimitKeywords =>
      'öğe sayı en fazla items count clips maximum';

  @override
  String get settingsHistoryLimitNone => 'Sınır yok';

  @override
  String settingsHistoryLimitItems(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString öğe',
      one: '$countString öğe',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageQuotaTitle => 'Depolama kotası';

  @override
  String get settingsStorageQuotaDescription =>
      'Sabitlenmemiş geçmişin kullanabileceği en fazla yerel depolama alanı.';

  @override
  String get settingsStorageQuotaKeywords => 'disk alan sınır disk space limit';

  @override
  String get settingsMaxFileSizeTitle => 'Maksimum dosya boyutu';

  @override
  String get settingsMaxFileSizeSearchDescription =>
      'Dosya ekleme ve indirme sınırı.';

  @override
  String get settingsMaxFileSizeKeywords =>
      'içe aktarma indirme aktarım boyut sınır import download transfer size limit';

  @override
  String get settingsMaxFileSizeDescription =>
      'Ekleyebileceğiniz veya indirebileceğiniz en büyük dosya.';

  @override
  String get settingsFileStorageTitle => 'Dosya depolama';

  @override
  String get settingsFileStorageDescription =>
      'Bağlantı orijinal dosyayı gerektirir; kopya kendi dosyasını saklar.';

  @override
  String get settingsFileStorageKeywords =>
      'dosyalar kopya bağlantı orijinal sakla depola çevrimdışı files copy link original keep store offline';

  @override
  String get settingsFileStorageLink => 'Orijinale bağlantı';

  @override
  String get settingsFileStorageCopy => 'Kopya sakla';

  @override
  String get settingsSaveFolderTitle => 'Dosyaları kaydet';

  @override
  String get settingsSaveFolderAsk => 'Her seferinde sor';

  @override
  String get settingsSaveFolderAskAction => 'Her seferinde sor';

  @override
  String get settingsSaveFolderChooseAction => 'Klasör seç';

  @override
  String get settingsSaveFolderSearchDescription =>
      'İndirilen dosyalar için klasör.';

  @override
  String get settingsSaveFolderKeywords =>
      'indirme klasör hedef dizin kaydet konum download folder destination directory save location';

  @override
  String get settingsAutoDownloadTitle => 'Alınan dosyaları indir';

  @override
  String get settingsAutoDownloadDescription =>
      'Diğer cihazlar çevrimiçiyken dosyalarını kaydeder.';

  @override
  String get settingsAutoDownloadNeedsFolder =>
      'Önce dosyaların kaydedileceği bir klasör seçin.';

  @override
  String get settingsAutoDownloadKeywords =>
      'otomatik indir al eşitle dosyalar automatic download receive sync files';

  @override
  String get settingsHistoryFilesTitle => 'Geçmiş dosyaları';

  @override
  String get settingsHistoryFilesSearchDescription =>
      'Geçmişi dışa aktarın, yedek oluşturun veya bir yedeği geri yükleyin.';

  @override
  String get settingsHistoryFilesKeywords =>
      'metin şifreli yedek veri text encrypted backup data';

  @override
  String get settingsExportTextTitle => 'Metin geçmişini dışa aktar';

  @override
  String get settingsExportTextDescription =>
      'Metin öğelerini JSON dosyası olarak kaydeder.';

  @override
  String get settingsExportAction => 'Dışa aktar';

  @override
  String get settingsBackupTitle => 'Şifreli yedek';

  @override
  String get settingsBackupDescription =>
      'Bu cihazın tüm yerel geçmişini kaydeder.';

  @override
  String get settingsCreateBackupAction => 'Yedekle';

  @override
  String get settingsRestoreTitle => 'Yedeği geri yükle';

  @override
  String get settingsRestoreDescription =>
      'Yerel geçmişi şifreli bir yedekle değiştirir.';

  @override
  String get settingsRestoreAction => 'Geri yükle';

  @override
  String get settingsRestoreDialogTitle => 'Yerel geçmiş değiştirilsin mi?';

  @override
  String get settingsRestoreDialogMessage =>
      'Yedek, bu cihazın geçmişinin yerini alır. Ayarlar korunur.';

  @override
  String get settingsClearHistoryTitle => 'Geçmişi temizle';

  @override
  String get settingsClearHistoryDescription =>
      'Sabitlenmemiş tüm öğeleri siler.';

  @override
  String get settingsRestoreFailed => 'Yedek geri yüklenemedi.';

  @override
  String get settingsImportHistoryTitle => 'Geçmişi içe aktar';

  @override
  String get settingsImportHistoryDescription =>
      'Başka bir pano uygulamasından veya dışa aktarımdan öğe ekler.';

  @override
  String get settingsImportHistoryAndroidDescription =>
      'Bir CopyPaste metin dışa aktarımından öğe ekler.';

  @override
  String get settingsImportAction => 'İçe aktar';

  @override
  String get historyImportChooseFile => 'Dosya seç…';

  @override
  String get historyImportNoSources => 'Başka pano uygulaması bulunamadı';

  @override
  String get historyImportReading => 'Öğeler okunuyor…';

  @override
  String historyImportClipCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString öğe',
      one: '$countString öğe',
    );
    return '$_temp0';
  }

  @override
  String get historyImportNothing => 'İçe aktarılacak öğe yok';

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
  String get historyImportFailed => 'Geçmiş içe aktarılamadı';

  @override
  String get historyImportNotFound => 'Bu pano geçmişi bulunamadı.';

  @override
  String get historyImportUnsupported =>
      'CopyPaste bu dosyayı içe aktaramıyor.';

  @override
  String get historyImportPermission =>
      'CopyPaste\'in diğer uygulamaların verilerini okumasına izin verip yeniden deneyin.';

  @override
  String get historyImportFileType => 'Pano geçmişi';

  @override
  String get settingsPortableBackupTitle => 'Taşınabilir yedek';

  @override
  String get settingsPortableBackupDescription =>
      'Parola öbeğiyle korunur; her cihazda geri yüklenir.';

  @override
  String get settingsPortableBackupKeywords =>
      'taşınabilir parola taşı aktar yeni cihaz geri yükle zamanla portable passphrase move transfer new device restore schedule';

  @override
  String get settingsPortableRestoreTitle => 'Taşınabilir yedeği geri yükle';

  @override
  String get settingsPortableRestoreDescription =>
      'Taşınabilir bir yedeğin öğelerini bu cihaza ekler.';

  @override
  String get settingsPortableBackupDialogTitle =>
      'Yedek parola öbeğini belirle';

  @override
  String get settingsPortableBackupDialogMessage =>
      'Geri yüklemek için gerekir. Kurtarılamaz.';

  @override
  String get settingsPortableRestoreDialogTitle => 'Yedek parola öbeğini girin';

  @override
  String get settingsPassphraseField => 'Parola öbeği';

  @override
  String get settingsPassphraseRepeatField => 'Parola öbeğini yineleyin';

  @override
  String get settingsPassphraseMismatch => 'Parola öbekleri eşleşmiyor.';

  @override
  String get settingsPortableBackupFailed =>
      'Taşınabilir yedek oluşturulamadı.';

  @override
  String get settingsPortableRestoreFailed =>
      'Taşınabilir yedek geri yüklenemedi.';

  @override
  String get settingsPortableWrongPassphrase =>
      'Parola öbeği bu yedeği açmıyor.';

  @override
  String get settingsPortableDamaged => 'Yedek dosyası bozuk.';

  @override
  String get settingsPortableNotBackup =>
      'Bu bir CopyPaste taşınabilir yedeği değil.';

  @override
  String get settingsPortableNewer =>
      'Daha yeni bir CopyPaste ile oluşturuldu. Geri yüklemek için güncelleyin.';

  @override
  String settingsPortableRestoreDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString öğe eklendi',
      one: '$countString öğe eklendi',
      zero: 'Eklenecek yeni öğe yok',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupScheduleTitle => 'Zamanlanmış yedekler';

  @override
  String get settingsBackupScheduleDescription =>
      'Seçtiğiniz klasöre taşınabilir yedekler.';

  @override
  String settingsBackupScheduleLast(String date) {
    return 'Son yedek: $date';
  }

  @override
  String get settingsBackupScheduleNoneYet => 'Henüz yedek yok';

  @override
  String get settingsBackupScheduleFailed =>
      'Son yedek başarısız oldu. Klasörü denetleyin.';

  @override
  String get settingsBackupIntervalOff => 'Kapalı';

  @override
  String get settingsBackupIntervalDaily => 'Günlük';

  @override
  String get settingsBackupIntervalWeekly => 'Haftalık';

  @override
  String get settingsBackupFolderTitle => 'Yedek klasörü';

  @override
  String get settingsBackupKeepTitle => 'Saklanacak kopya';

  @override
  String get settingsBackupKeepDescription =>
      'Eski zamanlanmış kopyalar silinir.';

  @override
  String get settingsBackupScheduleDialogTitle => 'Zamanlanmış yedekleri aç';

  @override
  String get settingsBackupScheduleDialogMessage =>
      'Kopyalar bu parola öbeğini kullanır. Geri yüklemek için gerekir.';

  @override
  String get settingsBackupScheduleAction => 'Aç';

  @override
  String get settingsSyncSwitchTitle => 'Senkronizasyon';

  @override
  String get settingsSyncSwitchDescription =>
      'Geçmişi eşlenen cihazlarla eşitle.';

  @override
  String get settingsSyncSearchDescription => 'Eşlenmiş cihaz senkronizasyonu.';

  @override
  String get settingsInstantClipboardTitle => 'Anında pano';

  @override
  String get settingsInstantClipboardSearchDescription =>
      'Diğer cihazlardan gelen yeni öğeleri otomatik olarak kopyalayın.';

  @override
  String get settingsInstantClipboardKeywords =>
      'otomatik kopyala yapıştır senkronizasyon alınan automatic copy paste sync received';

  @override
  String get settingsInstantClipboardDescription =>
      'Diğer cihazlardaki yeni öğeleri bu panoya kopyala.';

  @override
  String get settingsLanVisibilityTitle => 'LAN görünürlüğü';

  @override
  String get settingsLanVisibilityDescription =>
      'Yakındaki cihazların bu cihazı bulmasına izin verir.';

  @override
  String get settingsLanVisibilityKeywords =>
      'yerel ağ keşif bulma local network discovery';

  @override
  String get settingsAwayTitle => 'Evden uzakta';

  @override
  String get settingsAwayDescription =>
      'Farklı ağlardaki cihazları eşitleme yolları.';

  @override
  String get settingsAwayKeywords =>
      'uzakta internet uzak ağ aktarma bulut yönlendirici away internet remote network relay cloud router';

  @override
  String get settingsRelayTitle => 'Kendi aktarma sunucunuz';

  @override
  String get settingsRelayDescription =>
      'Çalıştırdığınız küçük bir sunucu. Adres veya bağlantı yapıştırın.';

  @override
  String get settingsRelayKeywords =>
      'aktarma sunucu uzak internet ağ relay server remote internet network websocket';

  @override
  String get settingsRelayPlaceholder => 'wss://relay.example.com';

  @override
  String get settingsRelayConnecting => 'Aktarma sunucusuna bağlanılıyor…';

  @override
  String get settingsRelayConnected => 'Aktarma sunucusuna bağlanıldı.';

  @override
  String get settingsRelayUnauthorized =>
      'Aktarma sunucusu erişim belirtecini reddetti.';

  @override
  String get settingsRelayUnreachable => 'Aktarma sunucusuna ulaşılamıyor.';

  @override
  String get settingsRelayTest => 'Test et';

  @override
  String get settingsRelayScan => 'QR kodu tara';

  @override
  String get settingsRelayTesting => 'Aktarma sunucusu test ediliyor…';

  @override
  String get settingsRelayWorks => 'Aktarma sunucusu çalışıyor.';

  @override
  String get settingsRelayInvalid =>
      'Bir wss:// adresi veya aktarma bağlantısı girin.';

  @override
  String get settingsRelayInsecure =>
      'Ağınız dışındaki sunucu için wss:// kullanın.';

  @override
  String get settingsRelayScanInvalid =>
      'Bu QR kodu bir aktarma bağlantısı değil.';

  @override
  String get settingsRelayScanUnavailable =>
      'Tarayıcı açılamıyor. Adresi yapıştırın.';

  @override
  String get settingsRelayOfferTitle =>
      'Diğer cihazınız bir aktarma sunucusu kullanıyor';

  @override
  String get settingsRelayLinkTitle => 'Aktarma sunucusu bulundu';

  @override
  String settingsRelayProposalMessage(String host) {
    return 'Bu cihazda eşitleme için $host kullanılsın mı?';
  }

  @override
  String get settingsRelayProposalUse => 'Sunucuyu kullan';

  @override
  String get settingsCloudModuleTitle => 'Bulut modülü';

  @override
  String get settingsCloudModuleDescription =>
      'Cihazlar çevrimdışıyken bile Supabase\'iniz üzerinden eşitler.';

  @override
  String get settingsCloudModuleKeywords =>
      'bulut supabase modül internet çevrimdışı cloud supabase module internet offline';

  @override
  String get settingsCloudModuleOpen => 'Modülleri aç';

  @override
  String get settingsPortMappingTitle => 'Yönlendirici port eşleme';

  @override
  String get settingsPortMappingDescription =>
      'Doğrudan eşitleme için yönlendiriciden (UPnP) kısa süreliğine port açmasını ister.';

  @override
  String get settingsPortMappingKeywords =>
      'yönlendirici port eşleme doğrudan router port mapping upnp nat forwarding direct';

  @override
  String get settingsExcludedAppsTitle => 'Hariç tutulan uygulamalar';

  @override
  String get settingsExcludedAppsSearchDescription =>
      'Hariç tutulan uygulamalardan otomatik yakalamayı atlayın.';

  @override
  String get settingsExcludedAppsKeywords =>
      'gizlilik uygulama tanımlayıcılar privacy app identifiers';

  @override
  String get settingsExcludedAppsDesktopDescription =>
      'Bu uygulamalardan otomatik yakalama yapılmaz.';

  @override
  String get settingsExcludedAppsAndroidDescription =>
      'Erişilebilirlik yakalaması bu uygulamaları atlar; diğer yöntemler duraklar.';

  @override
  String get settingsExcludedAppsUnsupportedDescription =>
      'macOS, Windows, Android ve Linux\'ta kullanılabilir.';

  @override
  String get settingsExcludedAppsAdd => 'Ekle';

  @override
  String get settingsExcludedAppsEmpty => 'Hariç tutulan uygulama yok.';

  @override
  String settingsExcludedAppsRemove(String app) {
    return '$app uygulamasını kaldır';
  }

  @override
  String get applicationPickerSearch => 'Uygulama ara';

  @override
  String get applicationPickerEmpty => 'Uygulama bulunamadı';

  @override
  String get settingsSkipSecretTitle => 'Gizli pano içeriğini atla';

  @override
  String get settingsSkipSecretDescription =>
      'Uygulamaların gizli olarak işaretlediği öğeleri kaydetme.';

  @override
  String get settingsSkipSecretKeywords =>
      'gizli parola hassas saklı sürpriz secret password sensitive concealed spoiler';

  @override
  String get settingsSecretUnlockTitle => 'Gizlileri görmek için doğrula';

  @override
  String get settingsSecretUnlockDescription =>
      'Gizli öğelerin parmak izi veya parola istediği zaman.';

  @override
  String get settingsSecretUnlockKeywords =>
      'gizli parola parmak izi biyometrik kilit açma doğrulama kilit secret password fingerprint touch id biometrics unlock verify lock';

  @override
  String get settingsSecretUnlockAlways => 'Her seferinde';

  @override
  String get settingsSecretUnlockSession => 'Oturum başına bir kez';

  @override
  String settingsSecretUnlockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dakika boyunca',
      one: '1 dakika boyunca',
    );
    return '$_temp0';
  }

  @override
  String get settingsSecretUnlockOneHour => '1 saat boyunca';

  @override
  String get settingsSecretUnlockNever => 'Asla';

  @override
  String get settingsAppLockTitle => 'Uygulama kilidi';

  @override
  String get settingsAppLockDescription =>
      'CopyPaste açılırken parmak izi veya parola istediği zaman.';

  @override
  String get settingsAppLockKeywords =>
      'uygulama kilit parola parmak izi biyometri aç koru app lock password fingerprint touch id windows hello biometrics open protect';

  @override
  String get settingsAppLockOff => 'Kapalı';

  @override
  String get settingsAppLockImmediately => 'Her seferinde';

  @override
  String settingsAppLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dakika sonra',
      one: '1 dakika sonra',
    );
    return '$_temp0';
  }

  @override
  String get settingsAppLockAfterOneHour => '1 saat sonra';

  @override
  String get settingsSkipTransientTitle => 'Geçici pano içeriğini atla';

  @override
  String get settingsSkipTransientDescription =>
      'Uygulamaların geçici olarak işaretlediği öğeleri kaydetme.';

  @override
  String get settingsSkipTransientKeywords =>
      'geçici kısa süreli gizlilik transient temporary privacy';

  @override
  String get settingsBlockScreenshotsTitle => 'Ekran görüntülerini engelle';

  @override
  String get settingsBlockScreenshotsDescription =>
      'CopyPaste\'in ekran görüntüsünün ve ekran kaydının alınmasını engeller.';

  @override
  String get settingsBlockScreenshotsUnsupported =>
      'Ekran görüntüsü engelleme bu platformda kullanılamıyor.';

  @override
  String get settingsBlockScreenshotsKeywords =>
      'gizlilik ekran yakalama koruma eşleme qr güvenlik kod privacy screen capture protection pairing qr security code';

  @override
  String get settingsNotifyOnCopyTitle => 'Kopyalamada bildirim';

  @override
  String get settingsNotifyOnCopyDescription =>
      'Arka planda yakalama sonrasında bildirim gösterir.';

  @override
  String get settingsNotificationPreviewTitle => 'Pano içeriğini göster';

  @override
  String get settingsNotificationPreviewDescription =>
      'Kopyalama bildirimlerine öğe önizlemesi ekler.';

  @override
  String get settingsNotificationPreviewKeywords =>
      'bildirim önizleme metin görüntü gizlilik notification preview text image privacy';

  @override
  String get settingsSoundOnCopyTitle => 'Kopyalamada ses';

  @override
  String get settingsSoundOnCopyDescription =>
      'Başarılı bir yakalamadan sonra platform geri bildirimini oynatır.';

  @override
  String get settingsVersionTitle => 'Sürüm';

  @override
  String get settingsVersionUnavailable => 'Kullanılamıyor';

  @override
  String get settingsUpdatesTitle => 'Uygulama güncellemeleri';

  @override
  String get settingsUpdatesSearchDescription =>
      'CopyPaste güncellemelerini denetleyin ve yükleyin.';

  @override
  String get settingsUpdatesKeywords =>
      'sürüm github yayın version github release';

  @override
  String get settingsUpdateChecking => 'Güncellemeler denetleniyor.';

  @override
  String get settingsUpdateUpToDate => 'CopyPaste güncel.';

  @override
  String settingsUpdateVersionUpToDate(String version) {
    return '$version sürümü güncel.';
  }

  @override
  String settingsUpdateVersion(String version) {
    return 'Sürüm $version';
  }

  @override
  String settingsUpdateAvailable(String available, String current) {
    return '$available sürümü kullanılabilir. Bu cihazda $current sürümü var.';
  }

  @override
  String settingsUpdateDownloading(String version, int percent) {
    return '$version sürümü indiriliyor · %$percent.';
  }

  @override
  String get settingsUpdatePreparingModules =>
      'Yüklü modül güncellemeleri hazırlanıyor.';

  @override
  String settingsUpdateInstalling(String version) {
    return '$version sürümü yükleniyor.';
  }

  @override
  String get settingsUpdateNeedsAttention =>
      'Uygulama güncellemeleri dikkat gerektiriyor.';

  @override
  String get settingsUpdateNowAction => 'Şimdi güncelle';

  @override
  String get settingsUpdateOpenReleaseAction => 'Sürüm sayfasını aç';

  @override
  String get settingsUpdateCheckingAction => 'Denetleniyor';

  @override
  String get settingsUpdateDownloadingAction => 'İndiriliyor';

  @override
  String get settingsUpdateInstallingAction => 'Yükleniyor';

  @override
  String get settingsUpdateRestartAction => 'CopyPaste\'i yeniden başlat';

  @override
  String get settingsUpdateCheckAgainAction => 'Yeniden denetle';

  @override
  String get settingsUpdateCheckAction => 'Şimdi denetle';

  @override
  String get settingsUpdateNoneTitle => 'Güncelleme yok';

  @override
  String get settingsUpdateAvailableTitle => 'Güncelleme mevcut';

  @override
  String get settingsUpdateUnavailableTitle => 'Güncelleme kullanılamıyor';

  @override
  String get settingsUpdateUnavailableMessage =>
      'Bu kurulum otomatik olarak güncellenemez.';

  @override
  String get settingsUpdateCheckFailedTitle =>
      'Güncelleme denetimi başarısız oldu';

  @override
  String get settingsQuickPasteSetupTitle => 'Quick Paste\'i kurun';

  @override
  String get settingsQuickPasteSetupMessage =>
      'İmzalı GNOME veya KDE yardımcısını etkinleştirin ve önceki uygulamaya dönmek için klavye denetimine izin verin.';

  @override
  String get settingsQuickPasteDesktopIntegration => 'Masaüstü entegrasyonu';

  @override
  String get settingsQuickPasteAllowKeyboard => 'Klavye denetimine izin ver';

  @override
  String get settingsQuickPasteCheckAgain => 'Yeniden denetle';

  @override
  String get settingsQuickPasteUnavailableTitle => 'Quick Paste kullanılamıyor';

  @override
  String get settingsQuickPasteUnavailableMessage =>
      'Bu cihaz Quick Paste penceresini sağlamıyor.';

  @override
  String get settingsQuickPasteShortcutTitle => 'Quick Paste\'i aç';

  @override
  String get settingsQuickPasteShortcutSearchDescription =>
      'Genel Quick Paste kısayolunu yapılandırın.';

  @override
  String get settingsQuickPasteShortcutKeywords =>
      'klavye kısayol tuşu keyboard hotkey';

  @override
  String get settingsQuickPasteShortcutDescription =>
      'CopyPaste arka planda çalışırken kullanılabilir.';

  @override
  String settingsQuickPasteRegisteredShortcut(String shortcut) {
    return 'Kayıtlı kısayol: $shortcut';
  }

  @override
  String get settingsAutoPasteTitle => 'Otomatik yapıştır';

  @override
  String get settingsAutoPasteSearchDescription =>
      'Seçilen öğeyi önceki uygulamaya yapıştırın.';

  @override
  String get settingsAutoPasteKeywords =>
      'erişilebilirlik otomatik accessibility automatic';

  @override
  String get settingsAutoPasteDescription =>
      'Bir öğe seçildiğinde önceki uygulamaya dönülür ve öğe yapıştırılır.';

  @override
  String get settingsMaskPasswordFieldsTitle =>
      'Parola alanlarında önizlemeleri gizle';

  @override
  String get settingsMaskPasswordFieldsDescription =>
      'Bir parola alanı odaktayken öğeler maskelenir.';

  @override
  String get settingsQuickPasteQueueTabTitle => 'Kuyruk sekmesi';

  @override
  String get settingsQuickPasteQueueTabDescription =>
      'Paste Queue\'yu Quick Paste\'te gösterir.';

  @override
  String get settingsQuickPastePlacementTitle => 'Açılma konumu';

  @override
  String get settingsQuickPastePlacementDescription =>
      'Quick Paste\'in açılacağı yer.';

  @override
  String get settingsQuickPastePlacementCaret => 'Metin imleci';

  @override
  String get settingsQuickPastePlacementPointer => 'Fare imleci';

  @override
  String get settingsQuickPastePlacementCenter => 'Ekranın ortası';

  @override
  String get settingsAccessibilityRequiredTitle =>
      'Erişilebilirlik izni gerekli';

  @override
  String get settingsAccessibilityRequiredMessage =>
      'İzin verilene kadar, seçilen öğe yapıştırılmadan yalnızca kopyalanır.';

  @override
  String get settingsQuickPasteAttentionTitle =>
      'Quick Paste dikkat gerektiriyor';

  @override
  String get settingsShortcutRecording => 'Kısayola basın…';

  @override
  String get settingsShortcutNotSet => 'Ayarlanmadı';

  @override
  String get settingsShortcutReset => 'Kısayolu sıfırla';

  @override
  String settingsRetentionDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
      one: '$count gün',
    );
    return '$_temp0';
  }

  @override
  String get devicesUnavailableTitle => 'Cihazlar kullanılamıyor';

  @override
  String get devicesNearbyTitle => 'Yakındaki cihazlar';

  @override
  String get devicesScan => 'Tara';

  @override
  String get devicesScanInvalidTitle => 'Yanlış QR kodu';

  @override
  String get devicesScanning => 'Taranıyor…';

  @override
  String get devicesNoneNearby => 'Yakında cihaz yok';

  @override
  String get devicesThisDevice => 'Bu cihaz';

  @override
  String get devicesTrusted => 'Güvenilir';

  @override
  String get devicesConnect => 'Eşle';

  @override
  String devicesCardPing(String ping) {
    return 'Ping: $ping';
  }

  @override
  String devicesCardPingStacked(String ping) {
    return 'Ping:\n$ping';
  }

  @override
  String get devicesRenameDialogTitle => 'Bu cihazı yeniden adlandır';

  @override
  String get devicesNamePlaceholder => 'Cihaz adı';

  @override
  String get devicesRenameFailed => 'Cihaz adı kaydedilemedi.';

  @override
  String get devicesActionFailedMessage => 'Cihaz işlemi tamamlanamadı.';

  @override
  String get devicesCloseDetails => 'Cihaz ayrıntılarını kapat';

  @override
  String get devicesDetailType => 'Cihaz türü';

  @override
  String get devicesDetailOperatingSystem => 'İşletim sistemi';

  @override
  String get devicesDetailModel => 'Model';

  @override
  String get devicesDetailAppVersion => 'CopyPaste sürümü';

  @override
  String get devicesDetailProtocolVersion => 'Protokol sürümü';

  @override
  String get devicesDetailStatus => 'Durum';

  @override
  String get devicesDetailPing => 'Ping';

  @override
  String get devicesDetailMeasured => 'Ölçülme zamanı';

  @override
  String get devicesDetailLastSeen => 'Son görülme';

  @override
  String get devicesDetailLanEndpoint => 'LAN uç noktası';

  @override
  String get devicesDetailDeviceId => 'Cihaz kimliği';

  @override
  String get devicesDetailPairingId => 'Eşleme kimliği';

  @override
  String get devicesDetailProfileProvenance => 'Profil kaynağı';

  @override
  String get devicesDetailProfileTrust => 'Profil güven düzeyi';

  @override
  String get devicesDetailProfileUpdated => 'Profil güncellenme zamanı';

  @override
  String get devicesDetailAdvanced => 'Gelişmiş';

  @override
  String get devicesValueUnavailable => 'Kullanılamıyor';

  @override
  String get devicesRenameDevice => 'Cihazı yeniden adlandır';

  @override
  String get devicesSyncNow => 'Şimdi senkronize et';

  @override
  String get devicesSyncTitle => 'Senkronizasyon';

  @override
  String get devicesSyncDescription => 'Kapatmak kayıtlı öğeleri korur.';

  @override
  String get devicesSyncThisDevice => 'Bu cihazı senkronize et';

  @override
  String get devicesSyncPeer => 'Bu cihazla senkronize et';

  @override
  String get devicesSyncPause => 'Otomatik senkronizasyonu duraklat';

  @override
  String get devicesSyncText => 'Metin';

  @override
  String get devicesSyncImages => 'Görseller';

  @override
  String get devicesSyncFiles => 'Dosyalar';

  @override
  String get devicesSyncAfterFirstSync =>
      'Ayarlar bu cihazla ilk senkronizasyondan sonra görünür.';

  @override
  String get devicesLocal => 'Yerel';

  @override
  String get devicesTrustAuthenticated => 'Kimliği doğrulandı';

  @override
  String get devicesTrustUnverified => 'Doğrulanmadı';

  @override
  String get devicesProvenanceSelfReported => 'Kendi bildirdiği';

  @override
  String get devicesProvenanceObserved => 'Gözlemlendi';

  @override
  String get devicesProvenanceMeasured => 'Ölçüldü';

  @override
  String get devicesConnectionOnline => 'Çevrimiçi';

  @override
  String get devicesConnectionOffline => 'Çevrimdışı';

  @override
  String get devicesConnectionVisible => 'Görünür';

  @override
  String get devicesConnectionNotSeen => 'Görülmedi';

  @override
  String get devicesConnectionUnknown => 'Bilinmiyor';

  @override
  String get devicesPingUnavailable => '— ms';

  @override
  String get devicesPingUnderOneMillisecond => '<1 ms';

  @override
  String devicesPingMilliseconds(int milliseconds) {
    return '$milliseconds ms';
  }

  @override
  String get devicesClassDesktop => 'Masaüstü';

  @override
  String get devicesClassLaptop => 'Dizüstü';

  @override
  String get devicesClassPhone => 'Telefon';

  @override
  String get devicesClassTablet => 'Tablet';

  @override
  String get devicesClassUnknown => 'Cihaz';

  @override
  String get devicesUnknownOs => 'Bilinmeyen işletim sistemi';

  @override
  String get devicesAddDevice => 'Cihaz ekle';

  @override
  String get devicesScanQr => 'QR tara';

  @override
  String get devicesEnterCode => 'Kod gir';

  @override
  String get devicesScannerUnavailableTitle => 'Tarayıcı kullanılamıyor';

  @override
  String get devicesActionFailedTitle => 'İşlem başarısız oldu';

  @override
  String get devicesRefreshFailedTitle => 'Cihazlar yenilenemedi';

  @override
  String get devicesNearbyPairingUnavailable =>
      'Yakındaki cihazla eşleme kullanılamıyor.';

  @override
  String get devicesNearbyPairingUnavailableUseAddDevice =>
      'Yakındaki cihazla eşleme kullanılamıyor. Eşleme kodu göstermek için Cihaz ekle\'yi kullanın.';

  @override
  String get pairingTitle => 'Eşleme';

  @override
  String get pairingPairDevice => 'Cihaz eşle';

  @override
  String get pairingScanQrCode => 'QR kodu tara';

  @override
  String get pairingEnterPairingCode => 'Eşleme kodunu gir';

  @override
  String get pairingConnectNearbyDevice => 'Yakındaki cihazı eşle';

  @override
  String get pairingSendingRequest => 'Eşleme isteği gönderiliyor…';

  @override
  String get pairingNearbyOpenAddDevice =>
      'Diğer cihazda “Cihaz ekle”yi açıp yeniden deneyin.';

  @override
  String get pairingCreatingInvitation => 'Eşleme daveti oluşturuluyor.';

  @override
  String get pairingCode => 'Eşleme kodu';

  @override
  String get pairingCodeHint => 'Diğer cihazda gösterilir.';

  @override
  String get pairingDeviceAddress => 'Cihaz adresi';

  @override
  String get pairingDeviceAddressHint =>
      'Diğer cihazda gösterilen host:port adresini kullanın.';

  @override
  String get pairingCheckDetailsTitle => 'Eşleme ayrıntılarını kontrol edin';

  @override
  String get pairingActionFailed => 'Eşleme işlemi başarısız oldu';

  @override
  String get pairingConnectingDevice => 'Cihaz eşleniyor…';

  @override
  String get pairingCameraPreviewPlaceholder =>
      'Kamera önizlemesi burada görünür.';

  @override
  String get pairingCodeIncomplete =>
      '8 karakterlik eşleme kodunun tamamını girin.';

  @override
  String get pairingAddressMissing =>
      'Cihazın host:port adresini girin veya Ayarlar\'da bir aktarma sunucusu yapılandırın.';

  @override
  String get pairingWaitingForOtherDevice => 'Diğer cihaz bekleniyor';

  @override
  String get pairingReplacesExisting =>
      'Zaten eşlenmiş. Kabul etmek eski eşlemenin yerini alır.';

  @override
  String get pairingInviteInstructions =>
      'Diğer cihazda Kod gir veya QR tara\'yı seçin.';

  @override
  String get pairingAddress => 'Adres';

  @override
  String get pairingVerificationCode => 'Doğrulama kodu';

  @override
  String get pairingVerificationCodeHint =>
      'Yalnızca bu kod her iki cihazda da aynıysa onaylayın.';

  @override
  String get pairingReject => 'Reddet';

  @override
  String get pairingConfirm => 'Onayla';

  @override
  String get pairingJoinDevice => 'Cihazı eşle';

  @override
  String get pairingStartScanner => 'Tarayıcıyı başlat';

  @override
  String get pairingStateHandshaking => 'Cihaz doğrulanıyor';

  @override
  String get pairingStateAwaitingConfirmation => 'Her iki cihazda da onaylayın';

  @override
  String get pairingStateConfirmed => 'Cihaz eşlendi';

  @override
  String get pairingStateRejected => 'Eşleme reddedildi';

  @override
  String get pairingStateCancelled => 'Eşleme iptal edildi';

  @override
  String get pairingStateTimedOut => 'Eşleme zaman aşımına uğradı';

  @override
  String get pairingStateFailed => 'Eşleme başarısız oldu';

  @override
  String get pairingHandshakingDescription =>
      'Cihazlar güvenli bir kanal kuruyor.';

  @override
  String get pairingConfirmedDescription =>
      'Alanınızdaki diğer cihazlar otomatik olarak bağlanır.';

  @override
  String get pairingNoDeviceAdded => 'Hiçbir cihaz eklenmedi.';

  @override
  String get pairingTimedOutDescription =>
      'Devam etmek için yeni bir eşleme denemesi başlatın.';

  @override
  String get pairingIdleDescription => 'Cihaz eklemek için eşlemeyi başlatın.';

  @override
  String get pairingClose => 'Eşlemeyi kapat';

  @override
  String get pairingProtectedWaitingDescription =>
      'Bu korumalı pencerede bir QR kodu gösterin, bir QR kodu tarayın veya eşleme kodu girin.';

  @override
  String pairingExpiresInSeconds(int seconds) {
    return '$seconds sn içinde sona erer';
  }

  @override
  String get pairingInvalidQr => 'Bir CopyPaste eşleme QR kodu tarayın.';

  @override
  String get pairingGoogleScannerUnavailable =>
      'Google tarayıcı kullanılamıyor. Bunun yerine eşleme kodunu girin.';

  @override
  String get pairingScannerCouldNotOpen =>
      'Tarayıcı açılamadı. Bunun yerine eşleme kodunu girin.';

  @override
  String get pairingSecurePresentationUnavailable =>
      'Güvenli eşleme görünümü kullanılamıyor.';

  @override
  String get pairingLocalNetworkDenied =>
      'Bu Wi-Fi üzerinden eşlemek için Yakındaki cihazlar\'a izin verin.';

  @override
  String get pairingVerificationCodeRequired =>
      'Önce doğrulama kodunu gösterip karşılaştırın.';

  @override
  String get syncStatusUnavailable => 'Senkronizasyon durumu kullanılamıyor';

  @override
  String get syncStatusOff => 'Senkronizasyon kapalı';

  @override
  String get syncStatusWaitingForSync => 'Senkronizasyon bekleniyor';

  @override
  String get syncStatusSyncing => 'Senkronize ediliyor';

  @override
  String get syncStatusUpToDate => 'Güncel';

  @override
  String get syncStatusInterrupted => 'Senkronizasyon yarıda kesildi';

  @override
  String get syncStatusPartiallySynchronized => 'Kısmen senkronize edildi';

  @override
  String get syncStatusRetrying => 'Tekrar deneniyor';

  @override
  String get syncStatusWaitingToSync => 'Senkronize edilmeyi bekliyor';

  @override
  String get syncStatusWaitingForDevice => 'Cihaz bekleniyor';

  @override
  String get syncStatusNoPairedDevices => 'Eşlenmiş cihaz yok';

  @override
  String get syncStatusDevicesOffline => 'Cihazlar çevrimdışı';

  @override
  String syncStatusWithActivityLogUnavailable(String status) {
    return '$status · etkinlik günlüğü kullanılamıyor';
  }

  @override
  String syncStatusOffWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Senkronizasyon kapalı · $count sorun',
      one: 'Senkronizasyon kapalı · $count sorun',
    );
    return '$_temp0';
  }

  @override
  String syncStatusWithOfflineDevices(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$status · $count çevrimdışı',
      one: '$status · $count çevrimdışı',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cihaz dikkat gerektiriyor',
      one: '$count cihaz dikkat gerektiriyor',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesOfflineWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cihazlar çevrimdışı · $count sorun',
      one: 'Cihazlar çevrimdışı · $count sorun',
    );
    return '$_temp0';
  }

  @override
  String get syncConnectionChecking => 'Bağlantı denetleniyor';

  @override
  String get syncConnectionUnknown => 'Bağlantı bilinmiyor';

  @override
  String get syncLogDeviceOffline => 'Cihaz çevrimdışı oldu.';

  @override
  String get syncLogConnectionRestored => 'Bağlantı yeniden kuruldu.';

  @override
  String get syncLogProblemDetected => 'Senkronizasyon sorunu algılandı.';

  @override
  String get syncLogProblemResolved => 'Senkronizasyon sorunu çözüldü.';

  @override
  String get syncLogFailed => 'Senkronizasyon başarısız oldu.';

  @override
  String get syncLogRecovered => 'Senkronizasyon yeniden sağlandı.';

  @override
  String syncLogClipsTransferred(int sent, int received) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent öğe',
      one: '$sent öğe',
    );
    String _temp1 = intl.Intl.pluralLogic(
      received,
      locale: localeName,
      other: '$received öğe',
      one: '$received öğe',
    );
    return 'Gönderilen: $_temp0 · Alınan: $_temp1';
  }

  @override
  String get syncIssueVersionMismatchTitle => 'Uyumsuz sürümler';

  @override
  String get syncIssueVersionMismatchMessage =>
      'CopyPaste\'i her iki cihazda da güncelleyin.';

  @override
  String get syncIssueConnectionLostTitle => 'Bağlantı kesildi';

  @override
  String get syncIssueConnectionLostMessage =>
      'Bağlantı, senkronizasyon bitmeden sona erdi.';

  @override
  String get syncIssueSecureChannelInterruptedTitle =>
      'Güvenli bağlantı kesildi';

  @override
  String get syncIssueSecureChannelInterruptedMessage =>
      'Şifreli bağlantı doğrulanamadı.';

  @override
  String get syncIssueTimedOutTitle => 'Cihaz yanıt vermedi';

  @override
  String get syncIssueTimedOutMessage => 'Cihaz zamanında yanıt vermedi.';

  @override
  String get syncIssueHistoryBusyTitle => 'Geçmiş meşgul';

  @override
  String get syncIssueHistoryBusyMessage =>
      'Geçmiş meşgul. Senkronizasyon otomatik olarak yeniden denenecek.';

  @override
  String get syncIssueResourcesUnavailableTitle => 'Kaynaklar kullanılamıyor';

  @override
  String get syncIssueResourcesUnavailableMessage =>
      'Bu cihaz senkronizasyon için kaynak ayıramadı.';

  @override
  String get syncIssueHistoryUnavailableTitle => 'Geçmiş kullanılamıyor';

  @override
  String get syncIssueHistoryUnavailableMessage =>
      'Bu cihazda geçmiş okunamadı veya kaydedilemedi.';

  @override
  String get syncIssueStorageFullTitle => 'Depolama alanı dolu';

  @override
  String get syncIssueStorageFullMessage =>
      'Senkronizasyona devam etmek için bu cihazda yer açın.';

  @override
  String get syncIssueStoragePermissionDeniedTitle =>
      'Depolama erişimi reddedildi';

  @override
  String get syncIssueStoragePermissionDeniedMessage =>
      'Bu cihazda CopyPaste\'in depolama erişimini geri verin.';

  @override
  String get syncIssueHistoryLockedTitle => 'Geçmiş kilitli';

  @override
  String get syncIssueHistoryLockedMessage =>
      'Devam etmek için bu cihazda güvenli depolamanın kilidini açın.';

  @override
  String get syncIssueHistoryCorruptTitle => 'Geçmiş bütünlük sorunu';

  @override
  String get syncIssueHistoryCorruptMessage =>
      'Geçmiş bu cihazda bütünlük denetiminden geçemedi.';

  @override
  String get syncIssueHistoryIncompatibleTitle =>
      'Geçmiş sürümü desteklenmiyor';

  @override
  String get syncIssueHistoryIncompatibleMessage =>
      'Bu geçmiş uyumlu bir CopyPaste sürümü gerektiriyor.';

  @override
  String get syncIssueLocalPayloadInvalidTitle => 'Geçmiş verileri açılamıyor';

  @override
  String get syncIssueLocalPayloadInvalidMessage =>
      'Kayıtlı pano verileri doğrulanamadı veya açılamadı.';

  @override
  String get syncIssueEncryptionUnavailableTitle => 'Şifreleme kullanılamıyor';

  @override
  String get syncIssueEncryptionUnavailableMessage =>
      'Güvenli depolama pano verilerini şifreleyemedi.';

  @override
  String get syncIssueMembershipUnavailableTitle =>
      'Cihaz grubu kullanılamıyor';

  @override
  String get syncIssueMembershipUnavailableMessage =>
      'Eşlenmiş cihaz grubu okunamadı veya kaydedilemedi.';

  @override
  String get syncIssueMembershipRejectedTitle => 'Cihaz grubu reddedildi';

  @override
  String get syncIssueMembershipRejectedMessage =>
      'Cihaz grubu güncellemesi doğrulanamadı.';

  @override
  String get syncIssueInvalidPeerDataTitle => 'Geçersiz veri alındı';

  @override
  String get syncIssueInvalidPeerDataMessage =>
      'Bu cihazdan gelen veriler doğrulanamadı.';

  @override
  String get syncIssueProtocolLimitTitle => 'Senkronizasyon sınırı aşıldı';

  @override
  String get syncIssueProtocolLimitMessage =>
      'Bu cihazdan gelen veriler senkronizasyon sınırlarını aşıyor.';

  @override
  String get syncIssueLocalProtocolErrorTitle =>
      'Senkronizasyon verisi hazırlanamadı';

  @override
  String get syncIssueLocalProtocolErrorMessage =>
      'Bu cihaz öğeleri senkronizasyon için hazırlayamadı.';

  @override
  String get syncIssueItemsTooLargeTitle => 'Öğeler boyut sınırını aşıyor';

  @override
  String get syncIssueItemsTooLargeMessage =>
      'Bu öğeler senkronizasyon boyut sınırını aşıyor.';

  @override
  String get syncIssueItemsUnavailableTitle => 'Bazı öğeler kullanılamıyor';

  @override
  String get syncIssueItemsUnavailableMessage =>
      'İstenen bazı öğeler gönderilmedi.';

  @override
  String get syncIssueItemsRejectedTitle => 'Bazı öğeler doğrulanamadı';

  @override
  String get syncIssueItemsRejectedMessage => 'Bazı öğeler doğrulanamadı.';

  @override
  String get syncIssueClockSkewTitle => 'Cihaz saatini kontrol edin';

  @override
  String get syncIssueClockSkewMessage =>
      'Bazı öğelerin tarihi ileride. İki cihazın saatini kontrol edin.';

  @override
  String get syncIssueMorePendingTitle => 'Bekleyen başka öğeler var';

  @override
  String get syncIssueMorePendingMessage => 'Sonraki grup bekleniyor.';

  @override
  String get syncIssueUnknownFailureTitle => 'Senkronizasyon yarıda kesildi';

  @override
  String get syncIssueUnknownFailureMessage =>
      'Senkronizasyon tamamlanmadı. Bir neden bildirilmedi.';

  @override
  String syncHeaderSemanticsLabel(String status) {
    return 'Senkronizasyon: $status';
  }

  @override
  String get syncDetailsTitle => 'Senkronizasyon';

  @override
  String get syncDetailsClose => 'Senkronizasyon ayrıntılarını kapat';

  @override
  String get syncNoPairedDevicesMessage =>
      'Pano geçmişini senkronize etmek için bir cihaz eşleyin.';

  @override
  String get syncActivityLogUnavailableTitle =>
      'Etkinlik günlüğü kullanılamıyor';

  @override
  String get syncActivityLogUnavailableMessage =>
      'Senkronizasyon etkinliği okunamadı veya kaydedilemedi.';

  @override
  String get syncDetailsDevicesHeading => 'Cihazlar';

  @override
  String get syncDetailsActivityHeading => 'Etkinlik';

  @override
  String get syncDetailsNoRecentProblems =>
      'Yakın zamanda senkronizasyon sorunu yok';

  @override
  String get syncDetailsUnknownPeer => 'Eşlenmiş cihaz';

  @override
  String get syncPeerConnection => 'Bağlantı';

  @override
  String get syncPeerLastCheckStarted => 'Son denetimin başlangıcı';

  @override
  String get syncPeerItemsOverSizeLimit => 'Boyut sınırını aşan öğeler';

  @override
  String syncPeerLastSeen(String time) {
    return 'Son görülme: $time';
  }

  @override
  String syncPeerLastSynced(String time) {
    return 'Son senkronizasyon: $time';
  }

  @override
  String get syncPeerLastSuccessfulSync => 'Son başarılı senkronizasyon';

  @override
  String get syncPeerConnectionDetails => 'Bağlantı ayrıntıları';

  @override
  String syncPeerConnectionDetailsFor(String device) {
    return '$device için bağlantı ayrıntıları';
  }

  @override
  String get historyKindText => 'Metin';

  @override
  String get historyKindLink => 'Bağlantı';

  @override
  String get historyKindEmail => 'E-posta';

  @override
  String get historyKindColor => 'Renk';

  @override
  String get historyKindPhone => 'Telefon';

  @override
  String get historyKindCode => 'Kod';

  @override
  String get historyKindPath => 'Yol';

  @override
  String get historyKindCredentials => 'Kimlik bilgileri';

  @override
  String get historyKindImage => 'Görüntü';

  @override
  String get historyKindFile => 'Dosya';

  @override
  String get historyKindOther => 'Diğer';

  @override
  String get historySortNewest => 'Önce en yeni';

  @override
  String get historySortOldest => 'Önce en eski';

  @override
  String get historySortRelevance => 'En iyi eşleşme';

  @override
  String get historyErrorUpdatesUnavailable =>
      'Geçmiş güncellemeleri geçici olarak kullanılamıyor.';

  @override
  String get historyErrorBulkDelete =>
      'Seçilen bazı öğeler silinemedi. Tekrar deneyin.';

  @override
  String get historyErrorBulkPin =>
      'Seçilen bazı öğelerin sabitlemesi güncellenemedi. Tekrar deneyin.';

  @override
  String get historyErrorRefresh => 'Geçmiş yenilenemedi. Tekrar deneyin.';

  @override
  String get historyErrorLoadMore => 'Daha fazla geçmiş yüklenemedi.';

  @override
  String get historyErrorLoadEarlier => 'Önceki geçmiş yüklenemedi.';

  @override
  String get historyErrorOpenClip => 'Bu öğe açılamadı.';

  @override
  String get historyErrorCopyPlainText => 'Düz metin kopyalanamadı.';

  @override
  String get historyErrorCopyClip => 'Bu öğe kopyalanamadı.';

  @override
  String get historyErrorCopyText => 'Bu metin kopyalanamadı.';

  @override
  String get historyErrorPrepareFile =>
      'Bu dosya indirilemedi. Kaynak cihazı kontrol edip tekrar deneyin.';

  @override
  String get historyErrorDownloadFile => 'Bu dosya indirilemedi.';

  @override
  String get historyErrorSelectFiles => 'Dosyalar seçilemedi. Tekrar deneyin.';

  @override
  String get historyErrorReadSelectedFile =>
      'Seçilen dosya okunamadı. Erişimi ve kullanılabilir depolama alanını kontrol edin.';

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
      other:
          '$total dosyadan $failed tanesi içe aktarılamadı. İlki: $name. $reason',
      one:
          '$total dosyadan $failed tanesi içe aktarılamadı. İlki: $name. $reason',
    );
    return '$_temp0';
  }

  @override
  String get historyErrorSecrecyUpdate => 'Gizli işareti güncellenemedi.';

  @override
  String get historyErrorPinUpdate => 'Sabitleme güncellenemedi.';

  @override
  String get historyErrorPinnedOrderSave =>
      'Sabitlenmiş öğelerin sırası kaydedilemedi. Tekrar deneyin.';

  @override
  String get historyErrorPinnedOrderRefresh =>
      'Sıra kaydedildi ancak geçmiş yenilenemedi.';

  @override
  String get historyErrorDeleteClip => 'Bu öğe silinemedi.';

  @override
  String get historyErrorDeleteAll => 'Geçmiş silinemedi.';

  @override
  String get historyErrorBulkDeleteFallback => 'Seçilen öğeler silinemedi.';

  @override
  String get historyOcrErrorUnavailable =>
      'OCR kullanılamıyor. Ayarlar\'da modülü kontrol edip tekrar deneyin.';

  @override
  String get historyOcrErrorStart => 'OCR başlatılamadı.';

  @override
  String get historyOcrErrorRecognize => 'Görüntüdeki metin tanınamadı.';

  @override
  String get historyOcrRecognizing => 'Görüntüdeki metin tanınıyor.';

  @override
  String get historyOcrFailedTitle => 'OCR başarısız oldu';

  @override
  String get historyOcrNoText => 'Metin bulunamadı';

  @override
  String get historyOcrTitle => 'Görüntüdeki metin';

  @override
  String get historyOcrCopyError => 'Metin kopyalanamadı. Tekrar deneyin.';

  @override
  String get historyTagsErrorLoad => 'Etiketler yüklenemedi. Tekrar deneyin.';

  @override
  String get historyTagsErrorSave =>
      'Etiket değişikliği kaydedilemedi. En fazla 64 karakterlik benzersiz bir ad kullanın (en fazla 500 etiket) ve sabitlenmiş öğeleri seçin.';

  @override
  String get historyTags => 'Etiketler';

  @override
  String get historyTagsUpdateErrorTitle => 'Etiketler güncellenemedi';

  @override
  String get historyTagsEmpty => 'Henüz etiket yok';

  @override
  String get historyTagRename => 'Yeniden adlandır';

  @override
  String get historyTagActions => 'Etiket işlemleri';

  @override
  String get historyTagNamePlaceholder => 'Etiket adı';

  @override
  String get historyCreateTag => 'Etiket oluştur';

  @override
  String get historySaveTag => 'Etiketi kaydet';

  @override
  String get historyTagsFilterAll => 'Tüm etiketler';

  @override
  String historyTagsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiket',
      one: '$count etiket',
    );
    return '$_temp0';
  }

  @override
  String historyTagsFilterTooltip(String selection) {
    return 'Etiketlere göre filtrele: $selection';
  }

  @override
  String get historyManageTags => 'Etiketleri yönet';

  @override
  String get historyTagsFilterSemantics =>
      'Sabitlenmiş öğeleri etiketlere göre filtrele';

  @override
  String get historyDownloadErrorCancelled => 'Dosya indirmesi iptal edildi.';

  @override
  String get historyDownloadErrorServiceUnavailable =>
      'İndirme hizmeti kullanılamıyor. CopyPaste\'i yeniden açıp tekrar deneyin.';

  @override
  String get historyDownloadErrorServiceTimeout =>
      'İndirme hizmeti bağlanmadı. Tekrar deneyin.';

  @override
  String get historyFileErrorAccess => 'Seçilen dosyaya erişilemedi.';

  @override
  String get historySpoilerRevealSemantics => 'Gizli içerik. Göster';

  @override
  String get historyActionFailedTitle => 'İşlem başarısız oldu';

  @override
  String get historyUnavailableTitle => 'Geçmiş kullanılamıyor';

  @override
  String get historyEmptyTitle => 'Henüz öğe yok';

  @override
  String get historyEmptyMessage => 'Kopyaladığınız her şey burada görünür.';

  @override
  String historyEmptyQuickPaste(String shortcut) {
    return 'Bir şey kopyalayın, yapıştırmak için $shortcut tuşlarına basın.';
  }

  @override
  String get historyEmptyAndroid =>
      'Bir şey kopyalayın veya CopyPaste ile paylaşın.';

  @override
  String historySearchNoMatchesTitle(String query) {
    return '“$query” ile eşleşen öğe yok';
  }

  @override
  String get historyFiltersNoMatchesTitle => 'Bu filtrelerle eşleşen öğe yok';

  @override
  String get historyClearSearch => 'Aramayı temizle';

  @override
  String get historyAttentionTitle => 'Geçmiş dikkat gerektiriyor';

  @override
  String get historyLoadMore => 'Daha fazla yükle';

  @override
  String get historySectionPinned => 'Sabitlenenler';

  @override
  String get historySectionSimilar => 'Benzer sonuçlar';

  @override
  String get historySearchSimilarBadge => 'Benzer';

  @override
  String get historySearchSimilarHint =>
      'Anlam veya yazım olarak benzer, metinle tam eşleşme değil';

  @override
  String historySearchNoExactMatches(String query) {
    return '“$query” için tam eşleşme yok. Benzer sonuçlar gösteriliyor.';
  }

  @override
  String historySearchActive(String query) {
    return 'Arama: $query';
  }

  @override
  String get historySectionToday => 'Bugün';

  @override
  String get historySectionYesterday => 'Dün';

  @override
  String historySkippedRowsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe atlandı',
      one: '$count öğe atlandı',
    );
    return '$_temp0';
  }

  @override
  String get historySkippedRowsMessage =>
      'Bazı öğeler okunamadı ve bu listede gösterilmiyor.';

  @override
  String get historySearch => 'Geçmişte ara';

  @override
  String get historySearchSuggestions => 'Arama önerileri';

  @override
  String get historySearchSuggestionRecent => 'Son';

  @override
  String get historySearchSuggestionTag => 'Etiket';

  @override
  String get historySearchSuggestionApp => 'Uygulama';

  @override
  String get historySearchSuggestionKind => 'Tür';

  @override
  String get historySearchSuggestionDevice => 'Cihaz';

  @override
  String get historySearchClearRecent => 'Son aramaları temizle';

  @override
  String get historyResetFilters => 'Filtreleri sıfırla';

  @override
  String get historyImportFiles => 'Dosyaları içe aktar';

  @override
  String get historySelectClips => 'Öğeleri seç';

  @override
  String get historyCloseSearch => 'Aramayı kapat';

  @override
  String get historyFilterAllClips => 'Tüm öğeler';

  @override
  String get historyFilterAllDevices => 'Tüm cihazlar';

  @override
  String get historyFilterAllApps => 'Tüm uygulamalar';

  @override
  String get historyPinClip => 'Öğeyi sabitle';

  @override
  String get historyUnpinClip => 'Öğenin sabitlemesini kaldır';

  @override
  String get historyReorderPinnedClip => 'Sabitlenmiş öğeyi yeniden sırala';

  @override
  String get historyReorderPinnedHint =>
      'Taşımak için sürükleyin. Alt + Yukarı veya Aşağı ok tuşu bir konum taşır.';

  @override
  String get historyClipUnavailable => 'Öğe kullanılamıyor';

  @override
  String historyClipKindSemantics(String kind) {
    return 'Öğe türü: $kind';
  }

  @override
  String get historyInspectorEmptyTitle => 'Bir öğe seçin';

  @override
  String get historyInspectorEmptyMessage =>
      'Tam içeriği ve işlemleri burada görünür.';

  @override
  String get historyNoPreview => 'Önizleme yok.';

  @override
  String get historyCloseClipDetails => 'Öğe ayrıntılarını kapat';

  @override
  String get historyCopyOptions => 'Kopyalama seçenekleri';

  @override
  String get historyCopyPlainText => 'Düz metin olarak kopyala';

  @override
  String get historyPinnedButton => 'Sabitlendi';

  @override
  String get historyAddSpoiler => 'Gizli olarak işaretle';

  @override
  String get historyRemoveSpoiler => 'Gizli işaretini kaldır';

  @override
  String get historyUpdateFailedTitle => 'Güncelleme başarısız oldu';

  @override
  String get historyRecognizeImageText => 'Görüntüdeki metni tanı';

  @override
  String get historyCopiedTitle => 'Kopyalandı';

  @override
  String get historyCopyFailedTitle => 'Kopyalama başarısız oldu';

  @override
  String get historyPlainTextCopied => 'Düz metin olarak.';

  @override
  String get historyDownloadedTitle => 'İndirildi';

  @override
  String get historyShare => 'Paylaş';

  @override
  String get historyErrorShareClip => 'Bu öğe paylaşılamadı.';

  @override
  String get historyErrorShareClips => 'Seçilen öğeler paylaşılamadı.';

  @override
  String get historyBulkShare => 'Seçilenleri paylaş';

  @override
  String get historyBulkShareFilesOnlyTitle => 'Yalnızca dosyalar paylaşıldı';

  @override
  String get historyBulkShareFilesOnly =>
      'Bu sistem metni dosyalarla birlikte paylaşamadığı için metin öğeleri dışarıda bırakıldı. Bunları ayrı paylaşın.';

  @override
  String get historyDownload => 'İndir';

  @override
  String get historyDownloading => 'İndiriliyor…';

  @override
  String historyDownloadingPercent(int percent) {
    return 'İndiriliyor: %$percent';
  }

  @override
  String historyDownloadProgressPercent(int percent) {
    return '%$percent';
  }

  @override
  String get historyDownloadCancelling => 'İptal ediliyor…';

  @override
  String get historyDownloadCancellingTooltip => 'İndirme iptal ediliyor';

  @override
  String historyDownloadingCancelTooltip(int percent) {
    return 'İndiriliyor: %$percent · İptal etmek için tıklayın';
  }

  @override
  String get historyDownloadFailedRetryTooltip =>
      'İndirme başarısız oldu. Tekrar denemek için tıklayın.';

  @override
  String historyCancelDownloadSemantics(int percent) {
    return 'İndirmeyi iptal et, %$percent tamamlandı';
  }

  @override
  String get historyRetryDownload => 'İndirmeyi tekrar dene';

  @override
  String get historyShowFile => 'Dosyayı göster';

  @override
  String get historyMetadataCaptured => 'Yakalanma zamanı';

  @override
  String get historyMetadataObservedApp => 'Kaynak uygulama';

  @override
  String get historyMetadataDevice => 'Cihaz';

  @override
  String get historyMetadataType => 'Tür';

  @override
  String get historyMetadataFormats => 'Biçimler';

  @override
  String get historyFormatLinks => 'Bağlantılar';

  @override
  String get historyMetadataPath => 'Yol';

  @override
  String get historyMetadataFile => 'Dosya';

  @override
  String get historyMetadataResolution => 'Çözünürlük';

  @override
  String get historyMetadataSize => 'Boyut';

  @override
  String get historyMetadataFiles => 'Dosyalar';

  @override
  String get historyMetadataSync => 'Senkronizasyon';

  @override
  String get historyMetadataTooLargeToSync => 'Çok büyük';

  @override
  String historyBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seçilen $count öğe silinsin mi?',
      one: 'Seçilen $count öğe silinsin mi?',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteClipTitle => 'Bu öğe silinsin mi?';

  @override
  String historyDeletedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe silindi',
      one: 'Öğe silindi',
    );
    return '$_temp0';
  }

  @override
  String get historyDeletePairedDevices =>
      'Eşlenmiş cihazlarınızdan da silinir.';

  @override
  String get historyBulkTagTooltip => 'Seçilen sabitlenmiş öğeleri etiketle';

  @override
  String get historyBulkExit => 'Seçimden çık';

  @override
  String get historyBulkSelectAll => 'Tümünü seç';

  @override
  String get historyBulkPin => 'Seçilenleri sabitle';

  @override
  String get historyBulkUnpin => 'Seçilenlerin sabitlemesini kaldır';

  @override
  String get historyBulkDelete => 'Seçilenleri sil';

  @override
  String historyBulkSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seçildi',
      one: '$count seçildi',
    );
    return '$_temp0';
  }

  @override
  String get historyDateFilter => 'Tarihe göre filtrele';

  @override
  String get historyDatePresetToday => 'Bugün';

  @override
  String get historyDatePresetYesterday => 'Dün';

  @override
  String historyDatePresetLastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Son $days gün',
      one: 'Son $days gün',
    );
    return '$_temp0';
  }

  @override
  String get historyDatePresetAllTime => 'Tüm zamanlar';

  @override
  String get appRuntimeStartFailed =>
      'CopyPaste arka plan hizmetini başlatamadı.';

  @override
  String get appRuntimeWaiting =>
      'CopyPaste korumalı geçmiş erişimini bekliyor.';

  @override
  String get appHistoryUnavailableTitle => 'Geçmiş kullanılamıyor';

  @override
  String get appDevicesUnavailableTitle => 'Cihazlar kullanılamıyor';

  @override
  String get appSettingsUnavailableTitle => 'Ayarlar kullanılamıyor';

  @override
  String get appQuit => 'CopyPaste\'ten çık';

  @override
  String get appWindowSetupTitle => 'Pencere kurulumu dikkat gerektiriyor';

  @override
  String get appOpenHistory => 'Geçmiş\'i aç';

  @override
  String get appDestinationHistory => 'Geçmiş';

  @override
  String get appDestinationDevices => 'Cihazlar';

  @override
  String get appDestinationSettings => 'Ayarlar';

  @override
  String get appActiveFilter => 'Etkin filtre';

  @override
  String get appActionFailed => 'İşlem başarısız oldu';

  @override
  String get sharedAndroidVersionRequired =>
      'Android 11 veya daha yeni bir sürüm gerekli';

  @override
  String get sharedUseAdbTab => 'Bu cihazda ADB sekmesini kullanın.';

  @override
  String get sharedOneTimeAccessApplied => 'Tek seferlik erişim uygulandı';

  @override
  String get sharedInstallShizuku => 'Shizuku\'yu yükle';

  @override
  String get sharedPairAndStartShizuku => 'Shizuku\'yu eşle ve başlat';

  @override
  String get sharedAllowCopyPaste => 'CopyPaste\'e izin ver';

  @override
  String get sharedShizukuNoLongerNeeded => 'Shizuku\'ya artık gerek yok.';

  @override
  String get sharedGetShizukuDescription =>
      'Shizuku tek seferlik erişimi uygular.';

  @override
  String get sharedShizukuWirelessDebugging =>
      'Shizuku\'da Kablosuz hata ayıklamayı kullanın, ardından buraya dönün.';

  @override
  String get sharedApproveInShizuku =>
      'Shizuku\'da CopyPaste\'i bir kez onaylayın.';

  @override
  String get sharedGetShizuku => 'Shizuku\'yu edin';

  @override
  String get sharedOpenShizuku => 'Shizuku\'yu aç';

  @override
  String get sharedRunOnComputer => 'Bilgisayarınızda çalıştırın';

  @override
  String get sharedCopyAllCommands => 'Tüm komutları kopyala';

  @override
  String get sharedEnableUsbDebugging =>
      'USB hata ayıklamayı etkinleştirin ve bu telefonu bağlayın.';

  @override
  String get sharedAllow => 'İzin ver';

  @override
  String get sharedApply => 'Uygula';

  @override
  String get sharedSetupCommandsCopyFailed =>
      'Kurulum komutları kopyalanamadı.';

  @override
  String get sharedShizukuOpenFailed => 'Shizuku açılamadı.';

  @override
  String sharedSizeBytes(String size) {
    return '$size B';
  }

  @override
  String get onboardingTitle => 'CopyPaste kurulumu';

  @override
  String get onboardingOptionalSetupTitle =>
      'İsteğe bağlı kurulum dikkat gerektiriyor';

  @override
  String get onboardingOpenSystemSettings => 'Ayarlar\'ı aç';

  @override
  String get onboardingSetupErrorTitle => 'Kurulum dikkat gerektiriyor';

  @override
  String onboardingStateReadFailed(String platform) {
    return 'CopyPaste, $platform kurulum durumunu okuyamadı.';
  }

  @override
  String get onboardingSaveProgressFailed =>
      'CopyPaste kurulum ilerlemesini kaydedemedi.';

  @override
  String get onboardingStartAtLogin => 'Girişte başlat';

  @override
  String get onboardingStartAtLoginSemantics => 'CopyPaste\'i girişte başlat';

  @override
  String get onboardingQuickPasteShortcutDescription => 'Her uygulamadan';

  @override
  String get onboardingTrustLine =>
      'Şifreli saklanır. Gizli içerik gizlenir. Uygulamaları Gizlilik\'te hariç tutun.';

  @override
  String get onboardingStartAtLoginDescription =>
      'Oturum açar açmaz kopyaladıklarınızı yakalar.';

  @override
  String get onboardingStartAtLoginEnableFailed =>
      'Girişte başlatma etkinleştirilemedi. Bu özellik olmadan devam edebilirsiniz.';

  @override
  String get onboardingStartAtLoginUpdateFailed =>
      'Girişte başlatma güncellenemedi. Bu özellik olmadan devam edebilirsiniz.';

  @override
  String get onboardingMacosTitle => 'Mac\'inizi ayarlayın';

  @override
  String get onboardingAccessibility => 'Erişilebilirlik';

  @override
  String get onboardingAutoPasteEnabled => 'Otomatik yapıştırma etkin';

  @override
  String get onboardingAutoPasteOptional =>
      'İsteğe bağlı. Kullandığınız uygulamaya yapıştırır.';

  @override
  String get sharedPasteAccessTitle => 'Diğer uygulamalardan yapıştırma';

  @override
  String get sharedPasteAccessAllowed =>
      'İzin verildi: CopyPaste her kopyayı kaydeder';

  @override
  String get sharedPasteAccessNotAsked => 'macOS sorarsa İzin ver\'i seçin';

  @override
  String get sharedPasteAccessAsk =>
      'macOS her kopyada sorar. CopyPaste\'i İzin ver olarak ayarlayın';

  @override
  String get sharedPasteAccessDenied =>
      'Kopyalar kaydedilmiyor. CopyPaste\'i İzin ver olarak ayarlayın';

  @override
  String get sharedPasteAccessOpenFailed =>
      'Gizlilik ve Güvenlik ayarları açılamadı.';

  @override
  String get onboardingMacosStartAtLoginUnavailable =>
      'Yüklü CopyPaste uygulamasında kullanılabilir.';

  @override
  String get onboardingLoginItemApprovalTitle => 'Giriş Öğesi onayı gerekli';

  @override
  String get onboardingLoginItemApprovalMessage =>
      'Sistem Ayarları\'nda CopyPaste\'e izin verin, ardından geri dönün.';

  @override
  String get onboardingMacosStateReadFailed =>
      'CopyPaste macOS kurulum durumunu okuyamadı.';

  @override
  String get onboardingMacosAccessibilityRequestFailed =>
      'Erişilebilirlik izni istenemedi.';

  @override
  String get onboardingMacosStateRefreshFailed =>
      'CopyPaste macOS kurulum durumunu yenileyemedi.';

  @override
  String get onboardingMacosAccessibilityRefreshFailed =>
      'Erişilebilirlik durumu yenilenemedi.';

  @override
  String get onboardingMacosLoginItemsOpenFailed =>
      'Giriş Öğeleri ayarları açılamadı.';

  @override
  String get onboardingMacosStartAtLoginApproval =>
      'Girişte başlatma için Sistem Ayarları\'nda onay gerekir.';

  @override
  String get onboardingMacosStartAtLoginDisableFailed =>
      'Girişte başlatma devre dışı bırakılamadı.';

  @override
  String get onboardingWindowsTitle => 'Bilgisayarınızı ayarlayın';

  @override
  String get onboardingWindowsStartAtLoginUnavailable =>
      'Bu kurulumda kullanılamıyor. Bu özellik olmadan devam edebilirsiniz.';

  @override
  String get onboardingTaskManagerDisabledTitle =>
      'Görev Yöneticisi\'nde devre dışı';

  @override
  String get onboardingTaskManagerDisabledMessage =>
      'Windows başlangıç uygulamalarında CopyPaste\'i etkinleştirin, ardından geri dönün.';

  @override
  String get onboardingWindowsTaskManagerDisabled =>
      'Girişte başlatma Görev Yöneticisi\'nde devre dışı bırakılmış. Daha sonra Windows Ayarları\'ndan etkinleştirebilirsiniz.';

  @override
  String get onboardingWindowsStartAtLoginUnavailableNotice =>
      'Girişte başlatma kullanılamıyor. Bu özellik olmadan devam edebilirsiniz.';

  @override
  String get onboardingWindowsStateReadFailed =>
      'CopyPaste Windows kurulum durumunu okuyamadı.';

  @override
  String get onboardingWindowsStartupSettingsFailed =>
      'Windows başlangıç ayarları açılamadı.';

  @override
  String get onboardingWindowsStartAtLoginChangeLater =>
      'Girişte başlatma güncellenemedi. Daha sonra Ayarlar\'dan değiştirebilirsiniz.';

  @override
  String get onboardingLinuxChecking =>
      'Linux masaüstü oturumunuz denetleniyor.';

  @override
  String get onboardingLinuxTitle => 'Linux masaüstünüzü ayarlayın';

  @override
  String get onboardingLinuxSubtitle =>
      'CopyPaste, pano kaynağını belirlemek ve Quick Paste için doğrulanmış masaüstü entegrasyonuna ihtiyaç duyar.';

  @override
  String get onboardingLinuxSession => 'Masaüstü oturumu';

  @override
  String get onboardingLinuxX11Detected => 'X11 oturumu algılandı.';

  @override
  String get onboardingLinuxWaylandDetected => 'Wayland oturumu algılandı.';

  @override
  String get onboardingLinuxSessionUnsupported =>
      'Desteklenen bir X11 veya Wayland masaüstü oturumu algılanmadı.';

  @override
  String get onboardingLinuxCapture => 'Pano yakalama';

  @override
  String get onboardingLinuxCaptureReady => 'Hazır.';

  @override
  String get onboardingLinuxCompanion => 'GNOME veya KDE yardımcısı';

  @override
  String get onboardingLinuxCompanionReady => 'Hazır.';

  @override
  String get onboardingLinuxCompanionCapturePaused =>
      'Pano yakalama, kaynak uygulama hariç tutmaları nedeniyle duraklatıldı. Sürdürmek için imzalı yardımcıyı etkinleştirin.';

  @override
  String get onboardingLinuxCompanionInstall =>
      'CopyPaste ile birlikte gelir. Açmak için kurulumu açın, ardından buraya dönün.';

  @override
  String get onboardingLinuxCompanionNextLogin =>
      'Etkinleştirildi. Oturumu kapatıp yeniden açın, ardından CopyPaste\'i tekrar açın.';

  @override
  String get onboardingLinuxOpenSetup => 'Kurulumu aç';

  @override
  String get onboardingLinuxKeyboardControl => 'Klavye denetimi';

  @override
  String get onboardingLinuxKeyboardAllowed => 'Quick Paste için izin verildi.';

  @override
  String get onboardingLinuxKeyboardUnsupported =>
      'Bu masaüstü oturumunda kullanılamıyor.';

  @override
  String get onboardingLinuxAllowKeyboard => 'Klavye denetimine izin ver';

  @override
  String get onboardingLinuxQuickPasteReady => 'Hazır.';

  @override
  String get onboardingLinuxQuickPastePending =>
      'Gerekli masaüstü entegrasyonu etkinleştikten sonra hazır olacak.';

  @override
  String get onboardingLinuxLinks => 'CopyPaste bağlantıları';

  @override
  String get onboardingLinuxLinksRegistered => 'Bu uygulamada açılır.';

  @override
  String get onboardingLinuxLinksUnregistered =>
      'Eşleme davetleri için CopyPaste bağlantılarını kaydedin.';

  @override
  String get onboardingLinuxRegisterLinks => 'Bağlantıları kaydet';

  @override
  String get onboardingLinuxScreenshotBlocking => 'Ekran görüntüsü engelleme';

  @override
  String get onboardingLinuxScreenshotBlockingUnavailable =>
      'Linux\'ta kullanılamıyor. Depolanmış veriler şifreli kalır.';

  @override
  String get onboardingLinuxCheckAgain => 'Yeniden denetle';

  @override
  String get onboardingLinuxStatusReadFailed =>
      'CopyPaste Linux entegrasyon durumunu okuyamadı.';

  @override
  String get onboardingLinuxSetupOpenFailed =>
      'Masaüstü entegrasyonu kurulamadı.';

  @override
  String get onboardingLinuxKeyboardDenied => 'Klavye denetimi izni verilmedi.';

  @override
  String get onboardingLinuxStartAtLoginFailed =>
      'Girişte başlatma güncellenemedi.';

  @override
  String get onboardingLinuxLinksFailed =>
      'CopyPaste bağlantıları kaydedilemedi.';

  @override
  String get onboardingLinuxStatusRefreshFailed =>
      'Linux entegrasyon durumu yenilenemedi.';

  @override
  String get onboardingLinuxX11ClipboardUnavailable =>
      'Bu X11 oturumunda pano erişimi kullanılamıyor.';

  @override
  String get onboardingLinuxSessionRequired =>
      'CopyPaste için X11 veya Wayland masaüstü oturumu gerekir.';

  @override
  String get onboardingAndroidFullCapture => 'Tam yakalama';

  @override
  String get onboardingAndroidBackgroundCapture => 'Arka plan yakalaması';

  @override
  String get onboardingAndroidFullCaptureDescription =>
      'Bir kez ayarlayın, ardından gerçek bir kopyalamayla doğrulayın.';

  @override
  String get onboardingAndroidLimitedCapture => 'Sınırlı yakalama';

  @override
  String get onboardingAndroidLimitedCaptureDescription =>
      'CopyPaste ile paylaşın veya kopyaladıktan sonra geri dönün.';

  @override
  String get onboardingAndroidNotification => 'Yakalama bildirimi';

  @override
  String get onboardingAndroidNotificationDescription =>
      'Yakalama çalışırken gerekli';

  @override
  String get onboardingAndroidBackgroundActivity => 'Arka plan etkinliği';

  @override
  String get onboardingAndroidBackgroundActivityDescription =>
      'Yakalama kaybını azaltmak için önerilir';

  @override
  String get onboardingAndroidOpen => 'Aç';

  @override
  String get onboardingAndroidApplyAccess => 'Yakalama erişimini uygula';

  @override
  String get onboardingAndroidApplyAccessDescription =>
      'Tek seferlik. Sonrasında Shizuku\'ya gerek kalmaz.';

  @override
  String get onboardingAndroidFullCaptureLater =>
      'Tam yakalamayı daha sonra ayarlayabilirsiniz.';

  @override
  String get onboardingAndroidCaptureWorking =>
      'Arka plan yakalaması çalışıyor';

  @override
  String get onboardingAndroidVerifyCopy => 'Gerçek bir kopyalamayı doğrulayın';

  @override
  String get onboardingAndroidCopyReached =>
      'Yeni bir öğe yerel Geçmiş\'inize ulaştı.';

  @override
  String get onboardingAndroidCopyInstruction =>
      'Başka bir uygulamada kopyalayın, ardından buraya dönün.';

  @override
  String get onboardingAndroidStartCapture => 'Yakalamayı başlat';

  @override
  String get onboardingAndroidStateReadFailed =>
      'CopyPaste Android kurulum durumunu okuyamadı.';

  @override
  String get onboardingAndroidStateRefreshFailed =>
      'Android yakalama durumu yenilenemedi.';

  @override
  String get onboardingAndroidMonitoringUnavailable =>
      'Android kurulum izleme kullanılamıyor.';

  @override
  String get onboardingAndroidIntakeFailed =>
      'Pano yakalama etkinleştirilemedi.';

  @override
  String get onboardingAndroidStopCaptureFailed =>
      'Arka plan yakalaması durdurulamadı.';

  @override
  String get onboardingAndroidBatterySettingsFailed =>
      'Pil ayarları açılamadı.';

  @override
  String get onboardingAndroidGrantsFailed =>
      'CopyPaste\'e Shizuku\'da izin verildi ancak yakalama erişimi uygulanamadı.';

  @override
  String get onboardingAndroidAllowInShizuku =>
      'Yakalama erişimini uygulamak için Shizuku\'da CopyPaste\'e izin verin.';

  @override
  String get onboardingAndroidGrantAccessFirst =>
      'Önce arka plan pano erişimi verin.';

  @override
  String get onboardingAndroidAllowNotificationsFirst =>
      'Arka plan yakalamasını başlatmadan önce bildirimlere izin verin.';

  @override
  String get onboardingAndroidStartCaptureFailed =>
      'Arka plan yakalaması başlatılamadı.';

  @override
  String get onboardingAndroidSetupOpenFailed =>
      'Android yakalama kurulumu açılamadı.';

  @override
  String get onboardingAndroidChoiceSaveFailed =>
      'Android kurulum seçimi kaydedilemedi.';

  @override
  String get modulesMarketplaceTab => 'Mağaza';

  @override
  String get modulesInstalledTab => 'Yüklü';

  @override
  String get modulesRefresh => 'Yenile';

  @override
  String get modulesInstallFromFile => 'Dosyadan yükle';

  @override
  String get modulesPackageFileType => 'CopyPaste modülü';

  @override
  String get modulesSearchPlaceholder => 'Modüllerde ara';

  @override
  String get modulesOperationFailed => 'Modül işlemi başarısız oldu';

  @override
  String get modulesUnavailableTitle => 'Modüller kullanılamıyor';

  @override
  String get modulesNoneInstalled => 'Yüklü modül yok';

  @override
  String get modulesNoMatches => 'Eşleşen modül yok';

  @override
  String get modulesChooseFromMarketplace => 'Mağazadan bir modül seçin.';

  @override
  String get modulesTryDifferentSearch => 'Farklı bir arama deneyin.';

  @override
  String get modulesMarketplaceUnavailableTitle => 'Mağaza kullanılamıyor';

  @override
  String get modulesNoneAvailable => 'Kullanılabilir modül yok';

  @override
  String get modulesNoneAvailableMessage =>
      'Modüller yayımlandığında burada görünür.';

  @override
  String modulesEnableModule(String module) {
    return '$module modülünü etkinleştir';
  }

  @override
  String get modulesInstall => 'Yükle';

  @override
  String modulesUpdateTo(String version) {
    return '$version sürümüne güncelle';
  }

  @override
  String get modulesRemoveModule => 'Modülü kaldır';

  @override
  String get modulesModuleSettings => 'Modül ayarları';

  @override
  String modulesSettingsTitle(String module) {
    return '$module ayarları';
  }

  @override
  String get modulesDownloadingModel => 'Dil modeli indiriliyor…';

  @override
  String get modulesRun => 'Çalıştır';

  @override
  String modulesRemoveTitle(String module) {
    return '$module kaldırılsın mı?';
  }

  @override
  String get modulesRemoveMessage => 'Modül ve yerel ayarları kaldırılacak.';

  @override
  String get modulesRemove => 'Kaldır';

  @override
  String get modulesRemoveFailed => 'Modül kaldırılamadı.';

  @override
  String get modulesCloseSettings => 'Modül ayarlarını kapat';

  @override
  String get modulesRemoved => 'Modül kaldırıldı';

  @override
  String get modulesNoSettingsTitle => 'Ek ayar yok';

  @override
  String get modulesSetUpSmsAccess => 'SMS erişimini ayarla';

  @override
  String get modulesRestartApp => 'CopyPaste\'i yeniden başlat';

  @override
  String get modulesSmsAccessTitle => 'SMS erişimi';

  @override
  String get modulesCloseSmsAccess => 'SMS erişimini kapat';

  @override
  String get modulesSmsReady =>
      'Erişim hazır. Yeni kodları kopyalamaya başlamak için SMS kodları modülünü etkinleştirin.';

  @override
  String get modulesSmsAllowAccess =>
      'Yeni SMS mesajlarındaki kodları kopyalamak için erişime izin verin.';

  @override
  String get modulesSmsNotification => 'SMS bildirimi';

  @override
  String get modulesSmsNotificationDescription =>
      'SMS kodları modülü çalışırken gerekli';

  @override
  String get modulesSmsConsent => 'Kod başına bir dokunuş';

  @override
  String get modulesSmsConsentDescription =>
      'Hızlı Ayarlar\'da SMS kodu\'na dokunun, ardından İzin ver';

  @override
  String get modulesSmsConsentListening => 'Sonraki kod 5 dakika bekleniyor';

  @override
  String get modulesSmsConsentUnavailable =>
      'Google Play Hizmetleri gerekir. CopyPaste SMS\'i kullanın.';

  @override
  String get modulesSmsWaitForCode => 'Kod bekle';

  @override
  String get modulesSmsConsentFailed => 'Kod beklemeye başlanamadı.';

  @override
  String get modulesSmsAutomaticOptional =>
      'İsteğe bağlı: her kodu dokunmadan kopyala';

  @override
  String get modulesSmsApp => 'CopyPaste SMS';

  @override
  String get modulesSmsAppDescription => 'SMS okuyan tek ayrı uygulama';

  @override
  String get modulesSmsApplyAccess => 'SMS erişimini uygula';

  @override
  String get modulesSmsApplyAccessDescription => 'Yalnızca bir kez gerekir.';

  @override
  String get modulesSmsSetupFailed => 'SMS kurulumu başarısız oldu';

  @override
  String get modulesFileSelectionFailed => 'Dosya seçimi başarısız oldu';

  @override
  String get modulesChooseFile => 'Dosya seç';

  @override
  String modulesModelReady(String model) {
    return '$model modeli hazır';
  }

  @override
  String modulesModelDownload(String model, String size) {
    return '$model modeli · $size MiB indirme';
  }

  @override
  String get modulesPlatformsUnknown => 'Platformlar: Bilinmiyor';

  @override
  String modulesPlatforms(String platforms) {
    return 'Platformlar: $platforms';
  }

  @override
  String get modulesCatalogSignatureInvalid =>
      'Modül kataloğunun imzası geçersiz.';

  @override
  String get modulesCatalogOutdated => 'Modül kataloğu güncel değil.';

  @override
  String get modulesMarketplaceConnectFailed =>
      'Modül mağazasına bağlanılamadı.';

  @override
  String get modulesMarketplaceTimeout => 'Modül mağazası yanıt vermedi.';

  @override
  String get modulesIncompatible => 'Bu modül bu cihazla uyumlu değil.';

  @override
  String get modulesPackageSizeInvalid => 'Modül paketinin boyutu geçersiz.';

  @override
  String get modulesDownloadInterrupted => 'Modül indirmesi yarıda kesildi.';

  @override
  String get modulesDownloadTimeout => 'Modül indirmesi yanıt vermedi.';

  @override
  String get modulesPackageUrlUntrusted =>
      'Modül paketinin URL\'si güvenilir değil.';

  @override
  String get modulesDownloadLeftGithub =>
      'Modül indirmesi GitHub dışına yönlendirildi.';

  @override
  String get modulesDownloadTooManyRedirects =>
      'Modül indirmesi çok fazla yönlendirme kullandı.';

  @override
  String get modulesDownloadTooLarge => 'Modül indirmesi çok büyük.';

  @override
  String get modulesPackageIntegrityFailed =>
      'Modül paketi bütünlük denetiminden geçemedi.';

  @override
  String get modulesDownloadUnavailable =>
      'Bu modül indirmesi şu anda kullanılamıyor.';

  @override
  String get modulesMarketplaceUnavailableRetry =>
      'Modül mağazası kullanılamıyor. Tekrar deneyin.';

  @override
  String get modulesCatalogInvalid => 'Modül kataloğu geçersiz.';

  @override
  String get modulesThisSystem => 'bu sistem';

  @override
  String modulesSystemRequirement(String system, String version) {
    return '$system $version veya üstü';
  }

  @override
  String get modulesNotAvailableForDevice => 'Bu cihaz için kullanılamıyor.';

  @override
  String get modulesAppVersionUnverified =>
      'Yüklü CopyPaste sürümü doğrulanamadı.';

  @override
  String modulesAppVersionUnsupported(String version) {
    return 'Bu modül CopyPaste $version sürümünü desteklemiyor.';
  }

  @override
  String modulesRequires(String requirement) {
    return '$requirement gerekir.';
  }

  @override
  String get modulesSmsSetupRequired =>
      'Bu modülü etkinleştirmeden önce SMS erişimini ayarlayın.';

  @override
  String get modulesSmsMonitoringStillEnabled =>
      'SMS izleme başlatılamadı. Modül hâlâ etkin; yeniden denemek için modülü tekrar devre dışı bırakın.';

  @override
  String get modulesSmsMonitoringDisabled =>
      'SMS izleme başlatılamadı. Modül devre dışı bırakıldı.';

  @override
  String get modulesSmsMonitoringUnconfirmed =>
      'SMS izleme başlatılamadı. Modülün etkin olup olmadığı doğrulanamadı.';

  @override
  String get modulesSmsMonitoringFailed => 'SMS izleme başlatılamadı.';

  @override
  String get modulesSmsAndroidOnly =>
      'SMS erişimi yalnızca Android\'de kullanılabilir.';

  @override
  String get modulesSmsMonitoringNeedsSetup =>
      'SMS izlemenin ayarlanması gerekiyor.';

  @override
  String get modulesSmsMonitoringUnavailable => 'SMS izleme denetlenemedi.';

  @override
  String get modulesOperationIncomplete => 'Modül işlemi tamamlanamadı.';

  @override
  String get modulesUnsupportedEvent =>
      'Modül desteklenmeyen bir olay kullanıyor.';

  @override
  String get modulesUnsupportedResult =>
      'Modül desteklenmeyen bir sonuç döndürdü.';

  @override
  String get modulesUnsupportedField =>
      'Modül desteklenmeyen bir alan kullanıyor.';

  @override
  String get modulesResponseInvalid => 'Modül yanıtı geçersiz.';

  @override
  String get modulesFileSelectionUnavailable => 'Burada kullanılamıyor.';

  @override
  String modulesFileNotAccepted(String field) {
    return '$field alanı için bu dosya kabul edilmiyor.';
  }

  @override
  String get modulesSmsVerifyFailed => 'SMS erişimi doğrulanamadı.';

  @override
  String get modulesSmsAllowNotifications =>
      'SMS kodları modülünün arka planda etkin kalması için bildirimlere izin verin.';

  @override
  String get modulesSmsNotGranted => 'SMS erişimi verilmedi.';

  @override
  String get modulesSmsConfigureFailed => 'SMS erişimi yapılandırılamadı.';

  @override
  String get onboardingLinuxContinueBasic => 'Temel yakalamayla devam et';

  @override
  String get onboardingLinuxCompanionOptional =>
      'İsteğe bağlı. Quick Paste ve kaynak uygulama hariç tutmaları için gerekir.';

  @override
  String get onboardingLinuxKeyboardOptional =>
      'İsteğe bağlı. Quick Paste\'in önceki uygulamaya dönebilmesi için gerekir.';

  @override
  String get onboardingLinuxWaylandClipboardUnavailable =>
      'Bu Wayland oturumunda pano erişimi kullanılamıyor. İmzalı GNOME veya KDE yardımcısını etkinleştirin, ardından yeniden denetleyin.';

  @override
  String get sharedLinuxCaptureWaylandUnreachable =>
      'Wayland ekranına ulaşılamıyor. CopyPaste\'i yeniden başlatın.';

  @override
  String get sharedLinuxCaptureXwaylandOnly =>
      'Yalnızca XWayland\'e ulaşılabiliyor. CopyPaste\'i masaüstünden başlatın.';

  @override
  String get sharedLinuxCaptureDataControlMissing =>
      'Bu birleştirici pano erişimini engelliyor. Bir X11 oturumu kullanın.';

  @override
  String get sharedLinuxCaptureCompanionRequired =>
      'Yakalama için masaüstü yardımcısı gerekiyor. Kurulumu açın; yakalama başlamazsa oturumu kapatıp yeniden açın.';

  @override
  String get sharedLinuxCaptureCompanionOutdated =>
      'Masaüstü yardımcısı eski. Güncellemek için kurulumu açın, ardından oturumu kapatıp yeniden açın.';

  @override
  String get sharedLinuxCaptureNoSeat =>
      'Birleştirici giriş koltuğu bildirmiyor. Oturumu kapatıp yeniden açın.';

  @override
  String get sharedLinuxCaptureSandboxed =>
      'Korumalı alan panoyu gizliyor. deb paketini veya AppImage\'ı yükleyin.';

  @override
  String get sharedLinuxCaptureX11Unreachable =>
      'X11 ekranı açılamıyor. CopyPaste\'i yeniden başlatın.';

  @override
  String get sharedLinuxCaptureXfixesMissing =>
      'X sunucusunda XFixes 2 yok. Güncelleyin veya Wayland kullanın.';

  @override
  String get sharedLinuxCaptureReconnecting =>
      'Pano bağlantısı koptu. Yeniden bağlanılıyor…';

  @override
  String get sharedLinuxCaptureBasic =>
      'Temel yakalama açık. Kopyalar, kaynak uygulamaları olmadan kaydedilir.';

  @override
  String get sharedLinuxCaptureExclusionsUnsupported =>
      'Bu masaüstü kaynak uygulamaları bildirmediği için pano yakalama, kaynak uygulama hariç tutmaları nedeniyle duraklatıldı. Sürdürmek için hariç tutulan uygulamaları kaldırın.';

  @override
  String get sharedLinuxCaptureGnomeUnsupported =>
      'CopyPaste bu GNOME sürümünü henüz desteklemiyor, bu yüzden pano yakalama ve Quick Paste burada çalışmıyor. CopyPaste güncellemesi olup olmadığını kontrol edin.';

  @override
  String get sharedLinuxCaptureUnavailable =>
      'Pano yakalama kullanılamıyor. Yeniden denetleyin.';

  @override
  String get historyMoreActions => 'Diğer işlemler';

  @override
  String get historyTagsAction => 'Etiketler…';

  @override
  String deviceAuthReasonUnlockSecrets(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'gizli öğelerin kilidini açmaya',
      'other': 'Gizli öğelerin kilidini aç',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonCopySecret(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'gizli bir öğeyi kopyalamaya',
      'other': 'Gizli öğeyi kopyala',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonUnlockApp(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'CopyPaste kilidini açmaya',
      'other': 'CopyPaste kilidini aç',
    });
    return '$_temp0';
  }

  @override
  String get appLockTitle => 'CopyPaste kilitli';

  @override
  String get appLockMessage => 'Geçmişi görmek için kilidi açın.';

  @override
  String get appLockUnlock => 'Kilidi aç';

  @override
  String get commonOn => 'Açık';

  @override
  String get commonOff => 'Kapalı';

  @override
  String get settingsQuickPasteStartFailed =>
      'Quick Paste başlatılamadı, bu yüzden kısayolu çalışmıyor.';

  @override
  String settingsQuickPasteShortcutInUse(String shortcut) {
    return '$shortcut başka bir uygulama tarafından kullanılıyor. Başka bir kısayol seçin.';
  }

  @override
  String get devicesEmptyTitle => 'Henüz eşlenmiş başka cihaz yok';

  @override
  String get devicesEmptyMessage =>
      'Geçmişi eşitlemek için aynı ağdaki bir cihazı eşleyin.';

  @override
  String get pairingStateNotCompleted => 'Eşleme tamamlanmadı';

  @override
  String get pairingStepInvite => 'Davet';

  @override
  String get pairingStepScan => 'Tarama';

  @override
  String get pairingStepCode => 'Kod';

  @override
  String get pairingStepRequest => 'İstek';

  @override
  String get pairingStepConnect => 'Bağlantı';

  @override
  String get pairingStepConfirm => 'Onay';

  @override
  String get pairingStepPaired => 'Eşlendi';

  @override
  String get pairingOtherDevice => 'Diğer cihaz';

  @override
  String get pairingDecisionNotConfirmed => 'Henüz onaylanmadı';

  @override
  String get pairingDecisionSending => 'Kararınız gönderiliyor…';

  @override
  String get pairingDecisionConfirmed => 'Onaylandı';

  @override
  String get pairingDecisionRejected => 'Reddedildi';

  @override
  String get pairingDecisionWaiting => 'Onay bekleniyor';

  @override
  String get pairingDecisionUnknown => 'Yanıt bilinmiyor';

  @override
  String get pairingCodeNotAccepted =>
      'Kod kabul edilmedi. Süresi dolmuş olabilir; diğer cihazı kontrol edin.';

  @override
  String get pairingDecisionAfterLocalConfirm =>
      'Onayladıktan sonra gösterilir';

  @override
  String syncHeaderDeviceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cihaz',
      one: '$count cihaz',
    );
    return '$_temp0';
  }

  @override
  String historyClipLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count satır',
      one: '$count satır',
    );
    return '$_temp0';
  }

  @override
  String get appNavigationLabel => 'Ana gezinme';

  @override
  String sharedStepCounter(int step, int count) {
    return 'Adım $step/$count';
  }

  @override
  String sharedStepSemantics(int step, int count, String name) {
    return 'Adım $step/$count: $name';
  }

  @override
  String get modulesPhaseDownload => 'İndirme';

  @override
  String get modulesPhaseInstall => 'Yükleme';

  @override
  String modulesInstallingModule(String module) {
    return '$module yükleniyor';
  }

  @override
  String modulesUpdatingModule(String module) {
    return '$module güncelleniyor';
  }

  @override
  String get commonDismiss => 'Kapat';

  @override
  String get settingsRetentionConfirmTitle => 'Eski geçmiş kaldırılsın mı?';

  @override
  String settingsRetentionConfirmMessage(String limit) {
    return 'Yeni sınır: $limit. Sabitlenmemiş eski öğeler kalıcı olarak silinir.';
  }

  @override
  String get settingsStorageQuotaConfirmTitle =>
      'Depolama kotası azaltılsın mı?';

  @override
  String settingsStorageQuotaConfirmMessage(String size) {
    return 'Yeni kota: $size. Kotayı aşan en eski sabitlenmemiş öğeler kalıcı olarak silinir.';
  }

  @override
  String get settingsHistoryLimitConfirmTitle => 'Öğe sınırı düşürülsün mü?';

  @override
  String settingsHistoryLimitConfirmMessage(String limit) {
    return 'Yeni sınır: $limit. Sınırı aşan en eski sabitlenmemiş öğeler kalıcı olarak silinir.';
  }

  @override
  String get settingsLimitConfirmAction => 'Sınırı uygula';

  @override
  String get settingsHideEverywhereTitle => 'CopyPaste tamamen gizlensin mi?';

  @override
  String get settingsHideEverywhereMessage =>
      'İkisi de kapalıyken simge olmaz. Açmak için CopyPaste’i yeniden başlatın.';

  @override
  String settingsHideEverywhereShortcutMessage(String shortcut) {
    return 'İkisi de kapalıyken simge olmaz. Açmak için $shortcut tuşlarına basın veya CopyPaste’i yeniden başlatın.';
  }

  @override
  String get settingsHideEverywhereAction => 'Gizle';

  @override
  String get settingsExportDoneTitle => 'Metin geçmişi dışa aktarıldı';

  @override
  String get settingsBackupDoneTitle => 'Yedek oluşturuldu';

  @override
  String get settingsRestoreDoneTitle => 'Geçmiş geri yüklendi';

  @override
  String get historyImportDoneTitle => 'Geçmiş içe aktarıldı';

  @override
  String get historyImportCancelledTitle => 'İçe aktarma durduruldu';

  @override
  String get historyImportCancelledMessage =>
      'Şimdiye kadar eklenen öğeler geçmişte kalır.';

  @override
  String settingsExportedTextClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count metin öğesi',
      one: '$count metin öğesi',
    );
    return '$_temp0';
  }

  @override
  String settingsExportUnreadableClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe okunamadı',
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
      other: '$countString öğe içe aktarıldı',
      one: '$countString öğe içe aktarıldı',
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
      other: '$countString yinelenen öğe atlandı',
      one: '$countString yinelenen öğe atlandı',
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
      other: '$countString öğe atlandı',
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
    return '$quota alanın $used kadarı kullanılıyor';
  }

  @override
  String storageUsageNoQuota(String used) {
    return '$used kullanılıyor';
  }

  @override
  String get storageUsageOverQuota => 'Kota aşıldı';

  @override
  String storageUsageOldestClip(String date) {
    return 'En eski öğe: $date';
  }

  @override
  String storageUsageDetail(String usage, String detail) {
    return '$usage · $detail';
  }

  @override
  String settingsStorageQuotaConfirmRemovesMessage(String size, String used) {
    return 'Yeni kota: $size. $used kullanılıyor, bu yüzden en eski sabitlenmemiş öğeler kalıcı olarak silinir.';
  }

  @override
  String historySectionClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe',
      one: '$count öğe',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenApp => 'CopyPaste\'i aç';

  @override
  String get trayOpenQuickPaste => 'Quick Paste\'i aç';

  @override
  String trayOpenQuickPasteWithShortcut(String shortcut) {
    return 'Quick Paste\'i aç ($shortcut)';
  }

  @override
  String get trayRecent => 'Son kullanılanlar';

  @override
  String get trayRecentLoading => 'Yükleniyor…';

  @override
  String get trayRecentFailed => 'Kliplar yüklenemedi';

  @override
  String get trayRecentEmpty => 'Henüz klip yok';

  @override
  String trayRecentHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count son klip gizlendi',
    );
    return '$_temp0';
  }

  @override
  String get trayRecentSecret => 'Gizli';

  @override
  String get trayCopyLatestFromOtherDevice =>
      'Diğer cihazdaki en son klibi kopyala';

  @override
  String get trayCaptureNow => 'Şimdi yakala';

  @override
  String trayPausedUntil(String time) {
    return '$time saatine kadar duraklatıldı';
  }

  @override
  String get trayPauseFor => 'Şu süreyle duraklat…';

  @override
  String get trayPauseFor15Minutes => '15 dakika';

  @override
  String get trayPauseForOneHour => '1 saat';

  @override
  String get trayPauseUntilResumed => 'Ben sürdürene kadar';

  @override
  String trayPasteQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paste Queue: $count öğe',
    );
    return '$_temp0';
  }

  @override
  String trayPasteQueueCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Toplanıyor: $count öğe',
    );
    return '$_temp0';
  }

  @override
  String trayRecentlySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Son atlananlar ($count)',
      one: 'Son atlanan ($count)',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenContentRules => 'İçerik kurallarını aç';

  @override
  String get trayRecentSettingsTitle => 'Menü çubuğu ve tepsi';

  @override
  String get trayRecentSettingsDescription =>
      'Menü çubuğu veya tepsi menüsünün Son kullanılanlar altında gösterdikleri.';

  @override
  String get trayRecentCountTitle => 'Son kliplar';

  @override
  String get trayRecentCountDescription =>
      'Menünün gösterdiği en yeni klip sayısı.';

  @override
  String get trayRecentPreviewTitle => 'Son klip önizlemeleri';

  @override
  String get trayRecentPreviewDescription =>
      'Menünün gösterdiği klip metni miktarı.';

  @override
  String get trayRecentPreviewFull => 'Tam önizleme';

  @override
  String get trayRecentPreviewTitles => 'Yalnızca tür ve kaynak';

  @override
  String get trayRecentPreviewHidden => 'Gizli';

  @override
  String get trayRecentSettingsKeywords =>
      'tepsi menü çubuğu son önizleme gizlilik sayı';

  @override
  String get transformsPaletteTitle => 'Metni dönüştür';

  @override
  String get transformsFilterPlaceholder => 'Dönüşümleri filtrele';

  @override
  String get transformsNoMatches => 'Eşleşen dönüşüm yok';

  @override
  String get transformsGroupResults => 'Sonuçlar';

  @override
  String get transformsGroupSuggested => 'Önerilen';

  @override
  String get transformsGroupRecent => 'Son kullanılan';

  @override
  String get transformsGroupFavorites => 'Favoriler';

  @override
  String get transformsGroupPipelines => 'İşlem hatları';

  @override
  String get transformsCategoryStructure => 'JSON, YAML, CSV ve XML';

  @override
  String get transformsCategoryEncode => 'Kodla ve çöz';

  @override
  String get transformsCategoryCase => 'Büyük/küçük harf';

  @override
  String get transformsCategoryHash => 'Özetler';

  @override
  String get transformsCategoryLines => 'Satırlar ve boşluklar';

  @override
  String get transformsCategoryClean => 'Temizle';

  @override
  String get transformsCategoryUrl => 'Bağlantılar';

  @override
  String get transformsCategoryMarkup => 'Zengin metin ve Markdown';

  @override
  String get transformsCategoryDev => 'Geliştirici';

  @override
  String get transformsCategoryOther => 'Diğer';

  @override
  String transformsStepLabel(int step, String name) {
    return '$step · $name';
  }

  @override
  String transformsThenLabel(String name) {
    return 'Sonra: $name';
  }

  @override
  String get transformsStepEnabled => 'Bu adımı çalıştır';

  @override
  String get transformsMoveEarlier => 'Yukarı taşı';

  @override
  String get transformsMoveLater => 'Aşağı taşı';

  @override
  String get transformsRemoveStep => 'Adımı kaldır';

  @override
  String get transformsSavePipeline => 'İşlem hattı olarak kaydet';

  @override
  String get transformsSavePipelineTitle => 'İşlem hattını kaydet';

  @override
  String get transformsSavePipelineFailed => 'İşlem hattı kaydedilemedi.';

  @override
  String get transformsPipelineNameLabel => 'Ad';

  @override
  String get transformsPipelineDescriptionLabel => 'Açıklama (isteğe bağlı)';

  @override
  String get transformsPipelineStepsLabel => 'Adımlar';

  @override
  String get transformsPipelineNoSteps => 'En az bir adım ekleyin.';

  @override
  String get transformsPipelineNameRequired => 'Bir ad girin.';

  @override
  String get transformsPipelineNameTooLong => 'En fazla 80 karakter kullanın.';

  @override
  String get transformsPipelineNameTaken =>
      'Bu ada sahip başka bir işlem hattı var.';

  @override
  String get transformsPipelineSavedTitle => 'İşlem hattı kaydedildi';

  @override
  String transformsPipelineSavedMessage(String name) {
    return '$name artık İşlem hatları altında.';
  }

  @override
  String transformsPipelineSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adım',
      one: '$count adım',
    );
    return '$_temp0';
  }

  @override
  String transformsPipelineCopyName(String name, int index) {
    return '$name ($index)';
  }

  @override
  String get transformsRemovedPipeline => 'Silinmiş işlem hattı';

  @override
  String get transformsNeedsNewerVersion =>
      'Daha yeni bir CopyPaste sürümü gerekir';

  @override
  String get transformsLoadFailed => 'Dönüşümler yüklenemedi.';

  @override
  String get transformsNotTextTitle => 'Dönüşümler metin üzerinde çalışır';

  @override
  String get transformsNotTextMessage =>
      'Bu öğe bir görsel, dosya veya renk. Bir metin öğesi seçin ya da metin kopyalayın.';

  @override
  String get transformsPlainTextHint => 'Sonuç, biçimlendirmesiz düz metindir.';

  @override
  String get transformsNothingTitle => 'Dönüştürülecek bir şey yok';

  @override
  String get transformsNothingMessage =>
      'Metin kopyalayın veya geçmişten bir öğe seçin.';

  @override
  String get transformsPickTransform => 'Bir dönüşüm seçin';

  @override
  String get transformsPickTransformHint =>
      'Tab adım olarak ekler. Enter sonucu uygular.';

  @override
  String get transformsPreviewing => 'Önizleme güncelleniyor…';

  @override
  String transformsCounts(int lines, int words, int chars) {
    return 'Satır: $lines · Sözcük: $words · Karakter: $chars';
  }

  @override
  String get transformsNoChanges => 'Değişiklik yok';

  @override
  String transformsTruncated(String size) {
    return '$size içinden ilk 64 KiB gösteriliyor';
  }

  @override
  String get transformsRandom => 'Rastgele';

  @override
  String get transformsNotRun => 'Çalıştırılmadı';

  @override
  String get transformsSensitiveHidden => 'Sonuç hassas olduğundan gizlendi.';

  @override
  String get transformsReveal => 'Göster';

  @override
  String get transformsPaneOutput => 'Çıktı';

  @override
  String get transformsPaneInput => 'Girdi';

  @override
  String get transformsPaneChanges => 'Değişiklikler';

  @override
  String get transformsCannotTransform => 'Bu metin dönüştürülemiyor';

  @override
  String transformsStepFailed(int step, String name, String message) {
    return 'Adım $step · $name: $message';
  }

  @override
  String get transformsUseHexOutput => 'Onaltılık göster';

  @override
  String get transformsActionPaste => 'Yapıştır';

  @override
  String get transformsActionSave => 'Yeni öğe olarak kaydet';

  @override
  String get transformsCopiedMessage => 'Sonuç geçmişte de var.';

  @override
  String get transformsSavedTitle => 'Kaydedildi';

  @override
  String get transformsSavedMessage => 'Sonuç, geçmişte yeni bir öğe oldu.';

  @override
  String get transformsPasteFailedTitle => 'Yapıştırılamadı';

  @override
  String get transformsPasteFailedMessage => 'Sonuç panoda. Elle yapıştırın.';

  @override
  String transformsErrorAt(String message, int line, int column) {
    return '$message ($line. satır, $column. sütun)';
  }

  @override
  String get transformsErrorBinary => 'Çözülen veri metin değil, ikili';

  @override
  String get transformsErrorTooLarge => 'Dönüştürmek için çok büyük';

  @override
  String get transformsErrorInvalidParam => 'Bu adımın bir ayarı geçersiz';

  @override
  String get transformsErrorCancelled => 'İptal edildi';

  @override
  String get transformsErrorTooExpensive => 'Desen çok maliyetli';

  @override
  String get transformsErrorPattern => 'Desen geçersiz';

  @override
  String get transformsErrorTimestampUnit =>
      'Sayının saniye mi milisaniye mi olduğunu seçin';

  @override
  String get transformsErrorTimeLimit => 'Çok uzun sürdü';

  @override
  String get transformsErrorExternalEntity => 'Harici varlıklara izin verilmez';

  @override
  String get transformsErrorJwtEncrypted => 'Şifreli belirteçler çözülemez';

  @override
  String get transformsErrorJson => 'Geçersiz JSON';

  @override
  String get transformsErrorYaml => 'Geçersiz YAML';

  @override
  String get transformsErrorXml => 'Geçersiz XML';

  @override
  String get transformsErrorCsv => 'Geçersiz CSV';

  @override
  String get transformsErrorBase64 => 'Geçersiz Base64';

  @override
  String get transformsErrorHex => 'Geçersiz onaltılık';

  @override
  String get transformsErrorEscape => 'Geçersiz kaçış dizisi';

  @override
  String get transformsErrorUrl => 'Hatalı yüzde kodlaması';

  @override
  String get transformsErrorJwt => 'Geçerli bir JWT değil';

  @override
  String get transformsErrorDate =>
      'Tanınan bir tarih veya zaman damgası değil';

  @override
  String get transformsErrorGeneric => 'Bu adım girdisini dönüştüremiyor';

  @override
  String get transformsWarningSignedLink => 'İmzalı bağlantı değiştirilmedi';

  @override
  String get transformsWarningExpired => 'Süresi dolmuş';

  @override
  String get transformsWarningNotYetValid => 'Henüz geçerli değil';

  @override
  String get transformsWarningSignatureNotVerified => 'İmza doğrulanmadı';

  @override
  String get transformsWarningDuplicateKeys => 'Yinelenen anahtarlar';

  @override
  String get transformsWarningLenientJson => 'Standart dışı JSON kabul edildi';

  @override
  String get transformsWarningDoubleEncoded => 'JSON iki kez kodlanmıştı';

  @override
  String get transformsWarningEscapes =>
      'Bilinmeyen kaçış dizileri olduğu gibi bırakıldı';

  @override
  String get transformsWarningLocalZone => 'Yerel saat dilimi varsayıldı';

  @override
  String get transformsWarningNoMatches => 'Eşleşme yok';

  @override
  String get transformsWarningGeneric => 'Sonucu kontrol edin';

  @override
  String get transformsRestoreTitle => 'Yapıştırdıktan sonra panoyu geri yükle';

  @override
  String get transformsRestoreDescription =>
      'Yapıştırdıktan sonra önceki pano içeriğini geri getir.';

  @override
  String get transformsDefaultTitle => 'Varsayılan yapıştırma dönüşümü';

  @override
  String get transformsDefaultDescription =>
      'Quick Paste’ten yapıştırılan metne uygulanır.';

  @override
  String get transformsNoDefault => 'Yok';

  @override
  String get transformsAppDefaultsTitle => 'Uygulamaya göre varsayılanlar';

  @override
  String get transformsAppDefaultsDescription =>
      'Belirli uygulamalarda farklı bir varsayılan kullan.';

  @override
  String transformsOtherPlatform(String platform) {
    return 'yalnızca $platform';
  }

  @override
  String get transformsAddApp => 'Uygulama ekle';

  @override
  String get transformsRemove => 'Kaldır';

  @override
  String get transformsFavoritesTitle => 'Favoriler';

  @override
  String get transformsFavoritesDescription =>
      'Metni dönüştürürken üst sıralarda gösterilir.';

  @override
  String transformsFavoriteShortcut(String shortcut) {
    return 'Metni dönüştür\'de $shortcut';
  }

  @override
  String get transformsAddFavorite => 'Favori ekle';

  @override
  String get transformsPipelinesTitle => 'İşlem hatları';

  @override
  String get transformsPipelinesDescription =>
      'Kaydedilmiş dönüşüm zincirleri.';

  @override
  String get transformsNewPipeline => 'Yeni işlem hattı';

  @override
  String get transformsEditPipeline => 'İşlem hattını düzenle';

  @override
  String get transformsDuplicatePipeline => 'Çoğalt';

  @override
  String get transformsDeletePipeline => 'Sil';

  @override
  String transformsDeletePipelineTitle(String name) {
    return '$name silinsin mi?';
  }

  @override
  String get transformsDeletePipelineMessage =>
      'Bunu kullanan favoriler ve yapıştırma varsayılanları temizlenir.';

  @override
  String get transformsDeletePipelineFailed => 'İşlem hattı silinemedi.';

  @override
  String get transformsAddStep => 'Adım ekle';

  @override
  String get transformsHiddenTitle => 'Gizli dönüşümler';

  @override
  String get transformsHiddenDescription => 'Listelenmez ve önerilmez.';

  @override
  String get transformsHideTransform => 'Bir dönüşümü gizle';

  @override
  String get transformsShow => 'Göster';

  @override
  String get transformsSuggestionsTitle => 'Öneriler';

  @override
  String get transformsSuggestionsDescription => 'Metne uygun dönüşümler öner.';

  @override
  String get transformsDetectorJson => 'JSON';

  @override
  String get transformsDetectorJwt => 'JSON Web Token\'ları';

  @override
  String get transformsDetectorBase64 => 'Base64';

  @override
  String get transformsDetectorTrackingUrl => 'İzleme parametreli bağlantılar';

  @override
  String get transformsDetectorTimestamp => 'Zaman damgaları';

  @override
  String get transformsDetectorHtml => 'HTML';

  @override
  String get transformsDetectorMarkdown => 'Markdown';

  @override
  String get transformsTrackingTitle => 'İzleme parametreleri';

  @override
  String get transformsTrackingDescription =>
      'Ayrıca kaldırılacak veya her zaman korunacak bağlantı parametreleri.';

  @override
  String get transformsTrackingRemoveLabel => 'Ayrıca kaldır';

  @override
  String get transformsTrackingAllowLabel => 'Her zaman tut';

  @override
  String get transformsTrackingPlaceholder =>
      'ad veya ad@alanadı, ardından Enter';

  @override
  String get quickAccessUnavailableTitle =>
      'Hızlı erişim durumu kullanılamıyor';

  @override
  String get quickAccessActionFailedTitle => 'İşlem tamamlanamadı';

  @override
  String get quickAccessActionFailedMessage =>
      'Android istenen ekranı açmadı veya değişikliği kaydetmedi. Tekrar deneyin.';

  @override
  String get quickAccessKeyboardTitle => 'Öğe klavyesi';

  @override
  String get quickAccessKeyboardDescription =>
      'Klavye ayarlarında CopyPaste öğeleri\'ni açın.';

  @override
  String get quickAccessKeyboardOn => 'Açık';

  @override
  String get quickAccessKeyboardOff => 'Kapalı';

  @override
  String get quickAccessOpenKeyboardSettings => 'Klavye ayarlarını aç';

  @override
  String get quickAccessKeyboardSearchDescription =>
      'CopyPaste öğeleri klavyesini açın.';

  @override
  String get quickAccessKeyboardKeywords =>
      'klavye giriş yöntemi ime panel etkinleştir';

  @override
  String get quickAccessSwitchKeyboardTitle => 'Öğe klavyesine geç';

  @override
  String get quickAccessSwitchKeyboardAction => 'Klavye seç';

  @override
  String get quickAccessKeyboardCurrent => 'Geçerli klavye';

  @override
  String get quickAccessCaptureTierTitle => 'Yakalama modu';

  @override
  String get quickAccessCaptureTierSearchDescription =>
      'Diğer uygulamalardaki öğelerin nasıl kaydedildiğini görün.';

  @override
  String get quickAccessCaptureTierKeywords =>
      'yakalama düzey tam panel manuel shizuku toplama';

  @override
  String get quickAccessTierFull => 'Tam: her öğe arka planda kaydedilir';

  @override
  String get quickAccessTierAccessibility =>
      'Erişilebilirlik: algılanan kopyaları uygulamasıyla kaydeder';

  @override
  String get quickAccessTierPanelCollecting =>
      'Öğe klavyesi: seçiliyken her öğeyi kaydeder';

  @override
  String get quickAccessTierPanelCatchUp =>
      'Öğe klavyesi: açıldığında panoyu kaydeder';

  @override
  String get quickAccessTierManual =>
      'Manuel: uygulama, kutucuk, widget veya Paylaş üzerinden kaydedin';

  @override
  String get quickAccessTierPaused => 'Yakalama duraklatıldı';

  @override
  String get quickAccessAutoReturnTitle =>
      'Ekledikten sonra önceki klavyeye dön';

  @override
  String get quickAccessAutoReturnDescription =>
      'Bir öğe ekledikten sonra geri dön.';

  @override
  String get quickAccessAutoReturnKeywords =>
      'geri dön önceki klavye otomatik ekle';

  @override
  String get quickAccessFocusSearchTitle =>
      'Öğe klavyesi açılınca aramaya odaklan';

  @override
  String get quickAccessTilesTitle => 'Hızlı Ayarlar kutucukları';

  @override
  String get quickAccessTilesSearchDescription =>
      'Panoyu kaydet ve Pano yakalama kutucuklarını ekleyin.';

  @override
  String get quickAccessTilesKeywords =>
      'hızlı ayarlar kutucuk bildirim paneli kaydet duraklat';

  @override
  String get quickAccessTileInstructions =>
      'İki kez aşağı kaydırın, Düzenle’ye dokunun ve bir CopyPaste kutucuğu ekleyin.';

  @override
  String get quickAccessSaveTileTitle => 'Panoyu kaydet kutucuğu';

  @override
  String get quickAccessSaveTileDescription =>
      'Hızlı Ayarlar\'dan panodakini kaydeder.';

  @override
  String get quickAccessCaptureTileTitle => 'Pano yakalama kutucuğu';

  @override
  String get quickAccessCaptureTileDescription =>
      'Hızlı Ayarlar\'dan yakalamayı duraklatır ve sürdürür.';

  @override
  String get quickAccessAddTile => 'Kutucuk ekle';

  @override
  String get quickAccessTileAdded => 'Hızlı Ayarlar\'a eklendi';

  @override
  String get quickAccessWidgetTitle => 'Son öğeler widget\'ı';

  @override
  String get quickAccessWidgetDescription =>
      'Ana ekranda son öğeler, tek dokunuşla kopyalanır.';

  @override
  String get quickAccessWidgetInstructions =>
      'Ana ekranı basılı tutun, Widget’lar’a dokunun ve Son öğeler’i ekleyin.';

  @override
  String quickAccessWidgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count widget eklendi',
      zero: 'Eklenmedi',
    );
    return '$_temp0';
  }

  @override
  String get quickAccessAddWidget => 'Widget ekle';

  @override
  String get quickAccessWidgetKeywords => 'ana ekran widget başlatıcı son';

  @override
  String get quickAccessShareTargetTitle => 'Paylaş menüsünde Paste Queue';

  @override
  String get quickAccessShareTargetDescription =>
      'Metin veya görsel paylaşırken “Yapıştırma kuyruğuna ekle” seçeneğini gösterir.';

  @override
  String get quickAccessShareTargetKeywords =>
      'paylaş menü gönder kuyruk yapıştırma paste queue ekle';

  @override
  String get snippetsClipTooLarge =>
      '256 KB\'yi aştığı için bu öğe salt okunur açılır.';

  @override
  String get snippetsConcealedConfirmAction => 'Devam et';

  @override
  String get snippetsConcealedConfirmMessage =>
      'Bu cihaz kimliğinizi doğrulayamaz. Yalnızca kendi cihazınızsa devam edin.';

  @override
  String get snippetsConcealedConfirmTitle => 'Siz olduğunuzu onaylayın';

  @override
  String get snippetsDiscard => 'Vazgeç';

  @override
  String get snippetsEditClip => 'Öğeyi düzenle';

  @override
  String get snippetsFormattingNotice =>
      'Kaydettiğinizde biçimlendirme kaldırılır.';

  @override
  String get snippetsNewText => 'Yeni metin';

  @override
  String get snippetsReplaceOriginal => 'Orijinali değiştir';

  @override
  String get snippetsReplaceOriginalHint =>
      'Kaydettikten sonra orijinal öğeyi siler.';

  @override
  String get snippetsSaveFailed => 'Kaydedilemedi';

  @override
  String get snippetsUnsavedMessage =>
      'Kapatmadan önce değişiklikler kaydedilsin mi?';

  @override
  String get snippetsUnsavedTitle => 'Kaydedilmemiş değişiklikler';

  @override
  String get quickPasteTabQueue => 'Kuyruk';

  @override
  String get quickPasteMaskedMode => 'Parola alanı: önizlemeler gizlendi';

  @override
  String quickPasteMaskedItem(String kind) {
    return 'Gizli: $kind';
  }

  @override
  String get quickPasteUnlockSecrets => 'Gizli öğelerin kilidini aç';

  @override
  String quickPasteSelectedClip(
    int position,
    int count,
    String kind,
    String preview,
  ) {
    return '$position/$count, $kind, $preview';
  }

  @override
  String quickPasteSelectedClipFromApp(
    int position,
    int count,
    String kind,
    String app,
    String preview,
  ) {
    return '$position/$count, $app kaynaklı $kind, $preview';
  }

  @override
  String quickPasteResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sonuç',
      zero: 'Sonuç yok',
    );
    return '$_temp0';
  }

  @override
  String quickPasteResultCountMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sonuçtan fazla',
    );
    return '$_temp0';
  }

  @override
  String get quickPasteAutoPasteNeedsAccessibility =>
      'Erişilebilirlik izni kapalı, Enter yalnızca kopyalar';

  @override
  String get quickPasteAutoPasteNeedsKeyboard =>
      'Klavye denetimi kapalı, Enter yalnızca kopyalar';

  @override
  String get quickPasteEnableAutoPaste => 'Otomatik yapıştırmayı aç';

  @override
  String quickPastePastingWith(String name) {
    return 'Şununla yapıştırılıyor: $name';
  }

  @override
  String quickPastePasteOriginalHint(String shortcut) {
    return '$shortcut orijinali yapıştırır';
  }

  @override
  String get quickPasteDefaultSkipped => 'Varsayılan dönüşüm atlandı';

  @override
  String get quickPasteDefaultSkippedMessage =>
      'Bunun yerine orijinal kullanıldı.';

  @override
  String get rulesLoadFailed => 'İçerik kuralları yüklenemedi.';

  @override
  String get rulesNewRule => 'Yeni kural';

  @override
  String get rulesEditRule => 'Kuralı düzenle';

  @override
  String get rulesUntitled => 'Adsız kural';

  @override
  String get rulesBuiltinCredentials => 'Algılanan kimlik bilgileri';

  @override
  String get rulesBuiltinPaymentCards => 'Kart numaraları';

  @override
  String get rulesBuiltinCredentialsExpiry =>
      'Algılanan kimlik bilgilerini sil';

  @override
  String get rulesPrivacyDefaultsTitle => 'Gizlilik varsayılanları';

  @override
  String get rulesPrivacyDefaultsDescription =>
      'Gizlilik ayarları her kuraldan önce uygulanır.';

  @override
  String get rulesPrivacyDefaultsKeywords =>
      'gizlilik gizlenmiş geçici hariç uygulamalar yerleşik kimlik bilgileri parolalar kartlar';

  @override
  String get rulesOpenPrivacy => 'Gizliliği aç';

  @override
  String get rulesMyRulesTitle => 'Kurallarım';

  @override
  String get rulesMyRulesDescription => 'Yeni öğelerde sırayla çalışır.';

  @override
  String get rulesMyRulesKeywords =>
      'kurallar otomasyon etiket atla gizli süre sil desen regex';

  @override
  String get rulesEmptyTitle => 'Henüz kural yok';

  @override
  String get rulesDeletedTitle => 'Son silinenler';

  @override
  String get rulesDeletedDescription => '30 gün içinde geri yüklenebilir.';

  @override
  String rulesDeletedAt(String time) {
    return 'Silinme: $time';
  }

  @override
  String get rulesRestore => 'Geri yükle';

  @override
  String get rulesDeletedToast => 'Kural silindi';

  @override
  String get rulesDeletedToastMessage =>
      '30 gün boyunca geri yükleyebilirsiniz.';

  @override
  String get rulesUndo => 'Geri al';

  @override
  String rulesConflictMessage(String rule, String device) {
    return '$device cihazında “$rule” için yapılan eşzamanlı düzenleme daha yeni bir düzenlemeyle değiştirildi.';
  }

  @override
  String get rulesAnotherDevice => 'başka bir cihaz';

  @override
  String get rulesRestoreConflict => 'O sürümü kullan';

  @override
  String get rulesSkipLogTitle => 'Son atlananlar';

  @override
  String get rulesSkipLogDescription =>
      'Kurallarınızın bu cihazda kaydetmediği öğeler.';

  @override
  String get rulesSkipLogKeywords => 'atlanan yok sayılan kaydedilmeyen günlük';

  @override
  String get rulesSkipLogShow => 'Göster';

  @override
  String get rulesSkipLogEmpty => 'Atlanan öğe yok.';

  @override
  String get rulesUnknownApp => 'Bilinmeyen uygulama';

  @override
  String get rulesMatchesEverything => 'Herhangi bir öğe';

  @override
  String rulesSummary(String conditions, String actions) {
    return '$conditions → $actions';
  }

  @override
  String rulesSummaryStop(String summary) {
    return '$summary, sonra dur';
  }

  @override
  String rulesConditionJoin(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': ' veya ',
      'other': ' ve ',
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
    return 'Çalıştığı cihazlar: $devices';
  }

  @override
  String rulesNewFromDevice(String device) {
    return '$device cihazından yeni';
  }

  @override
  String get rulesNeedsUpdateBadge => 'Güncelleme gerekli';

  @override
  String get rulesUpdateRequired =>
      'Bu kuralı çalıştırmak için CopyPaste’i güncelleyin.';

  @override
  String get rulesErrorBadge => 'Hata';

  @override
  String rulesErrorHint(String problem) {
    return '$problem Düzeltilene kadar eşleşmeler gizli olarak kaydedilir.';
  }

  @override
  String get rulesReorder => 'Yeniden sıralamak için sürükleyin';

  @override
  String get rulesMoreActions => 'Diğer işlemler';

  @override
  String get rulesEdit => 'Düzenle';

  @override
  String rulesMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'Yukarı taşı',
      'down': 'Aşağı taşı',
      'top': 'En üste taşı',
      'other': 'En alta taşı',
    });
    return '$_temp0';
  }

  @override
  String get rulesApplyToItems => 'Mevcut öğelere uygula…';

  @override
  String get rulesResetBuiltin => 'Varsayılana sıfırla';

  @override
  String get rulesNameLabel => 'Ad';

  @override
  String get rulesNamePlaceholder => 'Örneğin, İş bağlantıları';

  @override
  String get rulesWhenTitle => 'Ne zaman';

  @override
  String rulesMatchMode(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': 'Herhangi bir koşul eşleşir',
      'other': 'Tüm koşullar eşleşir',
    });
    return '$_temp0';
  }

  @override
  String get rulesNoConditions => 'Koşul yok: Bu kural her öğeye uygulanır.';

  @override
  String get rulesAddCondition => 'Koşul ekle';

  @override
  String get rulesRemoveCondition => 'Koşulu kaldır';

  @override
  String rulesConditionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'content_text': 'Metin',
      'content_type': 'İçerik türü',
      'detected_kind': 'Algılanan tür',
      'source_app': 'Kaynak uygulama',
      'size': 'Boyut',
      'privacy_marker': 'Gizlilik işareti',
      'capture_origin': 'Kaynak',
      'other': 'Bilinmeyen koşul',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'içerir',
      'equals': 'eşittir',
      'starts_with': 'ile başlar',
      'ends_with': 'ile biter',
      'matches_regex': 'desenle eşleşir',
      'other': 'eşleşir',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'içermez',
      'equals': 'eşit değildir',
      'starts_with': 'ile başlamaz',
      'ends_with': 'ile bitmez',
      'matches_regex': 'desenle eşleşmez',
      'other': 'eşleşmez',
    });
    return '$_temp0';
  }

  @override
  String rulesListOperator(String negate) {
    String _temp0 = intl.Intl.selectLogic(negate, {
      'true': 'şu değil',
      'other': 'şu',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'şundan küçük',
      'other': 'şundan büyük',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'şundan küçük değil',
      'other': 'şundan büyük değil',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'lines': 'satır',
      'bytes': 'bayt',
      'other': 'karakter',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeValue(int count, String unit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count satır',
      one: '$count satır',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bayt',
      one: '$count bayt',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count karakter',
      one: '$count karakter',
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
      'plain_text': 'Düz metin',
      'rich_text': 'Zengin metin',
      'image': 'Görsel',
      'files': 'Dosyalar',
      'color': 'Renk',
      'link': 'Bağlantı',
      'other': 'Diğer',
    });
    return '$_temp0';
  }

  @override
  String rulesDetectedKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'credential': 'Parola veya gizli bilgi',
      'url': 'Web adresi',
      'email': 'E-posta adresi',
      'phone': 'Telefon numarası',
      'code': 'Kod',
      'color': 'Renk değeri',
      'json': 'JSON',
      'file_path': 'Dosya yolu',
      'number': 'Sayı',
      'one_time_code': 'Tek kullanımlık kod',
      'payment_card': 'Kart numarası',
      'other': 'Diğer',
    });
    return '$_temp0';
  }

  @override
  String rulesPrivacyMarker(String marker) {
    String _temp0 = intl.Intl.selectLogic(marker, {
      'concealed': 'Gizlenmiş',
      'transient': 'Geçici',
      'auto_generated': 'Otomatik oluşturulmuş',
      'excluded_from_history': 'Geçmişten hariç',
      'other': 'Diğer',
    });
    return '$_temp0';
  }

  @override
  String rulesCaptureOrigin(String origin) {
    String _temp0 = intl.Intl.selectLogic(origin, {
      'local_copy': 'Bu cihazda kopyalandı',
      'received': 'Başka bir cihazdan alındı',
      'created_in_app': 'CopyPaste’te oluşturuldu',
      'other': 'Diğer',
    });
    return '$_temp0';
  }

  @override
  String get rulesValuePlaceholder => 'Aranacak metin';

  @override
  String get rulesPatternPlaceholder => 'Desen, örneğin ^ticket-[0-9]+';

  @override
  String get rulesPatternHint =>
      'İleriye bakma, geriye bakma ve geri başvurular desteklenmez.';

  @override
  String get rulesCaseSensitive => 'Büyük/küçük harf duyarlı';

  @override
  String get rulesUnknownConditionNotice =>
      'Bu koşul CopyPaste’in daha yeni bir sürümünden geliyor.';

  @override
  String get rulesSourceAppNotice =>
      'Android’de yalnızca klavye veya Erişilebilirlik ile yakalanan öğeler eşleşir.';

  @override
  String get rulesPrivacyMarkerNotice => 'Her sistem her işaretçiyi bildirmez.';

  @override
  String get rulesThenTitle => 'O zaman';

  @override
  String get rulesNoActions => 'En az bir işlem ekleyin.';

  @override
  String get rulesAddAction => 'İşlem ekle';

  @override
  String get rulesRemoveAction => 'İşlemi kaldır';

  @override
  String rulesActionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'dont_save': 'Kaydetme',
      'mark_secret': 'Gizli olarak işaretle',
      'hide_from_integrations': 'Entegrasyonlardan gizle',
      'delete_after': 'Şu süre sonra sil',
      'add_tags': 'Etiket ekle',
      'transform': 'Dönüştür',
      'other': 'Bilinmeyen işlem',
    });
    return '$_temp0';
  }

  @override
  String rulesActionBlock(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'dont_save_alone': '“Kaydetme” diğer işlemlerle birleştirilemez.',
      'present': 'Bu kuralda bu işlem zaten var.',
      'other': 'Bir kuralda en fazla 8 işlem olabilir.',
    });
    return '$_temp0';
  }

  @override
  String get rulesUnknownActionNotice =>
      'Bu işlem CopyPaste’in daha yeni bir sürümünden geliyor.';

  @override
  String get rulesDontSaveWarning =>
      'Eşleşen öğeler hiçbir zaman kaydedilmez, dizine eklenmez veya eşitlenmez.';

  @override
  String rulesMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dakika',
    );
    return '$_temp0';
  }

  @override
  String rulesHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saat',
    );
    return '$_temp0';
  }

  @override
  String rulesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
    );
    return '$_temp0';
  }

  @override
  String get rulesClearClipboardAtExpiry =>
      'Pano hâlâ bu öğeyi içeriyorsa onu da temizle.';

  @override
  String get rulesNoTags => 'Burada kullanmak için Geçmiş’te etiket oluşturun.';

  @override
  String get rulesNoTransforms => 'Kullanılabilir dönüşüm yok.';

  @override
  String get rulesReplaceClipboard => 'Panoyu da sonuçla değiştir';

  @override
  String get rulesOptionsTitle => 'Seçenekler';

  @override
  String get rulesEnabledSwitch => 'Etkin';

  @override
  String get rulesStopProcessing =>
      'Bu kural eşleşirse sonraki kuralları işleme';

  @override
  String get rulesRunsOnLabel => 'Çalıştığı yer';

  @override
  String get rulesAllDevices => 'Tüm cihazlar';

  @override
  String get rulesChosenDevices => 'Seçilen cihazlar';

  @override
  String get rulesTestTitle => 'Test';

  @override
  String get rulesSamplePlaceholder => 'Örnek metni yapıştırın veya yazın';

  @override
  String get rulesTestFullSet => 'Tüm kurallarla birlikte test et';

  @override
  String get rulesRunTest => 'Testi çalıştır';

  @override
  String get rulesTestFailed => 'Test çalıştırılamadı.';

  @override
  String get rulesPreviewHistory => 'Geçmişte önizle';

  @override
  String get rulesSaveFailed => 'Kural kaydedilemedi.';

  @override
  String get rulesReadOnlyNotice =>
      'Daha yeni bir CopyPaste ile oluşturuldu. Düzenlemek veya çalıştırmak için güncelleyin.';

  @override
  String rulesProblem(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'invalid_definition': 'Kural okunamadı.',
      'unsupported_schema':
          'Bu kural CopyPaste’in daha yeni bir sürümünü gerektiriyor.',
      'unknown_condition_type':
          'Bu koşul CopyPaste’in daha yeni bir sürümünü gerektiriyor.',
      'unknown_action_type':
          'Bu işlem CopyPaste’in daha yeni bir sürümünü gerektiriyor.',
      'too_many_conditions': 'Bir kuralda en fazla 20 koşul olabilir.',
      'too_many_actions': 'Bir kuralda en fazla 8 işlem olabilir.',
      'too_many_rules': 'Yalnızca ilk 200 kural çalışır.',
      'no_actions': 'En az bir işlem ekleyin.',
      'conflicting_actions': '“Kaydetme” diğer işlemlerle birleştirilemez.',
      'duplicate_action': 'Her işlem yalnızca bir kez kullanılabilir.',
      'empty_value': 'Bir değer girin.',
      'empty_list': 'En az bir değer seçin.',
      'too_many_values': 'En fazla 64 değer seçin.',
      'invalid_value': 'Bu değer geçerli değil.',
      'pattern_too_long': 'Desenler en fazla 2.000 karakter olabilir.',
      'unsupported_look_around':
          'İleriye ve geriye bakma desteklenmez. Bunun yerine “Tüm koşullar eşleşir” ile iki koşul kullanın.',
      'unsupported_backreference': 'Geri başvurular desteklenmez.',
      'pattern_too_large': 'Bu desen çok karmaşık. Tekrarlarını basitleştirin.',
      'invalid_pattern': 'Bu desen geçerli değil.',
      'invalid_duration': '1 dakika ile 90 gün arasında bir süre seçin.',
      'invalid_tags': 'En az bir etiket seçin.',
      'invalid_transform': 'Bir dönüşüm seçin.',
      'other': 'Bu kuralda bir sorun var.',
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
      'matched': 'eşleşti',
      'not_matched': 'eşleşmedi',
      'unknown': 'bilinmiyor',
      'skipped': 'çalıştırılmadı',
      'other': 'hata',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceCondition(int number) {
    return 'Koşul $number';
  }

  @override
  String get rulesTraceNoRules => 'Hiçbir kural değerlendirilmedi.';

  @override
  String get rulesTraceStopped => 'Sonraki kurallar çalışmadı.';

  @override
  String get rulesTraceUnknownReason =>
      'Bu öğe için bilinmiyor, bu yüzden eşleşmez.';

  @override
  String get rulesTraceRuleError =>
      'Bu kural çalışamadı, bu yüzden eşleşmeler gizli olarak kaydedilir.';

  @override
  String get rulesTraceOutcomeTitle => 'Sonuç';

  @override
  String get rulesTraceNoEffect => 'Hiçbir kural bu öğeyi değiştirmez.';

  @override
  String get rulesTraceSkipped => 'Kaydedilmez';

  @override
  String get rulesTraceSecret => 'Gizli olarak kaydedilir';

  @override
  String get rulesTraceHidden => 'Entegrasyonlardan gizlenir';

  @override
  String rulesTraceExpires(String duration) {
    return '$duration sonra silinir';
  }

  @override
  String rulesTraceTags(String tags) {
    return 'Etiketler: $tags';
  }

  @override
  String rulesTraceTransforms(String names) {
    return 'Dönüştürme: $names';
  }

  @override
  String get rulesTraceOutput => 'Dönüştürülmüş metin';

  @override
  String get rulesTraceMatches => 'Eşleşen metin';

  @override
  String get rulesPreviewTitle => 'Mevcut öğelere uygula';

  @override
  String rulesPreviewRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Son $count öğe denetleniyor…',
      one: 'Son $count öğe denetleniyor…',
    );
    return '$_temp0';
  }

  @override
  String get rulesPreviewNone => 'Bu kuralla eşleşen yeni öğe yok.';

  @override
  String rulesPreviewMatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe eşleşiyor',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe silinir',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewSecret(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe gizli olarak işaretlenir',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe entegrasyonlardan gizlenir',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğeye silinme zamanı atanır',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe etiketlenir',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTruncated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Yalnızca son $count öğe denetlendi.',
      one: 'Yalnızca son öğe denetlendi.',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewMore(int count) {
    return 've $count tane daha';
  }

  @override
  String get rulesPreviewNote => 'Uygulayana kadar hiçbir şey değişmez.';

  @override
  String get rulesSecretItem => 'Gizli öğe';

  @override
  String get rulesPreviewCancelled =>
      'Önizleme durduruldu. Hiçbir şey değişmedi.';

  @override
  String get rulesPreviewFailed => 'Önizleme çalıştırılamadı.';

  @override
  String rulesApplyDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe silinsin mi?',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyDeleteMessage =>
      'Eşleşen öğeler tüm cihazlarınızda silinir. Bu işlem geri alınamaz.';

  @override
  String get rulesApplyDeleteConfirm => 'Sil ve uygula';

  @override
  String rulesApplyProgress(int done, int total) {
    return 'Uygulanıyor: $done/$total';
  }

  @override
  String rulesApplyChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe değiştirildi',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe silindi',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe değiştirilemedi',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyCancelled =>
      'Durduruldu. Şimdiye kadarki değişiklikler kalır.';

  @override
  String get historyActionEdit => 'Düzenle';

  @override
  String get historyActionAddToQueue => 'Paste Queue\'ya ekle';

  @override
  String get historyActionSendTo => 'Gönder…';

  @override
  String get historySendDialogTitle => 'Cihaza gönder';

  @override
  String get historySendDescription =>
      'Otomatik senkronizasyon duraklatılmış olsa bile hemen gönderir.';

  @override
  String get historySendNoDevices =>
      'Henüz senkronize edilmiş eşlenmiş cihaz yok.';

  @override
  String get historySendAction => 'Gönder';

  @override
  String get historySentTitle => 'Gönderildi';

  @override
  String get historySendFailedTitle => 'Gönderilmedi';

  @override
  String historySendBlocked(String device) {
    return '$device senkronizasyon ayarları bu öğeye izin vermiyor.';
  }

  @override
  String historySendFailed(String device) {
    return '$device öğeyi alamadı. Çevrimiçi olduğundan emin olup tekrar deneyin.';
  }

  @override
  String get historySendUnavailable => 'Gönderme şu anda kullanılamıyor.';

  @override
  String get historyActionTransform => 'Dönüştür…';

  @override
  String get historyActionExplain => 'Bu neden burada?';

  @override
  String get historyActionKeep => 'Sakla';

  @override
  String get historyActionHideFromIntegrations => 'Entegrasyonlardan gizle';

  @override
  String get historyActionShowToIntegrations => 'Entegrasyonlara göster';

  @override
  String get historyNewClip => 'Yeni öğe';

  @override
  String get historySavedTitle => 'Kaydedildi';

  @override
  String get historyEditSaved =>
      'Düzenlenen metin, geçmişin en üstünde yeni bir öğe oldu.';

  @override
  String historyQueueAddedInOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe kuyruğa eklendi.',
      one: '1 öğe kuyruğa eklendi.',
    );
    return '$_temp0';
  }

  @override
  String get historyQueueAddFailed =>
      'Paste Queue\'ya eklenemedi. Açık olduğunu kontrol edin.';

  @override
  String get historyKeepFailed => 'Bu öğe saklanamadı.';

  @override
  String get historyIntegrationsFailed =>
      'Entegrasyonların gördükleri değiştirilemedi.';

  @override
  String get historyExplainFailed => 'Açıklama yüklenemedi.';

  @override
  String get historyDeletesSoon => 'Bir dakikadan kısa sürede silinecek';

  @override
  String historyDeletesInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dk sonra silinecek',
      one: '1 dk sonra silinecek',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sa sonra silinecek',
      one: '1 sa sonra silinecek',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün sonra silinecek',
      one: '1 gün sonra silinecek',
    );
    return '$_temp0';
  }

  @override
  String get historyProvenanceManual => 'Elle';

  @override
  String get historyProvenanceEdited => 'Düzenlendi';

  @override
  String get historyProvenanceTransformed => 'Dönüştürüldü';

  @override
  String get historyProvenanceModule => 'Modül';

  @override
  String historyRuleTag(String name) {
    return '$name (otomatik)';
  }

  @override
  String get historyMetadataExpiry => 'Silinme';

  @override
  String get historyMetadataRuleTags => 'Otomatik etiketler';

  @override
  String modulesEnableTitle(String module) {
    return '$module etkinleştirilsin mi?';
  }

  @override
  String get modulesEnableAccess => 'Modül şunları yapabilecek:';

  @override
  String modulesCapability(String capability) {
    String _temp0 = intl.Intl.selectLogic(capability, {
      'history_read': 'Pano geçmişinizi okuma',
      'clipboard_write': 'Panonuza kopyalama',
      'library_write': 'Parçacık kaydetme ve öğe sabitleme',
      'snippets': 'Parçacıklarınızı okuma',
      'synced_records': 'Verilerini cihazlarınız arasında eşitleme',
      'local_state': 'Verilerini bu cihazda saklama',
      'prompts': 'İşlemleri onaylamanızı isteme',
      'endpoints': 'Yerel uygulamalardan bağlantı kabul etme',
      'clipboard_read': 'Panonuzdaki metni okuma',
      'other': 'Bir CopyPaste hizmetini kullanma',
    });
    return '$_temp0';
  }

  @override
  String modulesPromptFrom(String module) {
    return 'Gönderen: $module';
  }

  @override
  String get modulesUnknownModule => 'Bilinmeyen modül';

  @override
  String get modulesPromptAnswerFailed => 'Yanıtınız gönderilmedi.';

  @override
  String get modulesPromptNotificationBody =>
      'Yanıtlamak için CopyPaste\'i açın.';

  @override
  String get clientApprovalTitle =>
      'Başka bir uygulamadan gelen bu isteğe izin verilsin mi?';

  @override
  String clientApprovalImportFile(String file) {
    return '$file geçmişe aktarılır.';
  }

  @override
  String get clientApprovalDeleteAll => 'Sabitlenmemiş tüm öğeler silinir.';

  @override
  String clientApprovalBackup(String file) {
    return 'Geçmişin yedeği $file olarak kaydedilir.';
  }

  @override
  String clientApprovalRestore(String file) {
    return 'Geçmiş, $file yedeğiyle değiştirilir.';
  }

  @override
  String clientApprovalSendClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe eşlenen cihazlarınıza gönderilir.',
    );
    return '$_temp0';
  }

  @override
  String clientApprovalRestoreAdd(String file) {
    return '$file yedeğindeki öğeler geçmişe eklenir.';
  }

  @override
  String clientApprovalImportHistory(String app) {
    return '$app pano geçmişi içe aktarılır.';
  }

  @override
  String get clientApprovalHint =>
      'Yalnızca bunu kendiniz başlattıysanız izin verin, örneğin bir terminalde.';

  @override
  String get clientApprovalAllow => 'İzin ver';

  @override
  String get clientApprovalDeny => 'İzin verme';

  @override
  String get modulesUnknownDevice => 'Bilinmeyen cihaz';

  @override
  String get modulesChooseDevices => 'Cihazları seçin';

  @override
  String get modulesAddApp => 'Uygulama ekle';

  @override
  String modulesRemoveApp(String app) {
    return '$app uygulamasını kaldır';
  }

  @override
  String get modulesNoApps => 'Uygulama seçilmedi';

  @override
  String get settingsSectionDiagnostics => 'Tanılama';

  @override
  String get settingsSectionDiagnosticsSummary =>
      'Sorun giderme günlükleri. Pano içeriği asla kaydedilmez.';

  @override
  String get diagnosticsSearchPlaceholder => 'Günlüklerde ara';

  @override
  String get diagnosticsAllLevels => 'Tüm düzeyler';

  @override
  String get diagnosticsAllProcesses => 'Tüm işlemler';

  @override
  String get diagnosticsLevelError => 'Hata';

  @override
  String get diagnosticsLevelWarning => 'Uyarı';

  @override
  String get diagnosticsLevelInfo => 'Bilgi';

  @override
  String get diagnosticsLevelDebug => 'Hata ayıklama';

  @override
  String get diagnosticsLevelTrace => 'İzleme';

  @override
  String get diagnosticsProcessApp => 'Uygulama';

  @override
  String get diagnosticsProcessDaemon => 'Arka plan hizmeti';

  @override
  String get diagnosticsRefresh => 'Yenile';

  @override
  String get diagnosticsExport => 'Dışa aktar';

  @override
  String get diagnosticsExportFileType => 'Metin dosyası';

  @override
  String get diagnosticsExported => 'Tanılama dışa aktarıldı';

  @override
  String get diagnosticsExportFailed => 'Dışa aktarma başarısız';

  @override
  String get diagnosticsExportFailedMessage => 'Günlük dosyası kaydedilemedi.';

  @override
  String get diagnosticsLoadFailed => 'Günlükler yüklenemedi';

  @override
  String get diagnosticsEmpty => 'Günlük kaydı yok';

  @override
  String get diagnosticsLogLevelTitle => 'Günlük düzeyi';

  @override
  String get diagnosticsLogLevelDescription =>
      'Bu cihazda ne kadar ayrıntı kaydedileceği.';

  @override
  String get diagnosticsRecentProblemsTitle => 'Son sorunlar';

  @override
  String get diagnosticsRecentProblemsDescription =>
      'CopyPaste açıldığından beri hatalar, en yenisi önce.';

  @override
  String get diagnosticsRecentProblemsEmpty =>
      'CopyPaste açıldığından beri sorun yok';

  @override
  String get diagnosticsTooLargeTitle =>
      'Kaydedilemeyecek kadar büyük kopyalar';

  @override
  String get diagnosticsTooLargeDescription =>
      'Son başlatmadan beri boyut sınırı nedeniyle reddedildi.';

  @override
  String get onboardingAndroidCaptureMethod => 'Algılama yöntemi';

  @override
  String get onboardingAndroidLogTrigger => 'Sistem günlüğü (önerilen)';

  @override
  String get onboardingAndroidLogTriggerDescription =>
      'Anında çalışır, ek pil tüketmez. Bir kez Shizuku veya ADB erişimi gerekir.';

  @override
  String get onboardingAndroidPolling => 'Yoklama';

  @override
  String get onboardingAndroidPollingDescription =>
      'Ekran açıkken her saniye kontrol eder. Yalnızca yer paylaşımı izni gerekir; daha fazla pil kullanır.';

  @override
  String get onboardingAndroidOverlay => 'Diğer uygulamaların üzerinde göster';

  @override
  String get onboardingAndroidOverlayDescription =>
      'Görünmez 1 piksellik bir pencerenin panoyu okumasını sağlar.';

  @override
  String get onboardingAndroidLogAccess => 'Günlük erişimi';

  @override
  String get onboardingAndroidLogAccessAsking =>
      'Android sorduğunda tek seferlik erişime izin verin';

  @override
  String get onboardingAndroidLogAccessDenied =>
      'Reddedildi. Bunun yerine kaplama denetimi yakalar.';

  @override
  String get onboardingAndroidRestrictedSettings => 'Anahtar gri mi?';

  @override
  String get onboardingAndroidRestrictedSettingsDescription =>
      'Uygulama bilgileri → ⋮ → Kısıtlanmış ayarlara izin ver';

  @override
  String get onboardingAndroidAppInfo => 'Uygulama bilgisi';

  @override
  String get onboardingAndroidAppInfoFailed => 'Uygulama bilgileri açılamadı.';

  @override
  String get onboardingAndroidScreenshotAccessFailed =>
      'Fotoğraf erişimi istenemedi.';

  @override
  String get onboardingAndroidOverlaySettingsFailed =>
      'Yer paylaşımı ayarları açılamadı.';

  @override
  String get onboardingAndroidAccessibility =>
      'Erişilebilirlik (CopyPaste Access)';

  @override
  String get onboardingAndroidAccessibilityDescription =>
      'ADB ve yoklama olmadan. Algılanan kopyaları uygulamasıyla kaydeder.';

  @override
  String get onboardingAndroidAccessApp => 'CopyPaste Access';

  @override
  String get onboardingAndroidAccessAppDescription =>
      'Erişilebilirliği kullanan tek ayrı uygulama';

  @override
  String get onboardingAndroidAccessRestricted =>
      'Kısıtlanmış ayarlara izin ver';

  @override
  String get onboardingAndroidAccessRestrictedDescription =>
      'Engellenirse: Uygulama bilgileri → ⋮ → Kısıtlanmış ayarlara izin ver';

  @override
  String get onboardingAndroidAccessService => 'CopyPaste Access\'i açın';

  @override
  String get onboardingAndroidAccessServiceDescription =>
      'Erişilebilirlik ayarlarında bulabilirsiniz.';

  @override
  String get onboardingAndroidAccessTurnOn => 'Aç';

  @override
  String get onboardingAndroidAccessLimits =>
      'Öndeki uygulamayı ve Kopyala dokunuşlarını görür; bazı kopyaları kaçırabilir.';

  @override
  String get onboardingAndroidAccessDisclosureTitle =>
      'CopyPaste Access\'in okudukları';

  @override
  String get onboardingAndroidAccessDisclosureApp => 'Öndeki uygulama.';

  @override
  String get onboardingAndroidAccessDisclosureLabels =>
      'Kopyala\'yı tanımak için dokunduğunuz düğmenin etiketi.';

  @override
  String get onboardingAndroidAccessDisclosureNotices =>
      'Android\'in ve uygulamaların “kopyalandı” bildirimleri.';

  @override
  String get onboardingAndroidAccessDisclosureNothingElse =>
      'Ekrandaki başka hiçbir şeyi okumaz ve hiçbir şey saklamaz.';

  @override
  String get onboardingAndroidAccessDisclosureDevice =>
      'Öğeler, kendi eşitlemeniz dışında bu cihazda kalır.';

  @override
  String get onboardingAndroidAccessDownloadFailed =>
      'CopyPaste Access indirmesi açılamadı.';

  @override
  String get onboardingAndroidAccessSettingsFailed => 'Ayarlar açılamadı.';

  @override
  String get settingsBackgroundSyncTitle => 'Arka planda senkronizasyon';

  @override
  String get settingsBackgroundSyncDescription =>
      'Uygulama kapalıyken senkronize etmeye devam eder. Bildirim gösterir.';

  @override
  String get settingsBackgroundSyncKeywords =>
      'arka plan kalıcı hizmet bildirim pil keep alive persistent service notification battery';

  @override
  String get settingsBackgroundSyncStoppedTitle =>
      'Arka planda senkronizasyon çalışmıyor';

  @override
  String get settingsBackgroundSyncStoppedMessage =>
      'Android\'in senkronizasyonu sürdürmesi için bildirimlere izin verin.';

  @override
  String get settingsBackgroundSyncResume => 'Senkronizasyonu sürdür';

  @override
  String get quickAccessSendShortcutTitle => '“Panoyu gönder” kısayolu';

  @override
  String get quickAccessSendShortcutDescription =>
      'Geçerli panoyu kaydeder ve cihazlarınıza gönderir.';

  @override
  String get quickAccessTransformShortcutTitle => '“Panoyu dönüştür” kısayolu';

  @override
  String get quickAccessTransformShortcutDescription =>
      'Geçerli pano için dönüştürmeleri açar.';

  @override
  String get quickAccessAddToHomeScreen => 'Ana ekrana ekle';

  @override
  String get quickAccessShortcutKeywords =>
      'kısayol ana ekran başlatıcı simge shortcut home screen launcher icon';

  @override
  String fileSetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya',
    );
    return '$_temp0';
  }

  @override
  String get fileSetShowFolder => 'Klasörü göster';

  @override
  String get transfersResume => 'Sürdür';

  @override
  String get settingsStartInBackgroundTitle => 'Arka planda başlat';

  @override
  String get settingsStartInBackgroundDescription =>
      'Oturum açılışında pencere kapalı kalır.';

  @override
  String get settingsWindowGlassTitle => 'Cam efekti';

  @override
  String get settingsWindowGlassDescription =>
      'Sistem izin verdiğinde pencerenin arkasındaki masaüstünü bulanıklaştırır.';

  @override
  String get settingsRestoreClipboardTitle => 'Başlangıçta panoyu geri yükle';

  @override
  String get settingsRestoreClipboardDescription =>
      'Gizli değilse en son öğeyi boş panoya geri koyar.';

  @override
  String get settingsStorageUsageTitle => 'Depolama kullanımı';

  @override
  String get settingsStorageUsageDescription =>
      'CopyPaste’in bu cihazda kullandığı alan.';

  @override
  String get settingsStorageUsageUnavailable => 'Depolama kullanımı okunamadı.';

  @override
  String get settingsStorageHistory => 'Geçmiş';

  @override
  String get settingsStorageFiles => 'Dosyalar';

  @override
  String get settingsStorageCaches => 'Önbellek';

  @override
  String get settingsStorageUpgradeBackups => 'Yükseltme yedekleri';

  @override
  String get settingsStorageOther => 'Günlükler, modüller ve ayarlar';

  @override
  String get settingsStorageTotal => 'Toplam';

  @override
  String get settingsClearCacheTitle => 'Önbelleği temizle';

  @override
  String get settingsClearCacheDescription =>
      'Önizlemeleri ve geçici dosyaları kaldırır. Geçmiş korunur.';

  @override
  String get settingsClearCacheAction => 'Temizle';

  @override
  String get settingsClearCacheDoneTitle => 'Önbellek temizlendi';

  @override
  String get settingsClearCacheDoneMessage =>
      'Önizlemeler gerektiğinde yeniden oluşturulur.';

  @override
  String get settingsClearCacheFailed => 'Önbellek temizlenemedi.';

  @override
  String get settingsDataFolderTitle => 'Veri klasörü';

  @override
  String get settingsDataFolderDescription =>
      'Geçmişin, yedeklerin ve modüllerin konumunu gösterir.';

  @override
  String get settingsLogsFolderTitle => 'Günlük klasörü';

  @override
  String get settingsOpenFolderAction => 'Aç';

  @override
  String get settingsOpenFolderFailed => 'Klasör açılamadı.';

  @override
  String get settingsConfirmDeleteTitle => 'Silmeden önce onayla';

  @override
  String get settingsConfirmDeleteDescription =>
      'Tek öğeyi silmeden önce sor. Birden fazlasını silmek her zaman sorar.';

  @override
  String get settingsUpgradeBackupsTitle => 'Yükseltme yedekleri';

  @override
  String get settingsUpgradeBackupsDescription =>
      'Veri yükseltmelerinden önce alınan şifreli yedekler. Son 5 tanesi saklanır.';

  @override
  String get settingsUpgradeBackupsEmpty => 'Henüz yükseltme yedeği yok.';

  @override
  String settingsUpgradeBackupEntry(String date, String size) {
    return '$date · $size';
  }

  @override
  String get settingsUpgradeBackupRestoreAction => 'Geri yükle';

  @override
  String get settingsUpgradeBackupRestoreTitle => 'Bu yedek geri yüklensin mi?';

  @override
  String settingsUpgradeBackupRestoreMessage(String date) {
    return 'Geçmiş, $date tarihinde alınan kopyayla değiştirilir. Sonradan eklenen öğeler kaldırılır.';
  }

  @override
  String get settingsDownloadUpdatesTitle => 'Güncellemeleri arka planda indir';

  @override
  String get settingsDownloadUpdatesDescription =>
      'Güncellemeleri önceden indirip doğrular, kurulum hemen başlar.';

  @override
  String get settingsWhatsNewTitle => 'Yenilikler';

  @override
  String get settingsWhatsNewDescription => 'Bu sürümün sürüm notları';

  @override
  String get settingsDocumentationTitle => 'Belgeler';

  @override
  String get settingsDocumentationDescription =>
      'Kılavuzlar ve sık sorulan soruların yanıtları';

  @override
  String get settingsReportProblemTitle => 'Sorun bildir';

  @override
  String get settingsReportProblemDescription =>
      'Önceden doldurulmuş bir GitHub sorunu açar; ne ekleyeceğinizi siz seçersiniz';

  @override
  String get settingsOpenPageAction => 'Aç';

  @override
  String get settingsReportProblemAction => 'Bildir';

  @override
  String get settingsHelpKeywords =>
      'yardım geri bildirim hata değişiklikler help feedback bug issue changelog github';

  @override
  String get settingsPageOpenFailed => 'Sayfa tarayıcıda açılamadı.';

  @override
  String settingsUpdateDownloadedReady(String available) {
    return 'CopyPaste $available indirildi ve kuruluma hazır.';
  }

  @override
  String get devicesSpaceTitle => 'Alanınız';

  @override
  String get devicesLocalNetworkTitle => 'Yakındaki cihazlar';

  @override
  String get devicesLocalNetworkDescription =>
      'Bu Wi-Fi\'da eşleme ve eşitleme için gerekli';

  @override
  String devicesSpaceSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cihaz',
      one: 'Yalnızca bu cihaz',
    );
    return '$_temp0';
  }

  @override
  String get devicesSpaceKeyPending =>
      'Çevrimdışı cihazlar çevrimiçi olduklarında yeni anahtarı alır.';

  @override
  String get devicesSpaceWaitingForKey => 'Yeni anahtar gerekli';

  @override
  String get devicesNewBadge => 'Yeni';

  @override
  String devicesAddedBy(String name) {
    return '$name ekledi';
  }

  @override
  String get devicesJoinedWithAccount => 'Bulut hesabıyla katıldı';

  @override
  String get devicesSpaceRemovedTitle => 'Bir alanda değil';

  @override
  String get devicesSpaceRemovedMessage =>
      'Bu cihaz kaldırıldı veya alandan ayrıldı. Geçmişi burada kalır.';

  @override
  String get devicesSpaceJoin => 'Bir alana katıl';

  @override
  String get devicesRemoveFromSpace => 'Alandan kaldır';

  @override
  String devicesRemoveDialogTitle(String device) {
    return '$device kaldırılsın mı?';
  }

  @override
  String get devicesRemoveDialogMessage =>
      'Tüm cihazlarınızdan kaldırılır ve bundan sonra eşitlenen hiçbir şeyi okuyamaz.';

  @override
  String get devicesRemoveKeepPrompt =>
      'Bu cihazlar da kaldırılır. Tutmak istediklerinizi işaretleyin.';

  @override
  String get devicesRemoveNewPassphrase =>
      'Yeni eşitleme parolası, örneğin rastgele dört kelime';

  @override
  String get devicesRemoveNewPassphraseHint =>
      'Kaldırılan cihaz parolanızı ve oturumunuzu biliyor.';

  @override
  String get devicesRemoveSignOutOthers =>
      'Diğer cihazların bulut hesabından çıkışını yap';

  @override
  String get devicesPassphraseTooShort => 'En az 12 karakter kullanın.';

  @override
  String get devicesLeaveSpace => 'Alandan ayrıl';

  @override
  String get devicesLeaveDialogTitle => 'Bu alandan ayrılınsın mı?';

  @override
  String get devicesLeaveDialogMessage =>
      'Diğer cihazlarınız bu cihazı kaldırır. Geçmişi burada kalır.';

  @override
  String get devicesLeave => 'Ayrıl';

  @override
  String get onboardingSpaceTitle => 'Cihazlarınız';

  @override
  String get onboardingSpaceSubtitle =>
      'Panoyu kendi cihazlarınız arasında eşitleyin. Her şey şifreli kalır.';

  @override
  String get onboardingDevicesFirstTitle => 'Bu ilk cihazım';

  @override
  String get onboardingDevicesFirstDescription =>
      'Diğerlerini daha sonra Cihazlar bölümünden eşleyin.';

  @override
  String get onboardingDevicesPairTitle => 'Başka bir cihazla eşle';

  @override
  String get onboardingDevicesPairDescription =>
      'CopyPaste o cihazda zaten kurulu.';

  @override
  String get onboardingSpaceLater => 'Daha sonra';

  @override
  String get onboardingBadgeSetup => 'Kurulum';

  @override
  String get onboardingBadgeDevices => 'Cihazlar';

  @override
  String get onboardingPairSkip => 'Daha sonra';

  @override
  String get onboardingPairInterruptedTitle => 'Eşleme tamamlanmadı';

  @override
  String get onboardingPairInterruptedMessage =>
      'Tekrar deneyin ya da devam edip daha sonra Cihazlar bölümünden eşleyin.';

  @override
  String get settingsSectionShortcuts => 'Kısayollar';

  @override
  String get settingsSectionShortcutsSummary =>
      'Genel klavye kısayolları. Kullanmadıklarınızı kapatın.';

  @override
  String get shortcutsTitle => 'Klavye kısayolları';

  @override
  String get shortcutsSettingDescription =>
      'Uygulamanın tüm kısayolları tek listede';

  @override
  String get shortcutsShowAction => 'Göster';

  @override
  String get shortcutsRefresh => 'Yenile';

  @override
  String get shortcutsCloseOverlay => 'Paneli veya sayfayı kapat';

  @override
  String get shortcutsFullScreen => 'Tam ekran';

  @override
  String get shortcutsCloseWindow => 'Pencereyi kapat';

  @override
  String get shortcutsMoveSelection => 'Önceki veya sonraki öğe';

  @override
  String get shortcutsFirstLast => 'İlk veya son öğe';

  @override
  String get shortcutsPage => 'Önceki veya sonraki sayfa';

  @override
  String get shortcutsSelectAll => 'Tümünü seç';

  @override
  String get shortcutsInvertPaste => 'Yapıştırmak yerine kopyala veya tersi';

  @override
  String get shortcutsPickClip => '1-9 numaralı öğeyi yapıştır';

  @override
  String get shortcutsNextTab => 'Sonraki veya önceki sekme';

  @override
  String get settingsShortcutEnabledLabel => 'Bu kısayolu kapat';

  @override
  String get settingsWelcomeTourTitle => 'Karşılama turu';

  @override
  String get settingsWelcomeTourDescription =>
      'İlk kurulumu yeniden gözden geçirin.';

  @override
  String get settingsWelcomeTourAction => 'Yeniden göster';

  @override
  String get modulesDetails => 'Ayrıntılar';

  @override
  String get modulesDetailsInstructions => 'Nasıl kullanılır';

  @override
  String get modulesDetailsFeatures => 'Neler ekler';

  @override
  String get modulesDetailsSearch =>
      'Yerel bir modelle öğeleri anlamına göre bulur.';

  @override
  String get modulesDetailsPermissions => 'İzinler';

  @override
  String get modulesDetailsPermissionsPending =>
      'Kurulumdan sonra listelenir. Modülü etkinleştirirken onaylarsınız.';

  @override
  String get modulesDetailsNoPermissions => 'İzin gerektirmez.';

  @override
  String get modulesDetailsInformation => 'Bilgiler';

  @override
  String get modulesDetailsVersion => 'Sürüm';

  @override
  String get modulesDetailsSize => 'Boyut';

  @override
  String get modulesDetailsRequirements => 'Gereksinimler';

  @override
  String get modulesDetailsStatus => 'Durum';

  @override
  String get errorUnexpected => 'Bir sorun oluştu. Tekrar deneyin.';

  @override
  String get errorRuntimeUnavailable =>
      'CopyPaste arka planda çalışmıyor. Uygulamayı yeniden başlatın.';

  @override
  String get errorRuntimeStartFailed =>
      'CopyPaste arka plan hizmetini başlatamadı. Uygulamayı yeniden başlatın.';

  @override
  String get errorRuntimeStarting =>
      'CopyPaste hâlâ başlatılıyor. Birazdan tekrar deneyin.';

  @override
  String get errorRuntimeTimeout =>
      'CopyPaste zamanında yanıt vermedi. Tekrar deneyin.';

  @override
  String get errorRuntimeMismatch =>
      'CopyPaste güncellendi. Tamamlamak için uygulamayı yeniden başlatın.';

  @override
  String get errorPeerUnreachable =>
      'Diğer cihaza ulaşılamadı. Çevrimiçi olduğunu kontrol edin.';

  @override
  String get errorPeerVersion =>
      'Diğer cihazda uyumsuz bir CopyPaste sürümü var. Her iki cihazı da güncelleyin.';

  @override
  String get errorRateLimited =>
      'Çok fazla deneme. Biraz bekleyip tekrar deneyin.';

  @override
  String get errorPairingLimit =>
      'En fazla 16 cihaz eşlenebilir. Önce birini kaldırın.';

  @override
  String devicesSyncFailedWith(String devices) {
    return 'Şu cihazlarla eşitlenemedi: $devices.';
  }

  @override
  String get transfersUnavailableTitle => 'Aktarımlar yüklenemedi';

  @override
  String get historyTagsLoadFailedTitle => 'Etiketler yüklenemedi';

  @override
  String get settingsEraseAllDataTitle => 'Tüm verileri sil';

  @override
  String get settingsEraseAllDataDescription =>
      'Geçmişi, ayarları ve şifreleme anahtarını siler, ardından CopyPaste\'i kapatır.';

  @override
  String get settingsEraseAllDataAction => 'Tümünü sil';

  @override
  String get settingsEraseAllDataConfirmTitle =>
      'Tüm CopyPaste verileri silinsin mi?';

  @override
  String get settingsEraseAllDataConfirmMessage =>
      'Bu cihazdaki geçmiş, dosyalar, ayarlar ve şifreleme anahtarı silinecek ve CopyPaste kapanacak. Eşleştirilmiş cihazlar ve buluttaki kopyalar korunur. Bu işlem geri alınamaz.';

  @override
  String get settingsEraseAllDataFailed =>
      'Bazı CopyPaste verileri silinemedi.';
}
