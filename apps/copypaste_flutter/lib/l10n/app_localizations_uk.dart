// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get commonCancel => 'Скасувати';

  @override
  String get commonClose => 'Закрити';

  @override
  String get commonDone => 'Готово';

  @override
  String get commonRetry => 'Спробувати ще раз';

  @override
  String get commonTryAgain => 'Спробувати ще раз';

  @override
  String get commonCopy => 'Скопіювати';

  @override
  String get commonDelete => 'Видалити';

  @override
  String get commonSave => 'Зберегти';

  @override
  String get commonContinue => 'Продовжити';

  @override
  String get commonBack => 'Назад';

  @override
  String get commonOpenSettings => 'Відкрити налаштування';

  @override
  String get commonLoading => 'Завантаження';

  @override
  String get commonApply => 'Застосувати';

  @override
  String get commonClear => 'Очистити';

  @override
  String get commonUndo => 'Скасувати';

  @override
  String get commonPin => 'Закріпити';

  @override
  String get commonEnable => 'Увімкнути';

  @override
  String get commonChoose => 'Вибрати';

  @override
  String get commonListSeparator => ', ';

  @override
  String get commonDetailSeparator => ' · ';

  @override
  String get settingsLanguageTitle => 'Мова';

  @override
  String get settingsLanguageDescription =>
      'Виберіть мову інтерфейсу CopyPaste.';

  @override
  String get settingsLanguageSystem => 'Як у системі';

  @override
  String get settingsLanguageKeywords =>
      'мова локаль переклад інтерфейс language locale translation interface';

  @override
  String get settingsRuntimeLaunchAtLoginUpdateFailed =>
      'Не вдалося змінити запуск під час входу. Спробуйте ще раз.';

  @override
  String get settingsRuntimeStartupSettingsOpenFailed =>
      'Не вдалося відкрити системні налаштування автозапуску.';

  @override
  String get settingsRuntimeRefreshFailed =>
      'Не вдалося оновити налаштування. Спробуйте ще раз.';

  @override
  String get settingsRuntimeAppAlreadyExcluded => 'Цю програму вже виключено.';

  @override
  String get settingsRuntimeChangeFailed =>
      'Не вдалося виконати запитану зміну.';

  @override
  String get settingsRuntimeCapturePermissionsIncomplete =>
      'Щоб відновити запис буфера обміну, надайте всі потрібні дозволи.';

  @override
  String get settingsRuntimeCaptureStopUnconfirmed =>
      'Запис буфера обміну призупинено. Служба запису Android не підтвердила зупинку.';

  @override
  String get settingsRuntimeNotificationPermissionRequired =>
      'Щоб увімкнути сповіщення про запис, потрібен дозвіл на сповіщення.';

  @override
  String get settingsRuntimeSavedSettingsUnreadable =>
      'CopyPaste не вдалося прочитати збережені налаштування. Застосовано захисні значення; перегляньте й збережіть свої параметри, щоб відновити їх.';

  @override
  String get settingsRuntimeSettingsRecovered =>
      'Нечитабельні налаштування CopyPaste замінено захисними значеннями. Перегляньте й збережіть свої параметри, щоб відновити їх.';

  @override
  String get settingsRuntimeExcludedAppIdInvalid =>
      'Ідентифікатор програми не може бути порожнім і має займати не більше 256 байтів.';

  @override
  String get settingsRuntimeExcludedAppsLimit =>
      'Можна виключити до 256 програм.';

  @override
  String get settingsRuntimeAutoPasteUpdateFailed =>
      'Не вдалося змінити автовставлення.';

  @override
  String get settingsRuntimeShortcutRegisterFailed =>
      'Не вдалося зареєструвати це скорочення.';

  @override
  String get settingsRuntimeShortcutPauseFailed =>
      'Не вдалося тимчасово вимкнути поточне скорочення.';

  @override
  String get settingsRuntimeShortcutRestoreFailed =>
      'Не вдалося відновити скорочення.';

  @override
  String get settingsRuntimeQuickPasteOpenFailed =>
      'Не вдалося відкрити Quick Paste.';

  @override
  String get settingsRuntimeAccessibilityRequestFailed =>
      'Не вдалося запитати дозвіл «Універсальний доступ».';

  @override
  String get settingsRuntimeLinuxIntegrationRefreshFailed =>
      'Не вдалося оновити стан інтеграції з Linux.';

  @override
  String get settingsRuntimeClipboardInputNotGranted =>
      'Дозвіл на введення з буфера обміну не надано.';

  @override
  String get settingsRuntimeClipboardInputRequestFailed =>
      'Не вдалося запитати дозвіл на введення з буфера обміну.';

  @override
  String get settingsRuntimeDesktopIntegrationSetupOpenFailed =>
      'Не вдалося відкрити налаштування інтеграції з робочим середовищем.';

  @override
  String get settingsRuntimeTextHistoryFileType => 'Текстова історія CopyPaste';

  @override
  String get settingsRuntimeEncryptedBackupFileType =>
      'Зашифрована резервна копія CopyPaste';

  @override
  String get settingsPortableBackupFileType =>
      'Переносна резервна копія CopyPaste';

  @override
  String get settingsRuntimeNotificationImage => 'Зображення';

  @override
  String settingsRuntimeNotificationImageSize(int width, int height) {
    return 'Зображення · $width × $height';
  }

  @override
  String get settingsRuntimeNotificationFile => 'Файл';

  @override
  String get updateRestoreInstallationFailed =>
      'CopyPaste не вдалося відновити встановлення оновлення.';

  @override
  String get updateLinuxAutomaticUnsupported =>
      'Це встановлення для Linux не оновлюється автоматично.';

  @override
  String get updateMacosPackageMissing =>
      'Цей випуск не містить підписаного пакета оновлення для macOS.';

  @override
  String get updateInstalledVersionInvalid =>
      'Встановлена версія CopyPaste недійсна.';

  @override
  String get updateCheckUnreachable =>
      'CopyPaste не вдалося з’єднатися з GitHub, щоб перевірити оновлення.';

  @override
  String get updateCheckTimedOut => 'Час очікування перевірки оновлень минув.';

  @override
  String get updateCheckDeviceFailed =>
      'CopyPaste не вдалося перевірити оновлення на цьому пристрої.';

  @override
  String get updateCheckFailed => 'CopyPaste не вдалося перевірити оновлення.';

  @override
  String get updateDownloadFailed =>
      'CopyPaste не вдалося завантажити оновлення.';

  @override
  String get updateDownloadTimedOut =>
      'Час очікування завантаження оновлення минув.';

  @override
  String get updateInstallFailed =>
      'CopyPaste не вдалося встановити оновлення.';

  @override
  String get updateContinueInAndroidInstaller =>
      'Продовжте в системному інсталяторі Android.';

  @override
  String get updateContinueInPackageManager =>
      'Продовжте в системному менеджері пакетів.';

  @override
  String get updateInstallerStarting => 'Інсталятор запускається.';

  @override
  String get updatePermissionRequiredAndroid =>
      'Дозвольте CopyPaste встановлювати програми в налаштуваннях Android, а потім продовжте.';

  @override
  String get updatePermissionRequiredLinux =>
      'Пройдіть автентифікацію в системному менеджері пакетів, щоб встановити це оновлення.';

  @override
  String get updatePermissionRequired =>
      'Дозвольте CopyPaste встановити це оновлення, а потім продовжте.';

  @override
  String get updateRestartRequired =>
      'Оновлення встановлено. Перезапустіть CopyPaste, щоб почати ним користуватися.';

  @override
  String get updateRestarting => 'Перезапуск CopyPaste.';

  @override
  String get updateRestartFailed =>
      'Не вдалося перезапустити CopyPaste. Спробуйте ще раз.';

  @override
  String get updateReleasePageOpenFailed =>
      'CopyPaste не вдалося відкрити сторінку випуску.';

  @override
  String get updatePackageInvalid =>
      'Завантажене оновлення не є дійсним пакетом CopyPaste.';

  @override
  String get updateSignatureInvalid =>
      'Завантажене оновлення має недійсний підпис.';

  @override
  String get updateDowngradeRefused =>
      'Завантажений пакет не новіший за цю версію.';

  @override
  String get updateHomebrewRequired =>
      'Встановіть CopyPaste через Homebrew, щоб оновлювати програму тут.';

  @override
  String get updateInstallationCancelled => 'Встановлення оновлення скасовано.';

  @override
  String get updateInstallationBlocked =>
      'Захист пристрою (Play Protect, Auto Blocker) заблокував це оновлення. Дозвольте його там, а потім перевірте знову.';

  @override
  String get updateAutoBlockerBlocked =>
      'Samsung Auto Blocker заблокував це оновлення.';

  @override
  String get updateAutoBlockerTitle => 'Вимкніть Auto Blocker';

  @override
  String get updateAutoBlockerDescription =>
      'Після оновлення ввімкніть його знову.';

  @override
  String get updateDeveloperUnverified =>
      'Android заблокував оновлення: розробника не верифіковано.';

  @override
  String get updateVerificationUnavailable =>
      'Android не зміг перевірити оновлення. Спробуйте знову онлайн.';

  @override
  String get updateUnverifiedAllowTitle =>
      'Дозволити застосунки неверифікованих розробників';

  @override
  String get updateUnverifiedAllowDescription =>
      'У параметрах розробника. Android один раз чекає 24 години.';

  @override
  String get updateInstallGuideAction => 'Інструкція';

  @override
  String get updateAdbInstallTitle => 'Встановити з комп’ютера';

  @override
  String get updateInstallationConflict =>
      'Оновлення конфліктує зі встановленою програмою.';

  @override
  String get updateInstallationIncompatible =>
      'Оновлення несумісне з цим пристроєм.';

  @override
  String get updateInstallationStorage =>
      'Звільніть місце в пам’яті, щоб встановити оновлення.';

  @override
  String get updateInstallationInterrupted =>
      'Встановлення оновлення перервано. Спробуйте ще раз.';

  @override
  String get updateInstallationBusy => 'Встановлення оновлення вже триває.';

  @override
  String get updatePackageDetailsInvalid =>
      'Відомості про пакет оновлення недійсні.';

  @override
  String get updateIntegrityCheckFailed =>
      'Завантажене оновлення не пройшло перевірку цілісності.';

  @override
  String get updateInstallerLaunchFailed =>
      'CopyPaste не вдалося запустити системний інсталятор.';

  @override
  String get updateInstallLocationTranslocated =>
      'Перемістіть CopyPaste до папки «Програми» й відкрийте звідти, щоб оновити.';

  @override
  String get updateInstallLocationUnwritable =>
      'CopyPaste не може замінити себе в поточній папці. Скористайтеся сторінкою випуску, щоб оновити.';

  @override
  String get updateReplacementBlocked =>
      'Система macOS заблокувала заміну CopyPaste. Дозвольте її в налаштуваннях «Керування програмами» або скористайтеся сторінкою випуску.';

  @override
  String get updatePackageNotDownloadable =>
      'Ця платформа не використовує пакет оновлення для завантаження.';

  @override
  String get updatePackageSizeInvalid => 'Недійсний розмір пакета оновлення.';

  @override
  String get updateUpdaterSignatureInvalid =>
      'Завантажене оновлення має недійсний підпис засобу оновлення.';

  @override
  String get updatePackageUrlUntrusted => 'Адреса пакета оновлення ненадійна.';

  @override
  String get updateDownloadLeftGitHub =>
      'Завантаження оновлення переспрямовано за межі GitHub.';

  @override
  String get updateDownloadTooManyRedirects =>
      'Завантаження оновлення має забагато переспрямувань.';

  @override
  String get updatePackageTooLarge => 'Пакет оновлення завеликий.';

  @override
  String get updateSignatureSizeInvalid =>
      'Недійсний розмір підпису засобу оновлення.';

  @override
  String get updateMetadataInvalid =>
      'GitHub повернув недійсні метадані оновлення.';

  @override
  String get updateMetadataTooLarge => 'Метадані оновлення завеликі.';

  @override
  String get quickPasteActionFailedTitle => 'Дію не виконано';

  @override
  String get quickPasteOpenAppSemantics => 'Відкрити CopyPaste';

  @override
  String get quickPasteToggleClipDetails =>
      'Показати або сховати відомості про кліп';

  @override
  String get quickPasteSearchPlaceholder => 'Введіть текст для пошуку…';

  @override
  String get quickPasteHistoryUnavailable => 'Історія недоступна';

  @override
  String get quickPasteNoClipsFound => 'Кліпів не знайдено';

  @override
  String get quickPasteLoadMore => 'Завантажити ще';

  @override
  String get quickPasteTransferFailed => 'Помилка';

  @override
  String get quickPasteClipUnavailable => 'Кліп недоступний';

  @override
  String get quickPasteFileFallbackName => 'Файл';

  @override
  String get quickPastePathUnavailable => 'Шлях недоступний';

  @override
  String get quickPasteSettings => 'Налаштування…';

  @override
  String get quickPasteAbout => 'Про програму';

  @override
  String get quickPasteQuit => 'Вийти';

  @override
  String get quickPasteClearHistory => 'Очистити історію…';

  @override
  String get quickPasteClearHistoryTitle => 'Очистити історію?';

  @override
  String get quickPasteClearHistoryMessage =>
      'Закріплені кліпи залишаться. На сполучених пристроях історію теж буде очищено.';

  @override
  String get quickPasteClearHistoryFailed => 'Не вдалося видалити історію.';

  @override
  String get quickPasteAboutDescription =>
      'Приватна історія буфера обміну для macOS, Android, Windows і Linux.';

  @override
  String get quickPasteMoreActions => 'Інші дії';

  @override
  String get quickPasteHintPaste => 'Вставити';

  @override
  String get quickPasteHintPlainText => 'Звичайний текст';

  @override
  String get quickPasteHintTransform => 'Перетворити';

  @override
  String get transfersTitle => 'Передавання';

  @override
  String transfersActiveTooltip(int count, String written, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count активного передавання',
      many: '$count активних передавань',
      few: '$count активні передавання',
      one: '$count активне передавання',
    );
    return '$_temp0 · $written / $total';
  }

  @override
  String transfersActiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count активного',
      many: '$count активних',
      few: '$count активні',
      one: '$count активне',
    );
    return '$_temp0';
  }

  @override
  String get transfersShowLatest => 'Останні';

  @override
  String get transfersShowEarlier => 'Раніші';

  @override
  String get transfersClearCompletedHistory => 'Очистити історію';

  @override
  String get transfersEmptyTitle => 'Немає передавань';

  @override
  String get transfersEmptyMessage =>
      'Тут з’являтимуться імпортовані файли, завантаження й вихідні передавання.';

  @override
  String transfersSpeed(String size) {
    return '$size/с';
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
  String get transfersRemoveFromHistory => 'Вилучити з історії';

  @override
  String get transfersCancelDownload => 'Скасувати завантаження';

  @override
  String get transfersShowFile => 'Показати файл';

  @override
  String get transfersHiddenFile => 'Прихований файл';

  @override
  String get transfersPhaseSending => 'Надсилання';

  @override
  String get transfersPhaseDownloading => 'Завантаження';

  @override
  String get transfersPhaseAdding => 'Додавання';

  @override
  String get transfersPhaseAdded => 'Додано';

  @override
  String get transfersPhaseSent => 'Надіслано';

  @override
  String get transfersPhaseCompleted => 'Завершено';

  @override
  String get transfersPhaseCancelled => 'Скасовано';

  @override
  String get transfersPhaseInterrupted => 'Перервано';

  @override
  String get transfersPhaseFailed => 'Помилка';

  @override
  String get transfersUpdatesUnavailable =>
      'Оновлення стану передавань недоступні. Відкрийте знову, щоб оновити.';

  @override
  String get transfersUpdatesLoadFailed =>
      'Не вдалося завантажити оновлення стану передавань.';

  @override
  String get transfersRetryFailed =>
      'Не вдалося повторити передавання цього файлу.';

  @override
  String get transfersClearHistoryFailed =>
      'Не вдалося очистити історію передавань.';

  @override
  String get transfersRemoveRecordFailed =>
      'Не вдалося вилучити цей запис історії.';

  @override
  String get transfersCancelFailed =>
      'Не вдалося скасувати передавання. Можливо, воно ще триває.';

  @override
  String get transfersSavedFileUnavailable =>
      'Збережений файл недоступний. Можливо, його переміщено або видалено.';

  @override
  String notificationsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count непрочитаного сповіщення',
      many: '$count непрочитаних сповіщень',
      few: '$count непрочитані сповіщення',
      one: '$count непрочитане сповіщення',
      zero: 'Сповіщення',
    );
    return '$_temp0';
  }

  @override
  String get notificationsTitle => 'Сповіщення';

  @override
  String get notificationsClearRead => 'Очистити прочитані сповіщення';

  @override
  String get notificationsEmptyTitle => 'Немає сповіщень';

  @override
  String get notificationsEmptyMessage =>
      'Тут з’являтимуться запити на сполучення та їхні результати.';

  @override
  String get notificationsSystemAlertTitle => 'Системні сповіщення';

  @override
  String get notificationsReview => 'Переглянути';

  @override
  String get notificationsConnectionRequest => 'Запит на сполучення';

  @override
  String get notificationsConfirmConnection => 'Підтвердьте сполучення';

  @override
  String get notificationsDeviceConnected => 'Пристрій сполучено';

  @override
  String get notificationsConnectionRejected => 'Сполучення відхилено';

  @override
  String get notificationsConnectionCancelled => 'Сполучення скасовано';

  @override
  String get notificationsConnectionRequestExpired =>
      'Термін дії запиту на сполучення минув';

  @override
  String get notificationsConnectionFailed => 'Не вдалося сполучити';

  @override
  String get notificationsNearbyDevice => 'Пристрій поблизу';

  @override
  String get notificationsPermissionDenied =>
      'Дозвольте системні сповіщення в налаштуваннях ОС, щоб отримувати запити у фоновому режимі.';

  @override
  String get notificationsAllow => 'Дозволити сповіщення';

  @override
  String get notificationsSystemUnavailable =>
      'Системні сповіщення недоступні. Запити на сполучення залишаються тут.';

  @override
  String get platformCaptureStateUnavailable => 'Недоступно';

  @override
  String get platformCaptureStatePaused => 'Призупинено';

  @override
  String get platformCaptureStateRunning => 'Запис триває';

  @override
  String get platformCaptureStateHeld => 'Заблоковано';

  @override
  String get platformCaptureStateStopped => 'Не запущено';

  @override
  String get platformCaptureActionUnavailable => 'Запис недоступний';

  @override
  String get platformCaptureActionResume => 'Відновити запис';

  @override
  String get platformCaptureActionPause => 'Призупинити запис';

  @override
  String get platformCaptureActionShowCause =>
      'Показати, чому запис заблоковано';

  @override
  String get platformCaptureActionResumeStopped =>
      'Відновити запис (не запущено)';

  @override
  String get platformTraySettings => 'Налаштування';

  @override
  String get platformTrayQuit => 'Вийти';

  @override
  String get platformWindowControlsUnavailable =>
      'Керування вікнами недоступне. Вікно CopyPaste залишатиметься видимим.';

  @override
  String get platformTrayUnavailable =>
      'Системний трей недоступний. Не закривайте CopyPaste, а потім спробуйте ще раз або вийдіть.';

  @override
  String get platformQuitFailed => 'Не вдалося вийти з CopyPaste.';

  @override
  String get platformVisibilityChangeFailed =>
      'Не вдалося змінити видимість програми. Спробуйте ще раз.';

  @override
  String get platformCaptureNotificationTitle => 'Буфер обміну збережено';

  @override
  String get platformCaptureNotificationBody =>
      'До CopyPaste додано новий кліп.';

  @override
  String get captureTooLargeTitle => 'Копію не збережено: завелика';

  @override
  String get platformPairingNotificationTitle => 'Запит на сполучення';

  @override
  String platformPairingNotificationBody(String peerName) {
    return '$peerName хоче сполучитися. Відкрийте CopyPaste, щоб порівняти код і підтвердити.';
  }

  @override
  String get platformPairingNotificationChannelName =>
      'Запити на сполучення пристроїв';

  @override
  String get platformPairingNotificationChannelDescription =>
      'Запити на сполучення з пристроями поблизу';

  @override
  String get platformNotificationDefaultAction => 'Відкрити';

  @override
  String get platformFilesSelectionFailed => 'Не вдалося вибрати файли.';

  @override
  String get platformFilesOnlyRegular =>
      'Можна імпортувати лише звичайні файли.';

  @override
  String get platformFilePickerBusy => 'Вікно вибору файлів уже відкрите.';

  @override
  String get platformFilePickerClosed => 'Вікно вибору файлів закрито.';

  @override
  String get platformFolderSelectionFailed => 'Не вдалося вибрати папку.';

  @override
  String get platformFolderUnavailable =>
      'Не вдалося використати вибрану папку.';

  @override
  String get platformFileOverSizeLimit =>
      'Файл перевищує ліміт розміру, заданий у Налаштуваннях.';

  @override
  String get platformFileReadFailed =>
      'Не вдалося прочитати файл. Перевірте доступ і вільне місце.';

  @override
  String get platformSelectedFilesUnreadable =>
      'Не вдалося прочитати вибрані файли.';

  @override
  String get platformModulesUnavailable =>
      'Модулі недоступні на цьому пристрої.';

  @override
  String get platformSmsAccessConfigureFailed =>
      'Не вдалося налаштувати доступ до SMS.';

  @override
  String get platformSmsAccessVerifyFailed =>
      'Не вдалося перевірити доступ до SMS.';

  @override
  String get platformSmsAppMissing => 'Спершу встановіть CopyPaste SMS.';

  @override
  String get platformSmsShizukuUnavailable =>
      'Запустіть Shizuku або скористайтеся командами ADB.';

  @override
  String get platformSmsAccessDenied =>
      'Доступ до SMS не надано. Перевірте дозволи або скористайтеся ADB.';

  @override
  String get platformSmsAppDownloadFailed =>
      'Не вдалося відкрити завантаження CopyPaste SMS.';

  @override
  String get platformUpdatesUnavailableHere =>
      'Оновлення програми тут недоступні.';

  @override
  String get platformUpdateVersionUnavailable =>
      'Встановлена версія недоступна.';

  @override
  String get platformUpdatesUnavailableInstallation =>
      'Оновлення програми недоступні для цього встановлення.';

  @override
  String get platformUpdateLinuxUnsupported =>
      'Це встановлення для Linux не оновлюється автоматично.';

  @override
  String get platformUpdateLinuxArchitectureMismatch =>
      'Це оновлення для Linux не відповідає архітектурі системи.';

  @override
  String get platformUpdateMacosUnsupported =>
      'Це встановлення для macOS не оновлюється автоматично.';

  @override
  String get platformUpdateUnsignedInstallation =>
      'Встановіть підписаний випуск CopyPaste, щоб оновлювати його тут.';

  @override
  String get platformUpdateAppImageNotWritable =>
      'Встановіть CopyPaste як AppImage із правом запису, щоб оновлювати тут.';

  @override
  String get platformUpdateArchitectureUnsupported =>
      'Автоматичні оновлення недоступні для цієї архітектури.';

  @override
  String get platformUpdatePackageSourceMissing =>
      'Це встановлення не має довіреного джерела пакета.';

  @override
  String get platformUpdatePackageSourceInvalid =>
      'Дані пакета цього встановлення недійсні.';

  @override
  String get platformUpdatePackageKitUnavailable =>
      'Служба PackageKit недоступна.';

  @override
  String get platformUpdatePackageKitUnsupported =>
      'PackageKit не може встановлювати локальні пакети в цій системі.';

  @override
  String get platformUpdateStartFailed =>
      'CopyPaste не вдалося розпочати оновлення.';

  @override
  String get platformGlobalShortcutDescription => 'Відкрити Quick Paste';

  @override
  String get settingsSectionGeneral => 'Загальні';

  @override
  String get settingsSectionAppearance => 'Вигляд';

  @override
  String get settingsThemeTitle => 'Тема';

  @override
  String get settingsThemeDescription => 'Світла, темна або як у системі.';

  @override
  String get settingsThemeKeywords => 'темна тема світла тема колірна схема';

  @override
  String get settingsThemeSystem => 'Системна';

  @override
  String get settingsThemeLight => 'Світла';

  @override
  String get settingsThemeDark => 'Темна';

  @override
  String get settingsAccentTitle => 'Колір акценту';

  @override
  String get settingsAccentDescription => 'Підсвічує вибране й поточне місце.';

  @override
  String get settingsAccentKeywords => 'колір підсвічування відтінок';

  @override
  String get settingsAccentSystem => 'Системний';

  @override
  String get settingsAccentStandard => 'Стандартний';

  @override
  String get settingsAccentPurple => 'Фіолетовий';

  @override
  String get settingsAccentPink => 'Рожевий';

  @override
  String get settingsAccentRed => 'Червоний';

  @override
  String get settingsAccentOrange => 'Помаранчевий';

  @override
  String get settingsAccentYellow => 'Жовтий';

  @override
  String get settingsAccentGreen => 'Зелений';

  @override
  String get settingsAccentTeal => 'Бірюзовий';

  @override
  String get settingsAccentGraphite => 'Графітовий';

  @override
  String get settingsSectionClipboard => 'Буфер обміну';

  @override
  String get settingsSectionPrivacy => 'Приватність';

  @override
  String get settingsSectionQuickPaste => 'Quick Paste';

  @override
  String get settingsSectionSync => 'Синхронізація';

  @override
  String get settingsSectionNotifications => 'Сповіщення';

  @override
  String get settingsSectionData => 'Дані';

  @override
  String get settingsSectionModules => 'Модулі';

  @override
  String get settingsSectionRules => 'Правила вмісту';

  @override
  String get settingsSectionRulesSummary =>
      'Автоматично додавайте теги, пропускайте, захищайте або видаляйте кліпи за часом.';

  @override
  String get settingsSectionQuickAccess => 'Швидкий доступ';

  @override
  String get settingsSectionTransforms => 'Перетворення тексту';

  @override
  String get settingsGroupApp => 'Програма';

  @override
  String get settingsGroupCapture => 'Запис';

  @override
  String get settingsGroupPasting => 'Вставлення';

  @override
  String get settingsGroupSyncAndData => 'Синхронізація та дані';

  @override
  String get settingsGroupExtensions => 'Розширення';

  @override
  String get settingsGroupSupport => 'Підтримка';

  @override
  String get pasteQueueSettingsTitle => 'Paste Queue';

  @override
  String get pasteQueueSettingsSummary =>
      'Збирайте кілька кліпів і вставляйте їх по черзі.';

  @override
  String pasteQueuePasted(int position, int total) {
    return 'Вставлено $position з $total';
  }

  @override
  String pasteQueueCopied(int position, int total) {
    return 'Кліп $position з $total у буфері обміну';
  }

  @override
  String pasteQueuePastedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вставлено $count кліпу',
      many: 'Вставлено $count кліпів',
      few: 'Вставлено $count кліпи',
      one: 'Вставлено $count кліп',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueCopiedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кліпу в буфері обміну',
      many: '$count кліпів у буфері обміну',
      few: '$count кліпи в буфері обміну',
      one: '$count кліп у буфері обміну',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueFinished => 'Чергу завершено';

  @override
  String pasteQueueAdded(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Додано, у черзі $total',
      many: 'Додано, у черзі $total',
      few: 'Додано, у черзі $total',
      one: 'Додано, у черзі $total',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueNothingToPaste => 'Черга порожня, нічого не вставлено';

  @override
  String get pasteQueueMixed =>
      '«Вставити все» працює лише з чергою тільки з тексту або тільки з файлів';

  @override
  String get pasteQueueSeveralFiles => 'Вставляйте файли по одному.';

  @override
  String pasteQueueUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кліпу більше недоступні',
      many: '$count кліпів більше недоступні',
      few: '$count кліпи більше недоступні',
      one: '$count кліп більше недоступний',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCopyOnlyTitle => '«Вставити наступний» лише копіює';

  @override
  String get pasteQueueAccessibilityMessage =>
      'Кліп скопійовано. Дозвольте «Універсальний доступ», щоб вставляти автоматично.';

  @override
  String get pasteQueuePasteUnsupported =>
      'Не вдалося вставити автоматично. Кліп скопійовано.';

  @override
  String get pasteQueueTargetElevated =>
      'Не можна вставити в програму адміністратора. Кліп скопійовано.';

  @override
  String get pasteQueueNoTarget =>
      'Немає програми для вставлення. Кліп скопійовано.';

  @override
  String get pasteQueueCollectingStarted => 'Збирання кліпів';

  @override
  String get pasteQueueCollectingStopped => 'Збирання зупинено';

  @override
  String get pasteQueueFailed => 'Не вдалося виконати дію Paste Queue';

  @override
  String pasteQueueSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count в очікуванні',
      many: '$count в очікуванні',
      few: '$count в очікуванні',
      one: '$count в очікуванні',
    );
    return '$_temp0';
  }

  @override
  String pasteQueueSummaryCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count в очікуванні · Збирання',
      many: '$count в очікуванні · Збирання',
      few: '$count в очікуванні · Збирання',
      one: '$count в очікуванні · Збирання',
    );
    return '$_temp0';
  }

  @override
  String get pasteQueueCollectingLabel => 'Збирання';

  @override
  String get pasteQueueFinishedSummary => 'Завершено';

  @override
  String pasteQueueFull(int max) {
    return 'Черга заповнена ($max)';
  }

  @override
  String get pasteQueueFullMessage => 'Нові кліпи більше не додаються.';

  @override
  String get pasteQueueEmptyTitle => 'Paste Queue порожня';

  @override
  String get pasteQueueEmptyMessage =>
      'Збирайте кліпи або додавайте їх з історії.';

  @override
  String get pasteQueueCollectingEmptyTitle => 'Скопіюйте щось, щоб додати';

  @override
  String get pasteQueueStartCollecting => 'Почати збирання';

  @override
  String get pasteQueueStopCollecting => 'Зупинити збирання';

  @override
  String get pasteQueueLoadFailed => 'Не вдалося завантажити чергу';

  @override
  String get pasteQueuePasteNext => 'Вставити наступний';

  @override
  String get pasteQueueCopyNext => 'Копіювати наступний';

  @override
  String get pasteQueuePasteAll => 'Вставити все';

  @override
  String get pasteQueueCopyAll => 'Копіювати все';

  @override
  String get pasteQueueReverse => 'Обернути порядок';

  @override
  String get pasteQueueStepBack => 'Крок назад';

  @override
  String get pasteQueueSkip => 'Пропустити';

  @override
  String get pasteQueueRemovePasted => 'Прибрати вставлені';

  @override
  String get pasteQueueCleared => 'Чергу очищено';

  @override
  String get pasteQueueUndo => 'Скасувати';

  @override
  String get pasteQueueStartFresh => 'Почати заново';

  @override
  String get pasteQueueAppend => 'Додати в кінець';

  @override
  String get pasteQueueRestartTitle => 'Почати нове збирання?';

  @override
  String get pasteQueueRestartMessage =>
      '«Почати заново» прибирає вставлені кліпи. «Додати в кінець» їх зберігає.';

  @override
  String pasteQueueStale(String time) {
    return 'Черга від $time';
  }

  @override
  String get pasteQueueStatusPasted => 'Вставлено';

  @override
  String get pasteQueueStatusSkipped => 'Пропущено';

  @override
  String get pasteQueueStatusUnavailable => 'Більше недоступний';

  @override
  String get pasteQueueEdited => 'Змінено';

  @override
  String get pasteQueueSecret => 'Секрет';

  @override
  String get pasteQueueKindImage => 'Зображення';

  @override
  String get pasteQueueKindFiles => 'Файли';

  @override
  String pasteQueueRenderedAt(String time) {
    return 'Сформовано о $time';
  }

  @override
  String pasteQueueRowLabel(String position, String content) {
    return 'Кліп $position: $content';
  }

  @override
  String pasteQueueMoved(int position) {
    return 'Переміщено на позицію $position';
  }

  @override
  String get pasteQueueMoveUp => 'Перемістити вгору';

  @override
  String get pasteQueueMoveDown => 'Перемістити вниз';

  @override
  String get pasteQueueMoveToTop => 'На початок';

  @override
  String get pasteQueueMoveToBottom => 'У кінець';

  @override
  String get pasteQueueReorder => 'Перетягніть, щоб змінити порядок';

  @override
  String get pasteQueueMoreActions => 'Інші дії';

  @override
  String get pasteQueuePasteNow => 'Вставити зараз';

  @override
  String get pasteQueueEdit => 'Редагувати текст';

  @override
  String get pasteQueueUseOriginal => 'Використати оригінальний текст';

  @override
  String get pasteQueueRemove => 'Прибрати з черги';

  @override
  String get pasteQueueEditTitle => 'Редагувати текст у черзі';

  @override
  String get pasteQueueEditMessage => 'Зміни стосуються лише цієї черги.';

  @override
  String get pasteQueueShortcutPromptTitle => 'Налаштувати поєднання клавіш';

  @override
  String get pasteQueueShortcutPromptMessage =>
      'Збирайте й вставляйте, не відкриваючи CopyPaste.';

  @override
  String get pasteQueueShortcutToggleCollecting =>
      'Почати або зупинити збирання';

  @override
  String get pasteQueueShortcutPasteNextPlain =>
      'Вставити наступний як звичайний текст';

  @override
  String get pasteQueueShortcutDescription =>
      'Глобальне поєднання клавіш, що працює в будь-якому застосунку.';

  @override
  String get pasteQueueShortcutHeldByApp =>
      'Це поєднання вже використовує інше поєднання клавіш CopyPaste. Попереднє збережено.';

  @override
  String get pasteQueueShortcutInUse =>
      'Цю комбінацію використовує інша програма.';

  @override
  String get pasteQueueShortcutRejected =>
      'Система відхилила це поєднання. Попереднє збережено.';

  @override
  String get pasteQueueShortcutAltGr =>
      'Ctrl+Alt вводить символи в багатьох розкладках. Виберіть іншу.';

  @override
  String get pasteQueueShortcutUnavailable =>
      'Глобальні скорочення недоступні в цьому сеансі.';

  @override
  String get pasteQueueShortcutFailed =>
      'Не вдалося налаштувати це поєднання клавіш.';

  @override
  String get pasteQueueEnableTitle => 'Увімкнути Paste Queue';

  @override
  String get pasteQueueEnableDescription =>
      'Якщо вимкнено, скорочення й збирання не працюють.';

  @override
  String get pasteQueuePasteNextStyleTitle => '«Вставити наступний» виконує';

  @override
  String get pasteQueuePasteIntoApp => 'Вставити в активний застосунок';

  @override
  String get pasteQueueClipboardOnly => 'Лише в буфер обміну';

  @override
  String get pasteQueueInsertTitle => 'Нові кліпи додаються';

  @override
  String get pasteQueueInsertEnd => 'У кінець (першим прийшов — першим вийшов)';

  @override
  String get pasteQueueInsertStart =>
      'На початок (останнім прийшов — першим вийшов)';

  @override
  String get pasteQueueEndBehaviorTitle => 'Після останнього кліпу';

  @override
  String get pasteQueueEndStop => 'Зупинити';

  @override
  String get pasteQueueEndLoop => 'Почати спочатку';

  @override
  String get pasteQueueEndKeepLast => 'Вставляти останній далі';

  @override
  String get pasteQueueSeparatorTitle => 'Роздільник для «Вставити все»';

  @override
  String get pasteQueueSeparatorDescription =>
      'Ставиться між кліпами, коли вставляються всі разом.';

  @override
  String get pasteQueueSeparatorNewLine => 'Новий рядок';

  @override
  String get pasteQueueSeparatorBlankLine => 'Порожній рядок';

  @override
  String get pasteQueueSeparatorTab => 'Табуляція';

  @override
  String get pasteQueueSeparatorSpace => 'Пробіл';

  @override
  String get pasteQueueSeparatorComma => 'Кома';

  @override
  String get pasteQueueSeparatorCommaSpace => 'Кома й пробіл';

  @override
  String get pasteQueueSeparatorNone => 'Немає';

  @override
  String get pasteQueueSeparatorCustom => 'Власний';

  @override
  String get pasteQueueCustomSeparatorPlaceholder =>
      'До 32 символів; можна \\n і \\t';

  @override
  String get pasteQueuePlainTextTitle => 'Завжди вставляти як звичайний текст';

  @override
  String get pasteQueueIdleStopTitle => 'Зупиняти збирання через';

  @override
  String get pasteQueueIdleStopDescription => 'Час без нових кліпів.';

  @override
  String pasteQueueIdleMinutes(int minutes) {
    return '$minutes хв';
  }

  @override
  String get pasteQueueIdleNever => 'Ніколи';

  @override
  String get pasteQueueMaxEntriesTitle => 'Ліміт розміру черги';

  @override
  String get pasteQueueMaxEntriesDescription =>
      'Коли черга заповнена, нові кліпи не додаються.';

  @override
  String get pasteQueueRestoreTitle =>
      'Відновлювати попередній буфер обміну після завершення';

  @override
  String get pasteQueueSettingsKeywords =>
      'paste queue черга збирання порядок поєднання клавіш роздільник';

  @override
  String get settingsSectionAbout => 'Про програму';

  @override
  String get settingsModulesDescription => 'Додаткові функції для CopyPaste.';

  @override
  String get settingsQuickPasteDescription =>
      'Відкривайте історію буфера обміну з будь-якої програми.';

  @override
  String get settingsUnavailableTitle => 'Налаштування недоступні';

  @override
  String get settingsNoResultsTitle => 'Налаштувань не знайдено';

  @override
  String get settingsNoResultsMessage => 'Спробуйте інший запит.';

  @override
  String get settingsAttentionTitle => 'Налаштування потребують уваги';

  @override
  String get settingsSearchPlaceholder => 'Пошук у налаштуваннях';

  @override
  String get settingsBackToSettings => 'Назад до налаштувань';

  @override
  String get settingsStartOnBootTitle => 'Запуск після ввімкнення пристрою';

  @override
  String get settingsStartAtLoginTitle => 'Запуск під час входу';

  @override
  String get settingsStartupSearchDescription =>
      'Автоматично запускати CopyPaste.';

  @override
  String get settingsStartupKeywords =>
      'автозапуск запуск вхід завантаження автоматично startup login boot launch automatically autostart';

  @override
  String get settingsStartupWindowsApproval =>
      'Вимкнено в Диспетчері завдань. Увімкніть CopyPaste у розділі «Настройки → Програми → Автозавантаження».';

  @override
  String get settingsStartupMacApproval =>
      'Дозвольте CopyPaste у розділі «Системні параметри → Загальні → Елементи входу».';

  @override
  String get settingsStartupUnavailable =>
      'Автозапуск недоступний для цього встановлення.';

  @override
  String get settingsStartupAndroidDescription =>
      'Відновлювати фонові служби після перезапуску.';

  @override
  String get settingsShowInDock => 'Показувати в Dock';

  @override
  String get settingsShowInTaskbar => 'Показувати на панелі завдань';

  @override
  String get settingsTaskbarVisibilityDescription =>
      'Показувати значок програми для перемикання між вікнами.';

  @override
  String get settingsTaskbarVisibilityKeywords =>
      'док панель завдань значок програми видимість dock taskbar application icon visibility';

  @override
  String get settingsShowInMenuBar => 'Показувати в смузі меню';

  @override
  String get settingsShowInSystemTray => 'Показувати в системному треї';

  @override
  String get settingsTrayVisibilityDescription =>
      'Показувати швидкий доступ до CopyPaste і керування записом.';

  @override
  String get settingsTrayVisibilityKeywords =>
      'трей смуга меню стан значок видимість tray menu bar menubar status icon visibility';

  @override
  String get settingsLightweightModeTitle => 'Легкий режим';

  @override
  String get settingsLightweightModeDescription =>
      'Закриття вікна зупиняє все, крім запису й синхронізації.';

  @override
  String get settingsLightweightModeKeywords =>
      'легкий закрити вийти фон пам\'ять lightweight close quit background memory';

  @override
  String get settingsModulesSearchDescription =>
      'Встановлюйте, оновлюйте й вилучайте додаткові модулі.';

  @override
  String get settingsModulesKeywords =>
      'функції команди розширення features commands extensions';

  @override
  String get settingsAndroidCaptureTitle => 'Фоновий запис на Android';

  @override
  String get settingsAndroidCaptureSearchDescription =>
      'Повний або обмежений запис із налаштуванням через Shizuku чи ADB.';

  @override
  String get settingsAndroidCaptureKeywords =>
      'фон дозволи налаштування background permissions setup';

  @override
  String get settingsAndroidCaptureDescription =>
      'Повний чи обмежений режим і одноразове налаштування Shizuku або ADB.';

  @override
  String get settingsOpenSetup => 'Налаштувати';

  @override
  String get settingsSaveScreenshotsTitle => 'Зберігати знімки екрана';

  @override
  String get settingsSaveScreenshotsSearchDescription =>
      'Автоматично зберігати нові знімки екрана Android в Історії.';

  @override
  String get settingsSaveScreenshotsKeywords =>
      'зображення фото запис дозволи images photos capture permissions';

  @override
  String get settingsSaveScreenshotsDescription =>
      'Автоматично додавати нові знімки екрана до Історії.';

  @override
  String get settingsScreenshotAccessTitle => 'Доступ до знімків екрана';

  @override
  String get settingsScreenshotAccessDescription =>
      'Потрібно, щоб зберігати знімки екрана у фоні.';

  @override
  String get settingsAllowAccess => 'Дозволити доступ';

  @override
  String get settingsScreenshotCaptureStoppedTitle =>
      'Запис знімків екрана не запущено';

  @override
  String get settingsScreenshotCaptureStoppedMessage =>
      'Нові знімки екрана не зберігаються. Відновіть запис, щоб знову запустити службу.';

  @override
  String get settingsResumeCapture => 'Відновити запис';

  @override
  String get settingsClipboardCaptureTitle => 'Запис буфера обміну';

  @override
  String get settingsClipboardCaptureSearchDescription =>
      'Призупинити або відновити запис буфера обміну.';

  @override
  String get settingsPasteAccessSearchDescription =>
      'Дозвольте CopyPaste зберігати копії з інших програм.';

  @override
  String get settingsCaptureStateUnavailable => 'Стан недоступний';

  @override
  String get settingsCaptureStoppedTitle => 'Запис не запущено';

  @override
  String get settingsCaptureStoppedMessage =>
      'Зараз CopyPaste не отримує змін буфера обміну на цьому пристрої.';

  @override
  String get settingsLinuxClipboardAccessTitle => 'Доступ до буфера обміну';

  @override
  String get settingsLinuxClipboardAccessReady => 'Готово.';

  @override
  String get settingsCaptureCheckAgain => 'Перевірити знову';

  @override
  String get settingsRetentionTitle => 'Зберігання';

  @override
  String get settingsRetentionDescription =>
      'Автоматично вилучати старі незакріплені кліпи.';

  @override
  String get settingsRetentionForever => 'Зберігати завжди';

  @override
  String settingsRetentionForeverQuotaHint(String quota) {
    return 'Незакріплені кліпи вилучаються лише понад $quota.';
  }

  @override
  String settingsRetentionForeverLimitsHint(String quota, String items) {
    return 'Незакріплені кліпи вилучаються лише понад $quota або $items.';
  }

  @override
  String get settingsHistoryLimitTitle => 'Обмеження кількості';

  @override
  String get settingsHistoryLimitDescription =>
      'Найбільша кількість кліпів в історії.';

  @override
  String get settingsHistoryLimitKeywords =>
      'кліпи кількість максимум items count clips maximum';

  @override
  String get settingsHistoryLimitNone => 'Без обмеження';

  @override
  String settingsHistoryLimitItems(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString кліпу',
      many: '$countString кліпів',
      few: '$countString кліпи',
      one: '$countString кліп',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageQuotaTitle => 'Квота сховища';

  @override
  String get settingsStorageQuotaDescription =>
      'Максимальний обсяг локального сховища для незакріпленої історії.';

  @override
  String get settingsStorageQuotaKeywords =>
      'диск місце обмеження disk space limit';

  @override
  String get settingsMaxFileSizeTitle => 'Максимальний розмір файлу';

  @override
  String get settingsMaxFileSizeSearchDescription =>
      'Обмеження для додавання й завантаження файлів.';

  @override
  String get settingsMaxFileSizeKeywords =>
      'імпорт завантаження передавання розмір обмеження import download transfer size limit';

  @override
  String get settingsMaxFileSizeDescription =>
      'Найбільший файл, який можна додати чи завантажити.';

  @override
  String get settingsFileStorageTitle => 'Зберігання файлів';

  @override
  String get settingsFileStorageDescription =>
      'Посилання потребує оригінального файлу; копія зберігає власний.';

  @override
  String get settingsFileStorageKeywords =>
      'файли копія посилання оригінал зберігати офлайн files copy link original keep store offline';

  @override
  String get settingsFileStorageLink => 'Посилання на оригінал';

  @override
  String get settingsFileStorageCopy => 'Зберігати копію';

  @override
  String get settingsSaveFolderTitle => 'Зберігати файли в';

  @override
  String get settingsSaveFolderAsk => 'Питати щоразу';

  @override
  String get settingsSaveFolderAskAction => 'Питати щоразу';

  @override
  String get settingsSaveFolderChooseAction => 'Вибрати теку';

  @override
  String get settingsSaveFolderSearchDescription =>
      'Тека для завантажених файлів.';

  @override
  String get settingsSaveFolderKeywords =>
      'завантаження тека призначення каталог зберегти download folder destination directory save location';

  @override
  String get settingsAutoDownloadTitle => 'Завантажувати отримані файли';

  @override
  String get settingsAutoDownloadDescription =>
      'Зберігає файли з інших пристроїв, поки вони онлайн.';

  @override
  String get settingsAutoDownloadNeedsFolder =>
      'Спершу виберіть теку для збереження файлів.';

  @override
  String get settingsAutoDownloadKeywords =>
      'автоматично завантажувати отримати синхронізація файли automatic download receive sync files';

  @override
  String get settingsHistoryFilesTitle => 'Файли історії';

  @override
  String get settingsHistoryFilesSearchDescription =>
      'Експортуйте історію, створюйте резервні копії або відновлюйте з резервної копії.';

  @override
  String get settingsHistoryFilesKeywords =>
      'текст зашифрована резервна копія дані text encrypted backup data';

  @override
  String get settingsExportTextTitle => 'Експорт текстової історії';

  @override
  String get settingsExportTextDescription =>
      'Зберегти текстові кліпи у файл JSON.';

  @override
  String get settingsExportAction => 'Експортувати';

  @override
  String get settingsBackupTitle => 'Зашифрована резервна копія';

  @override
  String get settingsBackupDescription =>
      'Зберегти всю локальну історію цього пристрою.';

  @override
  String get settingsCreateBackupAction => 'Створити копію';

  @override
  String get settingsRestoreTitle => 'Відновити з резервної копії';

  @override
  String get settingsRestoreDescription =>
      'Замінити локальну історію зашифрованою резервною копією.';

  @override
  String get settingsRestoreAction => 'Відновити';

  @override
  String get settingsRestoreDialogTitle => 'Замінити локальну історію?';

  @override
  String get settingsRestoreDialogMessage =>
      'Резервна копія замінить історію на цьому пристрої. Налаштування збережуться.';

  @override
  String get settingsClearHistoryTitle => 'Очистити історію';

  @override
  String get settingsClearHistoryDescription =>
      'Видалити всі незакріплені кліпи.';

  @override
  String get settingsRestoreFailed => 'Не вдалося відновити резервну копію.';

  @override
  String get settingsImportHistoryTitle => 'Імпорт історії';

  @override
  String get settingsImportHistoryDescription =>
      'Додати кліпи з іншого менеджера буфера обміну або експорту.';

  @override
  String get settingsImportHistoryAndroidDescription =>
      'Додати кліпи з текстового експорту CopyPaste.';

  @override
  String get settingsImportAction => 'Імпортувати';

  @override
  String get historyImportChooseFile => 'Вибрати файл…';

  @override
  String get historyImportNoSources =>
      'Інших менеджерів буфера обміну не знайдено';

  @override
  String get historyImportReading => 'Читання кліпів…';

  @override
  String historyImportClipCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString кліпу',
      many: '$countString кліпів',
      few: '$countString кліпи',
      one: '$countString кліп',
    );
    return '$_temp0';
  }

  @override
  String get historyImportNothing => 'Немає кліпів для імпорту';

  @override
  String historyImportProgress(int processed, int total) {
    final intl.NumberFormat processedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String processedString = processedNumberFormat.format(processed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$processedString з $totalString';
  }

  @override
  String get historyImportFailed => 'Не вдалося імпортувати історію';

  @override
  String get historyImportNotFound => 'Цю історію буфера обміну не знайдено.';

  @override
  String get historyImportUnsupported =>
      'CopyPaste не може імпортувати цей файл.';

  @override
  String get historyImportPermission =>
      'Дозвольте CopyPaste читати дані інших програм і спробуйте ще раз.';

  @override
  String get historyImportFileType => 'Історія буфера обміну';

  @override
  String get settingsPortableBackupTitle => 'Переносна резервна копія';

  @override
  String get settingsPortableBackupDescription =>
      'Захищена паролем; відновлюється на будь-якому пристрої.';

  @override
  String get settingsPortableBackupKeywords =>
      'переносна пароль перенести переїзд новий пристрій відновити розклад portable passphrase move transfer new device restore schedule';

  @override
  String get settingsPortableRestoreTitle => 'Відновити переносну копію';

  @override
  String get settingsPortableRestoreDescription =>
      'Додати кліпи з переносної копії на цей пристрій.';

  @override
  String get settingsPortableBackupDialogTitle => 'Задайте пароль для копії';

  @override
  String get settingsPortableBackupDialogMessage =>
      'Він потрібен для відновлення. Його не можна відновити.';

  @override
  String get settingsPortableRestoreDialogTitle => 'Введіть пароль копії';

  @override
  String get settingsPassphraseField => 'Пароль';

  @override
  String get settingsPassphraseRepeatField => 'Повторіть пароль';

  @override
  String get settingsPassphraseMismatch => 'Паролі не збігаються.';

  @override
  String get settingsPortableBackupFailed =>
      'Не вдалося створити переносну копію.';

  @override
  String get settingsPortableRestoreFailed =>
      'Не вдалося відновити переносну копію.';

  @override
  String get settingsPortableWrongPassphrase =>
      'Цей пароль не відкриває копію.';

  @override
  String get settingsPortableDamaged => 'Файл копії пошкоджено.';

  @override
  String get settingsPortableNotBackup => 'Це не переносна копія CopyPaste.';

  @override
  String get settingsPortableNewer =>
      'Створено новішим CopyPaste. Оновіть, щоб відновити.';

  @override
  String settingsPortableRestoreDone(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Додано $countString елемента',
      many: 'Додано $countString елементів',
      few: 'Додано $countString елементи',
      one: 'Додано $countString елемент',
      zero: 'Нічого нового',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupScheduleTitle => 'Заплановані копії';

  @override
  String get settingsBackupScheduleDescription =>
      'Переносні копії в обрану теку.';

  @override
  String settingsBackupScheduleLast(String date) {
    return 'Остання копія: $date';
  }

  @override
  String get settingsBackupScheduleNoneYet => 'Копій ще немає';

  @override
  String get settingsBackupScheduleFailed =>
      'Остання копія не вдалася. Перевірте теку.';

  @override
  String get settingsBackupIntervalOff => 'Вимкнено';

  @override
  String get settingsBackupIntervalDaily => 'Щодня';

  @override
  String get settingsBackupIntervalWeekly => 'Щотижня';

  @override
  String get settingsBackupFolderTitle => 'Тека копій';

  @override
  String get settingsBackupKeepTitle => 'Скільки копій зберігати';

  @override
  String get settingsBackupKeepDescription =>
      'Старіші заплановані копії видаляються.';

  @override
  String get settingsBackupScheduleDialogTitle => 'Увімкнути заплановані копії';

  @override
  String get settingsBackupScheduleDialogMessage =>
      'Копії використовують цей пароль. Він потрібен для відновлення.';

  @override
  String get settingsBackupScheduleAction => 'Увімкнути';

  @override
  String get settingsSyncSwitchTitle => 'Синхронізація';

  @override
  String get settingsSyncSwitchDescription =>
      'Синхронізувати історію зі сполученими пристроями.';

  @override
  String get settingsSyncSearchDescription =>
      'Синхронізація зі сполученими пристроями.';

  @override
  String get settingsInstantClipboardTitle => 'Миттєвий буфер обміну';

  @override
  String get settingsInstantClipboardSearchDescription =>
      'Автоматично копіювати нові кліпи з інших пристроїв.';

  @override
  String get settingsInstantClipboardKeywords =>
      'автоматично копіювати вставити синхронізація отримані automatic copy paste sync received';

  @override
  String get settingsInstantClipboardDescription =>
      'Копіювати нові кліпи з інших пристроїв у цей буфер обміну.';

  @override
  String get settingsLanVisibilityTitle => 'Видимість у локальній мережі';

  @override
  String get settingsLanVisibilityDescription =>
      'Дозволити пристроям поблизу виявляти цей пристрій.';

  @override
  String get settingsLanVisibilityKeywords =>
      'локальна мережа виявлення local network discovery';

  @override
  String get settingsAwayTitle => 'Поза домом';

  @override
  String get settingsAwayDescription =>
      'Як синхронізувати пристрої в різних мережах.';

  @override
  String get settingsAwayKeywords =>
      'поза домом інтернет віддалено мережа ретранслятор хмара роутер away internet remote network relay cloud router';

  @override
  String get settingsRelayTitle => 'Власний ретранслятор';

  @override
  String get settingsRelayDescription =>
      'Ваш невеликий сервер. Вставте його адресу чи посилання.';

  @override
  String get settingsRelayKeywords =>
      'ретранслятор сервер віддалений інтернет мережа relay server remote internet network websocket';

  @override
  String get settingsRelayPlaceholder => 'wss://relay.example.com';

  @override
  String get settingsRelayConnecting => 'Підключення до ретранслятора…';

  @override
  String get settingsRelayConnected => 'Підключено до ретранслятора.';

  @override
  String get settingsRelayUnauthorized =>
      'Ретранслятор відхилив токен доступу.';

  @override
  String get settingsRelayUnreachable =>
      'Не вдається з\'єднатися з ретранслятором.';

  @override
  String get settingsRelayTest => 'Перевірити';

  @override
  String get settingsRelayScan => 'Сканувати QR-код';

  @override
  String get settingsRelayTesting => 'Перевірка ретранслятора…';

  @override
  String get settingsRelayWorks => 'Ретранслятор працює.';

  @override
  String get settingsRelayInvalid =>
      'Введіть адресу wss:// або посилання на ретранслятор.';

  @override
  String get settingsRelayInsecure =>
      'Для ретранслятора поза вашою мережею потрібен wss://.';

  @override
  String get settingsRelayScanInvalid =>
      'Цей QR-код не є посиланням на ретранслятор.';

  @override
  String get settingsRelayScanUnavailable =>
      'Сканер не відкривається. Вставте адресу вручну.';

  @override
  String get settingsRelayOfferTitle =>
      'Ваш інший пристрій використовує ретранслятор';

  @override
  String get settingsRelayLinkTitle => 'Знайдено ретранслятор';

  @override
  String settingsRelayProposalMessage(String host) {
    return 'Використовувати $host для синхронізації на цьому пристрої?';
  }

  @override
  String get settingsRelayProposalUse => 'Використовувати';

  @override
  String get settingsCloudModuleTitle => 'Хмарний модуль';

  @override
  String get settingsCloudModuleDescription =>
      'Синхронізація через ваш Supabase, навіть коли пристрої офлайн.';

  @override
  String get settingsCloudModuleKeywords =>
      'хмара supabase модуль інтернет офлайн cloud supabase module internet offline';

  @override
  String get settingsCloudModuleOpen => 'Відкрити модулі';

  @override
  String get settingsPortMappingTitle => 'Перенаправлення порту на роутері';

  @override
  String get settingsPortMappingDescription =>
      'Просить роутер (UPnP) ненадовго відкрити порт для прямої синхронізації.';

  @override
  String get settingsPortMappingKeywords =>
      'роутер порт перенаправлення пряме router port mapping upnp nat forwarding direct';

  @override
  String get settingsExcludedAppsTitle => 'Виключені програми';

  @override
  String get settingsExcludedAppsSearchDescription =>
      'Пропускати автоматичний запис із виключених програм.';

  @override
  String get settingsExcludedAppsKeywords =>
      'приватність програма ідентифікатори privacy app identifiers';

  @override
  String get settingsExcludedAppsDesktopDescription =>
      'Не записувати автоматично з цих програм.';

  @override
  String get settingsExcludedAppsAndroidDescription =>
      'Запис через спецможливості пропускає ці програми; інші способи призупиняються.';

  @override
  String get settingsExcludedAppsUnsupportedDescription =>
      'Доступно в macOS, Windows, Android і Linux.';

  @override
  String get settingsExcludedAppsAdd => 'Додати';

  @override
  String get settingsExcludedAppsEmpty => 'Немає виключених програм.';

  @override
  String settingsExcludedAppsRemove(String app) {
    return 'Вилучити $app';
  }

  @override
  String get applicationPickerSearch => 'Пошук програм';

  @override
  String get applicationPickerEmpty => 'Програм не знайдено';

  @override
  String get settingsSkipSecretTitle => 'Пропускати секретні дані';

  @override
  String get settingsSkipSecretDescription =>
      'Не зберігати кліпи, які програми позначають як секретні.';

  @override
  String get settingsSkipSecretKeywords =>
      'секрет пароль чутливі приховані спойлер secret password sensitive concealed spoiler';

  @override
  String get settingsSecretUnlockTitle =>
      'Підтвердження для перегляду секретів';

  @override
  String get settingsSecretUnlockDescription =>
      'Коли секретні кліпи просять відбиток пальця або пароль.';

  @override
  String get settingsSecretUnlockKeywords =>
      'секрет пароль відбиток біометрія розблокувати підтвердити блокування secret password fingerprint touch id biometrics unlock verify lock';

  @override
  String get settingsSecretUnlockAlways => 'Щоразу';

  @override
  String get settingsSecretUnlockSession => 'Раз за сеанс';

  @override
  String settingsSecretUnlockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'На $count хвилини',
      many: 'На $count хвилин',
      few: 'На $count хвилини',
      one: 'На $count хвилину',
    );
    return '$_temp0';
  }

  @override
  String get settingsSecretUnlockOneHour => 'На 1 годину';

  @override
  String get settingsSecretUnlockNever => 'Ніколи';

  @override
  String get settingsAppLockTitle => 'Блокування застосунку';

  @override
  String get settingsAppLockDescription =>
      'Коли CopyPaste просить відбиток пальця або пароль під час відкриття.';

  @override
  String get settingsAppLockKeywords =>
      'застосунок блокування пароль відбиток біометрія відкрити захист app lock password fingerprint touch id windows hello biometrics open protect';

  @override
  String get settingsAppLockOff => 'Вимкнено';

  @override
  String get settingsAppLockImmediately => 'Щоразу';

  @override
  String settingsAppLockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Через $count хвилини',
      many: 'Через $count хвилин',
      few: 'Через $count хвилини',
      one: 'Через $count хвилину',
    );
    return '$_temp0';
  }

  @override
  String get settingsAppLockAfterOneHour => 'Через 1 годину';

  @override
  String get settingsSkipTransientTitle => 'Пропускати тимчасові дані';

  @override
  String get settingsSkipTransientDescription =>
      'Не зберігати кліпи, які програми позначають як тимчасові.';

  @override
  String get settingsSkipTransientKeywords =>
      'короткочасні тимчасові приватність transient temporary privacy';

  @override
  String get settingsBlockScreenshotsTitle => 'Блокувати знімки екрана';

  @override
  String get settingsBlockScreenshotsDescription =>
      'Заборонити знімки й запис екрана для CopyPaste.';

  @override
  String get settingsBlockScreenshotsUnsupported =>
      'Блокування знімків екрана недоступне на цій платформі.';

  @override
  String get settingsBlockScreenshotsKeywords =>
      'приватність екран знімок захист сполучення qr безпека код privacy screen capture protection pairing qr security code';

  @override
  String get settingsNotifyOnCopyTitle => 'Сповіщення під час копіювання';

  @override
  String get settingsNotifyOnCopyDescription =>
      'Показувати сповіщення після запису у фоновому режимі.';

  @override
  String get settingsNotificationPreviewTitle =>
      'Показувати вміст буфера обміну';

  @override
  String get settingsNotificationPreviewDescription =>
      'Додавати попередній перегляд кліпу до сповіщень про копіювання.';

  @override
  String get settingsNotificationPreviewKeywords =>
      'сповіщення перегляд текст зображення приватність notification preview text image privacy';

  @override
  String get settingsSoundOnCopyTitle => 'Звук під час копіювання';

  @override
  String get settingsSoundOnCopyDescription =>
      'Відтворювати системний звук після успішного запису.';

  @override
  String get settingsVersionTitle => 'Версія';

  @override
  String get settingsVersionUnavailable => 'Недоступно';

  @override
  String get settingsUpdatesTitle => 'Оновлення програми';

  @override
  String get settingsUpdatesSearchDescription =>
      'Перевіряйте й встановлюйте оновлення CopyPaste.';

  @override
  String get settingsUpdatesKeywords =>
      'версія github випуск version github release';

  @override
  String get settingsUpdateChecking => 'Перевірка оновлень.';

  @override
  String get settingsUpdateUpToDate => 'У вас найновіша версія CopyPaste.';

  @override
  String settingsUpdateVersionUpToDate(String version) {
    return 'Версія $version найновіша.';
  }

  @override
  String settingsUpdateVersion(String version) {
    return 'Версія $version';
  }

  @override
  String settingsUpdateAvailable(String available, String current) {
    return 'Доступна версія $available. На цьому пристрої встановлено версію $current.';
  }

  @override
  String settingsUpdateDownloading(String version, int percent) {
    return 'Завантаження версії $version · $percent%.';
  }

  @override
  String get settingsUpdatePreparingModules =>
      'Підготовка оновлень встановлених модулів.';

  @override
  String settingsUpdateInstalling(String version) {
    return 'Встановлення версії $version.';
  }

  @override
  String get settingsUpdateNeedsAttention =>
      'Оновлення програми потребують уваги.';

  @override
  String get settingsUpdateNowAction => 'Оновити зараз';

  @override
  String get settingsUpdateOpenReleaseAction => 'Відкрити випуск';

  @override
  String get settingsUpdateCheckingAction => 'Перевірка';

  @override
  String get settingsUpdateDownloadingAction => 'Завантаження';

  @override
  String get settingsUpdateInstallingAction => 'Встановлення';

  @override
  String get settingsUpdateRestartAction => 'Перезапустити CopyPaste';

  @override
  String get settingsUpdateCheckAgainAction => 'Перевірити знову';

  @override
  String get settingsUpdateCheckAction => 'Перевірити зараз';

  @override
  String get settingsUpdateNoneTitle => 'Немає доступних оновлень';

  @override
  String get settingsUpdateAvailableTitle => 'Доступне оновлення';

  @override
  String get settingsUpdateUnavailableTitle => 'Оновлення недоступне';

  @override
  String get settingsUpdateUnavailableMessage =>
      'Це встановлення не оновлюється автоматично.';

  @override
  String get settingsUpdateCheckFailedTitle =>
      'Не вдалося перевірити оновлення';

  @override
  String get settingsQuickPasteSetupTitle => 'Налаштуйте Quick Paste';

  @override
  String get settingsQuickPasteSetupMessage =>
      'Увімкніть підписаний супровідний компонент для GNOME або KDE і дозвольте керування клавіатурою, щоб повертатися до попередньої програми.';

  @override
  String get settingsQuickPasteDesktopIntegration =>
      'Інтеграція з робочим середовищем';

  @override
  String get settingsQuickPasteAllowKeyboard =>
      'Дозволити керування клавіатурою';

  @override
  String get settingsQuickPasteCheckAgain => 'Перевірити знову';

  @override
  String get settingsQuickPasteUnavailableTitle =>
      'Функція Quick Paste недоступна';

  @override
  String get settingsQuickPasteUnavailableMessage =>
      'Цей пристрій не підтримує вікно Quick Paste.';

  @override
  String get settingsQuickPasteShortcutTitle => 'Відкрити Quick Paste';

  @override
  String get settingsQuickPasteShortcutSearchDescription =>
      'Налаштуйте глобальне скорочення для Quick Paste.';

  @override
  String get settingsQuickPasteShortcutKeywords =>
      'клавіатура гаряча клавіша скорочення keyboard hotkey';

  @override
  String get settingsQuickPasteShortcutDescription =>
      'Працює, поки CopyPaste запущено у фоні.';

  @override
  String settingsQuickPasteRegisteredShortcut(String shortcut) {
    return 'Зареєстроване скорочення: $shortcut';
  }

  @override
  String get settingsAutoPasteTitle => 'Вставляти автоматично';

  @override
  String get settingsAutoPasteSearchDescription =>
      'Вставляти вибраний кліп у попередню програму.';

  @override
  String get settingsAutoPasteKeywords =>
      'універсальний доступ автоматично accessibility automatic';

  @override
  String get settingsAutoPasteDescription =>
      'Вибір кліпу повертає до попередньої програми й вставляє його.';

  @override
  String get settingsMaskPasswordFieldsTitle =>
      'Приховувати перегляд у полях пароля';

  @override
  String get settingsMaskPasswordFieldsDescription =>
      'Кліпи замасковано, поки фокус у полі пароля.';

  @override
  String get settingsQuickPasteQueueTabTitle => 'Вкладка «Черга»';

  @override
  String get settingsQuickPasteQueueTabDescription =>
      'Показувати Paste Queue у Quick Paste.';

  @override
  String get settingsQuickPastePlacementTitle => 'Відкривати біля';

  @override
  String get settingsQuickPastePlacementDescription =>
      'Де з’являється Quick Paste.';

  @override
  String get settingsQuickPastePlacementCaret => 'Текстовий курсор';

  @override
  String get settingsQuickPastePlacementPointer => 'Вказівник миші';

  @override
  String get settingsQuickPastePlacementCenter => 'Центр екрана';

  @override
  String get settingsAccessibilityRequiredTitle =>
      'Потрібен дозвіл «Універсальний доступ»';

  @override
  String get settingsAccessibilityRequiredMessage =>
      'Поки дозвіл не надано, вибраний кліп копіюється без вставлення.';

  @override
  String get settingsQuickPasteAttentionTitle => 'Quick Paste потребує уваги';

  @override
  String get settingsShortcutRecording => 'Натисніть скорочення…';

  @override
  String get settingsShortcutNotSet => 'Не задано';

  @override
  String get settingsShortcutReset => 'Скинути скорочення';

  @override
  String settingsRetentionDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count днів',
      few: '$count дні',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String get devicesUnavailableTitle => 'Пристрої недоступні';

  @override
  String get devicesNearbyTitle => 'Пристрої поблизу';

  @override
  String get devicesScan => 'Сканувати';

  @override
  String get devicesScanInvalidTitle => 'Не той QR-код';

  @override
  String get devicesScanning => 'Сканування…';

  @override
  String get devicesNoneNearby => 'Поблизу немає пристроїв';

  @override
  String get devicesThisDevice => 'Цей пристрій';

  @override
  String get devicesTrusted => 'Довірений';

  @override
  String get devicesConnect => 'Сполучити';

  @override
  String devicesCardPing(String ping) {
    return 'Пінг: $ping';
  }

  @override
  String devicesCardPingStacked(String ping) {
    return 'Пінг:\n$ping';
  }

  @override
  String get devicesRenameDialogTitle => 'Перейменувати цей пристрій';

  @override
  String get devicesNamePlaceholder => 'Назва пристрою';

  @override
  String get devicesRenameFailed => 'Не вдалося зберегти назву пристрою.';

  @override
  String get devicesActionFailedMessage =>
      'Не вдалося виконати дію з пристроєм.';

  @override
  String get devicesCloseDetails => 'Закрити відомості про пристрій';

  @override
  String get devicesDetailType => 'Тип пристрою';

  @override
  String get devicesDetailOperatingSystem => 'Операційна система';

  @override
  String get devicesDetailModel => 'Модель';

  @override
  String get devicesDetailAppVersion => 'Версія CopyPaste';

  @override
  String get devicesDetailProtocolVersion => 'Версія протоколу';

  @override
  String get devicesDetailStatus => 'Стан';

  @override
  String get devicesDetailPing => 'Пінг';

  @override
  String get devicesDetailMeasured => 'Виміряно';

  @override
  String get devicesDetailLastSeen => 'Востаннє в мережі';

  @override
  String get devicesDetailLanEndpoint => 'Адреса в локальній мережі';

  @override
  String get devicesDetailDeviceId => 'ID пристрою';

  @override
  String get devicesDetailPairingId => 'ID сполучення';

  @override
  String get devicesDetailProfileProvenance => 'Походження профілю';

  @override
  String get devicesDetailProfileTrust => 'Довіра до профілю';

  @override
  String get devicesDetailProfileUpdated => 'Профіль оновлено';

  @override
  String get devicesDetailAdvanced => 'Додатково';

  @override
  String get devicesValueUnavailable => 'Недоступно';

  @override
  String get devicesRenameDevice => 'Перейменувати пристрій';

  @override
  String get devicesSyncNow => 'Синхронізувати зараз';

  @override
  String get devicesSyncTitle => 'Синхронізація';

  @override
  String get devicesSyncDescription =>
      'Вимкнення не видаляє вже збережені кліпи.';

  @override
  String get devicesSyncThisDevice => 'Синхронізувати цей пристрій';

  @override
  String get devicesSyncPeer => 'Синхронізувати з цим пристроєм';

  @override
  String get devicesSyncPause => 'Призупинити автосинхронізацію';

  @override
  String get devicesSyncText => 'Текст';

  @override
  String get devicesSyncImages => 'Зображення';

  @override
  String get devicesSyncFiles => 'Файли';

  @override
  String get devicesSyncAfterFirstSync =>
      'Налаштування синхронізації з’являться після першої синхронізації з цим пристроєм.';

  @override
  String get devicesLocal => 'Локальний';

  @override
  String get devicesTrustAuthenticated => 'Автентифіковано';

  @override
  String get devicesTrustUnverified => 'Не перевірено';

  @override
  String get devicesProvenanceSelfReported => 'Повідомлено пристроєм';

  @override
  String get devicesProvenanceObserved => 'Спостережено';

  @override
  String get devicesProvenanceMeasured => 'Виміряно';

  @override
  String get devicesConnectionOnline => 'У мережі';

  @override
  String get devicesConnectionOffline => 'Не в мережі';

  @override
  String get devicesConnectionVisible => 'Видимий';

  @override
  String get devicesConnectionNotSeen => 'Не виявлено';

  @override
  String get devicesConnectionUnknown => 'Невідомо';

  @override
  String get devicesPingUnavailable => '— мс';

  @override
  String get devicesPingUnderOneMillisecond => '<1 мс';

  @override
  String devicesPingMilliseconds(int milliseconds) {
    return '$milliseconds мс';
  }

  @override
  String get devicesClassDesktop => 'Настільний комп’ютер';

  @override
  String get devicesClassLaptop => 'Ноутбук';

  @override
  String get devicesClassPhone => 'Телефон';

  @override
  String get devicesClassTablet => 'Планшет';

  @override
  String get devicesClassUnknown => 'Пристрій';

  @override
  String get devicesUnknownOs => 'Невідома ОС';

  @override
  String get devicesAddDevice => 'Додати пристрій';

  @override
  String get devicesScanQr => 'Сканувати QR';

  @override
  String get devicesEnterCode => 'Ввести код';

  @override
  String get devicesScannerUnavailableTitle => 'Сканер недоступний';

  @override
  String get devicesActionFailedTitle => 'Дію не виконано';

  @override
  String get devicesRefreshFailedTitle => 'Не вдалося оновити пристрої';

  @override
  String get devicesNearbyPairingUnavailable =>
      'Сполучення з пристроями поблизу недоступне.';

  @override
  String get devicesNearbyPairingUnavailableUseAddDevice =>
      'Сполучення з пристроями поблизу недоступне. Скористайтеся кнопкою «Додати пристрій», щоб показати код сполучення.';

  @override
  String get pairingTitle => 'Сполучення';

  @override
  String get pairingPairDevice => 'Сполучити пристрій';

  @override
  String get pairingScanQrCode => 'Сканувати QR-код';

  @override
  String get pairingEnterPairingCode => 'Ввести код сполучення';

  @override
  String get pairingConnectNearbyDevice => 'Сполучити пристрій поблизу';

  @override
  String get pairingSendingRequest => 'Надсилання запиту на сполучення…';

  @override
  String get pairingNearbyOpenAddDevice =>
      'Відкрийте «Додати пристрій» на іншому пристрої та спробуйте ще раз.';

  @override
  String get pairingCreatingInvitation => 'Створення запрошення до сполучення.';

  @override
  String get pairingCode => 'Код сполучення';

  @override
  String get pairingCodeHint => 'Показаний на іншому пристрої.';

  @override
  String get pairingDeviceAddress => 'Адреса пристрою';

  @override
  String get pairingDeviceAddressHint =>
      'Використайте адресу host:port, яку показує інший пристрій.';

  @override
  String get pairingCheckDetailsTitle => 'Перевірте дані сполучення';

  @override
  String get pairingActionFailed => 'Не вдалося виконати дію сполучення';

  @override
  String get pairingConnectingDevice => 'Сполучення пристрою…';

  @override
  String get pairingCameraPreviewPlaceholder =>
      'Тут з’явиться зображення з камери.';

  @override
  String get pairingCodeIncomplete =>
      'Введіть повний 8-символьний код сполучення.';

  @override
  String get pairingAddressMissing =>
      'Введіть адресу пристрою у форматі host:port або налаштуйте сервер-ретранслятор у налаштуваннях.';

  @override
  String get pairingWaitingForOtherDevice => 'Очікування іншого пристрою';

  @override
  String get pairingReplacesExisting =>
      'Уже сполучено. Прийняття замінить попереднє сполучення.';

  @override
  String get pairingInviteInstructions =>
      'На іншому пристрої виберіть «Ввести код» або «Сканувати QR».';

  @override
  String get pairingAddress => 'Адреса';

  @override
  String get pairingVerificationCode => 'Код перевірки';

  @override
  String get pairingVerificationCodeHint =>
      'Підтверджуйте, лише якщо цей код збігається на обох пристроях.';

  @override
  String get pairingReject => 'Відхилити';

  @override
  String get pairingConfirm => 'Підтвердити';

  @override
  String get pairingJoinDevice => 'Сполучити пристрій';

  @override
  String get pairingStartScanner => 'Запустити сканер';

  @override
  String get pairingStateHandshaking => 'Перевірка пристрою';

  @override
  String get pairingStateAwaitingConfirmation =>
      'Підтвердьте на обох пристроях';

  @override
  String get pairingStateConfirmed => 'Пристрій сполучено';

  @override
  String get pairingStateRejected => 'Сполучення відхилено';

  @override
  String get pairingStateCancelled => 'Сполучення скасовано';

  @override
  String get pairingStateTimedOut => 'Час сполучення минув';

  @override
  String get pairingStateFailed => 'Не вдалося сполучити';

  @override
  String get pairingHandshakingDescription =>
      'Пристрої встановлюють захищений канал.';

  @override
  String get pairingConfirmedDescription =>
      'Інші пристрої вашого простору під’єднаються автоматично.';

  @override
  String get pairingNoDeviceAdded => 'Пристрій не додано.';

  @override
  String get pairingTimedOutDescription =>
      'Почніть нову спробу сполучення, щоб продовжити.';

  @override
  String get pairingIdleDescription =>
      'Почніть сполучення, щоб додати пристрій.';

  @override
  String get pairingClose => 'Закрити сполучення';

  @override
  String get pairingProtectedWaitingDescription =>
      'Покажіть QR-код, відскануйте QR-код іншого пристрою або введіть код сполучення в цьому захищеному вікні.';

  @override
  String pairingExpiresInSeconds(int seconds) {
    return 'Діє ще $seconds с';
  }

  @override
  String get pairingInvalidQr => 'Відскануйте QR-код сполучення CopyPaste.';

  @override
  String get pairingGoogleScannerUnavailable =>
      'Сканер Google недоступний. Натомість введіть код сполучення.';

  @override
  String get pairingScannerCouldNotOpen =>
      'Не вдалося відкрити сканер. Натомість введіть код сполучення.';

  @override
  String get pairingSecurePresentationUnavailable =>
      'Захищене відображення сполучення недоступне.';

  @override
  String get pairingLocalNetworkDenied =>
      'Дозвольте «Пристрої поблизу», щоб сполучити через цю Wi-Fi.';

  @override
  String get pairingVerificationCodeRequired =>
      'Спочатку покажіть і порівняйте код перевірки.';

  @override
  String get syncStatusUnavailable => 'Стан синхронізації недоступний';

  @override
  String get syncStatusOff => 'Синхронізацію вимкнено';

  @override
  String get syncStatusWaitingForSync => 'Очікування синхронізації';

  @override
  String get syncStatusSyncing => 'Синхронізація';

  @override
  String get syncStatusUpToDate => 'Синхронізовано';

  @override
  String get syncStatusInterrupted => 'Синхронізацію перервано';

  @override
  String get syncStatusPartiallySynchronized => 'Частково синхронізовано';

  @override
  String get syncStatusRetrying => 'Повторна спроба';

  @override
  String get syncStatusWaitingToSync => 'Очікує синхронізації';

  @override
  String get syncStatusWaitingForDevice => 'Очікування пристрою';

  @override
  String get syncStatusNoPairedDevices => 'Немає сполучених пристроїв';

  @override
  String get syncStatusDevicesOffline => 'Пристрої не в мережі';

  @override
  String syncStatusWithActivityLogUnavailable(String status) {
    return '$status · журнал активності недоступний';
  }

  @override
  String syncStatusOffWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Синхронізацію вимкнено · $count проблеми',
      many: 'Синхронізацію вимкнено · $count проблем',
      few: 'Синхронізацію вимкнено · $count проблеми',
      one: 'Синхронізацію вимкнено · $count проблема',
    );
    return '$_temp0';
  }

  @override
  String syncStatusWithOfflineDevices(String status, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$status · $count не в мережі',
      many: '$status · $count не в мережі',
      few: '$status · $count не в мережі',
      one: '$status · $count не в мережі',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesNeedAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пристрою потребують уваги',
      many: '$count пристроїв потребують уваги',
      few: '$count пристрої потребують уваги',
      one: '$count пристрій потребує уваги',
    );
    return '$_temp0';
  }

  @override
  String syncStatusDevicesOfflineWithIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пристрої не в мережі · $count проблеми',
      many: 'Пристрої не в мережі · $count проблем',
      few: 'Пристрої не в мережі · $count проблеми',
      one: 'Пристрої не в мережі · $count проблема',
    );
    return '$_temp0';
  }

  @override
  String get syncConnectionChecking => 'Перевірка з’єднання';

  @override
  String get syncConnectionUnknown => 'Стан з’єднання невідомий';

  @override
  String get syncLogDeviceOffline => 'Пристрій вийшов з мережі.';

  @override
  String get syncLogConnectionRestored => 'З’єднання відновлено.';

  @override
  String get syncLogProblemDetected => 'Виявлено проблему синхронізації.';

  @override
  String get syncLogProblemResolved => 'Проблему синхронізації усунено.';

  @override
  String get syncLogFailed => 'Помилка синхронізації.';

  @override
  String get syncLogRecovered => 'Синхронізацію відновлено.';

  @override
  String syncLogClipsTransferred(int sent, int received) {
    String _temp0 = intl.Intl.pluralLogic(
      sent,
      locale: localeName,
      other: '$sent кліпу',
      many: '$sent кліпів',
      few: '$sent кліпи',
      one: '$sent кліп',
    );
    String _temp1 = intl.Intl.pluralLogic(
      received,
      locale: localeName,
      other: '$received кліпу',
      many: '$received кліпів',
      few: '$received кліпи',
      one: '$received кліп',
    );
    return 'Надіслано $_temp0 · Отримано $_temp1';
  }

  @override
  String get syncIssueVersionMismatchTitle => 'Несумісні версії';

  @override
  String get syncIssueVersionMismatchMessage =>
      'Оновіть CopyPaste на обох пристроях.';

  @override
  String get syncIssueConnectionLostTitle => 'З’єднання перервано';

  @override
  String get syncIssueConnectionLostMessage =>
      'З’єднання завершилося до кінця синхронізації.';

  @override
  String get syncIssueSecureChannelInterruptedTitle =>
      'Захищене з’єднання перервано';

  @override
  String get syncIssueSecureChannelInterruptedMessage =>
      'Не вдалося перевірити зашифроване з’єднання.';

  @override
  String get syncIssueTimedOutTitle => 'Пристрій не відповів';

  @override
  String get syncIssueTimedOutMessage => 'Пристрій не відповів вчасно.';

  @override
  String get syncIssueHistoryBusyTitle => 'Історія зайнята';

  @override
  String get syncIssueHistoryBusyMessage =>
      'Історія зайнята. Синхронізація повториться автоматично.';

  @override
  String get syncIssueResourcesUnavailableTitle => 'Ресурси недоступні';

  @override
  String get syncIssueResourcesUnavailableMessage =>
      'Цьому пристрою забракло ресурсів для синхронізації.';

  @override
  String get syncIssueHistoryUnavailableTitle => 'Історія недоступна';

  @override
  String get syncIssueHistoryUnavailableMessage =>
      'Не вдалося прочитати або зберегти історію на цьому пристрої.';

  @override
  String get syncIssueStorageFullTitle => 'Сховище заповнене';

  @override
  String get syncIssueStorageFullMessage =>
      'Звільніть місце на цьому пристрої, щоб продовжити синхронізацію.';

  @override
  String get syncIssueStoragePermissionDeniedTitle =>
      'Доступ до сховища заборонено';

  @override
  String get syncIssueStoragePermissionDeniedMessage =>
      'Поверніть CopyPaste доступ до сховища на цьому пристрої.';

  @override
  String get syncIssueHistoryLockedTitle => 'Історію заблоковано';

  @override
  String get syncIssueHistoryLockedMessage =>
      'Розблокуйте захищене сховище на цьому пристрої, щоб продовжити.';

  @override
  String get syncIssueHistoryCorruptTitle => 'Проблема цілісності історії';

  @override
  String get syncIssueHistoryCorruptMessage =>
      'Історія не пройшла перевірку цілісності на цьому пристрої.';

  @override
  String get syncIssueHistoryIncompatibleTitle =>
      'Версія історії не підтримується';

  @override
  String get syncIssueHistoryIncompatibleMessage =>
      'Для цієї історії потрібна сумісна версія CopyPaste.';

  @override
  String get syncIssueLocalPayloadInvalidTitle =>
      'Не вдається відкрити дані історії';

  @override
  String get syncIssueLocalPayloadInvalidMessage =>
      'Не вдалося перевірити або відкрити збережені дані буфера.';

  @override
  String get syncIssueEncryptionUnavailableTitle => 'Шифрування недоступне';

  @override
  String get syncIssueEncryptionUnavailableMessage =>
      'Захищене сховище не змогло зашифрувати дані буфера.';

  @override
  String get syncIssueMembershipUnavailableTitle =>
      'Група пристроїв недоступна';

  @override
  String get syncIssueMembershipUnavailableMessage =>
      'Не вдалося прочитати або зберегти групу сполучених пристроїв.';

  @override
  String get syncIssueMembershipRejectedTitle => 'Групу пристроїв відхилено';

  @override
  String get syncIssueMembershipRejectedMessage =>
      'Не вдалося перевірити оновлення групи пристроїв.';

  @override
  String get syncIssueInvalidPeerDataTitle => 'Отримано недійсні дані';

  @override
  String get syncIssueInvalidPeerDataMessage =>
      'Не вдалося перевірити дані з цього пристрою.';

  @override
  String get syncIssueProtocolLimitTitle => 'Перевищено ліміт синхронізації';

  @override
  String get syncIssueProtocolLimitMessage =>
      'Дані з цього пристрою перевищують ліміти синхронізації.';

  @override
  String get syncIssueLocalProtocolErrorTitle => 'Не вдалося підготувати дані';

  @override
  String get syncIssueLocalProtocolErrorMessage =>
      'Цей пристрій не зміг підготувати кліпи до синхронізації.';

  @override
  String get syncIssueItemsTooLargeTitle => 'Кліпи перевищують ліміт розміру';

  @override
  String get syncIssueItemsTooLargeMessage =>
      'Ці кліпи перевищують ліміт розміру для синхронізації.';

  @override
  String get syncIssueItemsUnavailableTitle => 'Деякі кліпи недоступні';

  @override
  String get syncIssueItemsUnavailableMessage =>
      'Деякі запитані кліпи не надіслано.';

  @override
  String get syncIssueItemsRejectedTitle => 'Деякі кліпи не пройшли перевірку';

  @override
  String get syncIssueItemsRejectedMessage =>
      'Не вдалося перевірити деякі кліпи.';

  @override
  String get syncIssueClockSkewTitle => 'Перевірте час на пристроях';

  @override
  String get syncIssueClockSkewMessage =>
      'Деякі кліпи датовано майбутнім. Перевірте годинники обох пристроїв.';

  @override
  String get syncIssueMorePendingTitle => 'Ще є кліпи в черзі';

  @override
  String get syncIssueMorePendingMessage => 'Очікування наступної партії.';

  @override
  String get syncIssueUnknownFailureTitle => 'Синхронізацію перервано';

  @override
  String get syncIssueUnknownFailureMessage =>
      'Спроба синхронізації не завершилася. Причину не повідомлено.';

  @override
  String syncHeaderSemanticsLabel(String status) {
    return 'Синхронізація: $status';
  }

  @override
  String get syncDetailsTitle => 'Синхронізація';

  @override
  String get syncDetailsClose => 'Закрити відомості про синхронізацію';

  @override
  String get syncNoPairedDevicesMessage =>
      'Сполучіть пристрій, щоб синхронізувати історію буфера обміну.';

  @override
  String get syncActivityLogUnavailableTitle => 'Журнал активності недоступний';

  @override
  String get syncActivityLogUnavailableMessage =>
      'Не вдалося прочитати або зберегти активність синхронізації.';

  @override
  String get syncDetailsDevicesHeading => 'Пристрої';

  @override
  String get syncDetailsActivityHeading => 'Активність';

  @override
  String get syncDetailsNoRecentProblems =>
      'Останнім часом проблем із синхронізацією не було';

  @override
  String get syncDetailsUnknownPeer => 'Сполучений пристрій';

  @override
  String get syncPeerConnection => 'З’єднання';

  @override
  String get syncPeerLastCheckStarted => 'Початок останньої перевірки';

  @override
  String get syncPeerItemsOverSizeLimit => 'Кліпи понад обмеження розміру';

  @override
  String syncPeerLastSeen(String time) {
    return 'Востаннє в мережі $time';
  }

  @override
  String syncPeerLastSynced(String time) {
    return 'Остання синхронізація $time';
  }

  @override
  String get syncPeerLastSuccessfulSync => 'Остання успішна синхронізація';

  @override
  String get syncPeerConnectionDetails => 'Відомості про з’єднання';

  @override
  String syncPeerConnectionDetailsFor(String device) {
    return 'Відомості про з’єднання з $device';
  }

  @override
  String get historyKindText => 'Текст';

  @override
  String get historyKindLink => 'Посилання';

  @override
  String get historyKindEmail => 'Ел. пошта';

  @override
  String get historyKindColor => 'Колір';

  @override
  String get historyKindPhone => 'Телефон';

  @override
  String get historyKindCode => 'Код';

  @override
  String get historyKindPath => 'Шлях';

  @override
  String get historyKindCredentials => 'Облікові дані';

  @override
  String get historyKindImage => 'Зображення';

  @override
  String get historyKindFile => 'Файл';

  @override
  String get historyKindOther => 'Інше';

  @override
  String get historySortNewest => 'Спочатку нові';

  @override
  String get historySortOldest => 'Спочатку старі';

  @override
  String get historySortRelevance => 'За релевантністю';

  @override
  String get historyErrorUpdatesUnavailable =>
      'Оновлення історії тимчасово недоступні.';

  @override
  String get historyErrorBulkDelete =>
      'Не вдалося видалити деякі вибрані кліпи. Спробуйте ще раз.';

  @override
  String get historyErrorBulkPin =>
      'Не вдалося змінити закріплення деяких вибраних кліпів. Спробуйте ще раз.';

  @override
  String get historyErrorRefresh =>
      'Не вдалося оновити історію. Спробуйте ще раз.';

  @override
  String get historyErrorLoadMore => 'Не вдалося завантажити більше історії.';

  @override
  String get historyErrorLoadEarlier =>
      'Не вдалося завантажити попередню історію.';

  @override
  String get historyErrorOpenClip => 'Не вдалося відкрити цей кліп.';

  @override
  String get historyErrorCopyPlainText =>
      'Не вдалося скопіювати звичайний текст.';

  @override
  String get historyErrorCopyClip => 'Не вдалося скопіювати цей кліп.';

  @override
  String get historyErrorCopyText => 'Не вдалося скопіювати цей текст.';

  @override
  String get historyErrorPrepareFile =>
      'Не вдалося завантажити цей файл. Перевірте пристрій-джерело й спробуйте ще раз.';

  @override
  String get historyErrorDownloadFile => 'Не вдалося завантажити цей файл.';

  @override
  String get historyErrorSelectFiles =>
      'Не вдалося вибрати файли. Спробуйте ще раз.';

  @override
  String get historyErrorReadSelectedFile =>
      'Не вдалося прочитати вибраний файл. Перевірте доступ і вільне місце.';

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
          'Не вдалося імпортувати $failed з $total файлу. Перший: $name. $reason',
      many:
          'Не вдалося імпортувати $failed з $total файлів. Перший: $name. $reason',
      few:
          'Не вдалося імпортувати $failed з $total файлів. Перший: $name. $reason',
      one:
          'Не вдалося імпортувати $failed з $total файлу. Перший: $name. $reason',
    );
    return '$_temp0';
  }

  @override
  String get historyErrorSecrecyUpdate =>
      'Не вдалося змінити позначку секрету.';

  @override
  String get historyErrorPinUpdate => 'Не вдалося змінити закріплення.';

  @override
  String get historyErrorPinnedOrderSave =>
      'Не вдалося зберегти порядок закріплених кліпів. Спробуйте ще раз.';

  @override
  String get historyErrorPinnedOrderRefresh =>
      'Порядок збережено, але не вдалося оновити історію.';

  @override
  String get historyErrorDeleteClip => 'Не вдалося видалити цей кліп.';

  @override
  String get historyErrorDeleteAll => 'Не вдалося видалити історію.';

  @override
  String get historyErrorBulkDeleteFallback =>
      'Не вдалося видалити вибрані кліпи.';

  @override
  String get historyOcrErrorUnavailable =>
      'Розпізнавання тексту недоступне. Перевірте модуль у Налаштуваннях і спробуйте ще раз.';

  @override
  String get historyOcrErrorStart =>
      'Не вдалося запустити розпізнавання тексту.';

  @override
  String get historyOcrErrorRecognize =>
      'Не вдалося розпізнати текст на зображенні.';

  @override
  String get historyOcrRecognizing => 'Розпізнавання тексту на зображенні.';

  @override
  String get historyOcrFailedTitle => 'Помилка розпізнавання тексту';

  @override
  String get historyOcrNoText => 'Текст не знайдено';

  @override
  String get historyOcrTitle => 'Текст на зображенні';

  @override
  String get historyOcrCopyError =>
      'Не вдалося скопіювати текст. Спробуйте ще раз.';

  @override
  String get historyTagsErrorLoad =>
      'Не вдалося завантажити теги. Спробуйте ще раз.';

  @override
  String get historyTagsErrorSave =>
      'Не вдалося зберегти зміну тегу. Використайте унікальну назву до 64 символів (не більше 500 тегів) і виберіть закріплені кліпи.';

  @override
  String get historyTags => 'Теги';

  @override
  String get historyTagsUpdateErrorTitle => 'Не вдалося оновити теги';

  @override
  String get historyTagsEmpty => 'Тегів ще немає';

  @override
  String get historyTagRename => 'Перейменувати';

  @override
  String get historyTagActions => 'Дії з тегом';

  @override
  String get historyTagNamePlaceholder => 'Назва тегу';

  @override
  String get historyCreateTag => 'Створити тег';

  @override
  String get historySaveTag => 'Зберегти тег';

  @override
  String get historyTagsFilterAll => 'Усі теги';

  @override
  String historyTagsFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count тегу',
      many: '$count тегів',
      few: '$count теги',
      one: '$count тег',
    );
    return '$_temp0';
  }

  @override
  String historyTagsFilterTooltip(String selection) {
    return 'Фільтр за тегами: $selection';
  }

  @override
  String get historyManageTags => 'Керувати тегами';

  @override
  String get historyTagsFilterSemantics =>
      'Фільтрувати закріплені кліпи за тегами';

  @override
  String get historyDownloadErrorCancelled => 'Завантаження файлу скасовано.';

  @override
  String get historyDownloadErrorServiceUnavailable =>
      'Служба завантаження недоступна. Відкрийте CopyPaste знову й спробуйте ще раз.';

  @override
  String get historyDownloadErrorServiceTimeout =>
      'Не вдалося під’єднатися до служби завантаження. Спробуйте ще раз.';

  @override
  String get historyFileErrorAccess => 'Немає доступу до вибраного файлу.';

  @override
  String get historySpoilerRevealSemantics => 'Секретний вміст. Показати';

  @override
  String get historyActionFailedTitle => 'Дію не виконано';

  @override
  String get historyUnavailableTitle => 'Історія недоступна';

  @override
  String get historyEmptyTitle => 'Кліпів поки немає';

  @override
  String get historyEmptyMessage => 'Скопіюйте будь-що, і воно з’явиться тут.';

  @override
  String historyEmptyQuickPaste(String shortcut) {
    return 'Скопіюйте щось, а потім натисніть $shortcut, щоб вставити.';
  }

  @override
  String get historyEmptyAndroid =>
      'Скопіюйте щось або поділіться цим із CopyPaste.';

  @override
  String historySearchNoMatchesTitle(String query) {
    return 'Немає кліпів за запитом «$query»';
  }

  @override
  String get historyFiltersNoMatchesTitle => 'Немає кліпів за цими фільтрами';

  @override
  String get historyClearSearch => 'Очистити пошук';

  @override
  String get historyAttentionTitle => 'Історія потребує уваги';

  @override
  String get historyLoadMore => 'Завантажити ще';

  @override
  String get historySectionPinned => 'Закріплені';

  @override
  String get historySectionSimilar => 'Схожі результати';

  @override
  String get historySearchSimilarBadge => 'Схоже';

  @override
  String get historySearchSimilarHint =>
      'Схоже за змістом або написанням, не точний збіг тексту';

  @override
  String historySearchNoExactMatches(String query) {
    return 'Немає точних збігів для «$query». Показано схожі результати.';
  }

  @override
  String historySearchActive(String query) {
    return 'Пошук: $query';
  }

  @override
  String get historySectionToday => 'Сьогодні';

  @override
  String get historySectionYesterday => 'Учора';

  @override
  String historySkippedRowsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущено $count кліпу',
      many: 'Пропущено $count кліпів',
      few: 'Пропущено $count кліпи',
      one: 'Пропущено $count кліп',
    );
    return '$_temp0';
  }

  @override
  String get historySkippedRowsMessage =>
      'Деякі кліпи не вдалося прочитати, тому їх не показано в цьому списку.';

  @override
  String get historySearch => 'Пошук в історії';

  @override
  String get historySearchSuggestions => 'Підказки пошуку';

  @override
  String get historySearchSuggestionRecent => 'Нещодавнє';

  @override
  String get historySearchSuggestionTag => 'Тег';

  @override
  String get historySearchSuggestionApp => 'Програма';

  @override
  String get historySearchSuggestionKind => 'Тип';

  @override
  String get historySearchSuggestionDevice => 'Пристрій';

  @override
  String get historySearchClearRecent => 'Очистити нещодавні пошуки';

  @override
  String get historyResetFilters => 'Скинути фільтри';

  @override
  String get historyImportFiles => 'Імпортувати файли';

  @override
  String get historySelectClips => 'Вибрати кліпи';

  @override
  String get historyCloseSearch => 'Закрити пошук';

  @override
  String get historyFilterAllClips => 'Усі кліпи';

  @override
  String get historyFilterAllDevices => 'Усі пристрої';

  @override
  String get historyFilterAllApps => 'Усі програми';

  @override
  String get historyPinClip => 'Закріпити кліп';

  @override
  String get historyUnpinClip => 'Відкріпити кліп';

  @override
  String get historyReorderPinnedClip => 'Змінити порядок закріпленого кліпу';

  @override
  String get historyReorderPinnedHint =>
      'Перетягніть, щоб перемістити. Alt + стрілка вгору або вниз переміщує на одну позицію.';

  @override
  String get historyClipUnavailable => 'Кліп недоступний';

  @override
  String historyClipKindSemantics(String kind) {
    return 'Тип кліпу: $kind';
  }

  @override
  String get historyInspectorEmptyTitle => 'Виберіть кліп';

  @override
  String get historyInspectorEmptyMessage =>
      'Тут з’являться його повний вміст і дії.';

  @override
  String get historyNoPreview => 'Попередній перегляд недоступний.';

  @override
  String get historyCloseClipDetails => 'Закрити відомості про кліп';

  @override
  String get historyCopyOptions => 'Параметри копіювання';

  @override
  String get historyCopyPlainText => 'Скопіювати як звичайний текст';

  @override
  String get historyPinnedButton => 'Закріплено';

  @override
  String get historyAddSpoiler => 'Позначити як секрет';

  @override
  String get historyRemoveSpoiler => 'Зняти позначку секрету';

  @override
  String get historyUpdateFailedTitle => 'Не вдалося оновити';

  @override
  String get historyRecognizeImageText => 'Розпізнати текст на зображенні';

  @override
  String get historyCopiedTitle => 'Скопійовано';

  @override
  String get historyCopyFailedTitle => 'Не вдалося скопіювати';

  @override
  String get historyPlainTextCopied => 'Як звичайний текст.';

  @override
  String get historyDownloadedTitle => 'Завантажено';

  @override
  String get historyShare => 'Поділитися';

  @override
  String get historyErrorShareClip => 'Не вдалося поділитися цим кліпом.';

  @override
  String get historyErrorShareClips =>
      'Не вдалося поділитися вибраними кліпами.';

  @override
  String get historyBulkShare => 'Поділитися вибраними';

  @override
  String get historyBulkShareFilesOnlyTitle => 'Поширено лише файли';

  @override
  String get historyBulkShareFilesOnly =>
      'Текстові кліпи пропущено, бо ця система не може поширювати текст разом із файлами. Поділіться ними окремо.';

  @override
  String get historyDownload => 'Завантажити';

  @override
  String get historyDownloading => 'Завантаження…';

  @override
  String historyDownloadingPercent(int percent) {
    return 'Завантаження $percent%';
  }

  @override
  String historyDownloadProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get historyDownloadCancelling => 'Скасування…';

  @override
  String get historyDownloadCancellingTooltip => 'Скасування завантаження';

  @override
  String historyDownloadingCancelTooltip(int percent) {
    return 'Завантаження $percent% · Натисніть, щоб скасувати';
  }

  @override
  String get historyDownloadFailedRetryTooltip =>
      'Не вдалося завантажити. Натисніть, щоб спробувати ще раз.';

  @override
  String historyCancelDownloadSemantics(int percent) {
    return 'Скасувати завантаження, виконано $percent%';
  }

  @override
  String get historyRetryDownload => 'Спробувати завантажити ще раз';

  @override
  String get historyShowFile => 'Показати файл';

  @override
  String get historyMetadataCaptured => 'Записано';

  @override
  String get historyMetadataObservedApp => 'Програма-джерело';

  @override
  String get historyMetadataDevice => 'Пристрій';

  @override
  String get historyMetadataType => 'Тип';

  @override
  String get historyMetadataFormats => 'Формати';

  @override
  String get historyFormatLinks => 'Посилання';

  @override
  String get historyMetadataPath => 'Шлях';

  @override
  String get historyMetadataFile => 'Файл';

  @override
  String get historyMetadataResolution => 'Роздільна здатність';

  @override
  String get historyMetadataSize => 'Розмір';

  @override
  String get historyMetadataFiles => 'Файли';

  @override
  String get historyMetadataSync => 'Синхронізація';

  @override
  String get historyMetadataTooLargeToSync => 'Завеликий';

  @override
  String historyBulkDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалити $count вибраного кліпу?',
      many: 'Видалити $count вибраних кліпів?',
      few: 'Видалити $count вибрані кліпи?',
      one: 'Видалити $count вибраний кліп?',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteClipTitle => 'Видалити цей кліп?';

  @override
  String historyDeletedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалено $count кліпу',
      many: 'Видалено $count кліпів',
      few: 'Видалено $count кліпи',
      one: 'Видалено $count кліп',
    );
    return '$_temp0';
  }

  @override
  String get historyDeletePairedDevices =>
      'Також видаляється на сполучених пристроях.';

  @override
  String get historyBulkTagTooltip =>
      'Додати теги до вибраних закріплених кліпів';

  @override
  String get historyBulkExit => 'Вийти з режиму вибору';

  @override
  String get historyBulkSelectAll => 'Вибрати все';

  @override
  String get historyBulkPin => 'Закріпити вибрані';

  @override
  String get historyBulkUnpin => 'Відкріпити вибрані';

  @override
  String get historyBulkDelete => 'Видалити вибрані';

  @override
  String historyBulkSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вибрано $count',
      many: 'Вибрано $count',
      few: 'Вибрано $count',
      one: 'Вибрано $count',
    );
    return '$_temp0';
  }

  @override
  String get historyDateFilter => 'Фільтр за датою';

  @override
  String get historyDatePresetToday => 'Сьогодні';

  @override
  String get historyDatePresetYesterday => 'Учора';

  @override
  String historyDatePresetLastDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Останні $days дня',
      many: 'Останні $days днів',
      few: 'Останні $days дні',
      one: 'Останній $days день',
    );
    return '$_temp0';
  }

  @override
  String get historyDatePresetAllTime => 'За весь час';

  @override
  String get appRuntimeStartFailed =>
      'CopyPaste не вдалося запустити фонову службу.';

  @override
  String get appRuntimeWaiting =>
      'CopyPaste очікує доступу до захищеної історії.';

  @override
  String get appHistoryUnavailableTitle => 'Історія недоступна';

  @override
  String get appDevicesUnavailableTitle => 'Пристрої недоступні';

  @override
  String get appSettingsUnavailableTitle => 'Налаштування недоступні';

  @override
  String get appQuit => 'Вийти з CopyPaste';

  @override
  String get appWindowSetupTitle => 'Налаштування вікна потребує уваги';

  @override
  String get appOpenHistory => 'Відкрити Історію';

  @override
  String get appDestinationHistory => 'Історія';

  @override
  String get appDestinationDevices => 'Пристрої';

  @override
  String get appDestinationSettings => 'Налаштування';

  @override
  String get appActiveFilter => 'Активний фільтр';

  @override
  String get appActionFailed => 'Дію не виконано';

  @override
  String get sharedAndroidVersionRequired =>
      'Потрібна версія Android 11 або новіша';

  @override
  String get sharedUseAdbTab => 'Скористайтеся вкладкою ADB на цьому пристрої.';

  @override
  String get sharedOneTimeAccessApplied => 'Одноразовий доступ надано';

  @override
  String get sharedInstallShizuku => 'Встановити Shizuku';

  @override
  String get sharedPairAndStartShizuku => 'Сполучити й запустити Shizuku';

  @override
  String get sharedAllowCopyPaste => 'Дозволити CopyPaste';

  @override
  String get sharedShizukuNoLongerNeeded => 'Більше Shizuku не знадобиться.';

  @override
  String get sharedGetShizukuDescription => 'Shizuku надає одноразовий доступ.';

  @override
  String get sharedShizukuWirelessDebugging =>
      'Скористайтеся «Налагодженням через Wi-Fi» у Shizuku, а потім поверніться.';

  @override
  String get sharedApproveInShizuku =>
      'Один раз дозвольте CopyPaste у Shizuku.';

  @override
  String get sharedGetShizuku => 'Завантажити Shizuku';

  @override
  String get sharedOpenShizuku => 'Відкрити Shizuku';

  @override
  String get sharedRunOnComputer => 'Виконайте на комп’ютері';

  @override
  String get sharedCopyAllCommands => 'Скопіювати всі команди';

  @override
  String get sharedEnableUsbDebugging =>
      'Увімкніть «Налагодження USB» і під’єднайте цей телефон.';

  @override
  String get sharedAllow => 'Дозволити';

  @override
  String get sharedApply => 'Надати';

  @override
  String get sharedSetupCommandsCopyFailed =>
      'Не вдалося скопіювати команди налаштування.';

  @override
  String get sharedShizukuOpenFailed => 'Не вдалося відкрити Shizuku.';

  @override
  String sharedSizeBytes(String size) {
    return '$size Б';
  }

  @override
  String get onboardingTitle => 'Налаштування CopyPaste';

  @override
  String get onboardingOptionalSetupTitle =>
      'Додаткове налаштування потребує уваги';

  @override
  String get onboardingOpenSystemSettings => 'Відкрити налаштування';

  @override
  String get onboardingSetupErrorTitle => 'Налаштування потребує уваги';

  @override
  String onboardingStateReadFailed(String platform) {
    return 'CopyPaste не вдалося прочитати стан налаштування $platform.';
  }

  @override
  String get onboardingSaveProgressFailed =>
      'CopyPaste не вдалося зберегти поступ налаштування.';

  @override
  String get onboardingStartAtLogin => 'Запуск під час входу';

  @override
  String get onboardingStartAtLoginSemantics =>
      'Запускати CopyPaste під час входу';

  @override
  String get onboardingQuickPasteShortcutDescription => 'З будь-якої програми';

  @override
  String get onboardingTrustLine =>
      'Зберігається зашифрованим. Секрети приховано. Виключайте програми в «Приватності».';

  @override
  String get onboardingStartAtLoginDescription =>
      'Записує скопійоване одразу після входу в систему.';

  @override
  String get onboardingStartAtLoginEnableFailed =>
      'Не вдалося ввімкнути запуск під час входу. Можна продовжити без нього.';

  @override
  String get onboardingStartAtLoginUpdateFailed =>
      'Не вдалося змінити запуск під час входу. Можна продовжити без нього.';

  @override
  String get onboardingMacosTitle => 'Налаштуйте Mac';

  @override
  String get onboardingAccessibility => 'Універсальний доступ';

  @override
  String get onboardingAutoPasteEnabled => 'Автовставлення ввімкнено';

  @override
  String get onboardingAutoPasteOptional =>
      'Необов’язково. Вставляє в програму, якою ви користувалися.';

  @override
  String get sharedPasteAccessTitle => 'Вставлення з інших програм';

  @override
  String get sharedPasteAccessAllowed =>
      'Дозволено: CopyPaste зберігає кожну копію';

  @override
  String get sharedPasteAccessNotAsked =>
      'Коли macOS запитає, виберіть «Дозволити»';

  @override
  String get sharedPasteAccessAsk =>
      'macOS питає при кожній копії. Встановіть для CopyPaste «Дозволити»';

  @override
  String get sharedPasteAccessDenied =>
      'Копії не зберігаються. Встановіть для CopyPaste «Дозволити»';

  @override
  String get sharedPasteAccessOpenFailed =>
      'Не вдалося відкрити налаштування «Конфіденційність і безпека».';

  @override
  String get onboardingMacosStartAtLoginUnavailable =>
      'Доступно у встановленій програмі CopyPaste.';

  @override
  String get onboardingLoginItemApprovalTitle =>
      'Потрібно схвалити елемент входу';

  @override
  String get onboardingLoginItemApprovalMessage =>
      'Дозвольте CopyPaste у Системних параметрах, а потім поверніться.';

  @override
  String get onboardingMacosStateReadFailed =>
      'CopyPaste не вдалося прочитати стан налаштування macOS.';

  @override
  String get onboardingMacosAccessibilityRequestFailed =>
      'Не вдалося запитати дозвіл «Універсальний доступ».';

  @override
  String get onboardingMacosStateRefreshFailed =>
      'CopyPaste не вдалося оновити стан налаштування macOS.';

  @override
  String get onboardingMacosAccessibilityRefreshFailed =>
      'Не вдалося оновити стан дозволу «Універсальний доступ».';

  @override
  String get onboardingMacosLoginItemsOpenFailed =>
      'Не вдалося відкрити налаштування «Елементи входу».';

  @override
  String get onboardingMacosStartAtLoginApproval =>
      'Запуск під час входу потребує схвалення в Системних параметрах.';

  @override
  String get onboardingMacosStartAtLoginDisableFailed =>
      'Не вдалося вимкнути запуск під час входу.';

  @override
  String get onboardingWindowsTitle => 'Налаштуйте ПК';

  @override
  String get onboardingWindowsStartAtLoginUnavailable =>
      'Недоступно для цього встановлення. Можна продовжити без цього.';

  @override
  String get onboardingTaskManagerDisabledTitle =>
      'Вимкнено в Диспетчері завдань';

  @override
  String get onboardingTaskManagerDisabledMessage =>
      'Увімкніть CopyPaste у списку програм автозавантаження Windows, а потім поверніться.';

  @override
  String get onboardingWindowsTaskManagerDisabled =>
      'Запуск під час входу вимкнено в Диспетчері завдань. Його можна ввімкнути пізніше в Настройках Windows.';

  @override
  String get onboardingWindowsStartAtLoginUnavailableNotice =>
      'Запуск під час входу недоступний. Можна продовжити без нього.';

  @override
  String get onboardingWindowsStateReadFailed =>
      'CopyPaste не вдалося прочитати стан налаштування Windows.';

  @override
  String get onboardingWindowsStartupSettingsFailed =>
      'Не вдалося відкрити налаштування автозавантаження Windows.';

  @override
  String get onboardingWindowsStartAtLoginChangeLater =>
      'Не вдалося змінити запуск під час входу. Це можна змінити пізніше в Налаштуваннях.';

  @override
  String get onboardingLinuxChecking =>
      'Перевірка сеансу робочого середовища Linux.';

  @override
  String get onboardingLinuxTitle => 'Налаштуйте робоче середовище Linux';

  @override
  String get onboardingLinuxSubtitle =>
      'CopyPaste потребує перевіреної інтеграції з робочим середовищем, щоб визначати джерело кліпів і підтримувати Quick Paste.';

  @override
  String get onboardingLinuxSession => 'Сеанс робочого середовища';

  @override
  String get onboardingLinuxX11Detected => 'Виявлено сеанс X11.';

  @override
  String get onboardingLinuxWaylandDetected => 'Виявлено сеанс Wayland.';

  @override
  String get onboardingLinuxSessionUnsupported =>
      'Не виявлено підтримуваного сеансу X11 або Wayland.';

  @override
  String get onboardingLinuxCapture => 'Запис буфера обміну';

  @override
  String get onboardingLinuxCaptureReady => 'Готово.';

  @override
  String get onboardingLinuxCompanion => 'Супровідний компонент GNOME або KDE';

  @override
  String get onboardingLinuxCompanionReady => 'Готово.';

  @override
  String get onboardingLinuxCompanionCapturePaused =>
      'Запис буфера обміну призупинено через виключення програм-джерел. Увімкніть підписаний супровідний компонент, щоб відновити його.';

  @override
  String get onboardingLinuxCompanionInstall =>
      'Постачається з CopyPaste. Відкрийте налаштування, щоб увімкнути його, а потім поверніться сюди.';

  @override
  String get onboardingLinuxCompanionNextLogin =>
      'Увімкнено. Вийдіть і увійдіть знову, а потім відкрийте CopyPaste.';

  @override
  String get onboardingLinuxOpenSetup => 'Налаштувати';

  @override
  String get onboardingLinuxKeyboardControl => 'Керування клавіатурою';

  @override
  String get onboardingLinuxKeyboardAllowed => 'Дозволено для Quick Paste.';

  @override
  String get onboardingLinuxKeyboardUnsupported =>
      'Недоступне в цьому сеансі робочого середовища.';

  @override
  String get onboardingLinuxAllowKeyboard => 'Дозволити керування клавіатурою';

  @override
  String get onboardingLinuxQuickPasteReady => 'Готово.';

  @override
  String get onboardingLinuxQuickPastePending =>
      'Запрацює, щойно буде активовано потрібну інтеграцію з робочим середовищем.';

  @override
  String get onboardingLinuxLinks => 'Посилання CopyPaste';

  @override
  String get onboardingLinuxLinksRegistered => 'Відкриваються в цій програмі.';

  @override
  String get onboardingLinuxLinksUnregistered =>
      'Зареєструйте посилання CopyPaste для запрошень до сполучення.';

  @override
  String get onboardingLinuxRegisterLinks => 'Зареєструвати посилання';

  @override
  String get onboardingLinuxScreenshotBlocking => 'Блокування знімків екрана';

  @override
  String get onboardingLinuxScreenshotBlockingUnavailable =>
      'Недоступне в Linux. Збережені дані залишаються зашифрованими.';

  @override
  String get onboardingLinuxCheckAgain => 'Перевірити знову';

  @override
  String get onboardingLinuxStatusReadFailed =>
      'CopyPaste не вдалося прочитати стан інтеграції з Linux.';

  @override
  String get onboardingLinuxSetupOpenFailed =>
      'Не вдалося налаштувати інтеграцію з робочим середовищем.';

  @override
  String get onboardingLinuxKeyboardDenied =>
      'Дозвіл на керування клавіатурою не надано.';

  @override
  String get onboardingLinuxStartAtLoginFailed =>
      'Не вдалося змінити запуск під час входу.';

  @override
  String get onboardingLinuxLinksFailed =>
      'Не вдалося зареєструвати посилання CopyPaste.';

  @override
  String get onboardingLinuxStatusRefreshFailed =>
      'Не вдалося оновити стан інтеграції з Linux.';

  @override
  String get onboardingLinuxX11ClipboardUnavailable =>
      'У цьому сеансі X11 немає доступу до буфера обміну.';

  @override
  String get onboardingLinuxSessionRequired =>
      'Для CopyPaste потрібен сеанс робочого середовища X11 або Wayland.';

  @override
  String get onboardingAndroidFullCapture => 'Повний запис';

  @override
  String get onboardingAndroidBackgroundCapture => 'Фоновий запис';

  @override
  String get onboardingAndroidFullCaptureDescription =>
      'Налаштуйте один раз, а потім перевірте справжнім копіюванням.';

  @override
  String get onboardingAndroidLimitedCapture => 'Обмежений запис';

  @override
  String get onboardingAndroidLimitedCaptureDescription =>
      'Поділіться в CopyPaste або поверніться після копіювання.';

  @override
  String get onboardingAndroidNotification => 'Сповіщення про запис';

  @override
  String get onboardingAndroidNotificationDescription =>
      'Потрібне під час запису';

  @override
  String get onboardingAndroidBackgroundActivity => 'Фонова активність';

  @override
  String get onboardingAndroidBackgroundActivityDescription =>
      'Рекомендовано, щоб зменшити втрати під час запису';

  @override
  String get onboardingAndroidOpen => 'Відкрити';

  @override
  String get onboardingAndroidApplyAccess => 'Надати доступ до запису';

  @override
  String get onboardingAndroidApplyAccessDescription =>
      'Одноразово. Потім Shizuku не знадобиться.';

  @override
  String get onboardingAndroidFullCaptureLater =>
      'Повний запис можна налаштувати пізніше.';

  @override
  String get onboardingAndroidCaptureWorking => 'Фоновий запис працює';

  @override
  String get onboardingAndroidVerifyCopy => 'Перевірте справжнім копіюванням';

  @override
  String get onboardingAndroidCopyReached =>
      'Новий кліп з’явився в локальній Історії.';

  @override
  String get onboardingAndroidCopyInstruction =>
      'Скопіюйте щось в іншій програмі, а потім поверніться сюди.';

  @override
  String get onboardingAndroidStartCapture => 'Почати запис';

  @override
  String get onboardingAndroidStateReadFailed =>
      'CopyPaste не вдалося прочитати стан налаштування Android.';

  @override
  String get onboardingAndroidStateRefreshFailed =>
      'Не вдалося оновити стан запису Android.';

  @override
  String get onboardingAndroidMonitoringUnavailable =>
      'Відстеження налаштування Android недоступне.';

  @override
  String get onboardingAndroidIntakeFailed =>
      'Не вдалося ввімкнути запис буфера обміну.';

  @override
  String get onboardingAndroidStopCaptureFailed =>
      'Не вдалося зупинити фоновий запис.';

  @override
  String get onboardingAndroidBatterySettingsFailed =>
      'Не вдалося відкрити налаштування акумулятора.';

  @override
  String get onboardingAndroidGrantsFailed =>
      'CopyPaste дозволено в Shizuku, але не вдалося надати доступ до запису.';

  @override
  String get onboardingAndroidAllowInShizuku =>
      'Дозвольте CopyPaste у Shizuku, щоб надати доступ до запису.';

  @override
  String get onboardingAndroidGrantAccessFirst =>
      'Спочатку надайте фоновий доступ до буфера обміну.';

  @override
  String get onboardingAndroidAllowNotificationsFirst =>
      'Дозвольте сповіщення, перш ніж починати фоновий запис.';

  @override
  String get onboardingAndroidStartCaptureFailed =>
      'Не вдалося почати фоновий запис.';

  @override
  String get onboardingAndroidSetupOpenFailed =>
      'Не вдалося відкрити налаштування запису Android.';

  @override
  String get onboardingAndroidChoiceSaveFailed =>
      'Не вдалося зберегти вибір налаштування Android.';

  @override
  String get modulesMarketplaceTab => 'Каталог';

  @override
  String get modulesInstalledTab => 'Встановлені';

  @override
  String get modulesRefresh => 'Оновити';

  @override
  String get modulesInstallFromFile => 'Встановити з файлу';

  @override
  String get modulesPackageFileType => 'Модуль CopyPaste';

  @override
  String get modulesSearchPlaceholder => 'Пошук модулів';

  @override
  String get modulesOperationFailed => 'Не вдалося виконати операцію з модулем';

  @override
  String get modulesUnavailableTitle => 'Модулі недоступні';

  @override
  String get modulesNoneInstalled => 'Немає встановлених модулів';

  @override
  String get modulesNoMatches => 'Немає відповідних модулів';

  @override
  String get modulesChooseFromMarketplace => 'Виберіть модуль у каталозі.';

  @override
  String get modulesTryDifferentSearch => 'Спробуйте інший запит.';

  @override
  String get modulesMarketplaceUnavailableTitle => 'Каталог недоступний';

  @override
  String get modulesNoneAvailable => 'Немає доступних модулів';

  @override
  String get modulesNoneAvailableMessage =>
      'Модулі з’являться тут після публікації.';

  @override
  String modulesEnableModule(String module) {
    return 'Увімкнути $module';
  }

  @override
  String get modulesInstall => 'Встановити';

  @override
  String modulesUpdateTo(String version) {
    return 'Оновити до $version';
  }

  @override
  String get modulesRemoveModule => 'Вилучити модуль';

  @override
  String get modulesModuleSettings => 'Налаштування модуля';

  @override
  String modulesSettingsTitle(String module) {
    return 'Налаштування модуля $module';
  }

  @override
  String get modulesDownloadingModel => 'Завантаження мовної моделі…';

  @override
  String get modulesRun => 'Виконати';

  @override
  String modulesRemoveTitle(String module) {
    return 'Вилучити $module?';
  }

  @override
  String get modulesRemoveMessage =>
      'Модуль і його локальні налаштування буде вилучено.';

  @override
  String get modulesRemove => 'Вилучити';

  @override
  String get modulesRemoveFailed => 'Не вдалося вилучити модуль.';

  @override
  String get modulesCloseSettings => 'Закрити налаштування модуля';

  @override
  String get modulesRemoved => 'Модуль вилучено';

  @override
  String get modulesNoSettingsTitle => 'Немає додаткових налаштувань';

  @override
  String get modulesSetUpSmsAccess => 'Налаштувати доступ до SMS';

  @override
  String get modulesRestartApp => 'Перезапустити CopyPaste';

  @override
  String get modulesSmsAccessTitle => 'Доступ до SMS';

  @override
  String get modulesCloseSmsAccess => 'Закрити панель доступу до SMS';

  @override
  String get modulesSmsReady =>
      'Доступ готовий. Увімкніть модуль «SMS-коди», щоб почати копіювати нові коди.';

  @override
  String get modulesSmsAllowAccess =>
      'Надайте доступ, щоб копіювати коди з нових SMS.';

  @override
  String get modulesSmsNotification => 'Сповіщення SMS';

  @override
  String get modulesSmsNotificationDescription =>
      'Потрібне під час роботи модуля «SMS-коди»';

  @override
  String get modulesSmsConsent => 'Одне торкання на код';

  @override
  String get modulesSmsConsentDescription =>
      'Торкніться «SMS-код» у швидких налаштуваннях, потім «Дозволити»';

  @override
  String get modulesSmsConsentListening =>
      'Очікування наступного коду 5 хвилин';

  @override
  String get modulesSmsConsentUnavailable =>
      'Потрібні Сервіси Google Play. Використайте CopyPaste SMS.';

  @override
  String get modulesSmsWaitForCode => 'Чекати код';

  @override
  String get modulesSmsConsentFailed => 'Не вдалося почати очікування коду.';

  @override
  String get modulesSmsAutomaticOptional =>
      'Необов’язково: копіювати кожен код без торкання';

  @override
  String get modulesSmsApp => 'CopyPaste SMS';

  @override
  String get modulesSmsAppDescription =>
      'Окремий застосунок, що єдиний читає SMS';

  @override
  String get modulesSmsApplyAccess => 'Надати доступ до SMS';

  @override
  String get modulesSmsApplyAccessDescription => 'Потрібно лише один раз.';

  @override
  String get modulesSmsSetupFailed => 'Не вдалося налаштувати SMS';

  @override
  String get modulesFileSelectionFailed => 'Не вдалося вибрати файл';

  @override
  String get modulesChooseFile => 'Вибрати файл';

  @override
  String modulesModelReady(String model) {
    return 'Модель $model готова';
  }

  @override
  String modulesModelDownload(String model, String size) {
    return 'Модель $model · завантаження $size МіБ';
  }

  @override
  String get modulesPlatformsUnknown => 'Платформи: невідомо';

  @override
  String modulesPlatforms(String platforms) {
    return 'Платформи: $platforms';
  }

  @override
  String get modulesCatalogSignatureInvalid =>
      'Підпис каталогу модулів недійсний.';

  @override
  String get modulesCatalogOutdated => 'Каталог модулів застарів.';

  @override
  String get modulesMarketplaceConnectFailed =>
      'Не вдалося під’єднатися до каталогу модулів.';

  @override
  String get modulesMarketplaceTimeout => 'Каталог модулів не відповів.';

  @override
  String get modulesIncompatible => 'Цей модуль несумісний із цим пристроєм.';

  @override
  String get modulesPackageSizeInvalid => 'Недійсний розмір пакета модуля.';

  @override
  String get modulesDownloadInterrupted => 'Завантаження модуля перервано.';

  @override
  String get modulesDownloadTimeout =>
      'Час очікування завантаження модуля минув.';

  @override
  String get modulesPackageUrlUntrusted => 'Адреса пакета модуля ненадійна.';

  @override
  String get modulesDownloadLeftGithub =>
      'Завантаження модуля переспрямовано за межі GitHub.';

  @override
  String get modulesDownloadTooManyRedirects =>
      'Завантаження модуля має забагато переспрямувань.';

  @override
  String get modulesDownloadTooLarge => 'Розмір завантаження модуля завеликий.';

  @override
  String get modulesPackageIntegrityFailed =>
      'Пакет модуля не пройшов перевірку цілісності.';

  @override
  String get modulesDownloadUnavailable =>
      'Завантаження цього модуля зараз недоступне.';

  @override
  String get modulesMarketplaceUnavailableRetry =>
      'Каталог модулів недоступний. Спробуйте ще раз.';

  @override
  String get modulesCatalogInvalid => 'Каталог модулів недійсний.';

  @override
  String get modulesThisSystem => 'ця система';

  @override
  String modulesSystemRequirement(String system, String version) {
    return '$system $version або новіша';
  }

  @override
  String get modulesNotAvailableForDevice => 'Недоступно для цього пристрою.';

  @override
  String get modulesAppVersionUnverified =>
      'Не вдалося перевірити встановлену версію CopyPaste.';

  @override
  String modulesAppVersionUnsupported(String version) {
    return 'Цей модуль не підтримує CopyPaste $version.';
  }

  @override
  String modulesRequires(String requirement) {
    return 'Потрібно: $requirement.';
  }

  @override
  String get modulesSmsSetupRequired =>
      'Налаштуйте доступ до SMS, перш ніж вмикати цей модуль.';

  @override
  String get modulesSmsMonitoringStillEnabled =>
      'Не вдалося запустити відстеження SMS. Модуль досі ввімкнено; вимкніть його знову, щоб повторити спробу.';

  @override
  String get modulesSmsMonitoringDisabled =>
      'Не вдалося запустити відстеження SMS. Модуль вимкнено.';

  @override
  String get modulesSmsMonitoringUnconfirmed =>
      'Не вдалося запустити відстеження SMS. Не вдалося підтвердити, чи ввімкнено модуль.';

  @override
  String get modulesSmsMonitoringFailed =>
      'Не вдалося запустити відстеження SMS.';

  @override
  String get modulesSmsAndroidOnly => 'Доступ до SMS можливий лише на Android.';

  @override
  String get modulesSmsMonitoringNeedsSetup =>
      'Відстеження SMS потребує налаштування.';

  @override
  String get modulesSmsMonitoringUnavailable =>
      'Не вдалося перевірити відстеження SMS.';

  @override
  String get modulesOperationIncomplete =>
      'Не вдалося завершити операцію з модулем.';

  @override
  String get modulesUnsupportedEvent =>
      'Модуль використовує непідтримувану подію.';

  @override
  String get modulesUnsupportedResult =>
      'Модуль повернув непідтримуваний результат.';

  @override
  String get modulesUnsupportedField =>
      'Модуль використовує непідтримуване поле.';

  @override
  String get modulesResponseInvalid => 'Недійсна відповідь модуля.';

  @override
  String get modulesFileSelectionUnavailable => 'Тут це недоступно.';

  @override
  String modulesFileNotAccepted(String field) {
    return 'Файл у полі «$field» не підходить.';
  }

  @override
  String get modulesSmsVerifyFailed => 'Не вдалося перевірити доступ до SMS.';

  @override
  String get modulesSmsAllowNotifications =>
      'Дозвольте сповіщення, щоб модуль «SMS-коди» працював у фоновому режимі.';

  @override
  String get modulesSmsNotGranted => 'Доступ до SMS не надано.';

  @override
  String get modulesSmsConfigureFailed =>
      'Не вдалося налаштувати доступ до SMS.';

  @override
  String get onboardingLinuxContinueBasic => 'Продовжити з базовим записом';

  @override
  String get onboardingLinuxCompanionOptional =>
      'Необов’язково. Потрібно для Quick Paste і виключення програм-джерел.';

  @override
  String get onboardingLinuxKeyboardOptional =>
      'Необов’язково. Потрібно, щоб через Quick Paste можна було повертатися до попередньої програми.';

  @override
  String get onboardingLinuxWaylandClipboardUnavailable =>
      'У цьому сеансі Wayland немає доступу до буфера обміну. Увімкніть підписаний супровідний компонент для GNOME або KDE, а потім перевірте знову.';

  @override
  String get sharedLinuxCaptureWaylandUnreachable =>
      'Немає доступу до дисплея Wayland. Перезапустіть CopyPaste.';

  @override
  String get sharedLinuxCaptureXwaylandOnly =>
      'Доступний лише XWayland. Запустіть CopyPaste зі стільниці.';

  @override
  String get sharedLinuxCaptureDataControlMissing =>
      'Цей композитор блокує доступ до буфера обміну. Використайте сеанс X11.';

  @override
  String get sharedLinuxCaptureCompanionRequired =>
      'Для запису потрібен супровідний компонент. Відкрийте налаштування, а якщо запис не почнеться, вийдіть і увійдіть знову.';

  @override
  String get sharedLinuxCaptureCompanionOutdated =>
      'Супровідний компонент застарів. Відкрийте налаштування, щоб оновити його, а потім вийдіть і увійдіть знову.';

  @override
  String get sharedLinuxCaptureNoSeat =>
      'Композитор не повідомляє про місце введення. Вийдіть і увійдіть знову.';

  @override
  String get sharedLinuxCaptureSandboxed =>
      'Пісочниця приховує буфер обміну. Установіть пакет deb або AppImage.';

  @override
  String get sharedLinuxCaptureX11Unreachable =>
      'Не вдається відкрити дисплей X11. Перезапустіть CopyPaste.';

  @override
  String get sharedLinuxCaptureXfixesMissing =>
      'X-сервер не підтримує XFixes 2. Оновіть його або використайте Wayland.';

  @override
  String get sharedLinuxCaptureReconnecting =>
      'З’єднання з буфером обміну втрачено. Повторне підключення…';

  @override
  String get sharedLinuxCaptureBasic =>
      'Базовий запис увімкнено. Копії зберігаються без програми-джерела.';

  @override
  String get sharedLinuxCaptureExclusionsUnsupported =>
      'Запис буфера обміну призупинено через виключення програм-джерел, бо це робоче середовище не повідомляє програму-джерело. Видаліть виключені програми, щоб відновити запис.';

  @override
  String get sharedLinuxCaptureGnomeUnsupported =>
      'CopyPaste ще не підтримує цю версію GNOME, тому запис буфера обміну та Quick Paste тут не працюють. Перевірте оновлення CopyPaste.';

  @override
  String get sharedLinuxCaptureUnavailable =>
      'Запис буфера обміну недоступний. Перевірте знову.';

  @override
  String get historyMoreActions => 'Інші дії';

  @override
  String get historyTagsAction => 'Теги…';

  @override
  String deviceAuthReasonUnlockSecrets(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'розблокувати секретні кліпи',
      'other': 'Розблокувати секретні кліпи',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonCopySecret(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'скопіювати секретний кліп',
      'other': 'Скопіювати секретний кліп',
    });
    return '$_temp0';
  }

  @override
  String deviceAuthReasonUnlockApp(String platform) {
    String _temp0 = intl.Intl.selectLogic(platform, {
      'macos': 'розблокувати CopyPaste',
      'other': 'Розблокувати CopyPaste',
    });
    return '$_temp0';
  }

  @override
  String get appLockTitle => 'CopyPaste заблоковано';

  @override
  String get appLockMessage => 'Розблокуйте, щоб побачити історію.';

  @override
  String get appLockUnlock => 'Розблокувати';

  @override
  String get commonOn => 'Увімкнено';

  @override
  String get commonOff => 'Вимкнено';

  @override
  String get settingsQuickPasteStartFailed =>
      'Не вдалося запустити Quick Paste, тому його скорочення не працює.';

  @override
  String settingsQuickPasteShortcutInUse(String shortcut) {
    return '$shortcut використовує інша програма. Виберіть інше скорочення.';
  }

  @override
  String get devicesEmptyTitle => 'Інших пристроїв ще не сполучено';

  @override
  String get devicesEmptyMessage =>
      'Сполучіть пристрій у тій самій мережі, щоб синхронізувати історію.';

  @override
  String get pairingStateNotCompleted => 'Сполучення не завершено';

  @override
  String get pairingStepInvite => 'Запрошення';

  @override
  String get pairingStepScan => 'Сканування';

  @override
  String get pairingStepCode => 'Код';

  @override
  String get pairingStepRequest => 'Запит';

  @override
  String get pairingStepConnect => 'З’єднання';

  @override
  String get pairingStepConfirm => 'Підтвердження';

  @override
  String get pairingStepPaired => 'Сполучено';

  @override
  String get pairingOtherDevice => 'Інший пристрій';

  @override
  String get pairingDecisionNotConfirmed => 'Ще не підтверджено';

  @override
  String get pairingDecisionSending => 'Надсилання рішення…';

  @override
  String get pairingDecisionConfirmed => 'Підтверджено';

  @override
  String get pairingDecisionRejected => 'Відхилено';

  @override
  String get pairingDecisionWaiting => 'Очікування підтвердження';

  @override
  String get pairingDecisionUnknown => 'Відповідь невідома';

  @override
  String get pairingCodeNotAccepted =>
      'Код не прийнято. Можливо, він застарів; перевірте інший пристрій.';

  @override
  String get pairingDecisionAfterLocalConfirm =>
      'З\'явиться після вашого підтвердження';

  @override
  String syncHeaderDeviceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пристрою',
      many: '$count пристроїв',
      few: '$count пристрої',
      one: '$count пристрій',
    );
    return '$_temp0';
  }

  @override
  String historyClipLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count рядка',
      many: '$count рядків',
      few: '$count рядки',
      one: '$count рядок',
    );
    return '$_temp0';
  }

  @override
  String get appNavigationLabel => 'Головна навігація';

  @override
  String sharedStepCounter(int step, int count) {
    return 'Крок $step з $count';
  }

  @override
  String sharedStepSemantics(int step, int count, String name) {
    return 'Крок $step з $count: $name';
  }

  @override
  String get modulesPhaseDownload => 'Завантаження';

  @override
  String get modulesPhaseInstall => 'Встановлення';

  @override
  String modulesInstallingModule(String module) {
    return 'Встановлення модуля $module';
  }

  @override
  String modulesUpdatingModule(String module) {
    return 'Оновлення модуля $module';
  }

  @override
  String get commonDismiss => 'Закрити';

  @override
  String get settingsRetentionConfirmTitle => 'Вилучити старішу історію?';

  @override
  String settingsRetentionConfirmMessage(String limit) {
    return 'Нове обмеження: $limit. Старіші незакріплені кліпи буде остаточно видалено.';
  }

  @override
  String get settingsStorageQuotaConfirmTitle => 'Зменшити квоту сховища?';

  @override
  String settingsStorageQuotaConfirmMessage(String size) {
    return 'Нова квота: $size. Найстаріші незакріплені кліпи понад неї буде остаточно видалено.';
  }

  @override
  String get settingsHistoryLimitConfirmTitle =>
      'Зменшити обмеження кількості?';

  @override
  String settingsHistoryLimitConfirmMessage(String limit) {
    return 'Нове обмеження: $limit. Найстаріші незакріплені кліпи понад нього буде остаточно видалено.';
  }

  @override
  String get settingsLimitConfirmAction => 'Застосувати обмеження';

  @override
  String get settingsHideEverywhereTitle => 'Повністю приховати CopyPaste?';

  @override
  String get settingsHideEverywhereMessage =>
      'Якщо обидва вимкнено, значка немає. Щоб відкрити CopyPaste, запустіть його знову.';

  @override
  String settingsHideEverywhereShortcutMessage(String shortcut) {
    return 'Якщо обидва вимкнено, значка немає. Щоб відкрити, натисніть $shortcut або запустіть CopyPaste знову.';
  }

  @override
  String get settingsHideEverywhereAction => 'Приховати';

  @override
  String get settingsExportDoneTitle => 'Текстову історію експортовано';

  @override
  String get settingsBackupDoneTitle => 'Резервну копію створено';

  @override
  String get settingsRestoreDoneTitle => 'Історію відновлено';

  @override
  String get historyImportDoneTitle => 'Історію імпортовано';

  @override
  String get historyImportCancelledTitle => 'Імпорт зупинено';

  @override
  String get historyImportCancelledMessage =>
      'Уже додані кліпи залишаться в історії.';

  @override
  String settingsExportedTextClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count текстового кліпу',
      many: '$count текстових кліпів',
      few: '$count текстові кліпи',
      one: '$count текстовий кліп',
    );
    return '$_temp0';
  }

  @override
  String settingsExportUnreadableClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count не вдалося прочитати',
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
      other: 'Імпортовано $countString кліпу',
      many: 'Імпортовано $countString кліпів',
      few: 'Імпортовано $countString кліпи',
      one: 'Імпортовано $countString кліп',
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
      other: 'пропущено $countString дубліката',
      many: 'пропущено $countString дублікатів',
      few: 'пропущено $countString дублікати',
      one: 'пропущено $countString дублікат',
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
      other: 'пропущено $countString',
      many: 'пропущено $countString',
      few: 'пропущено $countString',
      one: 'пропущено $countString',
    );
    return '$_temp0';
  }

  @override
  String settingsOutcomeDetail(String outcome, String detail) {
    return '$outcome · $detail';
  }

  @override
  String sharedSizeKibibytes(String size) {
    return '$size КіБ';
  }

  @override
  String sharedSizeMebibytes(String size) {
    return '$size МіБ';
  }

  @override
  String sharedSizeGibibytes(String size) {
    return '$size ГіБ';
  }

  @override
  String storageUsageOfQuota(String used, String quota) {
    return 'Використано $used з $quota';
  }

  @override
  String storageUsageNoQuota(String used) {
    return 'Використано $used';
  }

  @override
  String get storageUsageOverQuota => 'Квоту перевищено';

  @override
  String storageUsageOldestClip(String date) {
    return 'Найстаріший кліп: $date';
  }

  @override
  String storageUsageDetail(String usage, String detail) {
    return '$usage · $detail';
  }

  @override
  String settingsStorageQuotaConfirmRemovesMessage(String size, String used) {
    return 'Нова квота: $size. Зайнято $used, тож найстаріші незакріплені кліпи буде остаточно видалено.';
  }

  @override
  String historySectionClipCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кліпу',
      many: '$count кліпів',
      few: '$count кліпи',
      one: '$count кліп',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenApp => 'Відкрити CopyPaste';

  @override
  String get trayOpenQuickPaste => 'Відкрити Quick Paste';

  @override
  String trayOpenQuickPasteWithShortcut(String shortcut) {
    return 'Відкрити Quick Paste ($shortcut)';
  }

  @override
  String get trayRecent => 'Нещодавні';

  @override
  String get trayRecentLoading => 'Завантаження…';

  @override
  String get trayRecentFailed => 'Не вдалося завантажити кліпи';

  @override
  String get trayRecentEmpty => 'Кліпів ще немає';

  @override
  String trayRecentHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count нещодавнього кліпу приховано',
      many: '$count нещодавніх кліпів приховано',
      few: '$count нещодавні кліпи приховано',
      one: '$count нещодавній кліп приховано',
    );
    return '$_temp0';
  }

  @override
  String get trayRecentSecret => 'Секрет';

  @override
  String get trayCopyLatestFromOtherDevice =>
      'Копіювати останній з іншого пристрою';

  @override
  String get trayCaptureNow => 'Записати зараз';

  @override
  String trayPausedUntil(String time) {
    return 'Призупинено до $time';
  }

  @override
  String get trayPauseFor => 'Призупинити на…';

  @override
  String get trayPauseFor15Minutes => '15 хвилин';

  @override
  String get trayPauseForOneHour => '1 годину';

  @override
  String get trayPauseUntilResumed => 'Доки не відновлю';

  @override
  String trayPasteQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paste Queue: $count кліпу',
      many: 'Paste Queue: $count кліпів',
      few: 'Paste Queue: $count кліпи',
      one: 'Paste Queue: $count кліп',
    );
    return '$_temp0';
  }

  @override
  String trayPasteQueueCollecting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Збирання: $count кліпу',
      many: 'Збирання: $count кліпів',
      few: 'Збирання: $count кліпи',
      one: 'Збирання: $count кліп',
    );
    return '$_temp0';
  }

  @override
  String trayRecentlySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Нещодавно пропущені ($count)',
      many: 'Нещодавно пропущені ($count)',
      few: 'Нещодавно пропущені ($count)',
      one: 'Нещодавно пропущений ($count)',
    );
    return '$_temp0';
  }

  @override
  String get trayOpenContentRules => 'Відкрити правила вмісту';

  @override
  String get trayRecentSettingsTitle => 'Смуга меню і трей';

  @override
  String get trayRecentSettingsDescription =>
      'Що меню в смузі меню або треї показує в розділі «Нещодавні».';

  @override
  String get trayRecentCountTitle => 'Нещодавні кліпи';

  @override
  String get trayRecentCountDescription =>
      'Скільки найновіших кліпів показує меню.';

  @override
  String get trayRecentPreviewTitle => 'Попередній перегляд нещодавніх кліпів';

  @override
  String get trayRecentPreviewDescription =>
      'Скільки тексту кліпів показує меню.';

  @override
  String get trayRecentPreviewFull => 'Повний перегляд';

  @override
  String get trayRecentPreviewTitles => 'Лише тип і джерело';

  @override
  String get trayRecentPreviewHidden => 'Приховано';

  @override
  String get trayRecentSettingsKeywords =>
      'трей смуга меню нещодавні перегляд приватність кількість';

  @override
  String get transformsPaletteTitle => 'Перетворити текст';

  @override
  String get transformsFilterPlaceholder => 'Фільтрувати перетворення';

  @override
  String get transformsNoMatches => 'Немає відповідних перетворень';

  @override
  String get transformsGroupResults => 'Результати';

  @override
  String get transformsGroupSuggested => 'Рекомендовані';

  @override
  String get transformsGroupRecent => 'Нещодавні';

  @override
  String get transformsGroupFavorites => 'Улюблені';

  @override
  String get transformsGroupPipelines => 'Конвеєри';

  @override
  String get transformsCategoryStructure => 'JSON, YAML, CSV і XML';

  @override
  String get transformsCategoryEncode => 'Кодування й декодування';

  @override
  String get transformsCategoryCase => 'Регістр';

  @override
  String get transformsCategoryHash => 'Хеші';

  @override
  String get transformsCategoryLines => 'Рядки й пробіли';

  @override
  String get transformsCategoryClean => 'Очищення';

  @override
  String get transformsCategoryUrl => 'Посилання';

  @override
  String get transformsCategoryMarkup => 'Форматований текст і Markdown';

  @override
  String get transformsCategoryDev => 'Для розробників';

  @override
  String get transformsCategoryOther => 'Інше';

  @override
  String transformsStepLabel(int step, String name) {
    return '$step · $name';
  }

  @override
  String transformsThenLabel(String name) {
    return 'Далі: $name';
  }

  @override
  String get transformsStepEnabled => 'Виконувати цей крок';

  @override
  String get transformsMoveEarlier => 'Перемістити вище';

  @override
  String get transformsMoveLater => 'Перемістити нижче';

  @override
  String get transformsRemoveStep => 'Видалити крок';

  @override
  String get transformsSavePipeline => 'Зберегти як конвеєр';

  @override
  String get transformsSavePipelineTitle => 'Зберегти конвеєр';

  @override
  String get transformsSavePipelineFailed => 'Не вдалося зберегти конвеєр.';

  @override
  String get transformsPipelineNameLabel => 'Назва';

  @override
  String get transformsPipelineDescriptionLabel => 'Опис (необов\'язково)';

  @override
  String get transformsPipelineStepsLabel => 'Кроки';

  @override
  String get transformsPipelineNoSteps => 'Додайте принаймні один крок.';

  @override
  String get transformsPipelineNameRequired => 'Введіть назву.';

  @override
  String get transformsPipelineNameTooLong => 'Не більше 80 символів.';

  @override
  String get transformsPipelineNameTaken => 'Інший конвеєр уже має цю назву.';

  @override
  String get transformsPipelineSavedTitle => 'Конвеєр збережено';

  @override
  String transformsPipelineSavedMessage(String name) {
    return '$name тепер у розділі «Конвеєри».';
  }

  @override
  String transformsPipelineSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кроку',
      many: '$count кроків',
      few: '$count кроки',
      one: '$count крок',
    );
    return '$_temp0';
  }

  @override
  String transformsPipelineCopyName(String name, int index) {
    return '$name ($index)';
  }

  @override
  String get transformsRemovedPipeline => 'Видалений конвеєр';

  @override
  String get transformsNeedsNewerVersion => 'Потрібна новіша версія CopyPaste';

  @override
  String get transformsLoadFailed => 'Не вдалося завантажити перетворення.';

  @override
  String get transformsNotTextTitle => 'Перетворення працюють із текстом';

  @override
  String get transformsNotTextMessage =>
      'Цей кліп — зображення, файл або колір. Виберіть текстовий кліп або скопіюйте текст.';

  @override
  String get transformsPlainTextHint =>
      'Результат — звичайний текст без форматування.';

  @override
  String get transformsNothingTitle => 'Немає що перетворювати';

  @override
  String get transformsNothingMessage =>
      'Скопіюйте текст або виберіть кліп з історії.';

  @override
  String get transformsPickTransform => 'Виберіть перетворення';

  @override
  String get transformsPickTransformHint =>
      'Tab додає його як крок. Enter застосовує результат.';

  @override
  String get transformsPreviewing => 'Оновлення попереднього перегляду…';

  @override
  String transformsCounts(int lines, int words, int chars) {
    return 'Рядків: $lines · Слів: $words · Символів: $chars';
  }

  @override
  String get transformsNoChanges => 'Без змін';

  @override
  String transformsTruncated(String size) {
    return 'Показано перші 64 КіБ із $size';
  }

  @override
  String get transformsRandom => 'Випадково';

  @override
  String get transformsNotRun => 'Не виконано';

  @override
  String get transformsSensitiveHidden =>
      'Результат конфіденційний і прихований.';

  @override
  String get transformsReveal => 'Показати';

  @override
  String get transformsPaneOutput => 'Результат';

  @override
  String get transformsPaneInput => 'Вхідні дані';

  @override
  String get transformsPaneChanges => 'Зміни';

  @override
  String get transformsCannotTransform => 'Не вдається перетворити цей текст';

  @override
  String transformsStepFailed(int step, String name, String message) {
    return 'Крок $step · $name: $message';
  }

  @override
  String get transformsUseHexOutput => 'Показати в hex';

  @override
  String get transformsActionPaste => 'Вставити';

  @override
  String get transformsActionSave => 'Зберегти як новий кліп';

  @override
  String get transformsCopiedMessage => 'Результат також в історії.';

  @override
  String get transformsSavedTitle => 'Збережено';

  @override
  String get transformsSavedMessage => 'Результат — новий кліп в історії.';

  @override
  String get transformsPasteFailedTitle => 'Не вдалося вставити';

  @override
  String get transformsPasteFailedMessage =>
      'Результат у буфері обміну. Вставте його вручну.';

  @override
  String transformsErrorAt(String message, int line, int column) {
    return '$message у рядку $line, стовпці $column';
  }

  @override
  String get transformsErrorBinary => 'Декодовані дані двійкові, а не текст';

  @override
  String get transformsErrorTooLarge => 'Завеликий для перетворення';

  @override
  String get transformsErrorInvalidParam => 'Налаштування цього кроку недійсне';

  @override
  String get transformsErrorCancelled => 'Скасовано';

  @override
  String get transformsErrorTooExpensive => 'Шаблон надто складний';

  @override
  String get transformsErrorPattern => 'Шаблон недійсний';

  @override
  String get transformsErrorTimestampUnit =>
      'Виберіть, чи число в секундах, чи в мілісекундах';

  @override
  String get transformsErrorTimeLimit => 'Тривало надто довго';

  @override
  String get transformsErrorExternalEntity => 'Зовнішні сутності заборонені';

  @override
  String get transformsErrorJwtEncrypted =>
      'Зашифровані токени не можна декодувати';

  @override
  String get transformsErrorJson => 'Недійсний JSON';

  @override
  String get transformsErrorYaml => 'Недійсний YAML';

  @override
  String get transformsErrorXml => 'Недійсний XML';

  @override
  String get transformsErrorCsv => 'Недійсний CSV';

  @override
  String get transformsErrorBase64 => 'Недійсний Base64';

  @override
  String get transformsErrorHex => 'Недійсний hex';

  @override
  String get transformsErrorEscape => 'Недійсна escape-послідовність';

  @override
  String get transformsErrorUrl => 'Неправильне відсоткове кодування';

  @override
  String get transformsErrorJwt => 'Недійсний JWT';

  @override
  String get transformsErrorDate => 'Нерозпізнана дата або позначка часу';

  @override
  String get transformsErrorGeneric =>
      'Цей крок не може перетворити вхідні дані';

  @override
  String get transformsWarningSignedLink =>
      'Підписане посилання залишено без змін';

  @override
  String get transformsWarningExpired => 'Термін дії минув';

  @override
  String get transformsWarningNotYetValid => 'Ще не дійсний';

  @override
  String get transformsWarningSignatureNotVerified => 'Підпис не перевірено';

  @override
  String get transformsWarningDuplicateKeys => 'Дубльовані ключі';

  @override
  String get transformsWarningLenientJson => 'Прийнято нестандартний JSON';

  @override
  String get transformsWarningDoubleEncoded => 'JSON було закодовано двічі';

  @override
  String get transformsWarningEscapes =>
      'Невідомі escape-послідовності залишено як є';

  @override
  String get transformsWarningLocalZone => 'Припущено локальний часовий пояс';

  @override
  String get transformsWarningNoMatches => 'Збігів немає';

  @override
  String get transformsWarningGeneric => 'Перевірте результат';

  @override
  String get transformsRestoreTitle =>
      'Відновлювати буфер обміну після вставлення';

  @override
  String get transformsRestoreDescription =>
      'Повертати попередній буфер обміну після вставлення.';

  @override
  String get transformsDefaultTitle => 'Типове перетворення під час вставлення';

  @override
  String get transformsDefaultDescription =>
      'Застосовується до тексту, вставленого з Quick Paste.';

  @override
  String get transformsNoDefault => 'Немає';

  @override
  String get transformsAppDefaultsTitle => 'Типові для програм';

  @override
  String get transformsAppDefaultsDescription =>
      'Інше типове значення для окремих програм.';

  @override
  String transformsOtherPlatform(String platform) {
    return 'лише на $platform';
  }

  @override
  String get transformsAddApp => 'Додати програму';

  @override
  String get transformsRemove => 'Видалити';

  @override
  String get transformsFavoritesTitle => 'Улюблені';

  @override
  String get transformsFavoritesDescription =>
      'Показуються серед перших під час перетворення тексту.';

  @override
  String transformsFavoriteShortcut(String shortcut) {
    return '$shortcut у вікні «Перетворити текст»';
  }

  @override
  String get transformsAddFavorite => 'Додати улюблене';

  @override
  String get transformsPipelinesTitle => 'Конвеєри';

  @override
  String get transformsPipelinesDescription =>
      'Збережені ланцюжки перетворень.';

  @override
  String get transformsNewPipeline => 'Новий конвеєр';

  @override
  String get transformsEditPipeline => 'Редагувати конвеєр';

  @override
  String get transformsDuplicatePipeline => 'Дублювати';

  @override
  String get transformsDeletePipeline => 'Видалити';

  @override
  String transformsDeletePipelineTitle(String name) {
    return 'Видалити $name?';
  }

  @override
  String get transformsDeletePipelineMessage =>
      'Улюблені й типові значення вставлення, що його використовують, буде скинуто.';

  @override
  String get transformsDeletePipelineFailed => 'Не вдалося видалити конвеєр.';

  @override
  String get transformsAddStep => 'Додати крок';

  @override
  String get transformsHiddenTitle => 'Приховані перетворення';

  @override
  String get transformsHiddenDescription => 'Не показуються й не пропонуються.';

  @override
  String get transformsHideTransform => 'Приховати перетворення';

  @override
  String get transformsShow => 'Показати';

  @override
  String get transformsSuggestionsTitle => 'Рекомендації';

  @override
  String get transformsSuggestionsDescription =>
      'Пропонувати перетворення, що пасують до тексту.';

  @override
  String get transformsDetectorJson => 'JSON';

  @override
  String get transformsDetectorJwt => 'JSON Web Tokens';

  @override
  String get transformsDetectorBase64 => 'Base64';

  @override
  String get transformsDetectorTrackingUrl =>
      'Посилання з параметрами відстеження';

  @override
  String get transformsDetectorTimestamp => 'Позначки часу';

  @override
  String get transformsDetectorHtml => 'HTML';

  @override
  String get transformsDetectorMarkdown => 'Markdown';

  @override
  String get transformsTrackingTitle => 'Параметри відстеження';

  @override
  String get transformsTrackingDescription =>
      'Параметри посилань, які також видаляти або завжди зберігати.';

  @override
  String get transformsTrackingRemoveLabel => 'Також видаляти';

  @override
  String get transformsTrackingAllowLabel => 'Завжди зберігати';

  @override
  String get transformsTrackingPlaceholder =>
      'назва або назва@домен, потім Enter';

  @override
  String get quickAccessUnavailableTitle => 'Стан швидкого доступу недоступний';

  @override
  String get quickAccessActionFailedTitle => 'Не вдалося виконати дію';

  @override
  String get quickAccessActionFailedMessage =>
      'Android не відкрив потрібний екран або не зберіг зміну. Спробуйте ще раз.';

  @override
  String get quickAccessKeyboardTitle => 'Клавіатура кліпів';

  @override
  String get quickAccessKeyboardDescription =>
      'Увімкніть «Кліпи CopyPaste» в налаштуваннях клавіатури.';

  @override
  String get quickAccessKeyboardOn => 'Увімкнено';

  @override
  String get quickAccessKeyboardOff => 'Вимкнено';

  @override
  String get quickAccessOpenKeyboardSettings => 'Налаштування клавіатури';

  @override
  String get quickAccessKeyboardSearchDescription =>
      'Увімкнути клавіатуру кліпів CopyPaste.';

  @override
  String get quickAccessKeyboardKeywords =>
      'клавіатура метод введення ime панель увімкнути';

  @override
  String get quickAccessSwitchKeyboardTitle => 'Перейти на клавіатуру кліпів';

  @override
  String get quickAccessSwitchKeyboardAction => 'Вибрати клавіатуру';

  @override
  String get quickAccessKeyboardCurrent => 'Поточна клавіатура';

  @override
  String get quickAccessCaptureTierTitle => 'Режим запису';

  @override
  String get quickAccessCaptureTierSearchDescription =>
      'Як зберігаються кліпи з інших застосунків.';

  @override
  String get quickAccessCaptureTierKeywords =>
      'запис рівень повний панель вручну shizuku збирати';

  @override
  String get quickAccessTierFull =>
      'Повний: кожен кліп зберігається у фоновому режимі';

  @override
  String get quickAccessTierAccessibility =>
      'Спецможливості: зберігає помічені копії з їхнім застосунком';

  @override
  String get quickAccessTierPanelCollecting =>
      'Клавіатура кліпів: зберігає кожен кліп, поки вибрана';

  @override
  String get quickAccessTierPanelCatchUp =>
      'Клавіатура кліпів: зберігає буфер обміну під час відкриття';

  @override
  String get quickAccessTierManual =>
      'Вручну: зберігайте із застосунку, плитки, віджета або меню «Поділитися»';

  @override
  String get quickAccessTierPaused => 'Запис призупинено';

  @override
  String get quickAccessAutoReturnTitle =>
      'Повертатися до попередньої клавіатури після вставлення';

  @override
  String get quickAccessAutoReturnDescription =>
      'Перемикатися назад після вставлення кліпу.';

  @override
  String get quickAccessAutoReturnKeywords =>
      'повернутися попередня клавіатура автоматично вставлення';

  @override
  String get quickAccessFocusSearchTitle =>
      'Фокус на пошуку під час відкриття клавіатури кліпів';

  @override
  String get quickAccessTilesTitle => 'Плитки швидких налаштувань';

  @override
  String get quickAccessTilesSearchDescription =>
      'Додати плитки «Зберегти буфер обміну» та «Запис буфера обміну».';

  @override
  String get quickAccessTilesKeywords =>
      'швидкі налаштування плитка шторка зберегти пауза';

  @override
  String get quickAccessTileInstructions =>
      'Двічі проведіть униз, торкніться «Змінити» й додайте плитку CopyPaste.';

  @override
  String get quickAccessSaveTileTitle => 'Плитка «Зберегти буфер обміну»';

  @override
  String get quickAccessSaveTileDescription =>
      'Зберігає вміст буфера обміну зі швидких налаштувань.';

  @override
  String get quickAccessCaptureTileTitle => 'Плитка «Запис буфера обміну»';

  @override
  String get quickAccessCaptureTileDescription =>
      'Призупиняє та відновлює запис зі швидких налаштувань.';

  @override
  String get quickAccessAddTile => 'Додати плитку';

  @override
  String get quickAccessTileAdded => 'Додано до швидких налаштувань';

  @override
  String get quickAccessWidgetTitle => 'Віджет «Останні кліпи»';

  @override
  String get quickAccessWidgetDescription =>
      'Останні кліпи на головному екрані, копіювання одним дотиком.';

  @override
  String get quickAccessWidgetInstructions =>
      'Утримуйте головний екран, торкніться «Віджети» й додайте «Останні кліпи».';

  @override
  String quickAccessWidgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Додано $count віджета',
      many: 'Додано $count віджетів',
      few: 'Додано $count віджети',
      one: 'Додано 1 віджет',
      zero: 'Не додано',
    );
    return '$_temp0';
  }

  @override
  String get quickAccessAddWidget => 'Додати віджет';

  @override
  String get quickAccessWidgetKeywords =>
      'головний екран віджет лаунчер останні';

  @override
  String get quickAccessShareTargetTitle => 'Paste Queue у меню «Поділитися»';

  @override
  String get quickAccessShareTargetDescription =>
      'Показує «Додати до черги вставлення», коли ви ділитеся текстом або зображенням.';

  @override
  String get quickAccessShareTargetKeywords =>
      'поділитися меню надіслати черга вставлення paste queue додати';

  @override
  String get snippetsClipTooLarge =>
      'Понад 256 КБ, тому цей кліп відкривається лише для читання.';

  @override
  String get snippetsConcealedConfirmAction => 'Продовжити';

  @override
  String get snippetsConcealedConfirmMessage =>
      'Цей пристрій не може вас перевірити. Продовжуйте лише на власному пристрої.';

  @override
  String get snippetsConcealedConfirmTitle => 'Підтвердьте, що це ви';

  @override
  String get snippetsDiscard => 'Відкинути';

  @override
  String get snippetsEditClip => 'Редагувати кліп';

  @override
  String get snippetsFormattingNotice =>
      'Форматування буде вилучено під час збереження.';

  @override
  String get snippetsNewText => 'Новий текст';

  @override
  String get snippetsReplaceOriginal => 'Замінити оригінал';

  @override
  String get snippetsReplaceOriginalHint =>
      'Видаляє оригінальний кліп після збереження.';

  @override
  String get snippetsSaveFailed => 'Не вдалося зберегти';

  @override
  String get snippetsUnsavedMessage => 'Зберегти зміни перед закриттям?';

  @override
  String get snippetsUnsavedTitle => 'Незбережені зміни';

  @override
  String get quickPasteTabQueue => 'Черга';

  @override
  String get quickPasteMaskedMode =>
      'Поле пароля: попередній перегляд приховано';

  @override
  String quickPasteMaskedItem(String kind) {
    return 'Приховано: $kind';
  }

  @override
  String get quickPasteUnlockSecrets => 'Розблокувати секретні кліпи';

  @override
  String quickPasteSelectedClip(
    int position,
    int count,
    String kind,
    String preview,
  ) {
    return '$position з $count, $kind, $preview';
  }

  @override
  String quickPasteSelectedClipFromApp(
    int position,
    int count,
    String kind,
    String app,
    String preview,
  ) {
    return '$position з $count, $kind з $app, $preview';
  }

  @override
  String quickPasteResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count результату',
      many: '$count результатів',
      few: '$count результати',
      one: '$count результат',
      zero: 'Немає результатів',
    );
    return '$_temp0';
  }

  @override
  String quickPasteResultCountMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Понад $count результату',
      many: 'Понад $count результатів',
      few: 'Понад $count результати',
      one: 'Понад $count результат',
    );
    return '$_temp0';
  }

  @override
  String get quickPasteAutoPasteNeedsAccessibility =>
      '«Універсальний доступ» вимкнено, Enter лише копіює';

  @override
  String get quickPasteAutoPasteNeedsKeyboard =>
      'Керування клавіатурою вимкнено, Enter лише копіює';

  @override
  String get quickPasteEnableAutoPaste => 'Увімкнути автовставлення';

  @override
  String quickPastePastingWith(String name) {
    return 'Вставлення з: $name';
  }

  @override
  String quickPastePasteOriginalHint(String shortcut) {
    return '$shortcut вставляє оригінал';
  }

  @override
  String get quickPasteDefaultSkipped => 'Типове перетворення пропущено';

  @override
  String get quickPasteDefaultSkippedMessage =>
      'Натомість використано оригінал.';

  @override
  String get rulesLoadFailed => 'Не вдалося завантажити правила вмісту.';

  @override
  String get rulesNewRule => 'Нове правило';

  @override
  String get rulesEditRule => 'Редагувати правило';

  @override
  String get rulesUntitled => 'Правило без назви';

  @override
  String get rulesBuiltinCredentials => 'Виявлені облікові дані';

  @override
  String get rulesBuiltinPaymentCards => 'Номери карток';

  @override
  String get rulesBuiltinCredentialsExpiry => 'Видаляти виявлені облікові дані';

  @override
  String get rulesPrivacyDefaultsTitle => 'Типові налаштування приватності';

  @override
  String get rulesPrivacyDefaultsDescription =>
      'Налаштування приватності діють раніше за правила.';

  @override
  String get rulesPrivacyDefaultsKeywords =>
      'приватність прихований тимчасовий виключені програми вбудовані облікові дані паролі картки';

  @override
  String get rulesOpenPrivacy => 'Відкрити Приватність';

  @override
  String get rulesMyRulesTitle => 'Мої правила';

  @override
  String get rulesMyRulesDescription =>
      'Виконуються по черзі для нових кліпів.';

  @override
  String get rulesMyRulesKeywords =>
      'правила автоматизація тег пропустити секрет термін видалити шаблон регулярний вираз';

  @override
  String get rulesEmptyTitle => 'Ще немає правил';

  @override
  String get rulesDeletedTitle => 'Нещодавно видалені';

  @override
  String get rulesDeletedDescription => 'Можна відновити протягом 30 днів.';

  @override
  String rulesDeletedAt(String time) {
    return 'Видалено: $time';
  }

  @override
  String get rulesRestore => 'Відновити';

  @override
  String get rulesDeletedToast => 'Правило видалено';

  @override
  String get rulesDeletedToastMessage =>
      'Його можна відновити протягом 30 днів.';

  @override
  String get rulesUndo => 'Скасувати';

  @override
  String rulesConflictMessage(String rule, String device) {
    return 'Одночасну зміну правила «$rule» з пристрою $device замінено новішою.';
  }

  @override
  String get rulesAnotherDevice => 'іншого пристрою';

  @override
  String get rulesRestoreConflict => 'Використати ту версію';

  @override
  String get rulesSkipLogTitle => 'Нещодавно пропущені';

  @override
  String get rulesSkipLogDescription =>
      'Кліпи, які ваші правила не зберегли на цьому пристрої.';

  @override
  String get rulesSkipLogKeywords =>
      'пропущені проігноровані не збережені журнал';

  @override
  String get rulesSkipLogShow => 'Показати';

  @override
  String get rulesSkipLogEmpty => 'Жоден кліп не пропущено.';

  @override
  String get rulesUnknownApp => 'Невідома програма';

  @override
  String get rulesMatchesEverything => 'Будь-який кліп';

  @override
  String rulesSummary(String conditions, String actions) {
    return '$conditions → $actions';
  }

  @override
  String rulesSummaryStop(String summary) {
    return '$summary, далі зупинити';
  }

  @override
  String rulesConditionJoin(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': ' або ',
      'other': ' і ',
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
    return 'Працює на: $devices';
  }

  @override
  String rulesNewFromDevice(String device) {
    return 'Нове з $device';
  }

  @override
  String get rulesNeedsUpdateBadge => 'Потрібне оновлення';

  @override
  String get rulesUpdateRequired =>
      'Оновіть CopyPaste, щоб виконувати це правило.';

  @override
  String get rulesErrorBadge => 'Помилка';

  @override
  String rulesErrorHint(String problem) {
    return '$problem Доки не виправлено, збіги зберігаються як секретні.';
  }

  @override
  String get rulesReorder => 'Перетягніть, щоб змінити порядок';

  @override
  String get rulesMoreActions => 'Інші дії';

  @override
  String get rulesEdit => 'Редагувати';

  @override
  String rulesMove(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'Перемістити вгору',
      'down': 'Перемістити вниз',
      'top': 'На початок',
      'other': 'У кінець',
    });
    return '$_temp0';
  }

  @override
  String get rulesApplyToItems => 'Застосувати до наявних кліпів…';

  @override
  String get rulesResetBuiltin => 'Скинути до типових';

  @override
  String get rulesNameLabel => 'Назва';

  @override
  String get rulesNamePlaceholder => 'Наприклад, Робочі посилання';

  @override
  String get rulesWhenTitle => 'Коли';

  @override
  String rulesMatchMode(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'any': 'Виконується будь-яка умова',
      'other': 'Виконуються всі умови',
    });
    return '$_temp0';
  }

  @override
  String get rulesNoConditions =>
      'Без умов: це правило застосовується до кожного кліпу.';

  @override
  String get rulesAddCondition => 'Додати умову';

  @override
  String get rulesRemoveCondition => 'Видалити умову';

  @override
  String rulesConditionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'content_text': 'Текст',
      'content_type': 'Тип вмісту',
      'detected_kind': 'Виявлений тип',
      'source_app': 'Програма-джерело',
      'size': 'Розмір',
      'privacy_marker': 'Позначка приватності',
      'capture_origin': 'Походження',
      'other': 'Невідома умова',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'містить',
      'equals': 'дорівнює',
      'starts_with': 'починається з',
      'ends_with': 'закінчується на',
      'matches_regex': 'відповідає шаблону',
      'other': 'відповідає',
    });
    return '$_temp0';
  }

  @override
  String rulesTextOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'contains': 'не містить',
      'equals': 'не дорівнює',
      'starts_with': 'не починається з',
      'ends_with': 'не закінчується на',
      'matches_regex': 'не відповідає шаблону',
      'other': 'не відповідає',
    });
    return '$_temp0';
  }

  @override
  String rulesListOperator(String negate) {
    String _temp0 = intl.Intl.selectLogic(negate, {
      'true': 'не є',
      'other': 'є',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperator(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'менший за',
      'other': 'більший за',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeOperatorNegated(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'less_than': 'не менший за',
      'other': 'не більший за',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'lines': 'рядки',
      'bytes': 'байти',
      'other': 'символи',
    });
    return '$_temp0';
  }

  @override
  String rulesSizeValue(int count, String unit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count рядка',
      many: '$count рядків',
      few: '$count рядки',
      one: '$count рядок',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count байта',
      many: '$count байтів',
      few: '$count байти',
      one: '$count байт',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count символу',
      many: '$count символів',
      few: '$count символи',
      one: '$count символ',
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
      'plain_text': 'Звичайний текст',
      'rich_text': 'Форматований текст',
      'image': 'Зображення',
      'files': 'Файли',
      'color': 'Колір',
      'link': 'Посилання',
      'other': 'Інше',
    });
    return '$_temp0';
  }

  @override
  String rulesDetectedKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'credential': 'Пароль або секрет',
      'url': 'Вебадреса',
      'email': 'Адреса електронної пошти',
      'phone': 'Номер телефону',
      'code': 'Код',
      'color': 'Значення кольору',
      'json': 'JSON',
      'file_path': 'Шлях до файлу',
      'number': 'Число',
      'one_time_code': 'Одноразовий код',
      'payment_card': 'Номер картки',
      'other': 'Інше',
    });
    return '$_temp0';
  }

  @override
  String rulesPrivacyMarker(String marker) {
    String _temp0 = intl.Intl.selectLogic(marker, {
      'concealed': 'Прихований',
      'transient': 'Тимчасовий',
      'auto_generated': 'Створений автоматично',
      'excluded_from_history': 'Виключений з історії',
      'other': 'Інше',
    });
    return '$_temp0';
  }

  @override
  String rulesCaptureOrigin(String origin) {
    String _temp0 = intl.Intl.selectLogic(origin, {
      'local_copy': 'Скопійовано на цьому пристрої',
      'received': 'Отримано з іншого пристрою',
      'created_in_app': 'Створено в CopyPaste',
      'other': 'Інше',
    });
    return '$_temp0';
  }

  @override
  String get rulesValuePlaceholder => 'Текст для пошуку';

  @override
  String get rulesPatternPlaceholder => 'Шаблон, наприклад ^ticket-[0-9]+';

  @override
  String get rulesPatternHint =>
      'Перегляд уперед і назад та зворотні посилання не підтримуються.';

  @override
  String get rulesCaseSensitive => 'Враховувати регістр';

  @override
  String get rulesUnknownConditionNotice =>
      'Ця умова походить із новішої версії CopyPaste.';

  @override
  String get rulesSourceAppNotice =>
      'В Android збігаються лише кліпи з клавіатури кліпів або спецможливостей.';

  @override
  String get rulesPrivacyMarkerNotice =>
      'Не кожна система повідомляє кожну позначку.';

  @override
  String get rulesThenTitle => 'Тоді';

  @override
  String get rulesNoActions => 'Додайте принаймні одну дію.';

  @override
  String get rulesAddAction => 'Додати дію';

  @override
  String get rulesRemoveAction => 'Видалити дію';

  @override
  String rulesActionType(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'dont_save': 'Не зберігати',
      'mark_secret': 'Позначити як секрет',
      'hide_from_integrations': 'Приховати від інтеграцій',
      'delete_after': 'Видалити через',
      'add_tags': 'Додати теги',
      'transform': 'Перетворити',
      'other': 'Невідома дія',
    });
    return '$_temp0';
  }

  @override
  String rulesActionBlock(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'dont_save_alone': '«Не зберігати» не можна поєднувати з іншими діями.',
      'present': 'Це правило вже має цю дію.',
      'other': 'Правило може мати до 8 дій.',
    });
    return '$_temp0';
  }

  @override
  String get rulesUnknownActionNotice =>
      'Ця дія походить із новішої версії CopyPaste.';

  @override
  String get rulesDontSaveWarning =>
      'Відповідні кліпи ніколи не зберігаються, не індексуються й не синхронізуються.';

  @override
  String rulesMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count хвилини',
      many: '$count хвилин',
      few: '$count хвилини',
      one: '$count хвилина',
    );
    return '$_temp0';
  }

  @override
  String rulesHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count години',
      many: '$count годин',
      few: '$count години',
      one: '$count година',
    );
    return '$_temp0';
  }

  @override
  String rulesDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count днів',
      few: '$count дні',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String get rulesClearClipboardAtExpiry =>
      'Також очищати буфер обміну, якщо там ще цей кліп.';

  @override
  String get rulesNoTags =>
      'Створіть теги в Історії, щоб використовувати їх тут.';

  @override
  String get rulesNoTransforms => 'Немає доступних перетворень.';

  @override
  String get rulesReplaceClipboard =>
      'Також замінити вміст буфера обміну результатом';

  @override
  String get rulesOptionsTitle => 'Параметри';

  @override
  String get rulesEnabledSwitch => 'Увімкнено';

  @override
  String get rulesStopProcessing =>
      'Не обробляти наступні правила, якщо це спрацювало';

  @override
  String get rulesRunsOnLabel => 'Працює на';

  @override
  String get rulesAllDevices => 'Усі пристрої';

  @override
  String get rulesChosenDevices => 'Вибрані пристрої';

  @override
  String get rulesTestTitle => 'Перевірка';

  @override
  String get rulesSamplePlaceholder => 'Вставте або введіть приклад тексту';

  @override
  String get rulesTestFullSet => 'Перевіряти разом з усіма правилами';

  @override
  String get rulesRunTest => 'Перевірити';

  @override
  String get rulesTestFailed => 'Не вдалося виконати перевірку.';

  @override
  String get rulesPreviewHistory => 'Переглянути на історії';

  @override
  String get rulesSaveFailed => 'Не вдалося зберегти правило.';

  @override
  String get rulesReadOnlyNotice =>
      'Створено новішою версією CopyPaste. Оновіть, щоб змінити чи запустити.';

  @override
  String rulesProblem(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'invalid_definition': 'Не вдалося прочитати правило.',
      'unsupported_schema': 'Це правило потребує новішої версії CopyPaste.',
      'unknown_condition_type': 'Ця умова потребує новішої версії CopyPaste.',
      'unknown_action_type': 'Ця дія потребує новішої версії CopyPaste.',
      'too_many_conditions': 'Правило може мати до 20 умов.',
      'too_many_actions': 'Правило може мати до 8 дій.',
      'too_many_rules': 'Виконуються лише перші 200 правил.',
      'no_actions': 'Додайте принаймні одну дію.',
      'conflicting_actions':
          '«Не зберігати» не можна поєднувати з іншими діями.',
      'duplicate_action': 'Кожну дію можна використати лише один раз.',
      'empty_value': 'Введіть значення.',
      'empty_list': 'Виберіть принаймні одне значення.',
      'too_many_values': 'Виберіть до 64 значень.',
      'invalid_value': 'Це значення недійсне.',
      'pattern_too_long': 'Шаблони можуть мати до 2000 символів.',
      'unsupported_look_around':
          'Перегляд уперед і назад не підтримується. Натомість використайте дві умови з «Виконуються всі умови».',
      'unsupported_backreference': 'Зворотні посилання не підтримуються.',
      'pattern_too_large':
          'Цей шаблон надто складний. Спростіть його повторення.',
      'invalid_pattern': 'Цей шаблон недійсний.',
      'invalid_duration': 'Виберіть тривалість від 1 хвилини до 90 днів.',
      'invalid_tags': 'Виберіть принаймні один тег.',
      'invalid_transform': 'Виберіть перетворення.',
      'other': 'У цьому правилі є проблема.',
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
      'matched': 'збігається',
      'not_matched': 'не збігається',
      'unknown': 'невідомо',
      'skipped': 'не виконувалося',
      'other': 'помилка',
    });
    return '$_temp0';
  }

  @override
  String rulesTraceCondition(int number) {
    return 'Умова $number';
  }

  @override
  String get rulesTraceNoRules => 'Жодне правило не перевірялося.';

  @override
  String get rulesTraceStopped => 'Наступні правила не виконувалися.';

  @override
  String get rulesTraceUnknownReason =>
      'Невідомо для цього кліпу, тож збігу немає.';

  @override
  String get rulesTraceRuleError =>
      'Це правило не вдалося виконати, тож збіги зберігаються як секретні.';

  @override
  String get rulesTraceOutcomeTitle => 'Результат';

  @override
  String get rulesTraceNoEffect => 'Жодне правило не змінює цей кліп.';

  @override
  String get rulesTraceSkipped => 'Не зберігається';

  @override
  String get rulesTraceSecret => 'Зберігається як секрет';

  @override
  String get rulesTraceHidden => 'Приховується від інтеграцій';

  @override
  String rulesTraceExpires(String duration) {
    return 'Видаляється через $duration';
  }

  @override
  String rulesTraceTags(String tags) {
    return 'Теги: $tags';
  }

  @override
  String rulesTraceTransforms(String names) {
    return 'Перетворено: $names';
  }

  @override
  String get rulesTraceOutput => 'Перетворений текст';

  @override
  String get rulesTraceMatches => 'Збіги в тексті';

  @override
  String get rulesPreviewTitle => 'Застосувати до наявних кліпів';

  @override
  String rulesPreviewRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Перевірка останніх $count кліпу…',
      many: 'Перевірка останніх $count кліпів…',
      few: 'Перевірка останніх $count кліпів…',
      one: 'Перевірка останнього $count кліпу…',
    );
    return '$_temp0';
  }

  @override
  String get rulesPreviewNone =>
      'Жоден нещодавній кліп не відповідає цьому правилу.';

  @override
  String rulesPreviewMatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Відповідають $count кліпу',
      many: 'Відповідають $count кліпів',
      few: 'Відповідають $count кліпи',
      one: 'Відповідає $count кліп',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count буде видалено',
      many: '$count буде видалено',
      few: '$count буде видалено',
      one: '$count буде видалено',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewSecret(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count буде позначено як секрет',
      many: '$count буде позначено як секрет',
      few: '$count буде позначено як секрет',
      one: '$count буде позначено як секрет',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count буде приховано від інтеграцій',
      many: '$count буде приховано від інтеграцій',
      few: '$count буде приховано від інтеграцій',
      one: '$count буде приховано від інтеграцій',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewExpiring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отримають час видалення',
      many: '$count отримають час видалення',
      few: '$count отримають час видалення',
      one: '$count отримає час видалення',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отримають теги',
      many: '$count отримають теги',
      few: '$count отримають теги',
      one: '$count отримає теги',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewTruncated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Перевірено лише останні $count кліпу.',
      many: 'Перевірено лише останні $count кліпів.',
      few: 'Перевірено лише останні $count кліпи.',
      one: 'Перевірено лише останній $count кліп.',
    );
    return '$_temp0';
  }

  @override
  String rulesPreviewMore(int count) {
    return 'і ще $count';
  }

  @override
  String get rulesPreviewNote => 'Нічого не зміниться, доки ви не застосуєте.';

  @override
  String get rulesSecretItem => 'Секретний кліп';

  @override
  String get rulesPreviewCancelled => 'Перегляд зупинено. Нічого не змінено.';

  @override
  String get rulesPreviewFailed => 'Не вдалося виконати перегляд.';

  @override
  String rulesApplyDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалити $count кліпу?',
      many: 'Видалити $count кліпів?',
      few: 'Видалити $count кліпи?',
      one: 'Видалити $count кліп?',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyDeleteMessage =>
      'Відповідні кліпи буде видалено на всіх ваших пристроях. Цю дію не можна скасувати.';

  @override
  String get rulesApplyDeleteConfirm => 'Видалити й застосувати';

  @override
  String rulesApplyProgress(int done, int total) {
    return 'Застосування: $done з $total';
  }

  @override
  String rulesApplyChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Змінено $count кліпу',
      many: 'Змінено $count кліпів',
      few: 'Змінено $count кліпи',
      one: 'Змінено $count кліп',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалено $count кліпу',
      many: 'Видалено $count кліпів',
      few: 'Видалено $count кліпи',
      one: 'Видалено $count кліп',
    );
    return '$_temp0';
  }

  @override
  String rulesApplyFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не вдалося змінити $count кліпу',
      many: 'Не вдалося змінити $count кліпів',
      few: 'Не вдалося змінити $count кліпи',
      one: 'Не вдалося змінити $count кліп',
    );
    return '$_temp0';
  }

  @override
  String get rulesApplyCancelled => 'Зупинено. Уже внесені зміни залишаться.';

  @override
  String get historyActionEdit => 'Редагувати';

  @override
  String get historyActionAddToQueue => 'Додати до Paste Queue';

  @override
  String get historyActionSendTo => 'Надіслати на…';

  @override
  String get historySendDialogTitle => 'Надіслати на пристрій';

  @override
  String get historySendDescription =>
      'Надсилає зараз, навіть коли автосинхронізацію призупинено.';

  @override
  String get historySendNoDevices =>
      'Жоден сполучений пристрій ще не синхронізувався.';

  @override
  String get historySendAction => 'Надіслати';

  @override
  String get historySentTitle => 'Надіслано';

  @override
  String get historySendFailedTitle => 'Не надіслано';

  @override
  String historySendBlocked(String device) {
    return 'Налаштування синхронізації $device не дозволяють цей кліп.';
  }

  @override
  String historySendFailed(String device) {
    return '$device не прийняв кліп. Переконайтеся, що пристрій онлайн, і спробуйте ще раз.';
  }

  @override
  String get historySendUnavailable => 'Надсилання зараз недоступне.';

  @override
  String get historyActionTransform => 'Перетворити…';

  @override
  String get historyActionExplain => 'Чому це тут?';

  @override
  String get historyActionKeep => 'Залишити';

  @override
  String get historyActionHideFromIntegrations => 'Приховати від інтеграцій';

  @override
  String get historyActionShowToIntegrations => 'Показувати інтеграціям';

  @override
  String get historyNewClip => 'Новий кліп';

  @override
  String get historySavedTitle => 'Збережено';

  @override
  String get historyEditSaved =>
      'Змінений текст став новим кліпом угорі історії.';

  @override
  String historyQueueAddedInOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кліпу додано до черги.',
      many: '$count кліпів додано до черги.',
      few: '$count кліпи додано до черги.',
      one: '$count кліп додано до черги.',
    );
    return '$_temp0';
  }

  @override
  String get historyQueueAddFailed =>
      'Не вдалося додати до Paste Queue. Перевірте, чи її ввімкнено.';

  @override
  String get historyKeepFailed => 'Не вдалося залишити цей кліп.';

  @override
  String get historyIntegrationsFailed =>
      'Не вдалося змінити, що бачать інтеграції.';

  @override
  String get historyExplainFailed => 'Не вдалося завантажити пояснення.';

  @override
  String get historyDeletesSoon => 'Видалиться менш ніж за хвилину';

  @override
  String historyDeletesInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалиться через $count хв',
      many: 'Видалиться через $count хв',
      few: 'Видалиться через $count хв',
      one: 'Видалиться через $count хв',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалиться через $count год',
      many: 'Видалиться через $count год',
      few: 'Видалиться через $count год',
      one: 'Видалиться через $count год',
    );
    return '$_temp0';
  }

  @override
  String historyDeletesInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалиться через $count дня',
      many: 'Видалиться через $count днів',
      few: 'Видалиться через $count дні',
      one: 'Видалиться через $count день',
    );
    return '$_temp0';
  }

  @override
  String get historyProvenanceManual => 'Вручну';

  @override
  String get historyProvenanceEdited => 'Змінено';

  @override
  String get historyProvenanceTransformed => 'Перетворено';

  @override
  String get historyProvenanceModule => 'Модуль';

  @override
  String historyRuleTag(String name) {
    return '$name (авто)';
  }

  @override
  String get historyMetadataExpiry => 'Видалення';

  @override
  String get historyMetadataRuleTags => 'Автоматичні теги';

  @override
  String modulesEnableTitle(String module) {
    return 'Увімкнути $module?';
  }

  @override
  String get modulesEnableAccess => 'Модуль зможе:';

  @override
  String modulesCapability(String capability) {
    String _temp0 = intl.Intl.selectLogic(capability, {
      'history_read': 'Читати історію буфера обміну',
      'clipboard_write': 'Копіювати в буфер обміну',
      'library_write': 'Зберігати фрагменти й закріплювати кліпи',
      'snippets': 'Читати ваші фрагменти',
      'synced_records': 'Синхронізувати свої дані між пристроями',
      'local_state': 'Зберігати свої дані на цьому пристрої',
      'prompts': 'Просити вас підтвердити дії',
      'endpoints': 'Приймати підключення від локальних програм',
      'clipboard_read': 'Читати текст із буфера обміну',
      'other': 'Використовувати сервіс CopyPaste',
    });
    return '$_temp0';
  }

  @override
  String modulesPromptFrom(String module) {
    return 'Від $module';
  }

  @override
  String get modulesUnknownModule => 'Невідомий модуль';

  @override
  String get modulesPromptAnswerFailed => 'Вашу відповідь не надіслано.';

  @override
  String get modulesPromptNotificationBody =>
      'Відкрийте CopyPaste, щоб відповісти.';

  @override
  String get clientApprovalTitle => 'Дозволити цей запит від іншої програми?';

  @override
  String clientApprovalImportFile(String file) {
    return 'Імпортувати $file в історію.';
  }

  @override
  String get clientApprovalDeleteAll => 'Видалити всі незакріплені кліпи.';

  @override
  String clientApprovalBackup(String file) {
    return 'Зберегти резервну копію історії як $file.';
  }

  @override
  String clientApprovalRestore(String file) {
    return 'Замінити історію резервною копією $file.';
  }

  @override
  String clientApprovalSendClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Надіслати $count кліпа на сполучені пристрої.',
      many: 'Надіслати $count кліпів на сполучені пристрої.',
      few: 'Надіслати $count кліпи на сполучені пристрої.',
      one: 'Надіслати 1 кліп на сполучені пристрої.',
    );
    return '$_temp0';
  }

  @override
  String clientApprovalRestoreAdd(String file) {
    return 'Додати до історії кліпи з резервної копії $file.';
  }

  @override
  String clientApprovalImportHistory(String app) {
    return 'Імпортувати історію буфера обміну з $app.';
  }

  @override
  String get clientApprovalHint =>
      'Дозволяйте, лише якщо запустили це самі, наприклад у терміналі.';

  @override
  String get clientApprovalAllow => 'Дозволити';

  @override
  String get clientApprovalDeny => 'Не дозволяти';

  @override
  String get modulesUnknownDevice => 'Невідомий пристрій';

  @override
  String get modulesChooseDevices => 'Виберіть пристрої';

  @override
  String get modulesAddApp => 'Додати програму';

  @override
  String modulesRemoveApp(String app) {
    return 'Вилучити $app';
  }

  @override
  String get modulesNoApps => 'Програми не вибрано';

  @override
  String get settingsSectionDiagnostics => 'Діагностика';

  @override
  String get settingsSectionDiagnosticsSummary =>
      'Журнали для усунення проблем. Вміст буфера обміну ніколи не записується.';

  @override
  String get diagnosticsSearchPlaceholder => 'Пошук у журналах';

  @override
  String get diagnosticsAllLevels => 'Усі рівні';

  @override
  String get diagnosticsAllProcesses => 'Усі процеси';

  @override
  String get diagnosticsLevelError => 'Помилка';

  @override
  String get diagnosticsLevelWarning => 'Попередження';

  @override
  String get diagnosticsLevelInfo => 'Інформація';

  @override
  String get diagnosticsLevelDebug => 'Налагодження';

  @override
  String get diagnosticsLevelTrace => 'Трасування';

  @override
  String get diagnosticsProcessApp => 'Застосунок';

  @override
  String get diagnosticsProcessDaemon => 'Фонова служба';

  @override
  String get diagnosticsRefresh => 'Оновити';

  @override
  String get diagnosticsExport => 'Експортувати';

  @override
  String get diagnosticsExportFileType => 'Текстовий файл';

  @override
  String get diagnosticsExported => 'Діагностику експортовано';

  @override
  String get diagnosticsExportFailed => 'Не вдалося експортувати';

  @override
  String get diagnosticsExportFailedMessage =>
      'Не вдалося зберегти файл журналу.';

  @override
  String get diagnosticsLoadFailed => 'Не вдалося завантажити журнали';

  @override
  String get diagnosticsEmpty => 'Немає записів у журналі';

  @override
  String get diagnosticsLogLevelTitle => 'Рівень журналювання';

  @override
  String get diagnosticsLogLevelDescription =>
      'Скільки подробиць записується на цьому пристрої.';

  @override
  String get diagnosticsRecentProblemsTitle => 'Останні проблеми';

  @override
  String get diagnosticsRecentProblemsDescription =>
      'Збої від запуску CopyPaste, нові першими.';

  @override
  String get diagnosticsRecentProblemsEmpty =>
      'Жодних проблем від запуску CopyPaste';

  @override
  String get diagnosticsTooLargeTitle => 'Копії, завеликі для збереження';

  @override
  String get diagnosticsTooLargeDescription =>
      'Відхилено через ліміт розміру від останнього запуску.';

  @override
  String get onboardingAndroidCaptureMethod => 'Спосіб виявлення';

  @override
  String get onboardingAndroidLogTrigger => 'Системний журнал (рекомендовано)';

  @override
  String get onboardingAndroidLogTriggerDescription =>
      'Миттєво, без додаткової витрати заряду. Потрібен разовий доступ через Shizuku або ADB.';

  @override
  String get onboardingAndroidPolling => 'Опитування';

  @override
  String get onboardingAndroidPollingDescription =>
      'Перевіряє щосекунди, поки екран увімкнено. Потрібен лише дозвіл накладення; витрачає більше заряду.';

  @override
  String get onboardingAndroidOverlay => 'Показ поверх інших застосунків';

  @override
  String get onboardingAndroidOverlayDescription =>
      'Дає змогу невидимому вікну 1 піксель читати буфер обміну.';

  @override
  String get onboardingAndroidLogAccess => 'Доступ до журналів';

  @override
  String get onboardingAndroidLogAccessAsking =>
      'Коли Android запитає, дозвольте одноразовий доступ';

  @override
  String get onboardingAndroidLogAccessDenied =>
      'Відхилено. Натомість захоплює перевірка накладанням.';

  @override
  String get onboardingAndroidRestrictedSettings => 'Перемикач неактивний?';

  @override
  String get onboardingAndroidRestrictedSettingsDescription =>
      'Про застосунок → ⋮ → Дозволити обмежені налаштування';

  @override
  String get onboardingAndroidAppInfo => 'Про застосунок';

  @override
  String get onboardingAndroidAppInfoFailed =>
      'Не вдалося відкрити дані про застосунок.';

  @override
  String get onboardingAndroidScreenshotAccessFailed =>
      'Не вдалося запитати доступ до фото.';

  @override
  String get onboardingAndroidOverlaySettingsFailed =>
      'Не вдалося відкрити налаштування накладення.';

  @override
  String get onboardingAndroidAccessibility =>
      'Спеціальні можливості (CopyPaste Access)';

  @override
  String get onboardingAndroidAccessibilityDescription =>
      'Без ADB й опитування. Зберігає помічені копії з їхнім застосунком.';

  @override
  String get onboardingAndroidAccessApp => 'CopyPaste Access';

  @override
  String get onboardingAndroidAccessAppDescription =>
      'Окремий застосунок, що єдиний використовує спецможливості';

  @override
  String get onboardingAndroidAccessRestricted =>
      'Дозволити обмежені налаштування';

  @override
  String get onboardingAndroidAccessRestrictedDescription =>
      'Якщо заблоковано: Про застосунок → ⋮ → Дозволити обмежені налаштування';

  @override
  String get onboardingAndroidAccessService => 'Увімкнути CopyPaste Access';

  @override
  String get onboardingAndroidAccessServiceDescription =>
      'Шукайте в налаштуваннях спеціальних можливостей.';

  @override
  String get onboardingAndroidAccessTurnOn => 'Увімкнути';

  @override
  String get onboardingAndroidAccessLimits =>
      'Бачить застосунок на екрані й натискання «Копіювати»; може пропускати копії.';

  @override
  String get onboardingAndroidAccessDisclosureTitle =>
      'Що читає CopyPaste Access';

  @override
  String get onboardingAndroidAccessDisclosureApp =>
      'Який застосунок на передньому плані.';

  @override
  String get onboardingAndroidAccessDisclosureLabels =>
      'Підпис кнопки, яку ви торкнулися, щоб розпізнати «Копіювати».';

  @override
  String get onboardingAndroidAccessDisclosureNotices =>
      'Сповіщення «Скопійовано» від Android і застосунків.';

  @override
  String get onboardingAndroidAccessDisclosureNothingElse =>
      'Нічого іншого на екрані, і нічого не зберігає.';

  @override
  String get onboardingAndroidAccessDisclosureDevice =>
      'Кліпи лишаються на цьому пристрої, крім вашої власної синхронізації.';

  @override
  String get onboardingAndroidAccessDownloadFailed =>
      'Не вдалося відкрити завантаження CopyPaste Access.';

  @override
  String get onboardingAndroidAccessSettingsFailed =>
      'Не вдалося відкрити налаштування.';

  @override
  String get settingsBackgroundSyncTitle => 'Фонова синхронізація';

  @override
  String get settingsBackgroundSyncDescription =>
      'Синхронізувати, коли застосунок закрито. Показує сповіщення.';

  @override
  String get settingsBackgroundSyncKeywords =>
      'фон постійно сервіс сповіщення акумулятор keep alive persistent service notification battery';

  @override
  String get settingsBackgroundSyncStoppedTitle =>
      'Фонова синхронізація не працює';

  @override
  String get settingsBackgroundSyncStoppedMessage =>
      'Дозвольте сповіщення, щоб Android не зупиняв синхронізацію.';

  @override
  String get settingsBackgroundSyncResume => 'Відновити синхронізацію';

  @override
  String get quickAccessSendShortcutTitle => 'Ярлик «Надіслати буфер»';

  @override
  String get quickAccessSendShortcutDescription =>
      'Зберігає поточний буфер і надсилає його на ваші пристрої.';

  @override
  String get quickAccessTransformShortcutTitle => 'Ярлик «Перетворити буфер»';

  @override
  String get quickAccessTransformShortcutDescription =>
      'Відкриває перетворення для поточного буфера.';

  @override
  String get quickAccessAddToHomeScreen => 'Додати на головний екран';

  @override
  String get quickAccessShortcutKeywords =>
      'ярлик головний екран лаунчер іконка shortcut home screen launcher icon';

  @override
  String fileSetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файлу',
      many: '$count файлів',
      few: '$count файли',
      one: '$count файл',
    );
    return '$_temp0';
  }

  @override
  String get fileSetShowFolder => 'Показати папку';

  @override
  String get transfersResume => 'Продовжити';

  @override
  String get settingsStartInBackgroundTitle => 'Запускати у фоні';

  @override
  String get settingsStartInBackgroundDescription =>
      'Під час входу вікно не відкривається.';

  @override
  String get settingsWindowGlassTitle => 'Ефект скла';

  @override
  String get settingsWindowGlassDescription =>
      'Розмиває робочий стіл за вікном, коли система це дозволяє.';

  @override
  String get settingsRestoreClipboardTitle =>
      'Відновлювати буфер обміну під час запуску';

  @override
  String get settingsRestoreClipboardDescription =>
      'Повертає останній кліп у порожній буфер обміну, якщо він не секретний.';

  @override
  String get settingsStorageUsageTitle => 'Використання сховища';

  @override
  String get settingsStorageUsageDescription =>
      'Місце, яке CopyPaste займає на цьому пристрої.';

  @override
  String get settingsStorageUsageUnavailable =>
      'Не вдалося прочитати використання сховища.';

  @override
  String get settingsStorageHistory => 'Історія';

  @override
  String get settingsStorageFiles => 'Файли';

  @override
  String get settingsStorageCaches => 'Кеші';

  @override
  String get settingsStorageUpgradeBackups => 'Резервні копії оновлень';

  @override
  String get settingsStorageOther => 'Журнали, модулі й налаштування';

  @override
  String get settingsStorageTotal => 'Усього';

  @override
  String get settingsClearCacheTitle => 'Очистити кеш';

  @override
  String get settingsClearCacheDescription =>
      'Видаляє прев’ю та тимчасові файли. Історія залишається.';

  @override
  String get settingsClearCacheAction => 'Очистити';

  @override
  String get settingsClearCacheDoneTitle => 'Кеш очищено';

  @override
  String get settingsClearCacheDoneMessage =>
      'Прев’ю створюються знову, коли потрібні.';

  @override
  String get settingsClearCacheFailed => 'Не вдалося очистити кеш.';

  @override
  String get settingsDataFolderTitle => 'Тека даних';

  @override
  String get settingsDataFolderDescription =>
      'Показує, де зберігаються історія, резервні копії та модулі.';

  @override
  String get settingsLogsFolderTitle => 'Тека журналів';

  @override
  String get settingsOpenFolderAction => 'Відкрити';

  @override
  String get settingsOpenFolderFailed => 'Не вдалося відкрити теку.';

  @override
  String get settingsConfirmDeleteTitle => 'Підтверджувати видалення';

  @override
  String get settingsConfirmDeleteDescription =>
      'Питати перед видаленням одного кліпу. Видалення кількох завжди потребує підтвердження.';

  @override
  String get settingsUpgradeBackupsTitle => 'Резервні копії оновлень';

  @override
  String get settingsUpgradeBackupsDescription =>
      'Зашифровані резервні копії перед оновленням даних. Зберігаються 5 останніх.';

  @override
  String get settingsUpgradeBackupsEmpty =>
      'Резервних копій оновлень ще немає.';

  @override
  String settingsUpgradeBackupEntry(String date, String size) {
    return '$date · $size';
  }

  @override
  String get settingsUpgradeBackupRestoreAction => 'Відновити';

  @override
  String get settingsUpgradeBackupRestoreTitle =>
      'Відновити цю резервну копію?';

  @override
  String settingsUpgradeBackupRestoreMessage(String date) {
    return 'Історію буде замінено копією від $date. Кліпи, додані після цього, буде видалено.';
  }

  @override
  String get settingsDownloadUpdatesTitle => 'Завантажувати оновлення у фоні';

  @override
  String get settingsDownloadUpdatesDescription =>
      'Заздалегідь завантажує й перевіряє оновлення, щоб встановлення було миттєвим.';

  @override
  String get settingsWhatsNewTitle => 'Що нового';

  @override
  String get settingsWhatsNewDescription => 'Примітки до цієї версії';

  @override
  String get settingsDocumentationTitle => 'Документація';

  @override
  String get settingsDocumentationDescription =>
      'Посібники та відповіді на часті запитання';

  @override
  String get settingsReportProblemTitle => 'Повідомити про проблему';

  @override
  String get settingsReportProblemDescription =>
      'Відкриває заповнене звернення на GitHub; ви вирішуєте, що додати';

  @override
  String get settingsOpenPageAction => 'Відкрити';

  @override
  String get settingsReportProblemAction => 'Повідомити';

  @override
  String get settingsHelpKeywords =>
      'довідка відгук помилка зміни help feedback bug issue changelog github';

  @override
  String get settingsPageOpenFailed =>
      'Не вдалося відкрити сторінку в браузері.';

  @override
  String settingsUpdateDownloadedReady(String available) {
    return 'CopyPaste $available завантажено й готово до встановлення.';
  }

  @override
  String get devicesSpaceTitle => 'Ваш простір';

  @override
  String get devicesLocalNetworkTitle => 'Пристрої поблизу';

  @override
  String get devicesLocalNetworkDescription =>
      'Потрібно для сполучення й синхронізації в цій Wi-Fi';

  @override
  String devicesSpaceSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пристрою',
      many: '$count пристроїв',
      few: '$count пристрої',
      one: 'Лише цей пристрій',
    );
    return '$_temp0';
  }

  @override
  String get devicesSpaceKeyPending =>
      'Офлайн-пристрої отримають новий ключ, коли з\'являться в мережі.';

  @override
  String get devicesSpaceWaitingForKey => 'Потрібен новий ключ';

  @override
  String get devicesNewBadge => 'Новий';

  @override
  String devicesAddedBy(String name) {
    return 'Додав $name';
  }

  @override
  String get devicesJoinedWithAccount =>
      'Приєднався через хмарний обліковий запис';

  @override
  String get devicesSpaceRemovedTitle => 'Не в просторі';

  @override
  String get devicesSpaceRemovedMessage =>
      'Цей пристрій видалили або він вийшов. Його історія лишається тут.';

  @override
  String get devicesSpaceJoin => 'Приєднатися до простору';

  @override
  String get devicesRemoveFromSpace => 'Видалити з простору';

  @override
  String devicesRemoveDialogTitle(String device) {
    return 'Видалити $device?';
  }

  @override
  String get devicesRemoveDialogMessage =>
      'Його буде видалено на всіх ваших пристроях, і він не зможе прочитати нічого синхронізованого відтепер.';

  @override
  String get devicesRemoveKeepPrompt =>
      'Ці пристрої теж буде вилучено. Позначте ті, що лишаються.';

  @override
  String get devicesRemoveNewPassphrase =>
      'Нова фраза синхронізації, напр. чотири випадкові слова';

  @override
  String get devicesRemoveNewPassphraseHint =>
      'Видалений пристрій знає вашу фразу й сеанс.';

  @override
  String get devicesRemoveSignOutOthers =>
      'Вийти з хмарного акаунта на інших пристроях';

  @override
  String get devicesPassphraseTooShort => 'Щонайменше 12 символів.';

  @override
  String get devicesLeaveSpace => 'Вийти з простору';

  @override
  String get devicesLeaveDialogTitle => 'Вийти з цього простору?';

  @override
  String get devicesLeaveDialogMessage =>
      'Інші ваші пристрої видалять цей. Його історія лишається тут.';

  @override
  String get devicesLeave => 'Вийти';

  @override
  String get onboardingSpaceTitle => 'Ваші пристрої';

  @override
  String get onboardingSpaceSubtitle =>
      'Синхронізуйте буфер обміну між своїми пристроями. Усе лишається зашифрованим.';

  @override
  String get onboardingDevicesFirstTitle => 'Це мій перший пристрій';

  @override
  String get onboardingDevicesFirstDescription =>
      'Інші сполучите пізніше в розділі «Пристрої».';

  @override
  String get onboardingDevicesPairTitle => 'Сполучити з іншим пристроєм';

  @override
  String get onboardingDevicesPairDescription => 'На ньому вже є CopyPaste.';

  @override
  String get onboardingSpaceLater => 'Пізніше';

  @override
  String get onboardingBadgeSetup => 'Налаштування';

  @override
  String get onboardingBadgeDevices => 'Пристрої';

  @override
  String get onboardingPairSkip => 'Пізніше';

  @override
  String get onboardingPairInterruptedTitle => 'Сполучення не завершилося';

  @override
  String get onboardingPairInterruptedMessage =>
      'Спробуйте ще раз або продовжте й сполучіть пізніше в розділі «Пристрої».';

  @override
  String get settingsSectionShortcuts => 'Шорткати';

  @override
  String get settingsSectionShortcutsSummary =>
      'Глобальні клавіатурні скорочення. Вимкніть ті, якими не користуєтеся.';

  @override
  String get shortcutsTitle => 'Клавіатурні скорочення';

  @override
  String get shortcutsSettingDescription =>
      'Усі скорочення програми в одному списку';

  @override
  String get shortcutsShowAction => 'Показати';

  @override
  String get shortcutsRefresh => 'Оновити';

  @override
  String get shortcutsCloseOverlay => 'Закрити панель або сторінку';

  @override
  String get shortcutsFullScreen => 'Повноекранний режим';

  @override
  String get shortcutsCloseWindow => 'Закрити вікно';

  @override
  String get shortcutsMoveSelection => 'Попередній або наступний кліп';

  @override
  String get shortcutsFirstLast => 'Перший або останній кліп';

  @override
  String get shortcutsPage => 'Попередня або наступна сторінка';

  @override
  String get shortcutsSelectAll => 'Вибрати все';

  @override
  String get shortcutsInvertPaste => 'Копіювати замість вставлення або навпаки';

  @override
  String get shortcutsPickClip => 'Вставити кліп 1–9';

  @override
  String get shortcutsNextTab => 'Наступна або попередня вкладка';

  @override
  String get settingsShortcutEnabledLabel => 'Вимкнути цей шорткат';

  @override
  String get settingsWelcomeTourTitle => 'Вітальний тур';

  @override
  String get settingsWelcomeTourDescription =>
      'Пройти початкове налаштування ще раз.';

  @override
  String get settingsWelcomeTourAction => 'Показати знову';

  @override
  String get modulesDetails => 'Деталі';

  @override
  String get modulesDetailsInstructions => 'Як користуватися';

  @override
  String get modulesDetailsFeatures => 'Що додає';

  @override
  String get modulesDetailsSearch =>
      'Шукає кліпи за змістом локальною моделлю.';

  @override
  String get modulesDetailsPermissions => 'Дозволи';

  @override
  String get modulesDetailsPermissionsPending =>
      'Показуються після встановлення. Ви підтверджуєте їх, коли вмикаєте модуль.';

  @override
  String get modulesDetailsNoPermissions => 'Не потребує дозволів.';

  @override
  String get modulesDetailsInformation => 'Інформація';

  @override
  String get modulesDetailsVersion => 'Версія';

  @override
  String get modulesDetailsSize => 'Розмір';

  @override
  String get modulesDetailsRequirements => 'Вимоги';

  @override
  String get modulesDetailsStatus => 'Стан';

  @override
  String get errorUnexpected => 'Щось пішло не так. Спробуйте ще раз.';

  @override
  String get errorRuntimeUnavailable =>
      'CopyPaste не працює у фоні. Перезапустіть застосунок.';

  @override
  String get errorRuntimeStartFailed =>
      'CopyPaste не вдалося запустити фонову службу. Перезапустіть застосунок.';

  @override
  String get errorRuntimeStarting =>
      'CopyPaste ще запускається. Спробуйте трохи згодом.';

  @override
  String get errorRuntimeTimeout =>
      'CopyPaste не відповів вчасно. Спробуйте ще раз.';

  @override
  String get errorRuntimeMismatch =>
      'CopyPaste оновлено. Перезапустіть застосунок, щоб завершити.';

  @override
  String get errorPeerUnreachable =>
      'Не вдалося зв\'язатися з іншим пристроєм. Перевірте, чи він у мережі.';

  @override
  String get errorPeerVersion =>
      'На іншому пристрої несумісна версія CopyPaste. Оновіть обидва пристрої.';

  @override
  String get errorRateLimited =>
      'Забагато спроб. Зачекайте трохи й спробуйте ще раз.';

  @override
  String get errorPairingLimit =>
      'Можна поєднати до 16 пристроїв. Спершу вилучіть один.';

  @override
  String devicesSyncFailedWith(String devices) {
    return 'Не вдалося синхронізуватися з: $devices.';
  }

  @override
  String get transfersUnavailableTitle => 'Не вдалося завантажити передавання';

  @override
  String get historyTagsLoadFailedTitle => 'Не вдалося завантажити теги';

  @override
  String get settingsEraseAllDataTitle => 'Видалити всі дані';

  @override
  String get settingsEraseAllDataDescription =>
      'Видаляє історію, налаштування й ключ шифрування, потім закриває CopyPaste.';

  @override
  String get settingsEraseAllDataAction => 'Видалити все';

  @override
  String get settingsEraseAllDataConfirmTitle => 'Видалити всі дані CopyPaste?';

  @override
  String get settingsEraseAllDataConfirmMessage =>
      'Історію, файли, налаштування й ключ шифрування на цьому пристрої буде видалено, а CopyPaste закриється. Сполучені пристрої та копії в хмарі залишаться. Це не можна скасувати.';

  @override
  String get settingsEraseAllDataFailed =>
      'Не вдалося видалити частину даних CopyPaste.';
}
